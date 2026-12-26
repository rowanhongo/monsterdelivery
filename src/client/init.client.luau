--!strict
-- Client  (the ONE client Script; RunContext = Client, in ReplicatedStorage)
--
-- Startup only. Same shape as the server loader: require every ModuleScript under
-- controllers/, init() on all (wiring, no yields), then start() on all, each in its own
-- thread. BOOT_ORDER first, the rest alphabetically.
--
-- RunContext = Client Scripts run wherever the client can see them, which is why this
-- lives in ReplicatedStorage. The guard below stops a stray copy elsewhere running twice.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

if script.Parent ~= ReplicatedStorage then
	return
end

local GameMode = require(ReplicatedStorage.Shared.config.GameMode)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local ProfileMirror = require(script.state.ProfileMirror)

local log = Logger.new("Client")

-- Input first: controllers bind to its actions in their own init().
local BOOT_ORDER = { "Input", "Audio", "Hud" }

type Module = { init: (() -> ())?, start: (() -> ())? }
type Entry = { Name: string, Module: Module }

local bootStarted = os.clock()

local entries: { Entry } = {}
for _, child in script.controllers:GetChildren() do
	-- only this game's controllers (config/GameMode); the others are never even required
	if child:IsA("ModuleScript") and table.find(GameMode.controllers, child.Name) then
		table.insert(entries, { Name = child.Name, Module = (require :: any)(child) })
	end
end
table.sort(entries, function(a, b)
	local ia, ib = table.find(BOOT_ORDER, a.Name), table.find(BOOT_ORDER, b.Name)
	if ia and ib then
		return ia < ib
	elseif ia or ib then
		return ia ~= nil
	end
	return a.Name < b.Name
end)

-- The profile mirror is state, not a screen: it starts listening before any controller.
ProfileMirror.init()

for _, entry in entries do
	local init = entry.Module.init
	if init ~= nil then
		local t0 = os.clock()
		init()
		log:debug("init", { controller = entry.Name, ms = (os.clock() - t0) * 1000 })
	end
end

-- THE SCREEN'S SIZE FIRST: it reads 1 x 1 for the first frames, and the controllers choose a phone's
-- or a computer's layout as they build (Night/state's S.phone, Night/gallery's Gallery.tall)
local function screenTall(): number
	local cam = workspace.CurrentCamera
	return if cam then cam.ViewportSize.Y else 0
end
while screenTall() <= 1 and os.clock() - bootStarted < 5 do
	task.wait()
end
log:info("screen measured", { tall = screenTall(), ms = (os.clock() - bootStarted) * 1000 })

for _, entry in entries do
	local start = entry.Module.start
	if start ~= nil then
		task.spawn(function()
			local t0 = os.clock()
			local ok, err = pcall(start)
			if not ok then
				log:error("start failed", { controller = entry.Name, err = tostring(err) })
				return
			end
			log:debug("start", { controller = entry.Name, ms = (os.clock() - t0) * 1000 })
		end)
	end
end

log:info("boot complete", { controllers = #entries, ms = (os.clock() - bootStarted) * 1000 })
