-- Generated models (npm run models), kept in ServerStorage.Models by id and saved with the place.
-- Models.place clones one into the map, scaled and seated on a point; it returns nil when the model hasn't
-- been made, so a map can fall back to parts. Models.restore rebuilds missing ones from models.json's mesh ids
-- (in a place that never had them), and runs in Edit from npm run build.
local AssetService = game:GetService("AssetService")
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local Models = {}

local function folder(): Folder
	local existing = ServerStorage:FindFirstChild("Models")
	if existing then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = "Models"
	created.Parent = ServerStorage
	return created
end

function Models.get(id: string): Model?
	return folder():FindFirstChild(id) :: Model?
end

export type PlaceOptions = {
	height: number?, -- scale uniformly to this height
	fit: number?, -- or so the largest side is this long
	size: Vector3?, -- or stretch a one-part model to exactly this size
	parent: Instance?,
	collide: boolean?, -- default false: decoration never gets in a player's way
	tags: { string }?,
	attributes: { [string]: any }?,
}

-- Clones model `id` so its bottom centre sits on `at` (facing at's LookVector).
function Models.place(id: string, at: CFrame, options: PlaceOptions?): Model?
	local opts = options or {}
	local source = Models.get(id)
	if not source then
		return nil
	end
	local model = source:Clone()
	local _, size = model:GetBoundingBox()
	local parts = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
		end
	end
	if opts.size and #parts == 1 then
		parts[1].Size = opts.size
		parts[1].CFrame = model:GetPivot()
	elseif opts.height or opts.fit then
		local scale = if opts.height then opts.height / size.Y else opts.fit / math.max(size.X, size.Y, size.Z)
		model:ScaleTo(model:GetScale() * scale)
	end
	local box, boxSize = model:GetBoundingBox()
	local bottom = box * CFrame.new(0, -boxSize.Y / 2, 0)
	model:PivotTo(at * bottom:ToObjectSpace(model:GetPivot()))
	-- A character (a model with a Humanoid) is held up by its root only, so its joints can still animate.
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	local _, placedSize = model:GetBoundingBox()
	local small = math.max(placedSize.X, placedSize.Y, placedSize.Z) < 4
	for _, part in parts do
		local held = root == nil or part == root
		part.Anchored = held
		part.CanCollide = held and opts.collide == true
		part.CanTouch = held and opts.collide == true
		part.CanQuery = opts.collide == true
		if small then
			part.CastShadow = false
		end
		Models.tune(part, opts.collide == true)
	end
	for _, tag in opts.tags or {} do
		model:AddTag(tag)
	end
	for k, v in opts.attributes or {} do
		model:SetAttribute(k, v)
	end
	model.Parent = opts.parent
	return model
end

-- Cheap settings for a generated mesh: a box (or hull, if players bump into it) instead of the precise collision
-- shape, and detail that drops with distance. Both are Studio-only properties, so this works from a build in Edit
-- and quietly does nothing at runtime. CollisionFidelity only sticks on a part that's in the place: run
-- Models.tuneAll after parenting a map built detached.
function Models.tune(part: BasePart, solid: boolean)
	if not part:IsA("MeshPart") then
		return
	end
	pcall(function()
		part.CollisionFidelity = if solid then Enum.CollisionFidelity.Hull else Enum.CollisionFidelity.Box
	end)
	pcall(function()
		part.RenderFidelity = Enum.RenderFidelity.Automatic
	end)
end

-- Tunes every MeshPart under root (solid if it collides). Returns how many it tuned.
function Models.tuneAll(root: Instance): number
	local count = 0
	for _, part in root:GetDescendants() do
		if part:IsA("MeshPart") then
			Models.tune(part, part.CanCollide)
			count += 1
		end
	end
	return count
end

-- A one-part model's part, ready to be a pickup or a prop on its own (e.g. a coin).
function Models.part(id: string): BasePart?
	local source = Models.get(id)
	local part = source and source:FindFirstChildWhichIsA("BasePart", true)
	if not part then
		return nil
	end
	local copy = part:Clone()
	for _, tag in CollectionService:GetTags(copy) do
		copy:RemoveTag(tag)
	end
	copy.Anchored = true
	copy.CastShadow = false
	Models.tune(copy, false)
	return copy
end

-- Rebuilds models missing from ServerStorage.Models from their recipes ({ [id] = { parts = {...} } }, as in
-- models.json). Avatars and other non-mesh models can't be rebuilt this way; they're reported.
function Models.restore(recipes: { [string]: any }): string
	local made, skipped = {}, {}
	for id, recipe in recipes do
		if Models.get(id) then
			continue
		end
		local model = Instance.new("Model")
		model.Name = id
		local ok = true
		for _, p in recipe.parts do
			if not p.meshId or p.class ~= "MeshPart" then
				ok = false
				break
			end
			local success, part = pcall(function()
				return AssetService:CreateMeshPartAsync(Content.fromUri(p.meshId))
			end)
			if not success then
				ok = false
				break
			end
			part.Name = p.name
			part.TextureID = p.textureId or ""
			part.Size = Vector3.new(table.unpack(p.size))
			part.CFrame = CFrame.new(table.unpack(p.cframe))
			part.Anchored = true
			part.Parent = model
		end
		if ok then
			model:SetAttribute("Prompt", recipe.prompt)
			model.Parent = folder()
			table.insert(made, id)
		else
			model:Destroy()
			table.insert(skipped, id)
		end
	end
	return ("restored %d model(s)%s"):format(
		#made,
		if #skipped > 0 then " (couldn't rebuild: " .. table.concat(skipped, ", ") .. ")" else ""
	)
end

return Models
