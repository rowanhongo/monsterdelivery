--!strict
-- Crib  (server service)
--
-- OWNS: The crib: hatched babies waiting to be delivered, crib capacity and slot purchases.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Crib")

local Crib = {}

function Crib.init() end

function Crib.start()
	log:debug("started")
end

return Crib
