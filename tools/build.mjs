#!/usr/bin/env node
// Syncs a game's code into Studio, then runs its map build in Edit, so the map is saved with the place and
// visible in Studio. The build module comes from game.json's "build" (an instance path to a ModuleScript
// with a build() function).
//   node tools/build.mjs games/<game> [--save "<version note>"] [--shot]
import { readFileSync } from "node:fs";
import { basename, join } from "node:path";
import { gameModels, readLibrary } from "./library.mjs";
import { saveImages, withStudio } from "./studio.mjs";
import { sync } from "./sync.mjs";

const args = process.argv.slice(2);
const gameDir = args.find((a) => !a.startsWith("--") && !args[args.indexOf(a) - 1]?.startsWith("--save"));
if (!gameDir) {
  console.error('usage: build.mjs games/<game> [--save "<note>"] [--shot]');
  process.exit(2);
}
const game = JSON.parse(readFileSync(join(gameDir, "game.json"), "utf8"));
const saveAt = args.indexOf("--save");

function luaString(s) {
  let eq = "";
  while (s.includes(`]${eq}]`)) eq += "=";
  return `[${eq}[\n${s}]${eq}]`;
}

await withStudio(async (studio) => {
  const state = await studio.call("get_studio_state");
  if (!/Current Studio Mode: Edit/.test(state)) throw new Error(`Studio isn't in Edit mode (stop the playtest first):\n${state}`);
  await studio.luau(`workspace:SetAttribute("TestRun", nil)`, "Edit"); // a --keep playtest's leftover test-run flag
  await sync(studio, gameDir);
  // The game's generated models missing from this place (a new place, or deleted by hand) come back from the
  // model library by their asset ids.
  const library = readLibrary();
  const recipes = {};
  for (const m of gameModels(game, library)) {
    if (library[m.id]) recipes[m.id] = { prompt: library[m.id].request.prompt, ...library[m.id] };
  }
  if (Object.keys(recipes).length) {
    const code = `return require(game:GetService("ServerScriptService").KitServer.Models).restore(game:GetService("HttpService"):JSONDecode(${luaString(JSON.stringify(recipes))}))`;
    console.log((await studio.luau(code, "Edit")).trim());
  }
  if (game.build) {
    const [service, ...rest] = game.build.split(".");
    const path = rest.map((n) => `:WaitForChild(${JSON.stringify(n)})`).join("");
    const result = await studio.luau(`return require(game:GetService(${JSON.stringify(service)})${path}).build()`, "Edit");
    console.log(result.trim());
  }
  if (args.includes("--shot") && game.shot) {
    const { images } = await studio.full("screen_capture", {
      capture_id: `build_${Date.now()}`,
      camera_position: game.shot.camera,
      look_at_position: game.shot.lookAt,
    });
    for (const path of saveImages(images, `${basename(gameDir)}-build`)) console.log(`screenshot: ${path}`);
  }
  if (saveAt >= 0) {
    const notes = args[saveAt + 1];
    console.log((await studio.call("save_place", notes ? { notes } : {})).trim());
  }
});
