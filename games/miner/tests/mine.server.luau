-- Playtest check (Server): drives the mining rules as the player, through ServerStorage.MineHit (the live
-- Mine.hit; this chunk's own require of Mine would be a fresh, unstarted copy). Refuses a non-ore, an ore out of
-- reach, a too-quick second hit and a locked zone's ore; mines one ore and checks the damage, the backpack and
-- that it hid; fills the backpack to Capacity and checks the next hit is refused as full; checks the first ore
-- grew back; then stands on the sell pad and checks the coins.
--   npm run playtest -- --server games/miner/tests/mine.server.luau
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Config = require(ReplicatedStorage.Game.Config)
local Check = require(ReplicatedStorage.Kit.Check)

local waitFor = Check.waitFor

local player = Players:GetPlayers()[1]
if not player then
	return "FAIL no player in the playtest"
end
local function alive(): boolean
	return Check.alive(player)
end
if not waitFor(function()
	return player:GetAttribute("BackpackCount") ~= nil and alive()
end, 15) then
	return "FAIL the player never loaded (no BackpackCount attribute or no character)"
end
local found = ServerStorage:FindFirstChild("MineHit")
if not found or not found:IsA("BindableFunction") then
	return "FAIL no ServerStorage.MineHit: Mine.start() didn't run"
end
local hook = found :: BindableFunction
local map = workspace:FindFirstChild("Map")
if not map then
	return "FAIL no Workspace.Map"
end

local function attr(name: string): number
	return player:GetAttribute(name) or 0
end
local function put(cf: CFrame)
	waitFor(alive, 8)
	player.Character:PivotTo(cf)
	task.wait(0.15)
end
local function hit(ore: any): (boolean, string, number?)
	return hook:Invoke(player, ore)
end
local function swing(ore: BasePart): (boolean, string, number?)
	task.wait(Config.hitCooldown + 0.03)
	return hit(ore)
end
local function standOn(ore: BasePart)
	put(CFrame.new(ore.Position + Vector3.new(0, ore.Size.Y / 2 + 3, 0)))
end
local function gone(ore: BasePart): boolean
	return ore:GetAttribute("Broken") == true
end
local function ores(zone: number): { BasePart }
	local list = {}
	for _, ore in CollectionService:GetTagged("Ore") do
		if ore:IsDescendantOf(map) and ore:GetAttribute("Zone") == zone then
			table.insert(list, ore)
		end
	end
	table.sort(list, function(a, b)
		local ha, hb = a:GetAttribute("MaxHealth"), b:GetAttribute("MaxHealth")
		if ha ~= hb then
			return ha < hb
		end
		return a.Position.Z < b.Position.Z
	end)
	return list
end
-- The next unbroken zone-1 ore, other than `skip` (the ore whose regrowth is being watched).
local function nextOre(skip: BasePart?): BasePart?
	for _, ore in ores(1) do
		if ore ~= skip and not gone(ore) then
			return ore
		end
	end
	return nil
end
local function mineOne(ore: BasePart): (boolean, string)
	standOn(ore)
	for _ = 1, 200 do
		local ok, what = swing(ore)
		if not ok then
			return false, what
		end
		if tostring(what) == "mined" then
			return true, what
		end
	end
	return false, "never broke"
end

local padFound = CollectionService:GetTagged("SellPad")[1]
if not padFound or not padFound:IsA("BasePart") or not padFound:IsDescendantOf(map) then
	return "FAIL no SellPad in the map"
end
local sellPad = padFound :: BasePart
local function sell(): boolean
	put(CFrame.new(sellPad.Position + Vector3.new(0, 3.5, 0)))
	local ok = waitFor(function()
		return attr("BackpackCount") == 0
	end, 4)
	put(CFrame.new(Config.spawn + Vector3.new(0, 4, 0)))
	return ok
end

local log = {}
local zone1 = ores(1)
if #zone1 < 5 then
	return ("FAIL only %d ores in zone 1"):format(#zone1)
end
if attr("BackpackCount") > 0 and not sell() then
	return "FAIL couldn't empty the backpack at the start"
end

-- Refusals.
put(CFrame.new(Config.spawn + Vector3.new(0, 4, 0)))
local ok, what = hit(sellPad)
if ok or tostring(what) ~= "bad ore" then
	return "FAIL hitting the sell pad wasn't refused: " .. tostring(what)
end
ok, what = hit("stone")
if ok or tostring(what) ~= "bad ore" then
	return "FAIL hitting a string wasn't refused: " .. tostring(what)
end
local far = zone1[#zone1]
ok, what = hit(far)
if ok or tostring(what) ~= "reach" then
	return ("FAIL an ore %.0f studs away wasn't refused for reach: %s"):format(
		(far.Position - player.Character:GetPivot().Position).Magnitude,
		tostring(what)
	)
end
table.insert(log, "refused non-ore and out of reach")

local zones = string.split(tostring(player:GetAttribute("Zones") or ""), ",")
local locked = ores(2)[1]
if locked and not table.find(zones, "2") then
	standOn(locked)
	ok, what = swing(locked)
	if ok or tostring(what) ~= "zone" then
		return "FAIL a zone 2 ore wasn't refused while zone 2 is locked: " .. tostring(what)
	end
	table.insert(log, "refused locked zone")
end

-- One ore, hit by hit.
local first = nextOre()
if not first then
	return "FAIL no unbroken ore in zone 1"
end
standOn(first)
local maxHp = first:GetAttribute("MaxHealth")
local power = attr("Power")
local count, value = attr("BackpackCount"), attr("BackpackValue")
local hp
ok, what, hp = swing(first)
if not ok then
	return "FAIL the first hit was refused: " .. tostring(what)
end
if maxHp > power then
	if tostring(what) ~= "hit" or hp ~= maxHp - power then
		return ("FAIL first hit on %d hp at power %d left %s (%s)"):format(maxHp, power, tostring(hp), what)
	end
	ok, what = hit(first)
	if ok or tostring(what) ~= "cooldown" then
		return "FAIL a second hit straight away wasn't refused for cooldown: " .. tostring(what)
	end
	table.insert(log, "cooldown")
	for _ = 1, 200 do
		ok, what = swing(first)
		if not ok or tostring(what) == "mined" then
			break
		end
	end
end
if tostring(what) ~= "mined" then
	return "FAIL the first ore never broke: " .. tostring(what)
end
local oreValue = Config.ores[1].value
for _, info in Config.ores do
	if info.id == first:GetAttribute("Ore") then
		oreValue = info.value
	end
end
if attr("BackpackCount") ~= count + 1 or attr("BackpackValue") ~= value + oreValue then
	return ("FAIL backpack after one %s: %d ore worth %d, expected %d worth %d"):format(
		tostring(first:GetAttribute("Ore")),
		attr("BackpackCount"),
		attr("BackpackValue"),
		count + 1,
		value + oreValue
	)
end
if first.Transparency ~= 1 or first.CanCollide or first.CanQuery or not gone(first) then
	return "FAIL the mined ore didn't hide"
end
ok, what = swing(first)
if ok or tostring(what) ~= "broken" then
	return "FAIL hitting a broken ore wasn't refused: " .. tostring(what)
end
local brokeAt = os.clock()
table.insert(log, ("mined a %s (%d hp at power %d)"):format(tostring(first:GetAttribute("Ore")), maxHp, power))

-- Fill the backpack.
local capacity = attr("Capacity")
if capacity <= 0 then
	return "FAIL no Capacity attribute"
end
if capacity - attr("BackpackCount") > 40 then
	table.insert(log, ("fill skipped (capacity %d)"):format(capacity))
else
	while attr("BackpackCount") < capacity do
		local ore = nextOre(first)
		if not ore then
			task.wait(1)
			continue
		end
		local mined, why = mineOne(ore)
		if not mined then
			return ("FAIL filling the backpack stopped at %d/%d: %s"):format(attr("BackpackCount"), capacity, why)
		end
	end
	local ore = nextOre(first)
	if ore then
		standOn(ore)
		ok, what = swing(ore)
		if ok or tostring(what) ~= "full" then
			return "FAIL a hit with a full backpack wasn't refused as full: " .. tostring(what)
		end
		if attr("BackpackCount") ~= capacity then
			return "FAIL the backpack went past capacity"
		end
	end
	table.insert(log, ("filled %d/%d, then full"):format(attr("BackpackCount"), capacity))
end

-- The first ore grows back.
if
	not waitFor(function()
		return not gone(first)
	end, math.max(Config.respawnTime - (os.clock() - brokeAt), 0) + 2)
then
	return "FAIL the first ore didn't grow back after " .. Config.respawnTime .. "s"
end
if first.Transparency == 1 or not first.CanCollide or not first.CanQuery then
	return "FAIL the ore came back without its look or collision"
end
table.insert(log, "grew back")

-- Sell.
local coins, worth, ore = attr("Coins"), attr("BackpackValue"), attr("BackpackCount")
if not sell() then
	return "FAIL the sell pad didn't empty the backpack"
end
if attr("Coins") ~= coins + worth then
	return ("FAIL selling %d ore worth %d gave %d coins"):format(ore, worth, attr("Coins") - coins)
end
table.insert(log, ("sold %d ore for %d"):format(ore, worth))

-- VIP (KitServer.Passes, set through its Studio hook as if Roblox said so) sells for Config.vipSellBonus more,
-- and the perk goes when the pass does.
local setPass = ServerStorage:FindFirstChild("KitHooks") and ServerStorage.KitHooks:FindFirstChild("SetPass")
if not setPass then
	return "FAIL no ServerStorage.KitHooks.SetPass (did Main call Passes.start?)"
end
if setPass:Invoke(player, "vip", true) ~= true or player:GetAttribute("Pass_vip") ~= true then
	return "FAIL VIP didn't turn on"
end
-- Enough ore that the bonus shows after rounding down (worth 8 sells for 10).
while attr("BackpackValue") < 8 do
	local vipOre = nextOre()
	if not vipOre or not mineOne(vipOre) then
		return "FAIL couldn't mine ore to sell as VIP"
	end
end
coins, worth = attr("Coins"), attr("BackpackValue")
if not sell() then
	return "FAIL the sell pad didn't empty the backpack as VIP"
end
local expected = math.floor(worth * Config.vipSellBonus)
if attr("Coins") ~= coins + expected then
	return ("FAIL VIP sold ore worth %d for %d, expected %d"):format(worth, attr("Coins") - coins, expected)
end
setPass:Invoke(player, "vip", false)
if player:GetAttribute("Pass_vip") ~= false then
	return "FAIL VIP stayed on after the pass went"
end
setPass:Invoke(player, "vip", nil)
table.insert(log, ("VIP sold %d worth for %d"):format(worth, expected))
return "PASS " .. table.concat(log, ", ")
