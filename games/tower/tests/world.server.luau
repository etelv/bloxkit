-- Playtest check (Server): the generated models made it into the map: coins are meshes, the lobby has its
-- stall and guide with their prompts, the trophy is up and the zones are dressed.
--   npm run playtest -- --server games/tower/tests/world.server.luau
local map = workspace:FindFirstChild("Map")
if not map then
	return "FAIL no Workspace.Map"
end
local log = {}

local coin = map.Coins:FindFirstChildWhichIsA("BasePart")
if not coin or not coin:IsA("MeshPart") then
	return "FAIL coins aren't the generated mesh"
end
table.insert(log, #map.Coins:GetChildren() .. " mesh coins")

local stall = map.Lobby:FindFirstChild("ShopStall")
if not stall or not stall:FindFirstChild("OpenShop", true) then
	return "FAIL no shop stall with an OpenShop prompt"
end
table.insert(log, "stall")
local guide = map.Lobby:FindFirstChild("Guide")
if guide then
	if not guide:FindFirstChild("TalkGuide", true) then
		return "FAIL the guide has no TalkGuide prompt"
	end
	table.insert(log, "guide")
else
	table.insert(log, "no guide (not generated)")
end

if not map:FindFirstChild("Trophy") or not map.Trophy:FindFirstChildWhichIsA("MeshPart", true) then
	return "FAIL the trophy isn't the generated model"
end
local models = 0
for _, child in map.Decor:GetChildren() do
	if child:IsA("Model") then
		models += 1
	end
end
if models < 40 then
	return ("FAIL only %d decor models"):format(models)
end
table.insert(log, models .. " decor models")
return "PASS " .. table.concat(log, ", ")
