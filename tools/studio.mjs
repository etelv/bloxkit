#!/usr/bin/env node
// A small client for Roblox Studio's built-in MCP server (stdio), for scripts, and for agents that don't have
// it attached as an MCP server. It picks the open Studio whose listing mentions STUDIO_PLACE (default "bloxkit"),
// else the only one open; STUDIO_ID picks one exactly.
//   node tools/studio.mjs list                         the server's tools
//   node tools/studio.mjs studios                      open Studios
//   node tools/studio.mjs call <tool> ['<json args>']  call one tool (studio_id is filled in); images go to captures/
//   node tools/studio.mjs luau <file.luau> [Edit|Server|Client]
import { spawn } from "node:child_process";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const BIN = process.env.STUDIO_MCP ?? "/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP";
const PLACE = (process.env.STUDIO_PLACE ?? "bloxkit").toLowerCase();
// BLOXKIT_ROOT points the tools at another copy of the repo (the tools' own tests use a scratch one).
export const ROOT = process.env.BLOXKIT_ROOT ?? join(dirname(fileURLToPath(import.meta.url)), "..");

export async function connect() {
  // StudioMCP logs connection chatter on stderr; keep it unless STUDIO_DEBUG is set.
  const proc = spawn(BIN, [], { stdio: ["pipe", "pipe", process.env.STUDIO_DEBUG ? "inherit" : "ignore"] });
  let buf = "";
  let nextId = 1;
  const pending = new Map();
  proc.stdout.on("data", (chunk) => {
    buf += chunk;
    let i;
    while ((i = buf.indexOf("\n")) >= 0) {
      const line = buf.slice(0, i).trim();
      buf = buf.slice(i + 1);
      if (!line) continue;
      let msg;
      try {
        msg = JSON.parse(line);
      } catch {
        continue;
      }
      if (msg.id != null && pending.has(msg.id)) {
        const { resolve, reject } = pending.get(msg.id);
        pending.delete(msg.id);
        msg.error ? reject(new Error(JSON.stringify(msg.error))) : resolve(msg.result);
      }
    }
  });
  proc.on("exit", (code) => {
    for (const { reject } of pending.values()) reject(new Error(`StudioMCP exited (${code})`));
    pending.clear();
  });
  const send = (method, params) =>
    new Promise((resolve, reject) => {
      const id = nextId++;
      pending.set(id, { resolve, reject });
      proc.stdin.write(JSON.stringify({ jsonrpc: "2.0", id, method, params }) + "\n");
    });
  await send("initialize", {
    protocolVersion: "2025-06-18",
    capabilities: {},
    clientInfo: { name: "bloxkit", version: "0.1.0" },
  });
  proc.stdin.write(JSON.stringify({ jsonrpc: "2.0", method: "notifications/initialized" }) + "\n");

  let studioId = process.env.STUDIO_ID;
  // Returns { text, images: [{ data (base64), mimeType }] }.
  const raw = async (name, args) => {
    const res = await send("tools/call", { name, arguments: args });
    const content = res.content ?? [];
    const text = content.filter((c) => c.type === "text").map((c) => c.text).join("\n");
    const images = content.filter((c) => c.type === "image");
    if (res.isError) throw new Error(`${name}: ${text}`);
    return { text, images };
  };
  // A freshly started proxy takes a moment to hear from the open Studios, so retry for a few seconds.
  const pickStudio = async () => {
    let studios = [];
    for (let i = 0; i < 20 && !studios.length; i++) {
      if (i) await new Promise((r) => setTimeout(r, 500));
      studios = JSON.parse((await raw("list_roblox_studios", {})).text).studios ?? [];
    }
    if (!studios.length) throw new Error("No open Studio found. Open the place and enable Studio as MCP server.");
    const hit = studios.find((s) => JSON.stringify(s).toLowerCase().includes(PLACE));
    return (hit ?? studios[0]).id;
  };
  const full = async (name, args = {}) => {
    if (name === "list_roblox_studios") return raw(name, args);
    studioId ??= await pickStudio();
    return raw(name, { studio_id: studioId, ...args });
  };
  const call = async (name, args = {}) => (await full(name, args)).text;
  const luau = (code, context = "Edit") => call("execute_luau", { code, datamodel_type: context });
  return { send, call, full, luau, close: () => proc.kill() };
}

// Saves a tool result's images in captures/ (or CAPTURES_DIR); returns their paths.
export function saveImages(images, stem) {
  const dir = process.env.CAPTURES_DIR ?? join(ROOT, "captures");
  if (images.length) mkdirSync(dir, { recursive: true });
  return images.map((img, i) => {
    const ext = (img.mimeType ?? "image/png").split("/")[1].replace("jpeg", "jpg");
    const path = join(dir, `${stem}${images.length > 1 ? `-${i + 1}` : ""}.${ext}`);
    writeFileSync(path, Buffer.from(img.data, "base64"));
    return path;
  });
}

// Runs fn(studio) with a connection that closes after, failing after STUDIO_TIMEOUT seconds (default 300).
export async function withStudio(fn) {
  const studio = await connect();
  const timer = setTimeout(() => {
    console.error("timed out");
    studio.close();
    process.exit(1);
  }, Number(process.env.STUDIO_TIMEOUT ?? 300) * 1000);
  try {
    return await fn(studio);
  } catch (e) {
    console.error(e.message);
    process.exitCode = 1;
  } finally {
    clearTimeout(timer);
    studio.close();
  }
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const [cmd, a, b] = process.argv.slice(2);
  await withStudio(async (s) => {
    if (cmd === "list") {
      const r = await s.send("tools/list", {});
      for (const t of r.tools) console.log(`${t.name}: ${(t.description ?? "").split("\n")[0]}`);
    } else if (cmd === "studios") {
      console.log(await s.call("list_roblox_studios"));
    } else if (cmd === "call") {
      const { text, images } = await s.full(a, b ? JSON.parse(b) : {});
      if (text) console.log(text);
      for (const path of saveImages(images, `${a}-${Date.now()}`)) console.log(`image: ${path}`);
    } else if (cmd === "luau") {
      console.log(await s.luau(readFileSync(a, "utf8"), b ?? "Edit"));
    } else {
      console.error("usage: studio.mjs list | studios | call <tool> [json] | luau <file> [Edit|Server|Client]");
      process.exitCode = 2;
    }
  });
}
