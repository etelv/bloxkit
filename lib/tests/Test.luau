-- A small test runner for the kit, run inside Studio by `npm test` (tools/test.mjs). A spec is a ModuleScript
-- named <Thing>.spec that returns function(test, expect): test("does x", function() expect(a).toBe(b) end).
-- Tests may yield. Runner output: one line per failure and a summary line starting with PASS or FAIL.
local Test = {}

local function show(v: any): string
	if type(v) == "string" then
		return string.format("%q", v)
	end
	return tostring(v)
end

local function deepEqual(a: any, b: any): boolean
	if type(a) ~= "table" or type(b) ~= "table" then
		return a == b
	end
	for k, v in a do
		if not deepEqual(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end

function Test.expect(value: any)
	local function fail(message: string)
		error(message, 3)
	end
	return {
		toBe = function(expected: any)
			if value ~= expected then
				fail(("expected %s, got %s"):format(show(expected), show(value)))
			end
		end,
		toEqual = function(expected: any)
			if not deepEqual(value, expected) then
				fail("tables differ")
			end
		end,
		toBeNear = function(expected: number, within: number?)
			if math.abs(value - expected) > (within or 1e-3) then
				fail(("expected %s ± %s, got %s"):format(show(expected), show(within or 1e-3), show(value)))
			end
		end,
		toBeAtMost = function(limit: number)
			if not (value <= limit) then
				fail(("expected at most %s, got %s"):format(show(limit), show(value)))
			end
		end,
		toBeAtLeast = function(limit: number)
			if not (value >= limit) then
				fail(("expected at least %s, got %s"):format(show(limit), show(value)))
			end
		end,
		toBeTruthy = function()
			if not value then
				fail(("expected something truthy, got %s"):format(show(value)))
			end
		end,
		toBeNil = function()
			if value ~= nil then
				fail(("expected nil, got %s"):format(show(value)))
			end
		end,
	}
end

-- A fresh copy of a module (its own state), for modules that keep state, like Data.
function Test.fresh(module: ModuleScript): any
	local copy = module:Clone()
	copy.Parent = module.Parent
	local loaded = require(copy) :: any
	copy:Destroy()
	return loaded
end

-- Runs every *.spec under folder (or only those whose name contains `only`). Returns the report.
function Test.runAll(folder: Instance, only: string?): string
	local lines, passed, failed = {}, 0, 0
	for _, spec in folder:GetChildren() do
		if not spec:IsA("ModuleScript") or not spec.Name:match("%.spec$") then
			continue
		end
		if only and not spec.Name:lower():find(only:lower(), 1, true) then
			continue
		end
		local tests = {}
		local ok, err = pcall(function()
			require(spec)(function(name: string, fn: () -> ())
				table.insert(tests, { name = name, fn = fn })
			end, Test.expect)
		end)
		if not ok then
			failed += 1
			table.insert(lines, ("FAIL %s: couldn't load: %s"):format(spec.Name, tostring(err)))
			continue
		end
		for _, t in tests do
			local success, message = pcall(t.fn)
			if success then
				passed += 1
			else
				failed += 1
				table.insert(
					lines,
					("FAIL %s > %s: %s"):format(spec.Name:gsub("%.spec$", ""), t.name, tostring(message))
				)
			end
		end
	end
	table.insert(lines, ("%s %d passed, %d failed"):format(if failed == 0 then "PASS" else "FAIL", passed, failed))
	return table.concat(lines, "\n")
end

return Test
