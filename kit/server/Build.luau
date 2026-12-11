-- Helpers for building geometry from code: build scripts run in Edit (npm run build), so the result is saved
-- with the place and visible in Studio, and the same code can rebuild it at runtime.
local Build = {}

local SKIP = { Class = true, Tags = true, Attributes = true, Parent = true }

-- Build.part({ Size = ..., CFrame = ..., Color = ..., Tags = { "Kill" }, Attributes = { Speed = 4 }, Parent = ... })
-- Any property can be given; `Class` picks the class (Part by default). Parts come anchored and smooth.
function Build.part(props: { [string]: any }): BasePart
	local part = Instance.new(props.Class or "Part")
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		if not SKIP[key] then
			part[key] = value
		end
	end
	for _, tag in props.Tags or {} do
		part:AddTag(tag)
	end
	for key, value in props.Attributes or {} do
		part:SetAttribute(key, value)
	end
	part.Parent = props.Parent
	return part
end

function Build.folder(name: string, parent: Instance?): Folder
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

function Build.model(name: string, parent: Instance?): Model
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return model
end

-- Text on one face of a part. On the top face, text runs along the part's LookVector; it's turned 90° by default
-- so it reads upright to someone walking along LookVector (pass rotation = 0 to keep it).
function Build.label(
	part: BasePart,
	text: string,
	options: { face: Enum.NormalId?, color: Color3?, pps: number?, rotation: number? }?
)
	local opts = options or {}
	local face = opts.face or Enum.NormalId.Top
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = opts.pps or 40
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	label.TextColor3 = opts.color or Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.4
	label.Rotation = opts.rotation or (if face == Enum.NormalId.Top then 90 else 0)
	label.Parent = gui
	gui.Parent = part
	return gui
end

-- A floating title over a part, sized in studs.
function Build.billboard(part: BasePart, title: string, subtitle: string?, size: Vector2?)
	local s = size or Vector2.new(28, 8)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(s.X, s.Y)
	gui.LightInfluence = 0
	gui.MaxDistance = 1000
	local top = Instance.new("TextLabel")
	top.Size = UDim2.fromScale(1, subtitle and 0.68 or 1)
	top.BackgroundTransparency = 1
	top.Text = title
	top.TextScaled = true
	top.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	top.TextColor3 = Color3.fromRGB(255, 214, 72)
	top.TextStrokeTransparency = 0
	top.TextStrokeColor3 = Color3.fromRGB(60, 30, 10)
	top.Parent = gui
	if subtitle then
		local sub = top:Clone()
		sub.Position = UDim2.fromScale(0, 0.7)
		sub.Size = UDim2.fromScale(1, 0.3)
		sub.Text = subtitle
		sub.TextColor3 = Color3.new(1, 1, 1)
		sub.TextStrokeColor3 = Color3.new(0, 0, 0)
		sub.Parent = gui
	end
	gui.Parent = part
	return gui
end

-- A round tree: trunk and two leaf balls.
function Build.tree(base: Vector3, height: number, color: Color3, parent: Instance)
	local model = Build.model("Tree", parent)
	Build.part({
		Name = "Trunk",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, 1.6, 1.6),
		CFrame = CFrame.new(base + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(120, 82, 52),
		Material = Enum.Material.Wood,
		Parent = model,
	})
	for i, scale in { 1, 0.7 } do
		Build.part({
			Name = "Leaves",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * height * 0.75 * scale,
			CFrame = CFrame.new(base + Vector3.new(0, height + (i - 1) * height * 0.45, 0)),
			Color = color,
			Material = Enum.Material.Grass,
			CanCollide = false,
			Parent = model,
		})
	end
	return model
end

-- The world-aligned box around some parts.
function Build.bounds(parts: { BasePart }): (Vector3, Vector3)
	local lo = Vector3.one * math.huge
	local hi = -lo
	for _, part in parts do
		local half = part.Size / 2
		for _, corner in
			{
				Vector3.new(1, 1, 1),
				Vector3.new(1, 1, -1),
				Vector3.new(1, -1, 1),
				Vector3.new(1, -1, -1),
				Vector3.new(-1, 1, 1),
				Vector3.new(-1, 1, -1),
				Vector3.new(-1, -1, 1),
				Vector3.new(-1, -1, -1),
			}
		do
			local p = part.CFrame * (half * corner)
			lo = lo:Min(p)
			hi = hi:Max(p)
		end
	end
	return lo, hi
end

-- Something to use or talk to: a ProximityPrompt (E on a keyboard, tap on touch) that the client listens for by
-- its name. Instant by default; options override any property, e.g. { HoldDuration = 0.5 }.
--   Build.prompt(stall, "OpenShop", "Shop", "Blox Shop")
function Build.prompt(
	parent: Instance,
	name: string,
	action: string,
	object: string,
	options: { [string]: any }?
): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.Name = name
	p.ActionText = action
	p.ObjectText = object
	p.KeyboardKeyCode = Enum.KeyCode.E
	p.HoldDuration = 0
	p.MaxActivationDistance = 12
	p.RequiresLineOfSight = false
	if options then
		for key, value in options do
			(p :: any)[key] = value
		end
	end
	p.Parent = parent
	return p
end

return Build
