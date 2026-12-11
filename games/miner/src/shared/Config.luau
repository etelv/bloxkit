-- Blox Miner's numbers, shared by the map build, the server and the HUD. This is the contract every system
-- builds to: change a name here and every system follows.
return {
	dataStore = "BloxMiner_v1",
	-- What Data saves per player (a new field reaches existing players at its default). Only Data.update changes it.
	data = { coins = 0, backpack = { count = 0, value = 0 }, levels = { power = 1, capacity = 1 }, zones = { 1 } },

	-- Where things are. Zones run along +Z from the spawn, each a walled pit; a gate wall stands at the near
	-- edge of every zone after the first.
	spawn = Vector3.new(0, 0, 0),
	sellPad = Vector3.new(14, 0, 8),
	upgradeStand = Vector3.new(-14, 0, 8),
	zones = {
		{
			id = 1,
			name = "Quarry",
			price = 0,
			center = Vector3.new(0, 0, 50),
			size = Vector3.new(60, 0, 56),
			ores = 26,
		},
		{
			id = 2,
			name = "Copper Caves",
			price = 250,
			center = Vector3.new(0, 0, 116),
			size = Vector3.new(60, 0, 56),
			ores = 22,
		},
		{
			id = 3,
			name = "Crystal Depths",
			price = 2500,
			center = Vector3.new(0, 0, 182),
			size = Vector3.new(60, 0, 56),
			ores = 18,
		},
	},

	-- Ores: how many hits at power 1 (health), what one is worth when sold (value), the zone it grows in, and
	-- how often it turns up there (weight).
	ores = {
		{
			id = "stone",
			name = "Stone",
			zone = 1,
			health = 3,
			value = 1,
			weight = 6,
			color = Color3.fromRGB(150, 150, 160),
			material = Enum.Material.Slate,
		},
		{
			id = "coal",
			name = "Coal",
			zone = 1,
			health = 6,
			value = 3,
			weight = 3,
			color = Color3.fromRGB(45, 45, 50),
			material = Enum.Material.Basalt,
		},
		{
			id = "copper",
			name = "Copper",
			zone = 2,
			health = 14,
			value = 10,
			weight = 5,
			color = Color3.fromRGB(205, 120, 70),
			material = Enum.Material.Metal,
		},
		{
			id = "gold",
			name = "Gold",
			zone = 2,
			health = 26,
			value = 25,
			weight = 2,
			color = Color3.fromRGB(255, 200, 60),
			material = Enum.Material.Foil,
		},
		{
			id = "crystal",
			name = "Crystal",
			zone = 3,
			health = 60,
			value = 80,
			weight = 4,
			color = Color3.fromRGB(170, 110, 255),
			material = Enum.Material.Glass,
		},
		{
			id = "diamond",
			name = "Diamond",
			zone = 3,
			health = 120,
			value = 220,
			weight = 1,
			color = Color3.fromRGB(120, 230, 255),
			material = Enum.Material.Glass,
		},
	},
	respawnTime = 8, -- seconds before a mined ore grows back
	hitCooldown = 0.22, -- seconds between hits a player can land
	reach = 14, -- studs from the character to an ore they can hit

	-- Upgrades, priced by KitServer.Economy: level n gives base + step * (n - 1); going from level n to n + 1
	-- costs floor(cost * growth ^ (n - 1)).
	upgrades = {
		power = { name = "Pickaxe", icon = "⛏️", base = 1, step = 1, cost = 15, growth = 1.55, max = 40 },
		capacity = { name = "Backpack", icon = "🎒", base = 15, step = 10, cost = 20, growth = 1.45, max = 40 },
	},
}
