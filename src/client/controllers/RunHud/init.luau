--!strict
-- RunHud  (client controller)
--
-- OWNS: The in-run HUD: timer, target time, lane checkpoints, dizzy indicator, BURP button.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("RunHud")

local RunHud = {}

function RunHud.init() end

function RunHud.start()
	log:debug("started")
end

return RunHud
