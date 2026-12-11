#!/usr/bin/env node
// The definition of done for a change to the kit or a game: every test layer, in order, cheapest first, with a
// summary table at the end. Run this before saying a change works, and paste its table into the report.
//   node tools/verify.mjs [games/<game>]... [--skip <layer>[,<layer>]] [--devices "iPhone,iPad,Galaxy A16,iPhone 7"]
// Layers: check, tools, specs, build, playtest, devices. With no game, the Studio layers that need one (build,
// playtest, devices) run for every game in games/, one after another (each build replaces the last in the place),
// and the place is left with the first game built back in. A skipped layer is printed as SKIPPED with the reason
// given, never left out, so a report can't quietly drop one:  --skip devices --why "UI untouched".
// Every layer needs Studio open with the MCP server on, except check and tools.
import { spawnSync } from "node:child_process";
import { existsSync, readdirSync } from "node:fs";
import { join } from "node:path";
import { ROOT } from "./studio.mjs";

const args = process.argv.slice(2);
const opt = (name) => {
  const i = args.indexOf(name);
  return i >= 0 ? args[i + 1] : undefined;
};
const skip = new Set((opt("--skip") ?? "").split(",").filter(Boolean));
const why = opt("--why") ?? "no reason given";
// Default: the newest iPhone and iPad plus the small Android and old iPhone that catch what the new ones don't
// (docs/lessons.md, Mobile and UI).
const devices = (opt("--devices") ?? "iPhone,iPad,Galaxy A16,iPhone 7").split(",").filter(Boolean);
const named = args.filter((a, i) => !a.startsWith("--") && !["--skip", "--why", "--devices"].includes(args[i - 1]));
const games = named.length
  ? named
  : readdirSync(join(ROOT, "games"))
      .filter((g) => existsSync(join(ROOT, "games", g, "game.json")))
      .map((g) => `games/${g}`);

const results = [];
function step(layer, label, command, commandArgs) {
  if (skip.has(layer)) {
    results.push([label, "SKIPPED", why]);
    return true;
  }
  console.log(`\n=== ${label}: ${[command, ...commandArgs].join(" ")}`);
  const started = Date.now();
  const run = spawnSync(command, commandArgs, { cwd: ROOT, stdio: "inherit" });
  const ok = run.status === 0;
  results.push([label, ok ? "PASS" : "FAIL", `${Math.round((Date.now() - started) / 1000)} s`]);
  return ok;
}

step("check", "static check", "node", ["tools/check.mjs"]);
step("tools", "tool tests", "node", ["--test", "tools/*.test.mjs"]);
step("specs", "kit specs + sync", "node", ["tools/test.mjs"]);
for (const game of games) {
  // Without a build the playtest would run whatever game the place last held.
  if (!step("build", `build ${game}`, "node", ["tools/build.mjs", game])) {
    results.push([`playtest ${game}`, "NOT RUN", "build failed"]);
    continue;
  }
  step("playtest", `playtest ${game}`, "node", ["tools/playtest.mjs", "--tests", game]);
  // The HUD as it starts, then each menu its tests/ui/ openers bring up.
  const openers = existsSync(join(ROOT, game, "tests", "ui"))
    ? readdirSync(join(ROOT, game, "tests", "ui")).filter((f) => f.endsWith(".client.luau")).sort()
    : [];
  step("devices", `devices ${game} (HUD)`, "node", ["tools/device.mjs", ...devices]);
  for (const f of openers) step("devices", `devices ${game} (${f.replace(".client.luau", "")})`, "node", ["tools/device.mjs", ...devices, "--client", join(game, "tests", "ui", f)]);
}
if (games.length > 1 && !skip.has("build")) step("build", `build ${games[0]} back`, "node", ["tools/build.mjs", games[0]]);

const width = Math.max(...results.map((r) => r[0].length));
console.log("\n| Layer | Result | |\n| --- | --- | --- |");
for (const [label, result, note] of results) console.log(`| ${label.padEnd(width)} | ${result} | ${note} |`);
const failed = results.filter((r) => r[1] === "FAIL" || r[1] === "NOT RUN");
console.log(failed.length ? `\n${failed.length} layer(s) failed: not done.` : results.some((r) => r[1] === "SKIPPED") ? "\nGreen, with skips: say which and why." : "\nAll green.");
process.exitCode = failed.length ? 1 : 0;
