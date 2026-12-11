#!/usr/bin/env node
// Plays the game on simulated devices (Studio's Device Simulator): for each device it switches the simulator,
// starts a playtest, runs any --client checks (e.g. one that opens a panel), then tools/checks/ui.client.luau
// (off-screen, spilling out, overlapping, under the touch controls, tiny text), screenshots, stops, and finally
// resets the simulator.
//   node tools/device.mjs ["iPhone" "iPad" ...] [--portrait] [--client <check.luau>]...
// Device names match loosely ("iPhone" picks the newest iPhone). Default: the newest phone and tablet.
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { ROOT, saveImages, withStudio } from "./studio.mjs";

const args = process.argv.slice(2);
// Extra checks run first (one can open a panel), then the UI check measures what's on screen.
const checks = [...args.flatMap((a, i) => (args[i - 1] === "--client" ? [a] : [])), join(ROOT, "tools", "checks", "ui.client.luau")];
const wanted = args.filter((a, i) => !a.startsWith("--") && args[i - 1] !== "--client");
const portrait = args.includes("--portrait");
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

// Picks a device by loose name: the matching one with the highest generation number ("17" over "16").
const PICK = (query) => `
local svc = game:GetService("StudioDeviceSimulatorService")
local want = ${JSON.stringify(query.toLowerCase())}
local best, bestGen, bestName
for _, id in svc:GetDeviceListAsync() do
	local info = svc:GetDeviceInfoAsync(id)
	local name = string.lower(info.Name)
	local kind = string.lower(tostring(info.Type or ""))
	if string.find(name, want, 1, true) or kind == want then
		local gen = tonumber(string.match(info.Name, "(%d+)")) or 0
		if string.find(name, "pro") then gen += 0.5 end
		if not best or gen > bestGen then
			best, bestGen, bestName = id, gen, info.Name
		end
	end
end
if not best then return "MISSING" end
svc:SetDeviceAsync(best)
task.wait(0.3)
-- Only phones and tablets turn; for a console or desktop this fails, and that's fine.
pcall(function()
	svc:SetOrientationAsync(Enum.ScreenOrientation.${portrait ? "Portrait" : "LandscapeLeft"})
	task.wait(0.3)
end)
return bestName
`;

await withStudio(async (studio) => {
  if (!/Current Studio Mode: Edit/.test(await studio.call("get_studio_state"))) {
    throw new Error("Studio must be in Edit mode (stop the playtest)");
  }
  let failed = false;
  try {
    for (const query of wanted.length ? wanted : ["iPhone", "iPad"]) {
      const name = (await studio.luau(PICK(query), "Edit")).trim();
      if (name === "MISSING") {
        console.log(`${query}: no such device in the simulator`);
        failed = true;
        continue;
      }
      await studio.luau(`workspace:SetAttribute("TestRun", "${Date.now().toString(36)}")`, "Edit"); // a test run: silent, and saves to a throwaway store
      await studio.call("start_stop_play", { is_start: true });
      for (let i = 0; i < 60 && !/Client/.test(await studio.call("get_studio_state")); i++) await sleep(1000);
      await sleep(4000);
      for (const check of checks) {
        const result = (await studio.luau(readFileSync(check, "utf8"), "Client").catch((e) => `FAIL threw: ${e.message}`)).trim();
        console.log(`${name}: ${result}`);
        if (/^FAIL/.test(result)) failed = true;
      }
      const { images } = await studio.full("screen_capture", { capture_id: `device_${Date.now()}` });
      for (const path of saveImages(images, `device-${name.replace(/\W+/g, "-")}`)) console.log(`${name}: screenshot ${path}`);
      await studio.call("start_stop_play", { is_start: false });
      for (let i = 0; i < 20 && !/Current Studio Mode: Edit/.test(await studio.call("get_studio_state")); i++) await sleep(500);
    }
  } finally {
    await studio.luau(
      `workspace:SetAttribute("TestRun", nil) pcall(function() game:GetService("StudioDeviceSimulatorService"):StopSimulationAsync() end) return "reset"`,
      "Edit",
    );
    console.log("Studio's viewport reset to default");
  }
  if (failed) process.exitCode = 1;
});
