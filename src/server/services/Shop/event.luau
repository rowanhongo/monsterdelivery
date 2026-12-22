--!strict
-- Shop/event  (server)  Skullduggery
--
-- THE EVENT'S CANDY CANES AND ITS SHOP (config/Event has every number; the user, 2026-12-22: "all
-- three": ground out on tours, bought in packs, or an item outright for Robux). Everything here
-- asks Event.phase first, so none of it does anything before the event starts:
--   * EARNED only while it's on: on every tour (services/Night's finish calls EventShop.tour), the
--     canes floating in the rooms (Night/coins), and once a day for the first tour finished.
--   * SPENT while it's on and for Event.SpendDays after: an item for its canes, once, worn at once.
--   * ROBUX only while it's on: cane packs and items, as developer products, granted by
--     services/Shop's one ProcessReceipt (goodsOf, granted). A product id of 0 is never prompted.
-- The canes are in the profile's Events.<Event.Id> and on the player as "Canes". Never lost: they
-- stay in the profile when it's over.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cosmetics = require(ReplicatedStorage.Shared.config.Cosmetics)
local Event = require(ReplicatedStorage.Shared.config.Event)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)

local Analytics = require(script.Parent.Parent.Analytics) :: any
local Data = require(script.Parent.Parent.Data) :: any
local Wardrobe = require(script.Parent.Parent.Wardrobe) :: any

local log = Logger.new("EventShop")

local EventShop = {}

-- what a tour paid, for the result card: all of it (the ones picked up too), and the daily
-- first tour's part of it
export type Paid = { total: number, daily: number }

-- this event's part of a profile
local function stateOf(d: any): any
	d.Events = d.Events or {}
	local e = d.Events[Event.Id]
	if e == nil then
		e = { Canes = 0, Day = -1 }
		d.Events[Event.Id] = e
	end
	return e
end

local function show(player: Player)
	local d = Data.get(player)
	if d then
		player:SetAttribute("Canes", stateOf(d).Canes)
	end
end

local function money(player: Player): any
	local d = Data.get(player)
	return { name = "CandyCanes", balance = if d then stateOf(d).Canes else 0 }
end

local function itemOf(kind: any, id: any): Event.Sold?
	for _, it in Event.Items do
		if it.kind == kind and it.id == id then
			return it
		end
	end
	return nil
end

-- canes into a player's pocket (the ones floating in a room; the rest is EventShop.tour's)
function EventShop.add(player: Player, amount: number)
	local d = Data.get(player)
	if d == nil or Event.phase() ~= "on" then
		return
	end
	stateOf(d).Canes += amount
	show(player)
end

-- a tour finished: its pay, and the day's first one's. `found`: the ones picked up on it (paid
-- already). nil when the event isn't on
function EventShop.tour(player: Player, won: boolean, found: number): Paid?
	local d = Data.get(player)
	if d == nil or Event.phase() ~= "on" then
		return nil
	end
	local e = stateOf(d)
	local C = Event.Canes
	local pay = C.played + (if won then C.won else 0)
	local daily = 0
	local today = Cosmetics.today()
	if e.Day ~= today then
		e.Day = today
		daily = C.daily
	end
	e.Canes += pay + daily
	show(player)
	local gameplay = Enum.AnalyticsEconomyTransactionType.Gameplay.Name
	Analytics.earn(player, pay, gameplay, "tour", money(player))
	Analytics.earn(player, found, gameplay, "pickups", money(player))
	Analytics.earn(
		player,
		daily,
		Enum.AnalyticsEconomyTransactionType.TimedReward.Name,
		"first tour today",
		money(player)
	)
	return { total = pay + daily + found, daily = daily }
end

--------------------------------------------------------------------------------- buying with canes

local function buy(player: Player, it: Event.Sold)
	local d = Data.get(player)
	if d == nil or not Event.open() or Wardrobe.has(player, it.kind, it.id) then
		return
	end
	local e = stateOf(d)
	local key = Cosmetics.key(it.kind, it.id)
	Analytics.step(player, "Shop", "Buy pressed", { it.kind, it.id, "event" })
	if e.Canes < it.canes then
		local need = it.canes - e.Canes
		Analytics.event(player, "CantAfford", need, { it.kind, it.id, "event" })
		Net.fireClient("WardrobeSaid", player, "short", { need = need, canes = true })
		return
	end
	-- (nothing between these waits, so it can't be paid for twice)
	if not Wardrobe.give(player, it.kind, it.id) then
		return
	end
	e.Canes -= it.canes
	show(player)
	Analytics.step(player, "Shop", "Bought", { it.kind, it.id, "event" })
	Analytics.spend(
		player,
		it.canes,
		Enum.AnalyticsEconomyTransactionType.Shop.Name,
		key,
		money(player)
	)
	log:info("bought", { player = player.Name, item = key, canes = it.canes })
	Net.fireClient("WardrobeSaid", player, "done", { action = "buy", kind = it.kind, id = it.id })
end

-------------------------------------------------------------------------------------- for Robux

local function byProduct(product: number): (Event.Pack?, Event.Sold?)
	if product == 0 then
		return nil, nil
	end
	for _, p in Event.Packs do
		if p.product == product then
			return p, nil
		end
	end
	for _, it in Event.Items do
		if it.product == product then
			return nil, it
		end
	end
	return nil, nil
end

-- which Robux offer a product is, for the analytics (nil: not the event's)
function EventShop.offerOf(product: number): string?
	local pack, item = byProduct(product)
	return if pack then "CanePacks" elseif item then "EventItem" else nil
end

-- what a product gives: its name, how to give it and take it back, on the profile's data
-- (services/Shop's goodsOf). Granted whatever the phase: they have paid. An item they have by then
-- (bought with canes while the prompt was open) pays its canes instead.
function EventShop.goodsOf(product: number): (string?, ((any) -> ())?, ((any) -> ())?)
	local pack, item = byProduct(product)
	if pack then
		return pack.id,
			function(d)
				stateOf(d).Canes += pack.canes
			end,
			function(d)
				stateOf(d).Canes -= pack.canes
			end
	elseif item then
		local key = Cosmetics.key(item.kind, item.id)
		local had = false
		return key,
			function(d)
				had = d.Cosmetics.Owned[key] == true
				if had then
					stateOf(d).Canes += item.canes
				else
					d.Cosmetics.Owned[key] = true
				end
			end,
			function(d)
				if had then
					stateOf(d).Canes -= item.canes
				else
					d.Cosmetics.Owned[key] = nil
				end
			end
	end
	return nil, nil, nil
end

-- a receipt granted: on their screen, and an item on them. Returns its offer (offerOf)
function EventShop.granted(player: Player, product: number): string?
	local pack, item = byProduct(product)
	if pack == nil and item == nil then
		return nil
	end
	show(player)
	if pack then
		Analytics.earn(
			player,
			pack.canes,
			Enum.AnalyticsEconomyTransactionType.IAP.Name,
			pack.id,
			money(player)
		)
	elseif item then
		Wardrobe.bought(player, item.kind, item.id)
	end
	return EventShop.offerOf(product)
end

local function prompt(player: Player, product: number, fields: { string })
	if product == 0 or Event.phase() ~= "on" then
		return
	end
	local offer = EventShop.offerOf(product)
	Analytics.step(player, "RobuxOffer", "Prompt opened", fields, offer)
	MarketplaceService:PromptProductPurchase(player, product)
end

---------------------------------------------------------------------------------------- the start

local lastAsk: { [Player]: number } = {}

function EventShop.init()
	Net.listen("EventShop", function(player: Player, action: any, id: any, kind: any)
		if not (Net.isString(action, 8) and Net.isString(id, 32)) then
			return
		end
		local now = os.clock()
		if now - (lastAsk[player] or 0) < 0.25 then
			return
		end
		lastAsk[player] = now
		if action == "pack" then
			for _, p in Event.Packs do
				if p.id == id then
					prompt(player, p.product, { "CanePacks", p.id, "shop" })
				end
			end
			return
		end
		local it = itemOf(kind, id)
		if it == nil then
			return
		end
		if action == "buy" then
			buy(player, it)
		elseif action == "robux" and not Wardrobe.has(player, it.kind, it.id) then
			prompt(player, it.product, { "EventItem", Cosmetics.key(it.kind, it.id), "shop" })
		end
	end)
	Data.onLoaded(show)
	Players.PlayerRemoving:Connect(function(player)
		lastAsk[player] = nil
	end)
end

return EventShop
