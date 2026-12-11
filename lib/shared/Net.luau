-- Remotes by name, all in ReplicatedStorage.Remotes: the server makes them, the client waits for them.
-- Make every remote on the server at startup, before any client asks for it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = {}

local function folder(): Instance
	if RunService:IsServer() then
		local existing = ReplicatedStorage:FindFirstChild("Remotes")
		if existing then
			return existing
		end
		local created = Instance.new("Folder")
		created.Name = "Remotes"
		created.Parent = ReplicatedStorage
		return created
	end
	return ReplicatedStorage:WaitForChild("Remotes")
end

local function get(className: string, name: string): any
	local parent = folder()
	if RunService:IsServer() then
		local remote = parent:FindFirstChild(name)
		if not remote then
			remote = Instance.new(className)
			remote.Name = name
			remote.Parent = parent
		end
		return remote
	end
	return parent:WaitForChild(name)
end

function Net.event(name: string): RemoteEvent
	return get("RemoteEvent", name)
end

function Net.func(name: string): RemoteFunction
	return get("RemoteFunction", name)
end

return Net
