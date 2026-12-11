-- Client check: Roblox's scene health (SceneAnalysisService, as the rbx-scene-analysis skill runs it) with
-- triangles and draw calls from four views any game's map gives (spawn, middle, far end, overview). Shadows are
-- left out, as Roblox advises.
--   npm run playtest -- --client tools/checks/scene.client.luau
local sas = game:GetService("SceneAnalysisService")
local cam = workspace.CurrentCamera
local map = workspace.Map
local out = {}
local function tris(label)
	task.wait(1.2)
	local ok, r = pcall(function()
		return sas:GetTriangleCompositionAsync()
	end)
	if not ok then
		table.insert(out, label .. ": " .. tostring(r))
		return
	end
	local t, d = r.Sizes.Triangles, r.Sizes.Drawcalls
	local parts = {}
	for _, c in r.Children or {} do
		if c.Name == "Shadows" then
			t -= c.Sizes.Triangles
			d -= c.Sizes.Drawcalls
		else
			table.insert(parts, ("%s %dk/%d"):format(c.Name, c.Sizes.Triangles // 1000, c.Sizes.Drawcalls))
		end
	end
	table.insert(
		out,
		("%s: %dk tris, %d draws (no shadows) [%s]"):format(label, t // 1000, d, table.concat(parts, ", "))
	)
end
cam.CameraType = Enum.CameraType.Scriptable
-- Four views any game has, from the map's bounds: where the player stands at the start, from beside the middle,
-- from near the far end looking back, and the whole map from high up.
local box, size = map:GetBoundingBox()
local centre = box.Position
local long = if size.X > size.Z then Vector3.xAxis else Vector3.zAxis
local half = (if size.X > size.Z then size.X else size.Z) / 2
local root = game.Players.LocalPlayer.Character
	and game.Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
local start = if root then root.Position else centre - long * half * 0.8
local views = {
	{ "spawn", CFrame.lookAt(start + Vector3.new(0, 8, 0) - long * 12, start + long * 40) },
	{ "middle", CFrame.lookAt(centre + Vector3.new(0, 20, 0) + long:Cross(Vector3.yAxis) * 40, centre) },
	{ "far end", CFrame.lookAt(centre + long * half * 0.8 + Vector3.new(0, 15, 0), centre) },
	{ "overview", CFrame.lookAt(centre + Vector3.new(1, 0.9, 1).Unit * (half * 1.6 + 60), centre) },
}
for _, v in views do
	cam.CFrame = v[2]
	tris(v[1])
end
cam.CameraType = Enum.CameraType.Custom

local function top(node, n)
	local kids = table.clone(node.Children or {})
	table.sort(kids, function(a, b)
		return (a.Size or 0) > (b.Size or 0)
	end)
	local s = {}
	for i = 1, math.min(n, #kids) do
		table.insert(s, ("%s %d"):format(kids[i].Name, kids[i].Size or 0))
	end
	return table.concat(s, ", ")
end
local ok, inst = pcall(function()
	return sas:GetInstanceCompositionAsync()
end)
if ok then
	table.insert(out, ("instances: %d [%s]"):format(inst.Size, top(inst, 6)))
end
local ok2, mem = pcall(function()
	return sas:GetScriptMemoryAsync()
end)
if ok2 then
	table.insert(out, ("script memory: %s | top: %s"):format(tostring(mem.Size), top(mem, 5)))
end
local ok3, un = pcall(function()
	return sas:GetUnparentedInstancesAsync()
end)
if ok3 then
	table.insert(out, ("unparented: %s [%s]"):format(tostring(un.Size), top(un, 6)))
else
	table.insert(out, "unparented: " .. tostring(un))
end
local ok4, an = pcall(function()
	return sas:GetAnimationMemoryAsync()
end)
if ok4 then
	table.insert(out, ("animation memory: %s [%s]"):format(tostring(an.Size), top(an, 4)))
end
local ok5, au = pcall(function()
	return sas:GetAudioMemoryAsync()
end)
if ok5 then
	table.insert(out, ("audio memory: %s [%s]"):format(tostring(au.Size), top(au, 4)))
end
return table.concat(out, "\n")
