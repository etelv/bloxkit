-- Helpers for playtest checks (games/<game>/tests, tools/checks), which run as loose chunks and so can't share
-- local functions. Plain waits, safe to use in game code too.
--   local Check = require(game:GetService("ReplicatedStorage").Kit.Check)
--   if not Check.waitFor(function() return player:GetAttribute("Stage") ~= nil end, 15) then return "FAIL …" end
--   Check.waitFor(function() return Check.alive(player) end, 8)
local Check = {}

-- Polls `test` every 0.1 s until it's true (returns true) or `seconds` pass (returns false).
function Check.waitFor(test: () -> boolean, seconds: number): boolean
	local start = os.clock()
	while not test() do
		if os.clock() - start > seconds then
			return false
		end
		task.wait(0.1)
	end
	return true
end

-- Whether the player has a living character with a root part, i.e. can be moved or can play.
function Check.alive(player: Player): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0 and character:FindFirstChild("HumanoidRootPart") ~= nil
end

return Check
