--!strict
-- WackyPanel  (server service)
--
-- OWNS: The Wacky Panel pass's self-only commands (;tiny ;giant ;music ...) and where each is allowed.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("WackyPanel")

local WackyPanel = {}

function WackyPanel.init() end

function WackyPanel.start()
	log:debug("started")
end

return WackyPanel
