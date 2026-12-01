-- Cloud Snatchers game settings.
-- Change the numbers here to tune the game. No other file needs to change.

local Config = {}

-- World
Config.MaxIslands = 8
Config.SlotsPerIsland = 10
Config.SkyHeight = 150 -- how high the islands float
Config.HubRadius = 30 -- size of the middle island
Config.IslandRadius = 40 -- size of each player island
Config.IslandDistance = 150 -- distance from the middle to each island

-- Economy
Config.StartingCoins = 50
Config.SellMultiplier = 20 -- a Puff sells for (income per second x this)

-- Movement
Config.NormalWalkSpeed = 16
Config.CarrySpeedFactor = 0.7 -- thieves walk at 70% speed while carrying a Puff

-- Bonk Bat
Config.BonkRange = 10
Config.BonkCooldown = 0.8
Config.BonkPush = 75
Config.BonkStunTime = 1.2

-- Island lock
Config.LockDuration = 30
Config.LockCooldown = 60

-- Saving
Config.DataStoreName = "CloudSnatchers_v1"
Config.AutosaveSeconds = 60

Config.RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret" }
Config.RarityColors = {
	Common = Color3.fromRGB(220, 220, 220),
	Uncommon = Color3.fromRGB(120, 230, 120),
	Rare = Color3.fromRGB(90, 170, 255),
	Epic = Color3.fromRGB(190, 110, 255),
	Legendary = Color3.fromRGB(255, 170, 60),
	Mythic = Color3.fromRGB(255, 80, 120),
	Secret = Color3.fromRGB(40, 255, 220),
}

-- Movement
Config.SprintMultiplier = 1.6 -- hold Shift (or the Run button) to run

-- Day and night
Config.DaySeconds = 240
Config.NightSeconds = 120
Config.NightIncomeMultiplier = 2

-- Worlds you unlock with coins. Their eggs are hatched there; the Puffs go to your island.
-- angle = where the world floats around the hub (degrees).
Config.Zones = {
	Ember = { name = "Ember Clouds", unlockCost = 25000, angle = 22.5, theme = "Ember" },
	Frost = { name = "Frost Clouds", unlockCost = 600000, angle = 112.5, theme = "Frost" },
	Candy = { name = "Candy Clouds", unlockCost = 15000000, angle = 202.5, theme = "Candy" },
	Cosmic = { name = "Cosmic Clouds", unlockCost = 400000000, angle = 292.5, theme = "Cosmic" },
}

--[[
	Eggs and the Puffs inside them.
	Each egg has 5 Puffs, from most to least common. Their rarity, coins per
	second and size are worked out automatically from the egg's tier and
	baseIncome, so adding a Puff only needs a name, colours and traits.

	Traits (little extras on the model): ears, catEars, horns, wings, crown,
	halo, antenna, spots, tail, flame, frost, stars, bow, shades, gem
]]
Config.Eggs = {
	-- Your island
	{
		id = "Cloud",
		name = "Cloud Egg",
		price = 50,
		tier = 1,
		baseIncome = 1,
		color = Color3.fromRGB(235, 245, 255),
		puffs = {
			{ "Fluff", "Fluff Puff", Color3.fromRGB(250, 250, 255), Color3.fromRGB(255, 170, 190), {} },
			{ "Bunny", "Bunny Puff", Color3.fromRGB(255, 235, 240), Color3.fromRGB(255, 150, 180), { "ears" } },
			{
				"Kitty",
				"Kitty Puff",
				Color3.fromRGB(255, 210, 150),
				Color3.fromRGB(255, 255, 255),
				{ "catEars", "tail" },
			},
			{ "Drizzle", "Drizzle Puff", Color3.fromRGB(150, 190, 230), Color3.fromRGB(90, 140, 220), { "antenna" } },
			{ "Halo", "Halo Puff", Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 230, 120), { "halo", "wings" } },
		},
	},
	{
		id = "Sky",
		name = "Sky Egg",
		price = 750,
		tier = 2,
		baseIncome = 4,
		color = Color3.fromRGB(130, 200, 255),
		puffs = {
			{ "Sunny", "Sunny Puff", Color3.fromRGB(255, 220, 90), Color3.fromRGB(255, 160, 40), { "shades" } },
			{ "Breeze", "Breeze Puff", Color3.fromRGB(170, 240, 220), Color3.fromRGB(255, 255, 255), { "wings" } },
			{ "Bubble", "Bubble Puff", Color3.fromRGB(255, 150, 210), Color3.fromRGB(255, 220, 240), { "bow" } },
			{ "Kite", "Kite Puff", Color3.fromRGB(255, 120, 100), Color3.fromRGB(255, 230, 90), { "tail", "antenna" } },
			{
				"Rainbow",
				"Rainbow Puff",
				Color3.fromRGB(120, 220, 255),
				Color3.fromRGB(255, 120, 200),
				{ "halo", "stars" },
			},
		},
	},
	{
		id = "Star",
		name = "Star Egg",
		price = 8000,
		tier = 3,
		baseIncome = 15,
		color = Color3.fromRGB(255, 215, 90),
		puffs = {
			{ "Twinkle", "Twinkle Puff", Color3.fromRGB(255, 250, 200), Color3.fromRGB(255, 220, 90), { "stars" } },
			{ "Storm", "Storm Puff", Color3.fromRGB(110, 90, 170), Color3.fromRGB(180, 230, 255), { "horns" } },
			{ "Royal", "Royal Puff", Color3.fromRGB(150, 110, 230), Color3.fromRGB(255, 210, 60), { "crown" } },
			{
				"Thunder",
				"Thunder Puff",
				Color3.fromRGB(60, 60, 90),
				Color3.fromRGB(255, 240, 80),
				{ "horns", "spots" },
			},
			{
				"Golden",
				"Golden Puff",
				Color3.fromRGB(255, 200, 40),
				Color3.fromRGB(255, 255, 160),
				{ "crown", "wings", "gem" },
			},
		},
	},
	-- Middle hub, night only
	{
		id = "Moon",
		name = "Moon Egg",
		price = 25000,
		tier = 3,
		baseIncome = 40,
		nightOnly = true,
		color = Color3.fromRGB(220, 230, 255),
		puffs = {
			{ "Moon", "Moon Puff", Color3.fromRGB(215, 225, 255), Color3.fromRGB(150, 160, 200), { "spots" } },
			{ "Owl", "Owl Puff", Color3.fromRGB(140, 110, 90), Color3.fromRGB(255, 220, 120), { "ears", "wings" } },
			{ "Comet", "Comet Puff", Color3.fromRGB(80, 200, 255), Color3.fromRGB(255, 255, 255), { "tail", "stars" } },
			{ "Dream", "Dream Puff", Color3.fromRGB(190, 160, 255), Color3.fromRGB(255, 200, 250), { "halo", "bow" } },
			{
				"Nebula",
				"Nebula Puff",
				Color3.fromRGB(150, 70, 230),
				Color3.fromRGB(255, 150, 255),
				{ "stars", "wings", "gem" },
			},
		},
	},
	-- Ember Clouds
	{
		id = "Ember",
		name = "Ember Egg",
		price = 40000,
		tier = 4,
		baseIncome = 60,
		zone = "Ember",
		color = Color3.fromRGB(255, 110, 40),
		puffs = {
			{ "Ash", "Ash Puff", Color3.fromRGB(90, 85, 90), Color3.fromRGB(255, 140, 60), { "spots" } },
			{ "Cinder", "Cinder Puff", Color3.fromRGB(150, 60, 40), Color3.fromRGB(255, 180, 60), { "horns" } },
			{ "Magma", "Magma Puff", Color3.fromRGB(230, 90, 30), Color3.fromRGB(255, 220, 80), { "flame" } },
			{
				"Salamander",
				"Salamander Puff",
				Color3.fromRGB(255, 120, 60),
				Color3.fromRGB(60, 40, 40),
				{ "tail", "spots" },
			},
			{
				"Blaze",
				"Blaze Puff",
				Color3.fromRGB(255, 150, 40),
				Color3.fromRGB(255, 240, 120),
				{ "flame", "wings" },
			},
		},
	},
	{
		id = "Magma",
		name = "Volcano Egg",
		price = 250000,
		tier = 5,
		baseIncome = 200,
		zone = "Ember",
		color = Color3.fromRGB(200, 40, 30),
		puffs = {
			{ "Obsidian", "Obsidian Puff", Color3.fromRGB(35, 30, 45), Color3.fromRGB(200, 120, 255), { "gem" } },
			{
				"Lavabat",
				"Lava Bat Puff",
				Color3.fromRGB(80, 30, 30),
				Color3.fromRGB(255, 100, 40),
				{ "catEars", "wings" },
			},
			{
				"Phoenix",
				"Phoenix Puff",
				Color3.fromRGB(255, 90, 40),
				Color3.fromRGB(255, 220, 60),
				{ "wings", "flame", "tail" },
			},
			{
				"Drake",
				"Drake Puff",
				Color3.fromRGB(190, 40, 40),
				Color3.fromRGB(255, 200, 80),
				{ "horns", "wings", "tail" },
			},
			{
				"Inferno",
				"Inferno Puff",
				Color3.fromRGB(255, 60, 40),
				Color3.fromRGB(255, 255, 120),
				{ "horns", "flame", "crown" },
			},
		},
	},
	-- Frost Clouds
	{
		id = "Frost",
		name = "Frost Egg",
		price = 900000,
		tier = 5,
		baseIncome = 600,
		zone = "Frost",
		color = Color3.fromRGB(170, 230, 255),
		puffs = {
			{ "Snowball", "Snowball Puff", Color3.fromRGB(245, 250, 255), Color3.fromRGB(150, 200, 255), { "frost" } },
			{ "Penguin", "Penguin Puff", Color3.fromRGB(40, 45, 60), Color3.fromRGB(255, 170, 40), { "bow" } },
			{ "Yeti", "Yeti Puff", Color3.fromRGB(230, 240, 250), Color3.fromRGB(120, 170, 230), { "horns", "frost" } },
			{
				"Icicle",
				"Icicle Puff",
				Color3.fromRGB(150, 220, 255),
				Color3.fromRGB(255, 255, 255),
				{ "antenna", "gem" },
			},
			{
				"Glacier",
				"Glacier Puff",
				Color3.fromRGB(100, 180, 255),
				Color3.fromRGB(230, 250, 255),
				{ "crown", "frost" },
			},
		},
	},
	{
		id = "Aurora",
		name = "Aurora Egg",
		price = 6000000,
		tier = 6,
		baseIncome = 2500,
		zone = "Frost",
		color = Color3.fromRGB(110, 255, 200),
		puffs = {
			{ "Polar", "Polar Puff", Color3.fromRGB(255, 255, 255), Color3.fromRGB(30, 30, 40), { "ears" } },
			{
				"Fox",
				"Frost Fox Puff",
				Color3.fromRGB(220, 240, 255),
				Color3.fromRGB(120, 200, 255),
				{ "catEars", "tail" },
			},
			{
				"Aurora",
				"Aurora Puff",
				Color3.fromRGB(110, 255, 200),
				Color3.fromRGB(190, 120, 255),
				{ "halo", "stars" },
			},
			{
				"Crystal",
				"Crystal Puff",
				Color3.fromRGB(190, 240, 255),
				Color3.fromRGB(255, 150, 255),
				{ "gem", "wings" },
			},
			{
				"Borealis",
				"Borealis Puff",
				Color3.fromRGB(80, 255, 170),
				Color3.fromRGB(120, 140, 255),
				{ "wings", "halo", "frost" },
			},
		},
	},
	-- Candy Clouds
	{
		id = "Candy",
		name = "Candy Egg",
		price = 25000000,
		tier = 6,
		baseIncome = 9000,
		zone = "Candy",
		color = Color3.fromRGB(255, 160, 210),
		puffs = {
			{ "Marshmallow", "Marshmallow Puff", Color3.fromRGB(255, 245, 240), Color3.fromRGB(255, 190, 210), {} },
			{ "Gummy", "Gummy Puff", Color3.fromRGB(120, 230, 120), Color3.fromRGB(255, 80, 120), { "ears" } },
			{
				"Cupcake",
				"Cupcake Puff",
				Color3.fromRGB(255, 180, 210),
				Color3.fromRGB(255, 80, 120),
				{ "bow", "spots" },
			},
			{
				"Lollipop",
				"Lollipop Puff",
				Color3.fromRGB(255, 90, 160),
				Color3.fromRGB(255, 255, 255),
				{ "antenna", "shades" },
			},
			{
				"Sundae",
				"Sundae Puff",
				Color3.fromRGB(255, 230, 190),
				Color3.fromRGB(200, 60, 80),
				{ "crown", "spots" },
			},
		},
	},
	{
		id = "Sugar",
		name = "Sugar Rush Egg",
		price = 180000000,
		tier = 7,
		baseIncome = 40000,
		zone = "Candy",
		color = Color3.fromRGB(255, 90, 200),
		puffs = {
			{ "Jelly", "Jelly Puff", Color3.fromRGB(255, 120, 120), Color3.fromRGB(255, 220, 120), { "catEars" } },
			{
				"Cotton",
				"Cotton Candy Puff",
				Color3.fromRGB(190, 210, 255),
				Color3.fromRGB(255, 180, 230),
				{ "wings", "bow" },
			},
			{ "Taffy", "Taffy Puff", Color3.fromRGB(255, 200, 90), Color3.fromRGB(255, 120, 200), { "tail", "horns" } },
			{ "Bonbon", "Bonbon Puff", Color3.fromRGB(110, 60, 40), Color3.fromRGB(255, 220, 120), { "crown", "gem" } },
			{
				"Sugarstar",
				"Sugar Star Puff",
				Color3.fromRGB(255, 120, 230),
				Color3.fromRGB(120, 255, 255),
				{ "stars", "halo", "wings" },
			},
		},
	},
	-- Cosmic Clouds
	{
		id = "Cosmic",
		name = "Cosmic Egg",
		price = 700000000,
		tier = 7,
		baseIncome = 150000,
		zone = "Cosmic",
		color = Color3.fromRGB(90, 70, 200),
		puffs = {
			{ "Meteor", "Meteor Puff", Color3.fromRGB(110, 100, 100), Color3.fromRGB(255, 140, 60), { "flame" } },
			{
				"Alien",
				"Alien Puff",
				Color3.fromRGB(120, 255, 120),
				Color3.fromRGB(30, 30, 40),
				{ "antenna", "shades" },
			},
			{ "Saturn", "Saturn Puff", Color3.fromRGB(255, 210, 140), Color3.fromRGB(200, 160, 255), { "halo" } },
			{
				"Pulsar",
				"Pulsar Puff",
				Color3.fromRGB(80, 220, 255),
				Color3.fromRGB(255, 255, 255),
				{ "stars", "gem" },
			},
			{
				"Quasar",
				"Quasar Puff",
				Color3.fromRGB(30, 20, 60),
				Color3.fromRGB(255, 80, 255),
				{ "horns", "stars", "wings" },
			},
		},
	},
	{
		id = "Galaxy",
		name = "Galaxy Egg",
		price = 5000000000,
		tier = 8,
		baseIncome = 700000,
		zone = "Cosmic",
		color = Color3.fromRGB(200, 80, 255),
		puffs = {
			{ "Stardust", "Stardust Puff", Color3.fromRGB(240, 230, 255), Color3.fromRGB(255, 220, 120), { "stars" } },
			{
				"Voidcat",
				"Void Cat Puff",
				Color3.fromRGB(20, 15, 35),
				Color3.fromRGB(150, 80, 255),
				{ "catEars", "tail", "gem" },
			},
			{
				"Supernova",
				"Supernova Puff",
				Color3.fromRGB(255, 230, 120),
				Color3.fromRGB(255, 90, 60),
				{ "flame", "halo" },
			},
			{
				"Celestial",
				"Celestial Puff",
				Color3.fromRGB(255, 255, 255),
				Color3.fromRGB(120, 200, 255),
				{ "wings", "halo", "crown" },
			},
			{
				"Infinity",
				"Infinity Puff",
				Color3.fromRGB(150, 60, 255),
				Color3.fromRGB(60, 255, 230),
				{ "crown", "wings", "stars", "gem" },
			},
		},
	},
}

-- How likely each of an egg's 5 Puffs is, and how much better each one earns.
Config.SlotOdds = { 58, 28, 10.5, 3.2, 0.3 }
Config.SlotIncome = { 1, 3, 10, 40, 200 }

Config.StarterPuff = "Fluff"

-- Build Config.Puffs and each egg's odds from the tables above.
Config.Puffs = {}
for _, egg in Config.Eggs do
	egg.odds = {}
	local firstRarity = math.clamp(egg.tier - 2, 1, 3) -- later eggs start at better rarities
	for position, entry in egg.puffs do
		local id, name, color, accent, traits = entry[1], entry[2], entry[3], entry[4], entry[5]
		local rarity = Config.RarityOrder[math.min(firstRarity + position - 1, #Config.RarityOrder)]
		Config.Puffs[id] = {
			id = id,
			name = name,
			rarity = rarity,
			income = egg.baseIncome * Config.SlotIncome[position],
			size = 3 + (position - 1) * 0.4 + (egg.tier - 1) * 0.1,
			color = color,
			accent = accent,
			traits = traits,
			egg = egg.id,
			glow = position >= 4, -- the two rarest Puffs of each egg sparkle
		}
		egg.odds[id] = Config.SlotOdds[position]
	end
end

-- Coins for finding every Puff from an egg (shown in the Index).
Config.IndexRewards = {}
for _, egg in Config.Eggs do
	Config.IndexRewards[egg.id] = egg.price * 15
end

-- Upgrades sold in the Shop. Each level costs baseCost x growth^level.
Config.Upgrades = {
	{
		id = "Speed",
		name = "Speed",
		description = "Walk faster, and escape faster with snatched Puffs.",
		maxLevel = 15,
		baseCost = 100,
		growth = 2.1,
		perLevel = 2, -- extra walk speed per level
	},
	{
		id = "Bonk",
		name = "Bonk Power",
		description = "Your Bonk Bat knocks people farther.",
		maxLevel = 10,
		baseCost = 250,
		growth = 2.3,
		perLevel = 15, -- extra push per level
	},
}

function Config.GetUpgrade(id: string)
	for _, upgrade in Config.Upgrades do
		if upgrade.id == id then
			return upgrade
		end
	end
	return nil
end

function Config.UpgradeCost(upgrade, level: number): number
	return math.floor(upgrade.baseCost * upgrade.growth ^ level)
end

-- Puffs an egg can give, sorted from most to least likely.
function Config.EggPuffs(egg)
	local list = {}
	for id in egg.odds do
		table.insert(list, id)
	end
	table.sort(list, function(a, b)
		return egg.odds[a] > egg.odds[b]
	end)
	return list
end

function Config.GetEgg(id: string)
	for _, egg in Config.Eggs do
		if egg.id == id then
			return egg
		end
	end
	return nil
end

return Config
