-- Blox Tower's server: checkpoints, coins, the finish, the shop and skips, with progress saved per player.
-- The client sees the player's state through attributes on their Player (Stage, Coins, Wins, Owned).
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Net = require(ReplicatedStorage.Kit.Net)
local Tags = require(ReplicatedStorage.Kit.Tags)
local Data = require(ServerScriptService.KitServer.Data)
local Behaviors = require(ServerScriptService.KitServer.Behaviors)
local Session = require(ServerScriptService.KitServer.Session)
local Receipts = require(ServerScriptService.KitServer.Receipts)
local Config = require(ReplicatedStorage.Game.Config)
local Map = require(script.Parent.Map)

if not workspace:FindFirstChild("Map") then
	warn("[Tower] no Workspace.Map, building it now (run npm run build to save it with the place)")
	Map.build()
end
local map = workspace.Map
local lobbySpawn = map.Lobby.Spawn
local pads: { [number]: SpawnLocation } = {}
for _, pad in map.Checkpoints:GetChildren() do
	pads[pad:GetAttribute("Stage")] = pad
end

local checkpointEvent = Net.event("Checkpoint")
local coinEvent = Net.event("Coin")
local finishEvent = Net.event("Finish")
local notifyEvent = Net.event("Notify")
local skipEvent = Net.event("Skip")
local respawnEvent = Net.event("Respawn")
local buyFunction = Net.func("Buy")

Players.RespawnTime = 1.5
Data.configure({
	store = Config.dataStore,
	template = Config.data,
})
Data.start()
Behaviors.start()

local shopItems = {}
for _, item in Config.shop do
	shopItems[item.id] = item
end
local collected: { [Player]: { [BasePart]: boolean } } = {}

local function spawnFor(stage: number): SpawnLocation
	return pads[stage] or lobbySpawn
end

local function sendTo(player: Player, stage: number)
	player.RespawnLocation = spawnFor(stage)
	local character = player.Character
	if character then
		character:PivotTo(spawnFor(stage).CFrame + Vector3.new(0, 4, 0))
	end
end

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 70, 70)),
	ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 170, 50)),
	ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 240, 70)),
	ColorSequenceKeypoint.new(0.6, Color3.fromRGB(80, 230, 110)),
	ColorSequenceKeypoint.new(0.8, Color3.fromRGB(80, 160, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 100, 255)),
})

-- Applies what the player owns to their character.
local function equip(player: Player, character: Model)
	local data = Data.get(player)
	local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 5)
	if not data or not humanoid then
		return
	end
	humanoid.WalkSpeed = if data.owned.swift then 20 else 16
	humanoid.UseJumpPower = false
	humanoid.JumpHeight = if data.owned.spring then 8.6 else 7.2
	local root = character:FindFirstChild("HumanoidRootPart") or character:WaitForChild("HumanoidRootPart", 5)
	if data.owned.trail and root and not root:FindFirstChild("RainbowTrail") then
		local a0 = Instance.new("Attachment")
		a0.Name = "TrailTop"
		a0.Position = Vector3.new(0, 0.9, 0)
		a0.Parent = root
		local a1 = Instance.new("Attachment")
		a1.Name = "TrailBottom"
		a1.Position = Vector3.new(0, -0.9, 0)
		a1.Parent = root
		local trail = Instance.new("Trail")
		trail.Name = "RainbowTrail"
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Color = RAINBOW
		trail.Lifetime = 0.6
		trail.LightEmission = 0.4
		trail.Transparency = NumberSequence.new(0.1, 1)
		trail.Parent = root
	end
end

Session.start({
	leaderstats = { "Stage", "Wins" },
	-- What the HUD sees; Owned is a list of item ids ("trail,swift").
	attributes = function(data)
		local owned = {}
		for id in data.owned do
			table.insert(owned, id)
		end
		return { Stage = data.stage, Coins = data.coins, Wins = data.wins, Owned = table.concat(owned, ",") }
	end,
	onLoaded = function(player, data)
		collected[player] = {}
		if data.stage > Config.stages then
			Data.update(player, function(d)
				d.stage = 0
			end)
		end
		if data.stage > 0 then
			sendTo(player, data.stage)
		end
	end,
	onCharacter = equip,
	onLeaving = function(player)
		collected[player] = nil
	end,
})

Behaviors.onTouch(Tags.Checkpoint, function(player, pad)
	local data = Data.get(player)
	local stage = pad:GetAttribute("Stage")
	if not data or stage <= data.stage then
		return
	end
	Data.update(player, function(d)
		d.stage = stage
	end)
	player.RespawnLocation = pad :: SpawnLocation
	checkpointEvent:FireClient(player, stage)
end, 1)

Behaviors.onTouch(Tags.Coin, function(player, coin)
	local set = collected[player]
	if not set or set[coin] or not Data.get(player) then
		return
	end
	set[coin] = true
	Data.update(player, function(d)
		d.coins += (coin:GetAttribute("Value") or 1) * Config.coinValue
	end)
	coinEvent:FireClient(player, coin)
end, 0)

Behaviors.onTouch(Tags.Finish, function(player)
	local data = Data.get(player)
	if not data or data.stage < Config.stages then
		return
	end
	Data.update(player, function(d)
		d.wins += 1
		d.stage = 0
	end)
	collected[player] = {}
	player.RespawnLocation = lobbySpawn
	finishEvent:FireClient(player, data.wins)
	task.delay(6, function()
		local current = Data.get(player)
		if player.Parent and current and current.stage == 0 then
			sendTo(player, 0)
		end
	end)
end, 2)

-- Moves a player on a stage, paying with coins (or not, when they paid Robux). Returns whether it did.
local function skip(player: Player, withCoins: boolean): boolean
	local data = Data.get(player)
	if not data or data.stage >= Config.stages then
		return false
	end
	Data.update(player, function(d)
		if withCoins then
			d.coins -= Config.skipPrice
		end
		d.stage += 1
	end)
	sendTo(player, data.stage)
	checkpointEvent:FireClient(player, data.stage)
	return true
end

skipEvent.OnServerEvent:Connect(function(player)
	local data = Data.get(player)
	if not data then
		return
	end
	if data.stage >= Config.stages then
		notifyEvent:FireClient(player, "That's the last stage. Go get the gold!")
	elseif data.coins < Config.skipPrice then
		if Config.products.skip ~= 0 then
			MarketplaceService:PromptProductPurchase(player, Config.products.skip)
		else
			notifyEvent:FireClient(player, ("Skipping costs %d coins"):format(Config.skipPrice))
		end
	else
		skip(player, true)
	end
end)

-- The Robux skip. Until Config has the product's id it's 0, which Roblox never sends, so only the Studio test
-- hook (Receipts) can reach it.
Receipts.handle(Config.products.skip, function(player)
	return skip(player, false)
end)
Receipts.start()

local lastRespawn: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
respawnEvent.OnServerEvent:Connect(function(player)
	if os.clock() - (lastRespawn[player] or 0) < 1.5 then
		return
	end
	lastRespawn[player] = os.clock()
	player:LoadCharacterAsync()
end)

buyFunction.OnServerInvoke = function(player, id)
	local item = shopItems[id]
	local data = Data.get(player)
	if not item or not data then
		return false, "That's not for sale"
	end
	if data.owned[id] then
		return false, "You already have it"
	end
	if data.coins < item.price then
		return false, ("You need %d more coins"):format(item.price - data.coins)
	end
	Data.update(player, function(d)
		d.coins -= item.price
		d.owned[id] = true
	end)
	if player.Character then
		equip(player, player.Character)
	end
	return true, item.name .. " is yours!"
end

print(("[Tower] ready: %d stages"):format(Config.stages))
