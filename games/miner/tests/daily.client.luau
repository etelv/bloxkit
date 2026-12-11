-- Playtest check (Client): the daily reward through the ClaimDaily remote, as a player claims it. A test run starts
-- with a fresh store, so today's reward is unclaimed: the first claim pays Config.dailyRewards[1] coins and shows
-- streak 1, a second is refused, and the HUD's button goes away.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Check = require(ReplicatedStorage.Kit.Check)
local Config = require(ReplicatedStorage.Game.Config)

local player = Players.LocalPlayer
local claim = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ClaimDaily")
if not Check.waitFor(function()
	return player:GetAttribute("DailyDay") ~= nil
end, 10) then
	return "FAIL no DailyDay attribute: Daily.start didn't run, or the data never loaded"
end
local button = player.PlayerGui:WaitForChild("Hud"):FindFirstChild("DailyButton")
if not button then
	return "FAIL no DailyButton in the HUD"
end
if not Check.waitFor(function()
	return button.Visible
end, 3) then
	return "FAIL the daily button isn't showing for an unclaimed day"
end
local coins = player:GetAttribute("Coins")
local ok, reward, streak = claim:InvokeServer()
if not ok then
	return "FAIL the first claim was refused: " .. tostring(reward)
end
if reward ~= Config.dailyRewards[1] or streak ~= 1 then
	return ("FAIL first claim gave %s at streak %s"):format(tostring(reward), tostring(streak))
end
if not Check.waitFor(function()
	return player:GetAttribute("Coins") == coins + reward
end, 3) then
	return ("FAIL coins went %d -> %d, expected +%d"):format(coins, player:GetAttribute("Coins"), reward)
end
local twice = claim:InvokeServer()
if twice then
	return "FAIL claimed twice in one day"
end
if not Check.waitFor(function()
	return not button.Visible
end, 3) then
	return "FAIL the daily button stayed after claiming"
end
return ("PASS claimed %d coins (streak 1), second claim refused, button gone"):format(reward)
