-- Playtest check (Client): the HUD is up, the coins counter and backpack bar read the Player attributes (and the
-- bar turns red with the hint when full), and the upgrades panel opens and lists every upgrade at the right price.
-- Attributes set here are local to this client (they don't replicate), and are put back afterwards.
--   npm run playtest -- --client games/miner/tests/hud.client.luau
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Numbers = require(ReplicatedStorage.Kit.Numbers)
local Theme = require(ReplicatedStorage.Kit.Theme)
local Config = require(ReplicatedStorage.Game.Config)
local Check = require(ReplicatedStorage.Kit.Check)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local log = {}

local waitFor = Check.waitFor

local hud = playerGui:WaitForChild("Hud", 10)
if not hud then
	return "FAIL no Hud ScreenGui"
end
local coins = hud:FindFirstChild("Coins")
local coinLabel = coins and coins:FindFirstChild("Label")
local backpack = hud:FindFirstChild("Backpack")
local count = backpack and backpack:FindFirstChild("Count")
local fill = backpack and backpack:FindFirstChild("Fill", true)
local hint = hud:FindFirstChild("Hint")
if not (coinLabel and count and fill and hint and hud:FindFirstChild("UpgradesButton")) then
	return "FAIL the HUD is missing pieces (Coins.Label, Backpack.Count, Backpack Fill, Hint, UpgradesButton)"
end
table.insert(log, "hud")

-- The server mirrors data onto attributes once the player's data loads.
if
	not waitFor(function()
		return player:GetAttribute("Capacity") ~= nil and player:GetAttribute("Coins") ~= nil
	end, 10)
then
	return "FAIL no Capacity / Coins attributes on the player after 10 s"
end

local coinsNow = player:GetAttribute("Coins")
if not waitFor(function()
	return coinLabel.Text == "💰 " .. Numbers.format(coinsNow)
end, 2) then
	return ("FAIL coins show %q for Coins = %s"):format(coinLabel.Text, tostring(coinsNow))
end
table.insert(log, "coins")

-- Backpack bar: half full, then full, then back.
local realCount = player:GetAttribute("BackpackCount") or 0
local capacity = player:GetAttribute("Capacity")
local function expectBar(n: number, full: boolean): string?
	player:SetAttribute("BackpackCount", n)
	task.wait(0.5)
	local want = Numbers.format(n) .. " / " .. Numbers.format(capacity)
	if count.Text ~= want then
		return ("backpack reads %q, wanted %q"):format(count.Text, want)
	end
	local fraction = (fill :: Frame).Size.X.Scale
	if math.abs(fraction - math.clamp(n / capacity, 0, 1)) > 0.02 then
		return ("bar is %.2f full at %d / %d"):format(fraction, n, capacity)
	end
	local color, bad = (fill :: Frame).BackgroundColor3, Theme.bad
	local red = math.abs(color.R - bad.R) + math.abs(color.G - bad.G) + math.abs(color.B - bad.B) < 0.02
	if red ~= full then
		return ("bar is %s at %d / %d"):format(if full then "not red" else "red", n, capacity)
	end
	if (hint :: Frame).Visible ~= full then
		return ("the Full hint is %s at %d / %d"):format(if full then "hidden" else "showing", n, capacity)
	end
	return nil
end
local problem = expectBar(math.floor(capacity / 2), false) or expectBar(capacity, true)
player:SetAttribute("BackpackCount", realCount)
if problem then
	return "FAIL " .. problem
end
table.insert(log, "backpack bar")

-- Upgrades panel: opens on request, a card per upgrade, prices from Config's formula.
local panelGui = playerGui:FindFirstChild("Upgrades")
if not panelGui then
	return "FAIL no Upgrades ScreenGui"
end
panelGui:SetAttribute("Open", true)
if not waitFor(function()
	return panelGui.Enabled
end, 2) then
	return "FAIL the upgrades panel didn't open"
end
local backdrop = playerGui:FindFirstChild("UpgradesBackdrop")
if not (backdrop and backdrop.Enabled) then
	return "FAIL the upgrades panel opened without its backdrop"
end
local cards = panelGui:FindFirstChild("Cards", true)
if not cards then
	return "FAIL the upgrades panel has no Cards"
end
local listed = 0
for id, up in Config.upgrades do
	local card = cards:FindFirstChild(id)
	local buy = card and card:FindFirstChild("Buy")
	if not buy then
		return "FAIL no card with a Buy button for " .. id
	end
	local levelName = id:sub(1, 1):upper() .. id:sub(2) .. "Level"
	local level = player:GetAttribute(levelName) or 1
	local want = if level >= up.max
		then "MAX"
		else "💰 " .. Numbers.format(math.floor(up.cost * up.growth ^ (level - 1)))
	if buy.Text ~= want then
		return ("FAIL %s's button reads %q, wanted %q (level %d)"):format(id, buy.Text, want, level)
	end
	listed += 1
end
panelGui:SetAttribute("Open", false)
if not waitFor(function()
	return not panelGui.Enabled
end, 2) then
	return "FAIL the upgrades panel didn't close"
end
table.insert(log, ("upgrades panel (%d cards)"):format(listed))

return "PASS " .. table.concat(log, ", ")
