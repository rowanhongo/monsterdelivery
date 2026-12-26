--!strict
-- ui/Windows  (client)  Skullduggery
--
-- ONE WINDOW AT A TIME (the user, 2026-12-09: "if I click like inventory and my records tab was
-- open, like it should be closed because now they're just overlapping and then it looks bad... or
-- I click shop, the record is still open... Or the rewards as well, like it opening on top is
-- super annoying"). Every lobby window says when it opens and shuts:
--   Windows.opened(name, shut)  this one is up: every OTHER open one is shut (its `shut` runs)
--   Windows.closed(name)        this one went away
--   Windows.shutAll()           shut every one (the side menu's SHOP / INVENTORY, before the walk)
--   Windows.busy()              is any window up? (a window that opens by itself waits for none)
--   Windows.whenFree(fn)        run `fn` once no window is up (now, if none is)

local Track = require(script.Parent.Track)

local Windows = {}

local open: { [string]: () -> () } = {}
local waiting: { () -> () } = {}

local function free()
	if next(open) ~= nil then
		return
	end
	Track.send("window_shut")
	local list = waiting
	waiting = {}
	for _, fn in list do
		task.spawn(fn)
	end
end

function Windows.opened(name: string, shut: () -> (), how: string?)
	-- (a window just opened, for the game's analytics: services/Analytics/track; `how`: from where)
	if open[name] == nil then
		Track.send("window", name, how)
	end
	for other, fn in open do
		if other ~= name then
			open[other] = nil
			fn()
		end
	end
	open[name] = shut
end

function Windows.closed(name: string)
	if open[name] then
		open[name] = nil
		free()
	end
end

function Windows.shutAll()
	local list = open
	open = {}
	for _, fn in list do
		fn()
	end
	free()
end

function Windows.busy(): boolean
	return next(open) ~= nil
end

function Windows.whenFree(fn: () -> ())
	if next(open) == nil then
		task.spawn(fn)
	else
		table.insert(waiting, fn)
	end
end

return Windows
