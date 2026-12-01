-- Snatching: grabbing another player's Puff, carrying it home, dropping it
-- when bonked, and the island lock shield. The server checks every step,
-- so a cheating client can't steal from far away or through a shield.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local StealService = {}

local ctx
local carrying = {} -- [thief] = { owner, slot, id, size, mutation, model }
local carriedFolder: Folder

local RED = Color3.fromRGB(255, 110, 110)
local GREEN = Color3.fromRGB(130, 240, 140)
local GOLD = Color3.fromRGB(255, 215, 90)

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

function StealService.IsCarrying(player: Player)
	return carrying[player] ~= nil
end

-- Stops a carry and cleans up. Returns what was being carried.
local function endCarry(thief: Player)
	local record = carrying[thief]
	if not record then
		return nil
	end
	carrying[thief] = nil
	if record.model then
		record.model:Destroy()
	end
	ctx.Progress.ApplySpeed(thief)
	return record
end

-- The Puff flies back to the pad it was taken from.
function StealService.ReturnToOwner(thief: Player, reason: string?)
	local record = endCarry(thief)
	if not record then
		return
	end
	local info = Config.Puffs[record.id]
	if record.owner.Parent == Players and ctx.World.GetIsland(record.owner) then
		ctx.Puffs.Place(record.owner, record.slot, record.id, record.size, record.mutation)
		ctx.Notify(record.owner, "Your " .. info.name .. " flew back home!", GREEN)
	end
	if thief.Parent == Players then
		ctx.Notify(thief, reason or "You dropped the Puff!", RED)
	end
end

function StealService.TrySnatch(thief: Player, owner: Player, slot: number)
	if thief == owner or carrying[thief] or type(slot) ~= "number" then
		return
	end
	local character, _, root = getAlive(thief)
	if not character then
		return
	end
	local head = character:FindFirstChild("Head")
	if not head then
		return
	end
	if ctx.Golden.IsCarrying(thief) then
		return
	end
	if not ctx.World.GetIsland(thief) then
		ctx.Notify(thief, "You need your own island to bring Puffs home to!", RED)
		return
	end
	local ownerIsland = ctx.World.GetIsland(owner)
	if not ownerIsland then
		return
	end
	if ownerIsland.locked then
		ctx.Notify(thief, "That island is shielded! Wait for the lock to run out.", RED)
		return
	end
	if not ctx.Puffs.FreeSlot(thief) then
		ctx.Notify(thief, "Your island is full! Sell a Puff or buy more Storage first.", RED)
		return
	end
	local model = ctx.Puffs.GetModel(owner, slot)
	if not model or (model:GetPivot().Position - root.Position).Magnitude > 14 then
		return
	end

	local entry = ctx.Puffs.GetEntry(owner, slot)
	if not entry then
		return
	end
	model = ctx.Puffs.Detach(owner, slot)
	local id = model:GetAttribute("PuffId")
	local name = Config.PuffName(id, entry.size, entry.mutation)

	-- No prompts while it is being carried.
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("ProximityPrompt") then
			descendant:Destroy()
		end
	end

	-- Stick it above the thief's head.
	local offset = CFrame.new(0, model:GetExtentsSize().Y / 2 + 1.2, 0)
	model:PivotTo(head.CFrame * offset)
	local weld = Instance.new("Weld")
	weld.Part0 = head
	weld.Part1 = model.PrimaryPart
	weld.C0 = offset
	weld.Parent = model.PrimaryPart
	model.Parent = carriedFolder
	model.PrimaryPart.Anchored = false

	carrying[thief] = {
		owner = owner,
		slot = slot,
		id = id,
		size = entry.size,
		mutation = entry.mutation,
		model = model,
	}
	ctx.Progress.ApplySpeed(thief)

	ctx.Notify(thief, "You snatched a " .. name .. "! Run back to your island!", GOLD)
	ctx.Notify(owner, thief.DisplayName .. " is snatching your " .. name .. "! Bonk them!", RED)
end

-- The thief made it home: the Puff changes owner.
local function deposit(thief: Player)
	local record = carrying[thief]
	if not ctx.Puffs.FreeSlot(thief) then
		StealService.ReturnToOwner(thief, "Your island is full, so the Puff flew home.")
		return
	end
	endCarry(thief)
	local info = Config.Puffs[record.id]
	ctx.Puffs.RemoveEntry(record.owner, record.slot)
	ctx.Puffs.AddPuff(thief, record.id, record.size, record.mutation)
	ctx.Data.AddSteal(thief)
	ctx.Notify(thief, "You got away with a " .. info.name .. "!", GREEN)
	if record.owner.Parent == Players then
		ctx.Notify(record.owner, thief.DisplayName .. " got away with your " .. info.name .. "!", RED)
	end
end

function StealService.OnBonked(player: Player)
	if carrying[player] then
		StealService.ReturnToOwner(player, "You got bonked and dropped the Puff!")
	end
end

function StealService.TryLock(player: Player)
	local island = ctx.World.GetIsland(player)
	if not island then
		return
	end
	if island.locked then
		ctx.Notify(player, "Your island is already shielded.", GOLD)
		return
	end
	local now = os.clock()
	if now < island.lockReadyAt then
		ctx.Notify(player, "Shield recharging: " .. math.ceil(island.lockReadyAt - now) .. "s", RED)
		return
	end

	island.lockReadyAt = now + Config.LockDuration + Config.LockCooldown
	ctx.World.SetLocked(island, true)
	ctx.Puffs.SetLocked(player, true)
	ctx.Notify(player, "Island shielded for " .. Config.LockDuration .. " seconds!", GREEN)

	local token = island.lockToken
	task.delay(Config.LockDuration, function()
		if island.lockToken == token and island.owner == player then
			ctx.World.SetLocked(island, false)
			ctx.Puffs.SetLocked(player, false)
			ctx.Notify(player, "Your shield ran out!", RED)
		end
	end)
end

function StealService.OnPlayerRemoving(player: Player)
	-- A thief who leaves drops the Puff.
	if carrying[player] then
		StealService.ReturnToOwner(player, nil)
	end
	-- If the owner leaves, Puffs being carried from them vanish (they stay saved as the owner's).
	for thief, record in carrying do
		if record.owner == player then
			endCarry(thief)
			ctx.Notify(thief, "The owner left, so the Puff floated away.", RED)
		end
	end
end

function StealService.Init(context)
	ctx = context
	carriedFolder = Instance.new("Folder")
	carriedFolder.Name = "CarriedPuffs"
	carriedFolder.Parent = Workspace

	-- Check carriers a few times per second: did they die, or reach home?
	task.spawn(function()
		while true do
			task.wait(0.2)
			for thief in carrying do
				local character, _, root = getAlive(thief)
				local record = carrying[thief]
				if not character or not record or not record.model.Parent then
					StealService.ReturnToOwner(thief, "You dropped the Puff!")
				else
					local home = ctx.World.GetIsland(thief)
					if home and ctx.World.IsOnIsland(home, root.Position) then
						deposit(thief)
					end
				end
			end
		end
	end)
end

return StealService
