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
remoteFolder:WaitForChild("Hatched").OnClientEvent:Connect(function(eggId, puffId, isNew)
	task.spawn(Effects.QueueHatch, eggId, puffId, isNew)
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
	prompt.Enabled = enabled
end

local function refreshGate(gate: BasePart)
	local open = player:GetAttribute("Unlocked_" .. gate:GetAttribute("ZoneGate")) == true
	gate.CanCollide = not open -- only on your screen: your character can walk through
	gate.Transparency = if open then 0.85 else 0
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
local bobbing = {} -- [Model] = { base = CFrame, phase = number }

local function trackPuff(instance: Instance)
	if
		instance:IsA("Model")
		and instance:GetAttribute("PuffId")
		and instance.Parent
		and instance.Parent.Name == "Puffs"
	then
		local body = instance:WaitForChild("Body", 5)
		if body and body:IsA("BasePart") and body.Anchored then
			bobbing[instance] = { base = instance:GetPivot(), phase = math.random() * math.pi * 2 }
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

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for model, info in bobbing do
		if model.Parent and model.Parent.Name == "Puffs" then
			-- Little hops with a happy wiggle, and a lean as they land
			local hop = math.abs(math.sin(t * 2.6 + info.phase))
			local wiggle = math.sin(t * 1.3 + info.phase) * 0.35
			local lean = math.cos(t * 5.2 + info.phase * 2) * 0.08
			model:PivotTo(info.base * CFrame.new(0, hop * 1.1, 0) * CFrame.Angles(lean, wiggle, 0))
		else
			bobbing[model] = nil
		end
	end
end)
