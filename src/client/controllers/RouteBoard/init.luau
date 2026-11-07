--!strict
-- RouteBoard  (client controller)
--
-- OWNS: The Route Board: choosing island, house and route, showing best grade per route.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("RouteBoard")

local RouteBoard = {}

function RouteBoard.init() end

function RouteBoard.start()
	log:debug("started")
end

return RouteBoard
