--!strict
-- MuseumAreas  (shared)  Skullduggery
--
-- Which room or corridor of a tour map a point is in, from each map's plan boxes (config/Maps:
-- the Bone Museum's config/MuseumLayout, the yacht's config/YachtLayout), in world studs.
-- Rooms win over corridors (a corridor's end reaches into the doorway). Sub-rooms count as the
-- room they sit in (the Caldarium is inside the Roman Baths' box). Room names are unique across
-- the maps, so every answer here is a name the tour can use as it is.
-- Used by the tour (services/Night), the security desk (services/Cctv counts, controllers/Cctv
-- frames each screen) and the intro.

local Maps = require(script.Parent.Parent.config.Maps)

export type Rect = { x0: number, z0: number, x1: number, z1: number }
export type Area = { name: string, label: string, rects: { Rect }, oy: number, map: string }

local MuseumAreas = {}

local cached: { Area }? = nil

function MuseumAreas.list(): { Area }
	if cached then
		return cached
	end
	local out: { Area } = {}
	for _, m in Maps.list do
		local L = m.layout
		local S, o = L.Scale, L.Origin
		for _, r in L.Rooms do
			local b = r.box
			table.insert(out, {
				name = r.name,
				label = r.label or r.name,
				oy = o.Y,
				map = m.name,
				rects = {
					{
						x0 = o.X + b[1] * S,
						z0 = o.Z + b[2] * S,
						x1 = o.X + (b[1] + b[3]) * S,
						z1 = o.Z + (b[2] + b[4]) * S,
					},
				},
			})
		end
		for _, c in L.Corridors do
			local rects = {}
			local hw = c.width / 2
			for k = 1, #c.points - 1 do
				local a, b = c.points[k], c.points[k + 1]
				table.insert(rects, {
					x0 = o.X + math.min(a.X, b.X) * S - hw,
					z0 = o.Z + math.min(a.Y, b.Y) * S - hw,
					x1 = o.X + math.max(a.X, b.X) * S + hw,
					z1 = o.Z + math.max(a.Y, b.Y) * S + hw,
				})
			end
			table.insert(
				out,
				{ name = c.name, label = c.label or c.name, rects = rects, oy = o.Y, map = m.name }
			)
		end
	end
	cached = out
	return out
end

local function inside(a: Area, p: Vector3): boolean
	for _, r in a.rects do
		if p.X >= r.x0 and p.X <= r.x1 and p.Z >= r.z0 and p.Z <= r.z1 then
			return true
		end
	end
	return false
end

-- the room or corridor at p, or nil outside every map (or far above or below one)
function MuseumAreas.at(p: Vector3): string?
	for _, a in MuseumAreas.list() do
		local y = p.Y - a.oy
		if y >= -20 and y <= 60 and inside(a, p) then
			return a.name
		end
	end
	return nil
end

local function find(name: string): Area?
	for _, a in MuseumAreas.list() do
		if a.name == name then
			return a
		end
	end
	return nil
end

-- an area's footprint: its bounding rectangle in world studs
function MuseumAreas.bounds(name: string): Rect?
	local a = find(name)
	if a == nil then
		return nil
	end
	local r = { x0 = math.huge, z0 = math.huge, x1 = -math.huge, z1 = -math.huge }
	for _, q in a.rects do
		r.x0, r.z0 = math.min(r.x0, q.x0), math.min(r.z0, q.z0)
		r.x1, r.z1 = math.max(r.x1, q.x1), math.max(r.z1, q.z1)
	end
	return r
end

-- the middle of an area's footprint, at floor level
function MuseumAreas.centre(name: string): Vector3?
	local a = find(name)
	local r = MuseumAreas.bounds(name)
	if a == nil or r == nil then
		return nil
	end
	return Vector3.new((r.x0 + r.x1) / 2, a.oy, (r.z0 + r.z1) / 2)
end

-- a Blender (x, y, z) offset from a room's centre as a world offset (services/Museum's rule)
function MuseumAreas.offset(t: { number }): Vector3
	return Vector3.new(t[1], t[3], -t[2])
end

return MuseumAreas
