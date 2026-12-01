-- Builds the 3D model of a Puff, with its traits (ears, wings, crown...).
-- Used by the server for Puffs on islands, and by your screen for the
-- hatch animation and the Index.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local PuffModel = {}

local BLACK = Color3.fromRGB(25, 25, 35)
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

	local body = Instance.new("Part")
	body.Name = "Body"
	body.Shape = Enum.PartType.Ball
	body.Size = Vector3.one * s
	body.Color = mainColor
	body.Material = material
	body.Anchored = true
	body.CanCollide = false
	body.Massless = true
	body.TopSurface = Enum.SurfaceType.Smooth
	body.BottomSurface = Enum.SurfaceType.Smooth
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
	end

	return model
end

return PuffModel
