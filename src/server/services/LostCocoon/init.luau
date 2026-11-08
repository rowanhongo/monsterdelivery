--!strict
-- LostCocoon  (server service)
--
-- OWNS: Lost cocoons found on Secret runs (3%, 12% with Cocoon Magnet) that hatch Secret species.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("LostCocoon")

local LostCocoon = {}

function LostCocoon.init() end

function LostCocoon.start()
	log:debug("started")
end

return LostCocoon
