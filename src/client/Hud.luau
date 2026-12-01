-- The on-screen interface: coins, income and island space at the bottom
-- left, menu buttons on both sides, and the Shop, Index, Eggs, Travel and
-- Sizes & Mutations windows.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Format = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Format"))
local PuffModel = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PuffModel"))

local Hud = {}

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local FONT = Enum.Font.FredokaOne
local WHITE = Color3.new(1, 1, 1)
local DARK = Color3.fromRGB(30, 38, 70)
local PANEL = Color3.fromRGB(45, 55, 95)

------------------------------------------------------------------
-- Small helpers for building UI in code
------------------------------------------------------------------
local function new(className: string, props, children)
	local instance = Instance.new(className)
	for key, value in props do
		if key ~= "Parent" then
			(instance :: any)[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	if props.Parent then
		instance.Parent = props.Parent
	end
	return instance
end

local function corner(radius: number)
	return new("UICorner", { CornerRadius = UDim.new(0, radius) })
end

local function stroke(color: Color3, thickness: number)
	return new("UIStroke", {
		Color = color,
		Thickness = thickness,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function text(props)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or FONT
	props.TextColor3 = props.TextColor3 or WHITE
	props.TextScaled = if props.TextScaled == nil then true else props.TextScaled
	local label = new("TextLabel", props)
	new("UIStroke", { Color = Color3.fromRGB(20, 20, 40), Thickness = 2, Parent = label })
	return label
end

local function button(props, onClick)
	props.Font = props.Font or FONT
	props.TextColor3 = props.TextColor3 or WHITE
	props.TextScaled = true
	props.AutoButtonColor = true
	local b = new("TextButton", props, { corner(12) })
	-- Thick dark outline around the button, and a glossy shine
	new("UIStroke", {
		Color = Color3.fromRGB(15, 15, 30),
		Thickness = 4,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = b,
	})
	new("UIStroke", { Color = Color3.fromRGB(15, 15, 30), Thickness = 2.5, Parent = b })
	new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(235, 235, 235)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(170, 170, 170)),
		}),
		Parent = b,
	})
	new("UIPadding", {
		PaddingTop = UDim.new(0, 6),
		PaddingBottom = UDim.new(0, 6),
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
		Parent = b,
	})
	-- Grows a little under the mouse, and gives a "pop" when pressed
	local scale = new("UIScale", { Parent = b })
	local hovered = false
	local function settle()
		TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = if hovered then 1.07 else 1 })
			:Play()
	end
	b.MouseEnter:Connect(function()
		hovered = true
		settle()
	end)
	b.MouseLeave:Connect(function()
		hovered = false
		settle()
	end)
	b.MouseButton1Click:Connect(function()
		scale.Scale = 0.88
		settle()
		onClick()
	end)
	return b
end

------------------------------------------------------------------
-- Screen and scaling (so it fits phones and big monitors)
------------------------------------------------------------------
local screen = new("ScreenGui", {
	Name = "CloudSnatchersMenus",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

local function fitScale(uiScale: UIScale)
	local camera = Workspace.CurrentCamera
	local function update()
		local height = camera.ViewportSize.Y
		uiScale.Scale = math.clamp(height / 900, 0.55, 1.3)
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	update()
end

------------------------------------------------------------------
-- Bottom-left stats
------------------------------------------------------------------
local stats = new("Frame", {
	Name = "Stats",
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 16, 1, -16),
	Size = UDim2.fromOffset(380, 160),
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.15,
	Parent = screen,
}, {
	corner(20),
	stroke(Color3.fromRGB(15, 15, 30), 4),
	new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 160, 200)),
	}),
})
fitScale(new("UIScale", { Parent = stats }))

local BIG_FONT = Enum.Font.LuckiestGuy
-- Speed sits in a little pill on top of the card
local speedPill = new("Frame", {
	Position = UDim2.fromOffset(0, -50),
	Size = UDim2.fromOffset(170, 42),
	BackgroundColor3 = Color3.fromRGB(150, 60, 160),
	Parent = stats,
}, { corner(21), stroke(Color3.fromRGB(15, 15, 30), 3) })
text({ Position = UDim2.fromOffset(8, 3), Size = UDim2.fromOffset(36, 36), Text = "👟", Parent = speedPill })
local speedLabel = text({
	Name = "Speed",
	Position = UDim2.fromOffset(48, 4),
	Size = UDim2.fromOffset(115, 34),
	Font = BIG_FONT,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "",
	Parent = speedPill,
})
text({ Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(56, 56), Text = "💰", Parent = stats })
local coinsLabel = text({
	Name = "Coins",
	Position = UDim2.fromOffset(76, 8),
	Size = UDim2.fromOffset(290, 58),
	Font = BIG_FONT,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.fromRGB(120, 255, 90),
	Text = "",
	Parent = stats,
})
local incomeLabel = text({
	Name = "Income",
	Position = UDim2.fromOffset(78, 66),
	Size = UDim2.fromOffset(290, 30),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.fromRGB(170, 255, 170),
	Text = "",
	Parent = stats,
})

-- How full your island is: "7 / 12 Puffs"
text({ Position = UDim2.fromOffset(14, 106), Size = UDim2.fromOffset(42, 42), Text = "🐾", Parent = stats })
local capacityBack = new("Frame", {
	Position = UDim2.fromOffset(64, 110),
	Size = UDim2.fromOffset(300, 34),
	BackgroundColor3 = Color3.fromRGB(15, 18, 40),
	Parent = stats,
}, { corner(17) })
local capacityFill = new("Frame", {
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = Color3.fromRGB(90, 210, 255),
	Parent = capacityBack,
}, { corner(17) })
local capacityLabel = text({
	Size = UDim2.fromScale(1, 1),
	ZIndex = 2,
	Text = "",
	Parent = capacityBack,
})

local function coinValue(): number
	local leaderstats = player:FindFirstChild("leaderstats")
	local coins = leaderstats and leaderstats:FindFirstChild("Coins")
	return coins and coins.Value or 0
end

local displayedCoins = 0
local function refreshStats()
	local speedLevel = player:GetAttribute("Upgrade_Speed") or 0
	local walkSpeed = Config.NormalWalkSpeed + speedLevel * Config.GetUpgrade("Speed").perLevel
	speedLabel.Text = tostring(walkSpeed) .. if player:GetAttribute("Sprinting") then " RUN!" else ""
	incomeLabel.Text = "+" .. Format.Short(player:GetAttribute("Income") or 0) .. " coins/s"
	local count = player:GetAttribute("PuffCount") or 0
	local capacity = player:GetAttribute("Capacity") or Config.BaseSlots
	local full = count >= capacity
	capacityLabel.Text = if full
		then count .. " / " .. capacity .. "  FULL!"
		else count .. " / " .. capacity .. " Puffs"
	capacityFill.BackgroundColor3 = if full
		then Color3.fromRGB(255, 90, 90)
		elseif count >= capacity - 1 then Color3.fromRGB(255, 200, 70)
		else Color3.fromRGB(90, 210, 255)
	TweenService
		:Create(capacityFill, TweenInfo.new(0.3), { Size = UDim2.fromScale(math.clamp(count / capacity, 0, 1), 1) })
		:Play()
end

-- Coins count up smoothly instead of jumping.
task.spawn(function()
	while true do
		local target = coinValue()
		if displayedCoins ~= target then
			local step = math.max(1, math.abs(target - displayedCoins) * 0.25)
			if math.abs(target - displayedCoins) <= step then
				displayedCoins = target
			elseif target > displayedCoins then
				displayedCoins += step
			else
				displayedCoins -= step
			end
		end
		coinsLabel.Text = Format.Short(displayedCoins)
		task.wait(0.05)
	end
end)

------------------------------------------------------------------
-- Day / night timer (bottom right)
------------------------------------------------------------------
local clock = new("Frame", {
	Name = "Clock",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -16, 1, -16),
	Size = UDim2.fromOffset(320, 60),
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.25,
	Parent = screen,
}, { corner(14) })
fitScale(new("UIScale", { Parent = clock }))
local clockLabel = text({
	Position = UDim2.fromOffset(10, 6),
	Size = UDim2.new(1, -20, 1, -12),
	Parent = clock,
})

task.spawn(function()
	while true do
		local endsAt = Workspace:GetAttribute("PhaseEndsAt")
		if endsAt then
			local left = math.max(0, math.floor(endsAt - Workspace:GetServerTimeNow()))
			local time = string.format("%d:%02d", left // 60, left % 60)
			if Workspace:GetAttribute("IsNight") then
				clockLabel.Text = "🌙 2x coins! " .. time
				clockLabel.TextColor3 = Color3.fromRGB(190, 170, 255)
			else
				clockLabel.Text = "☀️ Night in " .. time
				clockLabel.TextColor3 = Color3.fromRGB(255, 230, 140)
			end
		end
		task.wait(0.25)
	end
end)

------------------------------------------------------------------
-- Golden Puff event status (above the clock)
------------------------------------------------------------------
local goldenPill = new("Frame", {
	Name = "Golden",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -16, 1, -84),
	Size = UDim2.fromOffset(320, 50),
	BackgroundColor3 = Color3.fromRGB(90, 60, 10),
	BackgroundTransparency = 0.2,
	Parent = screen,
}, { corner(14), new("UIStroke", { Color = Color3.fromRGB(255, 205, 60), Thickness = 3 }) })
local goldenScale = new("UIScale", { Parent = goldenPill })
fitScale(goldenScale)
local goldenLabel = text({
	Position = UDim2.fromOffset(10, 5),
	Size = UDim2.new(1, -20, 1, -10),
	TextColor3 = Color3.fromRGB(255, 225, 110),
	Parent = goldenPill,
})

task.spawn(function()
	while true do
		local state = Workspace:GetAttribute("GoldenState")
		local at = Workspace:GetAttribute("GoldenAt") or 0
		local left = math.max(0, math.floor(at - Workspace:GetServerTimeNow()))
		local time = string.format("%d:%02d", left // 60, left % 60)
		local pulse = false
		if state == "Waiting" then
			goldenLabel.Text = "🌟 Golden Puff in " .. time
		elseif state == "Incoming" then
			goldenLabel.Text = "🌟 Golden Puff lands in " .. left .. "!"
			pulse = true
		elseif state == "Ground" or state == "Falling" then
			goldenLabel.Text = "🌟 GRAB THE GOLDEN PUFF!"
			pulse = true
		elseif state == "Carried" then
			local carrier = Workspace:GetAttribute("GoldenCarrier") or "Someone"
			if player:GetAttribute("CarryingGolden") then
				goldenLabel.Text = "🌟 RUN HOME!"
			else
				goldenLabel.Text = "🌟 Bonk " .. carrier .. "!"
			end
			pulse = true
		end
		goldenPill.Visible = state ~= nil
		goldenPill.Position = UDim2.new(1, -16, 1, -(16 + 70 * goldenScale.Scale))
		goldenPill.BackgroundColor3 = if pulse and os.clock() % 0.8 < 0.4
			then Color3.fromRGB(170, 110, 10)
			else Color3.fromRGB(90, 60, 10)
		task.wait(0.2)
	end
end)

------------------------------------------------------------------
-- Windows
------------------------------------------------------------------
local windows = {}
local openWindow = nil

local function makeWindow(title: string, color: Color3)
	local frame = new("Frame", {
		Name = title,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(860, 520),
		BackgroundColor3 = PANEL,
		Visible = false,
		Parent = screen,
	}, { corner(18), stroke(Color3.fromRGB(20, 20, 40), 4) })
	fitScale(new("UIScale", { Parent = frame }))

	local header = new("Frame", {
		Size = UDim2.new(1, 0, 0, 70),
		BackgroundColor3 = color,
		Parent = frame,
	}, { corner(18) })
	text({
		Position = UDim2.fromOffset(24, 8),
		Size = UDim2.new(1, -120, 0, 54),
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = title,
		Parent = header,
	})
	button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 10),
		Size = UDim2.fromOffset(52, 50),
		BackgroundColor3 = Color3.fromRGB(230, 60, 70),
		Text = "X",
		Parent = header,
	}, function()
		frame.Visible = false
		openWindow = nil
	end)

	local body = new("Frame", {
		Name = "Body",
		Position = UDim2.fromOffset(16, 86),
		Size = UDim2.new(1, -32, 1, -102),
		BackgroundTransparency = 1,
		Parent = frame,
	})
	windows[title] = frame
	return frame, body
end

local function toggleWindow(title: string)
	local frame = windows[title]
	if openWindow and openWindow ~= frame then
		openWindow.Visible = false
	end
	frame.Visible = not frame.Visible
	openWindow = if frame.Visible then frame else nil
	if frame.Visible then
		local scale = frame:FindFirstChildOfClass("UIScale")
		local target = scale.Scale
		scale.Scale = target * 0.8
		TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = target }):Play()
	end
end

------------------------------------------------------------------
-- Shop window
------------------------------------------------------------------
local _, shopBody = makeWindow("Shop", Color3.fromRGB(70, 200, 90))
new("UIListLayout", { Padding = UDim.new(0, 12), Parent = shopBody })

local shopRows = {}
for _, upgrade in Config.Upgrades do
	local row = new("Frame", {
		Size = UDim2.new(1, 0, 0, 120),
		BackgroundColor3 = DARK,
		Parent = shopBody,
	}, { corner(14) })
	local title = text({
		Position = UDim2.fromOffset(18, 10),
		Size = UDim2.new(1, -260, 0, 44),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = row,
	})
	text({
		Position = UDim2.fromOffset(18, 58),
		Size = UDim2.new(1, -260, 0, 30),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(200, 210, 255),
		Text = upgrade.description,
		Parent = row,
	})
	local buy = button({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -16, 0.5, 0),
		Size = UDim2.fromOffset(220, 76),
		BackgroundColor3 = Color3.fromRGB(70, 200, 90),
		Parent = row,
	}, function()
		remotes.BuyUpgrade:FireServer(upgrade.id)
	end)
	shopRows[upgrade.id] = { title = title, buy = buy, upgrade = upgrade }
end

local function refreshShop()
	for id, row in shopRows do
		local level = player:GetAttribute("Upgrade_" .. id) or 0
		local upgrade = row.upgrade
		row.title.Text = upgrade.name .. "  (Level " .. level .. "/" .. upgrade.maxLevel .. ")"
		if level >= upgrade.maxLevel then
			row.buy.Text = "MAX"
			row.buy.BackgroundColor3 = Color3.fromRGB(120, 120, 140)
		else
			local cost = Config.UpgradeCost(upgrade, level)
			row.buy.Text = "Buy " .. Format.Short(cost)
			row.buy.BackgroundColor3 = if coinValue() >= cost
				then Color3.fromRGB(70, 200, 90)
				else Color3.fromRGB(170, 80, 80)
		end
	end
end

------------------------------------------------------------------
-- Index window
------------------------------------------------------------------
local _, indexBody = makeWindow("Puff Index", Color3.fromRGB(70, 160, 255))
local selectedEgg = Config.Eggs[1].id

local tabs = new("ScrollingFrame", {
	Size = UDim2.new(0, 170, 1, -60),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Parent = indexBody,
}, { new("UIListLayout", { Padding = UDim.new(0, 8) }) })

local grid = new("Frame", {
	Position = UDim2.fromOffset(186, 0),
	Size = UDim2.new(1, -186, 1, -140),
	BackgroundTransparency = 1,
	Parent = indexBody,
}, {
	new("UIGridLayout", {
		CellSize = UDim2.fromOffset(112, 140),
		CellPadding = UDim2.fromOffset(12, 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

local progressBack = new("Frame", {
	Position = UDim2.new(0, 186, 1, -128),
	Size = UDim2.new(1, -186, 0, 44),
	BackgroundColor3 = Color3.fromRGB(20, 24, 45),
	Parent = indexBody,
}, { corner(12) })
local progressFill = new("Frame", {
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = Color3.fromRGB(90, 220, 110),
	Parent = progressBack,
}, { corner(12) })
local progressText = text({ Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = progressBack })

local rewardText = text({
	Position = UDim2.new(0, 186, 1, -72),
	Size = UDim2.new(1, -420, 0, 60),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.fromRGB(255, 225, 70),
	Parent = indexBody,
})
local claimButton = button({
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 1, -72),
	Size = UDim2.fromOffset(220, 66),
	Parent = indexBody,
}, function()
	remotes.ClaimIndex:FireServer(selectedEgg)
end)

local totalText = text({
	Position = UDim2.new(0, 0, 1, -50),
	Size = UDim2.fromOffset(170, 44),
	TextColor3 = Color3.fromRGB(200, 210, 255),
	Parent = indexBody,
})

local function puffCard(puffId: string, found: boolean, order: number)
	local info = Config.Puffs[puffId]
	local card = new("Frame", {
		LayoutOrder = order,
		BackgroundColor3 = if found then Config.RarityColors[info.rarity] else Color3.fromRGB(25, 28, 45),
		Parent = grid,
	}, { corner(14), stroke(Color3.fromRGB(20, 20, 40), 3) })

	-- The real 3D Puff (a black shape if you haven't found it yet)
	local view = new("ViewportFrame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 28),
		Size = UDim2.fromOffset(92, 64),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(200, 200, 210),
		LightDirection = Vector3.new(-1, -1, -1),
		Parent = card,
	})
	local camera = new("Camera", {
		FieldOfView = 40,
		CFrame = CFrame.lookAt(Vector3.new(0, 0.8, -info.size * 3.6), Vector3.new(0, 0.2, 0)),
		Parent = view,
	})
	view.CurrentCamera = camera
	local model = PuffModel.Build(puffId, not found)
	model:PivotTo(CFrame.Angles(0, 0.4, 0))
	model.Parent = view

	text({
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.new(1, -8, 0, 28),
		Text = if found then info.name else "???",
		Parent = card,
	})
	text({
		Position = UDim2.new(0, 4, 1, -50),
		Size = UDim2.new(1, -8, 0, 22),
		Text = info.rarity,
		Parent = card,
	})
	text({
		Position = UDim2.new(0, 4, 1, -28),
		Size = UDim2.new(1, -8, 0, 24),
		TextColor3 = Color3.fromRGB(150, 255, 150),
		Text = if found then "+" .. Format.Short(info.income) .. "/s" else "",
		Parent = card,
	})
end

local tabButtons = {}
local refreshIndex

for _, egg in Config.Eggs do
	tabButtons[egg.id] = button({
		Size = UDim2.new(1, -10, 0, 48),
		BackgroundColor3 = DARK,
		Text = egg.name,
		Parent = tabs,
	}, function()
		selectedEgg = egg.id
		refreshIndex()
	end)
end

function refreshIndex()
	for _, child in grid:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	local egg = Config.GetEgg(selectedEgg)
	local puffs = Config.EggPuffs(egg)
	local foundCount = 0
	for order, puffId in puffs do
		local found = player:GetAttribute("Found_" .. puffId) == true
		if found then
			foundCount += 1
		end
		puffCard(puffId, found, order)
	end

	progressFill.Size = UDim2.fromScale(foundCount / #puffs, 1)
	progressText.Text = foundCount .. " / " .. #puffs
	rewardText.Text = "Reward: " .. Format.Short(Config.IndexRewards[egg.id] or 0) .. " coins"

	local claimed = player:GetAttribute("Claimed_" .. egg.id) == true
	if claimed then
		claimButton.Text = "CLAIMED!"
		claimButton.BackgroundColor3 = Color3.fromRGB(120, 120, 140)
	elseif foundCount == #puffs then
		claimButton.Text = "CLAIM!"
		claimButton.BackgroundColor3 = Color3.fromRGB(70, 200, 90)
	else
		claimButton.Text = "Locked"
		claimButton.BackgroundColor3 = Color3.fromRGB(80, 85, 110)
	end

	for id, tab in tabButtons do
		tab.BackgroundColor3 = if id == selectedEgg then Color3.fromRGB(70, 160, 255) else DARK
	end

	local total, found = 0, 0
	for puffId, info in Config.Puffs do
		if not info.egg then
			continue -- special Puffs (like the Golden Puff) aren't in the Index
		end
		total += 1
		if player:GetAttribute("Found_" .. puffId) then
			found += 1
		end
	end
	totalText.Text = "Found " .. found .. "/" .. total
end

------------------------------------------------------------------
-- Eggs window: what each egg can give you
------------------------------------------------------------------
local _, eggsFrame = makeWindow("Eggs", Color3.fromRGB(255, 150, 60))
local eggsBody = new("ScrollingFrame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 8,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Parent = eggsFrame,
}, {
	new("UIGridLayout", {
		CellSize = UDim2.fromOffset(255, 330),
		CellPadding = UDim2.fromOffset(12, 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
for order, egg in Config.Eggs do
	local column = new("Frame", {
		LayoutOrder = order,
		BackgroundColor3 = DARK,
		Parent = eggsBody,
	}, { corner(14) })
	text({ Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 40), Text = egg.name, Parent = column })
	text({
		Position = UDim2.fromOffset(8, 50),
		Size = UDim2.new(1, -16, 0, 32),
		TextColor3 = Color3.fromRGB(255, 225, 70),
		Text = Format.Short(egg.price) .. " coins",
		Parent = column,
	})
	local total = 0
	for _, weight in egg.odds do
		total += weight
	end
	for i, puffId in Config.EggPuffs(egg) do
		local info = Config.Puffs[puffId]
		local percent = math.floor(egg.odds[puffId] / total * 1000 + 0.5) / 10
		text({
			Position = UDim2.fromOffset(12, 90 + (i - 1) * 36),
			Size = UDim2.new(1, -24, 0, 30),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Config.RarityColors[info.rarity],
			Text = info.name .. "  " .. percent .. "%  +" .. Format.Short(info.income) .. "/s",
			Parent = column,
		})
	end
	text({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 8, 1, -8),
		Size = UDim2.new(1, -16, 0, 50),
		TextColor3 = Color3.fromRGB(200, 210, 255),
		Text = if egg.nightOnly
			then "Middle hub, night only!"
			elseif egg.zone then "In " .. Config.Zones[egg.zone].name .. "!"
			else "Hatch it on your island!",
		Parent = column,
	})
end

------------------------------------------------------------------
-- Bonuses window: what sizes and mutations do
------------------------------------------------------------------
local _, bonusBody = makeWindow("Sizes & Mutations", Color3.fromRGB(190, 90, 255))
local function bonusColumn(x: number, heading: string, rows)
	local column = new("Frame", {
		Position = UDim2.new(x, if x == 0 then 0 else 6, 0, 0),
		Size = UDim2.new(0.5, -6, 1, 0),
		BackgroundColor3 = DARK,
		Parent = bonusBody,
	}, { corner(14) })
	text({ Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 44), Text = heading, Parent = column })
	for i, row in rows do
		text({
			Position = UDim2.fromOffset(16, 60 + (i - 1) * 52),
			Size = UDim2.new(1, -32, 0, 40),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = row[2],
			Text = row[1],
			Parent = column,
		})
	end
	return column
end
local sizeRows = {}
for _, id in Config.SizeOrder do
	local size = Config.Sizes[id]
	table.insert(sizeRows, {
		(if size.name == "" then "Normal" else size.name)
			.. "   "
			.. size.odds
			.. "%   x"
			.. size.multiplier
			.. " coins",
		size.color,
	})
end
local mutationRows = {}
for _, id in Config.MutationOrder do
	local mutation = Config.Mutations[id]
	table.insert(mutationRows, {
		mutation.name .. "   " .. mutation.chance .. "%   x" .. mutation.multiplier .. " coins",
		mutation.color,
	})
end
table.insert(mutationRows, { "🌙 Twice as likely at night!", Color3.fromRGB(200, 190, 255) })
bonusColumn(0, "📏 Sizes", sizeRows)
bonusColumn(0.5, "✨ Mutations", mutationRows)

------------------------------------------------------------------
-- Travel window: go home, to the hub, or to a world you unlocked
------------------------------------------------------------------
local _, travelBody = makeWindow("Travel", Color3.fromRGB(60, 190, 200))
local travelList = new("ScrollingFrame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 8,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Parent = travelBody,
}, {
	new("UIGridLayout", {
		CellSize = UDim2.fromOffset(255, 120),
		CellPadding = UDim2.fromOffset(12, 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
local travelButtons = {}
local function travelCard(order: number, target: string, title: string, color: Color3)
	local card = new("Frame", { LayoutOrder = order, BackgroundColor3 = DARK, Parent = travelList }, { corner(14) })
	text({ Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 0, 38), Text = title, Parent = card })
	local go = button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.new(1, -24, 0, 58),
		BackgroundColor3 = color,
		Text = "Go!",
		Parent = card,
	}, function()
		remotes.Teleport:FireServer(target)
		if openWindow then
			openWindow.Visible = false
			openWindow = nil
		end
	end)
	travelButtons[target] = go
end
travelCard(1, "Home", "🏠 My Island", Color3.fromRGB(70, 200, 90))
travelCard(2, "Hub", "🌟 Golden Arena", Color3.fromRGB(230, 170, 40))
local zoneOrder = {}
for zoneId, zone in Config.Zones do
	table.insert(zoneOrder, { id = zoneId, zone = zone })
end
table.sort(zoneOrder, function(a, b)
	return a.zone.unlockCost < b.zone.unlockCost
end)
for i, entry in zoneOrder do
	travelCard(2 + i, entry.id, entry.zone.name, Color3.fromRGB(80, 140, 255))
end

local function refreshTravel()
	for _, entry in zoneOrder do
		local go = travelButtons[entry.id]
		local unlocked = player:GetAttribute("Unlocked_" .. entry.id) == true
		go.Text = if unlocked then "Go!" else "🔒 " .. Format.Short(entry.zone.unlockCost)
		go.BackgroundColor3 = if unlocked then Color3.fromRGB(80, 140, 255) else Color3.fromRGB(110, 110, 130)
	end
end

------------------------------------------------------------------
-- Menu buttons on the left
------------------------------------------------------------------
local menu = new("Frame", {
	Name = "Menu",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 16, 0.53, 0),
	Size = UDim2.fromOffset(220, 270),
	BackgroundTransparency = 1,
	Parent = screen,
}, { new("UIListLayout", { Padding = UDim.new(0, 12) }) })
fitScale(new("UIScale", { Parent = menu }))

local function openFromMenu(title: string)
	toggleWindow(title)
	refreshShop()
	refreshIndex()
	refreshTravel()
end

-- A bright shine that sweeps across a button every few seconds
local function addShine(b: GuiObject, delay: number)
	b.ClipsDescendants = true
	local shine = new("Frame", {
		Name = "Shine",
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(0.35, 1),
		Position = UDim2.fromScale(-0.4, 0),
		ZIndex = (b.ZIndex or 1) + 1,
		Parent = b,
	}, {
		new("UIGradient", {
			Rotation = 20,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.5, 0.2),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}),
	})
	task.spawn(function()
		task.wait(delay)
		while shine.Parent do
			shine.Position = UDim2.fromScale(-0.4, 0)
			TweenService
				:Create(shine, TweenInfo.new(0.7, Enum.EasingStyle.Quad), { Position = UDim2.fromScale(1.1, 0) })
				:Play()
			task.wait(4.5)
		end
	end)
end

-- A playful wiggle every few seconds, to catch the eye
local function addWiggle(b: GuiObject, delay: number)
	task.spawn(function()
		task.wait(delay)
		while b.Parent do
			for _, angle in { -10, 9, -6, 4, 0 } do
				TweenService:Create(b, TweenInfo.new(0.08), { Rotation = angle }):Play()
				task.wait(0.08)
			end
			task.wait(6)
		end
	end)
end

for i, entry in
	{
		{ title = "Shop", label = "🛒 Shop", color = Color3.fromRGB(240, 60, 70) },
		{ title = "Puff Index", label = "📖 Index", color = Color3.fromRGB(60, 170, 255) },
		{ title = "Travel", label = "🌍 Travel", color = Color3.fromRGB(60, 190, 200) },
	}
do
	local b = button({
		Size = UDim2.fromOffset(220, 74),
		BackgroundColor3 = entry.color,
		Font = Enum.Font.LuckiestGuy,
		Text = entry.label,
		Parent = menu,
	}, function()
		openFromMenu(entry.title)
	end)
	addShine(b, i * 0.6)
end

-- Square icon buttons on the right side
local side = new("Frame", {
	Name = "Side",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -16, 0.45, 0),
	Size = UDim2.fromOffset(90, 300),
	BackgroundTransparency = 1,
	Parent = screen,
}, { new("UIListLayout", { Padding = UDim.new(0, 14) }) })
fitScale(new("UIScale", { Parent = side }))
button({
	Size = UDim2.fromOffset(86, 86),
	BackgroundColor3 = Color3.fromRGB(70, 200, 90),
	Text = "🏠",
	Parent = side,
}, function()
	remotes.Teleport:FireServer("Home")
end)
for i, entry in
	{
		{ title = "Eggs", label = "🥚", color = Color3.fromRGB(255, 140, 50) },
		{ title = "Sizes & Mutations", label = "✨", color = Color3.fromRGB(190, 90, 255) },
	}
do
	local b = button({
		Size = UDim2.fromOffset(86, 86),
		BackgroundColor3 = entry.color,
		Text = entry.label,
		Parent = side,
	}, function()
		openFromMenu(entry.title)
	end)
	addWiggle(b, 2 + i * 3)
end

------------------------------------------------------------------
-- Keep everything up to date
------------------------------------------------------------------
function Hud.Start()
	player.AttributeChanged:Connect(function()
		refreshStats()
		if windows["Shop"].Visible then
			refreshShop()
		end
		if windows["Puff Index"].Visible then
			refreshIndex()
		end
		if windows["Travel"].Visible then
			refreshTravel()
		end
	end)
	task.spawn(function()
		local leaderstats = player:WaitForChild("leaderstats")
		leaderstats:WaitForChild("Coins").Changed:Connect(function()
			if windows["Shop"].Visible then
				refreshShop()
			end
		end)
	end)
	refreshStats()
	refreshShop()
	refreshIndex()
	refreshTravel()
end

return Hud
