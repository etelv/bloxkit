-- Player data: one table per player, loaded from a DataStore when the game asks (Data.load in its PlayerAdded),
-- saved when they leave, every `autosave` seconds and on shutdown. Change it only through Data.update, which
-- marks it for saving and fires Data.changed.
--
-- Session lock: a player's record carries the server that has it open ({ data, lock = { job, time } }), claimed
-- and saved with UpdateAsync, so two servers never overwrite each other (rejoining fast, a crashed server).
-- A load waits for another server's lock to be released; a lock not renewed for `lockExpiry` seconds (autosaves
-- renew it) is stale and taken over. If another server takes a player's lock, this one stops saving them and
-- calls `onLockLost` (default: kick them, so they rejoin to their latest data).
--
-- During the kit tools' test runs (Workspace's "TestRun" attribute, a token per run, Studio only) it saves to a
-- store of its own for that run (<store>_test_<token>), so every run starts fresh and never touches real players'
-- progress, while every server in the run shares it.
--
-- When DataStores can't be reached (Studio without "Enable Studio Access to API Services", or an unpublished
-- place) it keeps everyone's data for the session only and warns once. If one player's load fails for another
-- reason, their data isn't saved this session, so a bad read never overwrites real progress.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage.Kit.Signal)

local Data = {
	loaded = Signal.new(), -- (player, data)
	changed = Signal.new(), -- (player, data)
}

local config = {
	store = "PlayerData_v1",
	template = {},
	autosave = 90,
	lockExpiry = 300, -- a lock older than this (3+ missed autosaves) belongs to a dead server
	lockWait = 6, -- how many times a load waits for another server's lock before taking it over
	retryDelay = 2, -- seconds between retries, growing each time (tests set 0)
	dataStore = nil :: any, -- a DataStore-like object to use instead of DataStoreService (tests)
	now = os.time,
	jobId = if game.JobId ~= "" then game.JobId else HttpService:GenerateGUID(false),
	onLockLost = function(player: Player)
		player:Kick("Your progress was opened on another server. Rejoin to carry on.")
	end,
}
local profiles: { [any]: { [string]: any } } = {}
local canSave: { [any]: boolean } = {}
local dirty: { [any]: boolean } = {}
local store: any = nil
local offline = false

local function copy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for k, v in value do
		result[k] = copy(v)
	end
	return result
end

-- Fills in whatever the saved data lacks from the template (new fields after an update).
local function reconcile(data: { [any]: any }, template: { [any]: any })
	for k, v in template do
		if data[k] == nil then
			data[k] = copy(v)
		elseif type(v) == "table" and type(data[k]) == "table" then
			reconcile(data[k], v)
		end
	end
end

local function goOffline(err: any)
	if offline then
		return
	end
	offline = true
	warn(
		"[Data] DataStores unavailable, so progress won't be saved this session. In Studio, turn on Game Settings > Security > Enable Studio Access to API Services. ("
			.. tostring(err)
			.. ")"
	)
end

local function isAccessError(err: any): boolean
	local s = tostring(err)
	return s:find("StudioAccessToApisNotAllowed") ~= nil
		or s:find("403") ~= nil
		or s:find("publish") ~= nil
		or s:find("not allowed") ~= nil
end

local function attempt(fn: () -> any): (boolean, any)
	local lastErr
	for i = 1, 3 do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastErr = result
		if isAccessError(result) then
			goOffline(result)
			break
		end
		if config.retryDelay > 0 then
			task.wait(i * config.retryDelay)
		end
	end
	return false, lastErr
end

local function getStore(): any
	if offline then
		return nil
	end
	if not store then
		if config.dataStore then
			store = config.dataStore
		else
			local name = config.store
			local run = workspace:GetAttribute("TestRun")
			if RunService:IsStudio() and run ~= nil then
				name ..= "_test_" .. tostring(run)
			end
			local ok, result = pcall(function()
				return DataStoreService:GetDataStore(name)
			end)
			if not ok then
				goOffline(result)
				return nil
			end
			store = result
		end
	end
	return store
end

local function key(player: Player): string
	return "player_" .. player.UserId
end

-- A stored record as { data, lock }. Records saved before session locks were just the data table.
local function record(value: any): { data: { [string]: any }, lock: { job: string, time: number }? }
	if type(value) ~= "table" then
		return { data = {} }
	end
	if type(value.data) == "table" and (value.lock ~= nil or value.v == 2) then
		return value
	end
	return { data = value }
end

-- Data.configure({ store = "MyGame_v1", template = { coins = 0 }, autosave = 90 }), before Data.start.
function Data.configure(options: { [string]: any })
	for k, v in options do
		config[k] = v
	end
	if options.dataStore then
		store, offline = nil, false
	end
end

-- Claims the player's record for this server. Returns true and the data (nil for a new player), or false and why.
local function claim(s: any, player: Player): (boolean, any)
	for round = 1, config.lockWait + 1 do
		local busy = false
		local force = round > config.lockWait
		local claimed
		local ok, err = attempt(function()
			return s:UpdateAsync(key(player), function(old)
				local rec = record(old)
				local lock = rec.lock
				busy = false
				if lock and lock.job ~= config.jobId and config.now() - lock.time < config.lockExpiry and not force then
					busy = true
					return nil -- leave it: another server has them open
				end
				claimed = rec.data
				return { v = 2, data = rec.data, lock = { job = config.jobId, time = config.now() } }
			end)
		end)
		if not ok then
			return false, err
		end
		if not busy then
			if force then
				warn(("[Data] took over %s's session lock from a server that didn't let go"):format(player.Name))
			end
			return true, claimed
		end
		if config.retryDelay > 0 then
			task.wait(round * config.retryDelay)
		end
	end
	return false, "lock"
end

-- Loads a player's data (yields). Returns nil if they left meanwhile.
function Data.load(player: Player): { [string]: any }?
	if profiles[player] then
		return profiles[player]
	end
	local data = nil
	local readOk = true
	local s = getStore()
	if s then
		local ok, result = claim(s, player)
		if ok then
			data = result
		elseif not offline then
			readOk = false
			warn(
				("[Data] couldn't load %s, so their progress won't save this session: %s"):format(
					player.Name,
					tostring(result)
				)
			)
		end
	end
	if type(data) ~= "table" then
		data = {}
	end
	reconcile(data :: { [string]: any }, config.template)
	if player.Parent ~= Players then
		return nil
	end
	profiles[player] = data :: { [string]: any }
	canSave[player] = readOk
	Data.loaded:Fire(player, data)
	return data
end

function Data.get(player: Player): { [string]: any }?
	return profiles[player]
end

-- True when DataStores can't be reached (Studio without API access): data lives for this session only, and
-- there's nothing to save to.
function Data.offline(): boolean
	return offline
end

-- Data.update(player, function(data) data.coins += 1 end)
function Data.update(player: Player, fn: ({ [string]: any }) -> ()): { [string]: any }?
	local data = profiles[player]
	if not data then
		return nil
	end
	fn(data)
	dirty[player] = true
	Data.changed:Fire(player, data)
	return data
end

-- Saves a player (renewing their lock), or with `release`, saves and lets the lock go (they're leaving).
-- Returns whether the record was written.
function Data.save(player: Player, release: boolean?): boolean
	local data = profiles[player]
	if not data or not canSave[player] then
		return false
	end
	local s = getStore()
	if not s then
		return false
	end
	local lost = false
	local wasDirty = dirty[player]
	dirty[player] = nil
	local ok, err = attempt(function()
		return s:UpdateAsync(key(player), function(old)
			local rec = record(old)
			lost = false
			if rec.lock and rec.lock.job ~= config.jobId then
				lost = true
				return nil -- another server took them: don't overwrite its data
			end
			return {
				v = 2,
				data = data,
				lock = if release then nil else { job = config.jobId, time = config.now() },
			}
		end)
	end)
	if lost then
		canSave[player] = false
		warn(("[Data] %s's data was opened on another server; not saving them here any more"):format(player.Name))
		task.spawn(config.onLockLost, player)
		return false
	end
	if not ok then
		dirty[player] = wasDirty
		warn(("[Data] couldn't save %s: %s"):format(player.Name, tostring(err)))
		return false
	end
	return true
end

-- Forgets a player (after their last save).
function Data.forget(player: Player)
	profiles[player] = nil
	canSave[player] = nil
	dirty[player] = nil
end

-- Saving on leave, on a timer (which also renews locks) and on shutdown. Loading is the game's call (Data.load).
function Data.start()
	Players.PlayerRemoving:Connect(function(player)
		Data.save(player, true)
		Data.forget(player)
	end)
	task.spawn(function()
		while true do
			task.wait(config.autosave)
			for player in profiles do
				task.spawn(Data.save, player)
			end
		end
	end)
	game:BindToClose(function()
		local pending = 0
		for player in profiles do
			pending += 1
			task.spawn(function()
				Data.save(player, true)
				pending -= 1
			end)
		end
		local deadline = os.clock() + 25
		while pending > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return Data
