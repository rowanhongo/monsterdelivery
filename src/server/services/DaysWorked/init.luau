--!strict
-- DaysWorked  (server service)
--
-- OWNS: Days Worked: distinct UTC days a player has logged in, read from the server clock.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("DaysWorked")

local DaysWorked = {}

function DaysWorked.init() end

function DaysWorked.start()
	log:debug("started")
end

return DaysWorked
