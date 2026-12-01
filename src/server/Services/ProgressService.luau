-- Shop upgrades (Speed, Bonk Power) and the Puff Index (which Puffs you've
-- found, and the coin rewards for finding every Puff from an egg).
--
-- Progress is shown to the player's own screen through attributes on their
-- Player object, for example "Upgrade_Speed" = 3, "Found_Sunny" = true,
-- "Claimed_Cloud" = true, "Income" = 12.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Format = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Format"))

local ProgressService = {}

local ctx
local lastRequest = {} -- [Player] = time, to ignore spammed button presses

local GREEN = Color3.fromRGB(130, 240, 140)
local RED = Color3.fromRGB(255, 110, 110)

local function tooFast(player: Player)
	local now = os.clock()
	if now - (lastRequest[player] or 0) < 0.25 then
		return true
	end
	lastRequest[player] = now
	return false
end

------------------------------------------------------------------
-- Upgrades
------------------------------------------------------------------
function ProgressService.Level(player: Player, upgradeId: string): number
	local data = ctx.Data.Get(player)
	return data and data.upgrades[upgradeId] or 0
end

function ProgressService.WalkSpeed(player: Player): number
	local upgrade = Config.GetUpgrade("Speed")
	return Config.NormalWalkSpeed + ProgressService.Level(player, "Speed") * upgrade.perLevel
end

function ProgressService.BonkPush(player: Player): number
	local upgrade = Config.GetUpgrade("Bonk")
	return Config.BonkPush + ProgressService.Level(player, "Bonk") * upgrade.perLevel
end

-- Sets the character's speed: normal, or slower while carrying a Puff.
function ProgressService.ApplySpeed(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local speed = ProgressService.WalkSpeed(player)
	if player:GetAttribute("Sprinting") then
		speed *= Config.SprintMultiplier
	end
	if ctx.Steal.IsCarrying(player) then
		speed *= Config.CarrySpeedFactor
	end
	if ctx.Golden.IsCarrying(player) then
		speed *= Config.Golden.CarrySpeedFactor
	end
	humanoid.WalkSpeed = speed
end

function ProgressService.BuyUpgrade(player: Player, upgradeId: any)
	if type(upgradeId) ~= "string" or tooFast(player) then
		return
	end
	local upgrade = Config.GetUpgrade(upgradeId)
	local data = ctx.Data.Get(player)
	if not upgrade or not data then
		return
	end
	local level = data.upgrades[upgradeId] or 0
	if level >= upgrade.maxLevel then
		ctx.Notify(player, upgrade.name .. " is already maxed out!", RED)
		return
	end
	local cost = Config.UpgradeCost(upgrade, level)
	if data.coins < cost then
		ctx.Notify(player, "You need " .. Format.Short(cost - data.coins) .. " more coins.", RED)
		return
	end

	ctx.Data.AddCoins(player, -cost)
	data.upgrades[upgradeId] = level + 1
	player:SetAttribute("Upgrade_" .. upgradeId, level + 1)
	ProgressService.ApplySpeed(player)
	if upgradeId == "Storage" then
		ctx.Puffs.RefreshCapacity(player)
	end
	ctx.Notify(player, upgrade.name .. " upgraded to level " .. (level + 1) .. "!", GREEN)
end

------------------------------------------------------------------
-- Index
------------------------------------------------------------------
function ProgressService.Discover(player: Player, puffId: string, silent: boolean?)
	local data = ctx.Data.Get(player)
	if not data or data.discovered[puffId] or not Config.Puffs[puffId] then
		return
	end
	data.discovered[puffId] = true
	player:SetAttribute("Found_" .. puffId, true)
	if not silent then
		ctx.Notify(player, "New Puff added to your Index: " .. Config.Puffs[puffId].name .. "!", GREEN)
	end
end

function ProgressService.ClaimIndex(player: Player, eggId: any)
	if type(eggId) ~= "string" or tooFast(player) then
		return
	end
	local egg = Config.GetEgg(eggId)
	local data = ctx.Data.Get(player)
	if not egg or not data or data.claimed[eggId] then
		return
	end
	for puffId in egg.odds do
		if not data.discovered[puffId] then
			ctx.Notify(player, "Find every Puff from the " .. egg.name .. " first!", RED)
			return
		end
	end
	local reward = Config.IndexRewards[eggId] or 0
	data.claimed[eggId] = true
	player:SetAttribute("Claimed_" .. eggId, true)
	ctx.Data.AddCoins(player, reward)
	ctx.Notify(player, egg.name .. " Index complete! +" .. Format.Short(reward) .. " coins", GREEN)
end

------------------------------------------------------------------
-- Worlds
------------------------------------------------------------------
function ProgressService.UnlockZone(player: Player, zoneId: any)
	if type(zoneId) ~= "string" or tooFast(player) then
		return
	end
	local zone = Config.Zones[zoneId]
	local data = ctx.Data.Get(player)
	if not zone or not data or data.unlocked[zoneId] then
		return
	end
	if data.coins < zone.unlockCost then
		ctx.Notify(
			player,
			"You need " .. Format.Short(zone.unlockCost - data.coins) .. " more coins to unlock " .. zone.name .. ".",
			RED
		)
		return
	end
	ctx.Data.AddCoins(player, -zone.unlockCost)
	data.unlocked[zoneId] = true
	player:SetAttribute("Unlocked_" .. zoneId, true)
	ctx.Notify(player, zone.name .. " unlocked! Walk through the portal.", GREEN)
	-- The portal shatters and the camera flies over to the new world
	ctx.Remotes.Fx:FireClient(player, "Unlock", Vector3.zero, nil, nil, zoneId)
end

------------------------------------------------------------------
-- Travel buttons: home, the hub, or a world you unlocked
------------------------------------------------------------------
local lastTeleport = {} -- [Player] = time

function ProgressService.Teleport(player: Player, target: any)
	if type(target) ~= "string" then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then
		return
	end
	-- No teleporting home with a snatched Puff or the Golden Puff!
	if ctx.Steal.IsCarrying(player) or ctx.Golden.IsCarrying(player) then
		ctx.Notify(player, "You can't teleport while carrying a Puff. Run!", RED)
		return
	end
	local now = os.clock()
	if now - (lastTeleport[player] or -math.huge) < Config.TeleportCooldown then
		return
	end
	local destination = ctx.World.TeleportSpot(player, target)
	if not destination then
		if Config.Zones[target] then
			ctx.Notify(player, "Unlock " .. Config.Zones[target].name .. " at its portal first!", RED)
		end
		return
	end
	lastTeleport[player] = now
	character:PivotTo(destination)
end

-- Copies saved progress onto the Player so their screen can show it.
function ProgressService.LoadPlayer(player: Player)
	local data = ctx.Data.Get(player)
	if not data then
		return
	end
	for _, entry in data.puffs do
		ProgressService.Discover(player, entry.id, true)
	end
	for upgradeId, level in data.upgrades do
		player:SetAttribute("Upgrade_" .. upgradeId, level)
	end
	for puffId in data.discovered do
		player:SetAttribute("Found_" .. puffId, true)
	end
	for eggId in data.claimed do
		player:SetAttribute("Claimed_" .. eggId, true)
	end
	for zoneId in data.unlocked do
		player:SetAttribute("Unlocked_" .. zoneId, true)
	end
end

function ProgressService.OnPlayerRemoving(player: Player)
	lastRequest[player] = nil
	lastTeleport[player] = nil
end

function ProgressService.Init(context)
	ctx = context
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	remotes:WaitForChild("BuyUpgrade").OnServerEvent:Connect(ProgressService.BuyUpgrade)
	remotes:WaitForChild("ClaimIndex").OnServerEvent:Connect(ProgressService.ClaimIndex)
	remotes:WaitForChild("Teleport").OnServerEvent:Connect(ProgressService.Teleport)
	remotes:WaitForChild("Sprint").OnServerEvent:Connect(function(player: Player, on: any)
		if type(on) ~= "boolean" or player:GetAttribute("Sprinting") == on then
			return
		end
		player:SetAttribute("Sprinting", on)
		ProgressService.ApplySpeed(player)
	end)
end

return ProgressService
