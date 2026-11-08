--!strict
-- Boost  (server service)
--
-- OWNS: In-run boosts bought with Robux (Golden Bottle, Lucky Bubble, Cocoon Magnet, Delivery Copter, TUNG Repellent, Dizzy Shield).
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Boost")

local Boost = {}

function Boost.init() end

function Boost.start()
	log:debug("started")
end

return Boost
