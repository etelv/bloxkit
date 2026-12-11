-- Small helpers for the parts that make up a thing, on the server or the client.
--   Parts.of(model)  --> every BasePart in it (and itself, if it's one), e.g. to hide or tint something whole
local Parts = {}

function Parts.of(root: Instance): { BasePart }
	local parts = {}
	if root:IsA("BasePart") then
		table.insert(parts, root)
	end
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
		end
	end
	return parts
end

return Parts
