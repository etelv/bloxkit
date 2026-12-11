#!/usr/bin/env node
// Generates a game's new models (game.json "models" entries that aren't in models/library.json yet) with Studio's
// AI mesh generator, all at once, and files each one in ServerStorage.Models under its id, anchored, where
// Map.build clones it from (KitServer.Models). Each goes into the shared library (tools/library.mjs) with its
// mesh and texture ids, so `npm run build` can restore it in any place and any game can list it by id.
// Models already in the library are skipped; --redo <id> makes one again (every game using it gets the new one).
//   node tools/models.mjs games/<game> [--redo <id>]... [--only <id>]... [--adopt <id>=<Assistant-tag>]...
// --adopt files a model already generated in Studio under that id instead of making it: <tag> is the tag the
// generator put on it (Assistant-…, RBXAI-…) or its path (Workspace.<name>).
// Each generated mesh becomes a permanent asset on the place owner's account.
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { gameModels, readLibrary, writeLibrary } from "./library.mjs";
import { withStudio } from "./studio.mjs";

const args = process.argv.slice(2);
const gameDir = args.find((a, i) => !a.startsWith("--") && !["--redo", "--only", "--adopt"].includes(args[i - 1]));
const listOf = (flag) => args.flatMap((a, i) => (a === flag ? [args[i + 1]] : []));
const redo = new Set(listOf("--redo"));
const only = new Set(listOf("--only"));
const adopt = new Map(listOf("--adopt").map((a) => a.split("=")));
if (!gameDir) {
  console.error("usage: models.mjs games/<game> [--redo <id>] [--only <id>]");
  process.exit(2);
}
const game = JSON.parse(readFileSync(join(gameDir, "game.json"), "utf8"));
const library = readLibrary();
const todo = gameModels(game, library).filter(
  (m) => (only.size ? only.has(m.id) : true) && (redo.has(m.id) || adopt.has(m.id) || !library[m.id]),
);
if (!todo.length) {
  console.log("every model is already made (models/library.json); --redo <id> to make one again");
  process.exit(0);
}
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

// Files the generated model (found by the tag the generator gave it) as ServerStorage.Models.<id> and
// returns its recipe as JSON.
const fileLuau = (tag, id, prompt) => `
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local ServerStorage = game:GetService("ServerStorage")
local model
local target = ${JSON.stringify(tag)}
if string.find(target, "^Workspace%.") then
	-- Avatars come back as a path (Workspace.<name>) rather than a tag.
	model = workspace:FindFirstChild(string.sub(target, 11))
else
	for _, inst in CollectionService:GetTagged(target) do
		if inst:IsA("Model") and not (model and inst:IsDescendantOf(model)) then
			model = inst
		end
	end
end
if not model then return "MISSING" end
local folder = ServerStorage:FindFirstChild("Models")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "Models"
	folder.Parent = ServerStorage
end
local old = folder:FindFirstChild(${JSON.stringify(id)})
if old then old:Destroy() end
model.Name = ${JSON.stringify(id)}
model:SetAttribute("Prompt", ${JSON.stringify(prompt)})
local pivot = model:GetPivot()
local parts = {}
for _, part in model:GetDescendants() do
	if part:IsA("BasePart") then
		part.Anchored = true
		local entry = {
			name = part.Name,
			class = part.ClassName,
			size = { part.Size.X, part.Size.Y, part.Size.Z },
			cframe = { pivot:ToObjectSpace(part.CFrame):GetComponents() },
		}
		if part:IsA("MeshPart") then
			entry.meshId = part.MeshId
			entry.textureId = part.TextureID
		end
		table.insert(parts, entry)
	end
end
model.Parent = folder
local _, size = model:GetBoundingBox()
return HttpService:JSONEncode({ size = { size.X, size.Y, size.Z }, parts = parts })
`;

await withStudio(async (studio) => {
  console.log(`generating ${todo.length}: ${todo.map((m) => m.id).join(", ")}`);
  const jobs = [];
  const finish = async (m, tag) => {
    const recipe = await studio.luau(fileLuau(tag, m.id, m.prompt), "Edit");
    if (recipe.trim() === "MISSING") {
      console.log(`${m.id}: no model tagged ${tag} in the place`);
      return;
    }
    const { id, ...request } = m;
    library[id] = { request, ...JSON.parse(recipe) };
    writeLibrary(library);
    console.log(`${id}: made (${library[id].parts.length} part(s)), in models/library.json`);
  };
  for (const m of todo) {
    if (adopt.has(m.id)) {
      await finish(m, adopt.get(m.id));
      continue;
    }
    const tool = m.kind === "avatar" ? "generate_avatar" : "generate_mesh";
    const params =
      m.kind === "avatar"
        ? { textPrompt: m.prompt, avatarName: m.name ?? m.id, pipelineName: "npc", async: true }
        : {
            textPrompt: m.prompt,
            size: { x: m.size[0], y: m.size[1], z: m.size[2] },
            segmentation: "none",
            maxTriangles: m.triangles ?? 5000,
            async: true,
          };
    const text = await studio.call(tool, params);
    const jobId = text.match(/"?jobId"?\s*[:=]\s*"([^"]+)"/)?.[1];
    if (!jobId) {
      console.log(`${m.id}: didn't start: ${text.slice(0, 300)}`);
      continue;
    }
    jobs.push({ model: m, jobId });
  }
  const started = Date.now();
  for (const job of jobs) {
    let text = "";
    while (Date.now() - started < 20 * 60 * 1000) {
      text = await studio.call("wait_job_finished", { jobId: job.jobId, timeout: 45 });
      if (!/"?status"?\s*[:=]\s*"?Running/i.test(text)) break;
      await sleep(1000);
    }
    const tag = text.match(/Assistant-[0-9a-f-]{36}/)?.[0] ?? text.match(/"avatarPath"\s*:\s*"([^"]+)"/)?.[1];
    if (!/Completed/i.test(text) || !tag) {
      console.log(`${job.model.id}: ${text.slice(0, 400)}`);
      continue;
    }
    await finish(job.model, tag);
  }
});
