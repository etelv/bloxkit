// Tests for the Node tools that don't need Studio: node --test tools/   (npm run test:tools)
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { cpSync, existsSync, mkdtempSync, readdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { sourcemap } from "./check.mjs";
import { ERROR } from "./playtest.mjs";
import { slug } from "./research.mjs";
import { gameModels, readLibrary } from "./library.mjs";
import { apiKey, client, dayStart, format, mean, readBenchmark, verdict } from "./analytics.mjs";
import { checks, configIds } from "./launch.mjs";
import { ROOT } from "./studio.mjs";
import { longString, mappings, scriptKind } from "./sync.mjs";

const fixture = join(ROOT, "tools", "fixtures", "sync");

test("scriptKind follows Rojo's file names", () => {
  assert.deepEqual(scriptKind("Main.server.luau"), { className: "Script", name: "Main" });
  assert.deepEqual(scriptKind("Hud.client.luau"), { className: "LocalScript", name: "Hud" });
  assert.deepEqual(scriptKind("Net.luau"), { className: "ModuleScript", name: "Net" });
  assert.deepEqual(scriptKind("Old.lua"), { className: "ModuleScript", name: "Old" });
  assert.equal(scriptKind("notes.txt"), null);
});

test("longString picks a bracket level its content doesn't close", () => {
  const s = "a]]b]=]c";
  const out = longString(s);
  assert.ok(out.startsWith("[==["));
  assert.ok(out.endsWith("]==]"));
  assert.equal(out.slice(4, -4), s);
  // Luau drops a newline right after the opening bracket, so a leading one is doubled.
  assert.equal(longString("\nx"), "[[\n\nx]]");
});

test("mappings read the project: nested targets, init scripts, non-scripts skipped", () => {
  const [m] = mappings(fixture);
  assert.deepEqual(
    m.target.map((t) => t.name),
    ["ServerStorage", "Nested", "SyncFixture"],
  );
  assert.equal(m.target[1].className, "Folder");
  const byName = Object.fromEntries(m.node.children.map((c) => [c.name, c]));
  assert.deepEqual(Object.keys(byName).sort(), ["Folder", "Tricky", "WithInit"]);
  assert.equal(byName.WithInit.className, "ModuleScript");
  assert.equal(byName.WithInit.children[0].name, "Child");
  const folder = Object.fromEntries(byName.Folder.children.map((c) => [c.name, c.className]));
  assert.deepEqual(folder, { Local: "LocalScript", Run: "Script" });
  assert.equal(byName.Tricky.source, readFileSync(join(fixture, "src", "Tricky.luau"), "utf8"));
});

test("the sourcemap puts each game's folders where the project says", () => {
  const map = sourcemap(join(ROOT, "games", "tower"));
  assert.equal(map.className, "DataModel");
  const find = (node, path) => path.reduce((n, name) => n?.children.find((c) => c.name === name), node);
  assert.equal(find(map, ["ReplicatedStorage", "Kit", "Net"]).filePaths[0], "kit/shared/Net.luau");
  assert.equal(find(map, ["ServerScriptService", "Game", "Main"]).className, "Script");
  assert.equal(find(map, ["StarterPlayer", "StarterPlayerScripts", "Game", "Main"]).className, "LocalScript");
});

test("the playtest error filter flags script errors, not ordinary output", () => {
  for (const line of [
    "ServerScriptService.Game.Main:12: attempt to index nil with 'stage'",
    "Script 'ServerScriptService.Game.Main', Line 12",
    "Stack Begin",
    "Infinite yield possible on 'ReplicatedStorage:WaitForChild(\"Remotes\")'",
    "Hud is not a valid member of PlayerGui",
  ]) {
    assert.ok(ERROR.test(line), line);
  }
  for (const line of ["[Tower] ready: 24 stages", "[Data] DataStores unavailable, so progress won't be saved"]) {
    assert.ok(!ERROR.test(line), line);
  }
});

test("new copies a game (renamed, place cleared) or starts a blank one", () => {
  const root = mkdtempSync(join(tmpdir(), "bloxkit-new-"));
  try {
    cpSync(join(ROOT, "games", "tower"), join(root, "games", "tower"), { recursive: true });
    cpSync(join(ROOT, "tools", "templates"), join(root, "tools", "templates"), { recursive: true });
    const run = (...args) =>
      spawnSync(process.execPath, [join(ROOT, "tools", "new.mjs"), ...args], {
        env: { ...process.env, BLOXKIT_ROOT: root },
        encoding: "utf8",
      });
    assert.equal(run("sky-run").status, 0);
    const game = JSON.parse(readFileSync(join(root, "games", "sky-run", "game.json"), "utf8"));
    assert.equal(game.name, "Sky Run");
    assert.deepEqual(game.place, { placeId: 0, universeId: 0 });
    assert.equal(game.pitch, "");
    const project = JSON.parse(readFileSync(join(root, "games", "sky-run", "default.project.json"), "utf8"));
    assert.equal(project.name, "sky-run");
    assert.notEqual(run("sky-run").status, 0, "refuses to overwrite");
    assert.notEqual(run("Bad Name").status, 0, "refuses a bad name");
    // A blank game: placeholders filled in everywhere, and the kit's checks can read it.
    assert.equal(run("gem-hunt", "--blank").status, 0);
    const blank = join(root, "games", "gem-hunt");
    const blankGame = JSON.parse(readFileSync(join(blank, "game.json"), "utf8"));
    assert.equal(blankGame.name, "Gem Hunt");
    assert.equal(blankGame.data, undefined, "the data template lives in Config, not game.json");
    assert.match(readFileSync(join(blank, "src", "shared", "Config.luau"), "utf8"), /dataStore = "GemHunt_v1"[\s\S]*data = \{/);
    assert.doesNotMatch(readFileSync(join(blank, "src", "server", "Map.luau"), "utf8"), /__/);
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});

test("research slugs drop update tags, emoji and punctuation", () => {
  assert.equal(slug("[UPD3] Anime Pixel Legends"), "anime-pixel-legends");
  assert.equal(slug("🎁 [FREE GIFT] Pet Simulator 99! 🎉"), "pet-simulator-99");
  assert.equal(slug("Tower of Hell"), "tower-of-hell");
  assert.equal(slug("[DAY 9 🎁] Adopt Me!"), "adopt-me");
});

test("the research CLI explains itself when called wrong", () => {
  const res = spawnSync(process.execPath, [join(ROOT, "tools", "research.mjs")], { encoding: "utf8" });
  assert.equal(res.status, 2);
  assert.match(res.stderr, /research -- game/);
  assert.match(res.stderr, /research -- repos/);
});

// The guidance agents read must point at things that exist: a skill, script or file named in AGENTS.md, README.md or
// docs/ that was renamed or removed sends the next agent looking for it (or quietly skipping that step).
test("the docs only name skills, npm scripts and files that exist", () => {
  const scripts = JSON.parse(readFileSync(join(ROOT, "package.json"), "utf8")).scripts;
  const skills = readdirSync(join(ROOT, ".claude", "skills")).filter((d) => existsSync(join(ROOT, ".claude", "skills", d, "SKILL.md")));
  const docsIn = (dir) =>
    readdirSync(join(ROOT, dir), { withFileTypes: true }).flatMap((e) =>
      e.isDirectory() ? docsIn(join(dir, e.name)) : e.name.endsWith(".md") ? [join(dir, e.name)] : [],
    );
  const docs = ["AGENTS.md", "README.md", ...docsIn("docs")];
  const problems = [];
  for (const doc of docs) {
    const text = readFileSync(join(ROOT, doc), "utf8");
    for (const [, name] of text.matchAll(/npm run ([a-z:]+)/g)) if (!scripts[name]) problems.push(`${doc}: npm run ${name}`);
    for (const [, name] of text.matchAll(/`((?:roblox|game|vfx)-[a-z-]+)`/g)) if (!skills.includes(name)) problems.push(`${doc}: skill ${name}`);
    for (const [, path] of text.matchAll(/`((?:tools|kit|docs|games|research|\.claude)\/[^`\s<>*…]+?)`/g)) {
      if (!existsSync(join(ROOT, path.replace(/[.,:]$/, "")))) problems.push(`${doc}: ${path}`);
    }
  }
  assert.deepEqual(problems, []);
});

test("every skill has a name matching its folder and a description to be found by", () => {
  for (const dir of readdirSync(join(ROOT, ".claude", "skills"))) {
    const file = join(ROOT, ".claude", "skills", dir, "SKILL.md");
    if (!existsSync(file)) continue;
    const head = readFileSync(file, "utf8").split("\n---")[0];
    assert.match(head, new RegExp(`^name: ${dir}$`, "m"), `${dir}: name`);
    assert.match(head, /^description: *\S/m, `${dir}: description`);
  }
});

// Code two places need goes in kit/ once (AGENTS.md). A function body (comments and spacing aside, a dozen tokens
// or more) found in two files is a copy that should be a kit function. MockStore stands in for a DataStore in the
// specs and stays free of the kit on purpose.
test("no function body is copied between files", () => {
  const files = [];
  const walk = (dir) => {
    for (const e of readdirSync(dir, { withFileTypes: true })) {
      const p = join(dir, e.name);
      if (e.isDirectory()) walk(p);
      else if (p.endsWith(".luau") && !p.endsWith("MockStore.luau")) files.push(p);
    }
  };
  walk(join(ROOT, "games"));
  walk(join(ROOT, "kit"));
  walk(join(ROOT, "tools", "checks"));
  const seen = {};
  for (const file of files) {
    const text = readFileSync(file, "utf8");
    for (const m of text.matchAll(/^([ \t]*)(?:local )?function ([\w.:]+)\([^)]*\)[^\n]*\n([\s\S]*?)^\1end\b/gm)) {
      const body = m[3].replace(/--[^\n]*/g, "").replace(/\s+/g, " ").trim();
      if (body.split(" ").length < 12) continue;
      const line = text.slice(0, m.index).split("\n").length;
      (seen[body] ??= []).push(`${file.replace(ROOT + "/", "")}:${line} ${m[2]}`);
    }
  }
  const copies = Object.values(seen).filter((where) => where.length > 1).map((where) => where.join(" = "));
  assert.deepEqual(copies, []);
});

// Models come from the shared library (tools/library.mjs). A game must list every model its code asks for by name,
// or it works in this place (where another game left the model behind) and breaks in a fresh one.
test("each game's models are in the library or requested, and its code only uses models it lists", () => {
  const library = readLibrary();
  for (const [id, entry] of Object.entries(library)) {
    assert.ok(entry.request?.prompt, `${id}: no request.prompt`);
    // An avatar's root part is a plain Part; every other part is a mesh with its asset id.
    assert.ok(entry.parts?.length && entry.parts.every((p) => p.meshId || p.name === "HumanoidRootPart"), `${id}: a part without a mesh id`);
  }
  for (const name of readdirSync(join(ROOT, "games"))) {
    const dir = join(ROOT, "games", name);
    if (!existsSync(join(dir, "game.json"))) continue;
    const listed = new Set(gameModels(JSON.parse(readFileSync(join(dir, "game.json"), "utf8")), library).map((m) => m.id));
    const walk = (d) => readdirSync(d, { withFileTypes: true }).flatMap((e) => (e.isDirectory() ? walk(join(d, e.name)) : [join(d, e.name)]));
    for (const file of walk(join(dir, "src"))) {
      for (const [, id] of readFileSync(file, "utf8").matchAll(/Models\.(?:place|get|part)\("([^"]+)"/g)) {
        assert.ok(listed.has(id), `${file.replace(ROOT + "/", "")} uses model "${id}", which games/${name}/game.json doesn't list`);
      }
    }
  }
});

// Agents other than Claude Code don't discover skills by themselves: AGENTS.md's table is how they find them, and
// CLAUDE.md must keep pointing at AGENTS.md rather than growing a second copy of the guide.
test("every skill is in AGENTS.md's index, and CLAUDE.md points at AGENTS.md", () => {
  const guide = readFileSync(join(ROOT, "AGENTS.md"), "utf8");
  const index = guide.split("## Skills")[1]?.split("\n## ")[0] ?? "";
  for (const dir of readdirSync(join(ROOT, ".claude", "skills"))) {
    if (existsSync(join(ROOT, ".claude", "skills", dir, "SKILL.md"))) assert.match(index, new RegExp(`\\| \`${dir}\` \\|`), `${dir} missing from AGENTS.md's skill table`);
  }
  for (const [file, ref] of [["CLAUDE.md", "@AGENTS.md"]]) {
    const text = readFileSync(join(ROOT, file), "utf8");
    assert.ok(text.includes(ref), `${file} doesn't import AGENTS.md`);
    assert.ok(text.split("\n").length < 10, `${file} should only point at AGENTS.md`);
  }
  assert.match(readFileSync(join(ROOT, ".mcp.json"), "utf8"), /StudioMCP/, ".mcp.json doesn't run StudioMCP");
});

// The analytics client against the response shapes in Roblox's docs (roblox-launch/references/analytics-api.md),
// with a stand-in fetch: no API key or network needed.
test("analytics: request body, polling a long query, errors, benchmarks and verdicts", async () => {
  const calls = [];
  const replies = [
    { status: 202, body: { path: "v1/universes/9/operations/metrics/op1", done: false } },
    { status: 200, body: { path: "v1/universes/9/operations/metrics/op1", done: false } },
    {
      status: 200,
      body: {
        done: true,
        response: {
          values: [
            {
              breakdowns: [{ dimension: "Platform", value: "Phone" }],
              dataPoints: [
                { time: "2026-01-01T00:00:00Z", value: 0.1 },
                { time: "2026-01-02T00:00:00Z", value: 0.2 },
                { time: "2026-01-03T00:00:00Z", value: 9, status: "NotStatisticallySignificant" },
              ],
            },
          ],
        },
      },
    },
  ];
  const fetchImpl = async (url, init) => {
    calls.push({ url, init });
    const r = replies.shift();
    return { status: r.status, text: async () => JSON.stringify(r.body) };
  };
  const api = client({ key: "k", universeId: 9, fetchImpl, wait: async () => {} });
  const series = await api.query({ metric: "ForwardD1Retention", start: "2026-01-01T00:00:00Z", end: "2026-01-04T00:00:00Z", breakdown: ["Platform"] });
  assert.equal(calls[0].url, "https://apis.roblox.com/analytics-query-api/v1/universes/9/metrics");
  assert.equal(calls[0].init.headers["x-api-key"], "k");
  assert.deepEqual(JSON.parse(calls[0].init.body), {
    metric: "ForwardD1Retention",
    granularity: "OneDay",
    startTime: "2026-01-01T00:00:00Z",
    endTime: "2026-01-04T00:00:00Z",
    breakdown: ["Platform"],
  });
  assert.equal(calls[1].url, "https://apis.roblox.com/analytics-query-api/v1/universes/9/operations/metrics/op1");
  assert.equal(calls.length, 3);
  // The untrustworthy point is left out of the mean.
  assert.ok(Math.abs(mean(series[0].dataPoints) - 0.15) < 1e-9);

  const failing = client({
    key: "k",
    universeId: 9,
    wait: async () => {},
    fetchImpl: async () => ({ status: 200, text: async () => JSON.stringify({ done: true, error: { code: 2001, message: "bad granularity" } }) }),
  });
  await assert.rejects(failing.query({ metric: "X", start: "a", end: "b" }), /2001: bad granularity/);
  const locked = client({ key: "k", universeId: 9, fetchImpl: async () => ({ status: 403, text: async () => "{}" }) });
  await assert.rejects(locked.query({ metric: "X", start: "a", end: "b" }), /universe\.analytics:read/);
  assert.throws(() => client({ key: null, universeId: 9 }), /ROBLOX_API_KEY/);

  const bench = readBenchmark({
    result: {
      values: [
        { breakdownValue: [{ dimension: "Percentile", value: "50" }], dataPoints: [{ value: 0.12, metadata: { benchmarkType: "BENCHMARK_TYPE_GENRE" } }] },
        { breakdownValue: [{ dimension: "Percentile", value: "90" }], dataPoints: [{ value: 0.19 }] },
      ],
    },
    objective: "BENCHMARK_OBJECTIVE_MAXIMIZE",
  });
  assert.deepEqual([bench.p50, bench.p90, bench.type], [0.12, 0.19, "BENCHMARK_TYPE_GENRE"]);
  assert.equal(verdict(0.2, bench), "top");
  assert.equal(verdict(0.15, bench), "ok");
  assert.equal(verdict(0.05, bench), "low");
  assert.equal(verdict(0.05, { p10: 0.03, p50: 0.1 }, true), "ok"); // lower is better
  assert.equal(verdict(0.02, { p10: 0.03, p50: 0.1 }, true), "top");
  assert.equal(verdict(0.3, { p10: 0.03, p50: 0.1 }, true), "low");
  assert.equal(verdict(0.3, readBenchmark({ result: {} })), null);
  assert.equal(format(0.1234, "pct"), "12%");
  assert.equal(format(0.016, "pct"), "1.6%");
  assert.equal(dayStart(1, Date.parse("2026-12-11T15:00:00Z")), "2026-12-10T00:00:00Z");
});

test("analytics: the API key comes from the environment or .env, never required to be committed", () => {
  assert.equal(apiKey({ ROBLOX_API_KEY: "env-key" }, "/nonexistent"), "env-key");
  const dir = mkdtempSync(join(tmpdir(), "bloxkit-env-"));
  try {
    writeFileSync(join(dir, ".env"), 'OTHER=1\nROBLOX_API_KEY="file-key"\n');
    assert.equal(apiKey({}, dir), "file-key");
    assert.equal(apiKey({}, "/nonexistent"), null);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
  assert.match(readFileSync(join(ROOT, ".gitignore"), "utf8"), /^\.env$/m);
});

test("launch: Config's Robux ids, and the checks a game's page and code get", async () => {
  assert.deepEqual(configIds("return {\n\tpasses = { vip = 123, x2 = 0 }, -- VIP\n\tproducts = { skip = 45 },\n}"), {
    passes: { vip: 123, x2: 0 },
    products: { skip: 45 },
  });
  assert.deepEqual(configIds("return { coins = 1 }"), { passes: {}, products: {} });
  const root = mkdtempSync(join(tmpdir(), "bloxkit-launch-"));
  try {
    const dir = join(root, "gem");
    cpSync(join(ROOT, "tools", "templates", "blank"), dir, { recursive: true });
    const gameFile = join(dir, "game.json");
    const game = JSON.parse(readFileSync(gameFile, "utf8"));
    writeFileSync(gameFile, JSON.stringify({ ...game, place: { placeId: 1, universeId: 2 } }));
    writeFileSync(join(dir, "src", "shared", "Config.luau"), "return { passes = { vip = 7 }, products = { skip = 0 } }");
    const roblox = {
      games: async () => [{ name: "Gem Hunt", description: "Dig for gems with friends, sell them, open new caves.", genreL1: "Simulation", copyable: true }],
      media: async () => ({ icon: "x", screenshots: [] }),
      gamePasses: async () => [{ id: 7, name: "VIP", price: 249, forSale: true }],
      developerProducts: async () => [],
    };
    const rows = await checks(dir, { roblox, key: null });
    const result = (what) => rows.find((r) => r[1] === what)?.[0];
    assert.equal(result("copying off"), "FAIL");
    assert.equal(result("thumbnails"), "FAIL");
    assert.equal(result("icon"), "PASS");
    assert.equal(result("passes.vip"), "PASS");
    assert.equal(result("products.skip"), "WARN");
    assert.equal(result("analytics API key"), "WARN");
    assert.equal(result("onboarding funnel"), "WARN");
    // The test games say so, and launch refuses them.
    assert.equal((await checks(join(ROOT, "games", "miner"), { roblox, key: "k" }))[0][1], "a test game");
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});
