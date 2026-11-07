--!strict
-- Shop  (client controller)
--
-- OWNS: The Robux shop: passes, products, subscription, boosts.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Shop")

local Shop = {}

function Shop.init() end

function Shop.start()
	log:debug("started")
end

return Shop
