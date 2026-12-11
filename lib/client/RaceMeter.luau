-- A race meter: a thin bar on the right edge of the screen, coloured in segments (zones, sections), with every
-- player's headshot at how far they've got, so a solo climb feels like a race. After Tower of Hell's height
-- meter (research/tower-of-hell/study.md), built our own way.
--   local meter = RaceMeter.new(gui, { { from = 0, to = 0.33, color = green }, … })
--   meter:set(player, 0.5)   -- 0 at the bottom, 1 at the top
--   meter:remove(player)
-- It sits in the middle of the right edge, above the jump button on touch screens and below the top-right HUD.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.Kit.Theme)
local Ui = require(script.Parent.Ui)

local RaceMeter = {}
RaceMeter.__index = RaceMeter

export type Segment = { from: number, to: number, color: Color3 }

function RaceMeter.new(gui: ScreenGui, segments: { Segment })
	local bar = Ui.new("Frame", {
		Name = "RaceMeter",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.4, 0),
		Size = UDim2.new(0, 12, 0.42, 0),
		BackgroundColor3 = Theme.panelDark,
		BackgroundTransparency = 0.2,
		Parent = gui,
	}, { Ui.corner(UDim.new(1, 0)), Ui.stroke(Theme.outline, 2, 0.4) })
	for i, s in segments do
		Ui.new("Frame", {
			Name = "Segment" .. i,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1 - s.from),
			Size = UDim2.fromScale(1, s.to - s.from),
			BackgroundColor3 = s.color,
			BorderSizePixel = 0,
			Parent = bar,
		})
	end
	-- Markers live in their own layer so they can stick out left of the bar without the bar clipping them.
	local markers = Ui.new("Frame", {
		Name = "Markers",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
		Parent = bar,
	})
	return setmetatable({ bar = bar, markers = markers, byPlayer = {} }, RaceMeter)
end

local function marker(self, player: Player): ImageLabel
	local existing = self.byPlayer[player]
	if existing then
		return existing
	end
	local isMe = player == Players.LocalPlayer
	local image = Ui.new("ImageLabel", {
		Name = player.Name,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(0, -4, 1, 0),
		Size = UDim2.fromOffset(if isMe then 30 else 24, if isMe then 30 else 24),
		BackgroundColor3 = Theme.panel,
		ZIndex = if isMe then 4 else 3,
		Parent = self.markers,
	}, { Ui.corner(UDim.new(1, 0)), Ui.stroke(if isMe then Theme.gold else Theme.text, if isMe then 3 else 2, 0) })
	self.byPlayer[player] = image
	task.spawn(function()
		local ok, url = pcall(function()
			return Players:GetUserThumbnailAsync(
				player.UserId,
				Enum.ThumbnailType.HeadShot,
				Enum.ThumbnailSize.Size48x48
			)
		end)
		if ok and image.Parent then
			image.Image = url
		end
	end)
	return image
end

-- Puts a player's headshot at `fraction` of the way up (clamped to 0..1).
function RaceMeter:set(player: Player, fraction: number)
	local image = marker(self, player)
	Ui.tween(image, 0.4, { Position = UDim2.new(0, -4, 1 - math.clamp(fraction, 0, 1), 0) })
end

function RaceMeter:remove(player: Player)
	local image = self.byPlayer[player]
	if image then
		image:Destroy()
		self.byPlayer[player] = nil
	end
end

return RaceMeter
