-- Upgrade curves, the same numbers on the server and the client: KitServer.Economy charges and applies them, a
-- shop shows them. An upgrade is { base, step, cost, growth, max? } (Economy's Upgrade type).
--   Curves.value(up, 3)  --> base + step * (3 - 1): what level 3 gives
--   Curves.cost(up, 3)   --> floor(cost * growth ^ (3 - 1)): the price of going from level 3 to 4
local Curves = {}

function Curves.value(up: { base: number, step: number }, level: number): number
	return up.base + up.step * (level - 1)
end

function Curves.cost(up: { cost: number, growth: number }, level: number): number
	return math.floor(up.cost * up.growth ^ (level - 1))
end

return Curves
