-- Numbers for people to read, on the client or the server:
--   Numbers.format(999) --> "999", Numbers.format(1234) --> "1.2K", Numbers.format(-3_400_000) --> "-3.4M"
-- Whole numbers under 1000 show as they are; bigger ones get one decimal (dropped when it's 0, so 1000 is "1K")
-- and a suffix: K, M, B, T, Qa, Qi, Sx, Sp, Oc, No, Dc, then scientific notation. The decimal is cut, not
-- rounded, so a balance never reads as more than it is (999,999 is "999.9K", never "1000K" or "1M").
-- For display only: never parse a formatted string back into a number.
local Numbers = {}

Numbers.SUFFIXES = { "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

-- `whole` with its tenths digit, if any: (12, 3) --> "12.3", (12, 0) --> "12".
local function withTenth(whole: number, tenth: number): string
	if tenth == 0 then
		return string.format("%d", whole)
	end
	return string.format("%d.%d", whole, tenth)
end

function Numbers.format(n: number): string
	if type(n) ~= "number" then
		return tostring(n)
	end
	if n ~= n then
		return "NaN"
	elseif n == math.huge then
		return "inf"
	elseif n == -math.huge then
		return "-inf"
	end
	local size = math.abs(n)
	if size < 1000 then
		-- The small epsilon keeps 2.3 (stored as 2.29999…) from showing as 2.2.
		local tenths = math.floor(size * 10 + 1e-9)
		if tenths == 0 then
			return "0"
		end
		local sign = if n < 0 then "-" else ""
		if size == math.floor(size) then
			return sign .. string.format("%d", size)
		end
		return sign .. withTenth(tenths // 10, tenths % 10)
	end
	local sign = if n < 0 then "-" else ""
	local tier = math.floor(math.log10(size) / 3 + 1e-12)
	-- log10 can land one off at an exact power of 1000; correct it against the real thresholds.
	if 1000 ^ tier > size then
		tier -= 1
	elseif 1000 ^ (tier + 1) <= size then
		tier += 1
	end
	if tier > #Numbers.SUFFIXES then
		return sign .. string.format("%.2e", size)
	end
	-- At most 9999 tenths: a size a hair under the next tier can divide out to 10000 in floating point.
	local tenths = math.min(math.floor(size / (1000 ^ tier / 10)), 9999)
	return sign .. withTenth(tenths // 10, tenths % 10) .. Numbers.SUFFIXES[tier]
end

return Numbers
