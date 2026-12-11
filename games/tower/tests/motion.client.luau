-- Playtest check (Client): a moving platform carries whoever stands on it (Motion sets its velocity as it
-- moves), and the motion loop stays cheap.
--   npm run playtest -- --client games/tower/tests/motion.client.luau
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local character = game:GetService("Players").LocalPlayer.Character
local mover = CollectionService:GetTagged("Mover")[1]
if not character or not mover then
	return "FAIL no character or no mover"
end
character:PivotTo(mover.CFrame + Vector3.new(0, 3.6, 0))
local travelled, worst = 0, 0
local last = mover.Position
for _ = 1, 12 do
	task.wait(0.25)
	local offset = character.HumanoidRootPart.Position - mover.Position
	worst = math.max(worst, Vector3.new(offset.X, 0, offset.Z).Magnitude)
	travelled += (mover.Position - last).Magnitude
	last = mover.Position
end
if travelled < 5 then
	return ("FAIL the mover only travelled %.1f studs"):format(travelled)
end
if worst > 1.5 then
	return ("FAIL the rider slid %.1f studs off a mover that travelled %.1f"):format(worst, travelled)
end
-- The best of a few half-second readings: Studio runs server and client in one process, so one window can catch
-- unrelated work.
local cost = math.huge
for _ = 1, 5 do
	task.wait(0.55)
	cost = math.min(cost, ReplicatedStorage.KitClient.Motion:GetAttribute("CostMs") or 0)
end
if cost > 2 then
	return ("FAIL the motion loop costs %.2f ms a frame"):format(cost)
end
return ("PASS rider stayed within %.1f studs over %.1f studs of travel; motion %.2f ms/frame"):format(
	worst,
	travelled,
	cost
)
