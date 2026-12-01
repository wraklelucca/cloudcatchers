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
	-- "Golden" is the prize from the Golden Puff event, not a real egg
	local egg = Config.GetEgg(eggId) or { name = "Golden Puff", color = Color3.fromRGB(255, 205, 60) }
	local info = Config.Puffs[puffId]
	local rarityColor = Config.RarityColors[info.rarity]
	local rank = table.find(Config.RarityOrder, info.rarity) or 1
	local big = rank >= 5 -- Legendary and up get the big show
	local rainbow = rank == 6 or rank == 9
	local rayCount = if big then 12 else 6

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
	for i = 0, rayCount - 1 do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromScale(0.12, 1)
		ray.Rotation = i * 180 / rayCount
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
		Text = if eggId == "Golden" then "Opening the Golden Puff..." else "Hatching " .. egg.name .. "...",
		Parent = stage,
	})

	-- Shake, faster and faster. Rare Puffs make the egg shake longer and
	-- start glowing in the rarity's color, so you know something good is coming.
	local shakeTime = if big then 2.9 else 1.8
	local start = os.clock()
	local connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		rays.Rotation += if big then 1.2 else 0.6
		local strength = math.min(t / (shakeTime - 0.2), 1)
		local wobble = math.sin(t * (10 + t * 18)) * 0.35 * strength
		eggModel:PivotTo(CFrame.Angles(0, t * 0.8, wobble))
		if big and t > 1.4 then
			local glow = math.min((t - 1.4) / 1.2, 1)
			eggPart.Color = egg.color:Lerp(rarityColor, glow)
			eggPart.Material = Enum.Material.Neon
			for _, ray in rays:GetChildren() do
				ray.BackgroundColor3 = rarityColor
			end
			stage.Position = UDim2.new(0.5, math.random(-4, 4) * glow, 0.45, math.random(-4, 4) * glow)
		end
	end)
	task.wait(shakeTime)
	stage.Position = UDim2.fromScale(0.5, 0.45)

	-- Flash!
	local flash = Instance.new("Frame")
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = if big then rarityColor:Lerp(Color3.new(1, 1, 1), 0.4) else Color3.new(1, 1, 1)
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
			-- On big hatches the rarity banner takes the top, so NEW! moves aside
			Position = if big then UDim2.fromScale(0.95, 0.3) else UDim2.fromScale(0.5, 0.05),
			Size = UDim2.fromScale(0.5, 0.12),
			Rotation = if big then 12 else -8,
			Text = "NEW!",
			TextColor3 = Color3.fromRGB(255, 230, 60),
			Parent = stage,
		})
		local _ = newTag
	end

	if big then
		-- Huge rarity banner that punches in
		local banner = label({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, -0.02),
			Size = UDim2.fromScale(2.4, 0.4),
			Rotation = -6,
			Text = string.upper(info.rarity) .. string.rep("!", math.min(rank - 4, 3)),
			TextColor3 = rarityColor,
			Parent = stage,
		})
		local scale = Instance.new("UIScale")
		scale.Scale = 3
		scale.Parent = banner
		TweenService:Create(scale, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 0.5 }):Play()
		-- Confetti rain
		for _ = 1, 30 + (rank - 5) * 20 do
			local bit = Instance.new("Frame")
			bit.BorderSizePixel = 0
			bit.Size = UDim2.fromOffset(math.random(8, 16), math.random(12, 22))
			bit.Position = UDim2.fromScale(math.random(), -0.05 - math.random() * 0.3)
			bit.Rotation = math.random(0, 360)
			bit.BackgroundColor3 = if rainbow
				then Color3.fromHSV(math.random(), 0.6, 1)
				else rarityColor:Lerp(Color3.new(1, 1, 1), math.random() * 0.5)
			bit.ZIndex = 4
			bit.Parent = dim
			TweenService
				:Create(bit, TweenInfo.new(1.6 + math.random() * 1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Position = UDim2.fromScale(bit.Position.X.Scale + (math.random() - 0.5) * 0.2, 1.1),
					Rotation = bit.Rotation + math.random(-360, 360),
				})
				:Play()
		end
	end

	local spinStart = os.clock()
	connection:Disconnect()
	connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - spinStart
		rays.Rotation += if big then 1.2 else 0.6
		if rainbow then
			for i, ray in rays:GetChildren() do
				ray.BackgroundColor3 = Color3.fromHSV((t * 0.4 + i / rayCount) % 1, 0.6, 1)
			end
		end
		if big then
			puff:PivotTo(CFrame.new(0, math.sin(t * 2) * 0.3, 0) * CFrame.Angles(0, t * 1.4, 0))
			if t < 0.5 then
				stage.Position = UDim2.new(0.5, math.random(-8, 8), 0.45, math.random(-8, 8))
			else
				stage.Position = UDim2.fromScale(0.5, 0.45)
			end
		else
			puff:PivotTo(CFrame.Angles(0, math.sin(t * 1.5) * 0.6, 0))
		end
	end)

	task.wait(if big then 3.4 else 2.2)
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

------------------------------------------------------------------
-- World effects sent by the server (Remotes.Fx)
------------------------------------------------------------------
local Debris = game:GetService("Debris")

local function fxAnchor(position: Vector3)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.CFrame = CFrame.new(position)
	part.Parent = Workspace
	return part
end

local function burstParticles(parent: Instance, color: Color3, count: number, speed: number, size: number)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	emitter.LightEmission = 1
	emitter.Rate = 0
	emitter.Speed = NumberRange.new(speed * 0.6, speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Lifetime = NumberRange.new(0.5, 1)
	emitter.Drag = 3
	emitter.RotSpeed = NumberRange.new(-200, 200)
	emitter.Size = NumberSequence.new(size, 0)
	emitter.Parent = parent
	emitter:Emit(count)
	return emitter
end

-- A flat glowing ring that grows and fades
local function ring(position: Vector3, color: Color3, radius: number, time: number)
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Transparency = 0.2
	part.Size = Vector3.new(0.4, 2, 2)
	part.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	part.Parent = Workspace
	TweenService:Create(part, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.2, radius * 2, radius * 2),
		Transparency = 1,
	}):Play()
	Debris:AddItem(part, time)
end

local shakeUntil = 0
local shakeStrength = 0
RunService:BindToRenderStep("CloudShake", Enum.RenderPriority.Camera.Value + 1, function()
	local left = shakeUntil - os.clock()
	if left > 0 then
		local camera = Workspace.CurrentCamera
		local power = shakeStrength * math.min(left * 3, 1)
		camera.CFrame *= CFrame.Angles(
			(math.random() - 0.5) * power,
			(math.random() - 0.5) * power,
			(math.random() - 0.5) * power * 0.5
		)
	end
end)

local function shake(time: number, strength: number)
	if os.clock() > shakeUntil then
		shakeStrength = strength
	else
		shakeStrength = math.max(shakeStrength, strength)
	end
	shakeUntil = math.max(shakeUntil, os.clock() + time)
end

local function nearCamera(position: Vector3, distance: number)
	return (Workspace.CurrentCamera.CFrame.Position - position).Magnitude < distance
end

-- The world-unlock cinematic: look at the portal, it shatters, then the
-- camera flies over the bridge to show off the new world.
local function playUnlock(zoneId: string)
	local zone = Config.Zones[zoneId]
	if not zone then
		return
	end
	local camera = Workspace.CurrentCamera
	local angle = math.rad(zone.angle)
	local outward = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local up = Vector3.new(0, 1, 0)
	local gatePosition = outward * Config.GateDistance + up * (Config.SkyHeight + 10)
	local zoneCenter = outward * Config.ZoneDistance + up * Config.SkyHeight
	local color = Config.RarityColors.Legendary

	local function fly(cframe: CFrame, time: number)
		local tween = TweenService:Create(
			camera,
			TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
			{ CFrame = cframe }
		)
		tween:Play()
		tween.Completed:Wait()
	end

	local previousType = camera.CameraType
	camera.CameraType = Enum.CameraType.Scriptable
	fly(CFrame.lookAt(gatePosition - outward * 28 + up * 6, gatePosition), 0.9)

	-- Shatter! Glass shards burst out of the portal
	for _ = 1, 26 do
		local shard = Instance.new("Part")
		shard.Anchored = true
		shard.CanCollide = false
		shard.CanQuery = false
		shard.CanTouch = false
		shard.Material = Enum.Material.Neon
		shard.Color = color:Lerp(Color3.new(1, 1, 1), math.random() * 0.6)
		shard.Size = Vector3.new(math.random() * 2 + 0.6, math.random() * 2 + 0.6, 0.3)
		local start = gatePosition + Vector3.new((math.random() - 0.5) * 12, (math.random() - 0.5) * 16, 0)
		shard.CFrame = CFrame.new(start) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		shard.Parent = Workspace
		local goal = start
			+ outward * math.random(10, 30)
			+ Vector3.new((math.random() - 0.5) * 30, math.random(-10, 14), (math.random() - 0.5) * 30)
		TweenService:Create(shard, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(goal) * CFrame.Angles(math.random() * 9, math.random() * 9, math.random() * 9),
			Transparency = 1,
		}):Play()
		Debris:AddItem(shard, 1.2)
	end
	local anchor = fxAnchor(gatePosition)
	burstParticles(anchor, color, 50, 35, 2)
	Debris:AddItem(anchor, 2)
	shake(0.5, 0.06)
	local flash = Instance.new("Frame")
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = Color3.new(1, 1, 1)
	flash.ZIndex = 5
	flash.Parent = screen
	TweenService:Create(flash, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
	Debris:AddItem(flash, 0.6)
	task.wait(0.5)

	-- Fly over the bridge to the new world
	fly(CFrame.lookAt(zoneCenter - outward * 75 + up * 40, zoneCenter + up * 4), 2.4)
	local banner = label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.25),
		Size = UDim2.fromScale(0.8, 0.14),
		Text = string.upper(zone.name) .. " UNLOCKED!",
		TextColor3 = color,
		Parent = screen,
	})
	local scale = Instance.new("UIScale")
	scale.Scale = 2.5
	scale.Parent = banner
	TweenService:Create(scale, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	for _ = 1, 50 do
		local bit = Instance.new("Frame")
		bit.BorderSizePixel = 0
		bit.Size = UDim2.fromOffset(math.random(8, 16), math.random(12, 22))
		bit.Position = UDim2.fromScale(math.random(), -0.05 - math.random() * 0.3)
		bit.Rotation = math.random(0, 360)
		bit.BackgroundColor3 = Color3.fromHSV(math.random(), 0.6, 1)
		bit.Parent = screen
		TweenService
			:Create(bit, TweenInfo.new(1.6 + math.random() * 1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = UDim2.fromScale(bit.Position.X.Scale, 1.1),
				Rotation = bit.Rotation + math.random(-360, 360),
			})
			:Play()
		Debris:AddItem(bit, 3.2)
	end
	task.wait(2)
	TweenService:Create(banner, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
	Debris:AddItem(banner, 0.5)

	-- And back to you
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		local back = head.Position - outward * 14 + up * 6
		fly(CFrame.lookAt(back, head.Position), 1.1)
	end
	camera.CameraType = if previousType == Enum.CameraType.Scriptable then Enum.CameraType.Custom else previousType
end

function Effects.Play(kind: string, position: Vector3, color: Color3?, size: number?, extra: any?)
	if kind == "Unlock" and type(extra) == "string" then
		task.spawn(playUnlock, extra)
		return
	end
	if typeof(position) ~= "Vector3" then
		return
	end
	local tint = color or Color3.new(1, 1, 1)
	local amount = size or 6
	if kind == "Shake" then
		shake(amount, 0.06)
	elseif kind == "Hit" then
		local anchor = fxAnchor(position)
		burstParticles(anchor, tint, 18, 22, 1.2)
		ring(position - Vector3.new(0, 2, 0), tint, amount, 0.35)
		Debris:AddItem(anchor, 1.2)
	elseif kind == "Burst" then
		local anchor = fxAnchor(position)
		burstParticles(anchor, tint, 30, 18, 1.5)
		ring(position, tint, amount, 0.5)
		Debris:AddItem(anchor, 1.5)
	elseif kind == "Shockwave" then
		local anchor = fxAnchor(position)
		burstParticles(anchor, tint, 60, 40, 2.5)
		ring(position - Vector3.new(0, 2, 0), tint, amount, 0.8)
		ring(position - Vector3.new(0, 2, 0), Color3.new(1, 1, 1), amount * 0.6, 0.6)
		Debris:AddItem(anchor, 2)
		if nearCamera(position, 150) then
			shake(0.6, 0.05)
		end
	elseif kind == "Fireworks" then
		for i = 1, 7 do
			task.delay(i * 0.18, function()
				local hue = math.random()
				local spark = Color3.fromHSV(hue, 0.7, 1)
				local rocket = fxAnchor(position)
				rocket.Transparency = 0
				rocket.Shape = Enum.PartType.Ball
				rocket.Material = Enum.Material.Neon
				rocket.Color = spark
				local goal = position + Vector3.new(math.random(-14, 14), math.random(20, 32), math.random(-14, 14))
				local flight = TweenService:Create(
					rocket,
					TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ CFrame = CFrame.new(goal) }
				)
				flight:Play()
				flight.Completed:Wait()
				rocket.Transparency = 1
				burstParticles(rocket, spark, 40, 28, 1.6)
				Debris:AddItem(rocket, 1.5)
			end)
		end
	end
end

return Effects
