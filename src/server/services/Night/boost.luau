--!strict
-- Night/boost  (server)  Skullduggery
--
-- THE MURDERER BOOST (2026-12-18). The user, of a sure "be the murderer next tour" pass: "Should we
-- just solve the chance one still same price? This one is becoming a real problem" (who goes first
-- when several pay). A boost has no queue to settle: everyone who has one is likelier, and the draw
-- stays a draw. 99 Robux (config/Night.Boost), a developer product:
--   * x5 your tickets in the draw (Night/odds) UNTIL YOU ARE THE MURDERER: then it's spent. A
--     simulation (10 players, 20,000 tours) put a buyer's wait at 3.5 tours, against 6.4 without,
--     and 25% on the first tour against 8%; everyone else's wait barely moves (rotation still
--     guarantees a turn: Night/odds' cap). x3 was 4.2 tours, x10 2.8.
--   * ONE AT A TIME: no second while one is waiting (so nobody stacks them into a sure thing).
--   * IT'S A PAID RANDOM ITEM (it buys better odds of a random outcome): Roblox's rules
--     (create.roblox.com/docs/production/monetization/paid-random-items) want the odds shown before
--     buying and kept up to date while it's on, and nothing sold where paid random items are
--     restricted. So: the chance you'd have with it ("MurdererChanceBoosted", Night/odds) is on the
--     button's window before you buy; while you hold one, your lobby chance is the boosted one,
--     live; and it's offered only once PolicyService has said paid random items are allowed for
--     you ("BoostOnSale"; unknown counts as restricted, services/Policy).
--   * CHEATS: the client only asks, with nothing in the ask. The server checks everything, prompts
--     its own product, and grants only in the receipt (services/Shop, once per purchase id, saved
--     before it's granted). A receipt can't be refused, so one that arrives anyway is kept.
--   * Kept in the profile (KillerBoosts), so it follows you to any server, and through tours you
--     sit out.
-- A SURE TURN AS THE MURDERER (config/Night.Turn; the user, 2026-12-24: "buying out to be our outright
-- murder... So you can either boost or buy"), 5 times the boost's price:
--   * WHO GOES FIRST, the problem that sank the first one, is settled by a queue: in the order they
--     bought it (or came in with one) in this server, one a tour (Night/odds keeps it). How many
--     are ahead of you is on the window BEFORE you buy ("MurdererQueue").
--   * NOT A RANDOM ITEM: what you get is certain, so it may be sold where the boost may not. Everyone's
--     shown chance stays the truth: 100% for whoever's next, 0% for the rest.
--   * One at a time, and spent only once they've been dealt the card. A boost held too is kept.
--   * In the profile as MurdererTurns; on the player as "MurdererTurn".

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.config.Night)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)
local Own = require(ReplicatedStorage.Shared.util.Own)

local Data = require(script.Parent.Parent.Data) :: any
local Policy = require(script.Parent.Parent.Policy) :: any
local Analytics = require(script.Parent.Parent.Analytics) :: any

local log = Logger.new("Boost")

local Boost = {}

local asked: { [Player]: number } = {} -- (one ask every 2 s at most)

-- how many they hold, on the player ("MurdererBoost"; Night/odds multiplies by it)
function Boost.show(player: Player)
	local d = Data.get(player)
	local n = if d then d.KillerBoosts or 0 else 0
	Own.set(player, "MurdererBoost", if n > 0 then n else nil)
end

-- the sure turns they hold, on the player ("MurdererTurn": Night/odds queues them by it)
function Boost.showTurn(player: Player)
	local d = Data.get(player)
	local n = if d then d.MurdererTurns or 0 else 0
	Own.set(player, "MurdererTurn", if n > 0 then n else nil)
end
function Boost.giveTurn(d: any)
	d.MurdererTurns = (d.MurdererTurns or 0) + 1
end
function Boost.takeBackTurn(d: any)
	d.MurdererTurns = math.max(0, (d.MurdererTurns or 0) - 1)
end

-- on sale to them: Roblox has said paid random items are allowed for them
function Boost.allowed(player: Player): boolean
	return Policy.isResolved(player) and not Policy.arePaidRandomItemsRestricted(player)
end

-- a receipt's goods (services/Shop): one more, and how to take it back if the save fails
function Boost.give(d: any)
	d.KillerBoosts = (d.KillerBoosts or 0) + 1
end
function Boost.takeBack(d: any)
	d.KillerBoosts = math.max(0, (d.KillerBoosts or 0) - 1)
end

-- they're the murderer this tour (Night): the sure turn they bought is used, or else their boost
function Boost.spent(player: Player)
	local d = Data.get(player)
	if d == nil then
		return
	end
	if (d.MurdererTurns or 0) > 0 then
		Boost.takeBackTurn(d)
		Data.push(player)
		Boost.showTurn(player)
		log:info("turn spent", { player = player.Name })
		return
	end
	if (d.KillerBoosts or 0) <= 0 then
		return
	end
	d.KillerBoosts -= 1
	Data.push(player)
	Boost.show(player)
	log:info("boost spent", { player = player.Name })
end

function Boost.start()
	Net.listen("ShopBoost", function(player: Player)
		local now = os.clock()
		if (asked[player] or 0) > now then
			return
		end
		asked[player] = now + 2
		local d = Data.get(player)
		if Config.Boost.product == 0 or d == nil or not Boost.allowed(player) then
			return
		end
		if (d.KillerBoosts or 0) > 0 then
			return -- (one at a time)
		end
		Analytics.step(
			player,
			"RobuxOffer",
			"Prompt opened",
			{ "MurderBoost", "-", "boost" },
			"MurderBoost"
		)
		MarketplaceService:PromptProductPurchase(player, Config.Boost.product)
	end)
	Net.listen("ShopTurn", function(player: Player)
		local now = os.clock()
		if (asked[player] or 0) > now then
			return
		end
		asked[player] = now + 2
		local d = Data.get(player)
		if Config.Turn.product == 0 or d == nil or (d.MurdererTurns or 0) > 0 then
			return
		end
		Analytics.step(
			player,
			"RobuxOffer",
			"Prompt opened",
			{ "MurderTurn", "-", "boost" },
			"MurderTurn"
		)
		MarketplaceService:PromptProductPurchase(player, Config.Turn.product)
	end)
	Data.onLoaded(function(player: Player)
		Boost.show(player)
		Boost.showTurn(player)
		-- (on sale once the policy is known: it's looked up as they join, services/Policy)
		task.spawn(function()
			local t = os.clock() + 30
			while player.Parent and not Policy.isResolved(player) and os.clock() < t do
				task.wait(0.5)
			end
			if player.Parent then
				player:SetAttribute("BoostOnSale", if Boost.allowed(player) then true else nil)
			end
		end)
	end)
	Players.PlayerRemoving:Connect(function(p)
		asked[p] = nil
	end)
end

return Boost
