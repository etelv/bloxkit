#!/usr/bin/env node
// Candidate store images for a game: Studio screenshots of the built map (in Edit, so no HUD) from views that
// usually make good thumbnails, cropped to Roblox's 16:9 (1920×1080) and, for the hero view, a square icon crop.
// They're starting points to judge and touch up, not finished art: a good thumbnail shows the game's best moment,
// readable on a phone-sized tile (roblox-launch). Studio must be in Edit with the game built (npm run build).
//   npm run thumbnails -- games/<game>
// Views: game.json "thumbnails" ([{ "name", "camera": [x,y,z], "lookAt": [x,y,z] }]) if it has them, else four
// made from the map's bounds and spawn: hero (low, from behind the spawn into the map), action (the middle at
// player height), overview (high three-quarter), depth (from the far end back). Output: captures/<game>-thumbnails/.
import { spawnSync } from "node:child_process";
import { mkdirSync, readFileSync, renameSync } from "node:fs";
import { basename, join } from "node:path";
import { ROOT, saveImages, withStudio } from "./studio.mjs";

const gameDir = process.argv[2];
if (!gameDir) {
  console.error("usage: npm run thumbnails -- games/<game>");
  process.exit(2);
}
const game = JSON.parse(readFileSync(join(ROOT, gameDir, "game.json"), "utf8"));
const name = basename(gameDir);
const out = join(process.env.CAPTURES_DIR ?? join(ROOT, "captures"), `${name}-thumbnails`);
mkdirSync(out, { recursive: true });

// The map's bounds and the spawn, read in Studio, give views that fit any map.
const VIEWS_LUAU = `
local map = workspace:FindFirstChild("Map")
if not map then return "NOMAP" end
local box, size = map:GetBoundingBox()
local spawn = map:FindFirstChildWhichIsA("SpawnLocation", true)
local c = box.Position
local s = if spawn then spawn.Position else c
local long = if size.X > size.Z then Vector3.xAxis else Vector3.zAxis
if (c - s):Dot(long) < 0 then long = -long end
local half = math.max(size.X, size.Z) / 2
local side = long:Cross(Vector3.yAxis)
local function v(p) return { p.X, p.Y, p.Z } end
return game:GetService("HttpService"):JSONEncode({
	{ name = "hero", camera = v(s - long * 22 + Vector3.new(0, 9, 0) + side * 6), lookAt = v(s + long * 40 + Vector3.new(0, 4, 0)) },
	{ name = "action", camera = v(c - long * 14 + side * 6 + Vector3.new(0, 16, 0)), lookAt = v(c + long * 14) },
	{ name = "overview", camera = v(c - long * half * 0.55 + side * half * 0.5 + Vector3.new(0, half * 0.55 + 12, 0)), lookAt = v(c) },
	{ name = "depth", camera = v(c + long * half * 0.85 + Vector3.new(0, 14, 0) - side * 8), lookAt = v(s) },
})`;

function ffmpeg(args) {
  const run = spawnSync("ffmpeg", ["-y", "-loglevel", "error", ...args], { encoding: "utf8" });
  if (run.status !== 0) throw new Error(`ffmpeg: ${run.stderr || run.error?.message}`);
}

await withStudio(async (studio) => {
  const state = await studio.call("get_studio_state");
  if (!/Current Studio Mode: Edit/.test(state)) throw new Error("Studio isn't in Edit mode (stop the playtest first)");
  let views = game.thumbnails;
  if (!views?.length) {
    const json = (await studio.luau(VIEWS_LUAU, "Edit")).trim();
    if (json === "NOMAP") throw new Error(`no Workspace.Map: npm run build -- ${gameDir} first`);
    views = JSON.parse(json);
  }
  for (const view of views) {
    const { images } = await studio.full("screen_capture", {
      capture_id: `thumb_${view.name}_${Date.now()}`,
      camera_position: view.camera,
      look_at_position: view.lookAt,
    });
    const [raw] = saveImages(images, `${name}-thumb-${view.name}-raw`);
    if (!raw) continue;
    const kept = join(out, `${view.name}-raw${raw.slice(raw.lastIndexOf("."))}`);
    renameSync(raw, kept);
    // The largest centred 16:9 crop, scaled to 1920×1080.
    const wide = join(out, `${view.name}-1920x1080.png`);
    ffmpeg(["-i", kept, "-vf", "crop='min(iw,ih*16/9)':'min(ih,iw*9/16)',scale=1920:1080:flags=lanczos", wide]);
    console.log(`${view.name}: ${wide.replace(ROOT + "/", "")}`);
    if (view.name === "hero" || view === views[0]) {
      const icon = join(out, "icon-512.png");
      ffmpeg(["-i", kept, "-vf", "crop='min(iw,ih)':'min(iw,ih)',scale=512:512:flags=lanczos", icon]);
      console.log(`icon: ${icon.replace(ROOT + "/", "")}`);
    }
  }
  console.log("Candidates only: pick, touch up (a character in action, the game's name), then upload in the Creator Dashboard.");
});
