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

	-- Egg machines (only the normal eggs; world and night eggs live elsewhere)
	local islandEggs = {}
	for _, egg in Config.Eggs do
		if not egg.zone and not egg.nightOnly then
			table.insert(islandEggs, egg)
		end
	end
	for i, egg in islandEggs do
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
	island.sign = WorldService.MakeLabel(signAnchor, "", UDim2.fromOffset(320, 60), 300)

	-- Bridge from the hub to the front of this island
	local hubEdge = outward * (Config.HubRadius - 2) + Vector3.new(0, Config.SkyHeight + 1.5, 0)
	local islandEdge = center - outward * (Config.IslandRadius - 2) + Vector3.new(0, 1.5, 0)
	buildBridge(hubEdge, islandEdge)

	table.insert(WorldService.Islands, island)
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
	local eggPart = newPart(parent, {
		Name = "Egg",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(5, 5, 5),
		CFrame = cframe * CFrame.new(0, 6.5, 0),
		Color = egg.color,
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	local light = Instance.new("PointLight")
	light.Color = egg.color
	light.Range = 16
	light.Brightness = 2
	light.Parent = eggPart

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
	return eggPart, label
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
	local angle = math.rad(zone.angle)
	local outward = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local radius = 55
	local center = outward * Config.ZoneDistance + Vector3.new(0, Config.SkyHeight, 0)
	local cframe = CFrame.lookAt(center, Vector3.new(0, Config.SkyHeight, 0))

	local model = Instance.new("Model")
	model.Name = zone.name
	model.Parent = worldFolder

	flatDisc(model, cframe, radius, 4, { Name = "Ground", Color = colors.ground, Material = colors.groundMaterial })
	for i = 1, 12 do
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
		local x = (i - (#zoneEggs + 1) / 2) * 16
		buildPublicEgg(model, egg, cframe * CFrame.new(x, 2, 0))
	end

	-- Bridge from the hub, with a glowing gate at the start
	local hubEdge = outward * (Config.HubRadius - 2) + Vector3.new(0, Config.SkyHeight + 1.5, 0)
	local zoneEdge = center - outward * (radius - 2) + Vector3.new(0, 1.5, 0)
	buildBridge(hubEdge, zoneEdge)

	local gatePosition = outward * (Config.HubRadius + 6) + Vector3.new(0, Config.SkyHeight + 8, 0)
	local gate = newPart(worldFolder, {
		Name = zone.name .. " Gate",
		Size = Vector3.new(12, 12, 1),
		CFrame = CFrame.lookAt(gatePosition, gatePosition + outward),
		Color = colors.gate,
		Material = Enum.Material.ForceField,
	})
	gate:SetAttribute("ZoneGate", zoneId)
	local gateLabel = invisiblePart(worldFolder, gate.CFrame * CFrame.new(0, 9, 0))
	WorldService.MakeLabel(
		gateLabel,
		zone.name .. "\nUnlock: " .. Format.Short(zone.unlockCost) .. " coins",
		UDim2.fromOffset(260, 70),
		150
	)
	local prompt = WorldService.MakePrompt(gate, "Unlock", "Unlock", zone.name, "Everyone")
	prompt.HoldDuration = 0.6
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
local moonEgg: BasePart? = nil
local function buildMoonAltar()
	for _, egg in Config.Eggs do
		if egg.nightOnly then
			local angle = math.rad(165) -- between two bridges
			local position = Vector3.new(math.cos(angle) * 32, Config.SkyHeight + 2, math.sin(angle) * 32)
			moonEgg = buildPublicEgg(worldFolder, egg, CFrame.lookAt(position, Vector3.new(0, position.Y, 0)))
		end
	end
end

local function setNight(isNight: boolean)
	Workspace:SetAttribute("IsNight", isNight)
	if moonEgg then
		moonEgg.Transparency = if isNight then 0 else 0.85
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
	for index = 1, Config.MaxIslands do
		buildIsland(index, (index - 1) / Config.MaxIslands * math.pi * 2)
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
