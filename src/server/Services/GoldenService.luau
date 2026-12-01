-- The Golden Puff event. Every few minutes a Golden Puff falls into the
-- middle of the map. Grab it (hold E), carry it to your own island, and win
-- a random rare Puff. Everyone else can bonk you to make you drop it.
--
-- Workspace attributes tell every screen what is going on:
--   GoldenState   "Waiting" | "Incoming" | "Ground" | "Carried"
--   GoldenAt      server time of the next landing (Waiting / Incoming)
--   GoldenCarrier display name of whoever has it (Carried)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local PuffModel = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PuffModel"))

local GoldenService = {}

local GOLD = Color3.fromRGB(255, 205, 60)
local RED = Color3.fromRGB(255, 110, 110)

local ctx
local folder: Folder
local current = nil -- { model, prompt, state, carrier, expiresAt, grabReadyAt }

-- Screens decide what prompts to show, so "Open" tells them too.
local function setOpen(prompt: ProximityPrompt, open: boolean)
	prompt:SetAttribute("Open", open)
	prompt.Enabled = open
end

local function now()
	return Workspace:GetServerTimeNow()
end

local function hubCenter()
	return Vector3.new(0, Config.SkyHeight + 2 + Config.Puffs.GoldenPuff.size / 2, 0)
end

local function getAlive(player: Player)
	local character = player.Character
	if not character then
		return nil, nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then
		return nil, nil, nil
	end
	return character, humanoid, root
end

local function notifyAll(text: string, color: Color3?)
	for _, player in Players:GetPlayers() do
		ctx.Notify(player, text, color)
	end
end

local function setState(state: string)
	Workspace:SetAttribute("GoldenState", state)
	if current then
		current.state = state
		current.model:SetAttribute("State", state)
	end
end

function GoldenService.IsCarrying(player: Player)
	return current ~= nil and current.carrier == player
end

-- Builds the Golden Puff with a pillar of light so everyone can find it.
local function buildModel()
	local model = PuffModel.Build("GoldenPuff")
	model.Name = "GoldenPuff"
	local body = model.PrimaryPart
	local aura = body:FindFirstChild("Aura")
	if aura then
		aura:Destroy() -- the pillar of light is enough glow
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part:GetAttribute("Main") then
			part.Material = Enum.Material.Foil
		end
	end

	local bottom = Instance.new("Attachment")
	bottom.Parent = body
	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0, 250, 0)
	top.Parent = body
	local beam = Instance.new("Beam")
	beam.Name = "Pillar"
	beam.Attachment0 = bottom
	beam.Attachment1 = top
	beam.Color = ColorSequence.new(GOLD)
	beam.LightEmission = 1
	beam.Transparency = NumberSequence.new(0.2, 1)
	beam.Width0 = 4
	beam.Width1 = 8
	beam.FaceCamera = true
	beam.Parent = body

	local gui = Instance.new("BillboardGui")
	gui.Name = "Tag"
	gui.Size = UDim2.fromOffset(240, 50)
	gui.StudsOffset = Vector3.new(0, Config.Puffs.GoldenPuff.size + 1.5, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 600
	gui.LightInfluence = 0
	gui.Parent = body
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.LuckiestGuy
	label.TextScaled = true
	label.Text = "★ GOLDEN PUFF ★"
	label.TextColor3 = GOLD
	label.TextStrokeTransparency = 0
	label.Parent = gui

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Grab!"
	prompt.ObjectText = "Golden Puff"
	prompt.HoldDuration = Config.Golden.GrabTime
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Kind", "Grab")
	prompt:SetAttribute("Audience", "Everyone")
	prompt.Parent = body
	return model, prompt
end

-- Puts the Golden Puff down at a spot, or back in the middle if there's no
-- ground under that spot.
local function placeOnGround(position: Vector3)
	local model = current.model
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { model, folder }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(position + Vector3.new(0, 4, 0), Vector3.new(0, -40, 0), params)
	local size = Config.Puffs.GoldenPuff.size
	local target = if hit then hit.Position + Vector3.new(0, size / 2 + 0.5, 0) else hubCenter()

	for _, child in model.PrimaryPart:GetChildren() do
		if child:IsA("Weld") then
			child:Destroy()
		end
	end
	model.PrimaryPart.Anchored = true
	model:PivotTo(CFrame.new(target))
	model.Parent = folder
	current.carrier = nil
	current.grabReadyAt = os.clock() + 0.8
	current.expiresAt = math.max(current.expiresAt, now() + 25)
	setOpen(current.prompt, true)
	Workspace:SetAttribute("GoldenCarrier", nil)
	setState("Ground")
	ctx.Remotes.Fx:FireAllClients("Burst", target, GOLD, size * 1.5)
end

local function removeHighlight(player: Player)
	local character = player.Character
	local highlight = character and character:FindFirstChild("GoldenGlow")
	if highlight then
		highlight:Destroy()
	end
	player:SetAttribute("CarryingGolden", nil)
end

local function drop(reason: string?)
	local carrier = current and current.carrier
	if not carrier then
		return
	end
	local _, _, root = getAlive(carrier)
	local position = if root then root.Position else hubCenter()
	removeHighlight(carrier)
	placeOnGround(position)
	ctx.Progress.ApplySpeed(carrier)
	if carrier.Parent == Players then
		ctx.Notify(carrier, reason or "You dropped the Golden Puff!", RED)
	end
	notifyAll("The Golden Puff is loose! Grab it!", GOLD)
end

function GoldenService.TryGrab(player: Player)
	if not current or current.state ~= "Ground" or os.clock() < current.grabReadyAt then
		return
	end
	local character, _, root = getAlive(player)
	local head = character and character:FindFirstChild("Head")
	if not head then
		return
	end
	if not ctx.World.GetIsland(player) then
		ctx.Notify(player, "You need your own island to bring it home to!", RED)
		return
	end
	if ctx.Steal.IsCarrying(player) then
		ctx.Notify(player, "Your hands are full!", RED)
		return
	end
	if (current.model:GetPivot().Position - root.Position).Magnitude > 16 then
		return
	end

	local model = current.model
	local size = Config.Puffs.GoldenPuff.size
	local offset = CFrame.new(0, size / 2 + 1.5, 0)
	model:PivotTo(head.CFrame * offset)
	local weld = Instance.new("Weld")
	weld.Part0 = head
	weld.Part1 = model.PrimaryPart
	weld.C0 = offset
	weld.Parent = model.PrimaryPart
	model.PrimaryPart.Anchored = false
	setOpen(current.prompt, false)
	current.carrier = player

	local highlight = Instance.new("Highlight")
	highlight.Name = "GoldenGlow"
	highlight.FillColor = GOLD
	highlight.FillTransparency = 0.7
	highlight.OutlineColor = Color3.fromRGB(255, 255, 200)
	highlight.Parent = character
	player:SetAttribute("CarryingGolden", true)
	Workspace:SetAttribute("GoldenCarrier", player.DisplayName)
	setState("Carried")
	ctx.Progress.ApplySpeed(player)
	ctx.Remotes.Fx:FireAllClients("Burst", root.Position, GOLD, 8)

	ctx.Notify(player, "You have the Golden Puff! Run to your island!", GOLD)
	for _, other in Players:GetPlayers() do
		if other ~= player then
			ctx.Notify(other, player.DisplayName .. " grabbed the Golden Puff! Bonk them!", RED)
		end
	end
end

local function rollReward(): string
	local total = 0
	for _, weight in Config.Golden.RewardOdds do
		total += weight
	end
	local pick = Random.new():NextNumber() * total
	local rarity = "Legendary"
	for name, weight in Config.Golden.RewardOdds do
		pick -= weight
		rarity = name
		if pick <= 0 then
			break
		end
	end
	local options = {}
	for id, info in Config.Puffs do
		if info.rarity == rarity and info.egg then
			table.insert(options, id)
		end
	end
	return options[math.random(1, #options)]
end

local function finish()
	if current then
		current.model:Destroy()
		current = nil
	end
	Workspace:SetAttribute("GoldenCarrier", nil)
end

local function deliver(player: Player)
	local _, _, root = getAlive(player)
	removeHighlight(player)
	local position = if root then root.Position else hubCenter()
	finish()
	ctx.Progress.ApplySpeed(player)
	ctx.Remotes.Fx:FireAllClients("Fireworks", position, GOLD, 30)

	local id = rollReward()
	local info = Config.Puffs[id]
	local data = ctx.Data.Get(player)
	if data and ctx.Puffs.FreeSlot(player) then
		local isNew = not data.discovered[id]
		ctx.Progress.Discover(player, id, true)
		local size, mutation = ctx.Puffs.RollExtras()
		ctx.Puffs.AddPuff(player, id, size, mutation)
		ctx.Remotes.Hatched:FireClient(player, "Golden", id, isNew, size, mutation)
	else
		-- Island full: pay out a big pile of coins instead.
		local coins = math.max(1000, ctx.Puffs.IncomePerSecond(player) * 600)
		ctx.Data.AddCoins(player, coins)
		ctx.Notify(player, "Your island is full, so you got coins instead!", GOLD)
	end
	notifyAll(
		player.DisplayName .. " brought the Golden Puff home and won a " .. info.rarity .. " " .. info.name .. "!",
		Config.RarityColors[info.rarity]
	)
end

-- Falls from the sky into the middle, with a shockwave when it lands.
local function spawnGolden()
	local model, prompt = buildModel()
	setOpen(prompt, false)
	current = {
		model = model,
		prompt = prompt,
		state = "Falling",
		carrier = nil,
		expiresAt = now() + Config.Golden.Lifetime,
		grabReadyAt = 0,
	}
	local target = hubCenter()
	model:PivotTo(CFrame.new(target + Vector3.new(0, 120, 0)))
	model.Parent = folder
	local start = os.clock()
	while os.clock() - start < 1.2 do
		local t = (os.clock() - start) / 1.2
		model:PivotTo(CFrame.new(target + Vector3.new(0, 120 * (1 - t * t), 0)) * CFrame.Angles(0, t * 8, 0))
		task.wait()
	end
	model:PivotTo(CFrame.new(target))
	setOpen(prompt, true)
	setState("Ground")
	ctx.Remotes.Fx:FireAllClients("Shockwave", target, GOLD, 60)
	notifyAll("The Golden Puff landed in the middle! Grab it and run home!", GOLD)
end

function GoldenService.OnBonked(player: Player)
	if GoldenService.IsCarrying(player) then
		drop("You got bonked and dropped the Golden Puff!")
	end
end

function GoldenService.OnPlayerRemoving(player: Player)
	if GoldenService.IsCarrying(player) then
		drop(nil)
	end
end

function GoldenService.Init(context)
	ctx = context
	folder = Instance.new("Folder")
	folder.Name = "Golden"
	folder.Parent = Workspace

	-- The event loop: wait, count down, land, wait for someone to win.
	task.spawn(function()
		local nextAt = now() + Config.Golden.FirstDelay
		while true do
			Workspace:SetAttribute("GoldenAt", nextAt)
			setState("Waiting")
			while now() < nextAt - Config.Golden.Warning do
				task.wait(0.5)
			end
			setState("Incoming")
			notifyAll("A Golden Puff is coming to the middle in " .. Config.Golden.Warning .. " seconds!", GOLD)
			while now() < nextAt do
				task.wait(0.2)
			end
			spawnGolden()

			while current do
				task.wait(0.2)
				local carrier = current.carrier
				if carrier then
					local character, _, root = getAlive(carrier)
					if carrier.Parent ~= Players or not character then
						drop(nil)
					else
						local home = ctx.World.GetIsland(carrier)
						if home and ctx.World.IsOnIsland(home, root.Position) then
							deliver(carrier)
						end
					end
				elseif current.state == "Ground" then
					if current.model:GetPivot().Position.Y < Config.SkyHeight - 60 then
						placeOnGround(hubCenter())
					elseif now() > current.expiresAt then
						notifyAll("Nobody grabbed it in time... the Golden Puff floated away!", RED)
						ctx.Remotes.Fx:FireAllClients("Burst", current.model:GetPivot().Position, GOLD, 10)
						finish()
					end
				end
			end
			nextAt = now() + Config.Golden.Interval
		end
	end)
end

return GoldenService
