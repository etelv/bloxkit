-- The player list's columns. Leaderstats.setup(player, { "Stage", "Wins" }) once, in column order, then
-- Leaderstats.set(player, "Stage", 4).
local Leaderstats = {}

function Leaderstats.setup(player: Player, names: { string }): Folder
	local folder = player:FindFirstChild("leaderstats") or Instance.new("Folder")
	folder.Name = "leaderstats"
	for _, name in names do
		if not folder:FindFirstChild(name) then
			local value = Instance.new("IntValue")
			value.Name = name
			value.Parent = folder
		end
	end
	folder.Parent = player
	return folder :: Folder
end

function Leaderstats.set(player: Player, name: string, value: number)
	local folder = player:FindFirstChild("leaderstats")
	local stat = folder and folder:FindFirstChild(name)
	if stat then
		(stat :: IntValue).Value = value
	end
end

return Leaderstats
