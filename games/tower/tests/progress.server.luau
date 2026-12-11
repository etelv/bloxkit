-- Playtest check (Server): puts the player's character on pad 1, on 30 coins, on every pad in order and on the
-- finish, and checks the stage, coins and win that each should give.
--   npm run playtest -- --server games/tower/tests/progress.server.luau
local Players = game:GetService("Players")
local Check = require(game:GetService("ReplicatedStorage").Kit.Check)

local waitFor = Check.waitFor

local player = Players:GetPlayers()[1]
if not player then
	return "FAIL no player in the playtest"
end
local function alive(): boolean
	return Check.alive(player)
end
if not waitFor(function()
	return player:GetAttribute("Stage") ~= nil and alive()
end, 15) then
	return "FAIL the player never loaded"
end
local function put(cf: CFrame)
	waitFor(alive, 8)
	player.Character:PivotTo(cf)
end
local function stage(): number
	return player:GetAttribute("Stage")
end

local map = workspace.Map
local log = {}

put(map.Checkpoints.Stage01.CFrame + Vector3.new(0, 3.5, 0))
if not waitFor(function()
	return stage() == 1
end, 4) then
	return "FAIL pad 1 didn't set the stage (stage " .. tostring(stage()) .. ")"
end
table.insert(log, "pad 1")

local coins = map.Coins:GetChildren()
local before = player:GetAttribute("Coins")
for i = 1, 30 do
	put(CFrame.new(coins[i].Position + Vector3.new(0, 1, 0)))
	task.wait(0.25)
end
waitFor(function()
	return player:GetAttribute("Coins") >= before + 30
end, 3)
local got = player:GetAttribute("Coins") - before
if got < 25 then
	return ("FAIL coins: picked up %d of 30"):format(got)
end
table.insert(log, ("%d coins"):format(got))

for n = 2, 24 do
	put(map.Checkpoints[("Stage%02d"):format(n)].CFrame + Vector3.new(0, 3.5, 0))
	waitFor(function()
		return stage() == n
	end, 3)
end
if stage() ~= 24 then
	return "FAIL the pads stopped at stage " .. stage()
end
table.insert(log, "pads 2-24")

local wins = player:GetAttribute("Wins")
put(map.Finish.CFrame + Vector3.new(0, 4, 0))
if not waitFor(function()
	return player:GetAttribute("Wins") == wins + 1 and stage() == 0
end, 4) then
	return "FAIL the finish didn't count a win"
end
table.insert(log, "finish")
return "PASS " .. table.concat(log, ", ")
