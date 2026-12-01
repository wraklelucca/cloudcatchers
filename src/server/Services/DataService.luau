-- Loads and saves each player's coins and Puffs.
-- In Roblox Studio, saving only works after you publish the game and turn on
-- "Enable Studio Access to API Services" in Game Settings > Security.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local DataService = {}

local profiles = {} -- [Player] = data table
local canSave = {} -- [Player] = true only if loading worked, so we never overwrite good data with defaults
local store = nil

local function defaultData()
	return {
		version = 1,
		coins = Config.StartingCoins,
		steals = 0,
		puffs = { { slot = 1, id = Config.StarterPuff } },
		upgrades = {}, -- [upgradeId] = level
		discovered = {}, -- [puffId] = true
		claimed = {}, -- [eggId] = true once the Index reward was collected
		unlocked = {}, -- [zoneId] = true once the world is unlocked
	}
end

local function keyFor(player: Player)
	return "player_" .. player.UserId
end

-- Try something up to 3 times, waiting a bit longer each time.
local function withRetries(label: string, fn)
	for attempt = 1, 3 do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		warn(string.format("[Data] %s failed (try %d): %s", label, attempt, tostring(result)))
		if attempt < 3 then
			task.wait(attempt)
		end
	end
	return false, nil
end

function DataService.Init(_ctx)
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.DataStoreName)
	end)
	if ok then
		store = result
	else
		warn("[Data] DataStores are not available, progress will not save: " .. tostring(result))
	end
end

-- Returns the player's data and whether it will be saved.
function DataService.Load(player: Player)
	local data = nil
	local loaded = false

	if store then
		local ok, saved = withRetries("Load " .. player.Name, function()
			return store:GetAsync(keyFor(player))
		end)
		if ok then
			loaded = true
			if type(saved) == "table" then
				data = saved
			end
		end
	end

	data = data or defaultData()

	-- Fill in anything missing (for example after adding new fields in an update).
	for key, value in defaultData() do
		if data[key] == nil then
			data[key] = value
		end
	end
	for _, key in { "puffs", "upgrades", "discovered", "claimed", "unlocked" } do
		if type(data[key]) ~= "table" then
			data[key] = {}
		end
	end

	profiles[player] = data
	canSave[player] = loaded
	return data, loaded
end

function DataService.Get(player: Player)
	return profiles[player]
end

function DataService.Save(player: Player)
	local data = profiles[player]
	if not data or not store or not canSave[player] then
		return
	end
	withRetries("Save " .. player.Name, function()
		store:SetAsync(keyFor(player), data)
	end)
end

function DataService.Release(player: Player)
	profiles[player] = nil
	canSave[player] = nil
end

local function setStat(player: Player, statName: string, value: number)
	local leaderstats = player:FindFirstChild("leaderstats")
	local stat = leaderstats and leaderstats:FindFirstChild(statName)
	if stat then
		stat.Value = value
	end
end

function DataService.AddCoins(player: Player, amount: number)
	local data = profiles[player]
	if not data then
		return
	end
	data.coins = math.max(0, math.floor(data.coins + amount))
	setStat(player, "Coins", data.coins)
end

function DataService.AddSteal(player: Player)
	local data = profiles[player]
	if not data then
		return
	end
	data.steals += 1
	setStat(player, "Steals", data.steals)
end

function DataService.CreateLeaderstats(player: Player)
	local data = profiles[player]
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"

	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Value = data and data.coins or 0
	coins.Parent = leaderstats

	local steals = Instance.new("IntValue")
	steals.Name = "Steals"
	steals.Value = data and data.steals or 0
	steals.Parent = leaderstats

	leaderstats.Parent = player
end

function DataService.StartAutosave()
	task.spawn(function()
		while true do
			task.wait(Config.AutosaveSeconds)
			for _, player in Players:GetPlayers() do
				task.spawn(DataService.Save, player)
			end
		end
	end)
end

-- Called when the server shuts down: save everyone at the same time.
function DataService.SaveAll()
	local pending = 0
	for _, player in Players:GetPlayers() do
		pending += 1
		task.spawn(function()
			DataService.Save(player)
			pending -= 1
		end)
	end
	local started = os.clock()
	while pending > 0 and os.clock() - started < 25 do
		task.wait(0.1)
	end
end

return DataService
