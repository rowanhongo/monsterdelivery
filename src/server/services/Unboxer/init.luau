--!strict
-- Unboxer  (server service)  (D81, docs/PROGRESSION_LOOP.md)
--
-- OWNS: the ? boxes after a run, box slots and the inventory.
--   * RouteRun hands over the boxes carried on a delivered run (Unboxer.addBoxes).
--   * Your pod's Unboxer cloud (back-right corner): E opens the Unboxer screen (client).
--   * OpenBox: one box -> one roll on your island's table (config/Boxes): gems, or an item
--     into the Inventory. BuyBoxSlot: one more slot for stars, up to your rebirth's cap.
--   Attributes: BoxSlots, Boxes (unopened, all islands). Inventory goes out as an event.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BoxLook = require(ReplicatedStorage.Shared.runner.BoxLook)
local Boxes = require(ReplicatedStorage.Shared.config.Boxes)
local Data = require(script.Parent.Data)
local Greybox = require(ReplicatedStorage.Shared.util.Greybox)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local Rebirth = require(script.Parent.Rebirth) :: any
local Session = require(script.Parent.Session) :: any
local Station = require(script.Parent.Station) :: any

local log = Logger.new("Unboxer")
local C = Palette.Core
local rng = Random.new()

local SPOT = Vector3.new(-13.5, 0, 14.5) -- pod-local: back-left, where the vehicle pad was (vehicles return with pod level 2)

local Unboxer = {}

local built: { [Player]: Instance } = {}

local function total(data: any): number
	local n = 0
	for _, c in data.Boxes do
		n += c
	end
	return n
end

local function publish(player: Player, data: any)
	player:SetAttribute("BoxSlots", data.BoxSlots)
	player:SetAttribute("Boxes", total(data))
	if data.EquippedItem and (data.Inventory[data.EquippedItem] or 0) <= 0 then
		data.EquippedItem = nil -- ran out
	end
	player:SetAttribute("EquippedItem", data.EquippedItem)
	Net.fireClient("Inventory", player, data.Inventory)
end

-- the boxes from a delivered run
function Unboxer.addBoxes(player: Player, island: string, n: number)
	local data = Data.get(player)
	if data == nil or n <= 0 then
		return
	end
	data.Boxes[island] = (data.Boxes[island] or 0) + n
	if data.Stats.Deliveries == 0 then -- your first boxes: the guide walks you to the Unboxer
		data.Tutorial.Guide = "Unbox"
		player:SetAttribute("Guide", "Unbox")
	end
	publish(player, data)
end

-- items you can take on a run (Stop Key is used at the Route Board instead)
Unboxer.RUN_ITEMS = { JuiceCan = true, BumpShield = true, Magnet = true }

-- RouteRun, as a run starts: uses up your equipped item and says which it was (or nil)
function Unboxer.useEquipped(player: Player): string?
	local data = Data.get(player)
	local id = data and data.EquippedItem
	if data == nil or id == nil or (data.Inventory[id] or 0) <= 0 then
		return nil
	end
	data.Inventory[id] -= 1
	publish(player, data)
	return id
end

-- a cloud with a big ? box floating over it, in the owner's pod
local function build(player: Player)
	local pod
	for _ = 1, 100 do
		pod = Station.pod(player)
		if pod or player.Parent == nil then
			break
		end
		task.wait(0.2)
	end
	if pod == nil or player.Parent == nil then
		return
	end
	local f = Greybox.folder(pod.Folder, "Unboxer")
	local base = pod.Frame * CFrame.new(SPOT)
	Greybox.ball(f, "Cloud", (base * CFrame.new(0, 1.5, 0)).Position, 9, C.CreamPaper)
	Greybox.ball(f, "Puff1", (base * CFrame.new(3.5, 1, 1)).Position, 6, C.CreamPaper)
	Greybox.ball(f, "Puff2", (base * CFrame.new(-3.2, 1, -1.2)).Position, 6, C.CreamPaper)
	-- the run's own ? box look (Jungle Juice's glass rainbow cube), big, over the cloud
	local box = Greybox.part(f, "Box", base * CFrame.new(0, 7, 0), Vector3.new(4.5, 4.5, 4.5), C.CreamPaper)
	BoxLook.dress(box)
	local sign = Greybox.sign(f, "Sign", base * CFrame.new(0, 12, 0), Vector2.new(9, 2.2), "UNBOXER", C.InkPlum, C.Butter)
	local label = sign:FindFirstChild("Label", true) :: TextLabel?
	if label then
		label.Font = Enum.Font.LuckiestGuy
	end
	local prompt = Greybox.prompt(box, "Open boxes", "Unboxer")
	prompt.MaxActivationDistance = 14
	prompt.Triggered:Connect(function(who)
		if who == player then
			Net.fireClient("UnboxerOpen", player)
		end
	end)
	built[player] = f
end

function Unboxer.init()
	Data.onLoaded(function(player, data)
		publish(player, data)
		task.spawn(build, player)
	end)
	Net.handle("OpenBox", function(player: Player)
		local data = Data.get(player)
		if data == nil then
			return { Ok = false }
		end
		local island
		for _, id in Boxes.Order do -- the best island's boxes first
			if (data.Boxes[id] or 0) > 0 then
				island = id
			end
		end
		if island == nil then
			return { Ok = false, Reason = "NoBoxes" }
		end
		data.Boxes[island] -= 1
		local drop = Boxes.roll(island, rng)
		local first = data.Tutorial.Guide == "Unbox"
		if first then
			-- everyone's first box is the same: a Gem Magnet, to show them the Inventory
			drop = { Id = "Magnet", Weight = 0 }
			-- next: train Wing Power on your Sky Trampoline (Trampoline service ends it), then the
			-- bandana once you can afford it (2026-11-22: training first, the bandana waits)
			data.Tutorial.Guide = "Train"
			player:SetAttribute("Guide", "Train")
		end
		local out: any = { Id = drop.Id, Island = island }
		if drop.Id == "Gems" then
			Session.addTips(player, drop.Amount or 0)
			out.Amount = drop.Amount
			out.Name = tostring(drop.Amount) .. " gems"
			out.Rarity = "Common"
		else
			data.Inventory[drop.Id] = (data.Inventory[drop.Id] or 0) + 1
			local item = Boxes.Items[drop.Id]
			out.Name = item and item.Name or drop.Id
			out.Rarity = item and item.Rarity or "Common"
			out.Info = item and item.Info
		end
		if first then -- and it's already on for your next run: you see it pull gems in
			data.EquippedItem = drop.Id
		end
		publish(player, data)
		log:info("opened", { player = player.UserId, island = island, drop = drop.Id })
		out.First = first
		return { Ok = true, Drop = out }
	end)
	Net.handle("EquipItem", function(player: Player, id: any)
		local data = Data.get(player)
		if data == nil then
			return { Ok = false }
		end
		if id ~= nil and (type(id) ~= "string" or not Unboxer.RUN_ITEMS[id] or (data.Inventory[id] or 0) <= 0) then
			return { Ok = false }
		end
		data.EquippedItem = id
		publish(player, data)
		return { Ok = true }
	end)
	Net.handle("BuyBoxSlot", function(player: Player)
		local data = Data.get(player)
		if data == nil then
			return { Ok = false }
		end
		if data.BoxSlots >= Rebirth.slotCap(data.Rebirths) then
			return { Ok = false, Reason = "Cap" }
		end
		local cost = Boxes.slotCost(data.BoxSlots)
		if cost == nil or ((player:GetAttribute("Tips") :: number?) or 0) < cost then
			return { Ok = false, Reason = "Gems" }
		end
		Session.addTips(player, -cost)
		data.BoxSlots += 1
		publish(player, data)
		return { Ok = true }
	end)
end

function Unboxer.start()
	Players.PlayerRemoving:Connect(function(p)
		if built[p] then
			built[p]:Destroy()
			built[p] = nil
		end
	end)
end

return Unboxer
