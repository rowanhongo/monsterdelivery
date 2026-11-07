--!strict
-- Monetization  (server service)
--
-- OWNS: everything bought with Robux. The ids and prices live in shared/config/Products
-- (every id is a placeholder 0 until the products exist on the website). Split by kind:
--
--   receipts.luau      MarketplaceService.ProcessReceipt for developer products -- set
--                      exactly once, idempotent via Data.hasProcessedPurchase/recordPurchase
--   passes.luau        game pass ownership, cached per session
--   subscription.luau  the Delivery Club subscription
--   gifts.luau         gift versions of passes and products
--
-- Rebirths are never sold. Mystery Parcels are hidden and refused wherever
-- Policy.arePaidRandomItemsRestricted(player) is true.
--
-- STUB. Wiring shape only.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)
local gifts = require(script.gifts)
local passes = require(script.passes)
local receipts = require(script.receipts)
local subscription = require(script.subscription)

local log = Logger.new("Monetization")

local Monetization = {}

local parts = { receipts, passes, subscription, gifts }

function Monetization.init()
	for _, part in parts do
		part.init()
	end
end

function Monetization.start()
	for _, part in parts do
		part.start()
	end
	log:debug("started")
end

return Monetization
