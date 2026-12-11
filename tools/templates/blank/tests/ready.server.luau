-- Playtest check (Server): the game started and built its map.
if not workspace:FindFirstChild("Map") then
	return "FAIL no Workspace.Map"
end
return "PASS map built"
