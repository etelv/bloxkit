-- Client check: Roblox's scene health (SceneAnalysisService, as the rbx-scene-analysis skill runs it) with
-- triangles and draw calls from four player views. Shadows are left out, as Roblox advises.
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
local views = {
	{ "lobby", CFrame.lookAt(Vector3.new(-30, 10, 0), Vector3.new(40, 10, 0)) },
	{
		"stage 12",
		CFrame.lookAt(map.Checkpoints.Stage12.Position + Vector3.new(-12, 8, 12), map.Checkpoints.Stage14.Position),
	},
	{
		"stage 20",
		CFrame.lookAt(map.Checkpoints.Stage20.Position + Vector3.new(-12, 8, 12), map.Checkpoints.Stage23.Position),
	},
	{ "overview", CFrame.lookAt(Vector3.new(150, 140, 150), Vector3.new(20, 80, 0)) },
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
