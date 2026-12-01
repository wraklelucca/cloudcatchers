-- Builds the sky world when the server starts: the Cloud Avenue with the
-- hub in its middle, one floating island per player along both sides of it,
-- and the worlds past each end. Also hands out islands.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Format = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Format"))
local EggModel = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("EggModel"))

local WorldService = {}
WorldService.Islands = {}

local ownerOf = {} -- [Player] = island
local zoneSpots = {} -- [zoneId] = where the Travel button drops you in that world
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

-- Island pieces made in Blender live in ReplicatedStorage.WorldMeshes.
-- Each one is stored at scale 1; meshPiece scales it up. Returns nil if the
-- place doesn't have them (then the older look is used).
local GRASS = Color3.fromRGB(110, 205, 95)
local ROCK = Color3.fromRGB(150, 125, 105)

local function meshPiece(parent: Instance, name: string, scale: number, cframe: CFrame, color: Color3, props)
	local folder = ReplicatedStorage:FindFirstChild("WorldMeshes")
	local template = folder and folder:FindFirstChild(name)
	if not template or not template:IsA("MeshPart") then
		return nil
	end
	local part = template:Clone()
	part.Size = template.Size * scale
	part.PivotOffset = CFrame.new()
	part.CFrame = cframe
	part.Color = color
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	for key, value in props or {} do
		(part :: any)[key] = value
	end
	part.Parent = parent
	return part
end

-- A floating island body: grass (or a world's ground) on top, a jagged rock
-- hanging underneath. The flat disc stays as the floor you walk on.
local function islandBody(
	parent: Instance,
	cframe: CFrame,
	radius: number,
	ground: BasePart,
	topColor: Color3,
	rockColor: Color3,
	topMaterial: Enum.Material?
)
	local top = meshPiece(parent, "IslandTop", radius, cframe * CFrame.new(0, 2 - 0.075 * radius, 0), topColor, {
		Name = "GroundTop",
		Material = topMaterial or Enum.Material.SmoothPlastic,
	})
	if not top then
		return false
	end
	local spin = CFrame.Angles(0, (radius * 7.3) % (math.pi * 2), 0)
	meshPiece(parent, "IslandRock", radius, cframe * CFrame.new(0, 2 - 0.825 * radius, 0) * spin, rockColor, {
		Name = "Rock",
		Material = Enum.Material.Slate,
	})
	ground.Transparency = 1
	return true
end

-- A cartoon tree, bush or boulder standing on an island.
local function addTree(parent: Instance, base: CFrame, scale: number, leafColor: Color3?)
	local trunk =
		meshPiece(parent, "TreeTrunk", scale, base * CFrame.new(0, 1.5 * scale, 0), Color3.fromRGB(130, 85, 55), {
			Name = "Trunk",
			CanCollide = true,
		})
	if trunk then
		meshPiece(
			parent,
			"TreeLeaves",
			scale * 1.1,
			base * CFrame.new(0.3 * scale, 3.6 * scale, 0) * CFrame.Angles(0, scale, 0),
			leafColor or Color3.fromRGB(85, 185, 80),
			{
				Name = "Leaves",
			}
		)
	end
end
local function addBush(parent: Instance, base: CFrame, scale: number, color: Color3?)
	meshPiece(
		parent,
		"Bush",
		scale,
		base * CFrame.new(0, 0.45 * scale, 0) * CFrame.Angles(0, scale * 2, 0),
		color or Color3.fromRGB(95, 195, 95),
		{ Name = "Bush" }
	)
end
local function addBoulder(parent: Instance, base: CFrame, scale: number, color: Color3?)
	meshPiece(
		parent,
		"Rock",
		scale,
		base * CFrame.new(0, 0.6 * scale, 0) * CFrame.Angles(scale, scale * 3, 0),
		color or Color3.fromRGB(165, 160, 170),
		{
			Name = "Boulder",
			Material = Enum.Material.Slate,
			CanCollide = true,
		}
	)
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
	local ground = flatDisc(hub, cframe, Config.HubRadius, 4, { Name = "Ground", Color = CLOUD_WHITE })
	if islandBody(hub, cframe, Config.HubRadius, ground, GRASS, ROCK) then
		-- Little bushes between the arena and the bridges
		for i = 0, 11 do
			local a = (i / 12 + 1 / 24) * math.pi * 2
			if math.abs(math.sin(a)) > 0.6 then -- keep the avenue through the hub clear
				addBush(hub, cframe * CFrame.new(math.cos(a) * 26, 2, math.sin(a) * 26), 2.2)
			end
		end
	else
		addCloudUnderside(hub, cframe, Config.HubRadius)
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HubSpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = cframe * CFrame.new(0, 2.5, -Config.HubRadius + 12)
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Color = Color3.fromRGB(150, 210, 255)
	spawn.Material = Enum.Material.Neon
	spawn.Transparency = 0.5
	spawn.Parent = hub

	local sign = invisiblePart(hub, cframe * CFrame.new(0, 34, 0))
	WorldService.MakeLabel(sign, "CLOUD SNATCHERS", UDim2.fromOffset(500, 90), 500)

	-- The Golden Puff arena in the middle: a golden ring and glowing pillars
	newPart(hub, {
		Name = "ArenaRing",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 26, 26),
		CFrame = cframe * CFrame.new(0, 2.1, 0) * UP_ROTATION,
		Color = Color3.fromRGB(255, 205, 60),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	newPart(hub, {
		Name = "ArenaFloor",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.5, 23, 23),
		CFrame = cframe * CFrame.new(0, 2.2, 0) * UP_ROTATION,
		Color = Color3.fromRGB(255, 245, 210),
		Material = Enum.Material.Marble,
		CanCollide = false,
	})
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		local pillar = newPart(hub, {
			Name = "ArenaPillar",
			Size = Vector3.new(2, 7, 2),
			CFrame = cframe * CFrame.new(math.cos(a) * 16, 5.5, math.sin(a) * 16),
			Color = Color3.fromRGB(255, 240, 200),
			Material = Enum.Material.Marble,
		})
		local orb = newPart(hub, {
			Name = "ArenaOrb",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 2.4,
			CFrame = pillar.CFrame * CFrame.new(0, 4.6, 0),
			Color = Color3.fromRGB(255, 205, 60),
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 205, 60)
		light.Range = 14
		light.Parent = orb
	end
	local arenaSign = invisiblePart(hub, cframe * CFrame.new(0, 24, 0))
	WorldService.MakeLabel(arenaSign, "🌟 GOLDEN PUFF ARENA 🌟", UDim2.fromOffset(380, 60), 300)
end

local function buildBridge(fromPoint: Vector3, toPoint: Vector3, width: number?)
	local length = (toPoint - fromPoint).Magnitude
	local middle = (fromPoint + toPoint) / 2
	return newPart(worldFolder, {
		Name = "Bridge",
		Size = Vector3.new(width or 8, 1, length),
		CFrame = CFrame.lookAt(middle, toPoint),
		Color = Color3.fromRGB(160, 110, 70),
		Material = Enum.Material.WoodPlanks,
	})
end

-- A glowing street lamp (it lights up the avenue at night).
local function addLamp(parent: Instance, base: CFrame)
	newPart(parent, {
		Name = "LampPost",
		Size = Vector3.new(0.8, 9, 0.8),
		CFrame = base * CFrame.new(0, 4.5, 0),
		Color = Color3.fromRGB(90, 95, 130),
		Material = Enum.Material.Metal,
	})
	local bulb = newPart(parent, {
		Name = "LampBulb",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 2,
		CFrame = base * CFrame.new(0, 9.6, 0),
		Color = Color3.fromRGB(255, 235, 170),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 225, 160)
	light.Range = 18
	light.Brightness = 1.2
	light.Parent = bulb
end

-- The Cloud Avenue: a wide road from end to end through the hub, with a
-- round plaza at each end where three bridges lead to the worlds.
local function buildAvenue()
	local avenue = Instance.new("Model")
	avenue.Name = "CloudAvenue"
	avenue.Parent = worldFolder
	local y = Config.SkyHeight
	local half = Config.AvenueWidth / 2
	for _, side in { -1, 1 } do
		local from = Config.HubRadius - 4
		local to = Config.AvenueEnd - 24
		local length = to - from
		local middleX = side * (from + to) / 2
		newPart(avenue, {
			Name = "Road",
			Size = Vector3.new(length, 4, Config.AvenueWidth),
			CFrame = CFrame.new(middleX, y, 0),
			Color = GRASS,
			Material = Enum.Material.Grass,
		})
		newPart(avenue, {
			Name = "Path",
			Size = Vector3.new(length, 0.2, 14),
			CFrame = CFrame.new(middleX, y + 2.05, 0),
			Color = Color3.fromRGB(240, 228, 200),
			Material = Enum.Material.Cobblestone,
			CanCollide = false,
		})
		-- Puffy clouds underneath, and lamps along both edges
		for x = from + 10, to - 5, 24 do
			local size = 20 + (x % 3) * 4
			newPart(avenue, {
				Name = "Cloud",
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(size * 1.3, size * 0.7, size),
				CFrame = CFrame.new(side * x, y - size * 0.3, (x % 2 - 0.5) * 6),
				Color = CLOUD_WHITE,
				CanCollide = false,
				CanQuery = false,
				CanTouch = false,
				CastShadow = false,
			})
		end
		for x = from + 20, to, 47.5 do
			for _, edge in { -1, 1 } do
				addLamp(avenue, CFrame.new(side * x, y + 2, edge * (half - 1.5)))
			end
		end

		-- End plaza
		local plaza = CFrame.new(side * Config.AvenueEnd, y, 0)
		local ground = flatDisc(avenue, plaza, 30, 4, { Name = "Plaza", Color = CLOUD_WHITE })
		if not islandBody(avenue, plaza, 30, ground, GRASS, ROCK) then
			addCloudUnderside(avenue, plaza, 30)
		end
		local sign = invisiblePart(avenue, plaza * CFrame.new(0, 22, 0))
		WorldService.MakeLabel(sign, "🌈 WORLDS 🌈", UDim2.fromOffset(300, 70), 400)
	end
end

-- How a pad looks: open pads glow blue, locked ones are faded grey.
local OPEN_PAD = Color3.fromRGB(170, 215, 255)
local LOCKED_PAD = Color3.fromRGB(120, 125, 140)

local function buildIsland(index: number)
	local layout = Config.IslandLayout(index)
	local center = layout.center
	-- The island faces the avenue: its front (local -Z) points at the road.
	local cframe = layout.cframe
	local function onTop(x: number, z: number, height: number)
		return cframe * CFrame.new(x, 2 + height, z)
	end

	local model = Instance.new("Model")
	model.Name = "Island" .. index
	model:SetAttribute("OwnerId", 0)
	model.Parent = worldFolder

	local ground = flatDisc(model, cframe, Config.IslandRadius, 4, { Name = "Ground", Color = CLOUD_WHITE })
	if islandBody(model, cframe, Config.IslandRadius, ground, GRASS, ROCK) then
		-- Trees, bushes and boulders around the edge (kept clear of pads, eggs and the entrance)
		local k = Config.IslandRadius / 40
		for _, spot in { { -34, 14 }, { 34, 16 }, { -33, -4 }, { 34, -6 }, { -24, -28 }, { 26, -27 } } do
			addTree(model, onTop(spot[1] * k, spot[2] * k, 0), 2.6 + (spot[1] % 3) * 0.3)
		end
		for _, spot in { { -36, 4 }, { 36, 4 }, { -15, -34 }, { 15, -34 }, { -30, 24 }, { 30, 26 } } do
			addBush(model, onTop(spot[1] * k, spot[2] * k, 0), 2.4)
		end
		for _, spot in { { 37, -16 }, { -37, -16 } } do
			addBoulder(model, onTop(spot[1] * k, spot[2] * k, 0), 1.6)
		end
	else
		addCloudUnderside(model, cframe, Config.IslandRadius)
	end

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
		pads = {},
		ownerPrompts = {},
		puffFolder = puffFolder,
		locked = false,
		lockReadyAt = 0,
		lockToken = 0,
	}

	-- Puff pads: four rows of five behind the eggs. The first BaseSlots are
	-- open, the rest unlock with the Storage upgrade.
	for slot = 1, Config.MaxSlots do
		local row = (slot - 1) // 5
		local column = (slot - 1) % 5
		local x = -22 + column * 11
		local z = 1 + row * 9
		island.pads[slot] = flatDisc(model, onTop(x, z, 0.3), 3, 0.6, {
			Name = "Pad" .. slot,
			Color = OPEN_PAD,
			Material = Enum.Material.Neon,
			Transparency = 0.3,
			CanCollide = false,
		})
		island.slots[slot] = onTop(x, z, 0.6)
	end

	-- "Buy Storage" sits on the first locked pad
	island.storageAnchor = newPart(model, {
		Name = "StorageButton",
		Size = Vector3.new(5, 1, 5),
		CFrame = island.slots[Config.BaseSlots + 1] * CFrame.new(0, 0.5, 0),
		Transparency = 1,
		CanCollide = false,
	})
	island.storageLabel = WorldService.MakeLabel(island.storageAnchor, "", UDim2.fromOffset(150, 50), 60)
	island.storageLabel.Parent.StudsOffset = Vector3.new(0, 3, 0)
	island.storagePrompt =
		WorldService.MakePrompt(island.storageAnchor, "Storage", "Buy Storage", "+1 Puff pad", "Owner")
	table.insert(island.ownerPrompts, island.storagePrompt)

	-- Spawn point, just inside the entrance
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(6, 1, 6)
	spawn.CFrame = onTop(0, -10, 0.5)
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Color = Color3.fromRGB(255, 255, 255)
	spawn.Transparency = 0.6
	spawn.Parent = model
	island.spawn = spawn

	-- Egg machines on the left of the entrance (only the normal eggs; world
	-- and night eggs live elsewhere)
	local islandEggs = {}
	for _, egg in Config.Eggs do
		if not egg.zone and not egg.nightOnly then
			table.insert(islandEggs, egg)
		end
	end
	for i, egg in islandEggs do
		local x = -31 + (i - 1) * 8.5
		local pedestal = newPart(model, {
			Name = egg.name,
			Size = Vector3.new(5, 3, 5),
			CFrame = onTop(x, -16, 1.5),
			Color = Color3.fromRGB(90, 120, 200),
		})
		local stand = EggModel.Stand(pedestal.Size, pedestal.Color)
		if stand then
			stand.CFrame = pedestal.CFrame
			stand.Parent = model
			pedestal.Transparency = 1
		end
		local eggModel = EggModel.Build(egg.color, 3.6)
		eggModel:PivotTo(onTop(x, -16, 4.8) * CFrame.Angles(0, i, 0))
		eggModel.Parent = model
		local label = invisiblePart(model, onTop(x, -16, 8.5))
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

	-- Lock button on the right of the entrance
	local lockButton = newPart(model, {
		Name = "LockButton",
		Size = Vector3.new(4, 3, 4),
		CFrame = onTop(24, -16, 1.5),
		Color = Color3.fromRGB(80, 200, 255),
		Material = Enum.Material.Neon,
	})
	local lockLabelAnchor = invisiblePart(model, onTop(24, -16, 6))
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

	-- Entrance arch facing the avenue, with the owner's name on it
	local archZ = -Config.IslandRadius + 5
	for _, side in { -1, 1 } do
		newPart(model, {
			Name = "ArchPillar",
			Size = Vector3.new(2, 11, 2),
			CFrame = onTop(side * 8, archZ, 5.5),
			Color = Color3.fromRGB(250, 250, 255),
			Material = Enum.Material.Marble,
		})
	end
	newPart(model, {
		Name = "ArchTop",
		Size = Vector3.new(19, 2, 2.6),
		CFrame = onTop(0, archZ, 12),
		Color = Color3.fromRGB(130, 190, 255),
		Material = Enum.Material.SmoothPlastic,
	})
	local signAnchor = invisiblePart(model, onTop(0, archZ, 16))
	island.sign = WorldService.MakeLabel(signAnchor, "", UDim2.fromOffset(320, 60), 300)

	-- A short, wide ramp from the avenue to the entrance
	local roadEdge = Vector3.new(center.X, Config.SkyHeight + 1.5, layout.row * (Config.AvenueWidth / 2 - 2))
	local islandEdge = (cframe * CFrame.new(0, 1.5, -Config.IslandRadius + 2)).Position
	buildBridge(roadEdge, islandEdge, 16)

	table.insert(WorldService.Islands, island)
	WorldService.SetCapacity(island, Config.BaseSlots, nil)
end

-- Shows which pads are open, and puts the "Buy Storage" button on the next locked one.
function WorldService.SetCapacity(island, capacity: number, nextCost: number?)
	for slot, pad in island.pads do
		local open = slot <= capacity
		pad.Color = if open then OPEN_PAD else LOCKED_PAD
		pad.Material = if open then Enum.Material.Neon else Enum.Material.SmoothPlastic
		pad.Transparency = if open then 0.3 else 0.6
	end
	local nextSlot = capacity + 1
	local canBuy = island.owner ~= nil and nextCost ~= nil and island.slots[nextSlot] ~= nil
	if island.slots[nextSlot] then
		island.storageAnchor.CFrame = island.slots[nextSlot] * CFrame.new(0, 0.5, 0)
	end
	island.storagePrompt:SetAttribute("Open", canBuy)
	island.storagePrompt.ObjectText = if nextCost then Format.Short(nextCost) .. " coins" else ""
	island.storageLabel.Text = if canBuy then "🔒 +1 Storage\n" .. Format.Short(nextCost :: number) else ""
end

-- An egg machine anyone can use (in a world or at the hub). Puffs still go to your island.
local function buildPublicEgg(parent: Instance, egg, cframe: CFrame)
	local pedestal = newPart(parent, {
		Name = egg.name,
		Size = Vector3.new(7, 4, 7),
		CFrame = cframe * CFrame.new(0, 2, 0),
		Color = Color3.fromRGB(60, 60, 80),
		Material = Enum.Material.Slate,
	})
	local stand = EggModel.Stand(pedestal.Size, Color3.fromRGB(75, 75, 105))
	if stand then
		stand.CFrame = pedestal.CFrame
		stand.Parent = parent
		pedestal.Transparency = 1
	end
	local eggModel = EggModel.Build(egg.color, 6)
	eggModel.Name = egg.name .. " Egg"
	eggModel:PivotTo(cframe * CFrame.new(0, 7, 0))
	eggModel.Parent = parent
	local light = Instance.new("PointLight")
	light.Color = egg.color
	light.Range = 16
	light.Brightness = 2
	light.Parent = eggModel.PrimaryPart

	local label = invisiblePart(parent, cframe * CFrame.new(0, 12, 0))
	WorldService.MakeLabel(
		label,
		egg.name .. "\n" .. Format.Short(egg.price) .. " coins",
		UDim2.fromOffset(200, 70),
		120
	)

	local prompt = WorldService.MakePrompt(
		pedestal,
		"Hatch",
		"Hatch",
		egg.name .. " (" .. Format.Short(egg.price) .. ")",
		"Everyone"
	)
	prompt.MaxActivationDistance = 12
	prompt:SetAttribute("EggId", egg.id)
	if egg.nightOnly then
		prompt:SetAttribute("NightOnly", true)
	end
	return eggModel, label
end

-- What each world looks like.
local THEMES = {
	Ember = {
		ground = Color3.fromRGB(70, 60, 65),
		groundMaterial = Enum.Material.Basalt,
		cloud = Color3.fromRGB(55, 45, 50),
		detail = Color3.fromRGB(255, 110, 30),
		particle = Color3.fromRGB(255, 140, 50),
		gate = Color3.fromRGB(255, 120, 40),
	},
	Frost = {
		ground = Color3.fromRGB(225, 240, 255),
		groundMaterial = Enum.Material.Snow,
		cloud = Color3.fromRGB(200, 225, 250),
		detail = Color3.fromRGB(130, 210, 255),
		particle = Color3.fromRGB(255, 255, 255),
		gate = Color3.fromRGB(120, 210, 255),
	},
	Candy = {
		ground = Color3.fromRGB(255, 205, 225),
		groundMaterial = Enum.Material.SmoothPlastic,
		cloud = Color3.fromRGB(255, 170, 210),
		detail = Color3.fromRGB(255, 90, 160),
		particle = Color3.fromRGB(255, 230, 120),
		gate = Color3.fromRGB(255, 100, 190),
	},
	Storm = {
		ground = Color3.fromRGB(85, 95, 120),
		groundMaterial = Enum.Material.Slate,
		cloud = Color3.fromRGB(60, 65, 90),
		detail = Color3.fromRGB(255, 235, 80),
		particle = Color3.fromRGB(190, 210, 255),
		gate = Color3.fromRGB(120, 140, 255),
	},
	Rainbow = {
		ground = Color3.fromRGB(255, 250, 255),
		groundMaterial = Enum.Material.SmoothPlastic,
		cloud = Color3.fromRGB(255, 225, 245),
		detail = Color3.fromRGB(255, 120, 255),
		particle = Color3.fromRGB(255, 255, 255),
		gate = Color3.fromRGB(255, 140, 255),
	},
	Cosmic = {
		ground = Color3.fromRGB(40, 30, 70),
		groundMaterial = Enum.Material.Slate,
		cloud = Color3.fromRGB(70, 40, 120),
		detail = Color3.fromRGB(150, 110, 255),
		particle = Color3.fromRGB(200, 180, 255),
		gate = Color3.fromRGB(170, 100, 255),
	},
}

-- Decorations that make each world feel different.
local function decorate(model: Model, theme: string, cframe: CFrame, radius: number, colors)
	local function at(x: number, z: number, y: number)
		return cframe * CFrame.new(x, 2 + y, z)
	end
	for i = 1, 9 do
		local a = i * 0.7
		local d = 16 + (i * 7) % (radius - 22)
		local x, z = math.cos(a) * d, math.sin(a) * d
		if theme == "Ember" then
			newPart(model, {
				Name = "LavaCrack",
				Size = Vector3.new(1.5, 0.3, 10 + (i % 3) * 4),
				CFrame = at(x, z, 0.1) * CFrame.Angles(0, a, 0),
				Color = colors.detail,
				Material = Enum.Material.Neon,
				CanCollide = false,
			})
		elseif theme == "Frost" then
			local h = 6 + (i % 3) * 3
			newPart(model, {
				Name = "IceCrystal",
				Size = Vector3.new(2.5, h, 2.5),
				CFrame = at(x, z, h / 2) * CFrame.Angles(0.2 * (i % 2), a, 0.15),
				Color = colors.detail,
				Material = Enum.Material.Ice,
				Transparency = 0.2,
			})
		elseif theme == "Candy" then
			local h = 8 + (i % 3) * 2
			newPart(model, {
				Name = "CandyStick",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(h, 0.8, 0.8),
				CFrame = at(x, z, h / 2) * CFrame.Angles(0, 0, math.rad(90)),
				Color = Color3.fromRGB(255, 255, 255),
			})
			newPart(model, {
				Name = "Lollipop",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.8, 5, 5),
				CFrame = at(x, z, h + 2) * CFrame.Angles(0, a, 0),
				Color = if i % 2 == 0 then colors.detail else Color3.fromRGB(120, 220, 255),
			})
		elseif theme == "Storm" then
			-- Dark spires with a crackling lightning tip
			local h = 9 + (i % 3) * 4
			newPart(model, {
				Name = "StormSpire",
				Size = Vector3.new(2.5, h, 2.5),
				CFrame = at(x, z, h / 2) * CFrame.Angles(0.1 * (i % 2), a, 0.1),
				Color = colors.cloud,
				Material = Enum.Material.Slate,
			})
			local tip = newPart(model, {
				Name = "Lightning",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * 2,
				CFrame = at(x, z, h + 1),
				Color = colors.detail,
				Material = Enum.Material.Neon,
				CanCollide = false,
			})
			local sparks = Instance.new("ParticleEmitter")
			sparks.Color = ColorSequence.new(colors.detail)
			sparks.LightEmission = 1
			sparks.Rate = 12
			sparks.Lifetime = NumberRange.new(0.1, 0.25)
			sparks.Speed = NumberRange.new(10, 20)
			sparks.SpreadAngle = Vector2.new(180, 180)
			sparks.Size = NumberSequence.new(0.4, 0)
			sparks.Parent = tip
		elseif theme == "Rainbow" then
			-- Crystal pillars in every color of the rainbow
			local h = 6 + (i % 3) * 3
			newPart(model, {
				Name = "RainbowCrystal",
				Size = Vector3.new(2.5, h, 2.5),
				CFrame = at(x, z, h / 2) * CFrame.Angles(0.15, a, 0.15),
				Color = Color3.fromHSV(i / 9, 0.55, 1),
				Material = Enum.Material.Glass,
				Transparency = 0.15,
			})
		elseif theme == "Cosmic" then
			local orb = newPart(model, {
				Name = "FloatingStar",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * (1.5 + (i % 3)),
				CFrame = at(x, z, 8 + (i % 4) * 3),
				Color = colors.particle,
				Material = Enum.Material.Neon,
				CanCollide = false,
			})
			local light = Instance.new("PointLight")
			light.Color = colors.detail
			light.Range = 12
			light.Parent = orb
		end
	end

	if theme == "Rainbow" then
		-- A giant rainbow arch across the world
		for band = 0, 5 do
			local archRadius = radius * 0.8 - band * 2.2
			for step = 0, 16 do
				local a = step / 16 * math.pi
				newPart(model, {
					Name = "RainbowArch",
					Size = Vector3.new(archRadius * math.pi / 15, 2.2, 2.2),
					CFrame = at(math.cos(a) * archRadius, 10, math.sin(a) * archRadius)
						* CFrame.Angles(0, 0, a + math.pi / 2),
					Color = Color3.fromHSV(band / 6, 0.7, 1),
					Material = Enum.Material.Neon,
					CanCollide = false,
				})
			end
		end
	end

	-- A big landmark at the back of the world, with drifting particles
	local landmark = newPart(model, {
		Name = "Landmark",
		Size = Vector3.new(26, 18, 26),
		CFrame = at(0, radius - 24, 9),
		Color = colors.cloud,
		Material = colors.groundMaterial,
	})
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Scale = Vector3.new(1, 1.3, 1)
	mesh.Parent = landmark
	local particles = Instance.new("ParticleEmitter")
	particles.Color = ColorSequence.new(colors.particle)
	particles.LightEmission = 1
	particles.Rate = 20
	particles.Lifetime = NumberRange.new(2, 4)
	particles.Speed = NumberRange.new(6, 12)
	particles.SpreadAngle = Vector2.new(30, 30)
	particles.EmissionDirection = Enum.NormalId.Top
	particles.Size = NumberSequence.new(0.6, 0)
	particles.Parent = landmark
end

-- A world past the islands, behind a gate you unlock with coins.
local function buildZone(zoneId: string)
	local zone = Config.Zones[zoneId]
	local colors = THEMES[zone.theme]
	local layout = Config.ZoneLayout(zoneId)
	local outward = layout.outward
	local radius = 55
	local center = layout.center
	-- The world faces its plaza: its front (local -Z) points back along the bridge.
	local cframe = CFrame.lookAt(center, layout.plaza)
	zoneSpots[zoneId] = cframe * CFrame.new(0, 6, -radius + 10) * CFrame.Angles(0, math.pi, 0)

	local model = Instance.new("Model")
	model.Name = zone.name
	model.Parent = worldFolder

	local ground =
		flatDisc(model, cframe, radius, 4, { Name = "Ground", Color = colors.ground, Material = colors.groundMaterial })
	local meshed = islandBody(model, cframe, radius, ground, colors.ground, colors.cloud, colors.groundMaterial)
	if meshed then
		for i = 1, 7 do
			local a = i / 7 * math.pi * 2 + 0.4
			addBoulder(
				model,
				cframe * CFrame.new(math.cos(a) * (radius - 6), 2, math.sin(a) * (radius - 6)),
				2 + (i % 3) * 0.8,
				colors.cloud
			)
		end
	end
	for i = 1, if meshed then 0 else 12 do
		local a = (i / 12) * math.pi * 2
		local size = radius * (0.45 + 0.12 * (i % 2))
		local distance = radius * (0.45 + 0.15 * (i % 3))
		newPart(model, {
			Name = "Cloud",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * size,
			Color = colors.cloud,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			CFrame = cframe * CFrame.new(math.cos(a) * distance, -size * 0.5 - 1, math.sin(a) * distance),
		})
	end
	decorate(model, zone.theme, cframe, radius, colors)

	local sign = invisiblePart(model, cframe * CFrame.new(0, 36, radius - 24))
	WorldService.MakeLabel(sign, zone.name:upper(), UDim2.fromOffset(420, 80), 500)

	-- This world's eggs, side by side
	local zoneEggs = {}
	for _, egg in Config.Eggs do
		if egg.zone == zoneId then
			table.insert(zoneEggs, egg)
		end
	end
	for i, egg in zoneEggs do
		local x = (i - (#zoneEggs + 1) / 2) * 26
		buildPublicEgg(model, egg, cframe * CFrame.new(x, 2, 0))
	end

	-- Bridge from the hub, with a glowing gate at the start
	local plazaEdge = layout.plaza + outward * 27 + Vector3.new(0, 1.5, 0)
	local zoneEdge = center - outward * (radius - 2) + Vector3.new(0, 1.5, 0)
	buildBridge(plazaEdge, zoneEdge, 12)

	-- A big portal on the bridge. Unlock it and it shatters (on your screen).
	local gatePosition = layout.gate + Vector3.new(0, 10, 0)
	local gateFrame = CFrame.lookAt(gatePosition, gatePosition + outward)
	local portal = Instance.new("Model")
	portal.Name = zone.name .. " Portal"
	portal.Parent = worldFolder
	for _, side in { -1, 1 } do
		newPart(portal, {
			Name = "Pillar",
			Size = Vector3.new(3, 20, 3),
			CFrame = gateFrame * CFrame.new(side * 8, 0, 0),
			Color = colors.cloud,
			Material = Enum.Material.Slate,
		})
		newPart(portal, {
			Name = "Trim",
			Size = Vector3.new(0.6, 18, 3.4),
			CFrame = gateFrame * CFrame.new(side * 6.6, 0, 0),
			Color = colors.gate,
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
	end
	newPart(portal, {
		Name = "Top",
		Size = Vector3.new(20, 3, 3.4),
		CFrame = gateFrame * CFrame.new(0, 11, 0),
		Color = colors.cloud,
		Material = Enum.Material.Slate,
	})
	local crest = newPart(portal, {
		Name = "Crest",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 4,
		CFrame = gateFrame * CFrame.new(0, 13.5, 0),
		Color = colors.gate,
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	local crestLight = Instance.new("PointLight")
	crestLight.Color = colors.gate
	crestLight.Range = 20
	crestLight.Parent = crest

	local gate = newPart(portal, {
		Name = "Gate",
		Size = Vector3.new(13, 19, 0.6),
		CFrame = gateFrame * CFrame.new(0, -0.5, 0),
		Color = colors.gate,
		Material = Enum.Material.ForceField,
	})
	gate:SetAttribute("ZoneGate", zoneId)
	local swirl = Instance.new("ParticleEmitter")
	swirl.Name = "Swirl"
	swirl.Color = ColorSequence.new(colors.gate, Color3.new(1, 1, 1))
	swirl.LightEmission = 1
	swirl.Rate = 25
	swirl.Lifetime = NumberRange.new(1, 1.5)
	swirl.Speed = NumberRange.new(0.5, 1.5)
	swirl.RotSpeed = NumberRange.new(-120, 120)
	swirl.Size = NumberSequence.new(1.2, 0)
	swirl.Parent = gate

	local gui = Instance.new("BillboardGui")
	gui.Name = "LockLabel"
	gui.Size = UDim2.fromOffset(280, 80)
	gui.StudsOffset = Vector3.new(0, 18, 0)
	gui.MaxDistance = 200
	gui.LightInfluence = 0
	gui.Parent = gate
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Size = UDim2.fromScale(1, 0.55)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.LuckiestGuy
	title.TextScaled = true
	title.TextColor3 = colors.gate
	title.TextStrokeTransparency = 0
	title.Text = "🔒 " .. zone.name:upper()
	title.Parent = gui
	local price = Instance.new("TextLabel")
	price.Name = "Price"
	price.Position = UDim2.fromScale(0, 0.55)
	price.Size = UDim2.fromScale(1, 0.45)
	price.BackgroundTransparency = 1
	price.Font = Enum.Font.FredokaOne
	price.TextScaled = true
	price.TextColor3 = Color3.fromRGB(255, 230, 120)
	price.TextStrokeTransparency = 0
	price.Text = "💰 " .. Format.Short(zone.unlockCost) .. " coins"
	price.Parent = gui

	local prompt = WorldService.MakePrompt(
		gate,
		"Unlock",
		"Unlock (" .. Format.Short(zone.unlockCost) .. ")",
		zone.name,
		"Everyone"
	)
	prompt.HoldDuration = 0.8
	prompt.MaxActivationDistance = 14
	prompt:SetAttribute("ZoneId", zoneId)
end

-- A soft sea of clouds far below, so you never see an empty void.
local function buildCloudSea()
	local seaY = Config.SkyHeight - 170
	newPart(worldFolder, {
		Name = "CloudSea",
		Size = Vector3.new(2048, 2, 2048),
		CFrame = CFrame.new(0, seaY, 0),
		Color = Color3.fromRGB(235, 242, 255),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
	})
	local random = Random.new(7)
	for _ = 1, 70 do
		local a = random:NextNumber() * math.pi * 2
		local d = random:NextNumber(60, 900)
		local size = random:NextNumber(50, 140)
		newPart(worldFolder, {
			Name = "SeaCloud",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(size * 1.6, size * 0.6, size),
			CFrame = CFrame.new(math.cos(a) * d, seaY + random:NextNumber(0, 40), math.sin(a) * d),
			Color = Color3.fromRGB(250, 252, 255),
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
		})
	end
end

-- The Moon Egg on the hub: it only glows (and works) at night.
local moonEgg: Model? = nil
local function buildMoonAltar()
	for _, egg in Config.Eggs do
		if egg.nightOnly then
			local angle = math.rad(90) -- south side of the hub, off the avenue
			local position = Vector3.new(math.cos(angle) * 32, Config.SkyHeight + 2, math.sin(angle) * 32)
			moonEgg = buildPublicEgg(worldFolder, egg, CFrame.lookAt(position, Vector3.new(0, position.Y, 0)))
		end
	end
end

local function setNight(isNight: boolean)
	Workspace:SetAttribute("IsNight", isNight)
	if moonEgg then
		for _, part in moonEgg:GetDescendants() do
			if part:IsA("BasePart") and part.Name ~= "Core" then
				part.Transparency = if isNight then 0 else 0.85
			end
		end
	end
end

function WorldService.IsNight(): boolean
	return Workspace:GetAttribute("IsNight") == true
end

-- Day lasts DaySeconds, night lasts NightSeconds. The sky moves smoothly.
local function startDayNight()
	task.spawn(function()
		while true do
			local dayEnds = Workspace:GetServerTimeNow() + Config.DaySeconds
			Workspace:SetAttribute("PhaseEndsAt", dayEnds)
			setNight(false)
			while Workspace:GetServerTimeNow() < dayEnds do
				local progress = 1 - (dayEnds - Workspace:GetServerTimeNow()) / Config.DaySeconds
				Lighting.ClockTime = 7 + progress * 10.5 -- 7:00 to 17:30
				task.wait(0.5)
			end

			local nightEnds = Workspace:GetServerTimeNow() + Config.NightSeconds
			Workspace:SetAttribute("PhaseEndsAt", nightEnds)
			setNight(true)
			while Workspace:GetServerTimeNow() < nightEnds do
				local progress = 1 - (nightEnds - Workspace:GetServerTimeNow()) / Config.NightSeconds
				Lighting.ClockTime = (18 + progress * 12.5) % 24 -- 18:00 to 6:30
				task.wait(0.5)
			end
		end
	end)
end

function WorldService.Init(_ctx)
	-- Remove the template's grey floor and spawn: this game happens in the sky.
	for _, name in { "Baseplate", "SpawnLocation" } do
		local leftover = Workspace:FindFirstChild(name)
		if leftover then
			leftover:Destroy()
		end
	end

	worldFolder = Instance.new("Folder")
	worldFolder.Name = "World"
	worldFolder.Parent = Workspace

	setupSky()
	buildHub()
	buildAvenue()
	for index = 1, Config.MaxIslands do
		buildIsland(index)
	end
	for zoneId in Config.Zones do
		buildZone(zoneId)
	end
	buildMoonAltar()
	buildCloudSea()
	startDayNight()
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
	island.sign.Text = ""
	island.model:SetAttribute("OwnerId", 0)
	for _, prompt in island.ownerPrompts do
		prompt:SetAttribute("OwnerId", 0)
	end
	WorldService.SetCapacity(island, Config.BaseSlots, nil)
end

-- Where the Travel buttons take you: "Home", "Hub", or a world you unlocked.
function WorldService.TeleportSpot(player: Player, target: string): CFrame?
	if target == "Home" then
		local island = ownerOf[player]
		return island and island.spawn.CFrame * CFrame.new(0, 4, 0)
	elseif target == "Hub" then
		local hub = worldFolder:FindFirstChild("Hub")
		local spawn = hub and hub:FindFirstChild("HubSpawn")
		return spawn and spawn.CFrame * CFrame.new(0, 4, 0)
	elseif Config.Zones[target] and player:GetAttribute("Unlocked_" .. target) then
		return zoneSpots[target]
	end
	return nil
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
