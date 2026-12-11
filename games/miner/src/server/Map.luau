-- Builds Blox Miner into Workspace.Map from Config: the lobby (spawn, sell pad, upgrade stand; generated models
-- from models/library.json where they're made, parts where not), then the zones
-- in a row along +Z, each a walled pit of ore joined to the next by a short corridor. Zones after the first are
-- closed by a Gate (a force-field wall with an UnlockZone prompt and a sign with the zone's name and price);
-- their walls carry an invisible barrier above the low visible wall, so the gate is the only way in.
-- Run in Edit by `npm run build -- games/miner` (saved with the place); the server builds it only if it's missing.
--
-- Tags it sets (the contract in game.json): Ore (attributes Ore, Zone, MaxHealth), Gate (Zone), SellPad,
-- UpgradeStand (a ProximityPrompt named OpenUpgrades).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Build = require(ServerScriptService.KitServer.Build)
local Models = require(ServerScriptService.KitServer.Models)
local Config = require(ReplicatedStorage.Game.Config)

local Map = {}

local TAG = { Ore = "Ore", Gate = "Gate", SellPad = "SellPad", UpgradeStand = "UpgradeStand" }
local SEED = 7 -- the same map every build
local WALL_T = 2 -- wall thickness
local WALL_H = 4 -- the low wall you see
local BARRIER_H = 16 -- the invisible barrier on top of it reaches this high (no jumping into a locked zone)
local OPENING = 12 -- width of the way into and out of each zone
local GATE_H = 12
local LANE = 7 -- ores keep this far from the middle line, so the walk to the next gate stays clear

-- Each zone's look, by index (the last repeats for any extra zone).
local LOOKS = {
	{
		floor = Color3.fromRGB(176, 146, 104),
		floorMat = Enum.Material.Ground,
		wall = Color3.fromRGB(140, 120, 96),
		accent = Color3.fromRGB(120, 200, 255),
	},
	{
		floor = Color3.fromRGB(122, 88, 70),
		floorMat = Enum.Material.Rock,
		wall = Color3.fromRGB(104, 76, 62),
		accent = Color3.fromRGB(255, 150, 70),
	},
	{
		floor = Color3.fromRGB(62, 52, 84),
		floorMat = Enum.Material.Slate,
		wall = Color3.fromRGB(78, 64, 104),
		accent = Color3.fromRGB(190, 120, 255),
	},
}

local function invisible(props: { [string]: any }): BasePart
	props.Transparency = 1
	props.CanQuery = false
	props.CanTouch = false
	props.CastShadow = false
	return Build.part(props)
end

-- 2500 -> "2,500"
local function commas(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

-- A wall segment standing on the ground at `center` (its Y is ignored), `size.X` by `size.Z`: low and visible,
-- with an optional invisible barrier above it.
local function wall(folder: Instance, center: Vector3, size: Vector3, color: Color3, barrier: boolean)
	Build.part({
		Name = "Wall",
		Size = Vector3.new(size.X, WALL_H, size.Z),
		CFrame = CFrame.new(center.X, WALL_H / 2, center.Z),
		Color = color,
		Material = Enum.Material.Cobblestone,
		Parent = folder,
	})
	if barrier then
		invisible({
			Name = "Barrier",
			Size = Vector3.new(size.X, BARRIER_H - WALL_H, size.Z),
			CFrame = CFrame.new(center.X, (BARRIER_H + WALL_H) / 2, center.Z),
			Parent = folder,
		})
	end
end

-- Two pillars either side of an opening at (x, z) and a sign board across their tops. Returns the board.
local function arch(folder: Instance, x: number, z: number, color: Color3, front: string, back: string): BasePart
	for _, side in { -1, 1 } do
		Build.part({
			Name = "Pillar",
			Size = Vector3.new(WALL_T + 0.5, BARRIER_H, WALL_T + 0.5),
			CFrame = CFrame.new(x + side * (OPENING / 2 + WALL_T / 2), BARRIER_H / 2, z),
			Color = color,
			Material = Enum.Material.Cobblestone,
			Parent = folder,
		})
	end
	-- A little lower than the pillars' tops, so the two top faces don't flicker where they meet.
	local height = BARRIER_H - GATE_H - 0.5
	local board = Build.part({
		Name = "Sign",
		Size = Vector3.new(OPENING + 0.25, height, 1),
		CFrame = CFrame.new(x, GATE_H + height / 2, z),
		Color = Color3.fromRGB(70, 50, 36),
		Material = Enum.Material.WoodPlanks,
		Parent = folder,
	})
	-- Front faces -Z, toward someone walking in; Back faces into the zone.
	Build.label(board, front, { face = Enum.NormalId.Front, pps = 30 })
	Build.label(board, back, { face = Enum.NormalId.Back, pps = 30 })
	return board
end

-- A chunky rock of one ore: the tagged part, plus a smaller chunk welded on as a child (not queryable, so a
-- pointer's raycast always lands on the tagged part).
local function ore(folder: Instance, info: any, zoneId: number, at: Vector3, rng: Random): BasePart
	local crystal = info.material == Enum.Material.Glass
	local size = if crystal
		then Vector3.new(rng:NextNumber(2.2, 2.8), rng:NextNumber(4.4, 5.6), rng:NextNumber(2.2, 2.8))
		else Vector3.new(rng:NextNumber(3.6, 4.6), rng:NextNumber(2.8, 3.6), rng:NextNumber(3.6, 4.6))
	local tilt = math.rad(if crystal then 14 else 8)
	local cf = CFrame.new(at + Vector3.new(0, size.Y / 2 - 0.5, 0))
		* CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0)
		* CFrame.Angles(rng:NextNumber(-tilt, tilt), 0, rng:NextNumber(-tilt, tilt))
	local part = Build.part({
		Name = info.name,
		Size = size,
		CFrame = cf,
		Color = info.color,
		Material = info.material,
		Tags = { TAG.Ore },
		Attributes = { Ore = info.id, Zone = zoneId, MaxHealth = info.health },
		Parent = folder,
	})
	-- Crystals get a smaller glowing shard leaning out; rocks a lump on one side.
	local chunkSize = if crystal
		then Vector3.new(size.X * 0.6, size.Y * 0.6, size.Z * 0.6)
		else Vector3.new(size.X * 0.55, size.Y * 0.6, size.Z * 0.55)
	local lean = math.rad(if crystal then 28 else 10)
	Build.part({
		Name = "Chunk",
		Size = chunkSize,
		CFrame = cf
			* CFrame.new(size.X * 0.42, -size.Y / 2 + chunkSize.Y / 2, size.Z * 0.18)
			* CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, math.pi), -lean),
		Color = if crystal then info.color:Lerp(Color3.new(0, 0, 0), 0.4) else info.color,
		Material = if crystal then Enum.Material.Neon else info.material,
		CanQuery = false,
		CanTouch = false,
		Parent = part,
	})
	return part
end

-- Ores of a zone, picked by weight.
local function picker(zoneId: number, rng: Random): () -> any
	local list, total = {}, 0
	for _, info in Config.ores do
		if info.zone == zoneId then
			table.insert(list, info)
			total += info.weight
		end
	end
	return function()
		local roll = rng:NextNumber(0, total)
		for _, info in list do
			roll -= info.weight
			if roll <= 0 then
				return info
			end
		end
		return list[#list]
	end
end

local function buildLobby(map: Model)
	local lobby = Build.folder("Lobby", map)
	local spawnAt = Config.spawn
	Build.part({
		Class = "SpawnLocation",
		Name = "Spawn",
		Size = Vector3.new(10, 1, 10),
		CFrame = CFrame.lookAt(spawnAt + Vector3.new(0, 0.5, 0), spawnAt + Vector3.new(0, 0.5, 1)),
		Color = Color3.fromRGB(240, 240, 246),
		Material = Enum.Material.SmoothPlastic,
		Neutral = true,
		Duration = 0,
		Parent = lobby,
	})
	-- A path from the spawn to the first zone.
	local firstZ = Config.zones[1].center.Z - Config.zones[1].size.Z / 2
	local pathFrom = spawnAt.Z + 5
	Build.part({
		Name = "Path",
		Size = Vector3.new(OPENING - 2, 0.2, firstZ - pathFrom),
		CFrame = CFrame.new(Config.zones[1].center.X, 0.05, (pathFrom + firstZ) / 2),
		Color = Color3.fromRGB(210, 190, 150),
		Material = Enum.Material.Sand,
		Parent = lobby,
	})

	-- Sell pad: step on it to sell the backpack.
	local sellAt = Config.sellPad
	Build.part({
		Name = "SellRim",
		Size = Vector3.new(12, 0.4, 12),
		CFrame = CFrame.new(sellAt + Vector3.new(0, 0.2, 0)),
		Color = Color3.fromRGB(120, 84, 30),
		Material = Enum.Material.SmoothPlastic,
		Parent = lobby,
	})
	local pad = Build.part({
		Name = "SellPad",
		Size = Vector3.new(10, 0.6, 10),
		CFrame = CFrame.lookAt(sellAt + Vector3.new(0, 0.3, 0), sellAt + Vector3.new(0, 0.3, 1)),
		Color = Color3.fromRGB(255, 200, 60),
		Material = Enum.Material.SmoothPlastic,
		Tags = { TAG.SellPad },
		Parent = lobby,
	})
	Build.label(pad, "SELL 💰", { color = Color3.fromRGB(90, 60, 10) })
	Build.billboard(pad, "SELL", "Step on to sell your ore", Vector2.new(14, 5)).StudsOffset = Vector3.new(0, 7, 0)

	-- Upgrade stand: the market stall model (models/library.json) facing the spawn, with an invisible tagged
	-- counter in front for the prompt, the sign and the guide. Without the model, a counter, awning and pickaxe
	-- built from parts.
	local standAt = Config.upgradeStand
	local facing = CFrame.lookAt(standAt, Vector3.new(spawnAt.X, standAt.Y, spawnAt.Z))
	local stand = Build.model("UpgradeStand", lobby)
	local stall = Models.place("stall", facing, { height = 10, parent = stand, collide = true })
	local counter
	if stall then
		counter = invisible({
			Name = "Counter",
			Size = Vector3.new(8, 3.5, 3),
			CFrame = facing * CFrame.new(0, 1.75, -4.5),
			CanCollide = false,
			Tags = { TAG.UpgradeStand },
			Parent = stand,
		})
	else
		counter = Build.part({
			Name = "Counter",
			Size = Vector3.new(8, 3.5, 3),
			CFrame = facing * CFrame.new(0, 1.75, 0),
			Color = Color3.fromRGB(150, 100, 60),
			Material = Enum.Material.WoodPlanks,
			Tags = { TAG.UpgradeStand },
			Parent = stand,
		})
		for _, side in { -1, 1 } do
			Build.part({
				Name = "Post",
				Size = Vector3.new(0.75, 8, 0.75),
				CFrame = facing * CFrame.new(side * 3.6, 4, 2),
				Color = Color3.fromRGB(110, 74, 44),
				Material = Enum.Material.Wood,
				Parent = stand,
			})
		end
		Build.part({
			Name = "Awning",
			Size = Vector3.new(9.5, 0.5, 5),
			CFrame = facing * CFrame.new(0, 8.2, 0.75) * CFrame.Angles(math.rad(-12), 0, 0),
			Color = Color3.fromRGB(220, 70, 60),
			Material = Enum.Material.Fabric,
			Parent = stand,
		})
		Build.part({
			Name = "PickHandle",
			Size = Vector3.new(0.4, 0.4, 3.2),
			CFrame = facing * CFrame.new(-1.5, 3.7, 0) * CFrame.Angles(0, math.rad(30), 0),
			Color = Color3.fromRGB(120, 80, 45),
			Material = Enum.Material.Wood,
			CanCollide = false,
			Parent = stand,
		})
		Build.part({
			Name = "PickHead",
			Size = Vector3.new(2.6, 0.5, 0.5),
			CFrame = facing * CFrame.new(-1.5, 3.7, 0) * CFrame.Angles(0, math.rad(30), 0) * CFrame.new(0, 0, -1.4),
			Color = Color3.fromRGB(170, 175, 185),
			Material = Enum.Material.Metal,
			CanCollide = false,
			Parent = stand,
		})
	end
	Build.prompt(counter, "OpenUpgrades", "Upgrades", "Pickaxe & Backpack")
	Build.billboard(counter, "UPGRADES", "Press E", Vector2.new(14, 5)).StudsOffset = Vector3.new(0, 9, 0)

	local title = invisible({
		Name = "Title",
		Size = Vector3.one,
		CFrame = CFrame.new(spawnAt + Vector3.new(0, 20, 14)),
		CanCollide = false,
		Parent = lobby,
	})
	Build.billboard(title, "BLOX MINER", "Mine ore, sell it, dig deeper", Vector2.new(34, 10))

	local rng = Random.new(SEED + 1)
	for _, p in
		{
			Vector3.new(-34, 0, -18),
			Vector3.new(34, 0, -20),
			Vector3.new(-46, 0, 8),
			Vector3.new(46, 0, 12),
			Vector3.new(-48, 0, 56),
			Vector3.new(48, 0, 70),
			Vector3.new(-48, 0, 124),
			Vector3.new(48, 0, 112),
			Vector3.new(-48, 0, 188),
			Vector3.new(48, 0, 176),
		}
	do
		local turn = CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
		if
			not Models.place(
				"tree",
				CFrame.new(p) * turn,
				{ height = rng:NextNumber(11, 15), parent = lobby, collide = true }
			)
		then
			Build.tree(p, rng:NextNumber(10, 14), Color3.fromHSV(rng:NextNumber(0.25, 0.36), 0.6, 0.72), lobby)
		end
	end

	-- Around the sell pad: a treasure chest beside it and a furnace behind it, where the ore "goes".
	local sellFacing = spawnAt - Config.sellPad
	Models.place(
		"chest",
		CFrame.lookAt(
			Config.sellPad + Vector3.new(7.5, 0, -5),
			Config.sellPad + Vector3.new(7.5, 0, -5) + sellFacing * Vector3.new(1, 0, 1)
		),
		{ height = 3.6, parent = lobby, collide = true }
	)
	Models.place(
		"furnace",
		CFrame.lookAt(
			Config.sellPad + Vector3.new(11, 0, 4),
			Config.sellPad + Vector3.new(11, 0, 4) + sellFacing * Vector3.new(1, 0, 1)
		),
		{ height = 9, parent = lobby, collide = true }
	)

	-- Boulders, bushes and toadstools along the lobby's edge and the zones' outer walls (decoration only).
	for _, d in
		{
			{ "rock", Vector3.new(-26, 0, -26), 3.5 },
			{ "flowers", Vector3.new(-20, 0, -28), 2.4 },
			{ "rock", Vector3.new(28, 0, -24), 3 },
			{ "flowers", Vector3.new(22, 0, -27), 2.2 },
			{ "mushroom", Vector3.new(-40, 0, -6), 6 },
			{ "flowers", Vector3.new(40, 0, -4), 2.6 },
			{ "rock", Vector3.new(-38, 0, 34), 3.2 },
			{ "rock", Vector3.new(38, 0, 44), 3.6 },
			{ "mushroom", Vector3.new(40, 0, 96), 5 },
			{ "rock", Vector3.new(-38, 0, 104), 3 },
			{ "crystals", Vector3.new(-37, 0, 166), 5 },
			{ "crystals", Vector3.new(37, 0, 182), 6 },
			{ "crystals", Vector3.new(-37, 0, 198), 4.5 },
		}
	do
		Models.place(d[1], CFrame.new(d[2]) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0), {
			height = d[3],
			parent = lobby,
			collide = true,
		})
	end
end

local function buildZone(zones: Instance, index: number, rng: Random): number
	local zone = Config.zones[index]
	local look = LOOKS[math.min(index, #LOOKS)]
	local gated = index > 1
	local last = index == #Config.zones
	local folder = Build.folder("Zone" .. zone.id, zones)
	local c, s = zone.center, zone.size
	local xMin, xMax = c.X - s.X / 2, c.X + s.X / 2
	local zMin, zMax = c.Z - s.Z / 2, c.Z + s.Z / 2

	Build.part({
		Name = "Floor",
		Size = Vector3.new(s.X, 1, s.Z),
		CFrame = CFrame.new(c.X, -0.4, c.Z),
		Color = look.floor,
		Material = look.floorMat,
		Parent = folder,
	})

	-- Walls: the sides run past the corners; near and far are split around the opening (the far one is whole
	-- in the last zone). Zone 1 is open to all, so its walls stay low.
	local walls = Build.folder("Walls", folder)
	local sideLen = s.Z + 2 * WALL_T
	wall(walls, Vector3.new(xMin - WALL_T / 2, 0, c.Z), Vector3.new(WALL_T, 0, sideLen), look.wall, gated)
	wall(walls, Vector3.new(xMax + WALL_T / 2, 0, c.Z), Vector3.new(WALL_T, 0, sideLen), look.wall, gated)
	local segLen = s.X / 2 - OPENING / 2
	for _, z in { zMin - WALL_T / 2, zMax + WALL_T / 2 } do
		if z > c.Z and last then
			wall(walls, Vector3.new(c.X, 0, z), Vector3.new(s.X, 0, WALL_T), look.wall, gated)
		else
			for _, side in { -1, 1 } do
				local x = c.X + side * (OPENING / 2 + segLen / 2)
				wall(walls, Vector3.new(x, 0, z), Vector3.new(segLen, 0, WALL_T), look.wall, gated)
			end
		end
	end

	-- The way in: an arch with the zone's name, and for a locked zone the gate under it.
	local nearZ = zMin - WALL_T / 2
	if gated then
		local price = "💰 " .. commas(zone.price) .. " coins"
		arch(folder, c.X, nearZ, look.wall, zone.name:upper() .. "\n" .. price, zone.name:upper())
		local gate = Build.part({
			Name = "Gate",
			Size = Vector3.new(OPENING, GATE_H, 1),
			CFrame = CFrame.new(c.X, GATE_H / 2, nearZ),
			Color = look.accent,
			Material = Enum.Material.ForceField,
			CastShadow = false,
			Tags = { TAG.Gate },
			Attributes = { Zone = zone.id },
			Parent = folder,
		})
		Build.prompt(gate, "UnlockZone", "Unlock", ("%s (%s coins)"):format(zone.name, commas(zone.price)))
	else
		arch(folder, c.X, nearZ, look.wall, zone.name:upper(), zone.name:upper())
	end

	-- The corridor to the next zone, walled and barred like the zones behind gates.
	local nextZone = Config.zones[index + 1]
	if nextZone then
		local from = zMax + WALL_T
		local to = nextZone.center.Z - nextZone.size.Z / 2 - WALL_T
		local corridor = Build.folder("Corridor", folder)
		Build.part({
			Name = "Floor",
			Size = Vector3.new(OPENING, 1, to - from + 2 * WALL_T),
			CFrame = CFrame.new(c.X, -0.4, (from + to) / 2),
			Color = look.floor,
			Material = look.floorMat,
			Parent = corridor,
		})
		for _, side in { -1, 1 } do
			local x = c.X + side * (OPENING / 2 + WALL_T / 2)
			wall(corridor, Vector3.new(x, 0, (from + to) / 2), Vector3.new(WALL_T, 0, to - from), look.wall, true)
		end
	end

	-- Ores, scattered by weight: inside the walls, off the middle lane, apart from each other.
	local ores = Build.folder("Ores", folder)
	local pick = picker(zone.id, rng)
	local spots: { Vector3 } = {}
	for _ = 1, zone.ores do
		for _ = 1, 40 do
			local p = Vector3.new(rng:NextNumber(xMin + 4, xMax - 4), 0, rng:NextNumber(zMin + 4, zMax - 4))
			local clear = math.abs(p.X - c.X) >= LANE
			for _, other in spots do
				if (p - other).Magnitude < 6 then
					clear = false
					break
				end
			end
			if clear then
				table.insert(spots, p)
				ore(ores, pick(), zone.id, Vector3.new(p.X, 0.1, p.Z), rng)
				break
			end
		end
	end
	return #spots
end

function Map.build(): string
	local old = workspace:FindFirstChild("Map")
	if old then
		old:Destroy()
	end
	for _, name in { "Baseplate", "SpawnLocation" } do
		local default = workspace:FindFirstChild(name)
		if default then
			default:Destroy()
		end
	end
	local map = Build.model("Map")
	local lastZone = Config.zones[#Config.zones]
	local farZ = lastZone.center.Z + lastZone.size.Z / 2 + 30
	local nearZ = Config.spawn.Z - 50
	Build.part({
		Name = "Ground",
		Size = Vector3.new(200, 4, farZ - nearZ),
		CFrame = CFrame.new(0, -2, (farZ + nearZ) / 2),
		Color = Color3.fromRGB(110, 190, 90),
		Material = Enum.Material.Grass,
		Parent = map,
	})
	buildLobby(map)
	task.wait()
	local zones = Build.folder("Zones", map)
	local rng = Random.new(SEED)
	local oreCount = 0
	for index in Config.zones do
		oreCount += buildZone(zones, index, rng)
		task.wait()
	end
	map.Parent = workspace
	Models.tuneAll(map)
	local parts = 0
	for _, d in map:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	return ("Built Miner: %d parts, %d ores in %d zones"):format(parts, oreCount, #Config.zones)
end

return Map
