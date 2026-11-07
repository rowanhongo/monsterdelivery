--!strict
-- Cradle  (client controller)
--
-- OWNS: The Team Mission cradle: sending this player's input and drawing the shared cradle.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Cradle")

local Cradle = {}

function Cradle.init() end

function Cradle.start()
	log:debug("started")
end

return Cradle
