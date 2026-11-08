--!strict
-- Hatch  (server service)
--
-- OWNS: Pressing E on a warm cocoon: picks the species and rolls Shiny/Golden at hatch time, then moves the baby to the crib.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Hatch")

local Hatch = {}

function Hatch.init() end

function Hatch.start()
	log:debug("started")
end

return Hatch
