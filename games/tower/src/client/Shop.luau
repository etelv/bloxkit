-- The shop panel: a card per item, bought with coins on the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage.Kit.Net)
local Theme = require(ReplicatedStorage.Kit.Theme)
local Ui = require(ReplicatedStorage.KitClient.Ui)
local Config = require(ReplicatedStorage.Game.Config)

local Shop = {}

local player = Players.LocalPlayer
local panel: Frame
local setOpen: (boolean) -> ()
local buttons: { [string]: TextButton } = {}

local function owned(id: string): boolean
	return table.find(string.split(player:GetAttribute("Owned") or "", ","), id) ~= nil
end

function Shop.refresh()
	local coins = player:GetAttribute("Coins") or 0
	for id, button in buttons do
		local item
		for _, it in Config.shop do
			if it.id == id then
				item = it
			end
		end
		if owned(id) then
			button.Text = "Owned"
			button.BackgroundColor3 = Theme.good
		else
			button.Text = ("%d 💰"):format(item.price)
			button.BackgroundColor3 = if coins >= item.price then Theme.accent else Theme.muted
		end
	end
end

function Shop.toggle(open: boolean?)
	local show = if open == nil then not (panel.Parent :: ScreenGui).Enabled else open
	setOpen(show)
	if show then
		Shop.refresh()
	end
end

function Shop.build(gui: ScreenGui)
	local buy = Net.func("Buy")
	panel, setOpen = Ui.modal(gui, "Shop", Vector2.new(620, 350))
	Ui.label("SHOP", 38, { Position = UDim2.fromOffset(24, 14), Parent = panel })
	Ui.label("Spend the coins you find on the climb", 20, {
		FontFace = Theme.fontBody,
		TextColor3 = Theme.muted,
		Position = UDim2.fromOffset(26, 58),
		Parent = panel,
	})
	Ui.button({
		Text = "X",
		Color = Theme.bad,
		TextColor3 = Theme.text,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 14),
		Size = UDim2.fromOffset(44, 44),
		OnClick = function()
			Shop.toggle(false)
		end,
		Parent = panel,
	})
	local row = Ui.new("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(20, 96),
		Size = UDim2.new(1, -40, 1, -116),
		Parent = panel,
	}, { Ui.list(Enum.FillDirection.Horizontal, 14) })
	for i, item in Config.shop do
		local card = Ui.new("Frame", {
			LayoutOrder = i,
			Size = UDim2.new(1 / #Config.shop, -10, 1, 0),
			BackgroundColor3 = Theme.panelDark,
			Parent = row,
		}, { Ui.corner(), Ui.padding(12) })
		Ui.label(
			item.icon,
			46,
			{ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Parent = card }
		)
		Ui.label(item.name, 22, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 62),
			Parent = card,
		})
		Ui.label(item.description, 19, {
			FontFace = Theme.fontBody,
			TextColor3 = Theme.muted,
			AutomaticSize = Enum.AutomaticSize.None,
			TextWrapped = true,
			Size = UDim2.new(1, 0, 0, 48),
			Position = UDim2.fromOffset(0, 90),
			Parent = card,
		})
		buttons[item.id] = Ui.button({
			Text = "",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.new(1, 0, 0, 44),
			OnClick = function()
				if owned(item.id) then
					return
				end
				local ok, message = buy:InvokeServer(item.id)
				Ui.toast(message, if ok then Theme.good else Theme.bad)
				Shop.refresh()
			end,
			Parent = card,
		})
	end
end

return Shop
