-- The upgrades panel (a Ui.modal): one card per upgrade in Config.upgrades with its level, value and the price of
-- the next level, bought through the Buy remote. Also the world prompts: OpenUpgrades on the upgrade stand opens
-- the panel, UnlockZone on a gate (attribute Zone) calls Unlock.
--   Upgrades.build(hudGui)   once; then Upgrades.toggle(open?) from a button
-- Setting the "Open" attribute on PlayerGui.Upgrades to true or false opens or closes it too (used by checks).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Curves = require(ReplicatedStorage.Kit.Curves)
local Net = require(ReplicatedStorage.Kit.Net)
local Numbers = require(ReplicatedStorage.Kit.Numbers)
local Theme = require(ReplicatedStorage.Kit.Theme)
local Ui = require(ReplicatedStorage.KitClient.Ui)
local Fx = require(ReplicatedStorage.KitClient.Fx)
local Juice = require(ReplicatedStorage.KitClient.Juice)
local Config = require(ReplicatedStorage.Game.Config)

local Upgrades = {}

local player = Players.LocalPlayer

-- How each upgrade's value reads on its card ("%s" is the value); others show the plain number.
local VALUE_TEXT = {
	power = "%s damage a hit",
	capacity = "Holds %s ore",
}

local panel: Frame
local panelGui: ScreenGui
local setOpen: (boolean) -> ()
local cards: { [string]: { card: Frame, level: TextLabel, value: TextLabel, nextValue: TextLabel, buy: TextButton } } =
	{}

-- The same curves KitServer.Economy charges (Kit.Curves); the server's word is final, these are for showing.
local function value(id: string, level: number): number
	return Curves.value(Config.upgrades[id], level)
end

function Upgrades.cost(id: string, level: number): number
	return Curves.cost(Config.upgrades[id], level)
end

-- The player's level of an upgrade, from its attribute: "power" -> PowerLevel.
function Upgrades.level(id: string): number
	return player:GetAttribute(id:sub(1, 1):upper() .. id:sub(2) .. "Level") or 1
end

local function valueText(id: string, v: number): string
	return (VALUE_TEXT[id] or "%s"):format(Numbers.format(v))
end

-- Upgrade ids, cheapest first (Config.upgrades is a dictionary, so it has no order of its own).
local function ids(): { string }
	local list = {}
	for id in Config.upgrades do
		table.insert(list, id)
	end
	table.sort(list, function(a, b)
		local ca, cb = Config.upgrades[a].cost, Config.upgrades[b].cost
		if ca ~= cb then
			return ca < cb
		end
		return a < b
	end)
	return list
end

function Upgrades.refresh()
	local coins = player:GetAttribute("Coins") or 0
	for id, c in cards do
		local up = Config.upgrades[id]
		local level = Upgrades.level(id)
		c.level.Text = ("Level %d / %d"):format(level, up.max)
		c.value.Text = valueText(id, value(id, level))
		if level >= up.max then
			c.nextValue.Text = "Fully upgraded!"
			c.buy.Text = "MAX"
			c.buy.BackgroundColor3 = Theme.good
		else
			local cost = Upgrades.cost(id, level)
			c.nextValue.Text = "Next: " .. valueText(id, value(id, level + 1))
			c.buy.Text = "💰 " .. Numbers.format(cost)
			c.buy.BackgroundColor3 = if coins >= cost then Theme.accent else Theme.muted
		end
	end
end

function Upgrades.isOpen(): boolean
	return panelGui ~= nil and panelGui.Enabled
end

function Upgrades.toggle(open: boolean?)
	local show = if open == nil then not Upgrades.isOpen() else open
	setOpen(show)
	if show then
		Upgrades.refresh()
		if UserInputService.GamepadEnabled and not UserInputService.MouseEnabled and not Ui.isTouch() then
			local first = cards[ids()[1]]
			GuiService.SelectedObject = first and first.buy
		end
	end
end

local buying = false
local function buy(id: string)
	local up = Config.upgrades[id]
	if buying then
		return
	end
	if Upgrades.level(id) >= up.max then
		Ui.toast(up.name .. " is fully upgraded")
		return
	end
	buying = true
	local called, ok, message = pcall(function()
		return Net.func("Buy"):InvokeServer(id)
	end)
	buying = false
	if not called then
		Ui.toast("Couldn't reach the shop, try again", Theme.bad)
		return
	end
	Ui.toast(
		tostring(message or (if ok then up.name .. " upgraded!" else "Can't buy that yet")),
		if ok then Theme.good else Theme.bad
	)
	if ok then
		Fx.sound(Fx.sounds.ping, 0.4, 1.5)
		Ui.pop(cards[id].card, 1.08)
	end
	Upgrades.refresh()
end

local function build(over: ScreenGui)
	local list = ids()
	panel, setOpen = Ui.modal(over, "Upgrades", Vector2.new(660, 400))
	panelGui = panel.Parent :: ScreenGui
	panel.Active = true -- clicks on the panel don't fall through to the backdrop
	Ui.label("UPGRADES", 38, { Position = UDim2.fromOffset(24, 14), Parent = panel })
	Ui.label("Spend coins on better gear", 20, {
		FontFace = Theme.fontBody,
		TextColor3 = Theme.muted,
		Position = UDim2.fromOffset(26, 58),
		Parent = panel,
	})
	Ui.button({
		Name = "Close",
		Text = "X",
		Color = Theme.bad,
		TextColor3 = Theme.text,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 14),
		Size = UDim2.fromOffset(46, 46),
		OnClick = function()
			Upgrades.toggle(false)
		end,
		Parent = panel,
	})
	local row = Ui.new("Frame", {
		Name = "Cards",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(20, 96),
		Size = UDim2.new(1, -40, 1, -116),
		Parent = panel,
	}, { Ui.list(Enum.FillDirection.Horizontal, 14) })
	for i, id in list do
		local up = Config.upgrades[id]
		local card = Ui.new("Frame", {
			Name = id,
			LayoutOrder = i,
			Size = UDim2.new(1 / #list, -10, 1, 0),
			BackgroundColor3 = Theme.panelDark,
			Parent = row,
		}, { Ui.corner(), Ui.padding(12) })
		Ui.label(
			up.icon or "",
			44,
			{ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Parent = card }
		)
		Ui.label(up.name, 26, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 56), Parent = card })
		local function line(name: string, y: number, color: Color3): TextLabel
			return Ui.label("", 20, {
				Name = name,
				FontFace = Theme.fontBody,
				TextColor3 = color,
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, y),
				Parent = card,
			})
		end
		cards[id] = {
			card = card,
			level = line("Level", 90, Theme.muted),
			value = line("Value", 118, Theme.text),
			nextValue = line("Next", 146, Theme.good),
			buy = Ui.button({
				Name = "Buy",
				Text = "",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.fromScale(0.5, 1),
				Size = UDim2.new(1, 0, 0, 50),
				TextSize = 24,
				OnClick = function()
					buy(id)
				end,
				Parent = card,
			}),
		}
	end
end

-- The Zone a prompt opens: an attribute on the prompt or on the gate it sits in.
local function zoneOf(prompt: Instance): number?
	local node: Instance? = prompt
	while node and node ~= workspace do
		local zone = tonumber(node:GetAttribute("Zone"))
		if zone then
			return zone
		end
		node = node.Parent
	end
	return nil
end

local unlocking = false
local function unlock(prompt: ProximityPrompt)
	local zoneId = zoneOf(prompt)
	local zone = zoneId and Config.zones[zoneId]
	if not zone or unlocking then
		return
	end
	unlocking = true
	local called, ok, message = pcall(function()
		return Net.func("Unlock"):InvokeServer(zone.id)
	end)
	unlocking = false
	if not called then
		Ui.toast("Couldn't reach the gate, try again", Theme.bad)
		return
	end
	if ok then
		Juice.reward(zone.name:upper(), "is open! ⛏️", Theme.good, 2.8)
		Fx.sound(Fx.sounds.ping, 0.5, 1.1)
	else
		Ui.toast(tostring(message or "Can't open that yet"), Theme.bad)
	end
end

function Upgrades.build(over: ScreenGui)
	build(over)
	Upgrades.refresh()

	player:GetAttributeChangedSignal("Coins"):Connect(Upgrades.refresh)
	for id in Config.upgrades do
		player:GetAttributeChangedSignal(id:sub(1, 1):upper() .. id:sub(2) .. "Level"):Connect(Upgrades.refresh)
	end

	-- Open/close requests by attribute (consumed, so the same request works twice).
	panelGui:GetAttributeChangedSignal("Open"):Connect(function()
		local want = panelGui:GetAttribute("Open")
		if want == nil then
			return
		end
		panelGui:SetAttribute("Open", nil)
		Upgrades.toggle(want == true)
	end)

	-- Closing by any route (X, the backdrop, B) lets go of gamepad focus, so the trigger mines again.
	panelGui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if
			not panelGui.Enabled
			and GuiService.SelectedObject
			and GuiService.SelectedObject:IsDescendantOf(panelGui)
		then
			GuiService.SelectedObject = nil
		end
	end)
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonB and Upgrades.isOpen() then
			Upgrades.toggle(false)
		end
	end)

	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Name == "OpenUpgrades" then
			Upgrades.toggle(true)
		elseif prompt.Name == "UnlockZone" then
			unlock(prompt)
		end
	end)
end

return Upgrades
