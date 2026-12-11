-- Showing a new player where to go without a word of tutorial text: a glowing line from their character to the
-- next goal and a bobbing marker over it, plus hints that only appear when someone is stuck.
--
--   Guide.point(ore, "Mine me!")   -- line and marker to a part (or an Attachment); the label is optional
--   Guide.point(nil)               -- hide them
--   local cancel = Guide.hint("Tap a rock to mine it", 11, function() return mined end)
--
-- Guide.hint waits `seconds` and shows the text as a toast only if `done()` is still false, then again every
-- `seconds` until it's done (or cancel() is called): players who get it never see it. Roblox's onboarding example
-- waits 11 s, since most players act within 10. A plain pointer like this is UI, not an effect: a screenshot
-- review is enough (AGENTS.md). The marker is drawn on top of walls, which Studio's screen_capture leaves out:
-- screenshots show the line but not the marker.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Theme = require(ReplicatedStorage.Kit.Theme)
local Ui = require(script.Parent.Ui)

local Guide = {}

local player = Players.LocalPlayer
local beam: Beam? = nil
local marker: BillboardGui? = nil
local target: Instance? = nil
local bob: RBXScriptConnection? = nil

local function attachmentOn(parent: Instance, name: string): Attachment
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("Attachment") then
		return existing
	end
	return Ui.new("Attachment", { Name = name, Parent = parent })
end

local function clear()
	if beam then
		beam:Destroy()
		beam = nil
	end
	if marker then
		marker:Destroy()
		marker = nil
	end
	if bob then
		bob:Disconnect()
		bob = nil
	end
	target = nil
end

-- Points at `to` (a BasePart or an Attachment), or hides the pointer when `to` is nil. Pointing at what it
-- already points at does nothing, so it's safe to call every frame.
function Guide.point(to: Instance?, label: string?)
	if to == target and (to == nil or (beam and beam.Parent)) then
		return
	end
	clear()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not to or not root then
		return
	end
	target = to
	local goal = if to:IsA("Attachment") then to else attachmentOn(to, "GuideTarget")
	local from = attachmentOn(root, "GuideFrom")
	beam = Ui.new("Beam", {
		Name = "GuideBeam",
		Attachment0 = from,
		Attachment1 = goal,
		Color = ColorSequence.new(Theme.gold),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.6),
			NumberSequenceKeypoint.new(0.3, 0.15),
			NumberSequenceKeypoint.new(1, 0),
		}),
		LightEmission = 0.4,
		FaceCamera = true,
		Width0 = 0.6,
		Width1 = 1.4,
		Segments = 1,
		Parent = root,
	})
	local adornee = if to:IsA("Attachment") then to.Parent else to
	marker = Ui.new("BillboardGui", {
		Name = "GuideMarker",
		Adornee = adornee,
		AlwaysOnTop = true,
		Size = UDim2.fromOffset(160, 70),
		StudsOffsetWorldSpace = Vector3.new(0, 4, 0),
		-- In the world under its target, like the map's signs: made on this client, so only this player sees it.
		Parent = adornee,
	}, {
		Ui.new("Frame", {
			Name = "Dot",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.fromOffset(26, 26),
			BackgroundColor3 = Theme.gold,
		}, { Ui.corner(UDim.new(1, 0)), Ui.stroke(Theme.outline, 3, 0) }),
		label and Ui.label(label, 22, {
			Name = "Label",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.new(1, 0, 0, 34),
		}) or nil,
	})
	local start = os.clock()
	bob = RunService.RenderStepped:Connect(function()
		if marker then
			marker.StudsOffsetWorldSpace = Vector3.new(0, 4 + math.sin((os.clock() - start) * 4) * 0.4, 0)
		end
	end)
end

-- What the guide points at now (nil when hidden).
function Guide.target(): Instance?
	return target
end

-- A hint for players who haven't done something after `seconds`, repeated until they do. Returns a cancel.
function Guide.hint(text: string, seconds: number, done: () -> boolean): () -> ()
	local cancelled = false
	task.spawn(function()
		while not cancelled do
			task.wait(seconds)
			if cancelled or done() then
				return
			end
			Ui.toast(text, Theme.info, 4)
		end
	end)
	return function()
		cancelled = true
	end
end

-- A respawn loses the line's start; point again at the same goal.
player.CharacterAdded:Connect(function()
	local was = target
	local label = marker and marker:FindFirstChild("Label") :: TextLabel?
	local text = label and label.Text
	clear()
	if was then
		task.defer(function()
			local character = player.Character
			if character and character:WaitForChild("HumanoidRootPart", 5) then
				Guide.point(was, text)
			end
		end)
	end
end)

return Guide
