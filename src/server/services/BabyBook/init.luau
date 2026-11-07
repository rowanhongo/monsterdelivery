--!strict
-- BabyBook  (server service)
--
-- OWNS: The Baby Book: Normal/Shiny/Golden/Twins entries per species, page rewards.
--
-- STUB. Wiring shape only; no game logic yet. See docs/SPEC.md.
--   init()   wiring: connect signals, bind remotes. Must not yield.
--   start()  runs after every module's init(); may yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("BabyBook")

local BabyBook = {}

function BabyBook.init() end

function BabyBook.start()
	log:debug("started")
end

return BabyBook
