-- Puffs: building their models, placing them on island pads, hatching eggs,
-- selling, and paying out coins every second.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Format = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Format"))
local PuffModel = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PuffModel"))

local PuffService = {}

local ctx
local placed = {} -- [Player] = { [slot] = Model } for Puffs sitting on a pad
local random = Random.new()
local hatchBusyUntil = {} -- [Player] = os.clock() time when the hatch animation is done

-- How long one hatch keeps you busy: the egg drops in and shakes before it
-- opens. The reveal after that can be skipped, so it isn't counted.
local HATCH_BUSY = 1.9
local HATCH_BUSY_BIG = 3.0 -- Legendary and up shake longer

local function findEntry(data, slot: number)
	for index, entry in data.puffs do
		if entry.slot == slot then
			return index, entry
		end
	end
	return nil, nil
end

local function rollFrom(odds)
	local total = 0
	for _, weight in odds do
		total += weight
	end
	local pick = random:NextNumber() * total
	local last = nil
	for id, weight in odds do
		last = id
		pick -= weight
		if pick <= 0 then
			return id
		end
	end
	return last
end

local function addLabel(parent: Instance, text: string, color: Color3, positionY: number)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 0.5)
	label.Position = UDim2.fromScale(0, positionY)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.2
	label.Text = text
	label.Parent = parent
end

function PuffService.CreateModel(id: string, size: string?, mutation: string?)
	local info = Config.Puffs[id]
	local model = PuffModel.Build(id)
	PuffModel.Decorate(model, size, mutation)
	local body = model.PrimaryPart
	local height = model:GetExtentsSize().Y
	local income = Config.PuffIncome(id, size, mutation)
	local mutationInfo = mutation and Config.Mutations[mutation]

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(190, 50)
	gui.StudsOffset = Vector3.new(0, height / 2 + 1.6, 0)
	gui.MaxDistance = 70
	gui.LightInfluence = 0
	gui.Parent = body
	addLabel(
		gui,
		Config.PuffName(id, size, mutation),
		if mutationInfo then mutationInfo.color else Config.RarityColors[info.rarity],
		0
	)
	addLabel(gui, "+" .. Format.Short(income) .. "/s  " .. info.rarity, Color3.fromRGB(255, 240, 150), 0.5)

	local snatch = Instance.new("ProximityPrompt")
	snatch.ActionText = "Snatch!"
	snatch.ObjectText = Config.PuffName(id, size, mutation)
	snatch.HoldDuration = 1
	snatch.KeyboardKeyCode = Enum.KeyCode.E
	snatch.MaxActivationDistance = 9
	snatch.RequiresLineOfSight = false
	snatch:SetAttribute("Kind", "Snatch")
	snatch:SetAttribute("Audience", "Others")
	snatch:SetAttribute("OwnerId", 0)
	snatch.Parent = body

	local sell = Instance.new("ProximityPrompt")
	sell.ActionText = "Sell (+" .. Format.Short(income * Config.SellMultiplier) .. ")"
	sell.ObjectText = Config.PuffName(id, size, mutation)
	sell.HoldDuration = 1
	sell.KeyboardKeyCode = Enum.KeyCode.F
	sell.GamepadKeyCode = Enum.KeyCode.ButtonY
	sell.MaxActivationDistance = 9
	sell.RequiresLineOfSight = false
	sell:SetAttribute("Kind", "Sell")
	sell:SetAttribute("Audience", "Owner")
	sell:SetAttribute("OwnerId", 0)
	sell.Parent = body

	return model
end

local function setPromptAttribute(model: Model, name: string, value: any)
	for _, child in model.PrimaryPart:GetChildren() do
		if child:IsA("ProximityPrompt") then
			child:SetAttribute(name, value)
		end
	end
end

-- Puts a Puff model on one of the player's pads.
function PuffService.Place(player: Player, slot: number, id: string, size: string?, mutation: string?)
	local island = ctx.World.GetIsland(player)
	local info = Config.Puffs[id]
	if not island or not info or not island.slots[slot] then
		return nil
	end

	local model = PuffService.CreateModel(id, size, mutation)
	model:PivotTo(island.slots[slot] * CFrame.new(0, model:GetExtentsSize().Y / 2 + 0.4, 0))
	model:SetAttribute("Slot", slot)
	setPromptAttribute(model, "OwnerId", player.UserId)
	setPromptAttribute(model, "Slot", slot)
	setPromptAttribute(model, "Locked", island.locked)
	model.Parent = island.puffFolder

	placed[player] = placed[player] or {}
	if placed[player][slot] then
		placed[player][slot]:Destroy()
	end
	placed[player][slot] = model
	return model
end

function PuffService.GetModel(player: Player, slot: number)
	local slots = placed[player]
	return slots and slots[slot]
end

-- Takes a Puff model off its pad (used when someone snatches it).
-- The Puff still belongs to the owner in their saved data until the thief gets home.
function PuffService.Detach(player: Player, slot: number)
	local model = PuffService.GetModel(player, slot)
	if model then
		placed[player][slot] = nil
	end
	return model
end

function PuffService.SetLocked(player: Player, locked: boolean)
	local slots = placed[player]
	if not slots then
		return
	end
	for _, model in slots do
		setPromptAttribute(model, "Locked", locked)
	end
end

-- How many Puffs the player's island holds (more with the Storage upgrade).
function PuffService.Capacity(player: Player): number
	local upgrade = Config.GetUpgrade("Storage")
	local level = ctx.Progress.Level(player, "Storage")
	return math.min(Config.BaseSlots + level * upgrade.perLevel, Config.MaxSlots)
end

-- Shows "7 / 12 Puffs" on the player's screen and the right pads on their island.
function PuffService.RefreshCapacity(player: Player)
	local data = ctx.Data.Get(player)
	if not data then
		return
	end
	local capacity = PuffService.Capacity(player)
	player:SetAttribute("Capacity", capacity)
	player:SetAttribute("PuffCount", #data.puffs)
	local island = ctx.World.GetIsland(player)
	if island then
		local upgrade = Config.GetUpgrade("Storage")
		local level = ctx.Progress.Level(player, "Storage")
		local cost = if level < upgrade.maxLevel then Config.UpgradeCost(upgrade, level) else nil
		ctx.World.SetCapacity(island, capacity, cost)
	end
end

function PuffService.FreeSlot(player: Player)
	local data = ctx.Data.Get(player)
	if not data then
		return nil
	end
	for slot = 1, PuffService.Capacity(player) do
		if not findEntry(data, slot) then
			return slot
		end
	end
	return nil
end

-- Rolls a size and maybe a mutation for a newly hatched Puff.
function PuffService.RollExtras(): (string, string?)
	local sizeOdds = {}
	for id, size in Config.Sizes do
		sizeOdds[id] = size.odds
	end
	local size = rollFrom(sizeOdds)
	local boost = if ctx.World.IsNight() then Config.NightMutationBoost else 1
	local pick = random:NextNumber() * 100
	for _, id in Config.MutationOrder do
		pick -= Config.Mutations[id].chance * boost
		if pick <= 0 then
			return size, id
		end
	end
	return size, nil
end

-- Gives the player a new Puff on their first free pad. Returns the slot, or nil if full.
function PuffService.AddPuff(player: Player, id: string, size: string?, mutation: string?)
	local data = ctx.Data.Get(player)
	local slot = PuffService.FreeSlot(player)
	if not data or not slot then
		return nil
	end
	table.insert(data.puffs, { slot = slot, id = id, size = size, mutation = mutation })
	PuffService.Place(player, slot, id, size, mutation)
	ctx.Progress.Discover(player, id)
	player:SetAttribute("PuffCount", #data.puffs)
	return slot
end

-- The saved size and mutation of the Puff on a pad.
function PuffService.GetEntry(player: Player, slot: number)
	local data = ctx.Data.Get(player)
	if not data then
		return nil
	end
	local _, entry = findEntry(data, slot)
	return entry
end

-- Removes a Puff from the player's saved data and destroys its model if it has one.
function PuffService.RemoveEntry(player: Player, slot: number)
	local data = ctx.Data.Get(player)
	if data then
		local index = findEntry(data, slot)
		if index then
			table.remove(data.puffs, index)
		end
		player:SetAttribute("PuffCount", #data.puffs)
	end
	local model = PuffService.Detach(player, slot)
	if model then
		model:Destroy()
	end
end

function PuffService.LoadPlayer(player: Player)
	local data = ctx.Data.Get(player)
	placed[player] = {}
	if not data then
		return
	end
	-- Keep only valid Puffs, one per pad.
	local clean = {}
	local used = {}
	for _, entry in data.puffs do
		local slot = entry.slot
		if
			type(slot) == "number"
			and slot >= 1
			and slot <= Config.MaxSlots
			and not used[slot]
			and Config.Puffs[entry.id]
		then
			used[slot] = true
			table.insert(clean, {
				slot = slot,
				id = entry.id,
				size = if Config.Sizes[entry.size] then entry.size else nil,
				mutation = if Config.Mutations[entry.mutation] then entry.mutation else nil,
			})
		end
	end
	data.puffs = clean
	for _, entry in clean do
		PuffService.Place(player, entry.slot, entry.id, entry.size, entry.mutation)
	end
	PuffService.RefreshCapacity(player)
end

function PuffService.UnloadPlayer(player: Player)
	hatchBusyUntil[player] = nil
	local slots = placed[player]
	if slots then
		for _, model in slots do
			model:Destroy()
		end
	end
	placed[player] = nil
end

function PuffService.Hatch(player: Player, eggId: string)
	local egg = Config.GetEgg(eggId)
	local data = ctx.Data.Get(player)
	if not egg or not data then
		return
	end
	if os.clock() < (hatchBusyUntil[player] or 0) then
		return -- still opening the last egg
	end
	if egg.nightOnly and not ctx.World.IsNight() then
		ctx.Notify(player, "The " .. egg.name .. " only works at night!", Color3.fromRGB(255, 120, 120))
		return
	end
	if egg.zone and not data.unlocked[egg.zone] then
		ctx.Notify(player, "Unlock " .. Config.Zones[egg.zone].name .. " first!", Color3.fromRGB(255, 120, 120))
		return
	end
	if data.coins < egg.price then
		ctx.Notify(
			player,
			"You need " .. Format.Short(egg.price - data.coins) .. " more coins for a " .. egg.name .. ".",
			Color3.fromRGB(255, 120, 120)
		)
		return
	end
	if not PuffService.FreeSlot(player) then
		ctx.Notify(player, "Your island is full! Sell a Puff or buy more Storage.", Color3.fromRGB(255, 120, 120))
		return
	end

	ctx.Data.AddCoins(player, -egg.price)
	local id = rollFrom(egg.odds)
	local size, mutation = PuffService.RollExtras()
	local isNew = not data.discovered[id]
	ctx.Progress.Discover(player, id, true) -- the hatch animation shows "NEW!" instead of a message
	PuffService.AddPuff(player, id, size, mutation)
	local info = Config.Puffs[id]
	local rank = table.find(Config.RarityOrder, info.rarity) or 1

	-- One egg at a time: no new hatch until this egg has opened on the player's screen.
	local busyUntil = os.clock() + (if rank >= 5 then HATCH_BUSY_BIG else HATCH_BUSY)
	hatchBusyUntil[player] = busyUntil
	player:SetAttribute("Hatching", true)
	task.delay(busyUntil - os.clock(), function()
		if hatchBusyUntil[player] == busyUntil then
			player:SetAttribute("Hatching", false)
		end
	end)

	-- The hatch animation plays on the player's screen.
	ctx.Remotes.Hatched:FireClient(player, egg.id, id, isNew, size, mutation)

	-- Tell everyone about the really rare ones.
	local special = rank >= 5 or mutation == "Rainbow" or mutation == "Void" or size == "Giant"
	if special then
		local mutationInfo = mutation and Config.Mutations[mutation]
		for _, other in game:GetService("Players"):GetPlayers() do
			ctx.Notify(
				other,
				player.DisplayName .. " hatched a " .. info.rarity .. " " .. Config.PuffName(id, size, mutation) .. "!",
				if mutationInfo then mutationInfo.color else Config.RarityColors[info.rarity]
			)
		end
	end
end

function PuffService.Sell(player: Player, slot: number)
	local model = PuffService.GetModel(player, slot)
	if not model then
		return
	end
	local id = model:GetAttribute("PuffId")
	local entry = PuffService.GetEntry(player, slot)
	if not Config.Puffs[id] or not entry then
		return
	end
	local price = Config.PuffIncome(id, entry.size, entry.mutation) * Config.SellMultiplier
	PuffService.RemoveEntry(player, slot)
	ctx.Data.AddCoins(player, price)
	ctx.Notify(
		player,
		"Sold " .. Config.PuffName(id, entry.size, entry.mutation) .. " for " .. Format.Short(price) .. " coins.",
		Color3.fromRGB(255, 230, 120)
	)
end

function PuffService.IncomePerSecond(player: Player)
	local total = 0
	local slots = placed[player]
	if slots then
		for _, model in slots do
			local mutation = model:GetAttribute("Mutation")
			total += Config.PuffIncome(model:GetAttribute("PuffId"), model:GetAttribute("Size"), mutation)
		end
	end
	return total
end

function PuffService.Init(context)
	ctx = context
	-- Pay every player for the Puffs on their pads, once per second.
	task.spawn(function()
		while true do
			task.wait(1)
			for player in placed do
				local income = PuffService.IncomePerSecond(player)
				if ctx.World.IsNight() then
					income *= Config.NightIncomeMultiplier
				end
				player:SetAttribute("Income", income)
				if income > 0 then
					ctx.Data.AddCoins(player, income)
				end
				local island = ctx.World.GetIsland(player)
				if island then
					island.sign.Text = player.DisplayName .. "'s Island  +" .. Format.Short(income) .. "/s"
				end
			end
		end
	end)
end

return PuffService
