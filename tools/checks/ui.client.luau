-- Client check: the HUD fits the screen. For every visible element of every ScreenGui: off the screen, spilling
-- out of the panel it sits on, overlapping another top-level element, a button under the touch controls
-- (thumbstick bottom-left, jump bottom-right), or text smaller than 11 px as drawn.
--   npm run playtest -- --client tools/checks/ui.client.luau     (tools/device.mjs runs it per device)
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
task.wait(1)
local view = workspace.CurrentCamera.ViewportSize
local inset = GuiService:GetGuiInset()
-- A modal menu hides the touch controls while it's open (Ui.modal), so then nothing can sit under them.
local touch = UserInputService.TouchEnabled and GuiService.TouchControlsEnabled
local problems, checked = {}, 0

local function box(o: GuiObject)
	local p, s = o.AbsolutePosition, o.AbsoluteSize
	-- AbsolutePosition counts from below the top bar for every ScreenGui (one that ignores the inset starts at
	-- -inset), so screen position is always AbsolutePosition + inset.
	return { x = p.X, y = p.Y + inset.Y, w = s.X, h = s.Y, name = o:GetFullName():gsub("^.-PlayerGui%.", "") }
end

local function overlaps(a, b): boolean
	return a.x < b.x + b.w - 2 and b.x < a.x + a.w - 2 and a.y < b.y + b.h - 2 and b.y < a.y + a.h - 2
end

-- The touch controls: the jump button where Roblox put it, and the thumbstick's resting area bottom-left.
local thumb = { x = 0, y = view.Y * 0.62, w = view.X * 0.3, h = view.Y * 0.38 }
local jump = { x = view.X * 0.78, y = view.Y * 0.6, w = view.X * 0.22, h = view.Y * 0.4 }
local touchGui = playerGui:FindFirstChild("TouchGui")
local jumpButton = touchGui and touchGui:FindFirstChild("JumpButton", true)
if jumpButton and jumpButton.AbsoluteSize.X > 0 then
	local p, s = jumpButton.AbsolutePosition, jumpButton.AbsoluteSize
	jump = { x = p.X - 8, y = p.Y - 8 + inset.Y, w = s.X + 16, h = s.Y + 16 }
end

local ROBLOX_GUIS = { TouchGui = true, ProximityPrompts = true, BubbleChat = true, Freecam = true, Confetti = true }

local tops = {}
for _, gui in playerGui:GetChildren() do
	-- Roblox's own GUIs aren't the game's: the touch controls, and proximity prompts (they follow a point in the
	-- world, so they may well be half off the screen). Confetti is meant to cover the screen.
	if not gui:IsA("ScreenGui") or not gui.Enabled or ROBLOX_GUIS[gui.Name] then
		continue
	end
	for _, o in gui:GetDescendants() do
		if not o:IsA("GuiObject") or not o.Visible then
			continue
		end
		-- Hidden under a hidden parent, or decoration (KitClient.Juice's shine, 3D edge, rays: the "Decoration"
		-- attribute) that belongs to the element it decorates.
		local hidden = o:GetAttribute("Decoration") == true
		local a = o.Parent
		while not hidden and a and a ~= gui do
			if a:IsA("GuiObject") and (not a.Visible or a:GetAttribute("Decoration") == true) then
				hidden = true
				break
			end
			a = a.Parent
		end
		if hidden or o.AbsoluteSize.X < 1 then
			continue
		end
		checked += 1
		local b = box(o)
		if b.x < -2 or b.y < -2 or b.x + b.w > view.X + 2 or b.y + b.h > view.Y + 2 then
			table.insert(
				problems,
				("%s is off the screen (%d,%d %dx%d in %dx%d)"):format(b.name, b.x, b.y, b.w, b.h, view.X, view.Y)
			)
		end
		-- Inside a visible panel (a parent with a background), it must stay within the panel.
		local parent = o.Parent
		if parent and parent:IsA("GuiObject") and parent.BackgroundTransparency < 1 and not parent.ClipsDescendants then
			local pb = box(parent)
			if b.x < pb.x - 2 or b.y < pb.y - 2 or b.x + b.w > pb.x + pb.w + 2 or b.y + b.h > pb.y + pb.h + 2 then
				table.insert(problems, ("%s spills out of %s"):format(b.name, pb.name))
			end
		end
		if
			(o:IsA("TextLabel") or o:IsA("TextButton"))
			and o.Text ~= ""
			and o.TextBounds.Y > 0
			and o.TextBounds.Y < 11
		then
			table.insert(problems, ("%s text is %dpx tall"):format(b.name, o.TextBounds.Y))
		end
		if touch and o:IsA("GuiButton") and (overlaps(b, thumb) or overlaps(b, jump)) then
			table.insert(problems, ("%s sits under the touch controls"):format(b.name))
		end
		if o.Parent == gui then
			b.modal = o:GetAttribute("Modal") == true
			table.insert(tops, b)
		end
	end
end
-- A modal panel and its backdrop (the "Modal" attribute) are meant to cover the rest of the HUD.
for i = 1, #tops do
	for j = i + 1, #tops do
		if not tops[i].modal and not tops[j].modal and overlaps(tops[i], tops[j]) then
			table.insert(problems, ("%s overlaps %s"):format(tops[i].name, tops[j].name))
		end
	end
end
if #problems > 0 then
	return ("FAIL %dx%d%s: %s"):format(view.X, view.Y, if touch then " touch" else "", table.concat(problems, "; "))
end
return ("PASS %dx%d%s: %d elements fit"):format(view.X, view.Y, if touch then " touch" else "", checked)
