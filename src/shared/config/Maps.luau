--!strict
-- config/Maps  (Skullduggery)
--
-- THE TOUR'S MAPS (the user, 2026-12-21: a second map and a vote for which one; the yacht, which
-- replaced the night forest the same day: the forest "didn't feel like a murder mystery").
-- Each map: its layout (config/MuseumLayout's shape: Scale, Origin, Rooms, Doors), the model its
-- builder makes in the workspace, where the tour starts, its name, and its picture for the minimap.
-- TONIGHT'S MAP is the workspace attribute "TourMap" (services/Night sets it as a tour starts);
-- the museum when it isn't set.
-- Room names are unique across every map, so a room's name alone says which map it is on
-- (util/MuseumAreas answers for all of them, the yacht's too).

local MuseumLayout = require(script.Parent.MuseumLayout)
local Night = require(script.Parent.Night)
local YachtLayout = require(script.Parent.YachtLayout)

export type Map = {
	name: string,
	label: string, -- the vote's and the intro's
	place: string, -- "Tonight's midnight tour: <place>."
	layout: any,
	model: string, -- workspace.<model>
	first: string,
	-- built for walking all of it (2026-12-24): the vote only offers these
	ready: boolean,
	shown: { string }, -- the intro's rooms, in order
	image: string?, -- the minimap's picture
	picture: string?, -- the vote's photo of it (controllers/MapVote; nil: its plan, drawn)
	imageSize: { number }?,
	pad: number, -- the picture's framing: the rooms' span times this
}

local Maps = {}

Maps.list = {
	{
		name = "Museum",
		label = "THE MUSEUM",
		place = Night.Tonight.place,
		layout = MuseumLayout,
		model = "Museum",
		first = Night.FirstRoom,
		ready = true,
		shown = { "DinoHall", "Egypt", "Space", "OceanHall", "Viking", "Baths", "Cafe" },
		image = MuseumLayout.MapImage,
		picture = "rbxassetid://116476950986392", -- the dinosaur hall
		imageSize = MuseumLayout.MapImageSize,
		pad = 1.06,
	},
	{
		name = "Yacht",
		label = "THE YACHT",
		place = "the yacht Nocturne",
		layout = YachtLayout,
		model = "Yacht",
		first = YachtLayout.FirstRoom,
		ready = true,
		shown = { "Saloon", "Dining", "Bar", "Library", "Suite", "Bridge", "Bow" },
		image = YachtLayout.MapImage,
		picture = "rbxassetid://114938208537880", -- the Nocturne at night, under the moon
		imageSize = YachtLayout.MapImageSize,
		pad = 1.06,
	},
} :: { Map }

-- the maps a tour can be on now
function Maps.open(): { Map }
	local out = {}
	for _, m in Maps.list do
		if m.ready then
			table.insert(out, m)
		end
	end
	return out
end

function Maps.get(name: string?): Map
	for _, m in Maps.list do
		if m.name == name then
			return m
		end
	end
	return Maps.list[1]
end

-- tonight's (or the last tour's) map
function Maps.current(): Map
	local name = workspace:GetAttribute("TourMap")
	return Maps.get(if type(name) == "string" then name else nil)
end

-- the map a room is on
function Maps.ofRoom(room: string): Map?
	for _, m in Maps.list do
		for _, r in m.layout.Rooms do
			if r.name == room then
				return m
			end
		end
		for _, c in m.layout.Corridors do
			if c.name == room then
				return m
			end
		end
	end
	return nil
end

-- the picture's framing: its middle and size in studs from the map's origin (the same rule the
-- museum's picture was rendered to: the rooms' span, padded)
function Maps.frame(m: Map): (number, number, number, number)
	local S = m.layout.Scale
	local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
	for _, r in m.layout.Rooms do
		local b = r.box
		x0, z0 = math.min(x0, b[1] * S), math.min(z0, b[2] * S)
		x1, z1 = math.max(x1, (b[1] + b[3]) * S), math.max(z1, (b[2] + b[4]) * S)
	end
	return (x0 + x1) / 2, (z0 + z1) / 2, (x1 - x0) * m.pad, (z1 - z0) * m.pad
end

-- a room's label (its name if it has none)
function Maps.label(room: string): string
	local m = Maps.ofRoom(room)
	if m then
		for _, r in m.layout.Rooms do
			if r.name == room then
				return r.label or r.name
			end
		end
	end
	return room
end

-- a room's plan box in world studs: { x0, z0, x1, z1 }
function Maps.box(room: string): { number }?
	local m = Maps.ofRoom(room)
	if m == nil then
		return nil
	end
	local L = m.layout
	for _, r in L.Rooms do
		if r.name == room then
			local b, S, o = r.box, L.Scale, L.Origin
			return {
				o.X + b[1] * S,
				o.Z + b[2] * S,
				o.X + (b[1] + b[3]) * S,
				o.Z + (b[2] + b[4]) * S,
			}
		end
	end
	return nil
end

return Maps
