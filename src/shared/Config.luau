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
Config.CarryWalkSpeed = 11 -- thieves are slower while carrying a Puff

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
}

function Config.GetEgg(id: string)
	for _, egg in Config.Eggs do
		if egg.id == id then
			return egg
		end
	end
	return nil
end

return Config
