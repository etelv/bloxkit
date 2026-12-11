-- __TITLE__'s server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Data = require(ServerScriptService.KitServer.Data)
local Behaviors = require(ServerScriptService.KitServer.Behaviors)
local Session = require(ServerScriptService.KitServer.Session)
local Config = require(ReplicatedStorage.Game.Config)
local Map = require(script.Parent.Map)

if not workspace:FindFirstChild("Map") then
	Map.build()
end

Data.configure({ store = Config.dataStore, template = Config.data })
Data.start()
Behaviors.start()

-- Loads each player's data and shows it on their Player for the HUD (and in the player list).
Session.start({
	leaderstats = { "Coins" },
	attributes = function(data)
		return { Coins = data.coins }
	end,
})

print("[__TITLE__] ready")
