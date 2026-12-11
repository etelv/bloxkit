-- Data: loading, saving, the session lock between servers, retries and failures, against MockStore.
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local Test = require(script.Parent.Test)
local MockStore = require(script.Parent.MockStore)

return function(test, expect)
	local clock = 1000
	local function server(store, job: string)
		local Data = Test.fresh(ServerScriptService.KitServer.Data)
		Data.configure({
			dataStore = store,
			jobId = job,
			retryDelay = 0,
			lockWait = 2,
			lockExpiry = 300,
			template = { coins = 0, owned = {}, nested = { a = 1 } },
			now = function()
				return clock
			end,
			onLockLost = function(player)
				player.lockLost = true
			end,
		})
		return Data
	end
	local function player(id: number?)
		return { UserId = id or 1, Name = "Tester", Parent = Players }
	end

	test("a new player gets the template", function()
		local data = server(MockStore.new(), "A").load(player())
		expect(data.coins).toBe(0)
		expect(data.nested.a).toBe(1)
	end)

	test("saving writes the data and this server's lock", function()
		local store = MockStore.new()
		local Data = server(store, "A")
		local p = player()
		Data.load(p)
		Data.update(p, function(d)
			d.coins = 5
		end)
		expect(Data.save(p)).toBe(true)
		local rec = store.records.player_1
		expect(rec.data.coins).toBe(5)
		expect(rec.lock.job).toBe("A")
	end)

	test("leaving releases the lock, and the next server loads at once", function()
		local store = MockStore.new()
		local A, p = server(store, "A"), player()
		A.load(p)
		A.update(p, function(d)
			d.coins = 9
		end)
		A.save(p, true)
		expect(store.records.player_1.lock).toBeNil()
		local calls = store.calls
		local data = server(store, "B").load(player())
		expect(store.calls - calls).toBe(1)
		expect(data.coins).toBe(9)
	end)

	test("a server waits for a live lock, then takes it over; the old server stops saving", function()
		local store = MockStore.new()
		local A, pa = server(store, "A"), player()
		A.load(pa)
		A.update(pa, function(d)
			d.coins = 3
		end)
		A.save(pa)
		local B, pb = server(store, "B"), player()
		local calls = store.calls
		local data = B.load(pb)
		expect(store.calls - calls).toBe(3) -- two waits, then the takeover
		expect(data.coins).toBe(3)
		expect(store.records.player_1.lock.job).toBe("B")
		A.update(pa, function(d)
			d.coins = 99
		end)
		expect(A.save(pa)).toBe(false)
		expect(pa.lockLost).toBe(true)
		expect(store.records.player_1.data.coins).toBe(3)
	end)

	test("a stale lock is taken over without waiting", function()
		local store = MockStore.new()
		server(store, "A").load(player())
		clock += 301
		local calls = store.calls
		server(store, "B").load(player())
		expect(store.calls - calls).toBe(1)
		expect(store.records.player_1.lock.job).toBe("B")
	end)

	test("records saved before session locks load as data", function()
		local store = MockStore.new()
		store.records.player_1 = { coins = 7, owned = { trail = true } }
		local Data, p = server(store, "A"), player()
		local data = Data.load(p)
		expect(data.coins).toBe(7)
		expect(data.owned.trail).toBe(true)
		Data.save(p)
		expect(store.records.player_1.v).toBe(2)
		expect(store.records.player_1.data.coins).toBe(7)
	end)

	test("a store that fails twice is retried", function()
		local store = MockStore.new()
		store.records.player_1 = { v = 2, data = { coins = 4 } }
		store.failNext = 2
		local data = server(store, "A").load(player())
		expect(data.coins).toBe(4)
	end)

	test("a load that keeps failing never saves over the record", function()
		local store = MockStore.new()
		store.records.player_1 = { v = 2, data = { coins = 50 } }
		store.failNext = 99
		local Data, p = server(store, "A"), player()
		local data = Data.load(p)
		expect(data.coins).toBe(0)
		store.failNext = 0
		Data.update(p, function(d)
			d.coins = 1
		end)
		expect(Data.save(p)).toBe(false)
		expect(store.records.player_1.data.coins).toBe(50)
	end)

	test("without API access it keeps the session's data in memory", function()
		local store = MockStore.new()
		store.error = "StudioAccessToApisNotAllowed: Studio access to APIs is not allowed"
		store.failNext = 1
		local Data, p = server(store, "A"), player()
		local data = Data.load(p)
		expect(data.coins).toBe(0)
		Data.update(p, function(d)
			d.coins = 2
		end)
		expect(Data.get(p).coins).toBe(2)
		expect(Data.save(p)).toBe(false)
	end)

	test("a player who left during the load gets nothing", function()
		local p = player()
		p.Parent = nil
		expect(server(MockStore.new(), "A").load(p)).toBeNil()
	end)
end
