-- Makes the world feel alive, only on your own screen (no network cost):
-- tree tops and bushes sway in the wind, the clouds under the islands
-- breathe, eggs on their stands wobble and hop now and then, and coins
-- pop out of Puffs to show what each one earns.
-- Only things near the camera move, so big maps stay cheap.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))

local Ambient = {}

local NEAR = 180 -- studs: farther things stand still
local COIN_NEAR = 70
local GOLD = Color3.fromRGB(255, 215, 70)

-- [BasePart] = { base, phase, kind }
local swaying: { [BasePart]: { base: CFrame, phase: number, kind: string } } = {}
-- [Model] = { base, phase, nextHop }
local eggs: { [Model]: { base: CFrame, phase: number, nextHop: number } } = {}
-- [Model] = next time a coin pops
local puffs: { [Model]: number } = {}

local function isEgg(model: Instance): boolean
	return model:IsA("Model")
		and model:FindFirstChild("Core") ~= nil
		and model:FindFirstChild("EggBottom") ~= nil
		and model.PrimaryPart ~= nil
end

local function track(instance: Instance)
	if instance:IsA("BasePart") and instance.Anchored then
		local name = instance.Name
		if name == "Leaves" or name == "Bush" then
			swaying[instance] = { base = instance.CFrame, phase = math.random() * 6.28, kind = "leaf" }
		elseif name == "Cloud" then
			swaying[instance] = { base = instance.CFrame, phase = math.random() * 6.28, kind = "cloud" }
		end
	elseif instance:IsA("Model") then
		if instance:GetAttribute("PuffId") and instance.Parent and instance.Parent.Name == "Puffs" then
			puffs[instance] = os.clock() + 1 + math.random() * 4
		elseif instance.Name == "Egg" or string.sub(instance.Name, -4) == " Egg" then
			task.defer(function()
				if isEgg(instance) then
					eggs[instance] = {
						base = instance:GetPivot(),
						phase = math.random() * 6.28,
						nextHop = os.clock() + 2 + math.random() * 5,
					}
				end
			end)
		end
	end
end

-- A gold coin with "+X" that jumps out of a Puff and fades away.
local function coinPop(model: Model)
	local body = model.PrimaryPart
	if not body then
		return
	end
	local id = model:GetAttribute("PuffId")
	if not id or not Config.Puffs[id] then
		return
	end
	local income = Config.PuffIncome(id, model:GetAttribute("Size"), model:GetAttribute("Mutation"))
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.2
	anchor.CFrame = CFrame.new(body.Position + Vector3.new(0, body.Size.Y * 0.6, 0))
	anchor.Parent = Workspace.CurrentCamera

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(110, 34)
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.MaxDistance = COIN_NEAR + 10
	gui.Parent = anchor
	local coin = Instance.new("TextLabel")
	coin.BackgroundTransparency = 1
	coin.Size = UDim2.fromScale(1, 1)
	coin.Font = Enum.Font.FredokaOne
	coin.TextScaled = true
	coin.TextColor3 = GOLD
	coin.Text = "🪙+" .. Format.Short(income)
	coin.Parent = gui
	local outline = Instance.new("UIStroke")
	outline.Thickness = 2
	outline.Color = Color3.fromRGB(90, 55, 0)
	outline.Parent = coin
	local scale = Instance.new("UIScale")
	scale.Scale = 0.3
	scale.Parent = coin

	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	TweenService:Create(anchor, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = anchor.CFrame * CFrame.new(math.random(-10, 10) / 10, 3.2, 0),
	}):Play()
	task.delay(0.9, function()
		TweenService:Create(coin, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
		TweenService:Create(outline, TweenInfo.new(0.5), { Transparency = 1 }):Play()
	end)
	task.delay(1.5, function()
		anchor:Destroy()
	end)
end

function Ambient.Start()
	local world = Workspace:WaitForChild("World")
	for _, d in world:GetDescendants() do
		track(d)
	end
	world.DescendantAdded:Connect(track)
	world.DescendantRemoving:Connect(function(d)
		swaying[d :: any] = nil
		eggs[d :: any] = nil
		puffs[d :: any] = nil
	end)

	local parts: { BasePart } = {}
	local frames: { CFrame } = {}
	local frame = 0
	RunService.RenderStepped:Connect(function()
		frame += 1
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		local eye = camera.CFrame.Position
		local t = os.clock()

		-- Leaves, bushes and clouds: every other frame is plenty
		if frame % 2 == 0 then
			table.clear(parts)
			table.clear(frames)
			for part, info in swaying do
				if (info.base.Position - eye).Magnitude < NEAR then
					local p = info.phase
					local cf
					if info.kind == "leaf" then
						-- A gust every few seconds on top of a soft sway
						local gust = math.max(0, math.sin(t * 0.7 + p * 0.3)) ^ 3 * 0.05
						cf = info.base
							* CFrame.Angles(
								math.sin(t * 1.4 + p) * 0.035 + gust,
								0,
								math.cos(t * 1.1 + p) * 0.035 + gust * 0.5
							)
					else
						cf = info.base * CFrame.new(0, math.sin(t * 0.5 + p) * 0.6, math.cos(t * 0.3 + p) * 0.4)
					end
					table.insert(parts, part)
					table.insert(frames, cf)
				end
			end
			if #parts > 0 then
				Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
			end
		end

		-- Eggs wobble, and every few seconds give a little hop and a shake
		for model, info in eggs do
			if model.Parent and (info.base.Position - eye).Magnitude < NEAR then
				local p = info.phase
				local lift = 0
				local shake = 0
				local since = t - info.nextHop
				if since > 0 then
					if since < 0.6 then
						local k = since / 0.6
						lift = math.sin(k * math.pi) * 0.9
						shake = math.sin(since * 40) * 0.18 * (1 - k)
					else
						info.nextHop = t + 3 + math.random() * 5
					end
				end
				model:PivotTo(
					info.base
						* CFrame.new(0, lift + math.sin(t * 2 + p) * 0.08, 0)
						* CFrame.Angles(math.sin(t * 1.6 + p) * 0.05 + shake, t * 0.4, math.cos(t * 1.3 + p) * 0.05)
				)
			end
		end

		-- Coins pop out of Puffs near you
		for model, nextPop in puffs do
			if t >= nextPop then
				puffs[model] = t + 4 + math.random() * 3
				local body = model.PrimaryPart
				if body and model.Parent and (body.Position - eye).Magnitude < COIN_NEAR then
					coinPop(model)
				end
			end
		end
	end)
end

return Ambient
