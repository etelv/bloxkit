-- The onboarding funnel: the first-session steps every new player should go through, logged to Roblox's
-- analytics (Creator Dashboard → Analytics → Funnels → Onboarding) so the step where most players leave shows up.
--
--   Funnel.configure({ steps = { "Joined", "First hit", "First ore", "Backpack full", "First sale" } })
--   Funnel.start()               -- logs step 1 when a player's data loads
--   Funnel.step(player, "First ore")
--
-- Each step is logged once per player, ever, and in order: Roblox counts a step as also completing every step
-- before it, so a step done early is remembered and logged when the ones before it are. Progress is saved in the
-- player's data under `funnel` (put `funnel = 0` in Config.data: the number of steps logged) and shown on the
-- Player as the attribute OnboardingStep, which a client's guide can follow. Roblox only records these from a
-- published game's server (nothing shows from Studio); the calls are harmless there.
local AnalyticsService = game:GetService("AnalyticsService")
local ServerScriptService = game:GetService("ServerScriptService")

local Funnel = {}

local config = {
	steps = {} :: { string },
	data = nil :: any,
	log = function(player: Player, step: number, name: string)
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name)
	end,
}
local done: { [any]: { [number]: boolean } } = {} -- steps reached this session but not logged yet

function Funnel.configure(options: { [string]: any })
	for k, v in options do
		config[k] = v
	end
end

local function dataModule()
	config.data = config.data or require(ServerScriptService.KitServer.Data)
	return config.data
end

local function indexOf(name: string): number?
	return table.find(config.steps, name)
end

-- Logs every step that's due, in order, from the first not yet logged.
local function flush(player: Player)
	local Data = dataModule()
	local data = Data.get(player)
	if not data then
		return
	end
	local logged = data.funnel or 0
	local pending = done[player] or {}
	local upTo = logged
	while pending[upTo + 1] do
		upTo += 1
	end
	if upTo == logged then
		return
	end
	for n = logged + 1, upTo do
		pending[n] = nil
		local ok, err = pcall(config.log, player, n, config.steps[n])
		if not ok then
			warn(("[Funnel] logging %q failed: %s"):format(config.steps[n], tostring(err)))
		end
	end
	Data.update(player, function(d)
		d.funnel = upTo
	end)
end

-- Marks a step done for a player (an unknown name is a mistake in the game: it warns).
function Funnel.step(player: Player, name: string)
	local n = indexOf(name)
	if not n then
		warn(("[Funnel] no step %q"):format(name))
		return
	end
	done[player] = done[player] or {}
	done[player][n] = true
	flush(player)
end

function Funnel.start()
	local Data = dataModule()
	local function show(player: Player, data: { [string]: any })
		player:SetAttribute("OnboardingStep", data.funnel or 0)
	end
	Data.loaded:Connect(function(player, data)
		show(player, data)
		if config.steps[1] then
			Funnel.step(player, config.steps[1])
		end
	end)
	Data.changed:Connect(show)
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		done[player] = nil
	end)
end

return Funnel
