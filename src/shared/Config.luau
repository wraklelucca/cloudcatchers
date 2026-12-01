-- Cloud Snatchers game settings.
-- Change the numbers here to tune the game. No other file needs to change.

local Config = {}

-- World
Config.MaxIslands = 12 -- set the server's max players to this too
Config.BaseSlots = 8 -- Puffs each island holds at the start
Config.MaxSlots = 20 -- Puffs an island holds with every Storage upgrade
Config.SkyHeight = 150 -- how high the islands float
Config.HubRadius = 48 -- size of the middle island (the Golden Puff arena)
Config.IslandRadius = 40 -- size of each player island

-- Map layout: a long Cloud Avenue runs east to west through the hub. The
-- islands line both sides of it (3 + 3 on each side of the hub), each one
-- a few steps from the road. The worlds fan out from both ends.
Config.AvenueWidth = 40
Config.IslandSpacing = 95 -- distance between neighbouring islands along the avenue
Config.IslandFirstX = 72 -- distance from the hub to the closest islands
Config.IslandRowOffset = 68 -- distance from the avenue's middle line to the island centres
Config.AvenueEnd = 340 -- where the avenue ends in a plaza with three portals
Config.ZoneDistance = 185 -- distance from an end plaza to each of its worlds
Config.GateDistance = 70 -- where each world's portal stands on its bridge
Config.TeleportCooldown = 3

-- Economy
Config.StartingCoins = 50
Config.SellMultiplier = 30 -- a Puff sells for (income per second x this)
-- How many seconds a common Puff takes to pay back its egg. Later eggs take
-- a bit longer, so each new egg is a goal and not instant.
Config.PaybackSeconds = 60
Config.PaybackGrowth = 1.45 -- per egg tier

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

Config.RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine", "Celestial" }
Config.RarityColors = {
	Common = Color3.fromRGB(220, 220, 220),
	Uncommon = Color3.fromRGB(120, 230, 120),
	Rare = Color3.fromRGB(90, 170, 255),
	Epic = Color3.fromRGB(190, 110, 255),
	Legendary = Color3.fromRGB(255, 170, 60),
	Mythic = Color3.fromRGB(255, 80, 120),
	Secret = Color3.fromRGB(40, 255, 220),
	Divine = Color3.fromRGB(255, 236, 140),
	Celestial = Color3.fromRGB(255, 120, 255),
}

-- Movement
Config.SprintMultiplier = 1.6 -- hold Shift (or the Run button) to run

-- Day and night
Config.DaySeconds = 240
Config.NightSeconds = 120
Config.NightIncomeMultiplier = 2

-- Worlds you unlock with coins. Their eggs are hatched there; the Puffs go to your island.
-- side = which end of the avenue (1 = east, -1 = west), fan = left, middle or right portal there.
Config.Zones = {
	Ember = { name = "Ember Clouds", unlockCost = 25000, side = 1, fan = -1, theme = "Ember" },
	Frost = { name = "Frost Clouds", unlockCost = 600000, side = 1, fan = 0, theme = "Frost" },
	Candy = { name = "Candy Clouds", unlockCost = 15000000, side = 1, fan = 1, theme = "Candy" },
	Cosmic = { name = "Cosmic Clouds", unlockCost = 400000000, side = -1, fan = -1, theme = "Cosmic" },
	Storm = { name = "Storm Clouds", unlockCost = 12000000000, side = -1, fan = 0, theme = "Storm" },
	Rainbow = { name = "Rainbow Clouds", unlockCost = 500000000000, side = -1, fan = 1, theme = "Rainbow" },
}

--[[
	Eggs and the Puffs inside them.
	Each egg has 5 Puffs, from most to least common. Their rarity, coins per
	second and size are worked out automatically from the egg's price and
	tier, so adding a Puff only needs a name, colours and traits.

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
	-- Storm Clouds
	{
		id = "Storm",
		name = "Storm Egg",
		price = 30000000000,
		tier = 9,
		zone = "Storm",
		color = Color3.fromRGB(90, 110, 170),
		puffs = {
			{ "Drizzle", "Drizzle Puff", Color3.fromRGB(150, 170, 200), Color3.fromRGB(90, 160, 255), { "antenna" } },
			{
				"Gust",
				"Gust Puff",
				Color3.fromRGB(200, 220, 235),
				Color3.fromRGB(120, 255, 220),
				{ "wings", "tail" },
			},
			{
				"Thunderhorn",
				"Thunderhorn Puff",
				Color3.fromRGB(70, 80, 120),
				Color3.fromRGB(255, 240, 80),
				{ "horns", "spots" },
			},
			{
				"Cyclone",
				"Cyclone Puff",
				Color3.fromRGB(120, 140, 190),
				Color3.fromRGB(200, 255, 255),
				{ "wings", "stars", "shades" },
			},
			{
				"Stormking",
				"Storm King Puff",
				Color3.fromRGB(40, 40, 70),
				Color3.fromRGB(255, 230, 60),
				{ "crown", "horns", "stars", "gem" },
			},
		},
	},
	{
		id = "Thunder",
		name = "Thunder Egg",
		price = 220000000000,
		tier = 9,
		zone = "Storm",
		color = Color3.fromRGB(255, 225, 70),
		puffs = {
			{
				"Spark",
				"Spark Puff",
				Color3.fromRGB(255, 245, 170),
				Color3.fromRGB(255, 200, 40),
				{ "antenna", "spots" },
			},
			{
				"Voltcat",
				"Volt Cat Puff",
				Color3.fromRGB(255, 220, 60),
				Color3.fromRGB(60, 60, 90),
				{ "catEars", "tail", "stars" },
			},
			{
				"Raincloud",
				"Raincloud Puff",
				Color3.fromRGB(110, 120, 150),
				Color3.fromRGB(120, 200, 255),
				{ "frost", "bow" },
			},
			{
				"Tempest",
				"Tempest Puff",
				Color3.fromRGB(60, 50, 110),
				Color3.fromRGB(160, 120, 255),
				{ "wings", "horns", "gem" },
			},
			{
				"Zeus",
				"Zeus Puff",
				Color3.fromRGB(255, 255, 255),
				Color3.fromRGB(255, 220, 40),
				{ "halo", "wings", "crown", "stars" },
			},
		},
	},
	-- Rainbow Clouds
	{
		id = "Prism",
		name = "Prism Egg",
		price = 1500000000000,
		tier = 10,
		zone = "Rainbow",
		color = Color3.fromRGB(140, 255, 200),
		puffs = {
			{ "Glimmer", "Glimmer Puff", Color3.fromRGB(220, 255, 240), Color3.fromRGB(120, 255, 200), { "stars" } },
			{
				"Prismbun",
				"Prism Bunny Puff",
				Color3.fromRGB(200, 230, 255),
				Color3.fromRGB(255, 140, 220),
				{ "ears", "gem" },
			},
			{
				"Spectra",
				"Spectra Puff",
				Color3.fromRGB(255, 200, 120),
				Color3.fromRGB(120, 200, 255),
				{ "wings", "spots", "shades" },
			},
			{
				"Arcus",
				"Arcus Puff",
				Color3.fromRGB(255, 130, 130),
				Color3.fromRGB(130, 255, 160),
				{ "halo", "tail", "gem" },
			},
			{
				"Rainbowlord",
				"Rainbow Lord Puff",
				Color3.fromRGB(255, 255, 255),
				Color3.fromRGB(255, 120, 255),
				{ "crown", "wings", "halo", "stars" },
			},
		},
	},
	{
		id = "Rainbow",
		name = "Rainbow Egg",
		price = 12000000000000,
		tier = 10,
		zone = "Rainbow",
		color = Color3.fromRGB(255, 120, 200),
		puffs = {
			{ "Sherbet", "Sherbet Puff", Color3.fromRGB(255, 200, 170), Color3.fromRGB(255, 120, 160), { "bow" } },
			{
				"Unipuff",
				"Unipuff",
				Color3.fromRGB(255, 240, 255),
				Color3.fromRGB(255, 160, 230),
				{ "antenna", "tail", "wings" },
			},
			{
				"Kaleido",
				"Kaleido Puff",
				Color3.fromRGB(150, 120, 255),
				Color3.fromRGB(255, 240, 120),
				{ "catEars", "gem", "stars" },
			},
			{
				"Aurorawing",
				"Aurora Wing Puff",
				Color3.fromRGB(120, 255, 220),
				Color3.fromRGB(200, 120, 255),
				{ "wings", "halo", "frost" },
			},
			{
				"Omnipuff",
				"Omni Puff",
				Color3.fromRGB(255, 255, 255),
				Color3.fromRGB(120, 255, 255),
				{ "crown", "halo", "wings", "stars", "gem" },
			},
		},
	},
}

-- How likely each of an egg's 5 Puffs is, and how much better each one earns.
Config.SlotOdds = { 58, 28, 10.5, 3.2, 0.3 }
Config.SlotIncome = { 1, 3, 10, 40, 200 }

Config.StarterPuff = "Fluff"

-- Rounds a coin amount to a tidy number (2 significant digits, at least 1).
function Config.Nice(n: number): number
	if n < 10 then
		return math.max(1, math.floor(n + 0.5))
	end
	local digits = math.floor(math.log10(n)) - 1
	local unit = 10 ^ digits
	return math.floor(n / unit + 0.5) * unit
end

-- Every hatched Puff also rolls a size. Bigger Puffs earn more coins.
Config.SizeOrder = { "Tiny", "Normal", "Big", "Huge", "Giant" }
Config.Sizes = {
	Tiny = { name = "Tiny", odds = 18, scale = 0.75, multiplier = 0.6, color = Color3.fromRGB(200, 220, 255) },
	Normal = { name = "", odds = 56, scale = 1, multiplier = 1, color = Color3.fromRGB(255, 255, 255) },
	Big = { name = "Big", odds = 18, scale = 1.2, multiplier = 2, color = Color3.fromRGB(140, 230, 140) },
	Huge = { name = "Huge", odds = 6.5, scale = 1.4, multiplier = 4, color = Color3.fromRGB(255, 180, 70) },
	Giant = { name = "Giant", odds = 1.5, scale = 1.65, multiplier = 10, color = Color3.fromRGB(255, 90, 90) },
}

-- Mutations: a rare special version of a Puff with its own look and a big
-- coin boost. They are twice as likely at night.
Config.MutationOrder = { "Golden", "Diamond", "Rainbow", "Void" }
Config.Mutations = {
	Golden = { name = "Golden", chance = 4, multiplier = 3, color = Color3.fromRGB(255, 200, 40) },
	Diamond = { name = "Diamond", chance = 1.5, multiplier = 6, color = Color3.fromRGB(150, 235, 255) },
	Rainbow = { name = "Rainbow", chance = 0.6, multiplier = 10, color = Color3.fromRGB(255, 120, 220) },
	Void = { name = "Void", chance = 0.2, multiplier = 25, color = Color3.fromRGB(150, 60, 255) },
}
Config.NightMutationBoost = 2

-- Coins per second for one Puff, counting its size and mutation.
function Config.PuffIncome(id: string, size: string?, mutation: string?): number
	local info = Config.Puffs[id]
	if not info then
		return 0
	end
	local sizeInfo = Config.Sizes[size or "Normal"] or Config.Sizes.Normal
	local mutationInfo = mutation and Config.Mutations[mutation]
	return info.income * sizeInfo.multiplier * (if mutationInfo then mutationInfo.multiplier else 1)
end

-- "Huge Golden Kitty Puff"
function Config.PuffName(id: string, size: string?, mutation: string?): string
	local info = Config.Puffs[id]
	local parts = {}
	local sizeInfo = Config.Sizes[size or "Normal"]
	if sizeInfo and sizeInfo.name ~= "" then
		table.insert(parts, sizeInfo.name)
	end
	if mutation and Config.Mutations[mutation] then
		table.insert(parts, Config.Mutations[mutation].name)
	end
	table.insert(parts, if info then info.name else id)
	return table.concat(parts, " ")
end

-- Build Config.Puffs and each egg's odds from the tables above.
Config.Puffs = {}
for _, egg in Config.Eggs do
	egg.odds = {}
	local firstRarity = math.clamp(egg.tier - 2, 1, 5) -- later eggs start at better rarities
	-- A common Puff from this egg pays the egg back in PaybackSeconds (more for later eggs)
	egg.baseIncome = Config.Nice(egg.price / (Config.PaybackSeconds * Config.PaybackGrowth ^ (egg.tier - 1)))
	for position, entry in egg.puffs do
		local id, name, color, accent, traits = entry[1], entry[2], entry[3], entry[4], entry[5]
		local rarity = Config.RarityOrder[math.min(firstRarity + position - 1, #Config.RarityOrder)]
		Config.Puffs[id] = {
			id = id,
			name = name,
			rarity = rarity,
			income = Config.Nice(egg.baseIncome * Config.SlotIncome[position]),
			size = 2.7 + (position - 1) * 0.3 + (egg.tier - 1) * 0.08,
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
-- The Golden Puff from the event in the middle (not in any egg, never saved)
Config.Puffs.GoldenPuff = {
	id = "GoldenPuff",
	name = "Golden Puff",
	rarity = "Divine",
	income = 0,
	size = 6,
	color = Color3.fromRGB(255, 200, 40),
	accent = Color3.fromRGB(255, 255, 255),
	traits = { "crown", "wings", "halo", "stars" },
	glow = true,
}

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
	{
		id = "Storage",
		name = "Storage",
		description = "One more pad on your island for another Puff.",
		maxLevel = 12, -- BaseSlots + 12 = MaxSlots
		baseCost = 400,
		growth = 3.6,
		perLevel = 1,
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

-- Where an island sits. The first ones handed out are the closest to the hub.
-- Islands on the north side face south toward the avenue and the other way round.
function Config.IslandLayout(index: number)
	local ring = (index - 1) // 4 -- 0, 1, 2: how far along the avenue
	local corner = ({ { 1, -1 }, { -1, 1 }, { -1, -1 }, { 1, 1 } })[(index - 1) % 4 + 1]
	local x = corner[1] * (Config.IslandFirstX + ring * Config.IslandSpacing)
	local z = corner[2] * Config.IslandRowOffset
	local center = Vector3.new(x, Config.SkyHeight, z)
	return {
		center = center,
		row = corner[2],
		-- front (local -Z) faces the avenue
		cframe = CFrame.lookAt(center, Vector3.new(x, Config.SkyHeight, 0)),
	}
end

-- Where a world sits: its end plaza, the direction away from the plaza,
-- the portal on its bridge and the world's centre.
function Config.ZoneLayout(zoneId: string)
	local zone = Config.Zones[zoneId]
	local plaza = Vector3.new(zone.side * Config.AvenueEnd, Config.SkyHeight, 0)
	local angle = zone.fan * math.rad(38)
	local outward = Vector3.new(zone.side * math.cos(angle), 0, math.sin(angle))
	return {
		plaza = plaza,
		outward = outward,
		gate = plaza + outward * Config.GateDistance,
		center = plaza + outward * Config.ZoneDistance,
	}
end

function Config.GetEgg(id: string)
	for _, egg in Config.Eggs do
		if egg.id == id then
			return egg
		end
	end
	return nil
end

-- The Golden Puff: lands in the middle of the map now and then. Grab it and
-- carry it to your island while everyone tries to bonk it off you.
Config.Golden = {
	FirstDelay = 60, -- seconds after the server starts
	Interval = 180, -- seconds between Golden Puffs
	Warning = 15, -- countdown before it lands
	Lifetime = 120, -- it floats away if nobody brings it home in time
	GrabTime = 1.2, -- hold E this long to grab it
	CarrySpeedFactor = 0.8,
	-- What you win: a random Puff of one of these rarities
	RewardOdds = { Legendary = 55, Mythic = 27, Secret = 12, Divine = 5, Celestial = 1 },
}

return Config
