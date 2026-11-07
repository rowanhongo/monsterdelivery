--!strict
-- Incubator  (client controller)
--
-- OWNS: Incubator prompts and warm timers above each incubator; speed-up buttons.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Incubator")

local Incubator = {}

function Incubator.init() end

function Incubator.start()
	log:debug("started")
end

return Incubator
