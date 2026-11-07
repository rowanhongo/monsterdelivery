--!strict
-- AntiCheat  (server service)
--
-- OWNS: Server-side sanity checks on movement and run timing (speed, teleport, impossible times).
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("AntiCheat")

local AntiCheat = {}

function AntiCheat.init() end

function AntiCheat.start()
	log:debug("started")
end

return AntiCheat
