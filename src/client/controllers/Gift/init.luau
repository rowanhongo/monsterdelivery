--!strict
-- Gift  (client controller)
--
-- OWNS: Gifting a pass or product to another player.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Gift")

local Gift = {}

function Gift.init() end

function Gift.start()
	log:debug("started")
end

return Gift
