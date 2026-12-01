-- Builds an egg from the egg pieces made in Blender (top and bottom shell
-- split along a zigzag crack, plus spots), or a plain ball if the place
-- doesn't have them. Used for the eggs on stands and the hatch animation.
--
-- The pieces live in ReplicatedStorage.WorldMeshes at the size of an egg
-- 2 studs tall. Each one has an "EggOffset" attribute: where its middle sits
-- from the egg's middle.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EggModel = {}

local PIECES = { "EggBottom", "EggTop", "EggSpotsBottom", "EggSpotsTop" }
local WHITE = Color3.new(1, 1, 1)

local function setup(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
end

-- Returns the egg model. Its PrimaryPart "Core" is an invisible part in the
-- middle of the egg. Pieces are named EggTop, EggBottom, EggSpotsTop and
-- EggSpotsBottom (only EggBottom when the Blender pieces are missing).
function EggModel.Build(color: Color3, height: number, material: Enum.Material?): Model
	local model = Instance.new("Model")
	model.Name = "Egg"
	local core = Instance.new("Part")
	core.Name = "Core"
	core.Size = Vector3.one * 0.2
	core.Transparency = 1
	core.CFrame = CFrame.new()
	setup(core)
	core.Parent = model
	model.PrimaryPart = core

	local folder = ReplicatedStorage:FindFirstChild("WorldMeshes")
	local scale = height / 2
	local built = false
	if folder and folder:FindFirstChild("EggBottom") then
		for _, name in PIECES do
			local template = folder:FindFirstChild(name)
			if template and template:IsA("MeshPart") then
				local part = template:Clone()
				part.Size = template.Size * scale
				part.PivotOffset = CFrame.new()
				local offset = template:GetAttribute("EggOffset")
				part.CFrame = CFrame.new(if typeof(offset) == "Vector3" then offset * scale else Vector3.zero)
				local spots = string.find(name, "Spots") ~= nil
				part.Color = if spots then color:Lerp(WHITE, 0.7) else color
				part.Material = material or Enum.Material.SmoothPlastic
				setup(part)
				part.Parent = model
				built = true
			end
		end
	end
	if not built then
		local ball = Instance.new("Part")
		ball.Name = "EggBottom"
		ball.Shape = Enum.PartType.Ball
		ball.Size = Vector3.one * height * 0.85
		ball.Color = color
		ball.Material = material or Enum.Material.SmoothPlastic
		ball.CFrame = CFrame.new()
		setup(ball)
		ball.Parent = model
	end
	return model
end

-- The round stand an egg sits on, or nil if the place doesn't have it.
function EggModel.Stand(size: Vector3, color: Color3): MeshPart?
	local folder = ReplicatedStorage:FindFirstChild("WorldMeshes")
	local template = folder and folder:FindFirstChild("EggStand")
	if not template or not template:IsA("MeshPart") then
		return nil
	end
	local part = template:Clone()
	part.Size = size
	part.PivotOffset = CFrame.new()
	part.Color = color
	part.Anchored = true
	return part
end

return EggModel
