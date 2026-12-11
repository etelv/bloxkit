-- Numbers.format: whole numbers under 1000 as they are, suffixes above, negatives, cut (not rounded) decimals.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Numbers = require(ReplicatedStorage.Kit.Numbers)

return function(test, expect)
	local format = Numbers.format

	test("whole numbers under 1000 have no decimals", function()
		expect(format(0)).toBe("0")
		expect(format(7)).toBe("7")
		expect(format(999)).toBe("999")
		expect(format(42.0)).toBe("42")
	end)

	test("fractions under 1000 keep one decimal, cut", function()
		expect(format(2.5)).toBe("2.5")
		expect(format(2.3)).toBe("2.3")
		expect(format(999.99)).toBe("999.9")
		expect(format(0.04)).toBe("0")
	end)

	test("suffixes K, M, B, T with one decimal", function()
		expect(format(1234)).toBe("1.2K")
		expect(format(3_400_000)).toBe("3.4M")
		expect(format(5_600_000_000)).toBe("5.6B")
		expect(format(7.8e12)).toBe("7.8T")
		expect(format(12_345)).toBe("12.3K")
		expect(format(123_456)).toBe("123.4K")
	end)

	test("a zero decimal is dropped", function()
		expect(format(1000)).toBe("1K")
		expect(format(20_000)).toBe("20K")
		expect(format(1e6)).toBe("1M")
		expect(format(1e9)).toBe("1B")
	end)

	test("never rounds up into the next suffix", function()
		expect(format(999_999)).toBe("999.9K")
		expect(format(999_999_999)).toBe("999.9M")
		expect(format(1999)).toBe("1.9K")
	end)

	test("negatives", function()
		expect(format(-5)).toBe("-5")
		expect(format(-1234)).toBe("-1.2K")
		expect(format(-3_400_000)).toBe("-3.4M")
		expect(format(-0.01)).toBe("0")
	end)

	test("past the suffixes, scientific; odd values don't crash", function()
		expect(format(1.5e15)).toBe("1.5Qa")
		expect(format(1e40)).toBe("1.00e+40")
		expect(format(0 / 0)).toBe("NaN")
		expect(format(math.huge)).toBe("inf")
		expect(format(-math.huge)).toBe("-inf")
	end)
end
