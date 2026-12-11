-- Client check: triangles per generated mesh and how many copies the map has, biggest total first. Each mesh
-- is cloned alone into empty sky and measured against the empty view (SceneAnalysisService).
--   npm run playtest -- --client tools/checks/triangles.client.luau
local sas = game:GetService("SceneAnalysisService")
local cam = workspace.CurrentCamera
local map = workspace.Map
cam.CameraType = Enum.CameraType.Scriptable
local spot = Vector3.new(-900, 700, 0)
local function count()
	task.wait(0.8)
	local r = sas:GetTriangleCompositionAsync()
	local t = r.Sizes.Triangles
	for _, c in r.Children or {} do
		if c.Name == "Shadows" then
			t -= c.Sizes.Triangles
		end
	end
	return t
end
cam.CFrame = CFrame.lookAt(spot + Vector3.new(0, 4, -14), spot + Vector3.new(0, 4, 0))
local base = count()
-- one instance of each generated model already in the map, found by its source mesh
local seen, out = {}, {}
local copies = {}
for _, d in map:GetDescendants() do
	if d:IsA("MeshPart") then
		copies[d.MeshId] = (copies[d.MeshId] or 0) + 1
	end
end
for _, d in map:GetDescendants() do
	if d:IsA("MeshPart") and not seen[d.MeshId] and not d:FindFirstAncestor("Guide") then
		seen[d.MeshId] = true
		local name = d.Name
		local node = d
		while node.Parent and node.Parent ~= map and not (node.Parent:IsA("Folder")) do
			node = node.Parent
		end
		if node ~= d then
			name = node.Name
		end
		local c = d:Clone()
		c.Anchored = true
		c.CFrame = CFrame.new(spot + Vector3.new(0, 4, 0))
		c.Size = c.Size * (6 / math.max(c.Size.X, c.Size.Y, c.Size.Z))
		c.Parent = workspace
		local t = count() - base
		c:Destroy()
		table.insert(out, { name = name, tris = t, copies = copies[d.MeshId] })
	end
end
cam.CameraType = Enum.CameraType.Custom
table.sort(out, function(a, b)
	return a.tris * a.copies > b.tris * b.copies
end)
local lines = {}
for _, o in out do
	table.insert(lines, ("%s: %d tris x %d copies = %dk"):format(o.name, o.tris, o.copies, o.tris * o.copies // 1000))
end
return table.concat(lines, "\n")
