-- Cloud Snatchers server start-up. Starts every service and handles
-- players joining, respawning and leaving.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Services = script.Parent:WaitForChild("Services")

local Data = require(Services:WaitForChild("DataService"))
local World = require(Services:WaitForChild("WorldService"))
local Puffs = require(Services:WaitForChild("PuffService"))
local Steal = require(Services:WaitForChild("StealService"))
local Bonk = require(Services:WaitForChild("BonkService"))
local Progress = require(Services:WaitForChild("ProgressService"))
local Golden = require(Services:WaitForChild("GoldenService"))

-- We spawn characters ourselves, after the player's island is ready.
Players.CharacterAutoLoads = false

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local notifyEvent = Instance.new("RemoteEvent")
notifyEvent.Name = "Notify"
notifyEvent.Parent = remotes
for _, name in { "BuyUpgrade", "ClaimIndex", "Hatched", "Sprint", "Fx", "Teleport" } do
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotes
end
remotes.Parent = ReplicatedStorage

local ctx = {
	Data = Data,
	World = World,
	Puffs = Puffs,
	Steal = Steal,
	Bonk = Bonk,
	Progress = Progress,
	Golden = Golden,
	Remotes = remotes,
}

function ctx.Notify(player: Player, text: string, color: Color3?)
	if player.Parent == Players then
		notifyEvent:FireClient(player, text, color)
	end
end

Data.Init(ctx)
World.Init(ctx)
Puffs.Init(ctx)
Steal.Init(ctx)
Bonk.Init(ctx)
Progress.Init(ctx)
Golden.Init(ctx)
Data.StartAutosave()

local function spawnCharacter(player: Player)
	if player.Parent == Players then
		player:LoadCharacter()
	end
end

local function onCharacterAdded(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.Died:Connect(function()
		task.wait(3)
		spawnCharacter(player)
	end)
	player:SetAttribute("Sprinting", false)
	Progress.ApplySpeed(player)
	Bonk.HookCharacter(player)
end

local function onPlayerAdded(player: Player)
	local _, willSave = Data.Load(player)
	if player.Parent ~= Players then
		Data.Release(player)
		return
	end
	Data.CreateLeaderstats(player)
	Progress.LoadPlayer(player)

	local island = World.Claim(player)
	if island then
		player.RespawnLocation = island.spawn
		Puffs.LoadPlayer(player)
	end

	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	spawnCharacter(player)

	task.wait(2)
	if island then
		ctx.Notify(player, "Welcome to Cloud Snatchers! Your Puffs make coins every second.")
		ctx.Notify(player, "Hatch eggs on your island, then snatch Puffs from other islands!")
	else
		ctx.Notify(player, "All islands are taken right now. You can explore from the middle.")
	end
	if not willSave then
		ctx.Notify(player, "Progress won't save on this server.", Color3.fromRGB(255, 170, 90))
	end
end

local function onPlayerRemoving(player: Player)
	Steal.OnPlayerRemoving(player)
	Golden.OnPlayerRemoving(player)
	Bonk.OnPlayerRemoving(player)
	Progress.OnPlayerRemoving(player)
	Puffs.UnloadPlayer(player)
	World.Release(player)
	Data.Save(player)
	Data.Release(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

game:BindToClose(function()
	Data.SaveAll()
end)

-- Every prompt in the game goes through here. The prompt's attributes were set
-- by the server, and each service double-checks the request.
ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, player: Player)
	local kind = prompt:GetAttribute("Kind")
	local ownerId = prompt:GetAttribute("OwnerId")
	local isOwner = ownerId == player.UserId

	local forEveryone = prompt:GetAttribute("Audience") == "Everyone"

	if kind == "Hatch" and (isOwner or forEveryone) then
		Puffs.Hatch(player, prompt:GetAttribute("EggId"))
	elseif kind == "Grab" then
		Golden.TryGrab(player)
	elseif kind == "Unlock" then
		Progress.UnlockZone(player, prompt:GetAttribute("ZoneId"))
	elseif kind == "Storage" and isOwner then
		Progress.BuyUpgrade(player, "Storage")
	elseif kind == "Lock" and isOwner then
		Steal.TryLock(player)
	elseif kind == "Sell" and isOwner then
		Puffs.Sell(player, prompt:GetAttribute("Slot"))
	elseif kind == "Snatch" and not isOwner then
		local owner = Players:GetPlayerByUserId(ownerId)
		if owner then
			Steal.TrySnatch(player, owner, prompt:GetAttribute("Slot"))
		end
	end
end)

-- Falling off the sky means you respawn on your island.
task.spawn(function()
	while true do
		task.wait(0.5)
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if humanoid and root and humanoid.Health > 0 and root.Position.Y < Config.SkyHeight - 100 then
				humanoid.Health = 0
			end
		end
	end
end)
