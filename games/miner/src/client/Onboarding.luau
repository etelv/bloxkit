-- The first minutes, without a tutorial: KitClient.Guide points at the next thing to do until the player has done
-- the whole first loop (Config.onboarding, followed through the OnboardingStep attribute KitServer.Funnel sets):
-- the nearest rock, the sell pad once the backpack is full, the upgrade stand once a sale pays for an upgrade, and
-- the Copper Caves gate once they can open it. A hint appears only for players who haven't hit anything after
-- Config.hintAfter seconds.
--   Onboarding.start()   once, from Main.client
--   Onboarding.goal()    --> what the guide should point at now and its label (nil when nothing): checks use it
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Curves = require(ReplicatedStorage.Kit.Curves)
local Net = require(ReplicatedStorage.Kit.Net)
local Guide = require(ReplicatedStorage.KitClient.Guide)
local Ui = require(ReplicatedStorage.KitClient.Ui)
local Config = require(ReplicatedStorage.Game.Config)

local Onboarding = {}

local player = Players.LocalPlayer

local function attr(name: string): number
	local v = player:GetAttribute(name)
	return if type(v) == "number" then v else 0
end

-- A step's place in Config.onboarding (OnboardingStep counts the steps logged so far).
local function step(name: string): number
	return table.find(Config.onboarding, name) or math.huge
end

local function tagged(tag: string, test: ((Instance) -> boolean)?): BasePart?
	local map = workspace:FindFirstChild("Map")
	for _, part in CollectionService:GetTagged(tag) do
		if part:IsA("BasePart") and map and part:IsDescendantOf(map) and (not test or test(part)) then
			return part
		end
	end
	return nil
end

local function nearestOre(): BasePart?
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local best, bestGap = nil, math.huge
	for _, ore in CollectionService:GetTagged("Ore") do
		if ore:IsA("BasePart") and ore:GetAttribute("Zone") == 1 and not ore:GetAttribute("Broken") then
			local gap = (ore.Position - root.Position).Magnitude
			if gap < bestGap then
				best, bestGap = ore, gap
			end
		end
	end
	return best
end

local function cheapestUpgrade(): number
	local cheapest = math.huge
	for id, up in Config.upgrades do
		local level = attr(id:sub(1, 1):upper() .. id:sub(2) .. "Level")
		cheapest = math.min(cheapest, Curves.cost(up, math.max(level, 1)))
	end
	return cheapest
end

function Onboarding.goal(): (BasePart?, string?)
	local done = attr("OnboardingStep")
	if done >= #Config.onboarding then
		return nil
	end
	if attr("BackpackCount") >= math.max(attr("Capacity"), 1) then
		return tagged("SellPad"), "Sell here!"
	end
	if done < step("First sale") then
		return nearestOre(), "Mine me!"
	end
	if done < step("First upgrade") then
		if attr("Coins") >= cheapestUpgrade() then
			return tagged("UpgradeStand"), "Upgrade!"
		end
		return nil
	end
	local caves = Config.zones[2]
	if attr("Coins") >= caves.price then
		return tagged("Gate", function(part)
			return part:GetAttribute("Zone") == caves.id
		end),
			"Open " .. caves.name .. "!"
	end
	return nil
end

function Onboarding.start()
	task.spawn(function()
		while true do
			local goal, label = Onboarding.goal()
			Guide.point(goal, label)
			task.wait(0.5)
		end
	end)
	local hit = false
	Net.event("Hit").OnClientEvent:Connect(function()
		hit = true
	end)
	if attr("OnboardingStep") < step("First hit") then
		Guide.hint(
			if Ui.isTouch() then "Tap a rock to mine it ⛏️" else "Click a rock to mine it ⛏️",
			Config.hintAfter,
			function()
				return hit or attr("OnboardingStep") >= step("First hit")
			end
		)
	end
end

return Onboarding
