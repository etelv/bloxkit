-- Device check helper: opens the upgrades panel (through its "Open" attribute, which Upgrades.luau watches; a
-- check can't call the game's own module), so tools/checks/ui.client.luau measures it on each device.
--   npm run device -- iPhone iPad --client games/miner/tests/ui/upgrades-open.client.luau
local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
playerGui:WaitForChild("Upgrades"):SetAttribute("Open", true)
task.wait(0.8)
return "PASS upgrades open"
