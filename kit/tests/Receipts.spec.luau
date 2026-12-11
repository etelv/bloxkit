-- Receipts: a purchase is granted once, saved before it's confirmed, and retried when anything is uncertain.
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local Test = require(script.Parent.Test)
local MockStore = require(script.Parent.MockStore)

local GRANTED = Enum.ProductPurchaseDecision.PurchaseGranted
local LATER = Enum.ProductPurchaseDecision.NotProcessedYet

return function(test, expect)
	-- A Receipts with its own Data on a MockStore, a loaded player, and a product that adds 10 coins.
	local function setup()
		local store = MockStore.new()
		local Data = Test.fresh(ServerScriptService.KitServer.Data)
		Data.configure({ dataStore = store, jobId = "A", retryDelay = 0, template = { coins = 0 } })
		local player = { UserId = 7, Name = "Buyer", Parent = Players }
		Data.load(player)
		local Receipts = Test.fresh(ServerScriptService.KitServer.Receipts)
		Receipts.configure({
			data = Data,
			findPlayer = function(id)
				return if id == 7 then player else nil
			end,
		})
		local grants = 0
		Receipts.handle(111, function(p)
			grants += 1
			Data.update(p, function(d)
				d.coins += 10
			end)
			return true
		end)
		return Receipts, Data, store, player, function()
			return grants
		end
	end
	local function receipt(id: string, product: number?)
		return { PlayerId = 7, ProductId = product or 111, PurchaseId = id }
	end

	test("a purchase is granted, recorded and saved before it's confirmed", function()
		local Receipts, Data, store, player = setup()
		expect(Receipts.process(receipt("p1"))).toBe(GRANTED)
		expect(Data.get(player).coins).toBe(10)
		expect(store.records.player_7.data.receipts[1]).toBe("p1")
		expect(store.records.player_7.data.coins).toBe(10)
	end)

	test("the same purchase twice is granted once", function()
		local Receipts, Data, _, player, grants = setup()
		Receipts.process(receipt("p1"))
		expect(Receipts.process(receipt("p1"))).toBe(GRANTED)
		expect(grants()).toBe(1)
		expect(Data.get(player).coins).toBe(10)
	end)

	test("a player who isn't here, or an unknown product, waits", function()
		local Receipts = setup()
		expect(Receipts.process({ PlayerId = 8, ProductId = 111, PurchaseId = "x" })).toBe(LATER)
		expect(Receipts.process(receipt("p2", 999))).toBe(LATER)
	end)

	test("a grant that errors or declines isn't recorded, and is asked again", function()
		local Receipts, Data, _, player = setup()
		Receipts.handle(222, function()
			error("out of stock")
		end)
		Receipts.handle(333, function()
			return false
		end)
		expect(Receipts.process(receipt("e1", 222))).toBe(LATER)
		expect(Receipts.process(receipt("e2", 333))).toBe(LATER)
		expect(Data.get(player).receipts).toBeNil()
	end)

	test("in Studio without DataStore access a purchase is granted unsaved", function()
		local store = MockStore.new()
		store.error = "StudioAccessToApisNotAllowed"
		store.failNext = 1
		local Data = Test.fresh(ServerScriptService.KitServer.Data)
		Data.configure({ dataStore = store, jobId = "A", retryDelay = 0, template = { coins = 0 } })
		local player = { UserId = 7, Name = "Buyer", Parent = Players }
		Data.load(player)
		expect(Data.offline()).toBe(true)
		local Receipts = Test.fresh(ServerScriptService.KitServer.Receipts)
		Receipts.configure({
			data = Data,
			findPlayer = function()
				return player
			end,
		})
		Receipts.handle(111, function()
			return true
		end)
		expect(Receipts.process(receipt("s1"))).toBe(GRANTED)
		expect(Receipts.process(receipt("s1"))).toBe(GRANTED)
	end)

	test("if the save fails it waits, and the retry confirms without granting twice", function()
		local Receipts, Data, store, player, grants = setup()
		store.failNext = 3
		expect(Receipts.process(receipt("p3"))).toBe(LATER)
		expect(Data.get(player).coins).toBe(10)
		expect(Receipts.process(receipt("p3"))).toBe(GRANTED)
		expect(grants()).toBe(1)
		expect(store.records.player_7.data.coins).toBe(10)
	end)
end
