-- Builds the 3D model of a Puff, with its traits (ears, wings, crown...).
-- Used by the server for Puffs on islands, and by your screen for the
-- hatch animation and the Index.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local PuffModel = {}

local BLACK = Color3.fromRGB(25, 25, 35)

-- The cloud body made in Blender lives in ReplicatedStorage.PuffMeshes.Body.
-- MESH_SIZE is its size at scale 1. If it is missing, Puffs fall back to
-- the old body made of balls.
local MESH_SIZE = Vector3.new(2, 1.184, 1.24)
local MESH_SCALE = 0.8 -- times the Puff's size
local GOLD = Color3.fromRGB(255, 205, 60)

local function weld(base: BasePart, part: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = base
	w.Part1 = part
	w.Parent = part
end

-- silhouette = true makes an all-black shape (for Puffs you haven't found yet)
function PuffModel.Build(id: string, silhouette: boolean?)
	local info = Config.Puffs[id]
	local s = info.size
	local mainColor = if silhouette then BLACK else info.color
	local accent = if silhouette then BLACK else info.accent
	local material = if info.glow and not silhouette then Enum.Material.Glass else Enum.Material.SmoothPlastic

	local model = Instance.new("Model")
	model.Name = info.name
	model:SetAttribute("PuffId", id)

	local meshFolder = ReplicatedStorage:FindFirstChild("PuffMeshes")
	local template = meshFolder and meshFolder:FindFirstChild("Body")
	local m = s * MESH_SCALE
	local body: BasePart
	if template and template:IsA("MeshPart") then
		body = template:Clone()
		body.Size = MESH_SIZE * m
		body.PivotOffset = CFrame.new() -- the importer can leave a turned pivot
		if silhouette or material ~= Enum.Material.SmoothPlastic then
			-- No fluffy texture on the black "not found yet" shapes, and
			-- glowing Puffs keep their glassy look
			(body :: MeshPart).TextureID = ""
			local look = body:FindFirstChildOfClass("SurfaceAppearance")
			if look then
				look:Destroy()
			end
		end
	else
		template = nil
		local ballBody = Instance.new("Part")
		ballBody.Shape = Enum.PartType.Ball
		ballBody.Size = Vector3.one * s
		body = ballBody
	end
	body.Name = "Body"
	body.Color = mainColor
	body.Material = material
	body.Anchored = true
	body.CanCollide = false
	body.Massless = true
	body.CFrame = CFrame.new()
	body:SetAttribute("Main", true)
	body.Parent = model
	model.PrimaryPart = body

	local function add(
		name: string,
		shape: Enum.PartType,
		size: Vector3,
		color: Color3,
		offset: CFrame,
		mat: Enum.Material?
	)
		local part = Instance.new("Part")
		part.Name = name
		part.Shape = shape
		part.Size = size
		part.Color = color
		part.Material = mat or Enum.Material.SmoothPlastic
		part.Anchored = false
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.CFrame = body.CFrame * offset
		if color == mainColor and not silhouette then
			part:SetAttribute("Main", true)
		end
		weld(body, part)
		part.Parent = model
		return part
	end
	local function ball(name, size, color, offset, mat)
		return add(name, Enum.PartType.Ball, Vector3.one * size, color, offset, mat)
	end
	local function block(name, size, color, offset, mat)
		return add(name, Enum.PartType.Block, size, color, offset, mat)
	end
	local function cylinder(name, size, color, offset, mat)
		return add(name, Enum.PartType.Cylinder, size, color, offset, mat)
	end

	if template then
		-- The Blender body already is a cloud. Its face sits a bit low and
		-- these spots were measured on the mesh surface.
		if not silhouette then
			for _, side in { -1, 1 } do
				ball("Eye", m * 0.2, BLACK, CFrame.new(side * m * 0.17, -m * 0.03, -m * 0.55))
				ball(
					"Shine",
					m * 0.07,
					Color3.new(1, 1, 1),
					CFrame.new(side * m * 0.17 + m * 0.03, m * 0.01, -m * 0.63)
				)
				ball(
					"Cheek",
					m * 0.15,
					Color3.fromRGB(255, 140, 165),
					CFrame.new(side * m * 0.33, -m * 0.13, -m * 0.42)
				)
			end
			block("Mouth", Vector3.new(m * 0.14, m * 0.045, m * 0.05), BLACK, CFrame.new(0, -m * 0.15, -m * 0.6))
		end
	else
		-- Cloud-shaped body: fluffy side and bottom bumps
		ball("FluffLeft", s * 0.62, mainColor, CFrame.new(-s * 0.45, -s * 0.18, 0.05), material)
		ball("FluffRight", s * 0.62, mainColor, CFrame.new(s * 0.45, -s * 0.18, 0.05), material)
		ball("FluffBack", s * 0.6, mainColor, CFrame.new(0, -s * 0.12, s * 0.3), material)

		-- Face (front is -Z)
		if not silhouette then
			ball("EyeLeft", s * 0.17, BLACK, CFrame.new(-s * 0.17, s * 0.08, -s * 0.45))
			ball("EyeRight", s * 0.17, BLACK, CFrame.new(s * 0.17, s * 0.08, -s * 0.45))
			ball("ShineLeft", s * 0.06, Color3.new(1, 1, 1), CFrame.new(-s * 0.14, s * 0.13, -s * 0.53))
			ball("ShineRight", s * 0.06, Color3.new(1, 1, 1), CFrame.new(s * 0.2, s * 0.13, -s * 0.53))
			ball("CheekLeft", s * 0.13, Color3.fromRGB(255, 140, 165), CFrame.new(-s * 0.3, -s * 0.06, -s * 0.4))
			ball("CheekRight", s * 0.13, Color3.fromRGB(255, 140, 165), CFrame.new(s * 0.3, -s * 0.06, -s * 0.4))
			block("Mouth", Vector3.new(s * 0.12, s * 0.04, s * 0.04), BLACK, CFrame.new(0, -s * 0.08, -s * 0.49))
		end
	end

	local traits = {}
	for _, trait in info.traits do
		traits[trait] = true
	end

	if traits.ears then
		for _, side in { -1, 1 } do
			block(
				"Ear",
				Vector3.new(s * 0.18, s * 0.55, s * 0.12),
				mainColor,
				CFrame.new(side * s * 0.2, s * 0.62, 0) * CFrame.Angles(0, 0, -side * 0.2)
			)
			block(
				"EarInside",
				Vector3.new(s * 0.09, s * 0.4, s * 0.02),
				accent,
				CFrame.new(side * s * 0.2, s * 0.62, -s * 0.07) * CFrame.Angles(0, 0, -side * 0.2)
			)
		end
	end
	if traits.catEars then
		for _, side in { -1, 1 } do
			add(
				"CatEar",
				Enum.PartType.Wedge,
				Vector3.new(s * 0.08, s * 0.32, s * 0.28),
				accent,
				CFrame.new(side * s * 0.28, s * 0.47, 0)
					* CFrame.Angles(0, math.rad(90), 0)
					* CFrame.Angles(0, 0, side * 0.3)
			)
		end
	end
	if traits.horns then
		for _, side in { -1, 1 } do
			cylinder(
				"Horn",
				Vector3.new(s * 0.4, s * 0.12, s * 0.12),
				accent,
				CFrame.new(side * s * 0.25, s * 0.5, -s * 0.05) * CFrame.Angles(0, 0, math.rad(90) - side * 0.45)
			)
			ball("HornTip", s * 0.13, accent, CFrame.new(side * s * 0.33, s * 0.68, -s * 0.05))
		end
	end
	if traits.wings then
		local wingColor = if silhouette then BLACK else Color3.fromRGB(255, 255, 255)
		for _, side in { -1, 1 } do
			block(
				"Wing",
				Vector3.new(s * 0.75, s * 0.42, s * 0.06),
				wingColor,
				CFrame.new(side * s * 0.8, s * 0.15, s * 0.15) * CFrame.Angles(0, side * 0.5, side * 0.35)
			)
			block(
				"WingTip",
				Vector3.new(s * 0.45, s * 0.28, s * 0.06),
				accent,
				CFrame.new(side * s * 1.1, s * 0.32, s * 0.25) * CFrame.Angles(0, side * 0.5, side * 0.6)
			)
		end
	end
	if traits.crown then
		cylinder(
			"Crown",
			Vector3.new(s * 0.22, s * 0.45, s * 0.45),
			if silhouette then BLACK else GOLD,
			CFrame.new(0, s * 0.55, 0) * CFrame.Angles(0, 0, math.rad(90)),
			Enum.Material.Metal
		)
		for i = 0, 4 do
			local a = i / 5 * math.pi * 2
			ball(
				"CrownSpike",
				s * 0.1,
				if silhouette then BLACK else GOLD,
				CFrame.new(math.cos(a) * s * 0.2, s * 0.7, math.sin(a) * s * 0.2),
				Enum.Material.Metal
			)
		end
	end
	if traits.halo then
		cylinder(
			"Halo",
			Vector3.new(s * 0.05, s * 0.75, s * 0.75),
			if silhouette then BLACK else Color3.fromRGB(255, 240, 150),
			CFrame.new(0, s * 0.85, 0) * CFrame.Angles(0, 0, math.rad(90)),
			Enum.Material.Neon
		)
	end
	if traits.antenna then
		cylinder(
			"Antenna",
			Vector3.new(s * 0.5, s * 0.05, s * 0.05),
			mainColor,
			CFrame.new(0, s * 0.68, 0) * CFrame.Angles(0, 0, math.rad(90))
		)
		ball("AntennaBall", s * 0.18, accent, CFrame.new(0, s * 0.95, 0), Enum.Material.Neon)
	end
	if traits.spots then
		for i = 1, 4 do
			local a = i * 1.7
			ball(
				"Spot",
				s * 0.16,
				accent,
				CFrame.new(math.cos(a) * s * 0.35, s * 0.2 + (i % 2) * s * 0.1, math.sin(a) * s * 0.2 + s * 0.12)
			)
		end
	end
	if traits.tail then
		ball("Tail", s * 0.32, accent, CFrame.new(0, -s * 0.05, s * 0.6))
	end
	if traits.bow then
		ball("BowKnot", s * 0.12, accent, CFrame.new(s * 0.25, s * 0.45, -s * 0.15))
		for _, side in { -1, 1 } do
			block(
				"Bow",
				Vector3.new(s * 0.22, s * 0.16, s * 0.06),
				accent,
				CFrame.new(s * 0.25 + side * s * 0.14, s * 0.45, -s * 0.15) * CFrame.Angles(0, 0, side * 0.3)
			)
		end
	end
	if traits.shades and not silhouette then
		block("Shades", Vector3.new(s * 0.6, s * 0.14, s * 0.05), BLACK, CFrame.new(0, s * 0.1, -s * 0.5))
	end
	if traits.gem then
		add(
			"Gem",
			Enum.PartType.Block,
			Vector3.one * s * 0.16,
			accent,
			CFrame.new(0, s * 0.3, -s * 0.44) * CFrame.Angles(0, 0, math.rad(45)),
			Enum.Material.Neon
		)
	end

	if not silhouette then
		if traits.flame then
			local fire = Instance.new("Fire")
			fire.Color = accent
			fire.SecondaryColor = info.color
			fire.Size = s * 0.9
			fire.Heat = 6
			fire.Parent = body
		end
		if traits.frost or traits.stars or info.glow then
			local sparkles = Instance.new("ParticleEmitter")
			sparkles.Color = ColorSequence.new(if traits.frost then Color3.fromRGB(220, 240, 255) else accent)
			sparkles.LightEmission = 1
			sparkles.Rate = if info.glow then 10 else 5
			sparkles.Lifetime = NumberRange.new(0.8, 1.6)
			sparkles.Speed = NumberRange.new(1, 3)
			sparkles.SpreadAngle = Vector2.new(180, 180)
			sparkles.Size = NumberSequence.new(s * 0.12, 0)
			sparkles.Parent = body
		end
		if info.glow then
			local light = Instance.new("PointLight")
			light.Color = accent
			light.Range = s * 3
			light.Brightness = 1.5
			light.Parent = body
		end

		-- The rarer the Puff, the fancier it looks.
		local rank = table.find(Config.RarityOrder, info.rarity) or 1
		local rarityColor = Config.RarityColors[info.rarity]
		model:SetAttribute("Rank", rank)
		if rank >= 4 then
			-- Epic and up: a soft glowing aura
			local aura = Instance.new("ParticleEmitter")
			aura.Name = "Aura"
			aura.Color = ColorSequence.new(rarityColor)
			aura.LightEmission = 0.8
			aura.Rate = if rank >= 6 then 6 else 3
			aura.Lifetime = NumberRange.new(1, 1.5)
			aura.Speed = NumberRange.new(0)
			aura.LockedToPart = true
			aura.ZOffset = -1
			aura.Size = NumberSequence.new(s * 1.1, s * 1.8)
			aura.Transparency = NumberSequence.new(0.75, 1)
			aura.Parent = body
		end
		if rank >= 5 then
			-- Legendary and up: sparkles that circle around it
			local count = rank - 3
			for i = 1, count do
				local orbit = Instance.new("Attachment")
				orbit.Name = "Orbit"
				orbit:SetAttribute("Index", i)
				orbit:SetAttribute("Count", count)
				local a = i / count * math.pi * 2
				orbit.Position = Vector3.new(math.cos(a) * s * 0.95, 0, math.sin(a) * s * 0.95)
				local trail = Instance.new("ParticleEmitter")
				trail.Color = ColorSequence.new(if rank == 7 then Color3.new(1, 1, 1) else rarityColor)
				trail.LightEmission = 1
				trail.Rate = 30
				trail.Lifetime = NumberRange.new(0.5, 0.7)
				trail.Speed = NumberRange.new(0)
				trail.Size = NumberSequence.new(s * 0.14, 0)
				trail.Parent = orbit
				orbit.Parent = body
			end
		end
		if rank >= 8 then
			-- Divine and Celestial: shining light and rising god rays
			local shine = Instance.new("PointLight")
			shine.Color = rarityColor
			shine.Range = s * 5
			shine.Brightness = 3
			shine.Parent = body
			local rays = Instance.new("ParticleEmitter")
			rays.Name = "GodRays"
			rays.Color = ColorSequence.new(rarityColor, Color3.new(1, 1, 1))
			rays.LightEmission = 1
			rays.Rate = 8
			rays.Lifetime = NumberRange.new(1, 1.6)
			rays.Speed = NumberRange.new(4, 7)
			rays.EmissionDirection = Enum.NormalId.Top
			rays.SpreadAngle = Vector2.new(25, 25)
			rays.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.3, s * 0.35),
				NumberSequenceKeypoint.new(1, 0),
			})
			rays.Squash = NumberSequence.new(-2) -- long thin streaks
			rays.Parent = body
		end
		if rank == 6 or rank == 9 then
			model:SetAttribute("Rainbow", true)
		end
		if rank == 8 then
			model:SetAttribute("Shimmer", true)
		elseif rank == 9 then
			local stars = Instance.new("ParticleEmitter")
			stars.Name = "Starfall"
			stars.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), rarityColor)
			stars.LightEmission = 1
			stars.Rate = 14
			stars.Lifetime = NumberRange.new(1.5, 2.5)
			stars.Speed = NumberRange.new(1, 3)
			stars.SpreadAngle = Vector2.new(180, 180)
			stars.Size = NumberSequence.new(s * 0.18, 0)
			stars.RotSpeed = NumberRange.new(-180, 180)
			stars.Parent = body
		elseif rank == 7 then
			model:SetAttribute("Shimmer", true)
			local smoke = Instance.new("ParticleEmitter")
			smoke.Name = "SecretSmoke"
			smoke.Color = ColorSequence.new(Color3.fromRGB(120, 40, 200), Color3.fromRGB(20, 0, 40))
			smoke.LightEmission = 0.3
			smoke.Rate = 6
			smoke.Lifetime = NumberRange.new(1.2, 2)
			smoke.Speed = NumberRange.new(0.5, 1.5)
			smoke.SpreadAngle = Vector2.new(180, 180)
			smoke.Size = NumberSequence.new(s * 0.5, s * 1.2)
			smoke.Transparency = NumberSequence.new(0.5, 1)
			smoke.ZOffset = -2
			smoke.Parent = body
		end
	end

	return model
end

local function sparkles(body: BasePart, color: ColorSequence, rate: number, size: number)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "MutationSparkles"
	emitter.Color = color
	emitter.LightEmission = 1
	emitter.Rate = rate
	emitter.Lifetime = NumberRange.new(0.6, 1.1)
	emitter.Speed = NumberRange.new(0.5, 2)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, size),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.RotSpeed = NumberRange.new(-200, 200)
	emitter.Parent = body
	return emitter
end

-- The fluffy texture hides special materials (Foil, Glass), so those
-- Puffs drop it.
local function dropTexture(part: BasePart)
	local look = part:FindFirstChildOfClass("SurfaceAppearance")
	if look then
		look:Destroy()
	end
end

-- Gives a Puff its size and mutation: scales it and changes its look.
function PuffModel.Decorate(model: Model, size: string?, mutation: string?)
	local body = model.PrimaryPart
	if not body then
		return
	end
	local sizeInfo = Config.Sizes[size or "Normal"]
	if sizeInfo and sizeInfo.scale ~= 1 then
		model:ScaleTo(sizeInfo.scale)
	end
	model:SetAttribute("Size", size or "Normal")
	local mutationInfo = mutation and Config.Mutations[mutation]
	if not mutationInfo then
		return
	end
	model:SetAttribute("Mutation", mutation)
	local s = body.Size.X * 0.5
	local mains = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part:GetAttribute("Main") then
			table.insert(mains, part)
		end
	end
	if mutation == "Golden" then
		for _, part in mains do
			part.Color = part.Color:Lerp(mutationInfo.color, 0.75)
			part.Material = Enum.Material.Foil
			dropTexture(part)
			part.Reflectance = 0.15
		end
		sparkles(body, ColorSequence.new(Color3.fromRGB(255, 240, 150), mutationInfo.color), 8, s * 0.3)
	elseif mutation == "Diamond" then
		for _, part in mains do
			part.Color = Color3.fromRGB(190, 245, 255)
			part.Material = Enum.Material.Glass
			dropTexture(part)
			part.Reflectance = 0.35
			part.Transparency = 0.1
		end
		sparkles(body, ColorSequence.new(Color3.new(1, 1, 1), mutationInfo.color), 12, s * 0.25)
	elseif mutation == "Rainbow" then
		model:SetAttribute("Rainbow", true)
		sparkles(
			body,
			ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)),
				ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 240, 90)),
				ColorSequenceKeypoint.new(0.66, Color3.fromRGB(90, 220, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 90, 255)),
			}),
			14,
			s * 0.3
		)
	elseif mutation == "Void" then
		for _, part in mains do
			part.Color = Color3.fromRGB(45, 20, 80)
		end
		local light = Instance.new("PointLight")
		light.Color = mutationInfo.color
		light.Range = s * 6
		light.Brightness = 2
		light.Parent = body
		local smoke = Instance.new("ParticleEmitter")
		smoke.Name = "VoidSmoke"
		smoke.Color = ColorSequence.new(mutationInfo.color, Color3.fromRGB(10, 0, 30))
		smoke.LightEmission = 0.5
		smoke.Rate = 10
		smoke.Lifetime = NumberRange.new(1, 1.6)
		smoke.Speed = NumberRange.new(0.5, 1.5)
		smoke.SpreadAngle = Vector2.new(180, 180)
		smoke.Size = NumberSequence.new(s * 0.6, s * 1.4)
		smoke.Transparency = NumberSequence.new(0.4, 1)
		smoke.ZOffset = -2
		smoke.Parent = body
		sparkles(body, ColorSequence.new(Color3.fromRGB(220, 160, 255)), 8, s * 0.25)
	end
end

return PuffModel
