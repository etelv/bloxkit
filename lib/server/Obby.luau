-- The obby kit: pieces of course, each built into ctx.parent from `at` and returning where the path goes on.
-- `at` is a CFrame on the walking surface, at the edge where the piece starts, looking along the path
-- (forward is -Z). Pieces that start over a gap leave it themselves; pieces that start with floor butt onto `at`.
--
-- ctx = { parent = Instance, coins = Instance, rng = Random, level = 0..1 (difficulty), zone = { color, accent, material } }
--
-- Jump budget at default movement (WalkSpeed 16, JumpHeight 7.2): about 8.5 studs flat edge to edge, about 8 when
-- landing 1.5 studs higher. Pieces keep gaps under 6.5 so every stage is beatable without upgrades.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Build = require(script.Parent.Build)
local Tags = require(ReplicatedStorage.Kit.Tags)

local Obby = {}

Obby.KILL = Color3.fromRGB(255, 52, 64)
Obby.GOLD = Color3.fromRGB(255, 200, 44)
Obby.BOUNCE = Color3.fromRGB(64, 255, 140)

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end
Obby.lerp = lerp

Obby.WALK_SPEED = 16
Obby.JUMP_HEIGHT = 7.2
Obby.MARGIN = 1.5 -- studs of slack for players who jump late or land short

-- How far (edge to edge, in studs) a player can jump when landing `rise` studs higher (negative: lower), at
-- default movement, minus a margin. 0 if the rise is out of reach.
function Obby.reach(rise: number, walkSpeed: number?, jumpHeight: number?): number
	local g = workspace.Gravity
	local v = math.sqrt(2 * g * (jumpHeight or Obby.JUMP_HEIGHT))
	local d = v * v - 2 * g * rise
	if d < 0 then
		return 0
	end
	local airtime = (v + math.sqrt(d)) / g
	return math.max(0, (walkSpeed or Obby.WALK_SPEED) * airtime - Obby.MARGIN)
end

-- A platform whose top face is centred on `top`.
function Obby.platform(ctx, top: CFrame, size: Vector3, props: { [string]: any }?): BasePart
	local p: { [string]: any } = {
		Name = "Platform",
		Size = size,
		CFrame = top * CFrame.new(0, -size.Y / 2, 0),
		Color = ctx.zone.color,
		Material = ctx.zone.material,
		Parent = ctx.parent,
	}
	for k, v in (props or {}) :: { [string]: any } do
		p[k] = v
	end
	return Build.part(p)
end

-- A part to clone for coins (e.g. a generated mesh); without one, coins are gold cylinders.
Obby.coinTemplate = nil :: BasePart?

function Obby.coin(ctx, position: Vector3): BasePart
	local template = Obby.coinTemplate
	if template then
		local coin = template:Clone()
		coin.Name = "Coin"
		coin.Size = template.Size * (2.6 / math.max(template.Size.X, template.Size.Y, template.Size.Z))
		-- Generated coins sometimes come lying flat (thinnest along Y): stand those on their edge.
		local flat = template.Size.Y < math.min(template.Size.X, template.Size.Z)
		coin.CFrame = CFrame.new(position) * (if flat then CFrame.Angles(math.rad(90), 0, 0) else CFrame.identity)
		coin.CanCollide = false
		coin.CanQuery = false
		coin.CanTouch = true
		coin.CastShadow = false
		coin:AddTag(Tags.Coin)
		coin:SetAttribute("Value", 1)
		coin.Parent = ctx.coins
		return coin
	end
	return Build.part({
		Name = "Coin",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 2.4, 2.4),
		CFrame = CFrame.new(position),
		Color = Obby.GOLD,
		Material = Enum.Material.Neon,
		CanCollide = false,
		CanQuery = false,
		Tags = { Tags.Coin },
		Attributes = { Value = 1 },
		Parent = ctx.coins,
	})
end

local function above(cf: CFrame, height: number): Vector3
	return (cf * CFrame.new(0, height, 0)).Position
end

local pieces = {}
Obby.pieces = pieces

-- Floating pads to jump between. `rising` makes every pad higher than the last (a riser).
local function jumps(ctx, at: CFrame, rising: boolean): CFrame
	local rng: Random = ctx.rng
	local n = rng:NextInteger(4, 6)
	for i = 1, n do
		local w = lerp(7, 4.5, ctx.level)
		local gap = lerp(3.5, 6, ctx.level) + rng:NextNumber(-0.5, 0.5)
		local rise = if rising then rng:NextNumber(1.2, 1.6) else rng:NextNumber(-0.5, 1)
		local top = at * CFrame.new(rng:NextNumber(-2, 2), rise, -(gap + w / 2))
		Obby.platform(ctx, top, Vector3.new(w, 1.5, w), { Name = "Pad" })
		if i % 2 == 0 then
			Obby.coin(ctx, above(top, 3))
		end
		at = top * CFrame.new(0, 0, -w / 2)
	end
	return at
end

function pieces.jumps(ctx, at)
	return jumps(ctx, at, false)
end

function pieces.steps(ctx, at)
	return jumps(ctx, at, true)
end

-- A runway crossed by glowing kill stripes to hop over.
function pieces.stripes(ctx, at: CFrame): CFrame
	local rng: Random = ctx.rng
	local n = rng:NextInteger(3, 5)
	local width = lerp(10, 6, ctx.level)
	local spacing = lerp(9, 7.5, ctx.level)
	local depth = lerp(2.5, 4.5, ctx.level)
	local length = 4 + n * spacing
	Obby.platform(ctx, at * CFrame.new(0, 0, -length / 2), Vector3.new(width, 2, length), { Name = "Runway" })
	for i = 1, n do
		local z = 4 + (i - 0.5) * spacing
		Build.part({
			Name = "KillStripe",
			Size = Vector3.new(width + 0.2, 0.6, depth),
			CFrame = at * CFrame.new(0, 0.3, -z),
			Color = Obby.KILL,
			Material = Enum.Material.Neon,
			Tags = { Tags.Kill },
			Parent = ctx.parent,
		})
		if i < n then
			Obby.coin(ctx, above(at * CFrame.new(0, 0, -(z + spacing / 2)), 2.5))
		end
	end
	return at * CFrame.new(0, 0, -length)
end

-- Platforms that slide back and forth over a gap: ride one across.
function pieces.movers(ctx, at: CFrame): CFrame
	local rng: Random = ctx.rng
	local count = if ctx.level > 0.5 then 2 else 1
	for _ = 1, count do
		local gap, w = 3, 6
		local distance = rng:NextInteger(10, 16)
		local top = at * CFrame.new(0, 0, -(gap + w / 2))
		Obby.platform(ctx, top, Vector3.new(w, 1.2, w), {
			Name = "Mover",
			Color = ctx.zone.accent,
			Material = Enum.Material.SmoothPlastic,
			Tags = { Tags.Mover },
			Attributes = {
				Offset = top.LookVector * distance,
				Period = lerp(5, 3.4, ctx.level),
				Phase = rng:NextNumber(),
			},
		})
		local landing = at * CFrame.new(0, 0, -(gap + w + distance + gap + 3))
		Obby.platform(ctx, landing, Vector3.new(6, 1.5, 6), { Name = "Landing" })
		Obby.coin(ctx, above(landing, 3))
		at = landing * CFrame.new(0, 0, -3)
	end
	return at
end

-- A round floor swept by a spinning kill bar: time a jump over it.
function pieces.spinner(ctx, at: CFrame): CFrame
	local rng: Random = ctx.rng
	local d = 24
	local center = at * CFrame.new(0, 0, -d / 2)
	Build.part({
		Name = "Disc",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2, d, d),
		CFrame = center * CFrame.new(0, -1, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = ctx.zone.color,
		Material = ctx.zone.material,
		Parent = ctx.parent,
	})
	Build.part({
		Name = "Sweeper",
		Size = Vector3.new(d - 2, 1, 1),
		CFrame = center * CFrame.new(0, 1.6, 0),
		Color = Obby.KILL,
		Material = Enum.Material.Neon,
		Tags = { Tags.Spinner, Tags.Kill },
		Attributes = { Speed = lerp(70, 130, ctx.level) * (if rng:NextNumber() < 0.5 then -1 else 1) },
		Parent = ctx.parent,
	})
	Obby.coin(ctx, above(center * CFrame.new(-d / 3, 0, 0), 3))
	Obby.coin(ctx, above(center * CFrame.new(d / 3, 0, 0), 3))
	return at * CFrame.new(0, 0, -d)
end

-- Glass tiles that fade away a moment after you land: keep moving.
function pieces.vanish(ctx, at: CFrame): CFrame
	local rng: Random = ctx.rng
	local n = rng:NextInteger(4, 6)
	for i = 1, n do
		local w = 5
		local top = at * CFrame.new(rng:NextNumber(-1.5, 1.5), 0, -(lerp(2.5, 4, ctx.level) + w / 2))
		Obby.platform(ctx, top, Vector3.new(w, 1, w), {
			Name = "VanishTile",
			Color = ctx.zone.accent,
			Material = Enum.Material.Glass,
			Transparency = 0.15,
			Tags = { Tags.Vanish },
			Attributes = { Delay = lerp(0.6, 0.3, ctx.level), Off = 2.5 },
		})
		if i == math.ceil(n / 2) then
			Obby.coin(ctx, above(top, 3))
		end
		at = top * CFrame.new(0, 0, -w / 2)
	end
	return at
end

-- A truss to climb up to the next level (a riser).
function pieces.truss(ctx, at: CFrame): CFrame
	local rng: Random = ctx.rng
	local h = 2 * rng:NextInteger(5, 8)
	local run = 8
	Obby.platform(ctx, at * CFrame.new(0, 0, -run / 2), Vector3.new(8, 2, run), { Name = "Floor" })
	Build.part({
		Class = "TrussPart",
		Name = "Truss",
		Size = Vector3.new(2, h, 2),
		CFrame = at * CFrame.new(0, h / 2, -(run + 1)),
		Color = ctx.zone.accent,
		Material = Enum.Material.Metal,
		Parent = ctx.parent,
	})
	local top = at * CFrame.new(0, h, -(run + 2 + 3))
	Obby.platform(ctx, top, Vector3.new(6, 1.5, 6), { Name = "Ledge" })
	Obby.coin(ctx, above(top, 3))
	return top * CFrame.new(0, 0, -3)
end

-- A bounce pad that throws you up to a ledge (a riser).
function pieces.bounce(ctx, at: CFrame): CFrame
	local rng: Random = ctx.rng
	local h = rng:NextInteger(8, 12)
	Obby.platform(ctx, at * CFrame.new(0, 0, -4), Vector3.new(8, 2, 8), { Name = "Floor" })
	Build.part({
		Name = "BouncePad",
		Size = Vector3.new(5, 0.4, 5),
		CFrame = at * CFrame.new(0, 0.2, -4),
		Color = Obby.BOUNCE,
		Material = Enum.Material.Neon,
		Tags = { Tags.Bounce },
		Attributes = { Power = math.sqrt(2 * workspace.Gravity * (h + 4)) },
		Parent = ctx.parent,
	})
	Obby.coin(ctx, above(at * CFrame.new(0, 0, -6), h * 0.6))
	local top = at * CFrame.new(0, h, -(8 + 2 + 3))
	Obby.platform(ctx, top, Vector3.new(6, 1.5, 6), { Name = "Ledge" })
	return top * CFrame.new(0, 0, -3)
end

-- A narrow belt that pushes you back the way you came.
function pieces.conveyor(ctx, at: CFrame): CFrame
	local rng: Random = ctx.rng
	local length = rng:NextInteger(18, 26)
	local belt =
		Obby.platform(ctx, at * CFrame.new(0, 0, -length / 2), Vector3.new(lerp(5, 3, ctx.level), 1.5, length), {
			Name = "Conveyor",
			Color = Color3.fromRGB(84, 88, 104),
			Material = Enum.Material.DiamondPlate,
			Tags = { Tags.Conveyor },
			Attributes = { Speed = -lerp(6, 11, ctx.level) },
		})
	belt.AssemblyLinearVelocity = belt.CFrame.LookVector * belt:GetAttribute("Speed")
	Obby.coin(ctx, above(at * CFrame.new(0, 0, -length / 2), 3))
	return at * CFrame.new(0, 0, -length)
end

-- Thin beams zig-zagging left and right.
function pieces.beams(ctx, at: CFrame): CFrame
	local rng: Random = ctx.rng
	local n = rng:NextInteger(3, 5)
	local width = lerp(2.6, 1.6, ctx.level)
	local side = if rng:NextNumber() < 0.5 then 1 else -1
	for _ = 1, n do
		local length = rng:NextInteger(9, 13)
		local yaw = math.rad(30) * side
		local start = at * CFrame.Angles(0, yaw, 0)
		Obby.platform(ctx, start * CFrame.new(0, 0, -length / 2), Vector3.new(width, 1, length), { Name = "Beam" })
		local stop = start * CFrame.new(0, 0, -length)
		Obby.platform(ctx, stop * CFrame.new(0, 0.1, 0), Vector3.new(width + 1, 1.1, width + 1), {
			Name = "Joint",
			Color = ctx.zone.accent,
		})
		Obby.coin(ctx, above(stop, 3))
		at = stop * CFrame.Angles(0, -yaw, 0)
		side = -side
	end
	return at
end

return Obby
