--!strict
-- Stamp  (client controller)
--
-- OWNS: The grade stamp and Tips breakdown shown when a run finishes.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Stamp")

local Stamp = {}

function Stamp.init() end

function Stamp.start()
	log:debug("started")
end

return Stamp
