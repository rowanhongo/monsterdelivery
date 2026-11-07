--!strict
-- StationBoard  (client controller)
--
-- OWNS: The station's public board: S count, S+ count, Days Worked, rebirth stars, displayed patches.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("StationBoard")

local StationBoard = {}

function StationBoard.init() end

function StationBoard.start()
	log:debug("started")
end

return StationBoard
