--!strict
-- Wardrobe  (server service)  Skullduggery
--
-- OWNS: what each player has bought and wears (config/Cosmetics; the user, 2026-12-07: the inventory
--   pad at the lobby's mirror to wear things, the shop's pad at the stall to buy them).
--   * BUY (the shop, controllers/Shop): an item from TODAY'S STOCK costs its doubloons, once; it's
--     yours for good (profile Cosmetics.Owned).
--   * EQUIP / OFF: one of each kind. The free one of a kind needs no buying.
--   * What's worn is on the player for every screen: attributes "Hat", "Knife", "Revolver"
--     (ids; "" = none for a hat, the free skin for a weapon), and what's owned on "Owned"
--     (the keys, comma separated) for the dressing room's own screen.
--   * THE HAT sits on the skull (a "WornHat" model welded to the Head's HatAttachment), every
--     spawn, the tour too. THE SKINS repaint the weapons on the belt (services/Night/hands).
--   NO PETS (2026-12-18; the user: "they're not adding anything, so you can remove them... Everywhere
--   else"): the four pets, their shop tab, the pet hats, the bots' pets all went; an owner of one
--   keeps nothing for it (services/Wardrobe drops the old keys).
--   * THE UPDATE'S GIFT: things everyone gets for joining while it's on (config/Cosmetics.Gift).
--   * Wardrobe.give: an item won, not bought (services/Rewards).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cosmetics = require(ReplicatedStorage.Shared.config.Cosmetics)
local CosmeticModels = require(ReplicatedStorage.Shared.util.CosmeticModels)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)

local Data = require(script.Parent.Data) :: any
local Stock = require(script.Parent.Shop.stock)
local Hands = require(script.Parent.Night.hands)
local Analytics = require(script.Parent.Analytics) :: any

local log = Logger.new("Wardrobe")

local Wardrobe = {}

local SKULL_WIDTH = 0.83 -- the skeleton's Head at the size the hats were made for

local function cosmetics(player: Player): any
	local d = Data.get(player)
	if d == nil then
		return nil
	end
	if type(d.Cosmetics) ~= "table" then
		d.Cosmetics = { Owned = {}, Hat = "", Knife = "", Revolver = "" }
	end
	local c = d.Cosmetics
	-- (the pets went, 2026-12-18: a profile from before forgets its pet, its pet's hat and the pets
	-- it owned)
	if c.Pet ~= nil or c.PetHat ~= nil then
		c.Pet, c.PetHat = nil, nil
		for key in c.Owned do
			if string.sub(key, 1, 5) == "Pets/" then
				c.Owned[key] = nil
			end
		end
	end
	return c
end

local function owns(c: any, kind: string, id: string): boolean
	local item = Cosmetics.find(kind, id)
	return item ~= nil and (Cosmetics.free(item) or c.Owned[Cosmetics.key(kind, id)] == true)
end

-- the hat on a body (or none)
local function wearHat(character: Model, id: string)
	-- (also the bots': Wardrobe.wearHat)
	local old = character:FindFirstChild("WornHat")
	if old then
		old:Destroy()
	end
	if id == "" then
		return
	end
	local head = character:FindFirstChild("Head") :: BasePart?
	local spot = head and head:FindFirstChild("HatAttachment") :: Attachment?
	if head == nil then
		return
	end
	local s = head.Size.X / SKULL_WIDTH
	local hat = CosmeticModels.hat(id, s)
	if hat == nil then
		return
	end
	hat.Name = "WornHat"
	local r = hat.PrimaryPart :: BasePart
	local w = Instance.new("Weld")
	w.Part0 = head
	w.Part1 = r
	-- (2026-12-18) each hat was fitted on this skull in Blender: its Root sits its "Seat" below the
	-- top of the skull (the HatAttachment), square on
	local seat = (hat:GetAttribute("Seat") or 0) :: number
	w.C0 = CFrame.new(
		(if spot then spot.Position else Vector3.new(0, head.Size.Y / 2, 0))
			- Vector3.new(0, seat * s, 0)
	)
	w.Parent = r
	hat.Parent = character
end

-- every attribute from the profile
local function publish(player: Player)
	local c = cosmetics(player)
	if c == nil then
		return
	end
	local keys = {}
	for k, yes in c.Owned do
		if yes then
			table.insert(keys, k)
		end
	end
	table.sort(keys)
	player:SetAttribute("Owned", table.concat(keys, ","))
	for _, k in Cosmetics.Kinds do
		player:SetAttribute(k.slot, c[k.slot] or "")
	end
end

local function dress(player: Player)
	local character = player.Character
	local c = cosmetics(player)
	if character == nil or c == nil then
		return
	end
	wearHat(character, c.Hat or "")
	Hands.reskin(character)
end

-- THE UPDATE'S GIFT (config/Cosmetics.Gift): into their things as they come in, so nobody can miss
-- it; "GiftNew" on them till they've pressed TAKE on the window that says so (controllers/UpdateGift)
local function gift(player: Player)
	local c = cosmetics(player)
	local G = Cosmetics.Gift
	if c == nil or c.Gift == G.id or not Cosmetics.giving() then
		return
	end
	for _, e in G.items do
		c.Owned[Cosmetics.key(e.kind, e.id)] = true
	end
	player:SetAttribute("GiftNew", true)
end

-- SOMETHING NEW, said on their screen (controllers/Equipped): `worn`, it's on; `also`, the names of
-- what came with it
local function told(player: Player, kind: string, id: string, worn: boolean, also: { string }?)
	Net.fireClient(
		"WardrobeSaid",
		player,
		"new",
		{ kind = kind, id = id, worn = worn, also = also or {} }
	)
end

local lastAsk: { [Player]: number } = {}
local function onWardrobe(player: Player, action: any, kind: any, id: any)
	if not (Net.isString(action, 8) and Net.isString(kind, 16) and Net.isString(id, 32)) then
		return
	end
	-- (a few a second at most: each one re-dresses the skeleton on everyone's screen)
	local now = os.clock()
	if now - (lastAsk[player] or 0) < 0.25 then
		return
	end
	lastAsk[player] = now
	local c = cosmetics(player)
	local item = Cosmetics.find(kind, id)
	local slot = nil
	for _, k in Cosmetics.Kinds do
		if k.kind == kind then
			slot = k.slot
		end
	end
	if c == nil or item == nil or slot == nil then
		return
	end
	local d = Data.get(player)
	if action == "buy" then
		if owns(c, kind, id) then
			return
		end
		Analytics.step(player, "Shop", "Buy pressed", { kind, id })
		-- only what's in this player's stock now (services/Shop/stock): the hour may have turned
		-- while the shop was open, and a client can ask for anything
		if not Stock.has(player, kind, id) then
			Net.fireClient("WardrobeSaid", player, "gone", { kind = kind, id = id })
			return
		end
		if (d.Doubloons or 0) < item.price then
			Analytics.event(player, "CantAfford", item.price - (d.Doubloons or 0), { kind, id })
			Net.fireClient(
				"WardrobeSaid",
				player,
				"short",
				{ need = item.price - (d.Doubloons or 0) }
			)
			return
		end
		d.Doubloons -= item.price
		player:SetAttribute("Doubloons", d.Doubloons)
		Analytics.step(player, "Shop", "Bought", { kind, id })
		Analytics.spend(
			player,
			item.price,
			Enum.AnalyticsEconomyTransactionType.Shop.Name,
			Cosmetics.key(kind, id)
		)
		c.Owned[Cosmetics.key(kind, id)] = true
		log:info(
			"bought",
			{ player = player.Name, item = Cosmetics.key(kind, id), price = item.price }
		)
		-- (bought means worn)
		c[slot] = id
		told(player, kind, id, true)
	elseif action == "equip" then
		if not owns(c, kind, id) or c[slot] == id then
			return
		end
		Analytics.step(player, "Inventory", "Equipped", { kind, id })
		c[slot] = id
	elseif action == "off" then
		-- (a hat can come off; a weapon goes back to its free skin)
		if c[slot] == "" then
			return
		end
		c[slot] = ""
	elseif action == "gift" then
		-- (TAKE pressed: they've been told, and the first of them goes on)
		if player:GetAttribute("GiftNew") ~= true then
			return
		end
		player:SetAttribute("GiftNew", nil)
		c.Gift = Cosmetics.Gift.id
		local first = Cosmetics.Gift.items[1]
		if kind ~= first.kind or id ~= first.id then
			return
		end
		-- (one they've picked themselves stays on)
		local worn = c[slot] == "" or c[slot] == nil or c[slot] == id
		if worn then
			c[slot] = id
		end
		local also = {}
		for k = 2, #Cosmetics.Gift.items do
			local e = Cosmetics.Gift.items[k]
			table.insert(also, (Cosmetics.find(e.kind, e.id) :: any).name)
		end
		told(player, kind, id, worn, also)
		Analytics.event(player, "GiftTaken", 1, { Cosmetics.Gift.id })
	else
		return
	end
	Data.push(player)
	publish(player)
	dress(player)
	Net.fireClient("WardrobeSaid", player, "done", { action = action, kind = kind, id = id })
end

-- give `player` an item for keeps (won, not bought: services/Rewards); false if they had it.
-- WORN AT ONCE, as a bought one is (the user, 2026-12-07: "when I get like a new pet or a new skin,
-- like if I bought one, just auto equip it for me, and then tell me... You can unequip or something
-- in the inventory"); the giver's message says so.
function Wardrobe.give(player: Player, kind: string, id: string): boolean
	local c = cosmetics(player)
	local item = Cosmetics.find(kind, id)
	if c == nil or item == nil or owns(c, kind, id) then
		return false
	end
	c.Owned[Cosmetics.key(kind, id)] = true
	for _, k in Cosmetics.Kinds do
		if k.kind == kind then
			c[k.slot] = id
		end
	end
	Data.push(player)
	publish(player)
	dress(player)
	told(player, kind, id, true)
	return true
end

-- does `player` have it (bought, won, or a kind's free one)
-- a hat on any skeleton (the bots: services/Night/bots); "" takes it off
function Wardrobe.wearHat(character: Model, id: string)
	wearHat(character, id)
end

function Wardrobe.has(player: Player, kind: string, id: string): boolean
	local c = cosmetics(player)
	return c ~= nil and owns(c, kind, id)
end

function Wardrobe.init()
	-- the weapons' skins, by body
	Hands.skins(function(model: Model)
		local player = Players:GetPlayerFromCharacter(model)
		if player == nil then
			-- a bot's, rolled by services/Night/bots
			local knife, gun = model:GetAttribute("BotKnife"), model:GetAttribute("BotRevolver")
			return if type(knife) == "string" then Cosmetics.find("Knife", knife) else nil,
				if type(gun) == "string" then Cosmetics.find("Revolver", gun) else nil
		end
		local c = cosmetics(player)
		if c == nil then
			return nil, nil
		end
		local knife = Cosmetics.find("Knife", c.Knife or "")
		local gun = Cosmetics.find("Revolver", c.Revolver or "")
		return knife, gun
	end)
	Net.listen("Wardrobe", onWardrobe)
	Players.PlayerRemoving:Connect(function(player)
		lastAsk[player] = nil
	end)
end

function Wardrobe.start()
	Data.onLoaded(function(player: Player)
		gift(player)
		publish(player)
		dress(player)
	end)
	local function watch(player: Player)
		player.CharacterAdded:Connect(function(character)
			-- NO NAME FLOATING OVER ANYONE (the user, 2026-12-10: in the dark "the name tags of the
			-- real players are there, but for the bots are not. So remove the name tags for
			-- everybody"): Roblox's own name over a player's head, off, like the bots'
			local h = character:WaitForChild("Humanoid", 10)
			if h and h:IsA("Humanoid") then
				h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			end
			-- (once the body is built and armed: services/Bodies)
			character:WaitForChild("Head", 10)
			task.wait(0.5)
			if player.Character == character then
				dress(player)
			end
		end)
	end
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
end

return Wardrobe
