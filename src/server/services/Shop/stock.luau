--!strict
-- Shop/stock  (server only)  Skullduggery
--
-- WHAT'S IN A PLAYER'S SHOP THIS HOUR (2026-12-17; the user: "everyone's stocking should be
-- different... hackers can't like do anything to mess us up there", then "instead of like an
-- hourly and a daily one... just have it reset every hour... the chances should be generally
-- random... hopping servers should never reroll, and two players should never match").
--   * SLOTS things, new every hour (UTC), each its own roll: a tier by TIER's chances, then any
--     item of that tier, of any kind, evenly; never the same thing twice in an hour. (Rolled across
--     the kinds, so the chances are exactly these: hats have nothing above UNCOMMON.)
--   * Rolled with a plain Random the first time the player's shop is wanted in an hour, and kept
--     in their profile (Shop.Hour, Shop.Stock): another server reads it back, so hopping never
--     rerolls it. Two players' hours are separate rolls (a simulation, docs/skeleton/
--     murder-tour.md: the same four things for two players about 1 time in 250).
--   * Only the server rolls or knows anyone's stock; buying checks it (services/Wardrobe).
-- Never a free thing, a daily reward's or an invite's, nor a `new` one (those are always for sale).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cosmetics = require(ReplicatedStorage.Shared.config.Cosmetics)

local Data = require(script.Parent.Parent.Data) :: any

-- each slot's chance of each tier, in percent (the user, 2026-12-17: "common can be 44.5, then
-- uncommon 35"; rare 17, legendary 3, godly 0.5; then "make legendary 2.5 and common 45")
local TIER = { Common = 45, Uncommon = 35, Rare = 17, Legendary = 2.5, Godly = 0.5 }
local ORDER = { "Common", "Uncommon", "Rare", "Legendary", "Godly" }
-- 7 since 2026-12-17 (the user: "I want to increase that... You can recommend"; was 4): the shop
-- front's big card and the 6 beside it fill its two rows exactly (Locker.bento). Rerun of
-- tools/shop_restock_sim.py, 3,000 players a month: "want it, can't afford it" moments 2.8 -> about 5
-- a player, Robux buys 107 -> about 200 per 1,000, players owning a GODLY 0.6% -> about 1.5%.
-- 5 since 2026-12-18 (the user: "reduce the items that are available for purchase, make them 5... it's
-- bringing too many now"): the big card (the rarest) and the 4 beside it, one block of the bento.
local SLOTS = 5

local rng = Random.new()

export type Stocked = { kind: string, id: string }

-- one thing from `rng`, never one in `taken`
local function pickOne(taken: { [string]: boolean }): Stocked?
	local byTier: { [string]: { Stocked } } = {}
	for _, k in Cosmetics.Kinds do
		for _, item in (Cosmetics :: any)[k.kind] do
			local key = Cosmetics.key(k.kind, item.id)
			if
				item.price > 0
				and not item.reward
				and not item.invite
				and not item.new
				and not taken[key]
			then
				local t = item.rarity or "Common"
				byTier[t] = byTier[t] or {}
				table.insert(byTier[t], { kind = k.kind, id = item.id })
			end
		end
	end
	local total = 0
	for _, t in ORDER do
		if byTier[t] then
			total += TIER[t]
		end
	end
	if total <= 0 then
		return nil
	end
	local r = rng:NextNumber() * total
	local list = nil
	for _, t in ORDER do
		if byTier[t] then
			list = byTier[t]
			r -= TIER[t]
			if r <= 0 then
				break
			end
		end
	end
	assert(list, "a tier with a total has a list")
	local e = list[rng:NextInteger(1, #list)]
	taken[Cosmetics.key(e.kind, e.id)] = true
	return e
end

local Stock = {}

Stock.TIER = TIER
Stock.ORDER = ORDER

-- the player's stock this hour ("Hats/Fez,Knife/Ruby,..."), rolled now if it's a new hour; nil
-- till their profile has loaded
function Stock.of(player: Player): string?
	local d = Data.get(player)
	if d == nil then
		return nil
	end
	local hour = Cosmetics.hour()
	-- (or one rolled before something in it stopped being sold)
	local stale = false
	for kind, id in string.gmatch(d.Shop.Stock, "([^,/]+)/([^,]+)") do
		local item = Cosmetics.find(kind, id)
		stale = stale or item == nil or item.price <= 0
	end
	if d.Shop.Hour ~= hour or stale then
		local keys, taken = {}, {}
		for _ = 1, SLOTS do
			local e = pickOne(taken)
			if e then
				table.insert(keys, Cosmetics.key(e.kind, e.id))
			end
		end
		d.Shop.Hour = hour
		d.Shop.Stock = table.concat(keys, ",")
	end
	return d.Shop.Stock
end

-- whether the player's shop has it now: this hour's picks, or a new one (always for sale)
function Stock.has(player: Player, kind: string, id: string): boolean
	local item = Cosmetics.find(kind, id)
	if item and item.new then
		return true
	end
	local s = Stock.of(player)
	if s == nil then
		return false
	end
	for key in string.gmatch(s, "[^,]+") do
		if key == Cosmetics.key(kind, id) then
			return true
		end
	end
	return false
end

return Stock
