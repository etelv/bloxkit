-- Blox Tower's numbers, shared by the map build, the server and the HUD.
return {
	dataStore = "BloxTower_v1", -- a new name starts everyone's progress over
	-- What Data saves per player (a new field reaches existing players at its default). Only Data.update changes it.
	data = { stage = 0, coins = 0, wins = 0, owned = {} },
	stages = 24,
	seed = 7, -- change it for a different tower (then npm run build)

	-- Every stage is a checkpoint pad, one riser (so the spiral never folds onto itself) and one obstacle from
	-- its zone's pool, in random order. Difficulty rises from stage 1 to the last.
	risers = { "steps", "truss", "bounce" },
	zones = {
		{
			name = "Meadow",
			from = 1,
			color = Color3.fromRGB(116, 196, 92),
			accent = Color3.fromRGB(255, 214, 92),
			material = Enum.Material.Grass,
			pieces = { "jumps", "stripes", "beams", "vanish" },
			music = "rbxassetid://1845270102", -- APM "Happy Go Lucky"
			ambience = { clock = 14.5, haze = 0.4, density = 0.28, color = Color3.fromRGB(199, 214, 230) },
		},
		{
			name = "Lava Works",
			from = 9,
			color = Color3.fromRGB(78, 74, 84),
			accent = Color3.fromRGB(255, 128, 44),
			material = Enum.Material.Slate,
			pieces = { "stripes", "movers", "spinner", "conveyor", "vanish" },
			music = "rbxassetid://1846800656", -- APM "Flight Of The Corsairs"
			ambience = { clock = 17.6, haze = 1.6, density = 0.35, color = Color3.fromRGB(255, 170, 120) },
		},
		{
			name = "Sky Garden",
			from = 17,
			color = Color3.fromRGB(236, 240, 255),
			accent = Color3.fromRGB(160, 116, 255),
			material = Enum.Material.Marble,
			pieces = { "movers", "spinner", "vanish", "beams", "conveyor", "jumps" },
			music = "rbxassetid://1836966258", -- APM "Telling Stories"
			ambience = { clock = 12, haze = 0.2, density = 0.22, color = Color3.fromRGB(210, 220, 255) },
		},
	},

	-- Gus, the lobby guide: his idle-and-wave clip, made with Studio's generate_animation on his rig.
	guideAnimation = "rbxassetid://99952142550661",

	coinValue = 1,
	skipPrice = 10,
	-- Robux developer products, by id from the Creator Dashboard (Monetization > Developer Products). 0 = not set
	-- up: the Robux option stays hidden. With a skip product, a player short of coins is offered it instead.
	products = { skip = 0 },
	shop = {
		{ id = "trail", name = "Rainbow Trail", description = "Leave a rainbow behind you", price = 15, icon = "🌈" },
		{ id = "swift", name = "Swift Shoes", description = "Run 25% faster", price = 25, icon = "👟" },
		{ id = "spring", name = "Spring Boots", description = "Jump a little higher", price = 40, icon = "🦘" },
	},
}
