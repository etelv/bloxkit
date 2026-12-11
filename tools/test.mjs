#!/usr/bin/env node
// The kit's tests, run inside the open Studio (Edit mode):
//   1. sync round trip: tools/fixtures/sync is pushed in and read back; every script must match its file byte
//      for byte, with the right class, name and place in the tree.
//   2. kit specs: kit/tests/*.spec.luau (see kit/tests/Test.luau), run against the real engine.
// Both clean up after themselves. The Node tools have their own tests: npm run test:tools.
//   node tools/test.mjs [spec filter]
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { ROOT, withStudio } from "./studio.mjs";
import { mappings, sync } from "./sync.mjs";

const filter = process.argv[2];

// The fixture's scripts as { path: [className, source] }, from the same reader sync uses.
function expected() {
  const out = {};
  const walk = (node, path) => {
    const here = `${path}.${node.name}`;
    if (node.source != null) out[here] = [node.className, node.source];
    else out[here] = [node.className, null];
    for (const child of node.children) walk(child, here);
  };
  for (const m of mappings(join(ROOT, "tools", "fixtures", "sync"))) {
    walk(m.node, m.target.slice(0, -1).map((t) => t.name).join("."));
  }
  return out;
}

const READ_BACK = `
local HttpService = game:GetService("HttpService")
local out = {}
local root = game:GetService("ServerStorage").Nested.SyncFixture
local function walk(inst, path)
	local here = path .. "." .. inst.Name
	out[here] = { inst.ClassName, if inst:IsA("LuaSourceContainer") then (inst :: any).Source else nil }
	for _, child in inst:GetChildren() do
		walk(child, here)
	end
end
walk(root, "ServerStorage.Nested")
game:GetService("ServerStorage").Nested:Destroy()
return HttpService:JSONEncode(out)
`;

await withStudio(async (studio) => {
  const state = await studio.call("get_studio_state");
  if (!/Current Studio Mode: Edit/.test(state)) throw new Error("Studio must be in Edit mode (stop the playtest)");
  let failed = false;

  if (!filter) {
    await sync(studio, join(ROOT, "tools", "fixtures", "sync"), { quiet: true });
    const got = JSON.parse(await studio.luau(READ_BACK, "Edit"));
    const want = expected();
    const problems = [];
    for (const [path, [className, source]] of Object.entries(want)) {
      const actual = got[path];
      if (!actual) problems.push(`${path}: missing`);
      else if (actual[0] !== className) problems.push(`${path}: ${actual[0]}, expected ${className}`);
      else if ((actual[1] ?? null) !== source) problems.push(`${path}: source differs`);
    }
    for (const path of Object.keys(got)) if (!want[path]) problems.push(`${path}: unexpected`);
    if (problems.length) {
      failed = true;
      console.log(`FAIL sync round trip:\n  ${problems.join("\n  ")}`);
    } else {
      console.log(`PASS sync round trip (${Object.keys(want).length} instances)`);
    }
  }

  await sync(studio, join(ROOT, "kit", "kit.project.json"), { quiet: true });
  const report = await studio.luau(
    `local folder = game:GetService("ServerStorage").KitTests
local report = require(folder.Test).runAll(folder, ${filter ? JSON.stringify(filter) : "nil"})
folder:Destroy()
return report`,
    "Edit",
  );
  console.log(report.trim());
  if (/^FAIL/m.test(report)) failed = true;
  process.exitCode = failed ? 1 : 0;
});
