-- Coins and upgrades on top of Data: upgrade curves, buying levels, earning and spending. Server only; every
-- function checks its arguments, since amounts and ids often come from a remote (a client can send anything).
--
--   Economy.configure({ upgrades = { speed = { name = "Shoes", base = 16, step = 2, cost = 10, growth = 1.5, max = 20 } } })
--   Economy.value("speed", 3)          --> 20   (base + step * (level - 1))
--   Economy.cost("speed", 3)           --> 22   (floor(cost * growth ^ (level - 1)): the price of level 3 -> 4)
--   Economy.level(player, "speed")     --> data.levels.speed, or 1
--   Economy.buyUpgrade(player, "speed") --> true, "Shoes is now level 2" | false, why not
--   Economy.earn(player, 25)           --> true when the coins were added
--   Economy.spend(player, 40)          --> true when they had enough and it was taken
--
-- Coins live in data.coins and levels in data.levels[id] (levels start at 1). Everything changes through one
-- Data.update each, with no yield between the check and the change, so two requests can't pass one balance.
-- Coins are whole numbers: earn rounds its amount down, spend rounds it up. A corrupt saved value (NaN, a string)
-- counts as 0 coins or level 1. `max` is the top level (optional); `name` is what messages call the upgrade.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Curves = require(ReplicatedStorage.Kit.Curves)
local Numbers = require(ReplicatedStorage.Kit.Numbers)

export type Upgrade = {
	name: string?,
	base: number,
	step: number,
	cost: number,
	growth: number,
	max: number?,
}

local Economy = {}

local config = {
	upgrades = {} :: { [string]: Upgrade },
	data = require(ServerScriptService.KitServer.Data) :: any,
}

local function finite(n: any): boolean
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

local function upgradeOf(id: any): Upgrade?
	if type(id) ~= "string" then
		return nil
	end
	return config.upgrades[id]
end

local function topLevel(upgrade: Upgrade): number
	return upgrade.max or math.huge
end

-- A level from anywhere (saved data, an argument) made safe: a whole number from 1 to the upgrade's max.
local function cleanLevel(upgrade: Upgrade, level: any): number
	if not finite(level) then
		return 1
	end
	return math.clamp(math.floor(level), 1, topLevel(upgrade))
end

local function coinsIn(data: { [string]: any }): number
	local coins = data.coins
	return if finite(coins) and coins > 0 then coins else 0
end

-- Economy.configure({ upgrades = { [id] = { base, step, cost, growth, max?, name? } }, data = <Data module> }).
-- `data` defaults to KitServer.Data (tests pass their own). Errors on an upgrade with missing or bad numbers.
function Economy.configure(options: { [string]: any })
	if options.upgrades ~= nil then
		assert(type(options.upgrades) == "table", "Economy.configure: upgrades must be a table")
		for id, upgrade in options.upgrades do
			assert(type(id) == "string", "Economy.configure: upgrade ids must be strings")
			assert(type(upgrade) == "table", ("Economy.configure: upgrade %s must be a table"):format(id))
			for _, field in { "base", "step", "cost", "growth" } do
				assert(finite(upgrade[field]), ("Economy.configure: upgrade %s needs a number %s"):format(id, field))
			end
			assert(upgrade.cost >= 0, ("Economy.configure: upgrade %s has a negative cost"):format(id))
			assert(upgrade.growth > 0, ("Economy.configure: upgrade %s needs growth above 0"):format(id))
			assert(
				upgrade.max == nil or (finite(upgrade.max) and upgrade.max >= 1),
				("Economy.configure: upgrade %s needs max of 1 or more"):format(id)
			)
		end
		config.upgrades = options.upgrades
	end
	if options.data ~= nil then
		config.data = options.data
	end
end

-- What an upgrade gives at a level (Kit.Curves, shared with the client). The level is clamped to 1..max.
function Economy.value(id: string, level: number): number
	local upgrade = upgradeOf(id)
	assert(upgrade, ("Economy.value: no upgrade %s"):format(tostring(id)))
	return Curves.value(upgrade, cleanLevel(upgrade, level))
end

-- The price of going from `level` to level + 1 (Kit.Curves). nil at the max level.
function Economy.cost(id: string, level: number): number?
	local upgrade = upgradeOf(id)
	assert(upgrade, ("Economy.cost: no upgrade %s"):format(tostring(id)))
	local at = cleanLevel(upgrade, level)
	if at >= topLevel(upgrade) then
		return nil
	end
	return Curves.cost(upgrade, at)
end

-- A player's level of an upgrade (1 when they have none, their data isn't loaded, or the id is unknown).
function Economy.level(player: Player, id: string): number
	local upgrade = upgradeOf(id)
	local data = config.data.get(player)
	if not upgrade or not data or type(data.levels) ~= "table" then
		return 1
	end
	return cleanLevel(upgrade, data.levels[id])
end

-- A player's coins (0 when their data isn't loaded).
function Economy.coins(player: Player): number
	local data = config.data.get(player)
	return if data then coinsIn(data) else 0
end

-- Buys the next level of an upgrade. Returns (ok, message) for the player to read.
function Economy.buyUpgrade(player: Player, id: string): (boolean, string)
	local upgrade = upgradeOf(id)
	if not upgrade then
		return false, "That's not an upgrade"
	end
	local name = upgrade.name or id
	local Data = config.data
	if not Data.get(player) then
		return false, "Your progress is still loading"
	end
	local bought, message = false, ""
	Data.update(player, function(data)
		local levels = if type(data.levels) == "table" then data.levels else {}
		local level = cleanLevel(upgrade, levels[id])
		local price = Economy.cost(id, level)
		local coins = coinsIn(data)
		if not price then
			message = ("%s is maxed out"):format(name)
		elseif coins < price then
			message = ("You need %s more coins for %s"):format(Numbers.format(price - coins), name)
		else
			data.coins = coins - price
			levels[id] = level + 1
			data.levels = levels
			bought = true
			message = ("%s is now level %d"):format(name, level + 1)
		end
	end)
	return bought, message
end

-- Adds coins (a positive, finite amount, rounded down). Returns whether anything was added.
function Economy.earn(player: Player, amount: number): boolean
	if not finite(amount) or math.floor(amount) <= 0 then
		return false
	end
	local Data = config.data
	if not Data.get(player) then
		return false
	end
	Data.update(player, function(data)
		data.coins = coinsIn(data) + math.floor(amount)
	end)
	return true
end

-- Takes coins if the player has enough (a finite amount of 0 or more, rounded up). Returns whether it did.
function Economy.spend(player: Player, amount: number): boolean
	if not finite(amount) or amount < 0 then
		return false
	end
	local Data = config.data
	local current = Data.get(player)
	if not current then
		return false
	end
	local price = math.ceil(amount)
	if coinsIn(current) < price then
		return false
	end
	if price > 0 then
		Data.update(player, function(data)
			data.coins = coinsIn(data) - price
		end)
	end
	return true
end

return Economy
