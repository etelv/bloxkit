-- The HUD: stage card with progress, coin and win counters, the Shop / Skip / Checkpoint buttons, and the
-- moments (checkpoint, new zone, coin, victory).
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local Net = require(ReplicatedStorage.Kit.Net)
local Theme = require(ReplicatedStorage.Kit.Theme)
local Ui = require(ReplicatedStorage.KitClient.Ui)
local Fx = require(ReplicatedStorage.KitClient.Fx)
local Juice = require(ReplicatedStorage.KitClient.Juice)
local Motion = require(ReplicatedStorage.KitClient.Motion)
local RaceMeter = require(ReplicatedStorage.KitClient.RaceMeter)
local Config = require(ReplicatedStorage.Game.Config)
local Zones = require(ReplicatedStorage.Game.Zones)
local Ambience = require(script.Parent.Ambience)
local Shop = require(script.Parent.Shop)

local Hud = {}

local player = Players.LocalPlayer

local GUIDE_LINES = {
	"Hey climber! I'm Gus. Every pad you touch saves your stage.",
	"Red glowing stuff is deadly. Jump over it!",
	"Green pads launch you up. Glass tiles vanish, so keep moving!",
	"Grab coins on the way and spend them at the shop stall.",
	"Stuck? Skip a stage for 10 coins. Now go reach the top!",
}

function Hud.start()
	local gui = Ui.screen("Hud", 10)

	-- Stage card, top left.
	local card = Ui.new("Frame", {
		Name = "StageCard",
		Position = UDim2.fromOffset(16, 16),
		Size = UDim2.fromOffset(290, 80),
		BackgroundColor3 = Theme.panel,
		BackgroundTransparency = 0.08,
		Parent = gui,
	}, { Ui.corner(), Ui.stroke(Theme.outline, 2, 0.5), Ui.padding(10, 14) })
	local stageTitle = Ui.label("LOBBY", 28, { Parent = card })
	local zoneLabel = Ui.label("", 20, {
		FontFace = Theme.fontBody,
		TextColor3 = Theme.muted,
		Position = UDim2.fromOffset(0, 32),
		Parent = card,
	})
	local bar = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 8),
		BackgroundColor3 = Theme.panelDark,
		Parent = card,
	}, { Ui.corner(UDim.new(1, 0)) })
	local fill = Ui.new("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Theme.good,
		Parent = bar,
	}, { Ui.corner(UDim.new(1, 0)) })

	-- Counters, top right.
	local counters = Ui.new("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 16),
		Size = UDim2.fromOffset(380, 46),
		BackgroundTransparency = 1,
		Parent = gui,
	}, { Ui.list(Enum.FillDirection.Horizontal, 10, Enum.HorizontalAlignment.Right) })
	local winsPill, winsLabel = Ui.pill("🏆 0", { LayoutOrder = 1, Parent = counters })
	local coinPill, coinLabel = Ui.pill("💰 0", { LayoutOrder = 2, Parent = counters })
	local musicButton
	musicButton = Ui.button({
		Text = "🎵",
		LayoutOrder = 3,
		Color = Theme.panel,
		TextColor3 = Theme.text,
		Size = UDim2.fromOffset(46, 46),
		OnClick = function()
			musicButton.TextTransparency = if Ambience.toggleMusic() then 0.65 else 0
		end,
		Parent = counters,
	})

	-- Buttons: bottom centre with a mouse; on a touch screen a column on the left, clear of the thumbstick and
	-- the jump button.
	local touch = Ui.isTouch()
	local buttons = Ui.new("Frame", {
		AnchorPoint = if touch then Vector2.new(0, 0) else Vector2.new(0.5, 1),
		Position = if touch then UDim2.fromOffset(16, 104) else UDim2.new(0.5, 0, 1, -18),
		Size = if touch then UDim2.fromOffset(170, 180) else UDim2.fromOffset(520, 54),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		if touch
			then Ui.list(Enum.FillDirection.Vertical, 6, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Top)
			else Ui.list(Enum.FillDirection.Horizontal, 12),
	})
	local shopButton = Ui.button({
		Text = "🛒 Shop",
		LayoutOrder = 1,
		Size = UDim2.fromOffset(if touch then 170 else 150, if touch then 44 else 50),
		Color = Theme.info,
		OnClick = function()
			Shop.toggle()
		end,
		Parent = buttons,
	})
	Juice.shine(shopButton)
	Ui.button({
		Text = ("⏭ Skip · %d💰"):format(Config.skipPrice),
		LayoutOrder = 2,
		Size = UDim2.fromOffset(170, if touch then 44 else 50),
		OnClick = function()
			Net.event("Skip"):FireServer()
		end,
		Parent = buttons,
	})
	Ui.button({
		Text = "📍 Checkpoint",
		LayoutOrder = 3,
		Size = UDim2.fromOffset(170, if touch then 44 else 50),
		Color = Theme.panel,
		TextColor3 = Theme.text,
		OnClick = function()
			Net.event("Respawn"):FireServer()
		end,
		Parent = buttons,
	})

	Shop.build(gui)

	-- Everyone's progress up the tower, a segment per zone in its colour (after Tower of Hell's height meter).
	local segments = {}
	for i, zone in Config.zones do
		local nextFrom = if Config.zones[i + 1] then Config.zones[i + 1].from else Config.stages + 1
		table.insert(
			segments,
			{ from = (zone.from - 1) / Config.stages, to = (nextFrom - 1) / Config.stages, color = zone.accent }
		)
	end
	local meter = RaceMeter.new(gui, segments)
	local function track(other: Player)
		local function update()
			meter:set(other, (other:GetAttribute("Stage") or 0) / Config.stages)
		end
		other:GetAttributeChangedSignal("Stage"):Connect(update)
		update()
	end
	for _, other in Players:GetPlayers() do
		track(other)
	end
	Players.PlayerAdded:Connect(track)
	Players.PlayerRemoving:Connect(function(other)
		meter:remove(other)
	end)

	-- Gus idles and waves on a loop (played here, so only this client animates him; that's all it needs).
	task.spawn(function()
		local lobby = workspace:WaitForChild("Map"):WaitForChild("Lobby")
		local guide = lobby:WaitForChild("Guide", 10)
		local humanoid = guide and guide:FindFirstChildOfClass("Humanoid")
		if not humanoid then
			return
		end
		local animator = humanoid:FindFirstChildOfClass("Animator") or Ui.new("Animator", { Parent = humanoid })
		local animation = Ui.new("Animation", { AnimationId = Config.guideAnimation })
		local wave = animator:LoadAnimation(animation)
		wave.Looped = true
		wave:Play()
	end)

	-- Lobby prompts: the shop stall opens the shop, the guide gives a tip each time.
	local nextLine = 1
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Name == "OpenShop" then
			Shop.toggle(true)
		elseif prompt.Name == "TalkGuide" then
			local line = GUIDE_LINES[nextLine]
			nextLine = nextLine % #GUIDE_LINES + 1
			local ok = pcall(function()
				TextChatService:DisplayBubble(prompt.Parent, line)
			end)
			if not ok then
				Ui.toast("Gus: " .. line)
			end
		end
	end)

	local shownZone = nil
	local function refresh()
		local stage = player:GetAttribute("Stage") or 0
		local zone, zoneIndex = Zones.of(stage)
		stageTitle.Text = if stage == 0 then "LOBBY" else ("STAGE %d / %d"):format(stage, Config.stages)
		zoneLabel.Text = if stage == 0 then "Head to pad 1 to start!" else zone.name
		Ui.tween(fill, 0.4, { Size = UDim2.fromScale(stage / Config.stages, 1) })
		winsLabel.Text = "🏆 " .. (player:GetAttribute("Wins") or 0)
		coinLabel.Text = "💰 " .. (player:GetAttribute("Coins") or 0)
		if zoneIndex ~= shownZone then
			if shownZone ~= nil and stage > 0 and stage == zone.from then
				Ui.banner(zone.name:upper(), ("Stages %d and up"):format(zone.from), zone.accent)
			end
			Ambience.set(zone, if shownZone == nil then 0 else 3)
			shownZone = zoneIndex
		end
		Shop.refresh()
	end
	for _, name in { "Stage", "Coins", "Wins", "Owned" } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	player:GetAttributeChangedSignal("Coins"):Connect(function()
		Ui.pop(coinPill)
	end)
	player:GetAttributeChangedSignal("Wins"):Connect(function()
		Ui.pop(winsPill)
	end)
	refresh()

	local hidden: { BasePart } = {}
	Net.event("Coin").OnClientEvent:Connect(function(coin: BasePart?)
		if not coin then
			return
		end
		Motion.stopSpin(coin)
		coin.Transparency = 1
		table.insert(hidden, coin)
		Fx.burst(coin.Position, Theme.gold, 16)
		Fx.sound(Fx.sounds.ping, 0.35, 1.2)
		Juice.fly("💰", 2, coin.Position, coinPill)
	end)

	Net.event("Checkpoint").OnClientEvent:Connect(function(stage: number)
		Ui.toast(("Checkpoint! Stage %d"):format(stage), Theme.good)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			Fx.burst(root.Position, Theme.good, 30)
		end
	end)

	Net.event("Finish").OnClientEvent:Connect(function(wins: number)
		Juice.reward("YOU MADE IT! 🏆", ("Win #%d"):format(wins), Theme.gold, 4)
		Fx.confetti(80)
		task.delay(6, function()
			for _, coin in hidden do
				coin.Transparency = 0
			end
			table.clear(hidden)
		end)
	end)

	Net.event("Notify").OnClientEvent:Connect(function(text: string)
		Ui.toast(text, Theme.bad)
	end)
end

return Hud
