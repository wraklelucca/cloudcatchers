-- Builds the sky world when the server starts: a middle hub, one floating
-- island per player, and wooden bridges between them. Also hands out islands.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Format = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Format"))

local WorldService = {}
WorldService.Islands = {}

local ownerOf = {} -- [Player] = island
local worldFolder: Folder

local CLOUD_WHITE = Color3.fromRGB(248, 250, 255)
local UP_ROTATION = CFrame.Angles(0, 0, math.rad(90)) -- turns a cylinder so it lies flat

local function newPart(parent: Instance, props)
	local part = Instance.new("Part")
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Material = Enum.Material.SmoothPlastic
	for key, value in props do
		(part :: any)[key] = value
	end
	part.Parent = parent
	return part
end

local function invisiblePart(parent: Instance, cframe: CFrame)
	return newPart(parent, {
		Name = "LabelAnchor",
		Size = Vector3.new(1, 1, 1),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CFrame = cframe,
	})
end

function WorldService.MakeLabel(parent: Instance, text: string, size: UDim2, maxDistance: number)
	local gui = Instance.new("BillboardGui")
	gui.Size = size
	gui.MaxDistance = maxDistance
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.2
	label.Text = text
	label.Parent = gui
	gui.Parent = parent
	return label
end

-- Prompts carry attributes the server reads when they are used:
--   Kind     what the prompt does (Hatch, Lock, Sell, Snatch)
--   Audience who sees it: "Owner" (island owner only) or "Others" (everyone else)
--   OwnerId  the UserId of the island owner, 0 when nobody owns it
function WorldService.MakePrompt(
	parent: Instance,
	kind: string,
	actionText: string,
	objectText: string,
	audience: string
)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = actionText
	prompt.ObjectText = objectText
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Kind", kind)
	prompt:SetAttribute("Audience", audience)
	prompt:SetAttribute("OwnerId", 0)
	prompt.Parent = parent
	return prompt
end

local function flatDisc(parent: Instance, cframe: CFrame, radius: number, thickness: number, props)
	props.Shape = Enum.PartType.Cylinder
	props.Size = Vector3.new(thickness, radius * 2, radius * 2)
	props.CFrame = cframe * UP_ROTATION
	return newPart(parent, props)
end

-- Soft white balls under an island so it looks like it sits on a cloud.
local function addCloudUnderside(parent: Instance, cframe: CFrame, radius: number)
	for i = 1, 10 do
		local angle = (i / 10) * math.pi * 2
		local distance = radius * (0.45 + 0.15 * (i % 3))
		local size = radius * (0.45 + 0.12 * (i % 2))
		newPart(parent, {
			Name = "Cloud",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * size,
			Color = CLOUD_WHITE,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			CFrame = cframe * CFrame.new(math.cos(angle) * distance, -size * 0.5 - 1, math.sin(angle) * distance),
		})
	end
end

local function setupSky()
	Lighting.ClockTime = 14.5
	Lighting.Brightness = 2.5
	Lighting.OutdoorAmbient = Color3.fromRGB(170, 180, 210)

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.3
	atmosphere.Color = Color3.fromRGB(200, 225, 255)
	atmosphere.Decay = Color3.fromRGB(150, 190, 255)
	atmosphere.Glare = 0.2
	atmosphere.Haze = 1.5
	atmosphere.Parent = Lighting

	-- Soft moving clouds in the sky (skipped if the place has no Terrain).
	local terrain = Workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		local clouds = Instance.new("Clouds")
		clouds.Cover = 0.55
		clouds.Density = 0.6
		clouds.Parent = terrain
	end
end

local function buildHub()
	local hub = Instance.new("Model")
	hub.Name = "Hub"
	hub.Parent = worldFolder

	local cframe = CFrame.new(0, Config.SkyHeight, 0)
	flatDisc(hub, cframe, Config.HubRadius, 4, { Name = "Ground", Color = CLOUD_WHITE })
	addCloudUnderside(hub, cframe, Config.HubRadius)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HubSpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = cframe * CFrame.new(0, 2.5, 0)
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Color = Color3.fromRGB(150, 210, 255)
	spawn.Material = Enum.Material.Neon
	spawn.Transparency = 0.5
	spawn.Parent = hub

	local sign = invisiblePart(hub, cframe * CFrame.new(0, 16, 0))
	WorldService.MakeLabel(sign, "CLOUD SNATCHERS", UDim2.fromOffset(500, 90), 400)
end

local function buildBridge(fromPoint: Vector3, toPoint: Vector3)
	local length = (toPoint - fromPoint).Magnitude
	local middle = (fromPoint + toPoint) / 2
	newPart(worldFolder, {
		Name = "Bridge",
		Size = Vector3.new(8, 1, length),
		CFrame = CFrame.lookAt(middle, toPoint),
		Color = Color3.fromRGB(160, 110, 70),
		Material = Enum.Material.WoodPlanks,
	})
end

local function buildIsland(index: number, angle: number)
	local outward = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local center = outward * Config.IslandDistance + Vector3.new(0, Config.SkyHeight, 0)
	-- The island faces the hub: its front (local -Z) points to the middle.
	local cframe = CFrame.lookAt(center, Vector3.new(0, Config.SkyHeight, 0))
	local function onTop(x: number, z: number, height: number)
		return cframe * CFrame.new(x, 2 + height, z)
	end

	local model = Instance.new("Model")
	model.Name = "Island" .. index
	model:SetAttribute("OwnerId", 0)
	model.Parent = worldFolder

	flatDisc(model, cframe, Config.IslandRadius, 4, { Name = "Ground", Color = CLOUD_WHITE })
	addCloudUnderside(model, cframe, Config.IslandRadius)

	local puffFolder = Instance.new("Folder")
	puffFolder.Name = "Puffs"
	puffFolder.Parent = model

	local island = {
		index = index,
		model = model,
		center = center,
		cframe = cframe,
		owner = nil,
		slots = {},
		ownerPrompts = {},
		puffFolder = puffFolder,
		locked = false,
		lockReadyAt = 0,
		lockToken = 0,
	}

	-- Puff pads: two rows of five at the back of the island.
	for slot = 1, Config.SlotsPerIsland do
		local row = (slot - 1) // 5
		local column = (slot - 1) % 5
		local x = -20 + column * 10
		local z = 8 + row * 12
		flatDisc(model, onTop(x, z, 0.3), 3, 0.6, {
			Name = "Pad" .. slot,
			Color = Color3.fromRGB(170, 215, 255),
			Material = Enum.Material.Neon,
			Transparency = 0.3,
			CanCollide = false,
		})
		island.slots[slot] = onTop(x, z, 0.6)
	end

	-- Spawn point
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(6, 1, 6)
	spawn.CFrame = onTop(0, -4, 0.5)
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Color = Color3.fromRGB(255, 255, 255)
	spawn.Transparency = 0.6
	spawn.Parent = model
	island.spawn = spawn

	-- Egg machines
	for i, egg in Config.Eggs do
		local x = -28 + (i - 1) * 9
		local pedestal = newPart(model, {
			Name = egg.name,
			Size = Vector3.new(5, 3, 5),
			CFrame = onTop(x, -18, 1.5),
			Color = Color3.fromRGB(90, 120, 200),
		})
		newPart(model, {
			Name = "Egg",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(3, 3, 3),
			CFrame = onTop(x, -18, 4.5),
			Color = egg.color,
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
		})
		local label = invisiblePart(model, onTop(x, -18, 8))
		WorldService.MakeLabel(
			label,
			egg.name .. "\n" .. Format.Short(egg.price) .. " coins",
			UDim2.fromOffset(140, 50),
			60
		)

		local prompt = WorldService.MakePrompt(
			pedestal,
			"Hatch",
			"Hatch",
			egg.name .. " (" .. Format.Short(egg.price) .. ")",
			"Owner"
		)
		prompt:SetAttribute("EggId", egg.id)
		table.insert(island.ownerPrompts, prompt)
	end

	-- Lock button
	local lockButton = newPart(model, {
		Name = "LockButton",
		Size = Vector3.new(4, 3, 4),
		CFrame = onTop(22, -18, 1.5),
		Color = Color3.fromRGB(80, 200, 255),
		Material = Enum.Material.Neon,
	})
	local lockLabelAnchor = invisiblePart(model, onTop(22, -18, 6))
	WorldService.MakeLabel(
		lockLabelAnchor,
		"LOCK\n" .. Config.LockDuration .. "s shield",
		UDim2.fromOffset(120, 50),
		60
	)
	local lockPrompt = WorldService.MakePrompt(lockButton, "Lock", "Lock Island", "Shield", "Owner")
	table.insert(island.ownerPrompts, lockPrompt)

	-- Shield bubble, invisible until the island is locked
	island.dome = newPart(model, {
		Name = "Shield",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * (Config.IslandRadius * 2 + 10),
		CFrame = cframe,
		Color = Color3.fromRGB(120, 220, 255),
		Material = Enum.Material.ForceField,
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
	})

	-- Name sign
	local signAnchor = invisiblePart(model, onTop(0, 14, 16))
	island.sign = WorldService.MakeLabel(signAnchor, "Free Island", UDim2.fromOffset(320, 60), 300)

	-- Bridge from the hub to the front of this island
	local hubEdge = outward * (Config.HubRadius - 2) + Vector3.new(0, Config.SkyHeight + 1.5, 0)
	local islandEdge = center - outward * (Config.IslandRadius - 2) + Vector3.new(0, 1.5, 0)
	buildBridge(hubEdge, islandEdge)

	table.insert(WorldService.Islands, island)
end

function WorldService.Init(_ctx)
	worldFolder = Instance.new("Folder")
	worldFolder.Name = "World"
	worldFolder.Parent = Workspace

	setupSky()
	buildHub()
	for index = 1, Config.MaxIslands do
		buildIsland(index, (index - 1) / Config.MaxIslands * math.pi * 2)
	end
end

function WorldService.Claim(player: Player)
	for _, island in WorldService.Islands do
		if island.owner == nil then
			island.owner = player
			ownerOf[player] = island
			island.sign.Text = player.DisplayName .. "'s Island"
			island.model:SetAttribute("OwnerId", player.UserId)
			for _, prompt in island.ownerPrompts do
				prompt:SetAttribute("OwnerId", player.UserId)
			end
			return island
		end
	end
	return nil
end

function WorldService.Release(player: Player)
	local island = ownerOf[player]
	if not island then
		return
	end
	ownerOf[player] = nil
	island.owner = nil
	island.lockReadyAt = 0
	island.lockToken += 1
	WorldService.SetLocked(island, false)
	island.sign.Text = "Free Island"
	island.model:SetAttribute("OwnerId", 0)
	for _, prompt in island.ownerPrompts do
		prompt:SetAttribute("OwnerId", 0)
	end
end

function WorldService.GetIsland(player: Player)
	return ownerOf[player]
end

function WorldService.SetLocked(island, locked: boolean)
	island.locked = locked
	island.dome.Transparency = if locked then 0.2 else 1
end

-- Is this position standing on the island?
function WorldService.IsOnIsland(island, position: Vector3)
	local offset = position - island.center
	local flatDistance = Vector3.new(offset.X, 0, offset.Z).Magnitude
	return flatDistance <= Config.IslandRadius and offset.Y > -5 and offset.Y < 25
end

return WorldService
