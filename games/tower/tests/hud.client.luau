-- Playtest check (Client): the HUD is up, moving parts move on this client, and the shop and skip work.
-- Needs 25+ coins, so run it after progress.server.luau in the same playtest:
--   npm run playtest -- --server games/tower/tests/progress.server.luau --client games/tower/tests/hud.client.luau
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local log = {}

local hud = player.PlayerGui:FindFirstChild("Hud")
if not hud or not hud:FindFirstChild("StageCard") or not player.PlayerGui:FindFirstChild("Shop") then
	return "FAIL the HUD isn't built"
end
table.insert(log, "hud")

-- The race meter has this player's headshot, at their stage.
local meter = hud:FindFirstChild("RaceMeter")
local mine = meter and meter:FindFirstChild("Markers") and meter.Markers:FindFirstChild(player.Name)
if not mine then
	return "FAIL no race meter marker for this player"
end
task.wait(0.5)
local Config = require(ReplicatedStorage.Game.Config)
local expected = 1 - (player:GetAttribute("Stage") or 0) / Config.stages
if math.abs(mine.Position.Y.Scale - expected) > 0.02 then
	return ("FAIL race meter marker at %.2f, expected %.2f"):format(mine.Position.Y.Scale, expected)
end
table.insert(log, "race meter")

local music = game:GetService("SoundService"):FindFirstChild("Music")
if not music or not music.IsPlaying then
	return "FAIL no music playing"
end
local loadStart = os.clock()
while not music.IsLoaded and os.clock() - loadStart < 5 do
	task.wait(0.2)
end
if not music.IsLoaded then
	return "FAIL the music track didn't load (" .. music.SoundId .. ")"
end
table.insert(log, "music")

for _, tag in { "Mover", "Spinner" } do
	local part = CollectionService:GetTagged(tag)[1]
	if part then
		local a = part.CFrame
		task.wait(0.4)
		if
			(part.CFrame.Position - a.Position).Magnitude < 0.01
			and part.CFrame.LookVector:Dot(a.LookVector) > 0.9999
		then
			return "FAIL " .. tag .. " isn't moving on the client"
		end
		table.insert(log, tag:lower() .. " moves")
	end
end

local coins = player:GetAttribute("Coins")
if coins < 25 then
	return ("FAIL needs 25 coins to test the shop and skip, has %d"):format(coins)
end
local ok, message = remotes.Buy:InvokeServer("trail")
if not ok then
	return "FAIL buying the trail: " .. tostring(message)
end
task.wait(0.5)
local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
if not (root and root:FindFirstChild("RainbowTrail")) then
	return "FAIL bought the trail but it isn't on the character"
end
local again = remotes.Buy:InvokeServer("trail")
if again then
	return "FAIL could buy the trail twice"
end
table.insert(log, "shop")

local stage = player:GetAttribute("Stage")
remotes.Skip:FireServer()
local start = os.clock()
while player:GetAttribute("Stage") == stage and os.clock() - start < 3 do
	task.wait(0.1)
end
if player:GetAttribute("Stage") ~= stage + 1 then
	return "FAIL skip didn't move the stage on"
end
table.insert(log, "skip")
return ("PASS %s (coins %d -> %d)"):format(table.concat(log, ", "), coins, player:GetAttribute("Coins"))
