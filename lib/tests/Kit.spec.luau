-- The smaller kit modules: Signal, Build, Models, Net.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Signal = require(ReplicatedStorage.Kit.Signal)
local Build = require(ServerScriptService.KitServer.Build)
local Models = require(ServerScriptService.KitServer.Models)

return function(test, expect)
	test("Signal: fires, once, disconnects, waits", function()
		local s = Signal.new()
		local got, count = nil, 0
		s:Connect(function(a, b)
			got = a + b
		end)
		s:Once(function()
			count += 1
		end)
		local c = s:Connect(function()
			error("disconnected handler ran")
		end)
		c.Disconnect()
		s:Fire(2, 3)
		s:Fire(1, 1)
		expect(got).toBe(2)
		expect(count).toBe(1)
		task.delay(0.05, function()
			s:Fire(7, 0)
		end)
		expect(s:Wait()).toBe(7)
	end)

	test("Build.part: anchored, smooth, with props, tags and attributes", function()
		local p = Build.part({
			Size = Vector3.new(2, 3, 4),
			Transparency = 0.5,
			Tags = { "Kill" },
			Attributes = { Speed = 4 },
		})
		expect(p.Anchored).toBe(true)
		expect(p.Size).toBe(Vector3.new(2, 3, 4))
		expect(p.Transparency).toBe(0.5)
		expect(p:HasTag("Kill")).toBe(true)
		expect(p:GetAttribute("Speed")).toBe(4)
		p:Destroy()
	end)

	test("Build.label: upright on a top face, unturned on a side", function()
		local p = Build.part({ Size = Vector3.new(4, 1, 4) })
		expect(Build.label(p, "1"):FindFirstChildOfClass("TextLabel").Rotation).toBe(90)
		expect(Build.label(p, "2", { face = Enum.NormalId.Front }):FindFirstChildOfClass("TextLabel").Rotation).toBe(0)
		p:Destroy()
	end)

	test("Build.bounds: the box around rotated parts", function()
		local a = Build.part({ Size = Vector3.new(2, 2, 2), CFrame = CFrame.new(0, 0, 0) })
		local b = Build.part({
			Size = Vector3.new(2, 2, 2),
			CFrame = CFrame.new(10, 0, 0) * CFrame.Angles(0, math.rad(45), 0),
		})
		local lo, hi = Build.bounds({ a, b })
		expect(lo.X).toBeNear(-1)
		expect(hi.X).toBeNear(10 + math.sqrt(2), 1e-3)
		a:Destroy()
		b:Destroy()
	end)

	-- A stand-in model in ServerStorage.Models, removed afterwards.
	local function withModel(fn: (Model) -> ())
		local folder = ServerStorage:FindFirstChild("Models")
		local made = folder == nil
		if made then
			folder = Instance.new("Folder")
			folder.Name = "Models"
			folder.Parent = ServerStorage
		end
		local model = Instance.new("Model")
		model.Name = "__spec"
		local part = Build.part({
			Name = "Body",
			Size = Vector3.new(2, 4, 2),
			CFrame = CFrame.new(100, 100, 100),
			Parent = model,
		})
		part:AddTag("Leftover")
		model.Parent = folder
		local ok, err = pcall(fn, model)
		model:Destroy()
		if made then
			folder:Destroy()
		end
		if not ok then
			error(err, 0)
		end
	end

	test("Models.place: scaled to height, seated on the point, not in the way", function()
		withModel(function()
			local placed = Models.place("__spec", CFrame.new(0, 10, 0), { height = 8 })
			local cf, size = placed:GetBoundingBox()
			expect(size.Y).toBeNear(8, 0.01)
			expect(cf.Y - size.Y / 2).toBeNear(10, 0.01)
			local part = placed:FindFirstChildWhichIsA("BasePart")
			expect(part.CanCollide).toBe(false)
			expect(part.Anchored).toBe(true)
			placed:Destroy()
		end)
	end)

	test("Models.place: an unmade model gives nil; size stretches a one-part model", function()
		expect(Models.place("__missing", CFrame.new())).toBeNil()
		withModel(function()
			local placed = Models.place("__spec", CFrame.new(), { size = Vector3.new(3, 12, 3) })
			local _, size = placed:GetBoundingBox()
			expect(size.Y).toBeNear(12, 0.01)
			expect(size.X).toBeNear(3, 0.01)
			placed:Destroy()
		end)
	end)

	test("Models.place: a character is held by its root only", function()
		withModel(function(model)
			local root = Build.part({
				Name = "HumanoidRootPart",
				Size = Vector3.new(2, 2, 1),
				CFrame = CFrame.new(100, 103, 100),
				Parent = model,
			})
			local humanoid = Instance.new("Humanoid")
			humanoid.Parent = model
			local motor = Instance.new("Motor6D")
			motor.Part0 = root
			motor.Part1 = model.Body
			motor.C0 = root.CFrame:ToObjectSpace(model.Body.CFrame)
			motor.Parent = root
			local placed = Models.place("__spec", CFrame.new(), { height = 5, collide = true })
			expect(placed.HumanoidRootPart.Anchored).toBe(true)
			expect(placed.Body.Anchored).toBe(false)
			placed:Destroy()
		end)
	end)

	test("Models.part: a clean copy, tags removed", function()
		withModel(function()
			local copy = Models.part("__spec")
			expect(copy:HasTag("Leftover")).toBe(false)
			expect(copy.CastShadow).toBe(false)
			copy:Destroy()
		end)
	end)

	test("Net: one remote per name, in ReplicatedStorage.Remotes", function()
		if not RunService:IsServer() then
			return
		end
		local Net = require(ReplicatedStorage.Kit.Net)
		local existed = ReplicatedStorage:FindFirstChild("Remotes") ~= nil
		local a = Net.event("__SpecEvent")
		expect(Net.event("__SpecEvent")).toBe(a)
		expect(a.Parent.Name).toBe("Remotes")
		expect(Net.func("__SpecFunc"):IsA("RemoteFunction")).toBe(true)
		if existed then
			a:Destroy()
			ReplicatedStorage.Remotes.__SpecFunc:Destroy()
		else
			ReplicatedStorage.Remotes:Destroy()
		end
	end)
end
