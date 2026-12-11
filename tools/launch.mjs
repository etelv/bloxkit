#!/usr/bin/env node
// Is a game ready to put in front of players? Checks what can be checked from here (the code, game.json, and the
// game's public page through Roblox's web APIs) and lists what only Michele can check in the Creator Dashboard.
// Fails (exit 1) on anything that would hurt a launch. The playbook around it is the roblox-launch skill.
//   npm run launch -- games/<game>
import { existsSync, readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { apiKey } from "./analytics.mjs";
import * as R from "./research/roblox.mjs";
import { ROOT } from "./studio.mjs";

// The ids in a Config.luau's `passes = { … }` and `products = { … }` tables: { passes: { vip: 0 }, products: {…} }.
export function configIds(luau) {
  const out = { passes: {}, products: {} };
  for (const kind of Object.keys(out)) {
    const block = luau.match(new RegExp(`\\b${kind}\\s*=\\s*\\{([^}]*)\\}`));
    for (const [, name, id] of block?.[1].matchAll(/(\w+)\s*=\s*(\d+)/g) ?? []) out[kind][name] = Number(id);
  }
  return out;
}

const PASS = "PASS";
const FAIL = "FAIL";
const WARN = "WARN";

// Everything that's checked: [result, what, detail]. Network calls go through `R` (public, no login).
export async function checks(gameDir, { roblox = R, key = apiKey() } = {}) {
  const out = [];
  const add = (result, what, detail = "") => out.push([result, what, detail]);
  const game = JSON.parse(readFileSync(join(gameDir, "game.json"), "utf8"));
  const config = readFileSync(join(gameDir, "src", "shared", "Config.luau"), "utf8");
  const code = readdirSync(join(gameDir, "src"), { recursive: true })
    .filter((f) => String(f).endsWith(".luau"))
    .map((f) => readFileSync(join(gameDir, "src", String(f)), "utf8"))
    .join("\n");
  const { placeId, universeId } = game.place ?? {};
  const ids = configIds(config);

  if (game.test) add(FAIL, "a test game", "game.json says test: it exercises the kit and isn't for release (AGENTS.md)");
  if (!placeId || !universeId) {
    add(FAIL, "game.json place", "no placeId/universeId: the game needs its own published place");
    return out;
  }
  add(PASS, "game.json place", `place ${placeId}, universe ${universeId}`);

  // The public page.
  let info;
  try {
    [info] = await roblox.games([universeId]);
  } catch (e) {
    add(FAIL, "the game's page", e.message);
  }
  if (info) {
    add(info.name && !/^place\b|'s place$/i.test(info.name) ? PASS : FAIL, "name", info.name || "(none)");
    add((info.description ?? "").trim().length >= 40 ? PASS : FAIL, "description", `${(info.description ?? "").trim().length} characters (say what you do and why it's fun, in the first line)`);
    add(info.genreL1 ? PASS : WARN, "genre", [info.genreL1, info.genreL2].filter(Boolean).join(" / ") || "not set (Experience Questionnaire / genre in the dashboard)");
    add(info.copyable ? FAIL : PASS, "copying off", info.copyable ? "anyone can copy this place, scripts included: turn off copying in the place settings" : "not copyable");
    const media = await roblox.media(universeId).catch(() => null);
    add(media?.icon ? PASS : FAIL, "icon", media?.icon ? "set" : "no icon");
    const shots = media?.screenshots?.length ?? 0;
    add(shots >= 1 ? PASS : FAIL, "thumbnails", shots ? `${shots} on the page (Roblox recommends several; npm run thumbnails makes candidates)` : "none: Home recommendations need a custom thumbnail");
  }

  // Robux items: every id in Config is made, for sale, and priced.
  const sold = {
    passes: await roblox.gamePasses(universeId).catch(() => []),
    products: await roblox.developerProducts(universeId).catch(() => []),
  };
  for (const kind of ["passes", "products"]) {
    for (const [name, id] of Object.entries(ids[kind])) {
      if (!id) {
        add(WARN, `${kind}.${name}`, "id is 0: the offer stays hidden until Michele makes it in the Creator Dashboard");
        continue;
      }
      const item = sold[kind].find((x) => Number(x.id) === id);
      if (!item) add(FAIL, `${kind}.${name}`, `id ${id} isn't one of this game's ${kind}`);
      else if (!item.forSale || !item.price) add(FAIL, `${kind}.${name}`, `${item.name}: not for sale`);
      else add(PASS, `${kind}.${name}`, `${item.name}, R$${item.price} (check it against research/benchmarks/)`);
    }
  }

  // What measuring needs.
  add(/Funnel\.start\(\)/.test(code) ? PASS : WARN, "onboarding funnel", /Funnel\.start\(\)/.test(code) ? "KitServer.Funnel is on" : "no KitServer.Funnel: you won't see where new players leave");
  add(/LogEconomyEvent|LogCustomEvent/.test(code) ? PASS : WARN, "economy or custom events", "AnalyticsService economy events show where coins come from and go (roblox-analytics)");
  add(key ? PASS : WARN, "analytics API key", key ? "ROBLOX_API_KEY found: npm run stats will work" : "no ROBLOX_API_KEY: npm run stats needs one (see the roblox-launch skill)");
  add(/Daily\.start\(\)|streak|daily/i.test(code) ? PASS : WARN, "a reason to come back", "a daily reward, a timer, an event… (roblox-game-design §4)");
  return out;
}

// What can't be seen from here.
export const BY_HAND = [
  "npm run verify -- <game> is green on the build you publish (all devices)",
  "Game Settings → Security → API access on in the published place (saves work)",
  "Experience Questionnaire done, so the content rating (and who can see it) is right",
  "Home thumbnails: 2–5 in the Home Page pool, then a thumbnail experiment",
  "A gameplay video on the place (Roblox's tests: up to +39% playtime from Home)",
  "Server fill and max players fit a game for friends (roblox-growth: small servers read full to strangers)",
  "Private servers priced low or free",
  "Social links and a group for the community",
  "A first update planned for the first week (weekly is the norm for hits)",
];

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const gameDir = process.argv[2];
  if (!gameDir || !existsSync(join(ROOT, gameDir, "game.json"))) {
    console.error("usage: npm run launch -- games/<game>");
    process.exit(2);
  }
  const rows = await checks(join(ROOT, gameDir));
  const width = Math.max(...rows.map((r) => r[1].length));
  for (const [result, what, detail] of rows) console.log(`${result.padEnd(4)}  ${what.padEnd(width)}  ${detail}`);
  console.log("\nBy hand (the dashboard):");
  for (const item of BY_HAND) console.log(`  [ ] ${item}`);
  const failed = rows.filter((r) => r[0] === FAIL).length;
  console.log(failed ? `\n${failed} to fix before launch.` : "\nNothing blocking from here; do the list above.");
  process.exitCode = failed ? 1 : 0;
}
