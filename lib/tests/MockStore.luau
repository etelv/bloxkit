-- A DataStore stand-in for tests: GetAsync, SetAsync and UpdateAsync on an in-memory table, with values copied
-- in and out like the real thing. `failNext` makes the next n calls error; `error` sets their message.
local MockStore = {}
MockStore.__index = MockStore

local function copy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for k, v in value do
		result[k] = copy(v)
	end
	return result
end

function MockStore.new()
	return setmetatable({ records = {}, failNext = 0, error = "502: mock DataStore failure", calls = 0 }, MockStore)
end

function MockStore:_call()
	self.calls += 1
	if self.failNext > 0 then
		self.failNext -= 1
		error(self.error)
	end
end

function MockStore:GetAsync(key: string): any
	self:_call()
	return copy(self.records[key])
end

function MockStore:SetAsync(key: string, value: any)
	self:_call()
	self.records[key] = copy(value)
end

function MockStore:UpdateAsync(key: string, transform: (any) -> any): any
	self:_call()
	local result = transform(copy(self.records[key]))
	if result ~= nil then
		self.records[key] = copy(result)
	end
	return copy(result)
end

return MockStore
