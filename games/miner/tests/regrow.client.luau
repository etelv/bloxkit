-- Playtest check (Client): an ore mined the way a player mines it (the Mine remote) disappears on this client,
-- grows back after Config.respawnTime, and can be hit again: the server takes the next hit (a Hit comes back).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Game.Config)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local mine, hitEvent, minedEvent =
	remotes:WaitForChild("Mine"), remotes:WaitForChild("Hit"), remotes:WaitForChild("Mined")
local character = player.Character or player.CharacterAdded:Wait()

local spawnPos = Config.spawn
local ore, best
for _, o in CollectionService:GetTagged("Ore") do
	if o:GetAttribute("Zone") == 1 and not o:GetAttribute("Broken") then
		local d = (o.Position - spawnPos).Magnitude
		if not best or d < best then
			ore, best = o, d
		end
	end
end
if not ore then
	return "FAIL no unbroken ore in zone 1"
end
character:PivotTo(CFrame.new(ore.Position + Vector3.new(6, 3, 0), ore.Position))
task.wait(0.5)
if player:GetAttribute("BackpackCount") >= player:GetAttribute("Capacity") then
	return "FAIL the backpack is full before the check (sell first)"
end

local hits, mined = 0, false
local hitConn = hitEvent.OnClientEvent:Connect(function(part)
	if part == ore then
		hits += 1
	end
end)
local minedConn = minedEvent.OnClientEvent:Connect(function()
	mined = true
end)
local start = os.clock()
while not mined and os.clock() - start < 20 do
	mine:FireServer(ore)
	task.wait(Config.hitCooldown + 0.05)
end
if not mined then
	hitConn:Disconnect()
	minedConn:Disconnect()
	return ("FAIL the ore never broke (%d hits seen)"):format(hits)
end
task.wait(0.3)
if ore.Transparency < 1 or ore.CanCollide then
	hitConn:Disconnect()
	minedConn:Disconnect()
	return "FAIL the mined ore still shows on the client"
end
local brokeAt = os.clock()

-- It grows back.
while (ore.Transparency >= 1 or ore:GetAttribute("Broken")) and os.clock() - brokeAt < Config.respawnTime + 3 do
	task.wait(0.2)
end
local regrew = os.clock() - brokeAt
if ore.Transparency >= 1 or not ore.CanCollide or ore:GetAttribute("Broken") then
	hitConn:Disconnect()
	minedConn:Disconnect()
	return ("FAIL the ore hadn't grown back on the client %.1f s later"):format(regrew)
end

-- And it can be mined again.
local before = hits
mine:FireServer(ore)
local waitStart = os.clock()
while hits == before and os.clock() - waitStart < 2 do
	task.wait(0.05)
end
hitConn:Disconnect()
minedConn:Disconnect()
if hits == before then
	return "FAIL the regrown ore didn't take a hit"
end
return ("PASS mined through the remote, gone on the client, back after %.1f s (respawnTime %d), hit again"):format(
	regrew,
	Config.respawnTime
)
