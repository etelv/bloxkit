-- The HUD: coins and the backpack bar top left (from the Player attributes Main mirrors), the Upgrades button top
-- right with the daily reward (when it's ready) and VIP (while the pass is for sale and not owned) under it, and
-- toasts for Full, Sold and Notify. Builds the upgrades panel too.
--   Hud.start()   once, from Main.client
-- Names a check can find in PlayerGui.Hud: Coins (pill, its label "Label"), Backpack (card: Count, Bar.Fill),
-- Hint (the "Full! Go sell" pill), UpgradesButton, DailyButton, VipButton.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Kit.Net)
local Numbers = require(ReplicatedStorage.Kit.Numbers)
local Theme = require(ReplicatedStorage.Kit.Theme)
local Ui = require(ReplicatedStorage.KitClient.Ui)
local Fx = require(ReplicatedStorage.KitClient.Fx)
local Juice = require(ReplicatedStorage.KitClient.Juice)
local Config = require(ReplicatedStorage.Game.Config)
local Upgrades = require(script.Parent.Upgrades)

local Hud = {}

local player = Players.LocalPlayer

local function attr(name: string, default: number): number
	local v = player:GetAttribute(name)
	return if type(v) == "number" then v else default
end

function Hud.start()
	local gui = Ui.screen("Hud", 10)

	-- Coins, top left.
	local coinPill, coinLabel = Ui.pill("💰 0", { Name = "Coins", Position = UDim2.fromOffset(16, 16), Parent = gui })
	coinLabel.Name = "Label"

	-- Backpack card under it: label, count / capacity, and a bar that turns red when full.
	local card = Ui.new("Frame", {
		Name = "Backpack",
		Position = UDim2.fromOffset(16, 72),
		Size = UDim2.fromOffset(300, 82),
		BackgroundColor3 = Theme.panel,
		BackgroundTransparency = 0.08,
		Parent = gui,
	}, { Ui.corner(), Ui.stroke(Theme.outline, 2, 0.5), Ui.padding(10, 14) })
	Ui.label("BACKPACK", 22, { Parent = card })
	local countLabel = Ui.label("0 / 0", 22, {
		Name = "Count",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Parent = card,
	})
	local bar = Ui.new("Frame", {
		Name = "Bar",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundColor3 = Theme.panelDark,
		Parent = card,
	}, { Ui.corner(UDim.new(1, 0)) })
	local fill = Ui.new("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Theme.good,
		Parent = bar,
	}, { Ui.corner(UDim.new(1, 0)) })
	local hint = Ui.pill("Full! Go sell 💰", {
		Name = "Hint",
		Position = UDim2.fromOffset(16, 164),
		BackgroundColor3 = Theme.bad,
		BackgroundTransparency = 0,
		Visible = false,
		Parent = gui,
	})

	-- Upgrades, top right (clear of the thumbstick and jump button on phones, and of the toasts top centre).
	local upgradesButton = Ui.button({
		Name = "UpgradesButton",
		Text = "🛒 Upgrades",
		Color = Theme.info,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 16),
		Size = UDim2.fromOffset(190, 52),
		TextSize = 24,
		OnClick = function()
			Upgrades.toggle()
		end,
		Parent = gui,
	})
	Juice.depth(upgradesButton)
	Juice.shine(upgradesButton)
	Upgrades.build(gui)

	-- The daily reward, under Upgrades while it's ready (KitServer.Daily: a new UTC day since the last claim).
	local claiming = false
	local daily: TextButton
	daily = Ui.button({
		Name = "DailyButton",
		Text = "💰 Daily reward",
		Color = Theme.good,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 80),
		Size = UDim2.fromOffset(190, 52),
		TextSize = 22,
		Visible = false,
		OnClick = function()
			if claiming then
				return
			end
			claiming = true
			local ok, reward, streak = Net.func("ClaimDaily"):InvokeServer()
			claiming = false
			if ok then
				Juice.reward("DAILY REWARD", ("Day %d · +%s 💰"):format(streak, Numbers.format(reward)), Theme.good)
				Juice.fly("💰", 10, daily.AbsolutePosition + daily.AbsoluteSize / 2, coinPill)
				Fx.sound(Fx.sounds.ping, 0.5, 1.3)
			else
				Ui.toast(tostring(reward))
			end
		end,
		Parent = gui,
	})
	Juice.depth(daily)
	Juice.shine(daily, 2)
	Juice.attention(daily) -- only moves while it's showing
	task.spawn(function()
		while gui.Parent do
			local today = math.floor(workspace:GetServerTimeNow() / 86400)
			local ready = player:GetAttribute("DailyDay") ~= nil and today > attr("DailyDay", 0)
			if ready and not daily.Visible then
				Ui.pop(daily)
			end
			daily.Visible = ready
			task.wait(1)
		end
	end)

	-- VIP, while the pass has an id and the player doesn't have it. Roblox shows the price and handles the rest.
	local vip = Ui.button({
		Name = "VipButton",
		Text = "🏆 VIP",
		Color = Theme.gold,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 144),
		Size = UDim2.fromOffset(190, 52),
		TextSize = 22,
		Visible = false,
		OnClick = function()
			MarketplaceService:PromptGamePassPurchase(player, Config.passes.vip)
		end,
		Parent = gui,
	})
	Juice.rainbow(vip)
	Juice.shine(vip)
	local function refreshVip()
		vip.Visible = Config.passes.vip ~= 0 and player:GetAttribute("Pass_vip") ~= true
	end
	player:GetAttributeChangedSignal("Pass_vip"):Connect(refreshVip)
	refreshVip()

	-- Coins count up to the new balance rather than jumping.
	local counter = Ui.new("NumberValue", { Value = attr("Coins", 0) })
	local function showCoins()
		coinLabel.Text = "💰 " .. Numbers.format(math.floor(counter.Value + 0.5))
	end
	counter.Changed:Connect(showCoins)
	showCoins()
	player:GetAttributeChangedSignal("Coins"):Connect(function()
		local coins = attr("Coins", 0)
		if coins > counter.Value then
			Ui.pop(coinPill)
		end
		Ui.tween(counter, 0.4, { Value = coins })
	end)

	local wasFull = false
	local function refreshBackpack()
		local count = attr("BackpackCount", 0)
		local capacity = math.max(attr("Capacity", 1), 1)
		local full = count >= capacity
		countLabel.Text = Numbers.format(count) .. " / " .. Numbers.format(capacity)
		countLabel.TextColor3 = if full then Theme.bad else Theme.text
		fill.BackgroundColor3 = if full then Theme.bad else Theme.good
		Ui.tween(fill, 0.25, { Size = UDim2.fromScale(math.clamp(count / capacity, 0, 1), 1) })
		hint.Visible = full
		if full and not wasFull then
			Ui.pop(hint)
		end
		wasFull = full
	end
	for _, name in { "BackpackCount", "Capacity" } do
		player:GetAttributeChangedSignal(name):Connect(refreshBackpack)
	end
	player:GetAttributeChangedSignal("BackpackCount"):Connect(function()
		if attr("BackpackCount", 0) > 0 then
			Ui.pop(card, 1.05)
		end
	end)
	refreshBackpack()

	-- Full fires on every swing at a full backpack: say it once in a while, not every hit.
	local lastFull = 0
	Net.event("Full").OnClientEvent:Connect(function()
		Ui.pop(hint)
		if os.clock() - lastFull > 4 then
			lastFull = os.clock()
			Ui.toast("Backpack full! Sell it at the pad", Theme.bad)
			Fx.sound(Fx.sounds.ping, 0.4, 0.6)
		end
	end)

	Net.event("Sold").OnClientEvent:Connect(function(count: number, coins: number)
		Ui.toast(
			("Sold %s ore for %s coins"):format(
				Numbers.format(tonumber(count) or 0),
				Numbers.format(tonumber(coins) or 0)
			),
			Theme.good
		)
		Fx.sound(Fx.sounds.ping, 0.5, 1.2)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			Fx.burst(root.Position, Theme.gold, 40)
			Juice.fly("💰", math.clamp(tonumber(count) or 1, 3, 12), root.Position, coinPill)
		end
		-- The moment VIP means something: what it would have added to this sale (roblox-game-design: offers at
		-- natural moments, not on join). Only while the pass is for sale and they don't have it.
		if vip.Visible then
			local extra = math.floor((tonumber(coins) or 0) * Config.vipSellBonus) - (tonumber(coins) or 0)
			if extra > 0 then
				task.delay(1.2, function()
					Ui.toast(("🏆 VIP would have paid +%s more"):format(Numbers.format(extra)), Theme.gold, 3.5)
					local stop = Juice.attention(vip)
					task.delay(6, stop)
				end)
			end
		end
	end)

	Net.event("Notify").OnClientEvent:Connect(function(text: any)
		Ui.toast(tostring(text))
	end)
end

return Hud
