-- Puffs: building their models, placing them on island pads, hatching eggs,
-- selling, and paying out coins every second.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Format = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Format"))

local PuffService = {}

local ctx
local placed = {} -- [Player] = { [slot] = Model } for Puffs sitting on a pad
local random = Random.new()

local function findEntry(data, slot: number)
	for index, entry in data.puffs do
		if entry.slot == slot then
			return index, entry
		end
	end
	return nil, nil
end

local function weldTo(base: BasePart, part: BasePart)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = base
	weld.Part1 = part
	weld.Parent = part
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

function PuffService.CreateModel(id: string)
	local info = Config.Puffs[id]
	local size = info.size
	local material = info.material or Enum.Material.SmoothPlastic

	local model = Instance.new("Model")
	model.Name = info.name
	model:SetAttribute("PuffId", id)

	local body = Instance.new("Part")
	body.Name = "Body"
	body.Shape = Enum.PartType.Ball
	body.Size = Vector3.one * size
	body.Color = info.color
	body.Material = material
	body.Anchored = true
	body.CanCollide = false
	body.Massless = true
	body.TopSurface = Enum.SurfaceType.Smooth
	body.BottomSurface = Enum.SurfaceType.Smooth
	body.Parent = model
	model.PrimaryPart = body

	local function addBall(name: string, ballSize: number, color: Color3, offset: CFrame, ballMaterial: Enum.Material?)
		local part = Instance.new("Part")
		part.Name = name
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.one * ballSize
		part.Color = color
		part.Material = ballMaterial or Enum.Material.SmoothPlastic
		part.Anchored = false
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		part.CFrame = body.CFrame * offset
		weldTo(body, part)
		part.Parent = model
	end

	-- Fluffy cloud sides
	addBall("FluffLeft", size * 0.7, info.color, CFrame.new(-size * 0.45, -size * 0.15, 0.1), material)
	addBall("FluffRight", size * 0.7, info.color, CFrame.new(size * 0.45, -size * 0.15, 0.1), material)
	-- Face (the front is local -Z)
	local black = Color3.fromRGB(25, 25, 35)
	local pink = Color3.fromRGB(255, 150, 170)
	addBall("EyeLeft", size * 0.18, black, CFrame.new(-size * 0.17, size * 0.1, -size * 0.45))
	addBall("EyeRight", size * 0.18, black, CFrame.new(size * 0.17, size * 0.1, -size * 0.45))
	addBall("CheekLeft", size * 0.14, pink, CFrame.new(-size * 0.3, -size * 0.07, -size * 0.4))
	addBall("CheekRight", size * 0.14, pink, CFrame.new(size * 0.3, -size * 0.07, -size * 0.4))

	if info.sparkle then
		local sparkles = Instance.new("ParticleEmitter")
		sparkles.Color = ColorSequence.new(info.sparkle)
		sparkles.LightEmission = 1
		sparkles.Rate = 8
		sparkles.Lifetime = NumberRange.new(0.8, 1.4)
		sparkles.Speed = NumberRange.new(1, 3)
		sparkles.SpreadAngle = Vector2.new(180, 180)
		sparkles.Size = NumberSequence.new(0.35, 0)
		sparkles.Parent = body
	end

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(170, 46)
	gui.StudsOffset = Vector3.new(0, size / 2 + 1.6, 0)
	gui.MaxDistance = 70
	gui.LightInfluence = 0
	gui.Parent = body
	addLabel(gui, info.name, Config.RarityColors[info.rarity], 0)
	addLabel(gui, "+" .. Format.Short(info.income) .. "/s  " .. info.rarity, Color3.fromRGB(255, 240, 150), 0.5)

	local snatch = Instance.new("ProximityPrompt")
	snatch.ActionText = "Snatch!"
	snatch.ObjectText = info.name
	snatch.HoldDuration = 1
	snatch.KeyboardKeyCode = Enum.KeyCode.E
	snatch.MaxActivationDistance = 9
	snatch.RequiresLineOfSight = false
	snatch:SetAttribute("Kind", "Snatch")
	snatch:SetAttribute("Audience", "Others")
	snatch:SetAttribute("OwnerId", 0)
	snatch.Parent = body

	local sell = Instance.new("ProximityPrompt")
	sell.ActionText = "Sell (+" .. Format.Short(info.income * Config.SellMultiplier) .. ")"
	sell.ObjectText = info.name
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
function PuffService.Place(player: Player, slot: number, id: string)
	local island = ctx.World.GetIsland(player)
	local info = Config.Puffs[id]
	if not island or not info or not island.slots[slot] then
		return nil
	end

	local model = PuffService.CreateModel(id)
	model:PivotTo(island.slots[slot] * CFrame.new(0, info.size / 2 + 0.4, 0))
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

function PuffService.FreeSlot(player: Player)
	local data = ctx.Data.Get(player)
	if not data then
		return nil
	end
	for slot = 1, Config.SlotsPerIsland do
		if not findEntry(data, slot) then
			return slot
		end
	end
	return nil
end

-- Gives the player a new Puff on their first free pad. Returns the slot, or nil if full.
function PuffService.AddPuff(player: Player, id: string)
	local data = ctx.Data.Get(player)
	local slot = PuffService.FreeSlot(player)
	if not data or not slot then
		return nil
	end
	table.insert(data.puffs, { slot = slot, id = id })
	PuffService.Place(player, slot, id)
	ctx.Progress.Discover(player, id)
	return slot
end

-- Removes a Puff from the player's saved data and destroys its model if it has one.
function PuffService.RemoveEntry(player: Player, slot: number)
	local data = ctx.Data.Get(player)
	if data then
		local index = findEntry(data, slot)
		if index then
			table.remove(data.puffs, index)
		end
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
			and slot <= Config.SlotsPerIsland
			and not used[slot]
			and Config.Puffs[entry.id]
		then
			used[slot] = true
			table.insert(clean, { slot = slot, id = entry.id })
		end
	end
	data.puffs = clean
	for _, entry in clean do
		PuffService.Place(player, entry.slot, entry.id)
	end
end

function PuffService.UnloadPlayer(player: Player)
	local slots = placed[player]
	if slots then
		for _, model in slots do
			model:Destroy()
		end
	end
	placed[player] = nil
end

local function rollPuff(odds)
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

function PuffService.Hatch(player: Player, eggId: string)
	local egg = Config.GetEgg(eggId)
	local data = ctx.Data.Get(player)
	if not egg or not data then
		return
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
		ctx.Notify(player, "Your island is full! Sell a Puff to make room.", Color3.fromRGB(255, 120, 120))
		return
	end

	ctx.Data.AddCoins(player, -egg.price)
	local id = rollPuff(egg.odds)
	PuffService.AddPuff(player, id)
	local info = Config.Puffs[id]
	ctx.Notify(player, "You hatched a " .. info.name .. " (" .. info.rarity .. ")!", Config.RarityColors[info.rarity])
end

function PuffService.Sell(player: Player, slot: number)
	local model = PuffService.GetModel(player, slot)
	if not model then
		return
	end
	local info = Config.Puffs[model:GetAttribute("PuffId")]
	if not info then
		return
	end
	local price = info.income * Config.SellMultiplier
	PuffService.RemoveEntry(player, slot)
	ctx.Data.AddCoins(player, price)
	ctx.Notify(
		player,
		"Sold " .. info.name .. " for " .. Format.Short(price) .. " coins.",
		Color3.fromRGB(255, 230, 120)
	)
end

function PuffService.IncomePerSecond(player: Player)
	local total = 0
	local slots = placed[player]
	if slots then
		for _, model in slots do
			local info = Config.Puffs[model:GetAttribute("PuffId")]
			if info then
				total += info.income
			end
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
