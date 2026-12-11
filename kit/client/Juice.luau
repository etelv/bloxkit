-- The flashy layer kids expect from Roblox UI: buttons that shine and look pressable, things that wiggle for
-- attention, rainbow VIP edges, coins that fly into their counter, and a big reward popup with spinning rays.
-- Each call decorates or animates something the game already built with KitClient.Ui.
--
--   Juice.depth(button)                    -- a darker 3D edge under a button (the chunky simulator look); not for
--                                          -- a button in a UIListLayout or grid, where the edge would join the list
--   Juice.shine(button)                    -- a light sweep across it every few seconds
--   local stop = Juice.attention(button)   -- wiggle and pulse until stop() (a reward is ready)
--   Juice.rainbow(button)                  -- a rainbow edge that slowly turns (VIP, rare things)
--   Juice.fly("💰", 8, fromPosition, coinPill)  -- icons fly from a screen point (or a Vector3 in the world)
--   Juice.reward("DAILY REWARD", "+25 💰")  -- rays, a bouncing title, confetti; leaves by itself
--
-- Everything is client-side tweens (cheap; the loops wait between plays) and stops when its object goes. Sound is
-- KitClient.Fx's job, and test runs are silent there. Pieces that only decorate carry the "Decoration" attribute,
-- so tools/checks/ui.client.luau measures the button, not its shine or edge.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.Kit.Theme)
local Ui = require(script.Parent.Ui)

local Juice = {}

local rng = Random.new()

-- A darker copy of a button's colour, 5 px under it, so it reads as a raised key.
function Juice.depth(button: GuiObject, px: number?)
	local parent = button.Parent
	if parent and (parent:FindFirstChildOfClass("UIListLayout") or parent:FindFirstChildOfClass("UIGridLayout")) then
		warn(("[Juice] depth on %s skipped: its parent lays children out in a list"):format(button:GetFullName()))
		return nil
	end
	local h, s, v = button.BackgroundColor3:ToHSV()
	local edge = Ui.new("Frame", {
		Name = "Depth",
		AnchorPoint = button.AnchorPoint,
		Position = button.Position + UDim2.fromOffset(0, px or 5),
		Size = button.Size,
		BackgroundColor3 = Color3.fromHSV(h, math.min(s * 1.1, 1), v * 0.62),
		ZIndex = button.ZIndex - 1,
		Visible = button.Visible,
		Parent = button.Parent,
	}, { Ui.corner() })
	edge:SetAttribute("Decoration", true)
	-- The edge follows the button around and in and out of sight.
	for _, prop in { "Visible", "Position", "Size" } do
		button:GetPropertyChangedSignal(prop):Connect(function()
			edge.Visible = button.Visible
			edge.Position = button.Position + UDim2.fromOffset(0, px or 5)
			edge.Size = button.Size
		end)
	end
	button.Destroying:Connect(function()
		edge:Destroy()
	end)
	return edge
end

-- A diagonal band of light that sweeps across `object` every `every` seconds.
function Juice.shine(object: GuiObject, every: number?)
	local holder = Ui.new("Frame", {
		Name = "Shine",
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Size = UDim2.fromScale(1, 1),
		ZIndex = object.ZIndex + 1,
		Parent = object,
	}, { Ui.corner() })
	holder:SetAttribute("Decoration", true)
	local band = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(-0.3, 0.5),
		Size = UDim2.new(0, 26, 2, 0),
		Rotation = 20,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		ZIndex = object.ZIndex + 1,
		Parent = holder,
	}, {
		Ui.new("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.5, 0),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}),
	})
	task.spawn(function()
		while holder.Parent do
			task.wait((every or 3) + rng:NextNumber(0, 1))
			if not holder.Parent then
				break
			end
			band.Position = UDim2.fromScale(-0.3, 0.5)
			Ui.tween(band, 0.55, { Position = UDim2.fromScale(1.3, 0.5) }, Enum.EasingStyle.Quad)
		end
	end)
	return holder
end

-- Wiggles and pulses `object` every couple of seconds until the returned stop() (or until it's hidden).
function Juice.attention(object: GuiObject): () -> ()
	local running = true
	task.spawn(function()
		while running and object.Parent do
			if object.Visible then
				for _, angle in { -9, 8, -6, 4, 0 } do
					Ui.tween(object, 0.07, { Rotation = angle })
					task.wait(0.07)
				end
				-- Ui.pop's scale, not a second UIScale: a button already has one for hover, and only one applies.
				Ui.pop(object, 1.12)
			end
			task.wait(1.8)
		end
		object.Rotation = 0
	end)
	return function()
		running = false
	end
end

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
	ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 190, 60)),
	ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 245, 90)),
	ColorSequenceKeypoint.new(0.6, Color3.fromRGB(90, 230, 120)),
	ColorSequenceKeypoint.new(0.8, Color3.fromRGB(90, 170, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 110, 255)),
})

-- A thick rainbow edge on `object` that turns slowly.
function Juice.rainbow(object: GuiObject, thickness: number?)
	local stroke = Ui.new("UIStroke", {
		Name = "Rainbow",
		Thickness = thickness or 4,
		Color = Color3.new(1, 1, 1),
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = object,
	})
	local gradient = Ui.new("UIGradient", { Color = RAINBOW, Parent = stroke })
	task.spawn(function()
		while stroke.Parent do
			gradient.Rotation = (gradient.Rotation + 3) % 360
			task.wait(1 / 30)
		end
	end)
	return stroke
end

-- `count` copies of `icon` (text, e.g. "💰") burst from `from` (a screen point, or a world position) and fly in
-- an arc into `to`, which pops as each lands. Returns at once; it takes about a second.
function Juice.fly(icon: string, count: number, from: Vector2 | Vector3, to: GuiObject)
	local start: Vector2
	if typeof(from) == "Vector3" then
		local camera = workspace.CurrentCamera
		local point, onScreen = camera:WorldToViewportPoint(from)
		start = if onScreen then Vector2.new(point.X, point.Y) else camera.ViewportSize / 2
	else
		start = from :: Vector2
	end
	-- An unscaled layer of its own, in screen pixels, so the scaled HUD's AbsolutePosition lines up.
	local player = Players.LocalPlayer
	local gui = player.PlayerGui:FindFirstChild("JuiceFly")
		or Ui.new("ScreenGui", {
			Name = "JuiceFly",
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
			DisplayOrder = 70,
			Parent = player.PlayerGui,
		})
	local finish = to.AbsolutePosition + to.AbsoluteSize / 2
	for i = 1, math.clamp(count, 1, 16) do
		local scatter = start + Vector2.new(rng:NextNumber(-70, 70), rng:NextNumber(-60, 40))
		local label = Ui.new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(start.X, start.Y),
			Size = UDim2.fromOffset(40, 40),
			BackgroundTransparency = 1,
			Text = icon,
			TextSize = 34,
			FontFace = Theme.font,
			Parent = gui,
		})
		task.delay((i - 1) * 0.04, function()
			Ui.tween(label, 0.22, { Position = UDim2.fromOffset(scatter.X, scatter.Y) }, Enum.EasingStyle.Quad)
			task.wait(0.25 + rng:NextNumber(0, 0.15))
			Ui.tween(
				label,
				0.45,
				{ Position = UDim2.fromOffset(finish.X, finish.Y), TextSize = 22 },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			task.wait(0.45)
			label:Destroy()
			Ui.pop(to, 1.12)
		end)
	end
end

-- A big moment: spinning rays, a title that bounces in, an amount under it, and confetti. Leaves after `seconds`.
function Juice.reward(title: string, amount: string?, color: Color3?, seconds: number?)
	local gui = Ui.screen("Reward", 65)
	gui:ClearAllChildren()
	local scale = Ui.new("UIScale", { Scale = 0.2 })
	local root = Ui.new("Frame", {
		Name = "Popup",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(520, 300),
		BackgroundTransparency = 1,
		Parent = gui,
	}, { scale })
	-- Rays: eight thin wedges in a slowly turning wheel behind the text.
	local wheel = Ui.new("Frame", {
		Name = "Rays",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(480, 480),
		BackgroundTransparency = 1,
		Parent = root,
	})
	wheel:SetAttribute("Decoration", true)
	for i = 0, 7 do
		Ui.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0, 56, 1, 0),
			Rotation = i * 22.5,
			BackgroundColor3 = (color or Theme.gold):Lerp(Color3.new(1, 1, 1), 0.35),
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
			Parent = wheel,
		}, {
			Ui.new("UIGradient", {
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.5, 0),
					NumberSequenceKeypoint.new(1, 1),
				}),
				Rotation = 90,
			}),
		})
	end
	local titleLabel = Ui.label(title, 60, {
		Name = "Title",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, if amount then 0.4 else 0.5),
		Size = UDim2.new(1, 0, 0, 70),
		TextColor3 = color or Theme.gold,
		Parent = root,
	})
	Ui.new("UIStroke", { Thickness = 5, Color = Theme.outline, Parent = titleLabel })
	if amount then
		local amountLabel = Ui.label(amount, 44, {
			Name = "Amount",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.64),
			Size = UDim2.new(1, 0, 0, 52),
			Parent = root,
		})
		Ui.new("UIStroke", { Thickness = 4, Color = Theme.outline, Parent = amountLabel })
	end
	Ui.tween(scale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	task.spawn(function()
		while wheel.Parent do
			wheel.Rotation = (wheel.Rotation + 0.6) % 360
			task.wait(1 / 30)
		end
	end)
	require(script.Parent.Fx).confetti(70)
	task.delay(seconds or 2.4, function()
		Ui.tween(scale, 0.25, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		Debris:AddItem(root, 0.3)
	end)
	return root
end

return Juice
