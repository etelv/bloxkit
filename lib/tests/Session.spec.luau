-- Session (a player's join and leave), Curves, Parts, Check and Build.prompt: the kit pieces games used to copy.
-- Session runs against stand-ins for the Players service and Data, with Folders as players.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Signal = require(ReplicatedStorage.Kit.Signal)
local Curves = require(ReplicatedStorage.Kit.Curves)
local Parts = require(ReplicatedStorage.Kit.Parts)
local Check = require(ReplicatedStorage.Kit.Check)
local Build = require(ServerScriptService.KitServer.Build)
local Session = require(ServerScriptService.KitServer.Session)

local function fakePlayer(name: string): Folder
	local p = Instance.new("Folder")
	p.Name = name
	return p
end

return function(test, expect)
	test("Session: loads everyone, shows attributes and columns, updates on change, cleans up", function()
		local early, late, broken = fakePlayer("Early"), fakePlayer("Late"), fakePlayer("Broken")
		local saved = { [early] = { coins = 5, stage = 2, name = "x" }, [late] = { coins = 0, stage = 0, name = "y" } }
		local players = { PlayerAdded = Signal.new(), PlayerRemoving = Signal.new() }
		function players:GetPlayers()
			return { early }
		end
		local data = { changed = Signal.new() }
		function data.load(p)
			return saved[p]
		end
		function data.get(p)
			return saved[p]
		end
		local loaded, left = {}, {}
		Session.start({
			players = players,
			data = data,
			leaderstats = { "Stage", "Coins", "Name" },
			attributes = function(d)
				return { Coins = d.coins, Stage = d.stage, Name = d.name }
			end,
			onLoaded = function(p, d)
				table.insert(loaded, p.Name .. ":" .. d.coins)
			end,
			onLeaving = function(p)
				table.insert(left, p.Name)
			end,
		})
		-- Someone already in, and someone joining after.
		players.PlayerAdded:Fire(late)
		players.PlayerAdded:Fire(broken)
		task.wait()
		expect(early:GetAttribute("Coins")).toBe(5)
		expect(early:GetAttribute("Name")).toBe("x")
		local columns = early:FindFirstChild("leaderstats")
		expect(columns.Stage.Value).toBe(2)
		expect(columns.Coins.Value).toBe(5)
		expect(columns:FindFirstChild("Name") ~= nil).toBe(true) -- a column, though only numbers are shown in it
		expect(late:GetAttribute("Stage")).toBe(0)
		table.sort(loaded)
		expect(table.concat(loaded, ",")).toBe("Early:5,Late:0")
		-- A failed load shows nothing rather than wrong numbers.
		expect(broken:GetAttribute("Coins")).toBeNil()
		-- Every change is shown.
		saved[early].coins = 9
		data.changed:Fire(early, saved[early])
		expect(early:GetAttribute("Coins")).toBe(9)
		expect(columns.Coins.Value).toBe(9)
		players.PlayerRemoving:Fire(late)
		expect(table.concat(left, ",")).toBe("Late")
		for _, p in { early, late, broken } do
			p:Destroy()
		end
	end)

	test("Curves: value and cost match Economy's formulas", function()
		local up = { base = 16, step = 2, cost = 10, growth = 1.5 }
		expect(Curves.value(up, 1)).toBe(16)
		expect(Curves.value(up, 3)).toBe(20)
		expect(Curves.cost(up, 1)).toBe(10)
		expect(Curves.cost(up, 3)).toBe(22)
	end)

	test("Parts.of: the root part and every part inside, nothing else", function()
		local root = Build.part({ Size = Vector3.one })
		Build.part({ Size = Vector3.one, Parent = root })
		local folder = Instance.new("Folder")
		folder.Parent = root
		Build.part({ Size = Vector3.one, Parent = folder })
		expect(#Parts.of(root)).toBe(3)
		local model = Instance.new("Model")
		root.Parent = model
		expect(#Parts.of(model)).toBe(3)
		model:Destroy()
	end)

	test("Check.waitFor: true as soon as it holds, false after the time", function()
		local n = 0
		expect(Check.waitFor(function()
			n += 1
			return n >= 3
		end, 2)).toBe(true)
		local start = os.clock()
		expect(Check.waitFor(function()
			return false
		end, 0.2)).toBe(false)
		expect(os.clock() - start).toBeAtLeast(0.2)
	end)

	test("Build.prompt: instant, E, no line of sight, options override", function()
		local part = Build.part({ Size = Vector3.one })
		local p = Build.prompt(part, "OpenShop", "Shop", "Blox Shop")
		expect(p.Name).toBe("OpenShop")
		expect(p.Parent).toBe(part)
		expect(p.HoldDuration).toBe(0)
		expect(p.KeyboardKeyCode).toBe(Enum.KeyCode.E)
		expect(p.RequiresLineOfSight).toBe(false)
		expect(Build.prompt(part, "Hold", "Hold", "It", { HoldDuration = 0.5 }).HoldDuration).toBe(0.5)
		part:Destroy()
	end)
end
