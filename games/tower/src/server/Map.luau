-- Builds Blox Tower into Workspace.Map: a lava sea, the lobby island, then a square spiral of stages climbing
-- up from the island's edge, each starting on a numbered checkpoint pad, and the finish at the top.
-- Run in Edit by `npm run build -- games/tower` (saved with the place); the server builds it only if it's missing.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Build = require(ServerScriptService.KitServer.Build)
local Obby = require(ServerScriptService.KitServer.Obby)
local Models = require(ServerScriptService.KitServer.Models)
local Tags = require(ReplicatedStorage.Kit.Tags)
local Config = require(ReplicatedStorage.Game.Config)
local Zones = require(ReplicatedStorage.Game.Zones)

local Map = {}

local ISLAND_RADIUS = 42
local GROUND = 4 -- the island's top
local LAVA_TOP = -10
local SPAWN = Vector3.new(-18, GROUND, 0)

-- Decoration never blocks play: it's built from its own random stream (so the course stays the same whatever
-- the decor does) and doesn't collide unless it's lobby furniture you'd expect to bump into.
local function onGround(position: Vector3, facing: Vector3?): CFrame
	return CFrame.lookAt(position, position + (facing or Vector3.xAxis) * Vector3.new(1, 0, 1))
end

local function buildWorld(map: Model)
	local lobby = Build.folder("Lobby", map)
	Build.part({
		Name = "Lava",
		Size = Vector3.new(2048, 4, 2048),
		CFrame = CFrame.new(0, -12, 0),
		-- Matte deep orange under a faint glowing skin (below): it glows without flooding the screen, and the
		-- tower's shadows still fall on it. All-Neon lava was too much glow; plain matte too little.
		Color = Color3.fromRGB(232, 82, 14),
		Material = Enum.Material.Plastic,
		Tags = { Tags.Kill },
		Parent = map,
	})
	Build.part({
		Name = "LavaGlow",
		Size = Vector3.new(2048, 0.2, 2048),
		CFrame = CFrame.new(0, LAVA_TOP + 0.15, 0),
		Color = Color3.fromRGB(255, 120, 30),
		Material = Enum.Material.Neon,
		Transparency = 0.82,
		CastShadow = false,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
		Parent = map,
	})
	Build.part({
		Name = "Island",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(8, ISLAND_RADIUS * 2, ISLAND_RADIUS * 2),
		CFrame = CFrame.new(0, GROUND - 4, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(104, 184, 84),
		Material = Enum.Material.Grass,
		Parent = lobby,
	})
	Build.part({
		Name = "Cliff",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(24, ISLAND_RADIUS * 2 - 6, ISLAND_RADIUS * 2 - 6),
		CFrame = CFrame.new(0, GROUND - 16, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(118, 104, 96),
		Material = Enum.Material.Rock,
		Parent = lobby,
	})
	local spawnPos = SPAWN + Vector3.new(0, 0.5, 0)
	local spawn = Build.part({
		Class = "SpawnLocation",
		Name = "Spawn",
		Size = Vector3.new(12, 1, 12),
		CFrame = CFrame.lookAt(spawnPos, spawnPos + Vector3.xAxis),
		Color = Color3.fromRGB(248, 248, 252),
		Material = Enum.Material.SmoothPlastic,
		Neutral = true,
		Duration = 0,
		Parent = lobby,
	})
	Build.label(spawn, "START →", { color = Color3.fromRGB(60, 60, 80) })
	-- A path from the spawn to the first pad.
	Build.part({
		Name = "Path",
		Size = Vector3.new(ISLAND_RADIUS + 12, 0.2, 6),
		CFrame = CFrame.new((ISLAND_RADIUS - 12) / 2 - 6, GROUND + 0.05, 0),
		Color = Color3.fromRGB(236, 214, 160),
		Material = Enum.Material.Sand,
		Parent = lobby,
	})
	local title = Build.part({
		Name = "Title",
		Size = Vector3.one,
		CFrame = CFrame.new(-4, GROUND + 26, 0),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Parent = lobby,
	})
	Build.billboard(title, "BLOX TOWER", ("Climb %d stages to the top"):format(Config.stages), Vector2.new(34, 10))
	local rng = Random.new(Config.seed + 100)
	local spots: { Vector3 } = {}
	-- A free spot on the island: off the path, away from the spawn, the shop corner and earlier props.
	local function spot(minR: number, maxR: number, gap: number): Vector3?
		for _ = 1, 40 do
			local angle = rng:NextNumber(0, 2 * math.pi)
			local r = rng:NextNumber(minR, maxR)
			local p = Vector3.new(math.cos(angle) * r, GROUND, math.sin(angle) * r)
			local clear = math.abs(p.Z) > 6 or p.X < SPAWN.X - 8
			clear = clear and (p - SPAWN).Magnitude > 10 and (p - Vector3.new(-24, GROUND, -24)).Magnitude > 13
			clear = clear and (p - Vector3.new(-6, GROUND, 12)).Magnitude > 7
			for _, other in spots do
				clear = clear and (p - other).Magnitude > gap
			end
			if clear then
				table.insert(spots, p)
				return p
			end
		end
		return nil
	end
	local function scatter(
		id: string,
		count: number,
		minR: number,
		maxR: number,
		gap: number,
		height: () -> number,
		collide: boolean
	)
		for _ = 1, count do
			local p = spot(minR, maxR, gap)
			if p then
				local turn = CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0)
				local placed =
					Models.place(id, CFrame.new(p) * turn, { height = height(), parent = lobby, collide = collide })
				if not placed and id == "tree" then
					Build.tree(p, height(), Color3.fromHSV(rng:NextNumber(0.25, 0.36), 0.6, 0.75), lobby)
				end
			end
		end
	end
	scatter("tree", 9, 24, ISLAND_RADIUS - 6, 9, function()
		return rng:NextNumber(10, 14)
	end, true)
	scatter("rock", 6, 30, ISLAND_RADIUS - 3, 6, function()
		return rng:NextNumber(2.5, 4.5)
	end, true)
	scatter("mushroom", 3, 14, 30, 6, function()
		return rng:NextNumber(5, 8)
	end, true)
	scatter("flowers", 14, 8, ISLAND_RADIUS - 4, 4, function()
		return rng:NextNumber(1.8, 2.8)
	end, false)

	-- The shop stall and its treasure chest, facing the spawn; walk up and press E to shop.
	local stallAt = Vector3.new(-26, GROUND, -24)
	local stall =
		Models.place("stall", onGround(stallAt, SPAWN - stallAt), { height = 11, parent = lobby, collide = true })
	if stall then
		stall.Name = "ShopStall"
		local anchor = Build.part({
			Name = "ShopSpot",
			Size = Vector3.new(1, 1, 1),
			CFrame = CFrame.new(stallAt + (SPAWN - stallAt).Unit * 5 + Vector3.new(0, 3, 0)),
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			Parent = stall,
		})
		Build.prompt(anchor, "OpenShop", "Shop", "Blox Shop")
		Build.billboard(anchor, "SHOP", "Press E", Vector2.new(12, 4)).StudsOffset = Vector3.new(0, 10, 0)
		local chestAt = stallAt + Vector3.new(9, 0, 2)
		Models.place("chest", onGround(chestAt, SPAWN - chestAt), { height = 3.6, parent = lobby, collide = true })
	end

	-- The guide by the path, with tips for new climbers.
	local guideAt = Vector3.new(-6, GROUND, 12)
	local guide =
		Models.place("guide", onGround(guideAt, SPAWN - guideAt), { height = 5.5, parent = lobby, collide = true })
	if guide then
		guide.Name = "Guide"
		local head = guide:FindFirstChild("Head", true) or guide:FindFirstChildWhichIsA("BasePart", true)
		Build.prompt(head, "TalkGuide", "Talk", "Guide Gus")
		Build.billboard(head, "Guide Gus", nil, Vector2.new(8, 1.6)).StudsOffset = Vector3.new(0, 2.5, 0)
	end
	return spawn
end

local function buildFinish(map: Model, at: CFrame)
	local top = at * CFrame.new(0, 0, -(3 + 9))
	local finish = Build.part({
		Name = "Finish",
		Size = Vector3.new(18, 2, 18),
		CFrame = top * CFrame.new(0, -1, 0),
		Color = Obby.GOLD,
		Material = Enum.Material.Foil,
		Tags = { Tags.Finish },
		Parent = map,
	})
	local cup: BasePart
	local trophy = Models.place("trophy", top, { height = 10, parent = map })
	if trophy then
		trophy.Name = "Trophy"
		cup = trophy:FindFirstChildWhichIsA("BasePart", true) :: BasePart
	else
		trophy = Build.model("Trophy", map)
		local function piece(props)
			props.Parent = trophy
			props.CanCollide = false
			props.Color = props.Color or Obby.GOLD
			props.Material = props.Material or Enum.Material.Neon
			return Build.part(props)
		end
		piece({
			Name = "Base",
			Size = Vector3.new(5, 1.5, 5),
			CFrame = top * CFrame.new(0, 0.75, 0),
			Color = Color3.fromRGB(60, 50, 70),
			Material = Enum.Material.Marble,
		})
		piece({
			Name = "Stem",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(4, 1.2, 1.2),
			CFrame = top * CFrame.new(0, 3.5, 0) * CFrame.Angles(0, 0, math.rad(90)),
		})
		cup = piece({
			Name = "Cup",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 5,
			CFrame = top * CFrame.new(0, 7, 0),
		})
		for _, side in { -1, 1 } do
			piece({
				Name = "Handle",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.8, 2.6, 2.6),
				CFrame = top * CFrame.new(side * 2.8, 7.2, 0),
			})
		end
	end
	trophy:AddTag(Tags.Float)
	trophy:SetAttribute("Amplitude", 0.6)
	trophy:SetAttribute("Period", 3)
	trophy:SetAttribute("Spin", 30)
	local light = Instance.new("PointLight")
	light.Color = Obby.GOLD
	light.Range = 24
	light.Brightness = 3
	light.Parent = cup
	Build.billboard(cup, "THE TOP", "Touch the gold to win", Vector2.new(24, 7)).StudsOffset = Vector3.new(0, 9, 0)
	return finish
end

local function setLighting()
	local zone = Config.zones[1]
	Lighting.ClockTime = zone.ambience.clock
	Lighting.Brightness = 2.6
	-- Gentler bloom than the default (1, size 24), which haloed every neon hazard and the whole lava sea;
	-- 0.35 / 12 was too flat (Michele: "turned down too much").
	local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
	if bloom then
		bloom.Intensity = 0.6
		bloom.Size = 18
		bloom.Threshold = 1.8
	end
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		atmosphere.Haze = zone.ambience.haze
		atmosphere.Density = zone.ambience.density
		atmosphere.Color = zone.ambience.color
	end
	pcall(function()
		-- The whole tower is small: stream nothing, so every client has every part and pickup.
		workspace.StreamingEnabled = false
	end)
	-- Phones play sideways only: the HUD and the course are laid out for landscape.
	game:GetService("StarterGui").ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor
end

-- Dresses one stage for its zone, around its pad (padTop: the pad's top, facing the way the path came in; the
-- path leaves to its left, so its right (+X) is outside the spiral, where decor goes).
local function decorate(decor: Folder, n: number, padTop: CFrame, zoneIndex: number, rng: Random)
	Models.place("flag", padTop * CFrame.new(4, 0, -4), { height = 5.5, parent = decor })
	if zoneIndex == 1 then
		-- A little floating meadow islet with a giant mushroom and flowers.
		local islet = padTop * CFrame.new(rng:NextNumber(16, 20), rng:NextNumber(-9, -5), rng:NextNumber(-4, 4))
		Build.part({
			Name = "Islet",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(2.5, 12, 12),
			CFrame = islet * CFrame.new(0, -1.25, 0) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromRGB(110, 190, 86),
			Material = Enum.Material.Grass,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			Parent = decor,
		})
		Build.part({
			Name = "IsletRock",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(10, 8, 10),
			CFrame = islet * CFrame.new(0, -4, 0),
			Color = Color3.fromRGB(120, 106, 96),
			Material = Enum.Material.Rock,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			Parent = decor,
		})
		local turn = CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0)
		Models.place(
			if n % 2 == 0 then "mushroom" else "tree",
			islet * turn,
			{ height = rng:NextNumber(6, 9), parent = decor }
		)
		Models.place("flowers", islet * CFrame.new(3, 0, 2) * turn, { height = 2, parent = decor })
	elseif zoneIndex == 2 then
		-- A glowing basalt rock hanging under the pad, and every other stage a furnace on a basalt islet.
		-- (Pillars from the lava up passed through the meadow stages below.)
		Models.place("spire", padTop * CFrame.new(0, -1, 0) * CFrame.Angles(math.pi, 0, 0), {
			size = Vector3.new(9, 14, 9),
			parent = decor,
		})
		if n % 2 == 0 then
			local islet = padTop * CFrame.new(rng:NextNumber(16, 20), rng:NextNumber(-8, -4), rng:NextNumber(-4, 4))
			Build.part({
				Name = "Ledge",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(2, 11, 11),
				CFrame = islet * CFrame.new(0, -1, 0) * CFrame.Angles(0, 0, math.rad(90)),
				Color = Color3.fromRGB(70, 66, 74),
				Material = Enum.Material.Basalt,
				CanCollide = false,
				CanQuery = false,
				CanTouch = false,
				Parent = decor,
			})
			Models.place("spire", islet * CFrame.new(0, -1.8, 0) * CFrame.Angles(math.pi, 0, 0), {
				size = Vector3.new(10, 12, 10),
				parent = decor,
			})
			Models.place("furnace", onGround(islet.Position, -padTop.RightVector), { height = 9, parent = decor })
		end
	else
		-- A cloud beside the pad (under it, the pad's shadow made it a storm cloud), floating crystals, and now
		-- and then a hot-air balloon drifting by.
		Models.place(
			"cloud",
			padTop * CFrame.new(rng:NextNumber(10, 14), rng:NextNumber(-7, -4), rng:NextNumber(-4, 4)),
			{
				fit = 18,
				parent = decor,
				tags = { Tags.Float },
				attributes = { Amplitude = 0.8, Period = 7 },
			}
		)
		Models.place(
			"crystals",
			padTop * CFrame.new(rng:NextNumber(12, 16), rng:NextNumber(-3, 3), rng:NextNumber(-6, 6)),
			{
				height = 5,
				parent = decor,
				tags = { Tags.Float },
				attributes = { Amplitude = 1.2, Period = 5, Spin = 20 },
			}
		)
		if n % 3 == 0 then
			Models.place(
				"balloon",
				padTop * CFrame.new(rng:NextNumber(26, 34), rng:NextNumber(0, 10), rng:NextNumber(-10, 10)),
				{
					height = 18,
					parent = decor,
					tags = { Tags.Float },
					attributes = { Amplitude = 3, Period = 11, Spin = 4 },
				}
			)
		end
	end
end

-- Builds (or rebuilds) Workspace.Map. Returns a one-line summary.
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

	local rng = Random.new(Config.seed)
	local map = Build.model("Map")
	local stages = Build.folder("Stages", map)
	local checkpoints = Build.folder("Checkpoints", map)
	local coins = Build.folder("Coins", map)
	local decor = Build.folder("Decor", map)
	local decorRng = Random.new(Config.seed + 1)
	Obby.coinTemplate = Models.part("coin")
	if Obby.coinTemplate then
		-- The generated textures came out pale tan from far off: plain shiny gold on the coin's own shape (the star
		-- is in the mesh) reads as a coin at any distance.
		local coin = Obby.coinTemplate :: MeshPart
		coin.TextureID = ""
		coin.Color = Obby.GOLD
		coin.Material = Enum.Material.Foil
	end
	buildWorld(map)

	-- The path leaves the island's edge heading +X; every pad after the first turns it left.
	local at = CFrame.lookAt(Vector3.new(0, GROUND, 0), Vector3.new(1, GROUND, 0)) * CFrame.new(0, 0, -ISLAND_RADIUS)
	for n = 1, Config.stages do
		local zone = Zones.of(n)
		local stage = Build.folder(("Stage%02d"):format(n), stages)
		local padTop = at * CFrame.new(0, 0, -(if n == 1 then 5 else 8))
		local pad = Build.part({
			Class = "SpawnLocation",
			Name = ("Stage%02d"):format(n),
			Size = Vector3.new(10, 1, 10),
			CFrame = padTop * CFrame.new(0, -0.5, 0),
			Color = zone.accent,
			Material = Enum.Material.SmoothPlastic,
			Neutral = false,
			Duration = 0,
			AllowTeamChangeOnTouch = false,
			Tags = { Tags.Checkpoint },
			Attributes = { Stage = n },
			Parent = checkpoints,
		})
		Build.label(pad, tostring(n), { color = Color3.new(1, 1, 1) })
		decorate(decor, n, padTop, select(2, Zones.of(n)), decorRng)

		local heading = if n == 1 then padTop else padTop * CFrame.Angles(0, math.rad(90), 0)
		at = heading * CFrame.new(0, 0, -5)
		local ctx = { parent = stage, coins = coins, rng = rng, level = (n - 1) / (Config.stages - 1), zone = zone }
		local order =
			{ Config.risers[rng:NextInteger(1, #Config.risers)], zone.pieces[rng:NextInteger(1, #zone.pieces)] }
		if rng:NextNumber() < 0.5 then
			order[1], order[2] = order[2], order[1]
		end
		for _, name in order do
			at = Obby.pieces[name](ctx, at)
		end
		task.wait() -- keeps Studio responsive while building in Edit
	end
	buildFinish(map, at)
	setLighting()
	map.Parent = workspace
	Models.tuneAll(map)

	local parts = 0
	for _, d in map:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	return ("Built Blox Tower: %d stages, %d coins, %d parts, top at y=%d"):format(
		Config.stages,
		#coins:GetChildren(),
		parts,
		math.floor(at.Position.Y)
	)
end

return Map
