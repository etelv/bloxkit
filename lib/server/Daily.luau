-- A daily reward with a streak: one claim per day (days change at midnight UTC), the streak grows when the
-- player comes back the next day and starts over after a missed day. Saved in the player's data under `daily`
-- ({ day, streak }: put `daily = { day = 0, streak = 0 }` in Config.data).
--
--   Daily.configure({ rewards = { 25, 40, 60, 80, 100, 150, 250 }, give = function(player, amount) ... end })
--   Daily.start()   -- the ClaimDaily remote, and the attributes below on each player
--
-- `rewards[n]` is what day n of a streak gives; past the end of the list, the last one. `give` hands it over and
-- returns true (default: KitServer.Economy.earn, coins). Players carry DailyDay (the last day they claimed, a UTC
-- day number) and DailyStreak; a client works out "ready" as Daily.today() > DailyDay, using the server's clock
-- (workspace:GetServerTimeNow()), so no timer is needed. Daily.claim is the server's word on it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Daily = {}

local config = {
	rewards = { 25 } :: { number },
	give = nil :: ((Player, number) -> boolean)?,
	data = nil :: any,
	now = os.time,
}

function Daily.configure(options: { [string]: any })
	for k, v in options do
		config[k] = v
	end
end

local function dataModule()
	config.data = config.data or require(ServerScriptService.KitServer.Data)
	return config.data
end

-- The current day number, UTC. `at` is seconds since 1970 (default: now).
function Daily.today(at: number?): number
	return math.floor((at or config.now()) / 86400)
end

-- What claiming now would do: whether they can, the streak day it would be, and the reward.
function Daily.peek(player: Player): (boolean, number, number)
	local data = dataModule().get(player)
	local daily = data and data.daily or { day = 0, streak = 0 }
	local today = Daily.today()
	local streak = if daily.day == today - 1 then daily.streak + 1 else 1
	local rewards = config.rewards
	return data ~= nil and daily.day < today, streak, rewards[math.min(streak, #rewards)]
end

-- Claims today's reward. Returns true, the reward and the streak, or false and why not.
function Daily.claim(player: Player): (boolean, number | string, number?)
	local Data = dataModule()
	local can, streak, reward = Daily.peek(player)
	if not can then
		return false, if Data.get(player) then "Already claimed today. Come back tomorrow!" else "Not loaded yet"
	end
	-- Mark the day first, so a second claim racing this one is refused even while `give` yields.
	local today = Daily.today()
	Data.update(player, function(d)
		d.daily = { day = today, streak = streak }
	end)
	local give = config.give
		or function(p: Player, amount: number): boolean
			return require(ServerScriptService.KitServer.Economy).earn(p, amount)
		end
	local ok, given = pcall(give, player, reward)
	if not ok or given ~= true then
		warn(("[Daily] giving %s their reward failed: %s"):format(player.Name, tostring(given)))
	end
	return true, reward, streak
end

local function show(player: Player, data: { [string]: any })
	local daily = data.daily or { day = 0, streak = 0 }
	player:SetAttribute("DailyDay", daily.day)
	player:SetAttribute("DailyStreak", daily.streak)
end

function Daily.start()
	local Data = dataModule()
	local Net = require(ReplicatedStorage.Kit.Net)
	Net.func("ClaimDaily").OnServerInvoke = function(player)
		return Daily.claim(player)
	end
	Data.loaded:Connect(show)
	Data.changed:Connect(show)
end

return Daily
