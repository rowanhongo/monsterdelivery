--!strict
-- Vfx  (client controller)
--
-- OWNS: Client-side visual effects (confetti, stamp slam, hatch burst). The server only cues; clients draw.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Vfx")

local Vfx = {}

function Vfx.init() end

function Vfx.start()
	log:debug("started")
end

return Vfx
