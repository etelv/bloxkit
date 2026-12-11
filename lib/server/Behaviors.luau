-- Server-side tag behaviours (Kill, Vanish) and Behaviors.onTouch, which games use for their own tags.
-- Motion that a player rides or dodges (Mover, Spinner, Conveyor, Bounce) runs on the client: see KitClient.Motion.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Tags = require(ReplicatedStorage.Kit.Tags)

local Behaviors = {}

local function bind(tag: string, fn: (Instance) -> ())
	for _, instance in CollectionService:GetTagged(tag) do
		task.spawn(fn, instance)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(fn)
end
Behaviors.bind = bind

-- Calls fn(player, part, character) when a living player's character touches a part with `tag`, at most once
-- per `cooldown` seconds for each player and part.
function Behaviors.onTouch(tag: string, fn: (Player, BasePart, Model) -> (), cooldown: number?)
	local wait = cooldown or 0.5
	local last: { [BasePart]: { [Player]: number } } = setmetatable({}, { __mode = "k" }) :: any
	bind(tag, function(part)
		if not part:IsA("BasePart") then
			return
		end
		part.Touched:Connect(function(hit)
			local character = hit:FindFirstAncestorOfClass("Model")
			local player = character and Players:GetPlayerFromCharacter(character)
			if not player then
				return
			end
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if not humanoid or humanoid.Health <= 0 then
				return
			end
			local times = last[part]
			if not times then
				times = setmetatable({}, { __mode = "k" }) :: any
				last[part] = times
			end
			local now = os.clock()
			if times[player] and now - times[player] < wait then
				return
			end
			times[player] = now
			fn(player, part, character)
		end)
	end)
end

local function vanish(part: BasePart)
	if part:GetAttribute("Vanishing") then
		return
	end
	part:SetAttribute("Vanishing", true)
	local base = part:GetAttribute("BaseTransparency")
	if base == nil then
		base = part.Transparency
		part:SetAttribute("BaseTransparency", base)
	end
	local delay = part:GetAttribute("Delay") or 0.4
	local off = part:GetAttribute("Off") or 2.5
	TweenService:Create(part, TweenInfo.new(delay), { Transparency = 0.85 }):Play()
	task.delay(delay, function()
		part.CanCollide = false
		task.wait(off)
		part.CanCollide = true
		TweenService:Create(part, TweenInfo.new(0.3), { Transparency = base }):Play()
		part:SetAttribute("Vanishing", nil)
	end)
end

function Behaviors.start()
	Behaviors.onTouch(Tags.Kill, function(_, _, character)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.Health = 0
		end
	end, 0)
	Behaviors.onTouch(Tags.Vanish, function(_, part)
		vanish(part)
	end, 0)
end

return Behaviors
