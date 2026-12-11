-- Game passes: one-time purchases whose perk lasts while the player owns the pass. The perk comes from a live
-- ownership check (at join, and again when they buy it here), never from saved data, because a free trial makes
-- ownership temporary (Roblox's pass free trials, from 2026-12-02) and Roblox revokes refunded passes itself.
--
--   Passes.handle(Config.passes.vip, "vip")          -- a pass id from Config (0 until Michele makes it: skipped)
--   Passes.start()
--   Passes.has(player, "vip")    --> the perk applies: owned or on a trial (also the Player attribute Pass_vip)
--   Passes.owns(player, "vip")   --> bought, not a trial: the test before granting anything permanent
--   Passes.changed:Connect(function(player, name, active) end)   -- e.g. re-apply a speed perk
--   Passes.prompt(player, "vip") -- the purchase screen (nothing when the id is 0)
--
-- A failed ownership call is "unknown", not "doesn't own": the player keeps what they had and it's asked again
-- later. Checks: in Studio, Passes.start() puts ServerStorage.KitHooks.SetPass there, a BindableFunction
-- (player, name, owned: boolean?, trial: boolean?) that sets a pass as if Roblox said so (nil clears it).
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Signal = require(ReplicatedStorage.Kit.Signal)

local Passes = {
	changed = Signal.new(), -- (player, name, active)
}

type State = { active: boolean, owned: boolean }

local RETRY = { 5, 20, 60 } -- seconds before asking again after a failed check
local byName: { [string]: number } = {}
local states: { [any]: { [string]: State } } = {}
local overrides: { [any]: { [string]: State? } } = {} -- Studio test hook
local config = {
	marketplace = MarketplaceService :: any,
	players = Players :: any,
}

-- Passes.configure({ marketplace = <stand-in>, players = <stand-in> }): for the specs.
function Passes.configure(options: { [string]: any })
	for k, v in options do
		config[k] = v
	end
end

function Passes.handle(passId: number, name: string)
	byName[name] = passId
end

-- Asks Roblox. Returns nil when it couldn't tell.
local function ask(player: Player, passId: number): State?
	local market = config.marketplace
	local ok, info = pcall(function()
		return market:GetPassOwnershipAsync(player, passId)
	end)
	if ok and type(info) == "table" then
		return { active = info.Active == true, owned = info.Owned == true }
	end
	-- Older engines without GetPassOwnershipAsync: owning and trying look the same, so count it as not bought.
	local ok2, owns = pcall(function()
		return market:UserOwnsGamePassAsync(player.UserId, passId)
	end)
	if ok2 then
		return { active = owns == true, owned = false }
	end
	return nil
end

local function set(player: any, name: string, state: State)
	local mine = states[player]
	if not mine then
		return -- left
	end
	local before = mine[name]
	mine[name] = state
	player:SetAttribute("Pass_" .. name, state.active)
	if not before or before.active ~= state.active then
		Passes.changed:Fire(player, name, state.active)
	end
end

local function check(player: any, name: string, attempt: number?)
	local passId = byName[name]
	if not passId or passId == 0 then
		return
	end
	local override = overrides[player] and overrides[player][name]
	local state = override or ask(player, passId)
	if state then
		set(player, name, state)
		return
	end
	local n = attempt or 1
	if RETRY[n] then
		task.delay(RETRY[n], function()
			if states[player] then
				check(player, name, n + 1)
			end
		end)
	end
end

function Passes.has(player: Player, name: string): boolean
	local state = states[player] and states[player][name]
	return state ~= nil and state.active
end

function Passes.owns(player: Player, name: string): boolean
	local state = states[player] and states[player][name]
	return state ~= nil and state.owned
end

function Passes.prompt(player: Player, name: string)
	local passId = byName[name]
	if passId and passId ~= 0 then
		config.marketplace:PromptGamePassPurchase(player, passId)
	end
end

-- Checks every pass for a player now (Passes.start does this at join).
function Passes.refresh(player: Player)
	states[player] = states[player] or {}
	for name in byName do
		task.spawn(check, player, name)
	end
end

function Passes.start()
	local players = config.players
	players.PlayerAdded:Connect(Passes.refresh)
	for _, player in players:GetPlayers() do
		Passes.refresh(player)
	end
	players.PlayerRemoving:Connect(function(player)
		states[player] = nil
		overrides[player] = nil
	end)
	config.marketplace.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then
			return
		end
		for name, id in byName do
			if id == passId then
				check(player, name)
			end
		end
	end)
	if RunService:IsStudio() then
		local hooks = ServerStorage:FindFirstChild("KitHooks") or Instance.new("Folder")
		hooks.Name = "KitHooks"
		hooks.Parent = ServerStorage
		local hook = hooks:FindFirstChild("SetPass") or Instance.new("BindableFunction")
		hook.Name = "SetPass"
		(hook :: BindableFunction).OnInvoke = function(player: Player, name: string, owned: boolean?, trial: boolean?)
			overrides[player] = overrides[player] or {}
			overrides[player][name] = if owned == nil and trial == nil
				then nil
				else { active = owned == true or trial == true, owned = owned == true }
			local forced = overrides[player][name]
			if forced then
				set(player, name, forced)
			else
				check(player, name)
			end
			return Passes.has(player, name)
		end
		hook.Parent = hooks
	end
end

return Passes
