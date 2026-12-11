-- Builds __TITLE__ into Workspace.Map. Run in Edit by `npm run build -- games/__NAME__` (saved with the place);
-- the server builds it only if it's missing.
local ServerScriptService = game:GetService("ServerScriptService")
local Build = require(ServerScriptService.KitServer.Build)
local Models = require(ServerScriptService.KitServer.Models)

local Map = {}

function Map.build(): string
	local old = workspace:FindFirstChild("Map")
	if old then
		old:Destroy()
	end
	for _, name in { "Baseplate", "SpawnLocation" } do
		local default = workspace:FindFirstChild(name)
		if default then
			default:Destroy()
		end
	end
	local map = Build.model("Map")
	Build.part({
		Name = "Ground",
		Size = Vector3.new(120, 4, 120),
		CFrame = CFrame.new(0, -2, 0),
		Color = Color3.fromRGB(110, 190, 90),
		Material = Enum.Material.Grass,
		Parent = map,
	})
	Build.part({
		Class = "SpawnLocation",
		Name = "Spawn",
		Size = Vector3.new(10, 1, 10),
		CFrame = CFrame.new(0, 0.5, 0),
		Neutral = true,
		Duration = 0,
		Parent = map,
	})
	map.Parent = workspace
	Models.tuneAll(map)
	return "Built __TITLE__"
end

return Map
