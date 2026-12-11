-- Passes, Daily and Funnel: the kit's live-game pieces, against stand-ins for Roblox's services and Data, with
-- Folders as players.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Signal = require(ReplicatedStorage.Kit.Signal)
local Passes = require(ServerScriptService.KitServer.Passes)
local Daily = require(ServerScriptService.KitServer.Daily)
local Funnel = require(ServerScriptService.KitServer.Funnel)

local function fakePlayer(name: string, userId: number): any
	local p = Instance.new("Folder")
	p.Name = name
	p:SetAttribute("UserId", userId)
	return p
end

-- A Data stand-in: get/update/changed/loaded over a table of records.
local function fakeData(records: { [any]: any })
	local data = { changed = Signal.new(), loaded = Signal.new() }
	function data.get(p)
		return records[p]
	end
	function data.update(p, fn)
		local d = records[p]
		if d then
			fn(d)
			data.changed:Fire(p, d)
		end
		return d
	end
	return data
end

return function(test, expect)
	test("Passes: live ownership, trial vs bought, unknown keeps going, purchases re-check", function()
		local owner, trier, stranger, flaky =
			fakePlayer("Owner", 1), fakePlayer("Trier", 2), fakePlayer("Stranger", 3), fakePlayer("Flaky", 4)
		local answers = {
			[owner] = { Owned = true, Active = true },
			[trier] = { Owned = false, Active = true },
			[stranger] = { Owned = false, Active = false },
		}
		local market = { PromptGamePassPurchaseFinished = Signal.new() }
		function market:GetPassOwnershipAsync(player, passId)
			assert(passId == 77, "asked about the wrong pass")
			local answer = answers[player]
			if not answer then
				error("HTTP 500")
			end
			return answer
		end
		function market:UserOwnsGamePassAsync()
			error("HTTP 500")
		end
		local players = { PlayerAdded = Signal.new(), PlayerRemoving = Signal.new() }
		function players:GetPlayers()
			return { owner, trier, stranger, flaky }
		end
		Passes.configure({ marketplace = market, players = players })
		Passes.handle(77, "vip")
		Passes.handle(0, "unmade") -- no id yet: never asked about
		local changes = 0
		Passes.changed:Connect(function()
			changes += 1
		end)
		Passes.start()
		task.wait()
		expect(Passes.has(owner, "vip")).toBe(true)
		expect(Passes.owns(owner, "vip")).toBe(true)
		expect(Passes.has(trier, "vip")).toBe(true) -- a trial gets the perk…
		expect(Passes.owns(trier, "vip")).toBe(false) -- …but nothing permanent
		expect(Passes.has(stranger, "vip")).toBe(false)
		expect(owner:GetAttribute("Pass_vip")).toBe(true)
		expect(stranger:GetAttribute("Pass_vip")).toBe(false)
		-- A failed check is unknown: no attribute, no perk, nothing said.
		expect(flaky:GetAttribute("Pass_vip")).toBeNil()
		expect(Passes.has(owner, "unmade")).toBe(false)
		-- Buying it here re-checks at once.
		answers[stranger] = { Owned = true, Active = true }
		market.PromptGamePassPurchaseFinished:Fire(stranger, 77, true)
		task.wait()
		expect(Passes.owns(stranger, "vip")).toBe(true)
		expect(changes).toBe(4) -- owner, trier, stranger (false), stranger (true)
		for _, p in { owner, trier, stranger, flaky } do
			players.PlayerRemoving:Fire(p)
			p:Destroy()
		end
		Passes.configure({ marketplace = game:GetService("MarketplaceService"), players = game:GetService("Players") })
	end)

	test("Daily: once a day, the streak grows on consecutive days and restarts after a gap", function()
		local p = fakePlayer("Daily", 5)
		local records = { [p] = { coins = 0 } } -- no daily field yet: an old save
		local now = 20000 * 86400 + 3600
		local given = {}
		Daily.configure({
			rewards = { 10, 20, 30 },
			data = fakeData(records),
			now = function()
				return now
			end,
			give = function(_, amount)
				table.insert(given, amount)
				return true
			end,
		})
		local ok, reward, streak = Daily.claim(p)
		expect(ok).toBe(true)
		expect(reward).toBe(10)
		expect(streak).toBe(1)
		expect((Daily.claim(p))).toBe(false) -- same day
		now += 86400 - 3600 -- the next day, just after midnight UTC
		expect(select(2, Daily.claim(p))).toBe(20)
		now += 86400
		expect(select(2, Daily.claim(p))).toBe(30)
		now += 86400
		expect(select(2, Daily.claim(p))).toBe(30) -- past the list: the last reward
		now += 3 * 86400 -- missed two days
		local _, again, restart = Daily.claim(p)
		expect(again).toBe(10)
		expect(restart).toBe(1)
		expect(table.concat(given, ",")).toBe("10,20,30,30,10")
		expect((Daily.claim(fakePlayer("Unloaded", 6)))).toBe(false)
		p:Destroy()
		Daily.configure({ data = false, now = os.time, give = false })
	end)

	test("Funnel: each step once, in order, an early step waits for the ones before it", function()
		local p = fakePlayer("Funnel", 7)
		local records = { [p] = { funnel = 0 } }
		local logged = {}
		Funnel.configure({
			steps = { "Joined", "Hit", "Ore", "Sale" },
			data = fakeData(records),
			log = function(_, n, name)
				table.insert(logged, n .. name)
			end,
		})
		Funnel.step(p, "Joined")
		Funnel.step(p, "Ore") -- done before Hit: held back
		expect(table.concat(logged, ",")).toBe("1Joined")
		Funnel.step(p, "Hit")
		expect(table.concat(logged, ",")).toBe("1Joined,2Hit,3Ore")
		Funnel.step(p, "Hit") -- again: nothing
		Funnel.step(p, "Joined")
		expect(#logged).toBe(3)
		expect(records[p].funnel).toBe(3)
		Funnel.step(p, "Sale")
		expect(records[p].funnel).toBe(4)
		expect(#logged).toBe(4)
		p:Destroy()
		Funnel.configure({ data = false })
	end)
end
