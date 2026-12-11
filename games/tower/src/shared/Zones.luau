-- Which zone a stage is in, for the map build (colours, music, decor) and the HUD (the stage card).
--   local zone, index = Zones.of(7)   --> Config.zones[2], 2
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Game.Config)

local Zones = {}

function Zones.of(stage: number)
	local zone, index = Config.zones[1], 1
	for i, z in Config.zones do
		if stage >= z.from then
			zone, index = z, i
		end
	end
	return zone, index
end

return Zones
