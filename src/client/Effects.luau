-- Juicy screen effects: the egg hatch animation and "+coins" pop-ups.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Format = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Format"))
local PuffModel = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PuffModel"))

local Effects = {}

local player = Players.LocalPlayer
local FONT = Enum.Font.FredokaOne

local screen = Instance.new("ScreenGui")
screen.Name = "CloudSnatchersEffects"
screen.ResetOnSpawn = false
screen.DisplayOrder = 10
screen.IgnoreGuiInset = true
screen.Parent = player:WaitForChild("PlayerGui")

local function label(props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = FONT
	l.TextScaled = true
	l.TextColor3 = Color3.new(1, 1, 1)
	for k, v in props do
		(l :: any)[k] = v
	end
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.fromRGB(20, 20, 40)
	stroke.Parent = l
	return l
end

------------------------------------------------------------------
-- Hatch animation
------------------------------------------------------------------
local queue = {}
local playing = false

-- Shows a 3D model in a ViewportFrame with its own camera.
local function viewport(parent: Instance, model: Model, distance: number)
	local frame = Instance.new("ViewportFrame")
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromScale(1, 1)
	frame.Ambient = Color3.fromRGB(200, 200, 210)
	frame.LightColor = Color3.new(1, 1, 1)
	frame.LightDirection = Vector3.new(-1, -1, -1)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 40
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 0.6, -distance), Vector3.new(0, 0, 0))
	camera.Parent = frame
	frame.CurrentCamera = camera
	model:PivotTo(CFrame.new())
	model.Parent = frame
	frame.Parent = parent
	return frame, camera
end

local function playHatch(eggId: string, puffId: string, isNew: boolean)
	local egg = Config.GetEgg(eggId)
	local info = Config.Puffs[puffId]
	local rarityColor = Config.RarityColors[info.rarity]

	local dim = Instance.new("Frame")
	dim.Size = UDim2.fromScale(1, 1)
	dim.BackgroundColor3 = Color3.new(0, 0, 0)
	dim.BackgroundTransparency = 1
	dim.Parent = screen
	TweenService:Create(dim, TweenInfo.new(0.25), { BackgroundTransparency = 0.45 }):Play()

	local stage = Instance.new("Frame")
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.Position = UDim2.fromScale(0.5, 0.45)
	stage.Size = UDim2.fromScale(0.5, 0.6)
	stage.BackgroundTransparency = 1
	stage.Parent = dim
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = stage

	-- Spinning light rays behind everything
	local rays = Instance.new("Frame")
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromScale(0.5, 0.5)
	rays.Size = UDim2.fromScale(1.2, 1.2)
	rays.BackgroundTransparency = 1
	rays.Parent = stage
	for i = 0, 5 do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromScale(0.12, 1)
		ray.Rotation = i * 30
		ray.BorderSizePixel = 0
		ray.BackgroundColor3 = egg.color
		ray.BackgroundTransparency = 0.7
		ray.Parent = rays
	end

	-- The egg
	local eggModel = Instance.new("Model")
	local eggPart = Instance.new("Part")
	eggPart.Shape = Enum.PartType.Ball
	eggPart.Size = Vector3.new(3, 3.8, 3)
	eggPart.Color = egg.color
	eggPart.Material = Enum.Material.SmoothPlastic
	eggPart.Anchored = true
	eggPart.Parent = eggModel
	local stripe = Instance.new("Part")
	stripe.Shape = Enum.PartType.Cylinder
	stripe.Size = Vector3.new(0.4, 3.05, 3.05)
	stripe.CFrame = CFrame.Angles(0, 0, math.rad(90))
	stripe.Color = Color3.new(1, 1, 1)
	stripe.Anchored = true
	stripe.Parent = eggModel
	eggModel.PrimaryPart = eggPart
	local eggView, eggCamera = viewport(stage, eggModel, 11)

	local title = label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.95),
		Size = UDim2.fromScale(1.4, 0.12),
		Text = "Hatching " .. egg.name .. "...",
		Parent = stage,
	})

	-- Shake, faster and faster
	local start = os.clock()
	local connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		rays.Rotation += 0.6
		local strength = math.min(t / 1.6, 1)
		local wobble = math.sin(t * (10 + t * 18)) * 0.35 * strength
		eggModel:PivotTo(CFrame.Angles(0, t * 0.8, wobble))
	end)
	task.wait(1.8)

	-- Flash!
	local flash = Instance.new("Frame")
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = Color3.new(1, 1, 1)
	flash.BackgroundTransparency = 0
	flash.ZIndex = 5
	flash.Parent = screen
	TweenService:Create(flash, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
	eggView:Destroy()
	local _ = eggCamera

	-- The Puff appears, spinning
	for _, ray in rays:GetChildren() do
		ray.BackgroundColor3 = rarityColor
		ray.BackgroundTransparency = 0.55
	end
	local puff = PuffModel.Build(puffId)
	local view = viewport(stage, puff, info.size * 3.4)
	view.Size = UDim2.fromScale(0.2, 0.2)
	view.Position = UDim2.fromScale(0.4, 0.4)
	TweenService:Create(
		view,
		TweenInfo.new(0.45, Enum.EasingStyle.Back),
		{ Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0, 0) }
	):Play()

	title.Text = info.name
	title.TextColor3 = rarityColor
	local rarityLabel = label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 1.07),
		Size = UDim2.fromScale(1.2, 0.08),
		Text = info.rarity .. "  |  +" .. Format.Short(info.income) .. " coins/s",
		Parent = stage,
	})
	if isNew then
		local newTag = label({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0.05),
			Size = UDim2.fromScale(0.5, 0.12),
			Rotation = -8,
			Text = "NEW!",
			TextColor3 = Color3.fromRGB(255, 230, 60),
			Parent = stage,
		})
		local _ = newTag
	end

	local spinStart = os.clock()
	connection:Disconnect()
	connection = RunService.RenderStepped:Connect(function()
		rays.Rotation += 0.6
		puff:PivotTo(CFrame.Angles(0, math.sin((os.clock() - spinStart) * 1.5) * 0.6, 0))
	end)

	task.wait(2.2)
	connection:Disconnect()
	TweenService:Create(dim, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
	for _, d in dim:GetDescendants() do
		if d:IsA("TextLabel") then
			TweenService:Create(d, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
		end
	end
	task.wait(0.3)
	dim:Destroy()
	flash:Destroy()
	local __ = rarityLabel
end

function Effects.QueueHatch(eggId: string, puffId: string, isNew: boolean)
	table.insert(queue, { eggId, puffId, isNew })
	if playing then
		return
	end
	playing = true
	while #queue > 0 do
		local item = table.remove(queue, 1)
		playHatch(item[1], item[2], item[3])
	end
	playing = false
end

------------------------------------------------------------------
-- "+coins" pop-ups next to the coin counter
------------------------------------------------------------------
function Effects.CoinPop(amount: number)
	if amount <= 0 then
		return
	end
	local camera = Workspace.CurrentCamera
	local scale = math.clamp(camera.ViewportSize.Y / 900, 0.55, 1.3)
	local pop = label({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, (300 + math.random(0, 40)) * scale, 1, -90 * scale),
		Size = UDim2.fromOffset(180 * scale, 40 * scale),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(140, 255, 140),
		Text = "+" .. Format.Short(amount),
		Parent = screen,
	})
	TweenService:Create(pop, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = pop.Position - UDim2.fromOffset(0, 60 * scale),
		TextTransparency = 1,
	}):Play()
	task.delay(0.9, function()
		pop:Destroy()
	end)
end

return Effects
