#!/usr/bin/env node
// Static check of the kit and every game, before anything reaches Studio, in three passes:
// - luau-lsp: types, unknown members, bad requires. For each game it writes a Rojo-format sourcemap from
//   default.project.json (to the temp dir), so requires like ReplicatedStorage.Kit.Net resolve to the right files.
// - selene (tools/selene.toml): unused variables, shadowing, suspicious code.
// - stylua --check (tools/stylua.toml): formatting; `npm run format` fixes it.
// Needs `sh tools/setup.sh` once.
//   node tools/check.mjs [games/<game>]...     (default: every game)
import { spawnSync } from "node:child_process";
import { existsSync, readdirSync, readFileSync, statSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { basename, join, relative, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { ROOT } from "./studio.mjs";

const LSP = join(ROOT, ".tools", "luau-lsp");
const SELENE = join(ROOT, ".tools", "selene");
const STYLUA = join(ROOT, ".tools", "stylua");
// What selene and stylua look at: all our Luau except the sync fixture, which must stay byte for byte.
export const LUAU_DIRS = ["kit", "games", "tools/checks", "tools/templates"];
const TYPES = join(ROOT, ".tools", "globalTypes.d.luau");

const KINDS = [
  [".server", "Script"],
  [".client", "LocalScript"],
  ["", "ModuleScript"],
];
function scriptKind(file) {
  for (const lang of [".luau", ".lua"]) {
    for (const [suffix, className] of KINDS) {
      if (file.endsWith(suffix + lang)) return { className, name: file.slice(0, -(suffix + lang).length) };
    }
  }
  return null;
}

// A file or folder as a sourcemap node (Rojo's format: name, className, filePaths, children).
function node(path, name) {
  if (statSync(path).isFile()) {
    const kind = scriptKind(basename(path));
    return kind && { name: name ?? kind.name, className: kind.className, filePaths: [relative(ROOT, path)], children: [] };
  }
  const entries = readdirSync(path).filter((e) => !e.startsWith(".")).sort();
  const init = entries.find((e) => /^init(\.server|\.client)?\.luau?$/.test(e));
  const out = { name: name ?? basename(path), className: "Folder", children: [] };
  if (init) {
    out.className = scriptKind(init).className;
    out.filePaths = [relative(ROOT, join(path, init))];
  }
  for (const entry of entries) {
    if (entry === init) continue;
    const child = node(join(path, entry));
    if (child) out.children.push(child);
  }
  return out;
}

export function sourcemap(gameDir) {
  const project = JSON.parse(readFileSync(join(gameDir, "default.project.json"), "utf8"));
  const walk = (tree, name, className) => {
    const out = tree.$path ? node(resolve(gameDir, tree.$path), name) : { name, className: tree.$className ?? className ?? "Folder", children: [] };
    for (const [key, value] of Object.entries(tree)) {
      if (key.startsWith("$") || typeof value !== "object") continue;
      out.children.push(walk(value, key, key));
    }
    return out;
  };
  return walk(project.tree, project.name, "DataModel");
}

function files(dir) {
  return readdirSync(dir, { withFileTypes: true }).flatMap((e) =>
    e.isDirectory() ? files(join(dir, e.name)) : /\.luau?$/.test(e.name) ? [join(dir, e.name)] : [],
  );
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  if (![LSP, TYPES, SELENE, STYLUA].every(existsSync)) {
    console.error("the check's tools aren't all installed: run npm run setup");
    process.exit(2);
  }
  const args = process.argv.slice(2);
  const games = args.length ? args : readdirSync(join(ROOT, "games")).map((g) => join("games", g));
  let failed = false;
  const seen = new Set();
  for (const gameDir of games) {
    const mapPath = join(tmpdir(), `bloxkit-sourcemap-${basename(gameDir)}.json`);
    writeFileSync(mapPath, JSON.stringify(sourcemap(resolve(ROOT, gameDir))));
    // The kit is checked with the first game (it's the same code in every game); each game's own src after.
    // The game's code and its playtest checks (chunks run in the Server or Client, so they're Luau too).
    const testsDir = join(ROOT, gameDir, "tests");
    const targets = [...files(join(ROOT, gameDir, "src")), ...(existsSync(testsDir) ? files(testsDir) : [])];
    if (!seen.has("kit")) {
      targets.push(...files(join(ROOT, "kit")));
      seen.add("kit");
    }
    const result = spawnSync(
      LSP,
      ["analyze", `--sourcemap=${mapPath}`, `--definitions=@roblox=${TYPES}`, "--formatter=plain", ...targets],
      { cwd: ROOT, encoding: "utf8" },
    );
    // A problem is a line with a location plus its indented detail lines; luau-lsp repeats a module's problems
    // for each file that requires it, so keep each one once.
    const out = `${result.stdout}${result.stderr}`.trim();
    const problems = [];
    for (const line of out.split("\n")) {
      if (!line.trim() || /^Using .* sourcemap|^Loaded definitions|^\[(INFO|WARN)\]/i.test(line)) continue;
      if (/^\s/.test(line) && problems.length) problems[problems.length - 1] += `\n${line}`;
      else problems.push(line);
    }
    const unique = [...new Set(problems)];
    problems.length = 0;
    problems.push(...unique);
    console.log(`${gameDir}: ${targets.length} files, ${problems.length ? `${problems.length} problem(s)` : "clean"}`);
    if (problems.length) {
      console.log(problems.map((l) => `  ${l.replace(ROOT + "/", "")}`).join("\n"));
      failed = true;
    }
  }
  // The linter and the formatter over everything (or just the games named, plus the kit).
  const dirs = args.length ? ["kit", ...args] : LUAU_DIRS;
  const lint = spawnSync(SELENE, ["--config", "tools/selene.toml", "--display-style", "quiet", "--no-summary", ...dirs], { cwd: ROOT, encoding: "utf8" });
  const lintOut = `${lint.stdout}${lint.stderr}`.trim();
  console.log(`selene: ${lint.status === 0 && !lintOut ? "clean" : "problems"}`);
  if (lint.status !== 0 || lintOut) {
    console.log(lintOut.replace(/^/gm, "  "));
    failed = true;
  }
  const format = spawnSync(STYLUA, ["--config-path", "tools/stylua.toml", "--check", "--output-format", "summary", ...dirs], { cwd: ROOT, encoding: "utf8" });
  console.log(`stylua: ${format.status === 0 ? "formatted" : "unformatted files (npm run format fixes them)"}`);
  if (format.status !== 0) {
    console.log(`${format.stdout}${format.stderr}`.trim().replace(/^/gm, "  "));
    failed = true;
  }
  process.exitCode = failed ? 1 : 0;
}
