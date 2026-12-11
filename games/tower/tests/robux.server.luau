-- Playtest check (Server): a Robux skip, end to end in the live game short of Roblox's payment screen: a
-- receipt handed to the game's own ProcessReceipt (through Receipts' Studio hook) moves the player on a stage
-- once, and the same receipt again is confirmed without a second skip.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Config = require(ReplicatedStorage.Game.Config)

local hook = ServerStorage:WaitForChild("KitHooks", 5) and ServerStorage.KitHooks:FindFirstChild("ProcessReceipt")
if not hook then
	return "FAIL no ServerStorage.KitHooks.ProcessReceipt (did Main call Receipts.start?)"
end
local player = Players:GetPlayers()[1]
local start = os.clock()
while player and player:GetAttribute("Stage") == nil and os.clock() - start < 10 do
	task.wait(0.2)
end
if not player or player:GetAttribute("Stage") == nil then
	return "FAIL no player with loaded data"
end
local stage = player:GetAttribute("Stage")
if stage >= Config.stages then
	return "FAIL the player is on the last stage, nothing to skip"
end
local receipt = { PlayerId = player.UserId, ProductId = Config.products.skip, PurchaseId = "test-" .. os.clock() }
local first = hook:Invoke(receipt)
if first ~= "PurchaseGranted" then
	return "FAIL the purchase came back " .. tostring(first)
end
if player:GetAttribute("Stage") ~= stage + 1 then
	return ("FAIL the skip didn't move the stage (%d -> %d)"):format(stage, player:GetAttribute("Stage"))
end
local again = hook:Invoke(receipt)
if again ~= "PurchaseGranted" or player:GetAttribute("Stage") ~= stage + 1 then
	return "FAIL the same receipt twice skipped twice (or wasn't confirmed)"
end
local nobody = hook:Invoke({ PlayerId = 0, ProductId = Config.products.skip, PurchaseId = "x" })
if nobody ~= "NotProcessedYet" then
	return "FAIL a receipt for a player who isn't here was " .. tostring(nobody)
end
return ("PASS Robux skip: stage %d -> %d once, repeat receipt confirmed, absent player deferred"):format(
	stage,
	stage + 1
)
