-- Juicy effects: the egg hatch animation, "+coins" pop-ups, world-unlock
-- cinematic and the effects the server sends (hits, bursts, fireworks).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Format = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Format"))
local PuffModel = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PuffModel"))
local EggModel = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("EggModel"))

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
-- The screen blinks to a little "hatch stage" high in the sky (only on your
-- screen): the egg drops in, shakes harder and harder, cracks open (the top
-- flies off) and the Puff pops out. Being in the 3D world means particles,
-- lights and neon glow work, it costs far less than a ViewportFrame, and
-- nothing on the map can get in front of the egg.
-- One egg at a time: the server won't let you open the next one until this
-- one has cracked. Click (or tap) to skip the reveal.
------------------------------------------------------------------
local queue = {}
local playing = false
local skipReveal = false

local DROP = 0.3
local SHAKE = 1.2
local SHAKE_BIG = 2.3 -- Legendary and up: longer, glowing build-up
local REVEAL = 2.4
local REVEAL_BIG = 3.4
local EGG_DISTANCE = 6 -- studs in front of the camera
local STAGE = CFrame.new(0, 4000, 0) -- far above the map, where nothing gets in the way

-- A quick fade to black and back, to hide the camera jumping to the stage.
local function blink(gui: Instance, swap: () -> ())
	local cover = Instance.new("Frame")
	cover.Size = UDim2.fromScale(1, 1)
	cover.BackgroundColor3 = Color3.new(0, 0, 0)
	cover.BackgroundTransparency = 1
	cover.ZIndex = 10
	cover.Parent = gui
	local fadeIn = TweenService:Create(cover, TweenInfo.new(0.12), { BackgroundTransparency = 0 })
	fadeIn:Play()
	fadeIn.Completed:Wait()
	swap()
	TweenService:Create(cover, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
	task.delay(0.25, function()
		cover:Destroy()
	end)
end
local WHITE = Color3.new(1, 1, 1)
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local function fxPart(parent: Instance, props): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	for key, value in props do
		(part :: any)[key] = value
	end
	part.Parent = parent
	return part
end

-- A particle emitter that only fires when told to (Emit) unless Rate is given.
local function fxEmitter(parent: Instance, props): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.LightEmission = 1
	for key, value in props do
		(e :: any)[key] = value
	end
	e.Parent = parent
	return e
end

local function easeOutBack(t: number): number
	local c1 = 1.70158
	local c3 = c1 + 1
	return 1 + c3 * (t - 1) ^ 3 + c1 * (t - 1) ^ 2
end

local function playHatch(eggId: string, puffId: string, isNew: boolean, size: string?, mutation: string?)
	-- "Golden" is the prize from the Golden Puff event, not a real egg
	local egg = Config.GetEgg(eggId) or { name = "Golden Puff", color = Color3.fromRGB(255, 205, 60) }
	local info = Config.Puffs[puffId]
	if not info then
		return
	end
	local rarityColor = Config.RarityColors[info.rarity]
	local rank = table.find(Config.RarityOrder, info.rarity) or 1
	local big = rank >= 5
	local mutationInfo = mutation and Config.Mutations[mutation]
	local sizeInfo = Config.Sizes[size or "Normal"] or Config.Sizes.Normal
	local rainbow = rank == 6 or rank == 9 or mutation == "Rainbow"
	local highlight = if mutationInfo then mutationInfo.color else rarityColor
	local shakeTime = if big then SHAKE_BIG else SHAKE
	local revealTime = if big then REVEAL_BIG else REVEAL
	local openAt = DROP + shakeTime

	local camera = Workspace.CurrentCamera
	local camFrame = STAGE * CFrame.new(0, 0.2, EGG_DISTANCE)
	local folder = Instance.new("Folder")
	folder.Name = "HatchFx"
	folder.Parent = camera
	local gui = Instance.new("Frame")
	gui.Name = "HatchGui"
	gui.BackgroundTransparency = 1
	gui.Size = UDim2.fromScale(1, 1)
	gui.Parent = screen

	-- A dark curtain behind the egg, and light rays spinning behind it
	fxPart(folder, {
		Name = "Backdrop",
		Size = Vector3.new(80, 50, 0.2),
		Color = Color3.fromRGB(18, 22, 52),
		CFrame = camFrame * CFrame.new(0, 0, -(EGG_DISTANCE + 8)),
	})
	-- Soft light from the camera, so the egg looks good by day and by night
	local fill = Instance.new("PointLight")
	fill.Range = 24
	fill.Brightness = 1.6
	fill.Parent = fxPart(folder, { Name = "Fill", Size = Vector3.one, Transparency = 1, CFrame = camFrame })
	local rayCount = if big then 12 else 7
	local rays = {}
	for i = 1, rayCount do
		rays[i] = fxPart(folder, {
			Name = "Ray",
			Size = Vector3.new(0.7, 26, 0.05),
			Color = egg.color,
			Material = Enum.Material.Neon,
			Transparency = 1,
		})
	end

	-- The egg, made from the Blender pieces
	local eggModel = EggModel.Build(egg.color, 3)
	local pieces = {}
	for _, part in eggModel:GetChildren() do
		if part:IsA("BasePart") and part.Name ~= "Core" then
			table.insert(pieces, {
				part = part,
				rel = part.CFrame, -- the model was built around the origin
				top = string.find(part.Name, "Top") ~= nil,
				color = part.Color,
			})
		end
	end
	eggModel.Parent = folder

	-- Effects that come out of the egg's middle
	local core = fxPart(folder, { Name = "Core", Size = Vector3.one * 6, Transparency = 1 })
	local center = Instance.new("Attachment")
	center.Parent = core
	local light = Instance.new("PointLight")
	light.Color = highlight
	light.Range = 14
	light.Brightness = 0
	light.Parent = core
	local charge = fxEmitter(core, {
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		Speed = NumberRange.new(5, 7),
		Lifetime = NumberRange.new(0.45, 0.6),
		Size = NumberSequence.new(0.25, 0),
		Color = ColorSequence.new(highlight, WHITE),
	})
	local shards = fxEmitter(center, {
		Speed = NumberRange.new(12, 22),
		SpreadAngle = Vector2.new(180, 180),
		Lifetime = NumberRange.new(0.5, 0.9),
		Drag = 3,
		Acceleration = Vector3.new(0, -25, 0),
		Size = NumberSequence.new(0.35, 0),
		RotSpeed = NumberRange.new(-300, 300),
		LightEmission = 0.2,
		Color = ColorSequence.new(egg.color, egg.color:Lerp(WHITE, 0.6)),
	})
	local sparkle = fxEmitter(center, {
		Speed = NumberRange.new(8, 18),
		SpreadAngle = Vector2.new(180, 180),
		Lifetime = NumberRange.new(0.6, 1.2),
		Drag = 2.5,
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.7),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Color = if rainbow
			then ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 220, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 90, 255)),
			})
			else ColorSequence.new(highlight, WHITE),
	})
	local puffCloud = fxEmitter(center, {
		Texture = SMOKE,
		Speed = NumberRange.new(3, 7),
		SpreadAngle = Vector2.new(180, 180),
		Lifetime = NumberRange.new(0.8, 1.2),
		Drag = 2,
		LightEmission = 0,
		Size = NumberSequence.new(1, 3.5),
		Transparency = NumberSequence.new(0.2, 1),
		RotSpeed = NumberRange.new(-60, 60),
		Color = ColorSequence.new(WHITE),
	})
	local starRain = nil
	if big then
		local sky = fxPart(folder, { Name = "StarRain", Size = Vector3.new(18, 0.2, 4), Transparency = 1 })
		starRain = fxEmitter(sky, {
			EmissionDirection = Enum.NormalId.Bottom,
			Speed = NumberRange.new(2, 5),
			Lifetime = NumberRange.new(1.5, 2.2),
			Size = NumberSequence.new(0.3, 0.1),
			RotSpeed = NumberRange.new(-200, 200),
			Color = sparkle.Color,
		})
	end
	local wave = fxPart(folder, {
		Name = "Shockwave",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.05, 0.1, 0.1),
		Color = highlight,
		Material = Enum.Material.Neon,
		Transparency = 1,
	})

	-- Texts
	local title = label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.8),
		Size = UDim2.fromScale(0.7, 0.07),
		Text = if eggId == "Golden" then "Opening the Golden Puff..." else "Hatching " .. egg.name .. "...",
		Parent = gui,
	})

	-- The Puff waits, hidden, until the egg opens
	local puff = PuffModel.Build(puffId)
	PuffModel.Decorate(puff, size, mutation)
	local mains = {}
	for _, d in puff:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CastShadow = false
			if d:GetAttribute("Main") then
				table.insert(mains, d)
			end
		end
	end
	local extents = puff:GetExtentsSize()
	local fitScale = puff:GetScale() * (2.4 * sizeInfo.scale ^ 0.6) / math.max(extents.X, extents.Y, extents.Z)
	local puffShown = false

	-- Blink over to the stage
	local previousType = camera.CameraType
	local previousFov = camera.FieldOfView
	blink(gui, function()
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = 70
		camera.CFrame = camFrame
	end)

	local spinStart = os.clock()
	local start = os.clock()
	local opened = false
	local nextTap = 1
	local taps = { 0.35, 0.65, 0.88 }
	local kick = 0

	local connection = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - start
		camera.CFrame = camFrame
		local cam = camFrame
		local base = cam * CFrame.new(0, -0.2, -EGG_DISTANCE)
		local fadeIn = math.min(t / DROP, 1)
		local spin = (os.clock() - spinStart) * (if big then 0.9 else 0.5)
		for i, ray in rays do
			ray.CFrame = cam
				* CFrame.new(0, -0.2, -(EGG_DISTANCE + 4))
				* CFrame.Angles(0, 0, spin + i * math.pi / rayCount)
			ray.Transparency = 1 - 0.25 * fadeIn
			if rainbow and opened then
				ray.Color = Color3.fromHSV((t * 0.3 + i / rayCount) % 1, 0.6, 1)
			end
		end
		core.CFrame = base
		wave.CFrame = base * CFrame.Angles(0, math.pi / 2, 0)

		if not opened then
			-- Drop in, then shake harder and harder
			local drop = (1 - easeOutBack(math.min(t / DROP, 1))) * 5
			local strength = math.clamp((t - DROP) / shakeTime, 0, 1)
			local wobble = math.sin(t * (12 + 34 * strength)) * 0.28 * strength
			if nextTap <= #taps and strength >= taps[nextTap] then
				nextTap += 1
				kick = 1
				shards:Emit(5 + nextTap * 2)
			end
			kick = math.max(kick - dt * 6, 0)
			local jitter = if big and strength > 0.5
				then Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * 0.12 * strength
				else Vector3.zero
			local eggFrame = base
				* CFrame.new(jitter + Vector3.new(0, drop - kick * 0.15, 0))
				* CFrame.Angles(0, t * 0.6, wobble + kick * 0.12)
			if big and strength > 0.45 then
				local glow = (strength - 0.45) / 0.55
				light.Brightness = glow * 4
				for _, piece in pieces do
					piece.part.Color = piece.color:Lerp(highlight, glow)
				end
				if not charge.Enabled then
					charge.Rate = 60
					charge.Enabled = true
				end
			end
			for _, piece in pieces do
				piece.part.CFrame = eggFrame * piece.rel
			end
			eggModel.PrimaryPart.CFrame = eggFrame
		else
			-- The shell flies apart
			local u = t - openAt
			local eggFrame = eggModel.PrimaryPart.CFrame
			if u < 0.7 then
				for _, piece in pieces do
					local offset = if piece.top
						then CFrame.new(3.5 * u, 6 * u - 5 * u * u, 1.5 * u) * CFrame.Angles(0, 0, -4 * u)
						else CFrame.new(0, -5 * u * u, 0)
					piece.part.CFrame = base * offset * (eggFrame.Rotation * piece.rel)
					piece.part.Transparency = math.min(u / (if piece.top then 0.7 else 0.45), 1)
				end
			end
			-- The Puff pops out and floats
			local pop = math.min(u / 0.35, 1)
			puff:ScaleTo(math.max(fitScale * easeOutBack(pop), fitScale * 0.02))
			local turn = if big then u * 1.2 else math.sin(u * 1.5) * 0.5
			puff:PivotTo(base * CFrame.new(0, math.sin(u * 2) * 0.15, 0) * CFrame.Angles(0, math.pi + turn, 0))
			if rainbow then
				for i, part in mains do
					part.Color = Color3.fromHSV((u * 0.4 + i * 0.07) % 1, 0.5, 1)
				end
			end
			light.Brightness = math.max(light.Brightness - dt * 4, if big then 1.5 else 0.8)
		end
	end)

	-- Wait until the egg opens
	task.wait(openAt)
	opened = true
	charge.Enabled = false

	-- Crack! Flash, shards, sparkles, a puff of cloud and a shockwave
	local flash = Instance.new("Frame")
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = if big then highlight:Lerp(WHITE, 0.4) else WHITE
	flash.ZIndex = 5
	flash.Parent = gui
	TweenService:Create(flash, TweenInfo.new(if big then 0.7 else 0.45), { BackgroundTransparency = 1 }):Play()
	shards:Emit(if big then 40 else 25)
	sparkle:Emit(if big then 70 else 35)
	puffCloud:Emit(14)
	light.Brightness = if big then 6 else 3
	wave.Transparency = 0.15
	TweenService:Create(wave, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.05, 11, 11),
		Transparency = 1,
	}):Play()
	for _, ray in rays do
		ray.Color = highlight
	end
	if starRain then
		starRain.Rate = 35
		starRain.Parent.CFrame = camFrame * CFrame.new(0, 5, -EGG_DISTANCE - 1)
	end
	if not puffShown then
		puffShown = true
		puff.Parent = folder
	end

	-- Name, rarity and coins
	title.Text = Config.PuffName(puffId, size, mutation)
	title.TextColor3 = highlight
	local income = Config.PuffIncome(puffId, size, mutation)
	label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.865),
		Size = UDim2.fromScale(0.6, 0.05),
		Text = info.rarity .. "  |  +" .. Format.Short(income) .. " coins/s",
		Parent = gui,
	})
	local badges = {}
	if sizeInfo.name ~= "" then
		table.insert(badges, { sizeInfo.name .. " x" .. sizeInfo.multiplier, sizeInfo.color })
	end
	if mutationInfo then
		table.insert(badges, { mutationInfo.name .. " x" .. mutationInfo.multiplier, mutationInfo.color })
	end
	for i, badge in badges do
		local tag = label({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5 + (i - (#badges + 1) / 2) * 0.16, 0.93),
			Size = UDim2.fromScale(0.15, 0.045),
			Text = badge[1],
			TextColor3 = badge[2],
			Parent = gui,
		})
		local pop = Instance.new("UIScale")
		pop.Scale = 2
		pop.Parent = tag
		TweenService:Create(pop, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	if isNew then
		label({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.68, 0.32),
			Size = UDim2.fromScale(0.16, 0.07),
			Rotation = 12,
			Text = "NEW!",
			TextColor3 = Color3.fromRGB(255, 230, 60),
			Parent = gui,
		})
	end
	if big or (mutationInfo and mutationInfo.multiplier >= 10) then
		-- Huge rarity banner that punches in
		local banner = label({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.17),
			Size = UDim2.fromScale(0.8, 0.13),
			Rotation = -4,
			Text = string.upper(if big then info.rarity else mutationInfo.name)
				.. string.rep("!", math.clamp(rank - 4, 1, 3)),
			TextColor3 = highlight,
			Parent = gui,
		})
		local scale = Instance.new("UIScale")
		scale.Scale = 3
		scale.Parent = banner
		TweenService:Create(scale, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	local hint = label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.995),
		Size = UDim2.fromScale(0.3, 0.03),
		Text = "Click to continue",
		TextTransparency = 0.4,
		Parent = gui,
	})
	local _ = hint

	-- Show it off until the time is up, you click, or another egg is waiting
	skipReveal = false
	local clickConnection = UserInputService.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			skipReveal = true
		end
	end)
	local revealStart = os.clock()
	while os.clock() - revealStart < revealTime do
		if #queue > 0 or (skipReveal and os.clock() - revealStart > 0.5) then
			break
		end
		task.wait()
	end
	clickConnection:Disconnect()

	-- Fade out
	if starRain then
		starRain.Rate = 0
	end
	for _, d in gui:GetDescendants() do
		if d:IsA("TextLabel") then
			TweenService:Create(d, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
		end
	end
	for _, ray in rays do
		TweenService:Create(ray, TweenInfo.new(0.25), { Transparency = 1 }):Play()
	end
	local shrinkStart = os.clock()
	while os.clock() - shrinkStart < 0.25 do
		puff:ScaleTo(math.max(fitScale * (1 - (os.clock() - shrinkStart) / 0.25), fitScale * 0.02))
		task.wait()
	end
	-- And blink back to the world
	blink(screen, function()
		connection:Disconnect()
		folder:Destroy()
		gui:Destroy()
		camera.FieldOfView = previousFov
		camera.CameraType = if previousType == Enum.CameraType.Scriptable then Enum.CameraType.Custom else previousType
	end)
end

local function runQueue()
	if playing then
		return
	end
	playing = true
	while #queue > 0 do
		local item = table.remove(queue, 1)
		local ok, err = pcall(playHatch, item.eggId, item.puffId, item.isNew, item.size, item.mutation)
		if not ok then
			warn("[Hatch] " .. tostring(err))
			local leftover = Workspace.CurrentCamera:FindFirstChild("HatchFx")
			if leftover then
				leftover:Destroy()
				Workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
			end
			local leftoverGui = screen:FindFirstChild("HatchGui")
			if leftoverGui then
				leftoverGui:Destroy()
			end
		end
	end
	playing = false
end

function Effects.QueueHatch(eggId: string, puffId: string, isNew: boolean, size: string?, mutation: string?)
	table.insert(queue, { eggId = eggId, puffId = puffId, isNew = isNew, size = size, mutation = mutation })
	runQueue()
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
	local layout = Config.ZoneLayout(zoneId)
	local outward = layout.outward
	local up = Vector3.new(0, 1, 0)
	local gatePosition = layout.gate + up * 10
	local zoneCenter = layout.center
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
