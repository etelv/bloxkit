-- A player's time in the server, the part every game writes the same way: load their data when they join (and for
-- anyone already in), show it on their Player as attributes (for the HUD) and in the player list, keep both up to
-- date on every Data.update, and clean up when they leave (including their character, which the engine leaves
-- behind). A game says only what to show and what else to do:
--
--   Session.start({
--   	leaderstats = { "Stage", "Wins" },                -- player-list columns, in order, taken from `attributes`
--   	attributes = function(data, player)               -- what the HUD sees, recomputed on every change
--   		return { Stage = data.stage, Coins = data.coins, Wins = data.wins }
--   	end,
--   	onLoaded = function(player, data) end,            -- once, after the first attributes are set
--   	onCharacter = function(player, character) end,    -- each spawn, once their data is loaded
--   	onLeaving = function(player) end,                 -- before their data is saved and dropped
--   })
--
-- Call it after Data.configure and Data.start. Attribute values must be attribute types (numbers, strings,
-- booleans…); lists go as strings ("1,2,3"). A player whose data fails to load gets no attributes, so a HUD
-- waiting on them shows nothing rather than wrong numbers.
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local Leaderstats = require(script.Parent.Leaderstats)

local Session = {}

export type Options = {
	leaderstats: { string }?,
	attributes: (data: { [string]: any }, player: Player) -> { [string]: any },
	onLoaded: ((player: Player, data: { [string]: any }) -> ())?,
	onCharacter: ((player: Player, character: Model) -> ())?,
	onLeaving: ((player: Player) -> ())?,
	-- For the kit's specs: stand-ins for the Players service and Data.
	players: any?,
	data: any?,
}

-- A real player's character (the specs' stand-in players have none).
local function characterOf(player: any): Model?
	if typeof(player) == "Instance" and player:IsA("Player") then
		return player.Character
	end
	return nil
end

-- Sets a player's attributes and player-list columns from their data.
function Session.show(player: any, data: { [string]: any }, options: Options)
	local values = options.attributes(data, player)
	for name, value in values do
		player:SetAttribute(name, value)
	end
	if options.leaderstats then
		for _, name in options.leaderstats do
			local value = values[name]
			if type(value) == "number" then
				Leaderstats.set(player, name, value)
			end
		end
	end
end

function Session.start(options: Options)
	local players = options.players or Players
	local Data = options.data or require(ServerScriptService.KitServer.Data)

	Data.changed:Connect(function(player, data)
		Session.show(player, data, options)
	end)

	local function joined(player: any)
		if options.leaderstats then
			Leaderstats.setup(player, options.leaderstats)
		end
		if options.onCharacter and typeof(player) == "Instance" and player:IsA("Player") then
			player.CharacterAdded:Connect(function(character)
				-- Until the data is in there's nothing to apply; the load below catches this character up.
				if Data.get(player) then
					options.onCharacter(player, character)
				end
			end)
		end
		local data = Data.load(player)
		if not data then
			return
		end
		Session.show(player, data, options)
		if options.onLoaded then
			options.onLoaded(player, data)
		end
		local character = characterOf(player)
		if options.onCharacter and character then
			options.onCharacter(player, character)
		end
	end

	players.PlayerAdded:Connect(joined)
	for _, player in players:GetPlayers() do
		task.spawn(joined, player)
	end
	players.PlayerRemoving:Connect(function(player)
		if options.onLeaving then
			options.onLeaving(player)
		end
		-- The engine keeps a leaving player's character around; destroy it so a long-running server doesn't
		-- collect them. (Workspace.PlayerCharacterDestroyBehavior doesn't exist in this Studio, 2026-12.)
		task.defer(function()
			local character = characterOf(player)
			if character then
				character:Destroy()
			end
		end)
	end)
end

return Session
