-- Blox Miner's server: player data and what the HUD sees of it (Player attributes), every remote (made here at
-- startup, before any client asks), upgrades and zone unlocks. Mining and selling live in Mine.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Net = require(ReplicatedStorage.Kit.Net)
local Data = require(ServerScriptService.KitServer.Data)
local Behaviors = require(ServerScriptService.KitServer.Behaviors)
local Economy = require(ServerScriptService.KitServer.Economy)
local Receipts = require(ServerScriptService.KitServer.Receipts)
local Session = require(ServerScriptService.KitServer.Session)
local Passes = require(ServerScriptService.KitServer.Passes)
local Daily = require(ServerScriptService.KitServer.Daily)
local Funnel = require(ServerScriptService.KitServer.Funnel)
local Config = require(ReplicatedStorage.Game.Config)
local Map = require(script.Parent.Map)
local Mine = require(script.Parent.Mine)

if not workspace:FindFirstChild("Map") then
	warn("[Miner] no Workspace.Map, building it now (run npm run build to save it with the place)")
	Map.build()
end

for _, name in { "Mine", "Hit", "Mined", "Full", "Sold", "Notify" } do
	Net.event(name)
end
local buy = Net.func("Buy")
local unlock = Net.func("Unlock")

Data.configure({
	store = Config.dataStore,
	template = Config.data,
})
Economy.configure({ upgrades = Config.upgrades })
Data.start()
Behaviors.start()
Receipts.start()
Passes.handle(Config.passes.vip, "vip")
Passes.start()
Daily.configure({ rewards = Config.dailyRewards })
Daily.start()
-- Before Session.start, so the first players' loads are seen.
Funnel.configure({ steps = Config.onboarding })
Funnel.start()

Session.start({
	leaderstats = { "Coins" },
	attributes = function(data)
		local zones = {}
		for _, id in data.zones do
			table.insert(zones, tostring(id))
		end
		return {
			Coins = data.coins,
			BackpackCount = data.backpack.count,
			BackpackValue = data.backpack.value,
			PowerLevel = data.levels.power,
			CapacityLevel = data.levels.capacity,
			Power = Economy.value("power", data.levels.power),
			Capacity = Economy.value("capacity", data.levels.capacity),
			Zones = table.concat(zones, ","),
		}
	end,
})

buy.OnServerInvoke = function(player, id)
	if type(id) ~= "string" or not Config.upgrades[id] then
		return false, "That's not an upgrade"
	end
	local ok, message = Economy.buyUpgrade(player, id)
	if ok then
		Funnel.step(player, "First upgrade")
	end
	return ok, message
end

unlock.OnServerInvoke = function(player, zoneId)
	local zone = type(zoneId) == "number" and Config.zones[zoneId]
	local data = Data.get(player)
	if not zone or not data then
		return false, "That's not a zone"
	end
	if table.find(data.zones, zone.id) then
		return false, zone.name .. " is already open"
	end
	if not table.find(data.zones, zone.id - 1) then
		return false, "Open " .. Config.zones[zone.id - 1].name .. " first"
	end
	if not Economy.spend(player, zone.price) then
		return false, ("You need %d coins for %s"):format(zone.price, zone.name)
	end
	Data.update(player, function(d)
		table.insert(d.zones, zone.id)
	end)
	if zone.id == 2 then
		Funnel.step(player, "Copper Caves")
	end
	return true, zone.name .. " is open!"
end

Mine.start()
print("[Miner] ready")
