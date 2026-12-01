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
Config.StarterPuff = "Fluff"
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

Config.RarityColors = {
	Common = Color3.fromRGB(220, 220, 220),
	Uncommon = Color3.fromRGB(120, 230, 120),
	Rare = Color3.fromRGB(90, 170, 255),
	Epic = Color3.fromRGB(190, 110, 255),
	Legendary = Color3.fromRGB(255, 170, 60),
	Mythic = Color3.fromRGB(255, 80, 120),
}

-- Every kind of Puff. income = coins per second.
Config.Puffs = {
	Fluff = {
		name = "Fluff Puff",
		rarity = "Common",
		income = 1,
		size = 3,
		color = Color3.fromRGB(250, 250, 255),
	},
	Sunny = {
		name = "Sunny Puff",
		rarity = "Uncommon",
		income = 4,
		size = 3.2,
		color = Color3.fromRGB(255, 220, 90),
	},
	Bubble = {
		name = "Bubble Puff",
		rarity = "Rare",
		income = 12,
		size = 3.4,
		color = Color3.fromRGB(255, 150, 210),
	},
	Storm = {
		name = "Storm Puff",
		rarity = "Epic",
		income = 35,
		size = 3.8,
		color = Color3.fromRGB(110, 90, 170),
		sparkle = Color3.fromRGB(180, 230, 255),
	},
	Rainbow = {
		name = "Rainbow Puff",
		rarity = "Legendary",
		income = 100,
		size = 4.2,
		color = Color3.fromRGB(120, 220, 255),
		sparkle = Color3.fromRGB(255, 120, 200),
	},
	Golden = {
		name = "Golden Puff",
		rarity = "Mythic",
		income = 300,
		size = 4.6,
		color = Color3.fromRGB(255, 200, 40),
		sparkle = Color3.fromRGB(255, 255, 150),
		material = Enum.Material.Neon,
	},

	-- Ember Clouds world
	Ash = {
		name = "Ash Puff",
		rarity = "Rare",
		income = 25,
		size = 3.4,
		color = Color3.fromRGB(90, 85, 90),
		sparkle = Color3.fromRGB(255, 140, 60),
	},
	Magma = {
		name = "Magma Puff",
		rarity = "Epic",
		income = 80,
		size = 3.8,
		color = Color3.fromRGB(230, 90, 30),
		sparkle = Color3.fromRGB(255, 200, 80),
	},
	Blaze = {
		name = "Blaze Puff",
		rarity = "Legendary",
		income = 250,
		size = 4.3,
		color = Color3.fromRGB(255, 150, 40),
		sparkle = Color3.fromRGB(255, 240, 120),
		material = Enum.Material.Neon,
	},
	Inferno = {
		name = "Inferno Puff",
		rarity = "Mythic",
		income = 900,
		size = 4.8,
		color = Color3.fromRGB(255, 60, 40),
		sparkle = Color3.fromRGB(255, 220, 90),
		material = Enum.Material.Neon,
	},

	-- Night only (Moon Egg)
	Moon = {
		name = "Moon Puff",
		rarity = "Epic",
		income = 60,
		size = 3.8,
		color = Color3.fromRGB(215, 225, 255),
		sparkle = Color3.fromRGB(200, 220, 255),
	},
	Comet = {
		name = "Comet Puff",
		rarity = "Legendary",
		income = 200,
		size = 4.2,
		color = Color3.fromRGB(80, 200, 255),
		sparkle = Color3.fromRGB(255, 255, 255),
		material = Enum.Material.Neon,
	},
	Nebula = {
		name = "Nebula Puff",
		rarity = "Mythic",
		income = 700,
		size = 4.7,
		color = Color3.fromRGB(150, 70, 230),
		sparkle = Color3.fromRGB(255, 150, 255),
		material = Enum.Material.Neon,
	},
}

-- Eggs you can hatch. odds are weights: bigger number = more likely.
Config.Eggs = {
	{
		id = "Cloud",
		name = "Cloud Egg",
		price = 50,
		color = Color3.fromRGB(235, 245, 255),
		odds = { Fluff = 70, Sunny = 25, Bubble = 5 },
	},
	{
		id = "Sky",
		name = "Sky Egg",
		price = 750,
		color = Color3.fromRGB(130, 200, 255),
		odds = { Sunny = 50, Bubble = 35, Storm = 12, Rainbow = 3 },
	},
	{
		id = "Star",
		name = "Star Egg",
		price = 8000,
		color = Color3.fromRGB(255, 215, 90),
		odds = { Bubble = 40, Storm = 40, Rainbow = 17, Golden = 3 },
	},
	{
		id = "Moon",
		name = "Moon Egg",
		price = 12000,
		color = Color3.fromRGB(220, 230, 255),
		odds = { Moon = 80, Comet = 18, Nebula = 2 },
		nightOnly = true, -- only at the middle hub, only at night
	},
	{
		id = "Ember",
		name = "Ember Egg",
		price = 30000,
		color = Color3.fromRGB(255, 110, 40),
		odds = { Ash = 60, Magma = 30, Blaze = 9, Inferno = 1 },
		zone = "Ember", -- only in the Ember Clouds world
	},
}

-- Worlds you unlock with coins. Their eggs are hatched there, the Puffs go to your island.
Config.Zones = {
	Ember = { name = "Ember Clouds", unlockCost = 25000 },
}

-- Day and night
Config.DaySeconds = 240
Config.NightSeconds = 120
Config.NightIncomeMultiplier = 2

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

-- Coins you get for finding every Puff from an egg (shown in the Index).
Config.IndexRewards = {
	Cloud = 500,
	Sky = 15000,
	Star = 250000,
	Moon = 400000,
	Ember = 1500000,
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
