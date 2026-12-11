-- Playtest check (Client): KitClient.Juice on the HUD. The buttons carry their decoration (a 3D edge beside
-- Upgrades and Daily, a shine inside them, a rainbow edge on VIP), all marked "Decoration" so the UI check skips
-- them; a reward popup appears with its rays and leaves by itself; coins flown into the counter are cleaned up.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Check = require(ReplicatedStorage.Kit.Check)
local Juice = require(ReplicatedStorage.KitClient.Juice)

local player = Players.LocalPlayer
local hud = player.PlayerGui:WaitForChild("Hud")
local log = {}

for _, name in { "UpgradesButton", "DailyButton" } do
	local button = hud:FindFirstChild(name, true)
	if not button then
		return "FAIL no " .. name
	end
	local shine = button:FindFirstChild("Shine")
	local depth = button.Parent:FindFirstChild("Depth")
	if not shine or shine:GetAttribute("Decoration") ~= true then
		return "FAIL " .. name .. " has no shine marked as decoration"
	end
	if not depth or depth:GetAttribute("Decoration") ~= true then
		return "FAIL " .. name .. " has no 3D edge marked as decoration"
	end
end
table.insert(log, "edges and shines")
local vip = hud:FindFirstChild("VipButton", true)
if not vip or not vip:FindFirstChild("Rainbow") then
	return "FAIL the VIP button has no rainbow edge"
end
table.insert(log, "VIP rainbow")

-- The reward popup: there, with rays, then gone.
Juice.reward("TEST", "+1 💰", nil, 0.6)
local popup = player.PlayerGui:FindFirstChild("Reward") and player.PlayerGui.Reward:FindFirstChild("Popup")
if not popup or not popup:FindFirstChild("Rays") or not popup:FindFirstChild("Title") then
	return "FAIL the reward popup didn't appear with its rays and title"
end
if not Check.waitFor(function()
	return popup.Parent == nil
end, 2) then
	return "FAIL the reward popup stayed"
end
table.insert(log, "reward popup came and went")

-- Coins flying into the counter: made, then all cleaned up.
local coins = hud:FindFirstChild("Coins")
Juice.fly("💰", 6, Vector2.new(400, 300), coins)
local layer = player.PlayerGui:WaitForChild("JuiceFly", 2)
if not layer or #layer:GetChildren() == 0 then
	return "FAIL no coins flew"
end
if not Check.waitFor(function()
	return #layer:GetChildren() == 0
end, 3) then
	return ("FAIL %d flying coins were left behind"):format(#layer:GetChildren())
end
table.insert(log, "coins flew and landed")
return "PASS " .. table.concat(log, ", ")
