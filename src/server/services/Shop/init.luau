--!strict
-- Shop  (server service)  Skullduggery
--
-- OWNS: THE SHOP at the lobby's stall (the user, 2026-12-07: "the shop is where you buy the pets,
--   you buy the knife skins, the gun skins, and the hats, and the doubloon packs... like the shop
--   resets, like Rivals"). Item shop rotations are how Rivals and Fortnite sell cosmetics: a few
--   things a day, everyone sees the same, so a rare thing showing up is an event, and there is a
--   reason to come back tomorrow. No cases: paid random items need PolicyService checks and odds on
--   every crate, and the user worries about takedowns.
--   * THE STOCK: each player's own, new every hour, rolled and kept by Shop/stock (since
--     2026-12-17), published on the player as "ShopStock" ("Hats/Fez,Knife/Ruby,..."), and the
--     tiers' chances on workspace "ShopOdds"; screens count down to the hour themselves.
--     Buying is services/Wardrobe's "buy", which checks the stock.
--   * DOUBLOON PACKS: Robux developer products (config/Cosmetics.Packs). A pack whose product is 0
--     isn't made yet and is never prompted. ProcessReceipt grants the doubloons once per purchase
--     (recorded in the profile: Data.recordPurchase), Roblox's documented idempotent pattern.
--   * THE MURDERER BOOST (services/Night/boost) is granted here too: one ProcessReceipt per game.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cosmetics = require(ReplicatedStorage.Shared.config.Cosmetics)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)

local Data = require(script.Parent.Data) :: any
local Boost = require(script.Parent.Night.boost) :: any
local NightConfig = require(ReplicatedStorage.Shared.config.Night)
local Stock = require(script.stock)
local Pass = require(script.pass)
local Analytics = require(script.Parent.Analytics) :: any

local log = Logger.new("Shop")

local Shop = {}

-- the player's stock this hour on them: "ShopStock" ("Hats/Fez,Knife/Ruby,...")
local function publish(player: Player)
	local s = Stock.of(player)
	if s then
		player:SetAttribute("ShopStock", s)
	end
end

-- the tiers' chances, for the shop to show ("Common=44.5,Uncommon=35,..."): one place for them
local function publishOdds()
	local parts = {}
	for _, t in Stock.ORDER do
		table.insert(parts, t .. "=" .. Stock.TIER[t])
	end
	workspace:SetAttribute("ShopOdds", table.concat(parts, ","))
end

local function packOf(product: number): any
	if product == 0 then
		return nil
	end
	for _, p in Cosmetics.Packs do
		if p.product == product then
			return p
		end
	end
	return nil
end

-- WHAT A PRODUCT GIVES: a doubloon pack, or a murderer boost (services/Night/boost). Returns
-- its name, how to give it and how to take it back (if the save fails), or nil.
local function goodsOf(product: number): (string?, ((any) -> ())?, ((any) -> ())?)
	local pack = packOf(product)
	if pack then
		return pack.id,
			function(d)
				d.Doubloons += pack.doubloons
			end,
			function(d)
				d.Doubloons -= pack.doubloons
			end
	end
	if product ~= 0 and product == NightConfig.Boost.product then
		return "MurdererBoost", Boost.give, Boost.takeBack
	end
	if product ~= 0 and product == NightConfig.Turn.product then
		return "MurdererTurn", Boost.giveTurn, Boost.takeBackTurn
	end
	return nil, nil, nil
end

-- a product's name in the analytics' offers
local OFFER = { MurdererBoost = "MurderBoost", MurdererTurn = "MurderTurn" } :: { [string]: string }

local function onReceipt(info: any): Enum.ProductPurchaseDecision
	local name, give, takeBack = goodsOf(info.ProductId)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if name == nil or give == nil or takeBack == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if player == nil or Data.get(player) == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local id = tostring(info.PurchaseId)
	if Data.hasProcessedPurchase(player, id) then
		-- (granted before; granted for good only once that's saved)
		return if Data.confirmPurchase(player, id)
			then Enum.ProductPurchaseDecision.PurchaseGranted
			else Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local d = Data.get(player)
	give(d)
	if not Data.recordPurchase(player, id) then
		takeBack(d)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	player:SetAttribute("Doubloons", d.Doubloons)
	Boost.show(player)
	Boost.showTurn(player)
	Data.push(player)
	log:info("bought", { player = player.Name, product = name })
	local offer = OFFER[name] or "Packs"
	Analytics.step(player, "RobuxOffer", "Bought", { offer, name, "-" }, offer)
	local bought = packOf(info.ProductId)
	if bought then
		Analytics.earn(
			player,
			bought.doubloons,
			Enum.AnalyticsEconomyTransactionType.IAP.Name,
			bought.id
		)
	end
	-- (not granted till it's saved: if the save doesn't land, Roblox asks again later, and the
	-- purchase id above stops it paying twice)
	if not Data.confirmPurchase(player, id) then
		log:warn("purchase not saved yet", { player = player.Name, product = name })
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function Shop.init()
	Net.listen("ShopPack", function(player: Player, id: any)
		if not Net.isString(id, 16) then
			return
		end
		for _, p in Cosmetics.Packs do
			if p.id == id and p.product ~= 0 then
				Analytics.step(
					player,
					"RobuxOffer",
					"Prompt opened",
					{ "Packs", p.id, "shop" },
					"Packs"
				)
				MarketplaceService:PromptProductPurchase(player, p.product)
			end
		end
	end)
	MarketplaceService.ProcessReceipt = onReceipt
	-- a Robux prompt shut without buying (for the analytics: why they don't buy)
	MarketplaceService.PromptProductPurchaseFinished:Connect(
		function(userId: number, product: number, bought: boolean)
			local player = Players:GetPlayerByUserId(userId)
			local name = goodsOf(product)
			if player and name and not bought then
				Analytics.event(player, "PromptClosed", 1, {
					OFFER[name] or "Packs",
					name,
				})
			end
		end
	)
end

function Shop.start()
	Boost.start()
	Pass.start()
	publishOdds()
	Data.onLoaded(function(player)
		-- (the candy canes went on their first evening, 2026-12-26: whoever had picked some up has
		-- them as doubloons, one for one)
		local d = Data.get(player)
		local event = d and d.Events and d.Events.Krampus2026
		if event then
			d.Doubloons += event.Canes or 0
			d.Events = nil
			player:SetAttribute("Doubloons", d.Doubloons)
		end
		publish(player)
	end)
	task.spawn(function()
		local hour = Cosmetics.hour()
		while true do
			task.wait(5)
			if (Cosmetics.hour()) ~= hour then
				hour = Cosmetics.hour()
				for _, p in Players:GetPlayers() do
					publish(p)
				end
				log:info("new stock", { players = #Players:GetPlayers() })
			end
		end
	end)
end

return Shop
