-- Playtest check (Client): buying an upgrade the way a player does, through the Buy remote. It runs after the
-- server checks (mine.server.luau sells a backpack, so there are coins). A check gets its own copy of every
-- module, so it goes through the live game's remote and attributes, not Economy or Data directly.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Game.Config)
local Check = require(ReplicatedStorage.Kit.Check)
local Curves = require(ReplicatedStorage.Kit.Curves)

local player = Players.LocalPlayer
local buy = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Buy")
local log = {}

local function cost(id: string, level: number): number
	return Curves.cost(Config.upgrades[id], level)
end

-- Nonsense is refused.
for _, bad in { "nope", 42, {} } do
	local ok = buy:InvokeServer(bad)
	if ok then
		return "FAIL Buy accepted " .. tostring(bad)
	end
end
table.insert(log, "refused bad ids")

-- Buy the cheapest upgrade the coins cover; the price, the level and the stat must all move.
local coins = player:GetAttribute("Coins") or 0
local pick
for id in Config.upgrades do
	local level = player:GetAttribute(if id == "power" then "PowerLevel" else "CapacityLevel")
	if cost(id, level) <= coins and (not pick or cost(id, level) < cost(pick, level)) then
		pick = id
	end
end
if not pick then
	return ("FAIL no upgrade affordable with %d coins (did mine.server.luau sell?)"):format(coins)
end
local levelName = if pick == "power" then "PowerLevel" else "CapacityLevel"
local statName = if pick == "power" then "Power" else "Capacity"
local level, stat = player:GetAttribute(levelName), player:GetAttribute(statName)
local ok, message = buy:InvokeServer(pick)
if not ok then
	return "FAIL buying " .. pick .. ": " .. tostring(message)
end
task.wait(0.3)
if player:GetAttribute(levelName) ~= level + 1 then
	return "FAIL " .. levelName .. " didn't go up"
end
if player:GetAttribute("Coins") ~= coins - cost(pick, level) then
	return ("FAIL paid %d, expected %d"):format(coins - player:GetAttribute("Coins"), cost(pick, level))
end
if player:GetAttribute(statName) ~= stat + Config.upgrades[pick].step then
	return "FAIL " .. statName .. " didn't grow by its step"
end
table.insert(log, ("bought %s level %d for %d"):format(pick, level + 1, cost(pick, level)))

-- Without enough coins it's refused, and nothing changes. Earlier checks (the daily reward) may have left plenty,
-- so keep buying the cheapest upgrade until one costs more than what's left.
local function levelOf(id: string): number
	return player:GetAttribute(if id == "power" then "PowerLevel" else "CapacityLevel")
end
local dear
for _ = 1, 30 do
	local poor, cheapest = player:GetAttribute("Coins"), nil
	for id in Config.upgrades do
		if cost(id, levelOf(id)) > poor then
			dear = id
		elseif not cheapest or cost(id, levelOf(id)) < cost(cheapest, levelOf(cheapest)) then
			cheapest = id
		end
	end
	if dear or not cheapest then
		break
	end
	local before = levelOf(cheapest)
	buy:InvokeServer(cheapest)
	Check.waitFor(function()
		return levelOf(cheapest) > before
	end, 2)
end
if not dear then
	return "FAIL never ran short of coins to test a refused purchase"
end
local poorCoins = player:GetAttribute("Coins")
local refused = buy:InvokeServer(dear)
if refused or player:GetAttribute("Coins") ~= poorCoins then
	return "FAIL bought " .. dear .. " without enough coins"
end
table.insert(log, "refused when short")
return "PASS " .. table.concat(log, ", ")
