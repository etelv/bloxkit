-- Mining on this client: clicking, tapping or holding on an Ore part within Config.reach fires Mine with it (the
-- server checks reach, cooldown and zone again); the feedback for Hit and Mined (shake, sparks, damage numbers,
-- a health bar over the ore); and the gates of unlocked zones, opened here (characters move on their own client).
--   Mining.start()   once, from Main.client
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")

local Net = require(ReplicatedStorage.Kit.Net)
local Numbers = require(ReplicatedStorage.Kit.Numbers)
local Parts = require(ReplicatedStorage.Kit.Parts)
local Theme = require(ReplicatedStorage.Kit.Theme)
local Ui = require(ReplicatedStorage.KitClient.Ui)
local Fx = require(ReplicatedStorage.KitClient.Fx)
local Config = require(ReplicatedStorage.Game.Config)

local Mining = {}

local ORE_TAG = "Ore"
local GATE_TAG = "Gate"
local RAY_LENGTH = 400
-- A hair over the server's cooldown, so a held button never lands a hit the server turns down for being early.
local COOLDOWN = Config.hitCooldown + 0.02

local player = Players.LocalPlayer
local rng = Random.new()

-- Pointer -----------------------------------------------------------------------------------------------------

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local function root(): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- The Ore part an instance belongs to (the ore itself, or a piece of rock parented under it).
local function oreOf(instance: Instance?): BasePart?
	while instance and instance ~= workspace do
		if instance:IsA("BasePart") and CollectionService:HasTag(instance, ORE_TAG) then
			return instance
		end
		instance = instance.Parent
	end
	return nil
end

local function oreOnRay(ray: Ray): BasePart?
	params.FilterDescendantsInstances = { player.Character :: Instance }
	local result = workspace:Raycast(ray.Origin, ray.Direction * RAY_LENGTH, params)
	return result and oreOf(result.Instance)
end

local function inReach(ore: BasePart): boolean
	local r = root()
	return r ~= nil and (r.Position - ore.Position).Magnitude <= Config.reach
end

-- What's held down: the mouse button, a touch (its InputObject follows the finger), or the gamepad trigger.
local held: InputObject? = nil
local lastSwing = 0
local lastTooFar = 0

local function pointerRay(input: InputObject): Ray
	local camera = workspace.CurrentCamera
	if input.UserInputType == Enum.UserInputType.Touch then
		return camera:ScreenPointToRay(input.Position.X, input.Position.Y)
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
		local at = UserInputService:GetMouseLocation()
		return camera:ViewportPointToRay(at.X, at.Y)
	end
	-- Gamepad: whatever is in the middle of the screen.
	local view = camera.ViewportSize
	return camera:ViewportPointToRay(view.X / 2, view.Y / 2)
end

local function blocked(): boolean
	return GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() ~= nil
end

-- One swing at whatever the pointer is on. Returns whether it fired.
local function swing(input: InputObject, pressed: boolean): boolean
	if blocked() or os.clock() - lastSwing < COOLDOWN then
		return false
	end
	local ore = oreOnRay(pointerRay(input))
	if not ore or ore.Transparency >= 1 then
		return false
	end
	if not inReach(ore) then
		-- Only for a fresh press, and not too often: holding over a far ore shouldn't spam.
		if pressed and os.clock() - lastTooFar > 3 then
			lastTooFar = os.clock()
			Ui.toast("Get closer to mine that!")
		end
		return false
	end
	lastSwing = os.clock()
	Net.event("Mine"):FireServer(ore)
	return true
end

local function isPress(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
		or input.KeyCode == Enum.KeyCode.ButtonR2
end

-- Feedback ----------------------------------------------------------------------------------------------------

local shaking: { [BasePart]: boolean } = {}

-- A quick wobble on this client only (the server never sees it move), back to where it was.
local function shake(ore: BasePart)
	if shaking[ore] then
		return
	end
	shaking[ore] = true
	local parts = Parts.of(ore)
	local pivot = ore.CFrame
	local relative = {}
	for _, p in parts do
		relative[p] = pivot:ToObjectSpace(p.CFrame)
	end
	task.spawn(function()
		for i = 1, 4 do
			local a = 0.22 * (1 - (i - 1) / 4)
			local jitter = CFrame.new(rng:NextNumber(-a, a), rng:NextNumber(0, a * 0.5), rng:NextNumber(-a, a))
				* CFrame.Angles(rng:NextNumber(-a, a) * 0.3, rng:NextNumber(-a, a) * 0.3, rng:NextNumber(-a, a) * 0.3)
			for _, p in parts do
				p.CFrame = pivot * jitter * relative[p]
			end
			task.wait(0.03)
		end
		for _, p in parts do
			if p.Parent then
				p.CFrame = pivot * relative[p]
			end
		end
		shaking[ore] = nil
	end)
end

-- Text rising from an ore, sized in studs so it shrinks with distance like the ore does.
local function float(ore: BasePart, text: string, color: Color3, height: number, rise: number)
	local start = Vector3.new(rng:NextNumber(-0.8, 0.8), ore.Size.Y / 2 + 1, rng:NextNumber(-0.8, 0.8))
	local billboard = Ui.new("BillboardGui", {
		Name = "OreText",
		Adornee = ore,
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = 150,
		Size = UDim2.fromScale(height * 2.6, height),
		StudsOffsetWorldSpace = start,
		Parent = player:FindFirstChildOfClass("PlayerGui"),
	})
	local label = Ui.new("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Text = text,
		TextScaled = true,
		FontFace = Theme.font,
		TextColor3 = color,
		TextStrokeColor3 = Theme.outline,
		TextStrokeTransparency = 0,
		Parent = billboard,
	})
	Ui.tween(billboard, 0.9, { StudsOffsetWorldSpace = start + Vector3.new(0, rise, 0) })
	task.delay(0.5, function()
		Ui.tween(label, 0.4, { TextTransparency = 1, TextStrokeTransparency = 1 })
	end)
	Debris:AddItem(billboard, 1)
end

-- One health bar per ore, shown while it's being hit.
local bars: { [BasePart]: { gui: BillboardGui, fill: Frame, token: number } } = {}

local function healthBar(ore: BasePart, hp: number, maxHp: number)
	local bar = bars[ore]
	if not bar then
		local gui = Ui.new("BillboardGui", {
			Name = "OreHealth",
			Adornee = ore,
			AlwaysOnTop = true,
			LightInfluence = 0,
			MaxDistance = 80,
			Size = UDim2.fromScale(3.4, 0.42),
			StudsOffsetWorldSpace = Vector3.new(0, ore.Size.Y / 2 + 0.8, 0),
			Parent = player:FindFirstChildOfClass("PlayerGui"),
		})
		local back = Ui.new("Frame", {
			BackgroundColor3 = Theme.panelDark,
			Size = UDim2.fromScale(1, 1),
			Parent = gui,
		}, { Ui.corner(UDim.new(1, 0)), Ui.stroke(Theme.outline, 2, 0.2) })
		local fill = Ui.new("Frame", {
			BackgroundColor3 = Theme.good,
			Size = UDim2.fromScale(1, 1),
			Parent = back,
		}, { Ui.corner(UDim.new(1, 0)) })
		bar = { gui = gui, fill = fill, token = 0 }
		bars[ore] = bar
		ore.Destroying:Once(function()
			gui:Destroy()
			bars[ore] = nil
		end)
	end
	local fraction = math.clamp(hp / math.max(maxHp, 1), 0, 1)
	bar.gui.Enabled = hp > 0
	bar.fill.BackgroundColor3 = if fraction > 0.5 then Theme.good elseif fraction > 0.25 then Theme.accent else Theme.bad
	Ui.tween(bar.fill, 0.12, { Size = UDim2.fromScale(fraction, 1) })
	bar.token += 1
	local token = bar.token
	task.delay(1.6, function()
		if bars[ore] == bar and bar.token == token then
			bar.gui.Enabled = false
		end
	end)
end

-- Gates -------------------------------------------------------------------------------------------------------

local function zoneOpen(zone: any): boolean
	if zone == nil then
		return false
	end
	return table.find(string.split(player:GetAttribute("Zones") or "", ","), tostring(zone)) ~= nil
end

-- What a gate part looked like before this client opened it, to put back if it closes again.
local original: { [BasePart]: { transparency: number, collide: boolean, query: boolean } } = {}

local function applyGate(gate: Instance)
	local open = zoneOpen(gate:GetAttribute("Zone"))
	local parts = {}
	if gate:IsA("BasePart") then
		table.insert(parts, gate)
	end
	for _, d in gate:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
		elseif d:IsA("ProximityPrompt") and d.Name == "UnlockZone" then
			d.Enabled = not open
		end
	end
	for _, p in parts do
		if open then
			original[p] = original[p] or { transparency = p.Transparency, collide = p.CanCollide, query = p.CanQuery }
			p.CanCollide = false
			p.CanQuery = false -- so clicks go through to the ores behind it
			p.Transparency = math.max(original[p].transparency, 0.85)
		elseif original[p] then
			p.Transparency = original[p].transparency
			p.CanCollide = original[p].collide
			p.CanQuery = original[p].query
			original[p] = nil
		end
	end
end

local function applyGates()
	for _, gate in CollectionService:GetTagged(GATE_TAG) do
		applyGate(gate)
	end
end

-- Start -------------------------------------------------------------------------------------------------------

function Mining.start()
	-- Pressing: swing at once (a quick tap would otherwise end before the next frame), then keep swinging while held.
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not isPress(input) then
			return
		end
		held = input
		swing(input, true)
	end)
	UserInputService.InputEnded:Connect(function(input)
		-- A touch is followed by its own InputObject (other fingers steer); the mouse and trigger by their kind.
		local h = held
		if not h then
			return
		end
		if
			input == h
			or (
				h.UserInputType ~= Enum.UserInputType.Touch
				and input.UserInputType == h.UserInputType
				and input.KeyCode == h.KeyCode
			)
		then
			held = nil
		end
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		held = nil
	end)

	-- A soft outline on the ore under the mouse when it's in reach, so players see what a click will hit.
	local hover = Ui.new("Highlight", {
		Name = "OreHover",
		FillColor = Color3.new(1, 1, 1),
		FillTransparency = 0.85,
		OutlineColor = Color3.new(1, 1, 1),
		OutlineTransparency = 0.2,
		DepthMode = Enum.HighlightDepthMode.Occluded,
		Enabled = false,
		Parent = workspace,
	})
	RunService.Heartbeat:Connect(function()
		if held then
			swing(held, false)
		end
		local target = nil
		if UserInputService.MouseEnabled and not Ui.isTouch() and not blocked() then
			local at = UserInputService:GetMouseLocation()
			local ore = oreOnRay(workspace.CurrentCamera:ViewportPointToRay(at.X, at.Y))
			if ore and ore.Transparency < 1 and inReach(ore) then
				target = ore
			end
		end
		if hover.Adornee ~= target then
			hover.Adornee = target
		end
		hover.Enabled = target ~= nil
	end)

	-- The last ore this player hit: Mined may name the ore type rather than the part.
	local lastHit: BasePart? = nil

	Net.event("Hit").OnClientEvent:Connect(function(ore: any, hp: number, maxHp: number)
		if typeof(ore) ~= "Instance" or not ore:IsA("BasePart") then
			return
		end
		lastHit = ore
		shake(ore)
		Fx.burst(ore.Position, ore.Color, 10)
		Fx.sound(Fx.sounds.ping, 0.15, rng:NextNumber(0.55, 0.7))
		float(ore, "-" .. Numbers.format(player:GetAttribute("Power") or 1), Theme.text, 1.1, 2.2)
		if type(hp) == "number" and type(maxHp) == "number" then
			healthBar(ore, hp, maxHp)
		end
	end)

	Net.event("Mined").OnClientEvent:Connect(function(oreOrId: any, value: number)
		local ore = if typeof(oreOrId) == "Instance" and oreOrId:IsA("BasePart") then oreOrId else lastHit
		if not ore then
			return
		end
		local bar = bars[ore]
		if bar then
			bar.gui.Enabled = false
		end
		Fx.burst(ore.Position, ore.Color, 32)
		Fx.burst(ore.Position, Theme.gold, 12)
		Fx.sound(Fx.sounds.ping, 0.4, 1.3)
		float(ore, "+" .. Numbers.format(tonumber(value) or 0), Theme.gold, 1.6, 3.5)
	end)

	-- Gates: now, when the player's zones change, and as gates stream in.
	player:GetAttributeChangedSignal("Zones"):Connect(applyGates)
	CollectionService:GetInstanceAddedSignal(GATE_TAG):Connect(applyGate)
	applyGates()
end

return Mining
