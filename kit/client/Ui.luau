-- Building UI from code: Ui.new(class, props, children) plus themed pieces (buttons, pills, toasts).
-- A function given for a signal property connects it: Ui.new("TextButton", { Activated = function() ... end }).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Theme = require(ReplicatedStorage.Kit.Theme)

local Ui = {}

function Ui.new(className: string, props: { [string]: any }?, children: { Instance }?): any
	local instance = Instance.new(className)
	local parent = nil
	for key, value in (props or {}) :: { [string]: any } do
		if key == "Parent" then
			parent = value
		elseif type(value) == "function" then
			instance[key]:Connect(value)
		else
			instance[key] = value
		end
	end
	for _, child in (children or {}) :: { Instance } do
		child.Parent = instance
	end
	instance.Parent = parent
	return instance
end

function Ui.tween(
	instance: Instance,
	seconds: number,
	goals: { [string]: any },
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?
)
	local tween = TweenService:Create(
		instance,
		TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out),
		goals
	)
	tween:Play()
	return tween
end

function Ui.corner(radius: UDim?)
	return Ui.new("UICorner", { CornerRadius = radius or Theme.radius })
end

function Ui.stroke(color: Color3?, thickness: number?, transparency: number?)
	return Ui.new("UIStroke", {
		Color = color or Theme.outline,
		Thickness = thickness or 2,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function Ui.padding(y: number, x: number?)
	return Ui.new("UIPadding", {
		PaddingTop = UDim.new(0, y),
		PaddingBottom = UDim.new(0, y),
		PaddingLeft = UDim.new(0, x or y),
		PaddingRight = UDim.new(0, x or y),
	})
end

function Ui.list(
	direction: Enum.FillDirection?,
	gap: number?,
	horizontal: Enum.HorizontalAlignment?,
	vertical: Enum.VerticalAlignment?
)
	return Ui.new("UIListLayout", {
		FillDirection = direction or Enum.FillDirection.Vertical,
		Padding = UDim.new(0, gap or 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = horizontal or Enum.HorizontalAlignment.Center,
		VerticalAlignment = vertical or Enum.VerticalAlignment.Center,
	})
end

-- A ScreenGui in PlayerGui that survives respawns (made once per name), scaled with the screen (Ui.autoScale).
function Ui.screen(name: string, order: number?): ScreenGui
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild(name)
	if existing then
		return existing
	end
	local gui = Ui.new("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		DisplayOrder = order or 0,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = playerGui,
	})
	Ui.autoScale(gui)
	return gui
end

-- Scales a ScreenGui's contents with the screen: 1 at the design size (or bigger), down to `min` on a phone.
-- Lay UI out in pixels for the design size; this keeps it in proportion everywhere.
function Ui.autoScale(gui: ScreenGui, design: Vector2?, min: number?): UIScale
	local size = design or Vector2.new(1100, 620)
	local scale = gui:FindFirstChild("AutoScale") or Ui.new("UIScale", { Name = "AutoScale", Parent = gui })
	local function update()
		local view = workspace.CurrentCamera.ViewportSize
		scale.Scale = math.clamp(math.min(view.X / size.X, view.Y / size.Y), min or 0.6, 1)
	end
	update()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	return scale
end

-- Whether the player is on a touch screen (phone, tablet) rather than mouse and keyboard or a controller.
function Ui.isTouch(): boolean
	local UserInputService = game:GetService("UserInputService")
	local ok, preferred = pcall(function()
		return (UserInputService :: any).PreferredInput
	end)
	if ok and preferred ~= nil then
		return preferred == (Enum :: any).PreferredInput.Touch
	end
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

function Ui.label(text: string, size: number, props: { [string]: any }?): TextLabel
	local p: { [string]: any } = {
		BackgroundTransparency = 1,
		Text = text,
		TextSize = size,
		FontFace = Theme.font,
		TextColor3 = Theme.text,
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
	}
	for k, v in (props or {}) :: { [string]: any } do
		p[k] = v
	end
	return Ui.new("TextLabel", p)
end

-- A chunky button that grows on hover and squashes on press. props: Text, Color, OnClick, plus any TextButton property.
function Ui.button(props: { [string]: any }): TextButton
	local p: { [string]: any } = {
		AutoButtonColor = false,
		BackgroundColor3 = props.Color or Theme.accent,
		FontFace = Theme.font,
		TextColor3 = Theme.ink,
		TextSize = 22,
		Size = UDim2.fromOffset(150, 50),
	}
	for k, v in props do
		if k ~= "Color" and k ~= "OnClick" then
			p[k] = v
		end
	end
	local scale = Ui.new("UIScale")
	local button = Ui.new("TextButton", p, { Ui.corner(), Ui.stroke(Theme.outline, 3, 0.35), scale })
	local function to(s: number)
		Ui.tween(scale, 0.12, { Scale = s })
	end
	button.MouseEnter:Connect(function()
		to(1.06)
	end)
	button.MouseLeave:Connect(function()
		to(1)
	end)
	button.MouseButton1Down:Connect(function()
		to(0.94)
	end)
	button.MouseButton1Up:Connect(function()
		to(1.06)
	end)
	if props.OnClick then
		button.Activated:Connect(props.OnClick)
	end
	return button
end

-- A rounded chip holding one line of text, e.g. a currency counter. Returns the chip and its label.
function Ui.pill(text: string, props: { [string]: any }?): (Frame, TextLabel)
	local label = Ui.label(text, 24)
	local p: { [string]: any } = {
		BackgroundColor3 = Theme.panel,
		BackgroundTransparency = 0.1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 46),
	}
	for k, v in (props or {}) :: { [string]: any } do
		p[k] = v
	end
	local pill = Ui.new("Frame", p, {
		Ui.corner(UDim.new(1, 0)),
		Ui.stroke(Theme.outline, 2, 0.5),
		Ui.padding(6, 16),
		Ui.list(Enum.FillDirection.Horizontal, 6),
		label,
	})
	return pill, label
end

-- A centred panel over a dimmed backdrop, for menus like a shop, above the HUD `over` sits in. While it's open the
-- touch controls are hidden (so its buttons never sit under the thumbstick or jump button), and tapping the
-- backdrop closes it. Each gets a ScreenGui of its own: the backdrop unscaled and under the top bar too, so it
-- dims the whole screen; the panel scaled like the rest of the UI. Both carry a "Modal" attribute, so
-- tools/checks/ui.client.luau lets them cover the HUD. Returns the panel and set(open).
function Ui.modal(over: ScreenGui, name: string, size: Vector2): (Frame, (boolean) -> ())
	local backdropGui = Ui.new("ScreenGui", {
		Name = name .. "Backdrop",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = over.DisplayOrder + 10,
		Enabled = false,
		Parent = over.Parent,
	})
	local backdrop = Ui.new("TextButton", {
		Name = "Dim",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		Size = UDim2.fromScale(1, 1),
		Parent = backdropGui,
	})
	backdrop:SetAttribute("Modal", true)
	local panelGui = Ui.screen(name, over.DisplayOrder + 11)
	panelGui.Enabled = false
	local panel = Ui.new("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size.X, size.Y),
		BackgroundColor3 = Theme.panel,
		Parent = panelGui,
	}, { Ui.corner(UDim.new(0, 18)), Ui.stroke(Theme.outline, 3, 0.3) })
	panel:SetAttribute("Modal", true)
	local function set(open: boolean)
		panelGui.Enabled = open
		backdropGui.Enabled = open
		pcall(function()
			game:GetService("GuiService").TouchControlsEnabled = not open
		end)
		if open then
			Ui.pop(panel, 0.85)
		end
	end
	backdrop.Activated:Connect(function()
		set(false)
	end)
	return panel, set
end

-- Makes a GUI object pop: a quick grow and settle. It uses the object's UIScale if it has one (a button does, for
-- hover): an object with two UIScales only applies one of them.
function Ui.pop(object: GuiObject, amount: number?)
	local scale = object:FindFirstChildOfClass("UIScale") or Ui.new("UIScale", { Name = "PopScale", Parent = object })
	scale.Scale = amount or 1.25
	Ui.tween(scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- A message that slides in at the top and leaves after a few seconds.
function Ui.toast(text: string, color: Color3?, seconds: number?)
	local gui = Ui.screen("Toasts", 50)
	local holder = gui:FindFirstChild("Holder")
		or Ui.new("Frame", {
			Name = "Holder",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 96),
			Size = UDim2.fromOffset(600, 400),
			Parent = gui,
		}, { Ui.list(Enum.FillDirection.Vertical, 8, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top) })
	-- At most three at once: the oldest goes.
	local shown = holder:GetChildren()
	local labels = {}
	for _, child in shown do
		if child:IsA("TextLabel") then
			table.insert(labels, child)
		end
	end
	table.sort(labels, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for i = 1, #labels - 2 do
		labels[i]:Destroy()
	end
	local order = (holder:GetAttribute("Count") or 0) + 1
	holder:SetAttribute("Count", order)
	local scale = Ui.new("UIScale", { Scale = 0.5 })
	local label = Ui.new("TextLabel", {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 46),
		BackgroundColor3 = color or Theme.panel,
		TextColor3 = if color then Theme.ink else Theme.text,
		FontFace = Theme.font,
		TextSize = 24,
		Text = text,
		LayoutOrder = order,
		Parent = holder,
	}, { Ui.corner(UDim.new(1, 0)), Ui.padding(0, 22), Ui.stroke(Theme.outline, 3, 0.4), scale })
	Ui.tween(scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(seconds or 2.6, function()
		Ui.tween(label, 0.3, { BackgroundTransparency = 1, TextTransparency = 1 })
		Ui.tween(scale, 0.3, { Scale = 0.8 })
		task.wait(0.3)
		if label.Parent then
			label:Destroy()
		end
	end)
end

-- A big centred title for moments (new zone, victory).
function Ui.banner(title: string, subtitle: string?, color: Color3?)
	local gui = Ui.screen("Banner", 40)
	gui:ClearAllChildren()
	local scale = Ui.new("UIScale", { Scale = 0.3 })
	local frame = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.36),
		Size = UDim2.fromOffset(700, 140),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		Ui.list(Enum.FillDirection.Vertical, 4),
		Ui.label(title, 64, { TextColor3 = color or Theme.gold, LayoutOrder = 1 }),
		scale,
	})
	local titleLabel = frame:FindFirstChildOfClass("TextLabel")
	Ui.new("UIStroke", { Thickness = 4, Color = Theme.outline, Parent = titleLabel })
	if subtitle then
		local sub = Ui.label(subtitle, 28, { LayoutOrder = 2, Parent = frame })
		Ui.new("UIStroke", { Thickness = 3, Color = Theme.outline, Parent = sub })
	end
	Ui.tween(scale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(3, function()
		Ui.tween(scale, 0.3, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.wait(0.3)
		frame:Destroy()
	end)
end

return Ui
