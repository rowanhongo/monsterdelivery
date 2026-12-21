--!strict
-- Server  (the ONE server Script; RunContext = Server)
--
-- Startup only. Keep game logic OUT of this file.
--
--   1. Net.init() creates every remote from shared/net/definitions, so handlers can bind.
--   2. Every ModuleScript under services/ is required.
--   3. init() runs on all of them (wiring only, must not yield) -- BOOT_ORDER first, then
--      the rest alphabetically, so the order is stable from run to run.
--   4. start() runs on all of them, each in its own thread, in the same order.
--   5. In Studio only, dev/ adds test commands.
--
-- Lives in ServerScriptService, which never replicates: anything secret (odds, receipts)
-- belongs on this side.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameMode = require(ReplicatedStorage.Shared.config.GameMode)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)

local log = Logger.new("Server")

-- Services whose init() others depend on. Data first: most services register a
-- Data.onLoaded listener in their own init(). Policy next: Monetization asks it.
local BOOT_ORDER = { "Data", "Session", "Policy", "Analytics", "Audio" }

type Module = { init: (() -> ())?, start: (() -> ())? }
type Entry = { Name: string, Module: Module }

local function collect(folder: Instance, order: { string }): { Entry }
	local entries: { Entry } = {}
	for _, child in folder:GetChildren() do
		-- only this game's services (config/GameMode); the others are never even required
		if child:IsA("ModuleScript") and table.find(GameMode.services, child.Name) then
			table.insert(entries, { Name = child.Name, Module = (require :: any)(child) })
		end
	end
	table.sort(entries, function(a, b)
		local ia, ib = table.find(order, a.Name), table.find(order, b.Name)
		if ia and ib then
			return ia < ib
		elseif ia or ib then
			return ia ~= nil
		end
		return a.Name < b.Name
	end)
	return entries
end

local bootStarted = os.clock()
log:info("starting", { placeId = game.PlaceId, jobId = game.JobId })

Net.init()

local services = collect(script.services, BOOT_ORDER)

for _, entry in services do
	local init = entry.Module.init
	if init ~= nil then
		local t0 = os.clock()
		init()
		log:debug("init", { service = entry.Name, ms = (os.clock() - t0) * 1000 })
	end
end

for _, entry in services do
	local start = entry.Module.start
	if start ~= nil then
		-- Own thread each: a start() that yields (a DataStore read, a web call) must not
		-- hold up the services after it, and one that errors must not stop them.
		task.spawn(function()
			local t0 = os.clock()
			local ok, err = pcall(start)
			if not ok then
				log:error("start failed", { service = entry.Name, err = tostring(err) })
				return
			end
			log:debug("start", { service = entry.Name, ms = (os.clock() - t0) * 1000 })
		end)
	end
end

if RunService:IsStudio() then
	require(script.dev).init()
end

log:info("boot complete", { services = #services, ms = (os.clock() - bootStarted) * 1000 })
