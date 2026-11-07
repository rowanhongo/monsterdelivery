--!strict
-- Gear  (server service)
--
-- OWNS: Single-use job gear: buying with Tips, the carry limit of 2, using it on a run.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Gear")

local Gear = {}

function Gear.init() end

function Gear.start()
	log:debug("started")
end

return Gear
