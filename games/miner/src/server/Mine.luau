-- Blox Miner's server rules for mining and selling. Main calls Mine.start() once, after it has made the remotes
-- and configured Data and Economy.
--
-- Mining: a client fires Mine with an ore part; Mine.hit checks it (a tagged Ore in Workspace.Map, not broken,
-- in a zone the player has opened, within Config.reach, their hit cooldown passed, room in the backpack), takes
-- Economy.value("power", level) off the ore's health (one health table for everyone, by part) and fires Hit to
-- that player. At 0 the ore goes in the backpack (Mined) and hides until it grows back after Config.respawnTime.
-- A full backpack refuses the hit and fires Full (at most every FULL_EVERY seconds), so no ore is wasted.
-- Selling: touching a SellPad turns the whole backpack into coins and fires Sold.
--
-- Mine.hit(player, ore) -> (ok, what, hp?) is exported for checks. A check script has its own copy of every
-- module (execute_luau's require cache), so it reaches the live one through ServerStorage.MineHit, a
-- BindableFunction made only in Studio (server only, clients can't see it): MineHit:Invoke(player, ore) returns
-- the same values.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Net = require(ReplicatedStorage.Kit.Net)
local Parts = require(ReplicatedStorage.Kit.Parts)
local Data = require(ServerScriptService.KitServer.Data)
local Behaviors = require(ServerScriptService.KitServer.Behaviors)
local Economy = require(ServerScriptService.KitServer.Economy)
local Funnel = require(ServerScriptService.KitServer.Funnel)
local Passes = require(ServerScriptService.KitServer.Passes)
local Config = require(ReplicatedStorage.Game.Config)

local Mine = {}

local TAG = { Ore = "Ore", SellPad = "SellPad" }
local REACH_SLACK = 4 -- studs on top of Config.reach: the client measures from its own, newer position
local COOLDOWN_SLACK = 0.85 -- accept hits this fraction of the cooldown apart (network jitter bunches them)
local FULL_EVERY = 1.5 -- seconds between Full messages while a full player keeps swinging
local EMPTY_EVERY = 6 -- seconds between "backpack is empty" notes on the sell pad

local hitEvent = Net.event("Hit")
local minedEvent = Net.event("Mined")
local fullEvent = Net.event("Full")
local soldEvent = Net.event("Sold")
local notifyEvent = Net.event("Notify")

local oreInfo: { [string]: any } = {}
for _, info in Config.ores do
	oreInfo[info.id] = info
end

local health: { [BasePart]: number } = {} -- current health of damaged ores; missing = full
local broken: { [BasePart]: boolean } = {}
local looks: { [BasePart]: { [BasePart]: { number | boolean } } } = {} -- each part's look before it hid
local lastHit: { [Player]: number } = {}
local lastFull: { [Player]: number } = {}
local lastEmpty: { [Player]: number } = {}
local started = false

-- How far a point is from the ore's box (0 inside it).
local function gap(ore: BasePart, point: Vector3): number
	local p = ore.CFrame:PointToObjectSpace(point)
	local h = ore.Size / 2
	local inside = Vector3.new(math.clamp(p.X, -h.X, h.X), math.clamp(p.Y, -h.Y, h.Y), math.clamp(p.Z, -h.Z, h.Z))
	return (p - inside).Magnitude
end

local function hide(ore: BasePart)
	local saved = {}
	for _, part in Parts.of(ore) do
		saved[part] = { part.Transparency, part.CanCollide, part.CanQuery }
		part.Transparency = 1
		part.CanCollide = false
		part.CanQuery = false
	end
	looks[ore] = saved
	ore:SetAttribute("Broken", true)
end

local function regrow(ore: BasePart)
	local saved = looks[ore]
	looks[ore] = nil
	if saved then
		for part, look in saved do
			if part.Parent then
				part.Transparency = look[1] :: number
				part.CanCollide = look[2] :: boolean
				part.CanQuery = look[3] :: boolean
			end
		end
	end
	health[ore] = nil
	broken[ore] = nil
	ore:SetAttribute("Broken", nil)
end

local function capacityOf(player: Player): number
	return Economy.value("capacity", Economy.level(player, "capacity"))
end

-- One swing at an ore. Returns true and "hit" or "mined" with the ore's health left, or false and why not:
-- "bad ore", "broken", "no data", "zone", "dead", "reach", "cooldown", "full".
function Mine.hit(player: Player, ore: any): (boolean, string, number?)
	local map = workspace:FindFirstChild("Map")
	if
		typeof(ore) ~= "Instance"
		or not ore:IsA("BasePart")
		or not CollectionService:HasTag(ore, TAG.Ore)
		or not map
		or not ore:IsDescendantOf(map)
	then
		return false, "bad ore"
	end
	local part = ore :: BasePart
	local info = oreInfo[part:GetAttribute("Ore") :: any]
	if not info then
		return false, "bad ore"
	end
	if broken[part] then
		return false, "broken"
	end
	local data = Data.get(player)
	if not data then
		return false, "no data"
	end
	if not table.find(data.zones, info.zone) then
		return false, "zone"
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or humanoid.Health <= 0 or not root then
		return false, "dead"
	end
	if gap(part, root.Position) > Config.reach + REACH_SLACK then
		return false, "reach"
	end
	local now = os.clock()
	if lastHit[player] and now - lastHit[player] < Config.hitCooldown * COOLDOWN_SLACK then
		return false, "cooldown"
	end
	if data.backpack.count >= capacityOf(player) then
		if not lastFull[player] or now - lastFull[player] >= FULL_EVERY then
			lastFull[player] = now
			fullEvent:FireClient(player)
		end
		return false, "full"
	end
	lastHit[player] = now

	local maxHp = info.health
	local damage = math.max(Economy.value("power", Economy.level(player, "power")), 1)
	local hp = math.max((health[part] or maxHp) - damage, 0)
	hitEvent:FireClient(player, part, hp, maxHp)
	Funnel.step(player, "First hit")
	if hp > 0 then
		health[part] = hp
		return true, "hit", hp
	end

	broken[part] = true
	health[part] = nil
	hide(part)
	task.delay(Config.respawnTime, function()
		if part.Parent then
			regrow(part)
		end
	end)
	Data.update(player, function(d)
		d.backpack.count += 1
		d.backpack.value += info.value
	end)
	-- The ore part rides along after the documented (ore id, value), so the client can pop the number on it.
	minedEvent:FireClient(player, info.id, info.value, part)
	Funnel.step(player, "First ore")
	return true, "mined", 0
end

-- Sells the whole backpack (VIP gets Config.vipSellBonus more, rounded down). Returns how many ore and coins (0, 0
-- if it was empty).
function Mine.sell(player: Player): (number, number)
	local data = Data.get(player)
	if not data then
		return 0, 0
	end
	local count, value = data.backpack.count, data.backpack.value
	if Passes.has(player, "vip") then
		value = math.floor(value * Config.vipSellBonus)
	end
	if count <= 0 then
		local now = os.clock()
		if not lastEmpty[player] or now - lastEmpty[player] >= EMPTY_EVERY then
			lastEmpty[player] = now
			notifyEvent:FireClient(player, "Your backpack is empty: go mine some ore!")
		end
		return 0, 0
	end
	Data.update(player, function(d)
		-- One update, so the coins and the emptied backpack land together (Economy.earn would be a second one).
		-- A corrupt saved balance counts as 0, as Economy does.
		local coins = d.coins
		if type(coins) ~= "number" or coins ~= coins or math.abs(coins) == math.huge then
			coins = 0
		end
		d.coins = coins + value
		d.backpack = { count = 0, value = 0 }
	end)
	soldEvent:FireClient(player, count, value)
	Funnel.step(player, "First sale")
	return count, value
end

function Mine.start()
	if started then
		return
	end
	started = true
	Net.event("Mine").OnServerEvent:Connect(function(player, ore)
		Mine.hit(player, ore)
	end)
	Behaviors.onTouch(TAG.SellPad, function(player)
		Mine.sell(player)
	end, 1)
	Players.PlayerRemoving:Connect(function(player)
		lastHit[player] = nil
		lastFull[player] = nil
		lastEmpty[player] = nil
	end)

	-- The checks' way in, only in Studio: a live server never carries it.
	if game:GetService("RunService"):IsStudio() then
		local hook = ServerStorage:FindFirstChild("MineHit") or Instance.new("BindableFunction")
		hook.Name = "MineHit"
		(hook :: BindableFunction).OnInvoke = function(player: Player, ore: any)
			return Mine.hit(player, ore)
		end
		hook.Parent = ServerStorage
	end
end

return Mine
