-- The Bonk Bat: every player gets one. Hitting someone knocks them back,
-- and if they were carrying a Puff, they drop it and it flies home.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPack = game:GetService("StarterPack")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local BonkService = {}

local ctx
local lastSwing = {} -- [Player] = time of last swing

local TOOL_NAME = "Bonk Bat"
local REST_GRIP = CFrame.new(0, -1.6, 0)

local function getAlive(player: Player)
	local character = player.Character
	if not character then
		return nil, nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then
		return nil, nil, nil
	end
	return character, humanoid, root
end

local function buildBat()
	local tool = Instance.new("Tool")
	tool.Name = TOOL_NAME
	tool.CanBeDropped = false
	tool.ToolTip = "Bonk thieves off your island!"
	tool.Grip = REST_GRIP

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.7, 4.5, 0.7)
	handle.Color = Color3.fromRGB(255, 150, 200)
	handle.Material = Enum.Material.SmoothPlastic
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool

	-- A big soft cloud on the end of the bat
	local tip = Instance.new("Part")
	tip.Name = "CloudTip"
	tip.Shape = Enum.PartType.Ball
	tip.Size = Vector3.one * 2.4
	tip.Color = Color3.fromRGB(250, 250, 255)
	tip.Material = Enum.Material.SmoothPlastic
	tip.CanCollide = false
	tip.Massless = true
	tip.CFrame = handle.CFrame * CFrame.new(0, 2.4, 0)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = handle
	weld.Part1 = tip
	weld.Parent = tip
	tip.Parent = tool

	-- A swoosh trail behind the bat when you swing
	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0, 1.2, 0)
	top.Parent = tip
	local bottom = Instance.new("Attachment")
	bottom.Position = Vector3.new(0, 0.5, 0)
	bottom.Parent = handle
	local trail = Instance.new("Trail")
	trail.Attachment0 = top
	trail.Attachment1 = bottom
	trail.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 150, 220))
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.Lifetime = 0.25
	trail.LightEmission = 0.5
	trail.Parent = tip

	tool.Parent = StarterPack
end

local function knockBack(attacker: Player, attackerRoot: BasePart, target: Player)
	local _, humanoid, root = getAlive(target)
	if not humanoid then
		return
	end

	local direction = root.Position - attackerRoot.Position
	direction = Vector3.new(direction.X, 0, direction.Z)
	if direction.Magnitude < 0.1 then
		direction = attackerRoot.CFrame.LookVector
	end
	direction = direction.Unit

	humanoid.PlatformStand = true
	local push = Instance.new("BodyVelocity")
	push.MaxForce = Vector3.new(1e6, 1e6, 1e6)
	push.Velocity = direction * ctx.Progress.BonkPush(attacker) + Vector3.new(0, 35, 0)
	push.Parent = root
	Debris:AddItem(push, 0.2)

	task.delay(Config.BonkStunTime, function()
		if humanoid.Parent then
			humanoid.PlatformStand = false
		end
	end)

	-- A puff of cloud and a big "BONK!" where they got hit
	local burst = Instance.new("Part")
	burst.Anchored = true
	burst.CanCollide = false
	burst.CanQuery = false
	burst.CanTouch = false
	burst.Transparency = 1
	burst.Size = Vector3.one
	burst.CFrame = root.CFrame
	burst.Parent = workspace
	local poof = Instance.new("ParticleEmitter")
	poof.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
	poof.Size = NumberSequence.new(2, 0)
	poof.Speed = NumberRange.new(10, 18)
	poof.SpreadAngle = Vector2.new(180, 180)
	poof.Lifetime = NumberRange.new(0.3, 0.6)
	poof.Rate = 0
	poof.Parent = burst
	poof:Emit(25)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(160, 60)
	gui.StudsOffset = Vector3.new(0, 4, 0)
	gui.AlwaysOnTop = true
	gui.Parent = burst
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = "BONK!"
	label.TextColor3 = Color3.fromRGB(255, 220, 60)
	label.TextStrokeTransparency = 0
	label.Parent = gui
	Debris:AddItem(burst, 1)

	-- Stars and a ring on every screen, and a camera shake for whoever got hit
	ctx.Remotes.Fx:FireAllClients("Hit", root.Position, Color3.fromRGB(255, 220, 60), 10)
	ctx.Remotes.Fx:FireClient(target, "Shake", root.Position, nil, 0.5)
	ctx.Steal.OnBonked(target)
	ctx.Golden.OnBonked(target)
	ctx.Notify(target, "BONK! " .. attacker.DisplayName .. " got you!", Color3.fromRGB(255, 170, 90))
end

local function onSwing(player: Player, tool: Tool)
	local now = os.clock()
	if now - (lastSwing[player] or 0) < Config.BonkCooldown then
		return
	end
	local character, _, root = getAlive(player)
	if not character or tool.Parent ~= character then
		return
	end
	lastSwing[player] = now

	-- Plays the character's built-in sword-slash arm animation.
	local swing = Instance.new("StringValue")
	swing.Name = "toolanim"
	swing.Value = "Slash"
	swing.Parent = tool
	Debris:AddItem(swing, 0.5)

	for _, other in Players:GetPlayers() do
		if other ~= player then
			local otherCharacter, _, otherRoot = getAlive(other)
			if otherCharacter then
				local offset = otherRoot.Position - root.Position
				local distance = offset.Magnitude
				local inFront = distance < 3 or offset.Unit:Dot(root.CFrame.LookVector) > 0.25
				if distance <= Config.BonkRange and inFront then
					knockBack(player, root, other)
				end
			end
		end
	end
end

-- Call after each respawn: connect the bat the player just got.
function BonkService.HookCharacter(player: Player)
	local backpack = player:WaitForChild("Backpack", 5)
	local tool = backpack and backpack:WaitForChild(TOOL_NAME, 5)
	if tool and tool:IsA("Tool") and not tool:GetAttribute("Hooked") then
		tool:SetAttribute("Hooked", true)
		tool.Activated:Connect(function()
			onSwing(player, tool)
		end)
	end
end

function BonkService.OnPlayerRemoving(player: Player)
	lastSwing[player] = nil
end

function BonkService.Init(context)
	ctx = context
	buildBat()
end

return BonkService
