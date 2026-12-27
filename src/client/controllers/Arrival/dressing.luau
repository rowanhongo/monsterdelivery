--!strict
-- Arrival/dressing  (client)  Skullduggery
--
-- HOW TO PUT YOUR THINGS ON (the user, 2026-12-27: "people don't understand how to get their guns and
-- stuff equipped. So... can we show how to use the inventory and the shop?"): fifteen seconds in the
-- lobby, one lit button at a time (Arrival/guide's light and note), pressed for real:
--   what the update gave you -> INVENTORY -> your other gun -> EQUIP -> where the SHOP is
-- Straight after the tutorial, before any round; whoever skipped that has it after their first round.
-- Once ever ("Taught_equip"). services/Rounds holds you out of rounds till it's over ("Dressing").

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cosmetics = require(ReplicatedStorage.Shared.config.Cosmetics)
local Net = require(ReplicatedStorage.Shared.net)
local Equipped = require(script.Parent.Parent.Equipped)
local Wardrobe = require(script.Parent.Parent.Wardrobe)
local Guide = require(script.Parent.guide)
local Windows = require(script.Parent.Parent.Parent.ui.Windows)

local Dressing = {}

local player = Players.LocalPlayer

local NEW_ROUNDS = 5 -- only for those with fewer rounds than this behind them
local ORDER = { "Revolver", "Hats", "Knife" } -- what to try on first
local TRY = {
	Revolver = "Pick your other gun!",
	Hats = "Pick this hat!",
	Knife = "Pick your other knife!",
}

function Dressing.due(): boolean
	local tours = player:GetAttribute("RecTours")
	return player:GetAttribute("TaughtLoaded") == true
		and player:GetAttribute("Taught_equip") ~= true
		and (tonumber(tours) or 0) < NEW_ROUNDS
end

local function slotOf(kind: string): string
	for _, k in Cosmetics.Kinds do
		if k.kind == kind then
			return k.slot
		end
	end
	return kind
end

-- something of theirs they haven't got on
local function other(): (string?, any)
	local owned = "," .. tostring(player:GetAttribute("Owned") or "") .. ","
	for _, kind in ORDER do
		local on = player:GetAttribute(slotOf(kind)) or ""
		-- (one they were given before a plain one)
		for _, plain in { false, true } do
			for _, item in (Cosmetics :: any)[kind] :: { any } do
				local free = Cosmetics.free(item)
				local has = free
					or string.find(owned, "," .. Cosmetics.key(kind, item.id) .. ",", 1, true)
						~= nil
				-- (the plain gun is on when nothing else is)
				local worn = on == item.id or (on == "" and free and kind ~= "Hats")
				if has and free == plain and not worn and item.id ~= "" then
					return kind, item
				end
			end
		end
	end
	return nil, nil
end

local function away(): boolean
	return player:GetAttribute("InRound") == true
end

local function untilTrue(fn: () -> boolean, most: number): boolean
	local from = os.clock()
	while not fn() do
		if away() or os.clock() - from > most then
			return false
		end
		task.wait(0.05)
	end
	return true
end

local function find(gui: string, ...: string): Instance?
	local at: Instance? = player.PlayerGui:FindFirstChild(gui)
	for _, name in { ... } do
		at = at and at:FindFirstChild(name, true)
	end
	return at
end

local function sideButton(name: string): GuiObject?
	local cell = find("SideMenu", name)
	return cell and cell:FindFirstChildWhichIsA("TextButton") :: GuiObject?
end

local function inventoryUp(): boolean
	local g = player.PlayerGui:FindFirstChild("Wardrobe") :: ScreenGui?
	return g ~= nil and g.Enabled
end

-- (false: a round took them before it began, so it's still to come)
local function lesson(): boolean?
	-- 1. what they've been given (controllers/UpdateGift, then controllers/Equipped's card)
	if player:GetAttribute("GiftNew") == true then
		player:SetAttribute("GiftNow", true)
		-- (however long they look at it: never this over that)
		local taken = untilTrue(function()
			return player:GetAttribute("GiftNew") ~= true
		end, math.huge)
		player:SetAttribute("GiftNow", nil)
		if not taken then
			return false
		end
		task.wait(0.3)
	end
	untilTrue(function()
		return not Equipped.busy()
	end, 30)
	local kind, item = other()
	if away() then
		return false
	end
	if kind == nil then
		return nil
	end
	local slot = slotOf(kind)
	untilTrue(function()
		return sideButton("INVENTORY") ~= nil and (player.PlayerGui :: any).SideMenu.Enabled
	end, 10)

	-- 2. the inventory
	Wardrobe.openOn(kind)
	local went = Guide.point({
		title = "YOUR INVENTORY",
		line = "Your guns, knives and hats are in here. Open it!",
		target = function()
			return sideButton("INVENTORY")
		end,
		over = function()
			return away() or inventoryUp()
		end,
	})
	if went == "closed" or not untilTrue(inventoryUp, 8) then
		return nil
	end
	Net.fire("Dressing", "Inventory opened")
	task.wait(0.35)

	-- 3. another of theirs
	local function shownItem(): GuiObject?
		local view = find("Wardrobe", "View") :: GuiObject?
		if view == nil or not view.Visible then
			return nil
		end
		local act = view:FindFirstChild("Act", true)
		return act and act:FindFirstChildWhichIsA("GuiButton") :: GuiObject?
	end
	local function on(): boolean
		return player:GetAttribute(slot) == item.id
	end
	-- (its card, scrolled into sight: on a phone the third is below the fold)
	local function itsCard(): GuiObject?
		local grid = find("Wardrobe", "Items")
		local c = grid and grid:FindFirstChild(item.name) :: GuiObject?
		if c and grid and grid:IsA("ScrollingFrame") then
			local low = c.AbsolutePosition.Y
				+ c.AbsoluteSize.Y
				- grid.AbsolutePosition.Y
				- grid.AbsoluteWindowSize.Y
			if low > -8 then
				grid.CanvasPosition += Vector2.new(0, low + 40)
			end
		end
		return c
	end
	itsCard()
	task.wait(0.15)
	went = Guide.point({
		title = "TRY IT",
		line = TRY[kind],
		target = itsCard,
		over = function()
			return away() or not inventoryUp() or shownItem() ~= nil
		end,
	})
	if went == "closed" or not untilTrue(function()
		return shownItem() ~= nil
	end, 1) then
		return nil
	end
	Net.fire("Dressing", "Item tapped")

	-- 4. on with it
	went = Guide.point({
		title = "PUT IT ON",
		line = "Press EQUIP!",
		target = shownItem,
		over = function()
			return away() or not inventoryUp() or on() or shownItem() == nil
		end,
	})
	if went == "closed" or not untilTrue(on, 1.5) then
		return nil
	end
	Net.fire("Dressing", "Equipped")
	-- (a moment to see it on)
	task.wait(1.6)
	Wardrobe.close()
	Windows.shutAll()
	task.wait(0.4)

	-- 5. and where more come from
	went = Guide.point({
		title = "WANT MORE?",
		line = "Pick up doubloons in rounds, then spend them in here!",
		button = "GOT IT",
		target = function()
			return sideButton("SHOP")
		end,
		over = away,
	})
	if went ~= "closed" and not away() then
		Net.fire("Dressing", "Finished")
	end
	return nil
end

-- Yields till it's done (or a round has taken them).
function Dressing.run()
	Net.fire("Dressing", "Started")
	local ok, why: any = pcall(lesson)
	if not ok then
		warn("[Dressing] " .. tostring(why))
	end
	player:SetAttribute("GiftNow", nil)
	Wardrobe.openOn(nil)
	if not (ok and why == false) then
		Net.fire("Taught", "equip")
	end
	Net.fire("Dressing", "over")
end

return Dressing
