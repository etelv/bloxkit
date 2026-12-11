#!/usr/bin/env node
// Starts a new game: --blank from tools/templates/blank (a ground, a spawn, the kit wired up, one check), or by
// copying an existing game (default tower), renamed, with its place and pitch cleared.
//   node tools/new.mjs <game> [--blank | --from <game>]
import { cpSync, existsSync, readdirSync, readFileSync, statSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { ROOT } from "./studio.mjs";

const args = process.argv.slice(2);
const name = args.find((a, i) => !a.startsWith("--") && args[i - 1] !== "--from");
const blank = args.includes("--blank");
const from = args.includes("--from") ? args[args.indexOf("--from") + 1] : "tower";
if (!name || !/^[a-z0-9-]+$/.test(name)) {
  console.error("usage: new.mjs <game> [--blank | --from <game>]   (game: lowercase letters, digits and dashes)");
  process.exit(2);
}
const src = blank ? join(ROOT, "tools", "templates", "blank") : join(ROOT, "games", from);
const dest = join(ROOT, "games", name);
if (!existsSync(src)) {
  console.error(`no ${blank ? "blank template" : `games/${from}`}`);
  process.exit(1);
}
if (existsSync(dest)) {
  console.error(`games/${name} already exists`);
  process.exit(1);
}

const title = name.split("-").map((w) => w[0].toUpperCase() + w.slice(1)).join(" ");
const store = `${title.replace(/\s/g, "")}_v1`;
cpSync(src, dest, { recursive: true });

if (blank) {
  // Fill in the template's placeholders everywhere.
  const fill = (dir) => {
    for (const entry of readdirSync(dir)) {
      const path = join(dir, entry);
      if (statSync(path).isDirectory()) fill(path);
      else
        writeFileSync(
          path,
          readFileSync(path, "utf8").replaceAll("__TITLE__", title).replaceAll("__NAME__", name).replaceAll("__STORE__", store),
        );
    }
  };
  fill(dest);
  console.log(`games/${name}: a blank game. Next: write its game.json (pitch, loop, systems), its Config, then build it.`);
} else {
  const gameFile = join(dest, "game.json");
  const game = JSON.parse(readFileSync(gameFile, "utf8"));
  game.name = title;
  game.pitch = "";
  game.place = { placeId: 0, universeId: 0 };
  writeFileSync(gameFile, JSON.stringify(game, null, 2) + "\n");
  const projectFile = join(dest, "default.project.json");
  const project = JSON.parse(readFileSync(projectFile, "utf8"));
  project.name = name;
  writeFileSync(projectFile, JSON.stringify(project, null, 2) + "\n");
  console.log(`games/${name}: copied from ${from}. Next: write its game.json (pitch, loop, systems), then change the code.`);
  console.log(`Change dataStore in src/shared/Config.luau (it still has ${from}'s).`);
}
