-- Runs on each player's own device: shows the right prompts to the right
-- people, pop-up messages, and makes Puffs bob gently.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer

-- Coins, speed, Shop, Index and Eggs windows
local Hud = require(script.Parent:WaitForChild("Hud"))
Hud.Start()
local Effects = require(script.Parent:WaitForChild("Effects"))
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")

local remoteFolder = ReplicatedStorage:WaitForChild("Remotes")

-- Hatch animation when the server says you hatched something
remoteFolder:WaitForChild("Fx").OnClientEvent:Connect(Effects.Play)
remoteFolder:WaitForChild("Hatched").OnClientEvent:Connect(function(eggId, puffId, isNew, size, mutation)
	task.spawn(Effects.QueueHatch, eggId, puffId, isNew, size, mutation)
end)

-- "+coins" pop-ups whenever your coins go up
task.spawn(function()
	local coins = player:WaitForChild("leaderstats"):WaitForChild("Coins")
	local last = coins.Value
	coins.Changed:Connect(function(value)
		if value > last then
			Effects.CoinPop(value - last)
		end
		last = value
	end)
end)

-- Run: hold Shift on a keyboard, or press the Run button on a phone
local sprinting = false
local function setSprint(on: boolean)
	if on ~= sprinting then
		sprinting = on
		remoteFolder.Sprint:FireServer(on)
	end
end
ContextActionService:BindAction("Run", function(_, state)
	if state == Enum.UserInputState.Begin then
		setSprint(if UserInputService.TouchEnabled then not sprinting else true)
	elseif state == Enum.UserInputState.End and not UserInputService.TouchEnabled then
		setSprint(false)
	end
	return Enum.ContextActionResult.Sink
end, true, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)
ContextActionService:SetTitle("Run", "Run")
player.CharacterAdded:Connect(function()
	sprinting = false
end)

------------------------------------------------------------------
-- 1. Prompts: owners see Hatch/Sell/Lock, everyone else sees Snatch.
--    (The server still checks everything, this is only what you see.)
------------------------------------------------------------------
local prompts = {} -- every "shared" prompt, refreshed when night starts or you unlock something
local gates = {} -- world gates you can walk through once unlocked
local hatchPrompts = {} -- hidden while an egg is opening

local function refreshPrompt(prompt: ProximityPrompt)
	local audience = prompt:GetAttribute("Audience")
	if audience == nil then
		return
	end
	local ownerId = prompt:GetAttribute("OwnerId") or 0
	local enabled = false
	if audience == "Owner" then
		enabled = ownerId == player.UserId
	elseif audience == "Others" then
		enabled = ownerId ~= 0 and ownerId ~= player.UserId and not prompt:GetAttribute("Locked")
	elseif audience == "Everyone" then
		enabled = true
		if prompt:GetAttribute("NightOnly") and not Workspace:GetAttribute("IsNight") then
			enabled = false
		end
		local zoneId = prompt:GetAttribute("ZoneId")
		if zoneId and player:GetAttribute("Unlocked_" .. zoneId) then
			enabled = false
		end
	end
	if prompt:GetAttribute("Open") == false then
		enabled = false -- e.g. the Golden Puff while someone carries it, or Storage when maxed
	end
	if prompt:GetAttribute("Kind") == "Hatch" and player:GetAttribute("Hatching") then
		enabled = false -- one egg at a time
	end
	prompt.Enabled = enabled
end

local function refreshGate(gate: BasePart)
	local open = player:GetAttribute("Unlocked_" .. gate:GetAttribute("ZoneGate")) == true
	gate.CanCollide = not open -- only on your screen: your character can walk through
	gate.Transparency = if open then 1 else 0
	local swirl = gate:FindFirstChild("Swirl")
	if swirl and swirl:IsA("ParticleEmitter") then
		swirl.Enabled = not open
	end
	local gui = gate:FindFirstChild("LockLabel")
	if gui then
		local title = gui:FindFirstChild("Title")
		local price = gui:FindFirstChild("Price")
		if open and title and price then
			title.Text = string.gsub(title.Text, "🔒", "✅")
			price.Text = "Open!"
		end
	end
end

local function watch(instance: Instance)
	if instance:IsA("ProximityPrompt") then
		refreshPrompt(instance)
		instance.AttributeChanged:Connect(function()
			refreshPrompt(instance)
		end)
		if instance:GetAttribute("Audience") == "Everyone" then
			table.insert(prompts, instance)
		end
		if instance:GetAttribute("Kind") == "Hatch" then
			table.insert(hatchPrompts, instance)
		end
	elseif instance:IsA("BasePart") and instance:GetAttribute("ZoneGate") then
		table.insert(gates, instance)
		refreshGate(instance)
	end
end

local function refreshShared()
	for _, prompt in prompts do
		refreshPrompt(prompt)
	end
	for _, gate in gates do
		refreshGate(gate)
	end
end

for _, descendant in Workspace:GetDescendants() do
	watch(descendant)
end
Workspace.DescendantAdded:Connect(watch)
Workspace:GetAttributeChangedSignal("IsNight"):Connect(refreshShared)
player.AttributeChanged:Connect(function(name)
	if string.sub(name, 1, 9) == "Unlocked_" then
		refreshShared()
	elseif name == "Hatching" then
		for _, prompt in hatchPrompts do
			refreshPrompt(prompt)
		end
	end
end)

------------------------------------------------------------------
-- 2. Pop-up messages from the server
------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "CloudSnatchersHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local holder = Instance.new("Frame")
holder.AnchorPoint = Vector2.new(0.5, 0)
holder.Position = UDim2.new(0.5, 0, 0, 70)
holder.Size = UDim2.new(0.6, 0, 0.5, 0)
holder.BackgroundTransparency = 1
holder.Parent = gui

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = holder

local MAX_MESSAGES = 4
local messageCount = 0

local function showMessage(text: string, color: Color3?)
	messageCount += 1

	local label = Instance.new("TextLabel")
	label.LayoutOrder = messageCount
	label.Size = UDim2.new(1, 0, 0, 38)
	label.BackgroundColor3 = Color3.fromRGB(30, 40, 75)
	label.BackgroundTransparency = 0.2
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.Text = text

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = label

	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 12)
	padding.PaddingRight = UDim.new(0, 12)
	padding.PaddingTop = UDim.new(0, 4)
	padding.PaddingBottom = UDim.new(0, 4)
	padding.Parent = label

	local maxSize = Instance.new("UITextSizeConstraint")
	maxSize.MaxTextSize = 26
	maxSize.Parent = label

	label.Parent = holder

	-- Keep only the newest few messages.
	local labels = {}
	for _, child in holder:GetChildren() do
		if child:IsA("TextLabel") then
			table.insert(labels, child)
		end
	end
	table.sort(labels, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for i = 1, #labels - MAX_MESSAGES do
		labels[i]:Destroy()
	end

	task.delay(4, function()
		if label.Parent then
			local fade =
				TweenService:Create(label, TweenInfo.new(0.5), { BackgroundTransparency = 1, TextTransparency = 1 })
			fade:Play()
			fade.Completed:Wait()
			label:Destroy()
		end
	end)
end

local remotes = ReplicatedStorage:WaitForChild("Remotes")
remotes:WaitForChild("Notify").OnClientEvent:Connect(showMessage)

------------------------------------------------------------------
-- 3. Puffs bob up and down (only on your screen, so it costs no network)
------------------------------------------------------------------
local bobbing = {} -- [Model] = { base, phase, rank, orbits, main, colors }

local function trackPuff(instance: Instance)
	if
		instance:IsA("Model")
		and instance:GetAttribute("PuffId")
		and instance.Parent
		and instance.Parent.Name == "Puffs"
	then
		local body = instance:WaitForChild("Body", 5)
		if body and body:IsA("BasePart") and body.Anchored then
			local orbits = {}
			local main = {}
			local colors = {}
			for _, d in instance:GetDescendants() do
				if d:IsA("Attachment") and d.Name == "Orbit" then
					table.insert(orbits, d)
				elseif d:IsA("BasePart") and d:GetAttribute("Main") then
					table.insert(main, d)
					colors[d] = d.Color
				end
			end
			bobbing[instance] = {
				base = instance:GetPivot(),
				phase = math.random() * math.pi * 2,
				rank = instance:GetAttribute("Rank") or 1,
				orbits = orbits,
				main = main,
				colors = colors,
				rainbow = instance:GetAttribute("Rainbow"),
				shimmer = instance:GetAttribute("Shimmer"),
				size = body.Size.Y,
			}
		end
	end
end

local world = Workspace:WaitForChild("World")
for _, descendant in world:GetDescendants() do
	task.spawn(trackPuff, descendant)
end
world.DescendantAdded:Connect(function(instance)
	task.spawn(trackPuff, instance)
end)

local WHITE = Color3.new(1, 1, 1)

-- The Golden Puff spins and bobs while it sits on the ground
local golden = nil -- { model, base }
local goldenFolder = Workspace:WaitForChild("Golden", 10)
local function trackGolden(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local function refresh()
		if model:GetAttribute("State") == "Ground" and model.Parent then
			task.wait() -- let the server's new position arrive first
			golden = { model = model, base = model:GetPivot() }
		elseif golden and golden.model == model then
			golden = nil
		end
	end
	model:GetAttributeChangedSignal("State"):Connect(refresh)
	model.AncestryChanged:Connect(function()
		if not model.Parent and golden and golden.model == model then
			golden = nil
		end
	end)
	task.spawn(refresh)
end
if goldenFolder then
	for _, child in goldenFolder:GetChildren() do
		trackGolden(child)
	end
	goldenFolder.ChildAdded:Connect(trackGolden)
end

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	if golden then
		if golden.model.Parent and golden.model:GetAttribute("State") == "Ground" then
			golden.model:PivotTo(
				golden.base * CFrame.new(0, 1.5 + math.sin(t * 2) * 0.8, 0) * CFrame.Angles(0, t * 1.5, 0)
			)
		else
			golden = nil
		end
	end
	for model, info in bobbing do
		if model.Parent and model.Parent.Name == "Puffs" then
			local p = info.phase
			local motion
			if info.rank >= 6 then
				-- Mythic and Secret: float high and turn slowly like royalty
				motion = CFrame.new(0, 1 + math.sin(t * 1.6 + p) * 0.6, 0)
					* CFrame.Angles(math.sin(t * 2.1 + p) * 0.06, t * 0.9 + p, 0)
			elseif info.rank == 5 then
				-- Legendary: big bouncy hops with a twirl at the top
				local hop = math.abs(math.sin(t * 2.2 + p))
				local twirl = (math.sin(t * 1.1 + p) * 0.5 + 0.5) * math.pi * 2 * hop * 0.25
				motion = CFrame.new(0, hop * 1.8, 0) * CFrame.Angles(0, twirl + math.sin(t + p) * 0.4, 0)
			else
				-- Little hops with a happy wiggle, and a lean as they land
				local hop = math.abs(math.sin(t * 2.6 + p))
				local wiggle = math.sin(t * 1.3 + p) * 0.35
				local lean = math.cos(t * 5.2 + p * 2) * 0.08
				motion = CFrame.new(0, hop * 1.1, 0) * CFrame.Angles(lean, wiggle, 0)
			end
			model:PivotTo(info.base * motion)

			-- Sparkles circling around Legendary and up
			local count = #info.orbits
			if count > 0 then
				local radius = info.size * 1.25
				for i, orbit in info.orbits do
					local a = t * 2.4 + i / count * math.pi * 2
					orbit.Position =
						Vector3.new(math.cos(a) * radius, math.sin(t * 3 + i) * info.size * 0.35, math.sin(a) * radius)
				end
			end
			if info.rainbow then
				local color = Color3.fromHSV((t * 0.12 + p) % 1, 0.45, 1)
				for _, part in info.main do
					part.Color = color
				end
			elseif info.shimmer then
				local glow = (math.sin(t * 3 + p) * 0.5 + 0.5) * 0.6
				for _, part in info.main do
					part.Color = info.colors[part]:Lerp(WHITE, glow)
				end
			end
		else
			bobbing[model] = nil
		end
	end
end)
