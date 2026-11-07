--!strict
-- Hud  (client controller)
--
-- OWNS: The always-on HUD: Tips balance, Days Worked, buttons into the other screens.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Hud")

local Hud = {}

function Hud.init() end

function Hud.start()
	log:debug("started")
end

return Hud
