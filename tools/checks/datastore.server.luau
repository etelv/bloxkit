-- Server check: KitServer.Data against Roblox's real DataStoreService (needs Game Settings > Security > Enable
-- Studio Access to API Services). It uses its own store (BloxkitLiveTest_v1), never a game's, and plays three
-- servers with three copies of Data on the playtest's player:
--   A loads and saves (holding the session lock); B waits for A's lock, then takes it over; A's next save is
--   refused (and A drops the player); B saves and releases; a fresh C reads back exactly what B wrote.
--   npm run playtest -- --server tools/checks/datastore.server.luau
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local STORE = "BloxkitLiveTest_v1"
local player = Players:GetPlayers()[1]
if not player then
	return "FAIL no player in the playtest"
end
local probe, probeErr = pcall(function()
	return DataStoreService:GetDataStore(STORE):GetAsync("probe")
end)
if not probe then
	return "FAIL DataStores unreachable (turn on Game Settings > Security > Enable Studio Access to API Services): "
		.. tostring(probeErr)
end

-- A fresh copy of Data (its own state), as one server.
local function server(job: string)
	local copy = ServerScriptService.KitServer.Data:Clone()
	copy.Parent = ServerScriptService.KitServer
	local Data = require(copy) :: any
	copy:Destroy()
	Data.configure({
		store = STORE,
		jobId = job,
		lockWait = 2,
		retryDelay = 1,
		template = { visits = 0, nonce = "" },
		onLockLost = function() end,
	})
	return Data
end

local nonce = tostring(os.time()) .. "-" .. math.random(1, 1e6)
local A = server("A-" .. nonce)
local a = A.load(player)
if not a then
	return "FAIL A couldn't load"
end
local visits = a.visits
A.update(player, function(d)
	d.visits += 1
	d.nonce = "A " .. nonce
end)
if not A.save(player) then
	return "FAIL A's save didn't go through"
end

local B = server("B-" .. nonce)
local started = os.clock()
local b = B.load(player)
local waited = os.clock() - started
if not b or b.nonce ~= "A " .. nonce then
	return "FAIL B didn't load what A saved"
end
if waited < 2 then
	return ("FAIL B didn't wait for A's lock (%.1f s)"):format(waited)
end

A.update(player, function(d)
	d.nonce = "A again"
end)
if A.save(player) then
	return "FAIL A could still save after B took the lock"
end

B.update(player, function(d)
	d.visits += 1
	d.nonce = "B " .. nonce
end)
if not B.save(player, true) then
	return "FAIL B's save and release didn't go through"
end

local C = server("C-" .. nonce)
started = os.clock()
local c = C.load(player)
local cWaited = os.clock() - started
C.save(player, true)
if not c or c.nonce ~= "B " .. nonce or c.visits ~= visits + 2 then
	return ("FAIL C read %s (visits %s), expected B's write (visits %d)"):format(
		tostring(c and c.nonce),
		tostring(c and c.visits),
		visits + 2
	)
end
if cWaited > 2 then
	return ("FAIL C waited %.1f s for a lock B had released"):format(cWaited)
end
return ("PASS real DataStore: A saved, B waited %.1f s then took the lock, A's save refused, C read B's write at once"):format(
	waited
)
