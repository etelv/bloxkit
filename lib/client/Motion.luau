--!native
-- Client-side motion for tagged parts. Characters are simulated on their own client, so platforms they ride
-- or dodge move here, locally, in step with the server clock: every player sees the same phase, and a moving
-- part's velocity carries whoever stands on it. The server only ever sees these parts at rest.
--
-- Cost: everything moves in one workspace:BulkMoveTo per frame. Gameplay parts (Mover, Spinner) always move;
-- ambient ones (Coin spin, Float) only within AMBIENT_RADIUS of the camera, rechecked twice a second.
-- The loop's average cost per frame (ms) is on this module's "CostMs" attribute.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Tags = require(ReplicatedStorage.Kit.Tags)

local Motion = {}

local AMBIENT_RADIUS = 120
local TWO_PI = 2 * math.pi

local player = Players.LocalPlayer
local movers: { [BasePart]: { base: CFrame, offset: Vector3, period: number, phase: number } } = {}
local spinners: { [BasePart]: { base: CFrame, speed: number } } = {}
-- Ambient motion, by part: a coin's spin, or one part of a floating model (offset from the model's pivot).
type Ambient = { base: CFrame, offset: CFrame?, amplitude: number, period: number, spin: number, phase: number }
local ambient: { [BasePart]: Ambient } = {}
local near: { BasePart } = {}

local function bind(tag: string, added: (BasePart) -> (), removed: ((BasePart) -> ())?)
	local function add(instance)
		if instance:IsA("BasePart") then
			added(instance)
		end
	end
	for _, instance in CollectionService:GetTagged(tag) do
		task.spawn(add, instance)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	if removed then
		CollectionService:GetInstanceRemovedSignal(tag):Connect(removed)
	end
end

local function localHumanoid(hit: BasePart): Humanoid?
	local character = player.Character
	if not character or not hit:IsDescendantOf(character) then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		return humanoid
	end
	return nil
end

-- Stops a coin (or any spinning pickup) spinning, e.g. once it's collected.
function Motion.stopSpin(part: BasePart)
	ambient[part] = nil
	local i = table.find(near, part)
	if i then
		table.remove(near, i)
	end
end

-- A floating part or model: each of its parts rides the model's pivot.
local function float(instance: Instance)
	local settings = {
		amplitude = instance:GetAttribute("Amplitude") or 1.5,
		period = instance:GetAttribute("Period") or 6,
		spin = math.rad(tonumber(instance:GetAttribute("Spin")) or 0),
	}
	if instance:IsA("BasePart") then
		local base = instance.CFrame
		ambient[instance] = {
			base = base,
			amplitude = settings.amplitude,
			period = settings.period,
			spin = settings.spin,
			phase = (base.X + base.Z) * 0.05,
		}
	elseif instance:IsA("Model") then
		local pivot = instance:GetPivot()
		for _, part in instance:GetDescendants() do
			if part:IsA("BasePart") then
				ambient[part] = {
					base = pivot,
					offset = pivot:ToObjectSpace(part.CFrame),
					amplitude = settings.amplitude,
					period = settings.period,
					spin = settings.spin,
					phase = (pivot.X + pivot.Z) * 0.05,
				}
			end
		end
	end
end

local function unfloat(instance: Instance)
	if instance:IsA("BasePart") then
		ambient[instance] = nil
	else
		for _, part in instance:GetDescendants() do
			ambient[part] = nil
		end
	end
end

-- The ambient parts near the camera; the rest stay where they are until the player comes close.
local function refreshNear()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	table.clear(near)
	for part, a in ambient do
		if (a.base.Position - eye).Magnitude < AMBIENT_RADIUS then
			table.insert(near, part)
		end
	end
end

function Motion.start()
	bind(Tags.Mover, function(part)
		movers[part] = {
			base = part.CFrame,
			offset = part:GetAttribute("Offset") or Vector3.zero,
			period = part:GetAttribute("Period") or 4,
			phase = part:GetAttribute("Phase") or 0,
		}
	end, function(part)
		movers[part] = nil
	end)

	bind(Tags.Spinner, function(part)
		spinners[part] = { base = part.CFrame, speed = math.rad(part:GetAttribute("Speed") or 90) }
	end, function(part)
		spinners[part] = nil
	end)

	-- Coins bob a little and spin about their own up axis.
	bind(Tags.Coin, function(part)
		ambient[part] = { base = part.CFrame, amplitude = 0.3, period = math.pi, spin = 2, phase = part.Position.X }
	end, function(part)
		ambient[part] = nil
	end)

	-- Floating decoration can be a whole model, so it's bound without the BasePart filter.
	for _, instance in CollectionService:GetTagged(Tags.Float) do
		float(instance)
	end
	CollectionService:GetInstanceAddedSignal(Tags.Float):Connect(float)
	CollectionService:GetInstanceRemovedSignal(Tags.Float):Connect(unfloat)

	bind(Tags.Conveyor, function(part)
		part.AssemblyLinearVelocity = part.CFrame.LookVector * (part:GetAttribute("Speed") or 8)
	end)

	local lastBounce = 0
	bind(Tags.Bounce, function(part)
		part.Touched:Connect(function(hit)
			local humanoid = localHumanoid(hit)
			if not humanoid or os.clock() - lastBounce < 0.4 then
				return
			end
			lastBounce = os.clock()
			local root = humanoid.RootPart
			if root then
				local v = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(v.X, part:GetAttribute("Power") or 80, v.Z)
			end
		end)
	end)

	-- The server kills on touch too, but a part that only moves here (a sweeper) is only touched here.
	bind(Tags.Kill, function(part)
		part.Touched:Connect(function(hit)
			local humanoid = localHumanoid(hit)
			if humanoid then
				humanoid.Health = 0
			end
		end)
	end)

	task.spawn(function()
		while true do
			refreshNear()
			task.wait(0.5)
		end
	end)

	local parts: { BasePart } = {}
	local cframes: { CFrame } = {}
	local costTotal, costFrames, costReported = 0, 0, os.clock()
	RunService.PreSimulation:Connect(function()
		local started = os.clock()
		if started - costReported > 0.5 then
			script:SetAttribute("CostMs", costTotal / math.max(costFrames, 1) * 1000)
			script:SetAttribute("Animated", #parts)
			costTotal, costFrames, costReported = 0, 0, started
		end
		local t = workspace:GetServerTimeNow()
		table.clear(parts)
		table.clear(cframes)
		local n = 0
		for part, m in movers do
			local w = TWO_PI / m.period
			local a = w * t + m.phase * TWO_PI
			n += 1
			parts[n] = part
			cframes[n] = m.base + m.offset * (0.5 - 0.5 * math.cos(a))
			part.AssemblyLinearVelocity = m.offset * (0.5 * math.sin(a) * w)
		end
		for part, s in spinners do
			n += 1
			parts[n] = part
			cframes[n] = s.base * CFrame.Angles(0, (t * s.speed) % TWO_PI, 0)
			part.AssemblyAngularVelocity = s.base.UpVector * s.speed
		end
		for _, part in near do
			local a = ambient[part]
			if a then
				-- Bob and spin about the world's up axis, whatever way the thing itself is turned.
				local bob = math.sin(t * TWO_PI / a.period + a.phase) * a.amplitude
				local cf = CFrame.new(a.base.Position + Vector3.new(0, bob, 0))
					* CFrame.Angles(0, (t * a.spin) % TWO_PI, 0)
					* a.base.Rotation
				n += 1
				parts[n] = part
				cframes[n] = if a.offset then cf * a.offset else cf
			end
		end
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
		costTotal += os.clock() - started
		costFrames += 1
	end)
end

return Motion
