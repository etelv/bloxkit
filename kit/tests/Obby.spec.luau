-- Obby: every piece, at every difficulty, over many seeds, stays within what a player can do at default movement:
-- each gap within Obby.reach for its rise, riders can reach movers, risers reach their ledges, belts are walkable.
local ServerScriptService = game:GetService("ServerScriptService")
local Obby = require(ServerScriptService.KitServer.Obby)

local SEEDS = 25
local LEVELS = { 0, 0.25, 0.5, 0.75, 1 }
local START = CFrame.lookAt(Vector3.new(0, 50, 0), Vector3.new(0, 50, -1))

-- Builds a piece and returns its parts in order, in the frame of where it started.
local function build(name: string, seed: number, level: number)
	local folder = Instance.new("Folder")
	local ctx = {
		parent = folder,
		coins = Instance.new("Folder"),
		rng = Random.new(seed),
		level = level,
		zone = { color = Color3.new(1, 1, 1), accent = Color3.new(1, 0, 0), material = Enum.Material.Plastic },
	}
	local stop = Obby.pieces[name](ctx, START)
	local parts = {}
	for _, part in folder:GetChildren() do
		local cf = START:ToObjectSpace(part.CFrame)
		table.insert(parts, { part = part, cf = cf, size = part.Size, top = cf.Y + part.Size.Y / 2 })
	end
	folder:Destroy()
	ctx.coins:Destroy()
	return parts, START:ToObjectSpace(stop)
end

-- Edge-to-edge distance between two axis-aligned footprints (x, z centre and size).
local function gap(a, b, aOffset: Vector3?): number
	local ac = a.cf.Position + (aOffset or Vector3.zero)
	local dx = math.max(0, math.abs(ac.X - b.cf.X) - (a.size.X + b.size.X) / 2)
	local dz = math.max(0, math.abs(ac.Z - b.cf.Z) - (a.size.Z + b.size.Z) / 2)
	return math.sqrt(dx * dx + dz * dz)
end

local origin = { cf = CFrame.new(), size = Vector3.zero, top = 0 }

local function each(fn: (number, number) -> ())
	for seed = 1, SEEDS do
		for _, level in LEVELS do
			fn(seed, level)
		end
	end
end

return function(test, expect)
	test("reach matches the jump physics", function()
		expect(Obby.reach(0)).toBeAtLeast(6.5)
		expect(Obby.reach(0)).toBeAtMost(8.5)
		expect(Obby.reach(5)).toBeAtMost(Obby.reach(0))
		expect(Obby.reach(Obby.JUMP_HEIGHT + 0.1)).toBe(0)
	end)

	for _, name in { "jumps", "steps", "vanish" } do
		test(name .. ": every jump is within reach", function()
			each(function(seed, level)
				local parts = build(name, seed, level)
				local last = origin
				for _, p in parts do
					local g, rise = gap(last, p), p.top - last.top
					if g > Obby.reach(rise) then
						error(
							("seed %d level %.2f: gap %.2f with rise %.2f, reach %.2f"):format(
								seed,
								level,
								g,
								rise,
								Obby.reach(rise)
							)
						)
					end
					last = p
				end
			end)
		end)
	end

	test("movers: you can step on at rest and off at the far end", function()
		each(function(seed, level)
			local parts = build("movers", seed, level)
			local last = origin
			for _, p in parts do
				if p.part.Name == "Mover" then
					expect(gap(last, p)).toBeAtMost(Obby.reach(p.top - last.top))
					last = {
						cf = p.cf,
						size = p.size,
						top = p.top,
						offset = START:VectorToObjectSpace(p.part:GetAttribute("Offset")),
					}
				else
					expect(gap(last, p, last.offset)).toBeAtMost(Obby.reach(p.top - last.top))
					last = p
				end
			end
		end)
	end)

	test("truss: it reaches its ledge, which touches it", function()
		each(function(seed, level)
			local parts = build("truss", seed, level)
			local truss, ledge
			for _, p in parts do
				if p.part.Name == "Truss" then
					truss = p
				elseif p.part.Name == "Ledge" then
					ledge = p
				end
			end
			expect(math.abs(truss.top - ledge.top)).toBeAtMost(0.75)
			expect(gap(truss, ledge)).toBeAtMost(0.5)
		end)
	end)

	test("bounce: the pad throws you above the ledge", function()
		each(function(seed, level)
			local parts = build("bounce", seed, level)
			local pad, ledge
			for _, p in parts do
				if p.part.Name == "BouncePad" then
					pad = p
				elseif p.part.Name == "Ledge" then
					ledge = p
				end
			end
			local apex = pad.part:GetAttribute("Power") ^ 2 / (2 * workspace.Gravity)
			expect(apex).toBeAtLeast(ledge.top - pad.top + 2)
		end)
	end)

	test("stripes: each one can be jumped, with room to land between", function()
		each(function(seed, level)
			local parts = build("stripes", seed, level)
			local stripes = {}
			for _, p in parts do
				if p.part.Name == "KillStripe" then
					expect(p.size.Z).toBeAtMost(Obby.reach(0))
					table.insert(stripes, p)
				end
			end
			for i = 2, #stripes do
				expect(gap(stripes[i - 1], stripes[i])).toBeAtLeast(2.5)
			end
		end)
	end)

	test("spinner: the sweeper is low enough to jump and not too fast", function()
		each(function(seed, level)
			for _, p in build("spinner", seed, level) do
				if p.part.Name == "Sweeper" then
					expect(p.top).toBeAtMost(Obby.JUMP_HEIGHT - 2)
					expect(math.abs(p.part:GetAttribute("Speed"))).toBeAtMost(140)
				end
			end
		end)
	end)

	test("conveyor and beams: walkable", function()
		each(function(seed, level)
			for _, p in build("conveyor", seed, level) do
				expect(math.abs(p.part:GetAttribute("Speed"))).toBeAtMost(Obby.WALK_SPEED * 0.75)
				expect(p.size.X).toBeAtLeast(2.5)
			end
			for _, p in build("beams", seed, level) do
				expect(p.size.X).toBeAtLeast(1.5)
			end
		end)
	end)

	test("every piece ends where it says, at walking height or above", function()
		for name in Obby.pieces do
			each(function(seed, level)
				local _, stop = build(name, seed, level)
				expect(stop.Y).toBeAtLeast(-1)
			end)
		end
	end)
end
