-- Playtest check (Client): the onboarding funnel and the guide. The server checks before this one mined and sold,
-- so Funnel has logged at least Joined, First hit, First ore and First sale, in order (OnboardingStep >= 4), and
-- the live guide points where Onboarding.goal() says (a check's own copy of the module reads the same attributes
-- and map): a GuideBeam on the character ending at that part, or no beam when there's nothing to point at.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Check = require(ReplicatedStorage.Kit.Check)
local Config = require(ReplicatedStorage.Game.Config)

local player = Players.LocalPlayer
local sale = table.find(Config.onboarding, "First sale")
if not Check.waitFor(function()
	return (player:GetAttribute("OnboardingStep") or 0) >= sale
end, 5) then
	return ("FAIL OnboardingStep is %s after mining and selling, expected %d or more"):format(
		tostring(player:GetAttribute("OnboardingStep")),
		sale
	)
end
local Onboarding = require(player.PlayerScripts:WaitForChild("Game"):WaitForChild("Onboarding"))
local function beam(): Beam?
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root and root:FindFirstChild("GuideBeam") :: Beam?
end
local goal = Onboarding.goal()
local matched = Check.waitFor(function()
	goal = Onboarding.goal()
	local b = beam()
	if goal == nil then
		return b == nil
	end
	return b ~= nil and b.Attachment1 ~= nil and b.Attachment1.Parent == goal
end, 3)
if not matched then
	return ("FAIL the guide doesn't match its goal (%s)"):format(if goal then goal:GetFullName() else "nothing")
end
return ("PASS step %d of %d logged in order, guide on %s"):format(
	player:GetAttribute("OnboardingStep"),
	#Config.onboarding,
	if goal then goal.Name else "nothing (all caught up)"
)
