#!/usr/bin/env node
// Pushes a game's code into the open Studio over MCP, laid out by its default.project.json the way Rojo
// would (it reads `$path` and `$className`, and Rojo's file names: x.luau ModuleScript, x.server.luau Script,
// x.client.luau LocalScript, init.*.luau for a folder that is a script). Each `$path` instance is replaced
// whole, so files on disk own the code: edits made in Studio's script editor are overwritten.
//   node tools/sync.mjs games/<game> [--dry]       (or a project file, e.g. kit/kit.project.json)
import { existsSync, readdirSync, readFileSync, statSync } from "node:fs";
import { basename, dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { withStudio } from "./studio.mjs";

const KINDS = [
  [".server", "Script"],
  [".client", "LocalScript"],
  ["", "ModuleScript"],
];

export function scriptKind(file) {
  for (const lang of [".luau", ".lua"]) {
    for (const [suffix, className] of KINDS) {
      if (file.endsWith(suffix + lang)) return { className, name: file.slice(0, -(suffix + lang).length) };
    }
  }
  return null;
}

// A file or folder as { className, name, source?, children }.
function readNode(path, name) {
  if (statSync(path).isFile()) {
    const kind = scriptKind(basename(path));
    if (!kind) return null;
    return { className: kind.className, name: name ?? kind.name, source: readFileSync(path, "utf8"), children: [] };
  }
  const entries = readdirSync(path).filter((e) => !e.startsWith(".")).sort();
  const init = entries.find((e) => /^init(\.server|\.client)?\.luau?$/.test(e));
  const node = { className: "Folder", name: name ?? basename(path), children: [] };
  if (init) {
    node.className = scriptKind(init).className;
    node.source = readFileSync(join(path, init), "utf8");
  }
  for (const entry of entries) {
    if (entry === init) continue;
    const child = readNode(join(path, entry));
    if (child) node.children.push(child);
  }
  return node;
}

// Every `$path` in the project tree, with the instance path it maps to. `target` is a game folder (its
// default.project.json) or a project file.
export function mappings(target) {
  const projectFile = target.endsWith(".json") ? target : join(target, "default.project.json");
  const gameDir = dirname(projectFile);
  const project = JSON.parse(readFileSync(projectFile, "utf8"));
  const out = [];
  const walk = (tree, at) => {
    for (const [key, value] of Object.entries(tree)) {
      if (key.startsWith("$") || typeof value !== "object") continue;
      const target = [...at, { name: key, className: value.$className }];
      if (value.$path) {
        const source = resolve(gameDir, value.$path);
        if (!existsSync(source)) throw new Error(`${key}: ${value.$path} doesn't exist`);
        out.push({ target, node: readNode(source, key) });
      }
      walk(value, target);
    }
  };
  walk(project.tree, []);
  return out;
}

export function longString(s) {
  let eq = "";
  while (s.includes(`]${eq}]`)) eq += "=";
  // A newline right after the opening bracket is dropped by Luau, so double a leading one.
  return `[${eq}[${s.startsWith("\n") ? "\n" : ""}${s}]${eq}]`;
}

function spec(node) {
  const children = node.children.map(spec).join(",");
  const source = node.source != null ? longString(node.source) : "false";
  return `{${JSON.stringify(node.className)},${JSON.stringify(node.name)},${source},{${children}}}`;
}

function count(node) {
  return (node.source != null ? 1 : 0) + node.children.reduce((n, c) => n + count(c), 0);
}

// Luau that replaces one mapped instance.
function luauFor({ target, node }) {
  const [service, ...rest] = target;
  const path = rest.slice(0, -1);
  return `
local function build(s, parent)
	local i = Instance.new(s[1])
	i.Name = s[2]
	if s[3] then i.Source = s[3] end
	for _, c in s[4] do build(c, i) end
	i.Parent = parent
	return i
end
local parent = game:GetService(${JSON.stringify(service.name)})
for _, step in {${path.map((p) => `{${JSON.stringify(p.name)},${JSON.stringify(p.className ?? "Folder")}}`).join(",")}} do
	local child = parent:FindFirstChild(step[1])
	if not child then
		child = Instance.new(step[2])
		child.Name = step[1]
		child.Parent = parent
	end
	parent = child
end
local old = parent:FindFirstChild(${JSON.stringify(node.name)})
local new = build(${spec(node)}, nil)
if old then old:Destroy() end
new.Parent = parent
return new:GetFullName()
`;
}

export async function sync(studio, gameDir, { dry = false, quiet = false } = {}) {
  const maps = mappings(gameDir);
  for (const m of maps) {
    const code = luauFor(m);
    const where = m.target.map((t) => t.name).join(".");
    if (dry) {
      console.log(`${where}: ${count(m.node)} scripts, ${(code.length / 1024).toFixed(1)} KB`);
      continue;
    }
    const result = await studio.luau(code, "Edit");
    if (!quiet) console.log(`synced ${where} (${count(m.node)} scripts) -> ${result.trim()}`);
  }
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const args = process.argv.slice(2);
  const gameDir = args.find((a) => !a.startsWith("--"));
  if (!gameDir) {
    console.error("usage: sync.mjs games/<game>|<project.json> [--dry]");
    process.exit(2);
  }
  if (args.includes("--dry")) await sync(null, gameDir, { dry: true });
  else await withStudio((studio) => sync(studio, gameDir));
}
