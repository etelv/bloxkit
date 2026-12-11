-- Economy: upgrade curves, buying levels, earning and spending on top of Data (MockStore), with bad arguments
-- of every kind, since they often come straight from a remote.
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local Test = require(script.Parent.Test)
local MockStore = require(script.Parent.MockStore)

local UPGRADES = {
	power = { name = "Pickaxe", base = 1, step = 1, cost = 15, growth = 1.55, max = 3 },
	capacity = { base = 15, step = 10, cost = 20, growth = 1.45 },
}

return function(test, expect)
	-- A fresh Economy on its own Data and MockStore, with a loaded player holding `coins`.
	local function setup(coins: number?)
		local store = MockStore.new()
		local Data = Test.fresh(ServerScriptService.KitServer.Data)
		Data.configure({
			dataStore = store,
			jobId = "A",
			retryDelay = 0,
			template = { coins = 0, levels = { power = 1, capacity = 1 } },
		})
		local player = { UserId = 3, Name = "Spender", Parent = Players } :: any
		Data.load(player)
		Data.update(player, function(d)
			d.coins = coins or 0
		end)
		local Economy = Test.fresh(ServerScriptService.KitServer.Economy)
		Economy.configure({ upgrades = UPGRADES, data = Data })
		return Economy, Data, player, store
	end

	test("value: base + step * (level - 1), clamped to 1..max", function()
		local Economy = setup()
		expect(Economy.value("power", 1)).toBe(1)
		expect(Economy.value("power", 3)).toBe(3)
		expect(Economy.value("capacity", 4)).toBe(45)
		expect(Economy.value("power", 99)).toBe(3)
		expect(Economy.value("power", 0)).toBe(1)
		expect(Economy.value("power", 0 / 0)).toBe(1)
	end)

	test("cost: floor(cost * growth ^ (level - 1)), nil at the max", function()
		local Economy = setup()
		expect(Economy.cost("power", 1)).toBe(15)
		expect(Economy.cost("power", 2)).toBe(23) -- 15 * 1.55 = 23.25
		expect(Economy.cost("capacity", 3)).toBe(42) -- 20 * 1.45^2 = 42.05
		expect(Economy.cost("power", 3)).toBeNil()
		expect(Economy.cost("capacity", 1000)).toBeTruthy() -- no max
	end)

	test("value and cost of an unknown upgrade error", function()
		local Economy = setup()
		expect((pcall(Economy.value, "speed", 1))).toBe(false)
		expect((pcall(Economy.cost, "speed", 1))).toBe(false)
	end)

	test("level: 1 by default, read from data, repaired when corrupt", function()
		local Economy, Data, player = setup()
		expect(Economy.level(player, "power")).toBe(1)
		Data.update(player, function(d)
			d.levels.power = 2
			d.levels.capacity = "lots"
		end)
		expect(Economy.level(player, "power")).toBe(2)
		expect(Economy.level(player, "capacity")).toBe(1)
		expect(Economy.level(player, "nothing")).toBe(1)
		expect(Economy.level({ UserId = 99 } :: any, "power")).toBe(1)
	end)

	test("buyUpgrade takes the price and raises the level, and it saves", function()
		local Economy, Data, player, store = setup(50)
		local ok, message = Economy.buyUpgrade(player, "power")
		expect(ok).toBe(true)
		expect(message).toBe("Pickaxe is now level 2")
		expect(Data.get(player).coins).toBe(35)
		expect(Economy.level(player, "power")).toBe(2)
		expect(Data.save(player)).toBe(true)
		expect(store.records.player_3.data.levels.power).toBe(2)
		expect(store.records.player_3.data.coins).toBe(35)
	end)

	test("buyUpgrade without enough coins changes nothing", function()
		local Economy, Data, player = setup(14)
		local ok, message = Economy.buyUpgrade(player, "power")
		expect(ok).toBe(false)
		expect(message).toBe("You need 1 more coins for Pickaxe")
		expect(Data.get(player).coins).toBe(14)
		expect(Economy.level(player, "power")).toBe(1)
	end)

	test("buyUpgrade stops at the max", function()
		local Economy, Data, player = setup(1000)
		expect((Economy.buyUpgrade(player, "power"))).toBe(true)
		expect((Economy.buyUpgrade(player, "power"))).toBe(true)
		local ok, message = Economy.buyUpgrade(player, "power")
		expect(ok).toBe(false)
		expect(message).toBe("Pickaxe is maxed out")
		expect(Data.get(player).coins).toBe(1000 - 15 - 23)
		expect(Economy.level(player, "power")).toBe(3)
	end)

	test("buyUpgrade rejects anything that isn't an upgrade id", function()
		local Economy, Data, player = setup(1000)
		for _, bad in { "speed", 1, true, {}, "", "__index" } :: { any } do
			local ok = Economy.buyUpgrade(player, bad)
			expect(ok).toBe(false)
		end
		expect((Economy.buyUpgrade(player, nil :: any))).toBe(false)
		expect(Data.get(player).coins).toBe(1000)
	end)

	test("buyUpgrade for a player whose data isn't loaded", function()
		local Economy = setup(1000)
		expect((Economy.buyUpgrade({ UserId = 99 } :: any, "power"))).toBe(false)
	end)

	test("buyUpgrade with corrupt coins counts them as 0; an upgrade without a name uses its id", function()
		local Economy, Data, player = setup()
		Data.update(player, function(d)
			d.coins = 0 / 0
		end)
		expect((Economy.buyUpgrade(player, "power"))).toBe(false)
		Data.update(player, function(d)
			d.coins = 100
			d.levels = nil
		end)
		local ok, message = Economy.buyUpgrade(player, "capacity")
		expect(ok).toBe(true)
		expect(message).toBe("capacity is now level 2")
		expect(Data.get(player).levels.capacity).toBe(2)
	end)

	test("earn adds whole coins and refuses bad amounts", function()
		local Economy, Data, player = setup(10)
		expect(Economy.earn(player, 5)).toBe(true)
		expect(Economy.earn(player, 2.9)).toBe(true)
		expect(Data.get(player).coins).toBe(17)
		for _, bad in { 0, -5, 0.5, 0 / 0, math.huge, -math.huge, "5", {} } :: { any } do
			expect(Economy.earn(player, bad)).toBe(false)
		end
		expect(Economy.earn(player, nil :: any)).toBe(false)
		expect(Data.get(player).coins).toBe(17)
		expect(Economy.earn({ UserId = 99 } :: any, 5)).toBe(false)
	end)

	test("spend takes coins only when there are enough", function()
		local Economy, Data, player = setup(100)
		expect(Economy.spend(player, 40)).toBe(true)
		expect(Economy.coins(player)).toBe(60)
		expect(Economy.spend(player, 61)).toBe(false)
		expect(Economy.spend(player, 59.5)).toBe(true) -- rounded up to 60
		expect(Data.get(player).coins).toBe(0)
		expect(Economy.spend(player, 0)).toBe(true)
		expect(Data.get(player).coins).toBe(0)
	end)

	test("spend refuses bad amounts and unloaded players", function()
		local Economy, Data, player = setup(100)
		for _, bad in { -5, 0 / 0, math.huge, -math.huge, "5", {} } :: { any } do
			expect(Economy.spend(player, bad)).toBe(false)
		end
		expect(Economy.spend(player, nil :: any)).toBe(false)
		expect(Data.get(player).coins).toBe(100)
		expect(Economy.spend({ UserId = 99 } :: any, 0)).toBe(false)
		expect(Economy.coins({ UserId = 99 } :: any)).toBe(0)
	end)

	test("configure refuses upgrades with missing or bad numbers", function()
		local Economy = setup()
		local bad = {
			{ x = { base = 1, step = 1, cost = 1 } }, -- no growth
			{ x = { base = 1, step = 1, cost = -1, growth = 1.5 } },
			{ x = { base = 1, step = 1, cost = 1, growth = 0 } },
			{ x = { base = 1, step = 0 / 0, cost = 1, growth = 1.5 } },
			{ x = { base = 1, step = 1, cost = 1, growth = 1.5, max = 0 } },
			{ [1] = { base = 1, step = 1, cost = 1, growth = 1.5 } },
		}
		for _, upgrades in bad do
			expect((pcall(Economy.configure, { upgrades = upgrades }))).toBe(false)
		end
		expect(Economy.value("power", 2)).toBe(2) -- the good config stayed
	end)
end
