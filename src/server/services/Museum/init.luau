--!strict
-- Museum  (server service)  GREYBOX
--
-- OWNS: building Skullduggery's Bone Museum greybox from config/MuseumLayout at server
--   start, and the Foyer spawn. (The travel pads to Monster Delivery's HQ went when the HQ was
--   archived, 2026-11-24.)
-- HOW: the plan is painted onto a grid of Cell-stud squares, each holding the area it
--   belongs to (a room, a sunken inset, a corridor or a door). Each area has a floor and a
--   ceiling height. Floors and ceilings are the grid merged into rectangles per area. On
--   every grid edge the builder works out which vertical pieces of wall it needs:
--   * floor next to nothing: a wall from the floor to the ceiling
--   * two rooms (different groups) with no door between: a wall, lowest floor to highest
--     ceiling
--   * open neighbours (a door, or a pit inside its room) at different heights: only the
--     pieces between them (a step down into a pit, the wall above a door)
--   and high openings (onto a balcony) are cut out of those pieces. So walls, doorways,
--   ceilings and corridor ends all come from the one plan, and changing MuseumLayout.Scale
--   rebuilds the museum at a new size with nothing else to touch.
-- Then the upper level: platforms (balcony slabs, solid blocks), ramps (WedgeParts, the
--   greybox stairs: stepped collision trips the vault at a run) and railings.
-- Greybox only: lights and exhibits come later (build order in docs/skeleton/draft-v2.md).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Layout = require(ReplicatedStorage.Shared.config.MuseumLayout)
local Areas = require(ReplicatedStorage.Shared.util.MuseumAreas)
local UiFont = require(ReplicatedStorage.Shared.util.UiFont)

local log = Logger.new("Museum")

-- a lit shade's halo ("Glow" lights): this many circles, each this see-through
local HALO_RINGS = 12
local HALO_RING_SEE_THROUGH = 0.95

local PLAN_W, PLAN_H = 680, 480 -- plan units covered by the grid
local WALL_COLOR = Color3.fromHex("#D9D4C7")
-- greybox walls between two modelled rooms (seen only through the joints between their models)
local SHARED_WALL_COLOR = Color3.fromHex("#141218")
local CEILING_COLOR = Color3.fromHex("#BDB6A6")
local DOOR_COLOR = Color3.fromHex("#7E8088")
local RAMP_COLOR = Color3.fromHex("#8F8670")
local GOLD = Color3.fromHex("#FFC94A") -- Museum Gold
local WALL_T = 1 -- wall thickness, studs
local CEILING_T = 1
local RAIL_H, RAIL_T = 3, 0.5
local STEP_RISE = 1.2 -- studs per visible stair step

local Museum = {}

type Area = {
	name: string,
	label: string?,
	color: Color3,
	door: boolean,
	floor: number,
	ceiling: number,
	group: string,
}

type Span = { number } -- { bottom, top } in studs above the museum floor

local S = Layout.Scale
local CELL = Layout.Cell
local Y0 = Layout.Origin.Y

local cols = math.ceil(PLAN_W * S / CELL)
local rows = math.ceil(PLAN_H * S / CELL)

local function world(x: number, z: number, y: number): Vector3
	-- x, z in studs from the plan origin; y in studs above the museum floor
	return Vector3.new(Layout.Origin.X + x, Y0 + y, Layout.Origin.Z + z)
end

local function planToStuds(p: Vector2): (number, number)
	return p.X * S, p.Y * S
end

local function part(props: { [string]: any }, class: string?): BasePart
	local p = Instance.new(class or "Part") :: BasePart
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	return p
end

local function label(
	parent: Instance,
	at: Vector3,
	text: string,
	maxDistance: number,
	height: number?,
	room: string?
)
	local h = height or 2.5 -- studs: the sign is sized in the world, so it shrinks with distance
	local anchor = part({
		Name = "Label_" .. text,
		Size = Vector3.one,
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Position = at,
	})
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(h * 8, h)
	gui.MaxDistance = maxDistance
	gui.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.LuckiestGuy
	t.TextScaled = true
	t.TextColor3 = Color3.fromHex("#F4EBD9")
	t.TextStrokeTransparency = 0
	t.TextStrokeColor3 = Color3.fromHex("#1E1A33")
	t.Text = text
	t.Parent = gui
	gui.Parent = anchor
	if room then
		-- controllers/RoomLabels hides a room's label while you're inside it
		anchor:SetAttribute("Room", room)
	end
	anchor.Parent = parent
end

-- grid ---------------------------------------------------------------------------------------

local ids: { number } = table.create(cols * rows, 0)
local areas: { Area } = {}
local byName: { [string]: number } = {}

local function addArea(a: Area): number
	table.insert(areas, a)
	byName[a.name] = #areas
	return #areas
end

local function idx(i: number, j: number): number?
	if i < 1 or j < 1 or i > cols or j > rows then
		return nil
	end
	return (j - 1) * cols + i
end

local function paint(x0: number, z0: number, x1: number, z1: number, id: number)
	-- every cell whose centre is inside the stud rectangle
	local i0 = math.max(1, math.ceil(x0 / CELL + 0.5))
	local i1 = math.min(cols, math.floor(x1 / CELL + 0.5))
	local j0 = math.max(1, math.ceil(z0 / CELL + 0.5))
	local j1 = math.min(rows, math.floor(z1 / CELL + 0.5))
	for j = j0, j1 do
		for i = i0, i1 do
			ids[(j - 1) * cols + i] = id
		end
	end
end

local function cellOf(x: number, z: number): (number, number)
	return math.floor(x / CELL) + 1, math.floor(z / CELL) + 1
end

local function paintDoor(d: Layout.Door, n: number)
	local a, b = byName[d.a], byName[d.b]
	assert(a and b, "MuseumLayout door names an unknown area: " .. d.a .. " / " .. d.b)
	local id = addArea({
		name = "Door" .. n,
		color = DOOR_COLOR,
		door = true,
		floor = 0,
		ceiling = Layout.DoorHeight,
		group = "Door" .. n,
	})
	local x, z = planToStuds(d.at)
	local ci, cj = cellOf(x, z)
	local di, dj = if d.axis == "x" then 1 else 0, if d.axis == "y" then 1 else 0
	local function scan(target: number, dir: number): number?
		for t = 0, 120 do
			local k = idx(ci + di * dir * t, cj + dj * dir * t)
			if k == nil then
				return nil
			end
			if ids[k] == target then
				return t
			end
		end
		return nil
	end
	local best: { number }? = nil
	for _, pair in { { a, b }, { b, a } } do
		local tn, tp = scan(pair[1], -1), scan(pair[2], 1)
		if tn and tp and (best == nil or tn + tp < best[1] + best[2]) then
			best = { tn, tp }
		end
	end
	if best == nil then
		log:warn("door finds no areas", { a = d.a, b = d.b })
		return
	end
	local half = math.max(1, math.floor(d.width / CELL / 2 + 0.5))
	for t = -best[1] - 1, best[2] + 1 do
		for w = -half, half - 1 do
			local k = idx(ci + di * t + dj * w, cj + dj * t + di * w)
			if k then
				ids[k] = id
			end
		end
	end
end

local function addRoom(room: Layout.Room)
	local id = addArea({
		name = room.name,
		label = room.label,
		color = room.color,
		door = false,
		floor = room.floor or 0,
		ceiling = room.ceiling,
		group = room.group or room.name,
	})
	local b = room.box
	paint(b[1] * S, b[2] * S, (b[1] + b[3]) * S, (b[2] + b[4]) * S, id)
end

local function rasterise()
	for _, cor in Layout.Corridors do
		local id = addArea({
			name = cor.name,
			label = cor.label,
			color = cor.color,
			door = false,
			floor = 0,
			ceiling = cor.ceiling,
			group = cor.name,
		})
		local hw = cor.width / 2
		for k = 1, #cor.points - 1 do
			local ax, az = planToStuds(cor.points[k])
			local bx, bz = planToStuds(cor.points[k + 1])
			paint(
				math.min(ax, bx) - hw,
				math.min(az, bz) - hw,
				math.max(ax, bx) + hw,
				math.max(az, bz) + hw,
				id
			)
		end
	end
	-- rooms after corridors: a corridor's end cap never pokes into a room
	for _, room in Layout.Rooms do
		addRoom(room)
	end
	for _, inset in Layout.Insets do
		addRoom(inset)
	end
	for n, d in Layout.Doors do
		paintDoor(d, n)
	end
end

-- floors and ceilings ----------------------------------------------------------------------

-- greedy rectangles of one area id: calls emit(i, j, w, h) in cells
local function rectangles(emit: (number, number, number, number, number) -> ())
	local seen: { boolean } = table.create(cols * rows, false)
	for j = 1, rows do
		for i = 1, cols do
			local k = (j - 1) * cols + i
			local id = ids[k]
			if id ~= 0 and not seen[k] then
				local w = 1
				while i + w <= cols and ids[k + w] == id and not seen[k + w] do
					w += 1
				end
				local h = 1
				while j + h <= rows do
					local ok = true
					local base = (j + h - 1) * cols + i
					for x = 0, w - 1 do
						if ids[base + x] ~= id or seen[base + x] then
							ok = false
							break
						end
					end
					if not ok then
						break
					end
					h += 1
				end
				for y = 0, h - 1 do
					for x = 0, w - 1 do
						seen[(j + y - 1) * cols + i + x] = true
					end
				end
				emit(id, i, j, w, h)
			end
		end
	end
end

local function buildFloorsAndCeilings(folder: Folder): number
	local count = 0
	rectangles(function(id, i, j, w, h)
		local area = areas[id]
		local sx, sz = w * CELL, h * CELL
		local cx, cz = (i - 1) * CELL + sx / 2, (j - 1) * CELL + sz / 2
		part({
			Name = "Floor_" .. area.name,
			Size = Vector3.new(sx, Layout.FloorThickness, sz),
			Position = world(cx, cz, area.floor - Layout.FloorThickness / 2),
			Color = Layout.FloorColor or area.color,
			Parent = folder,
		})
		part({
			Name = "Ceiling_" .. area.name,
			Size = Vector3.new(sx, CEILING_T, sz),
			Position = world(cx, cz, area.ceiling + CEILING_T / 2),
			Color = CEILING_COLOR,
			Parent = folder,
		})
		count += 2
	end)
	return count
end

-- walls ----------------------------------------------------------------------------------

-- the vertical pieces of wall on the edge between cells a and b (either may be outside)
local function spansBetween(a: number?, b: number?): { Span }
	local ia = if a then ids[a] else 0
	local ib = if b then ids[b] else 0
	if ia == ib then
		return {}
	end
	if ia == 0 or ib == 0 then
		local A = areas[if ia == 0 then ib else ia]
		return { { math.min(A.floor, 0), A.ceiling } }
	end
	local A, B = areas[ia], areas[ib]
	if not (A.door or B.door) and A.group ~= B.group then
		return { { math.min(A.floor, B.floor), math.max(A.ceiling, B.ceiling) } }
	end
	local out: { Span } = {}
	if A.floor ~= B.floor then
		table.insert(out, { math.min(A.floor, B.floor), math.max(A.floor, B.floor) })
	end
	if A.ceiling ~= B.ceiling then
		table.insert(out, { math.min(A.ceiling, B.ceiling), math.max(A.ceiling, B.ceiling) })
	end
	return out
end

type Cut = { line: number, from: number, to: number, bottom: number, top: number }

-- high openings, as cuts on grid lines: "x" openings are on north-south walls
local function openingCuts(): ({ Cut }, { Cut })
	local ns, ew = {}, {}
	for _, o in Layout.Openings do
		local x, z = planToStuds(o.at)
		if o.axis == "x" then
			table.insert(ns, {
				line = math.floor(x / CELL + 0.5),
				from = z - o.width / 2,
				to = z + o.width / 2,
				bottom = o.bottom,
				top = o.top,
			})
		else
			table.insert(ew, {
				line = math.floor(z / CELL + 0.5),
				from = x - o.width / 2,
				to = x + o.width / 2,
				bottom = o.bottom,
				top = o.top,
			})
		end
	end
	return ns, ew
end

local function cut(spans: { Span }, cuts: { Cut }, line: number, along: number): { Span }
	for _, c in cuts do
		if c.line == line and along >= c.from and along <= c.to then
			local out: { Span } = {}
			for _, s in spans do
				if s[2] <= c.bottom or s[1] >= c.top then
					table.insert(out, s)
				else
					if s[1] < c.bottom then
						table.insert(out, { s[1], c.bottom })
					end
					if s[2] > c.top then
						table.insert(out, { c.top, s[2] })
					end
				end
			end
			spans = out
		end
	end
	return spans
end

local function key(spans: { Span }): string
	local parts = {}
	for _, s in spans do
		table.insert(parts, s[1] .. ":" .. s[2])
	end
	return table.concat(parts, "|")
end

local function buildWalls(folder: Folder): number
	local count = 0
	local nsCuts, ewCuts = openingCuts()
	local function emit(
		name: string,
		spans: { Span },
		size: (number) -> Vector3,
		centre: (number) -> Vector3
	)
		for _, s in spans do
			local h = s[2] - s[1]
			if h > 0 then
				part({
					Name = name,
					Size = size(h),
					Position = centre(s[1] + h / 2),
					Color = WALL_COLOR,
					Parent = folder,
				})
				count += 1
			end
		end
	end
	-- east-west walls on the grid line between row r and r + 1. They reach 0.45 into the
	-- corner (inside the cross wall, so no end face shows) and stand 0.1 taller, so no two
	-- wall tops are coplanar where they overlap.
	for r = 0, rows do
		local start, runKey, runSpans = nil :: number?, "", {} :: { Span }
		for i = 1, cols + 1 do
			local spans: { Span } = {}
			if i <= cols then
				spans = cut(spansBetween(idx(i, r), idx(i, r + 1)), ewCuts, r, (i - 0.5) * CELL)
			end
			local k = key(spans)
			if start and k ~= runKey then
				local x0, x1 = (start - 1) * CELL - 0.45, (i - 1) * CELL + 0.45
				local tall: { Span } = {}
				for _, s in runSpans do
					table.insert(tall, { s[1], s[2] + 0.1 })
				end
				emit("WallEW", tall, function(h)
					return Vector3.new(x1 - x0, h, WALL_T)
				end, function(y)
					return world((x0 + x1) / 2, r * CELL, y)
				end)
				start = nil
			end
			if start == nil and #spans > 0 then
				start, runKey, runSpans = i, k, spans
			end
		end
	end
	-- north-south walls on the grid line between column c and c + 1
	for c = 0, cols do
		local start, runKey, runSpans = nil :: number?, "", {} :: { Span }
		for j = 1, rows + 1 do
			local spans: { Span } = {}
			if j <= rows then
				spans = cut(spansBetween(idx(c, j), idx(c + 1, j)), nsCuts, c, (j - 0.5) * CELL)
			end
			local k = key(spans)
			if start and k ~= runKey then
				local z0, z1 = (start - 1) * CELL, (j - 1) * CELL
				emit("WallNS", runSpans, function(h)
					return Vector3.new(WALL_T, h, z1 - z0)
				end, function(y)
					return world(c * CELL, (z0 + z1) / 2, y)
				end)
				start = nil
			end
			if start == nil and #spans > 0 then
				start, runKey, runSpans = j, k, spans
			end
		end
	end
	return count
end

-- upper level --------------------------------------------------------------------------------

-- the room a plan box lies in, if any
local function roomOf(b: { number }): string?
	for _, r in Layout.Rooms do
		local o = r.box
		if
			b[1] >= o[1]
			and b[2] >= o[2]
			and b[1] + b[3] <= o[1] + o[3]
			and b[2] + b[4] <= o[2] + o[4]
		then
			return r.name
		end
	end
	return nil
end

local function touches(o: { number }, b: { number }, side: string): boolean
	local alongX = o[1] < b[1] + b[3] and o[1] + o[3] > b[1]
	local alongY = o[2] < b[2] + b[4] and o[2] + o[4] > b[2]
	return (side == "W" and alongY and o[1] + o[3] == b[1])
		or (side == "E" and alongY and o[1] == b[1] + b[3])
		or (side == "N" and alongX and o[2] + o[4] == b[2])
		or (side == "S" and alongX and o[2] == b[2] + b[4])
end

-- does a flight of stairs, or another platform of the same room and height, meet this edge of a
-- plan box? side: "W", "E", "N" (low y) or "S". No wall stands there, so no inset is needed.
local function rampMeets(b: { number }, side: string, top: number?): boolean
	for _, p in Layout.Platforms do
		local o = p.box
		if
			o ~= b
			and p.top == top
			and roomOf(o) ~= nil
			and roomOf(o) == roomOf(b)
			and touches(o, b, side)
		then
			return true
		end
	end
	for _, r in Layout.Ramps do
		local o = r.box
		if touches(o, b, side) then
			return true
		end
	end
	return false
end

local function buildPlatforms(folder: Folder)
	for _, p in Layout.Platforms do
		local b = p.box
		-- inset half a wall so the top never overlaps a wall top or a sill (no z-fight), except
		-- where a flight arrives: the flight runs its box's full length, so the inset left a slit
		-- of light between the last step and the landing (the user, 2026-11-24)
		local function inset(side: string): number
			return if rampMeets(b, side, p.top) then 0 else WALL_T / 2
		end
		local x0, z0 = b[1] * S + inset("W"), b[2] * S + inset("N")
		local x1, z1 = (b[1] + b[3]) * S - inset("E"), (b[2] + b[4]) * S - inset("S")
		local bottom = if p.solid then 0 else p.top - 1
		part({
			Name = "Platform_" .. p.name,
			Color = Layout.FloorColor or p.color,
			Size = Vector3.new(x1 - x0, p.top - bottom, z1 - z0),
			Position = world((x0 + x1) / 2, (z0 + z1) / 2, (bottom + p.top) / 2),
			Parent = folder,
		})
	end
	local DIR = {
		N = Vector3.new(0, 0, -1),
		S = Vector3.new(0, 0, 1),
		E = Vector3.new(1, 0, 0),
		W = Vector3.new(-1, 0, 0),
	}
	for n, r in Layout.Ramps do
		local b = r.box
		local x0, z0 = b[1] * S + WALL_T / 2, b[2] * S
		local x1, z1 = (b[1] + b[3]) * S - WALL_T / 2, (b[2] + b[4]) * S
		if r.rise == "E" or r.rise == "W" then
			x0, x1 = b[1] * S, (b[1] + b[3]) * S
			z0, z1 = b[2] * S + WALL_T / 2, (b[2] + b[4]) * S - WALL_T / 2
		end
		local d = DIR[r.rise]
		local run = if r.rise == "E" or r.rise == "W" then x1 - x0 else z1 - z0
		local across = if r.rise == "E" or r.rise == "W" then z1 - z0 else x1 - x0
		local rise = r.high - r.low
		local centre = world((x0 + x1) / 2, (z0 + z1) / 2, r.low + rise / 2)
		-- a WedgePart's high end is its local +Z, so +Z points along the rise
		local base = CFrame.lookAt(centre, centre - d)
		local stairs = rise > 4
		local ramp = part({
			Name = if stairs then "StairRamp" .. n else "Ramp" .. n,
			Size = Vector3.new(across, rise, run),
			CFrame = base,
			Color = Layout.FloorColor or RAMP_COLOR,
			-- under stairs the ramp is what you walk on, but only the steps are seen
			Transparency = if stairs then 1 else 0,
			-- unseen, so it mustn't shade the steps it lies across: the torch (a shadowed
			-- spotlight) lost its spot of light on every staircase (the user, 2026-11-24)
			CastShadow = not stairs,
			Parent = folder,
		}, "WedgePart")
		if stairs then
			-- a torch's beam passes it and lands on the steps (controllers/TorchShaft)
			ramp:SetAttribute("LightPasses", true)
		end
		-- A FLIGHT THAT STARTS ON A LANDING is solid down to the floor (the user, 2026-11-26: "I
		-- was able to go under the staircases"): its ramp floats at the landing's height and the
		-- steps drawn below it don't collide, so anyone could walk in under it. An unseen block
		-- fills the space under the ramp.
		if r.low > 0 then
			local under = part({
				Name = "UnderStairs" .. n,
				Size = Vector3.new(across, r.low, run),
				CFrame = base * CFrame.new(0, -rise / 2 - r.low / 2, 0),
				Color = RAMP_COLOR,
				Transparency = 1,
				CastShadow = false,
				Parent = folder,
			})
			under:SetAttribute("LightPasses", true)
		end
		if stairs then
			-- solid steps from the floor up, so the side reads as a staircase built against
			-- the wall (the user, 2026-11-24: a bare slope didn't look climbable). They don't
			-- collide: the ramp under them does, so a run up them is smooth. Each tread sits
			-- at the ramp's height mid-step, so feet are never more than half a step off.
			local steps = math.max(2, math.ceil(rise / STEP_RISE))
			local tread = run / steps
			-- every step reaches down to the room floor, so a flight that starts on a landing is
			-- solid underneath instead of floating
			local below = math.max(0, r.low)
			for k = 1, steps do
				local h = below + rise * (k - 0.5) / steps
				part({
					Name = "Step",
					Size = Vector3.new(across, h, tread),
					CFrame = base
						* CFrame.new(0, -rise / 2 - below + h / 2, -run / 2 + tread * (k - 0.5)),
					Color = Layout.FloorColor or RAMP_COLOR,
					CanCollide = false,
					-- rays find the steps you see (a torch's spot of light lands on them, the
					-- user, 2026-11-24); feet still stand on the ramp
					CanQuery = true,
					CanTouch = false,
					Parent = folder,
				})
			end
		end
	end
	for _, seg in Layout.Rails do
		local ax, az = planToStuds(seg[1])
		local bx, bz = planToStuds(seg[2])
		-- the rail stands on the platform it edges: the highest platform top under its middle
		local mx, mz = (ax + bx) / 2, (az + bz) / 2
		local top = 0
		for _, p in Layout.Platforms do
			local b = p.box
			if
				mx >= b[1] * S - 1
				and mx <= (b[1] + b[3]) * S + 1
				and mz >= b[2] * S - 1
				and mz <= (b[2] + b[4]) * S + 1
			then
				top = math.max(top, p.top)
			end
		end
		local len = math.max(math.abs(bx - ax), math.abs(bz - az))
		local size = if ax == bx
			then Vector3.new(RAIL_T, RAIL_H, len)
			else Vector3.new(len, RAIL_H, RAIL_T)
		part({
			Name = "Rail",
			Size = size,
			Position = world(mx, mz, top + RAIL_H / 2),
			Color = WALL_COLOR,
			Parent = folder,
		})
	end
end

local function buildPillars(folder: Folder)
	for _, cor in Layout.Corridors do
		local p = cor.pillars
		if p then
			for k = 1, #cor.points - 1 do
				local ax, az = planToStuds(cor.points[k])
				local bx, bz = planToStuds(cor.points[k + 1])
				local len = math.max(math.abs(bx - ax), math.abs(bz - az))
				local dx, dz = (bx - ax) / len, (bz - az) / len
				local t = p.spacing / 2
				while t <= len - p.spacing / 2 do
					for _, side in { -1, 1 } do
						local x = ax + dx * t + dz * side * p.offset
						local z = az + dz * t + dx * side * p.offset
						-- never in front of a door
						local ci, cj = cellOf(x, z)
						local reach = math.ceil(p.size / 2 / CELL) + 2
						local blocked = false
						for oj = -reach, reach do
							for oi = -reach, reach do
								local cell = idx(ci + oi, cj + oj)
								local a = cell and areas[ids[cell]]
								if a and a.door then
									blocked = true
								end
							end
						end
						if not blocked then
							part({
								Name = "Pillar",
								Size = Vector3.new(p.size, cor.ceiling, p.size),
								Position = world(x, z, cor.ceiling / 2),
								Color = WALL_COLOR,
								Parent = folder,
							})
						end
					end
					t += p.spacing
				end
			end
		end
	end
end

-- a modelled room imported into ServerStorage.Skullduggery.Rooms (MuseumLayout.Modelled)
-- studs a greybox wall must be inside a modelled room's edge to be hidden (edge walls stand
-- on it)
local EDGE_MARGIN = 0.6
-- a modelled room's water (MuseumLayout.Modelled[...].water): you see the pool floor through it
local WATER_SEE_THROUGH = 0.35

local function roomModel(name: string): Model?
	if Layout.Modelled[name] == nil then
		return nil
	end
	local store = ServerStorage:FindFirstChild("Skullduggery")
	local rooms = store and store:FindFirstChild("Rooms")
	local m = rooms and rooms:FindFirstChild(name)
	return if m and m:IsA("Model") then m else nil
end

-- is this plan box inside a room that has been modelled (that room itself, or a sub-room in it)?
local function inModelledRoom(box: { number }): boolean
	for _, r in Layout.Rooms do
		local b = r.box
		if
			roomModel(r.name) ~= nil
			and box[1] >= b[1]
			and box[2] >= b[2]
			and box[1] + box[3] <= b[1] + b[3]
			and box[2] + box[4] <= b[2] + b[4]
		then
			return true
		end
	end
	return false
end

local function buildMarkers(folder: Folder)
	for _, list in { Layout.Rooms, Layout.Insets } do
		for _, room in list do
			if room.label and not inModelledRoom(room.box) then
				local b = room.box
				local y = math.min(room.ceiling * 0.6, 10)
				label(
					folder,
					world((b[1] + b[3] / 2) * S, (b[2] + b[4] / 2) * S, y),
					room.label,
					250,
					4,
					room.name
				)
			end
		end
	end
	for _, cor in Layout.Corridors do
		if roomModel(cor.name) ~= nil then
			continue -- a modelled corridor names itself (its signs)
		end
		local mid = cor.points[math.max(1, #cor.points // 2)]
		local x, z = planToStuds(mid)
		label(folder, world(x, z, cor.ceiling * 0.6), cor.label, 120, nil, cor.name)
	end
	-- the front doors: a gold plate just off the Foyer's south wall (not on it: no z-fight);
	-- the modelled Foyer has its own doors and mirror frame
	local foyerModelled = roomModel("Foyer") ~= nil
	local fx, fz = planToStuds(Layout.FrontDoors.at)
	local wallZ = math.floor(fz / CELL + 0.5) * CELL
	part({
		Name = "FrontDoors",
		Size = Vector3.new(Layout.FrontDoors.width, Layout.DoorHeight + 2, 0.4),
		Position = world(fx, wallZ - WALL_T / 2 - 0.4, (Layout.DoorHeight + 2) / 2),
		Color = GOLD,
		CanCollide = false,
		CanQuery = false,
		Transparency = if foyerModelled then 1 else 0,
		Parent = folder,
	})
	if not foyerModelled then
		label(folder, world(fx, wallZ - 4, Layout.DoorHeight + 3), "FRONT DOORS (SUNRISE)", 120)
	end

	-- the Foyer mirror: glass in the wall's window (its last Opening), and a gold frame just
	-- proud of the wall (not on its face: no z-fight). The reflection behind the glass is
	-- drawn by each client (controllers/Mirror).
	local m = Layout.Mirror
	if m then
		local mx, mz = planToStuds(m.at)
		local wz = math.floor(mz / CELL + 0.5) * CELL
		local h = m.top - m.bottom
		part({
			Name = "MirrorGlass",
			Size = Vector3.new(m.width, h, 0.2),
			Position = world(mx, wz, m.bottom + h / 2),
			Color = Color3.fromHex("#DDE8F0"),
			Transparency = 0.9,
			CastShadow = false,
			Parent = folder,
		})
		-- KEPT BACK FROM THE GLASS (the user, 2026-11-29: "I can kind of phase into my character...
		-- like I walk into the duplicate"): your eye sits about a stud in front of your face
		-- (controllers/FirstPerson), so nose to the glass your reflection's head was a stud from it
		-- and filled the screen. An unseen rail on the room's side (the -Z side: the mirror is in
		-- the Foyer's south wall) keeps everyone this far off, so the reflection is always a mirror's
		-- width away. Not queryable: lights and the camera's wall check pass it.
		local KEEP_BACK = 2.2
		part({
			Name = "MirrorKeepBack",
			Size = Vector3.new(m.width, h, KEEP_BACK),
			Position = world(mx, wz, m.bottom + h / 2) - Vector3.new(0, 0, KEEP_BACK / 2 + 0.1),
			Transparency = 1,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Parent = folder,
		})
		local f = 0.6
		local zf = wz - WALL_T / 2 - f / 2
		for _, b in
			if foyerModelled
				then {}
				else {
					{ m.width + 2 * f, f, mx, m.bottom - f / 2 },
					{ m.width + 2 * f, f, mx, m.top + f / 2 },
					{ f, h, mx - m.width / 2 - f / 2, m.bottom + h / 2 },
					{ f, h, mx + m.width / 2 + f / 2, m.bottom + h / 2 },
				}
		do
			part({
				Name = "MirrorFrame",
				Size = Vector3.new(b[1], b[2], f),
				Position = world(b[3], zf, b[4]),
				Color = GOLD,
				Parent = folder,
			})
		end
	end
end

-- sign colours: words, and a thin rule round a card
local SIGN_STYLE = {
	card = { ink = Color3.fromHex("#EDE3C8"), rule = Color3.fromHex("#B08A3E"), light = 0.7 },
	-- engraved brass reads by contrast, which the dark room steals: lit less by the room
	brass = { ink = Color3.fromHex("#3A2A18"), rule = nil, light = 0.15 },
	velvet = { ink = Color3.fromHex("#E2BE68"), rule = nil, light = 0.6 },
	paper = { ink = Color3.fromHex("#2A1E14"), rule = nil, light = 0.5 },
}
-- the words on a sign panel: the title in the game's title font (config: UiFont, the user,
-- 2026-11-26: "the shop text is still not that"), any further lines smaller beneath in its
-- small-text font
local function signWords(panel: BasePart, sign: Layout.RoomSign)
	local style = SIGN_STYLE[sign.style] or SIGN_STYLE.card
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Words"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 100
	gui.LightInfluence = style.light -- lit by the room, but never lost in the dark
	local box = Instance.new("Frame")
	box.BackgroundTransparency = 1
	box.Size = UDim2.fromScale(1, 1)
	box.Parent = gui
	if style.rule then
		local inset = Instance.new("Frame")
		inset.BackgroundTransparency = 1
		inset.AnchorPoint = Vector2.new(0.5, 0.5)
		inset.Position = UDim2.fromScale(0.5, 0.5)
		inset.Size = UDim2.fromScale(0.94, 0.9)
		local stroke = Instance.new("UIStroke")
		stroke.Color = style.rule
		stroke.Thickness = 3
		stroke.Parent = inset
		inset.Parent = box
	end
	local n = #sign.lines
	for i, line in sign.lines do
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.AnchorPoint = Vector2.new(0.5, 0)
		local title = i == 1
		-- one line fills the panel; with more, the title takes the top 55% and the rest share
		-- what's left
		local h = if n == 1 then 0.8 elseif title then 0.45 else 0.3 / (n - 1)
		local y = if n == 1 then 0.1 elseif title then 0.14 else 0.62 + (i - 2) * h
		t.Position = UDim2.fromScale(0.5, y)
		t.Size = UDim2.fromScale(0.86, h)
		t.Text = line
		t.TextScaled = true
		t.FontFace = if title then UiFont.TITLE else UiFont.BOLD
		t.TextColor3 = style.ink
		t.Parent = box
	end
	gui.Parent = panel
end

-- place every modelled room on its greybox: the anchor goes to the room's centre at floor
-- level, solid meshes collide (precise hulls), the rest is walk-through and unqueryable.
-- Blender's FBX export (museum_rooms.py: axis_forward -Z, up Y) arrives turned 180 degrees
-- about the vertical (checked on the imported Foyer, 2026-11-24: its front doors sat north of
-- the anchor), so the room is turned back round its anchor here.
-- a greybox wall or ceiling that runs from outside a modelled room into it is cut back to the
-- room's inner wall face (x0..x1, z0..z1): a doorway's side walls and ceiling reach 2.5 studs in,
-- and in the Dino Hall the ones over its west and east doors stood white on the balcony and
-- flickered against the model's stone jambs (the user, 2026-11-24).
local TRIM_EPS = 0.05
local function trimToRoom(d: BasePart, x0: number, z0: number, x1: number, z1: number)
	local p, h = d.Position, d.Size / 2
	local a0, a1, c0, c1 = p.X - h.X, p.X + h.X, p.Z - h.Z, p.Z + h.Z
	local e = TRIM_EPS
	if c0 < z1 - e and c1 > z0 + e then
		if a0 < x0 - e and a1 > x0 + e and a1 <= x1 + e then
			a1 = x0
		elseif a1 > x1 + e and a0 < x1 - e and a0 >= x0 - e then
			a0 = x1
		end
	end
	if a0 < x1 - e and a1 > x0 + e then
		if c0 < z0 - e and c1 > z0 + e and c1 <= z1 + e then
			c1 = z0
		elseif c1 > z1 + e and c0 < z1 - e and c0 >= z0 - e then
			c0 = z1
		end
	end
	d.Size = Vector3.new(a1 - a0, d.Size.Y, c1 - c0)
	d.Position = Vector3.new((a0 + a1) / 2, p.Y, (c0 + c1) / 2)
end

-- what gets placed: every room on its box, and each corridor that has a model at its anchor
-- (MuseumLayout.ModelledRoom.anchor: a corridor's L or zigzag has no box to sit on)
type Placement = { name: string, box: { number }?, anchor: Vector2? }
local function placements(): { Placement }
	local list: { Placement } = {}
	for _, r in Layout.Rooms do
		table.insert(list, { name = r.name, box = r.box })
	end
	for _, c in Layout.Corridors do
		local spec = Layout.Modelled[c.name]
		if spec and spec.anchor then
			table.insert(list, { name = c.name, anchor = spec.anchor })
		end
	end
	return list
end

-- a modelled corridor's `hides`: those greybox parts whose middle is in the corridor (the Long
-- Gallery's pilasters, which the model cases in walnut). They still collide.
local function corridorHides(folder: Folder, name: string, hides: { string }?)
	if hides == nil then
		return
	end
	local names = {}
	for _, n in hides do
		names[n] = true
	end
	for _, d in folder:GetChildren() do
		if d:IsA("BasePart") and names[d.Name] and Areas.at(d.Position) == name then
			d.Transparency = 1
			d.CastShadow = false
		end
	end
end

-- dress a placed model (a room, or the lobby: services/Lobby): its palette, which meshes collide,
-- glass, glow and water, its lamps, light stops, glowing eyes and sign lettering, all from its
-- spec (MuseumLayout.ModelledRoom). centre: where its anchor sat, at floor level.
local function dress(m: Model, name: string, spec: any, centre: Vector3)
	local solid, glass = {}, {}
	for _, n in spec.solid do
		solid[name .. "_" .. n] = true
	end
	for _, n in spec.glass or {} do
		glass[name .. "_" .. n] = true
	end
	local glow = {}
	for _, n in spec.glow or {} do
		glow[name .. "_" .. n] = true
	end
	local water = {}
	for _, n in spec.water or {} do
		water[name .. "_" .. n] = true
	end
	for _, d in m:GetDescendants() do
		if d:IsA("MeshPart") then
			d.TextureID = Layout.PaletteTexture
		end
		if d:IsA("BasePart") then
			d.Anchored = true
			local isSolid = solid[d.Name] == true
			d.CanCollide = isSolid
			d.CanQuery = isSolid
			d.CanTouch = false
			-- CollisionFidelity can only be set in Edit (plugin security), so the stored room
			-- carries it; flag a solid mesh that would collide as one rough hull
			if
				isSolid
				and d:IsA("MeshPart")
				and d.CollisionFidelity ~= Enum.CollisionFidelity.PreciseConvexDecomposition
			then
				log:warn(
					"solid room mesh needs PreciseConvexDecomposition, set it in Edit",
					{ part = d.Name }
				)
			end
			if glass[d.Name] then
				d.Transparency = 0.75
				d.CastShadow = false
			end
			if water[d.Name] then
				d.Transparency = WATER_SEE_THROUGH
				d.Reflectance = 0.15
				d.CastShadow = false
			end
			if glow[d.Name] and d:IsA("MeshPart") then
				d.TextureID = "" -- Neon draws the part's own colour, not the texture
				d.Material = Enum.Material.Neon
				d.Color = Layout.ShadeColor
				d.CastShadow = false
			end
		end
	end
	-- the room's lamps: a halo on each glowing shade. NO LIGHT SOURCES (the user, 2026-12-07: "I
	-- don't like the artificial lighting that floods in later. Just have it be dark"): Roblox switches
	-- point and surface lights on seconds after you arrive somewhere, so a room first showed cool and
	-- even, then washed warm. A room is lit by the Lighting look alone (MuseumLayout.TourLighting);
	-- the shades still glow (Neon) and the halos still draw. Blender (x, y, z) from the room centre is
	-- world centre + (x, z, -y).
	for _, l in spec.lights or {} do
		if l.kind ~= "Glow" then
			continue
		end
		local holder = Instance.new("Part")
		holder.Name = "Light_" .. l.kind
		holder.Anchored = true
		holder.CanCollide = false
		holder.CanQuery = false
		holder.CanTouch = false
		holder.Transparency = 1
		holder.CastShadow = false
		holder.Size = if l.size
			then Vector3.new(l.size[1], 0.2, l.size[2])
			else Vector3.new(0.2, 0.2, 0.2)
		holder.Position = centre + Vector3.new(l.at[1], l.at[3], -l.at[2])
		-- a soft round halo that always faces you: stacked faint circles, each a little smaller, so
		-- it is warmest at the shade and fades out to nothing at its edge (Roblox's built-in
		-- glow.png is a dark disc, which drew a smudge). Drawn at full colour whatever the lighting,
		-- bright enough to bloom a little; walls in front of it still hide it.
		local halo = Instance.new("BillboardGui")
		halo.Name = "Halo"
		halo.Size = UDim2.fromScale(l.size and l.size[1] or 3, l.size and l.size[1] or 3)
		halo.LightInfluence = 0
		halo.Brightness = 1.6
		halo.MaxDistance = 140
		for k = 1, HALO_RINGS do
			local ring = Instance.new("Frame")
			local share = 1 - (k - 1) / HALO_RINGS * 0.85
			ring.AnchorPoint = Vector2.new(0.5, 0.5)
			ring.Position = UDim2.fromScale(0.5, 0.5)
			ring.Size = UDim2.fromScale(share, share)
			ring.BackgroundColor3 = Layout.GlowColor
			ring.BackgroundTransparency = HALO_RING_SEE_THROUGH
			ring.BorderSizePixel = 0
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(0.5, 0)
			round.Parent = ring
			ring.Parent = halo
		end
		halo.Parent = holder
		holder.Parent = m
	end
	-- where the torch's light stops (MuseumLayout.ModelledRoom.lightStops): invisible boxes,
	-- queryable only, marked StopsLight for controllers/TorchShaft
	for k, st in spec.lightStops or {} do
		local stop = Instance.new("Part")
		stop.Name = "LightStop" .. k
		stop.Anchored = true
		stop.CanCollide = false
		stop.CanQuery = true
		stop.CanTouch = false
		stop.CastShadow = false
		stop.Transparency = 1
		stop.Size = Vector3.new(st.size[1], st.size[3], st.size[2])
		-- Blender's y axis is the world's -Z, so a roll turns about Z the other way
		stop.CFrame = CFrame.new(centre + Vector3.new(st.at[1], st.at[3], -st.at[2]))
			* CFrame.Angles(math.rad(st.tilt or 0), 0, -math.rad(st.roll or 0))
		stop:SetAttribute("StopsLight", true)
		stop.Parent = m
	end
	-- the eyes that glow in a torch's beam (controllers/GlowEyes lights them on each screen)
	for k, e in spec.glowEyes or {} do
		local eye = Instance.new("Part")
		eye.Name = "GlowEye" .. k
		eye.Shape = Enum.PartType.Ball
		eye.Anchored = true
		eye.CanCollide = false
		eye.CanQuery = false
		eye.CanTouch = false
		eye.CastShadow = false
		eye.Material = Enum.Material.Neon
		eye.Color = Layout.GlowEyes.color
		eye.Transparency = 1
		eye.Size = Vector3.one * e.size
		eye.Position = centre + Vector3.new(e.at[1], e.at[3], -e.at[2])
		local red = Instance.new("PointLight")
		red.Color = Layout.GlowEyes.color
		red.Range = Layout.GlowEyes.range
		red.Brightness = 0
		red.Shadows = false
		red.Parent = eye
		eye:AddTag("GlowEye")
		eye.Parent = m
	end
	-- lettering: a flat panel on each sign's face (MuseumLayout.RoomSign), so the words sit
	-- exactly on the sign however it is tilted
	for n, sign in spec.signs or {} do
		local function v3(t: { number }): Vector3
			return Vector3.new(t[1], t[3], -t[2]) -- Blender (x, y, z) -> world offset
		end
		local at = centre + v3(sign.at)
		local panel = Instance.new("Part")
		panel.Name = "Sign_" .. n
		panel.Anchored = true
		panel.CanCollide = false
		panel.CanQuery = false
		panel.CanTouch = false
		panel.CastShadow = false
		panel.Transparency = 1
		panel.Size = Vector3.new(sign.size[1], sign.size[2], 0.05)
		-- the panel's Front (-Z, its LookVector) faces out of the sign
		panel.CFrame = CFrame.lookAt(at, at + v3(sign.normal), v3(sign.up))
		panel.Parent = m
		signWords(panel, sign)
		-- the torch's light stops on the card (controllers/TorchShaft): its face 0.01 behind
		-- the words, where the card's ink is, a little wider for its board's rim
		local stop = Instance.new("Part")
		stop.Name = "SignStop_" .. n
		stop.Anchored = true
		stop.CanCollide = false
		stop.CanQuery = true
		stop.CanTouch = false
		stop.CastShadow = false
		stop.Transparency = 1
		stop.Size = Vector3.new(sign.size[1] + 0.2, sign.size[2] + 0.2, 0.1)
		stop.CFrame = panel.CFrame * CFrame.new(0, 0, 0.06)
		stop:SetAttribute("StopsLight", true)
		stop.Parent = m
	end
	m.Name = name
	-- how many lamps it has, so the loading screen can wait until this screen has them all
	m:SetAttribute("Lamps", #(spec.lights or {}))
end

local function placeRooms(folder: Folder): number
	local placed = 0
	for _, room in placements() do
		local src = roomModel(room.name)
		if src == nil then
			continue
		end
		local m = src:Clone()
		local anchor = m:FindFirstChild(room.name .. "_Anchor", true)
		if anchor == nil or not anchor:IsA("BasePart") then
			log:warn("modelled room has no anchor", { room = room.name })
			continue
		end
		local b = room.box
		local centre = if b
			then world((b[1] + b[3] / 2) * S, (b[2] + b[4] / 2) * S, 0)
			else world((room.anchor :: Vector2).X * S, (room.anchor :: Vector2).Y * S, 0)
		local turn = CFrame.new(centre)
			* CFrame.Angles(0, math.pi, 0)
			* CFrame.new(-anchor.Position)
		m:PivotTo(turn * m:GetPivot())
		anchor:Destroy()
		local spec = Layout.Modelled[room.name]
		dress(m, room.name, spec, centre)
		m.Parent = folder
		placed += 1
		if b == nil then
			-- a corridor: its walls are other rooms' walls too, so none are hidden or cut back
			corridorHides(folder, room.name, spec.hides)
			continue
		end
		-- the greybox walls and ceilings wholly inside the room (a sub-room's, the room's own
		-- ceiling) are hidden: the model draws the room, and they would show through its
		-- openings, like the Caldarium's roof slab over its temple front. They still collide.
		-- Walls on the room's edge stay, so the rooms next door keep theirs. The greybox stair
		-- steps go too: a modelled room draws its own (the Viking Hall's gangplank steps), and the
		-- greybox ones poked through them. The invisible ramp under them still carries you up.
		local lo = Vector2.new(Layout.Origin.X + b[1] * S, Layout.Origin.Z + b[2] * S)
			+ Vector2.one * EDGE_MARGIN
		local hi = Vector2.new(
			Layout.Origin.X + (b[1] + b[3]) * S,
			Layout.Origin.Z + (b[2] + b[4]) * S
		) - Vector2.one * EDGE_MARGIN
		for _, d in folder:GetChildren() do
			if
				d:IsA("BasePart")
				and (
					d.Name:sub(1, 4) == "Wall"
					or d.Name:sub(1, 7) == "Ceiling"
					or d.Name == "Step"
				)
			then
				local half = d.Size / 2
				if
					d.Position.X - half.X > lo.X
					and d.Position.X + half.X < hi.X
					and d.Position.Z - half.Z > lo.Y
					and d.Position.Z + half.Z < hi.Y
				then
					d.Transparency = 1
					d.CastShadow = false
					if d.Name == "Step" then
						d.CanQuery = false -- the torch lands on the room's own steps
					end
				elseif d.Name ~= "Step" then
					local face = EDGE_MARGIN - WALL_T / 2
					trimToRoom(d, lo.X - face, lo.Y - face, hi.X + face, hi.Y + face)
				end
			end
		end
		-- greybox pieces the model draws itself (MuseumLayout.Modelled[room].hides): the Space
		-- room's deck, landing, deck rails and stair steps run right up to its walls, so the test
		-- above keeps them; these go wherever their middle is inside the room. They still collide.
		-- The deck and landing stay queryable (the model's tops are level with theirs); the thin
		-- rails and the steps don't stop the torch's light (the model has light stops for them).
		if spec.hides then
			local names = {}
			for _, n in spec.hides do
				names[n] = true
			end
			local lo0, hi0 = lo - Vector2.one * EDGE_MARGIN, hi + Vector2.one * EDGE_MARGIN
			for _, d in folder:GetChildren() do
				if d:IsA("BasePart") and names[d.Name] then
					local p = d.Position
					if p.X > lo0.X and p.X < hi0.X and p.Z > lo0.Y and p.Z < hi0.Y then
						d.Transparency = 1
						d.CastShadow = false
						if d.Name == "Step" or d.Name == "Rail" then
							d.CanQuery = false
						end
					end
				end
			end
		end
	end
	-- a greybox wall between two modelled rooms is only ever seen through the hairline left
	-- between the two rooms' door linings (each stops just short of the wall's far face, so none
	-- is flush with it): its pale end face showed as a white line up the side of the Egypt / Dino
	-- Hall high opening (2026-11-24). Darkened, the hairline reads as a shadowed joint.
	local boxes = {}
	for _, room in Layout.Rooms do
		if roomModel(room.name) ~= nil then
			local b = room.box
			table.insert(boxes, {
				Layout.Origin.X + b[1] * S,
				Layout.Origin.Z + b[2] * S,
				Layout.Origin.X + (b[1] + b[3]) * S,
				Layout.Origin.Z + (b[2] + b[4]) * S,
			})
		end
	end
	-- and each modelled corridor's stretches: its side doorways pass through the greybox jamb
	-- walls between it and the room next door, whose ends stand 0.5 into the doorway and showed
	-- as white strips beside the Storeroom and Café doors (2026-11-25)
	for _, a in Areas.list() do
		if
			Layout.Modelled[a.name]
			and Layout.Modelled[a.name].anchor
			and roomModel(a.name) ~= nil
		then
			for _, r in a.rects do
				table.insert(boxes, { r.x0, r.z0, r.x1, r.z1 })
			end
		end
	end
	local function inModelled(x: number, z: number): boolean
		for _, r in boxes do
			if x > r[1] + 0.3 and x < r[3] - 0.3 and z > r[2] + 0.3 and z < r[4] - 0.3 then
				return true
			end
		end
		return false
	end
	for _, d in folder:GetChildren() do
		if d:IsA("BasePart") and d.Name:sub(1, 4) == "Wall" and d.Transparency < 1 then
			local p, h = d.Position, d.Size / 2
			local across = WALL_T + 0.1
			if
				(inModelled(p.X - h.X - across, p.Z) and inModelled(p.X + h.X + across, p.Z))
				or (inModelled(p.X, p.Z - h.Z - across) and inModelled(p.X, p.Z + h.Z + across))
			then
				d.Color = SHARED_WALL_COLOR
			end
		end
	end
	return placed
end

-- relative luminance of a colour (sRGB), 0 black to 1 white
local function luminance(c: Color3): number
	local function lin(v: number): number
		return if v <= 0.04045 then v / 12.92 else ((v + 0.055) / 1.055) ^ 2.4
	end
	return 0.2126 * lin(c.R) + 0.7152 * lin(c.G) + 0.0722 * lin(c.B)
end

-- no floor bright enough for the ivory feet to vanish on
local function checkFloors()
	local bright = {}
	local function check(name: string, c: Color3)
		if luminance(c) > Layout.MaxFloorLuminance then
			table.insert(bright, name)
		end
	end
	for _, a in areas do
		check(a.name, a.color)
	end
	for _, p in Layout.Platforms do
		check(p.name, p.color)
	end
	check("ramps", RAMP_COLOR)
	if #bright > 0 then
		log:warn(
			"floors too light for ivory feet",
			{ max = Layout.MaxFloorLuminance, floors = table.concat(bright, ", ") }
		)
	end
end

-- headroom: every space at least Clearance tall, and the same above and below each slab
local function checkHeadroom()
	local bad = {}
	for _, a in areas do
		if a.ceiling - a.floor < Layout.Clearance then
			table.insert(bad, a.name .. " " .. (a.ceiling - a.floor))
		end
	end
	for _, p in Layout.Platforms do
		local b = p.box
		local k = idx(cellOf((b[1] + b[3] / 2) * S, (b[2] + b[4] / 2) * S))
		local under = if k then areas[ids[k]] else nil
		if under then
			if under.ceiling - p.top < Layout.Clearance then
				table.insert(bad, p.name .. " top " .. (under.ceiling - p.top))
			end
			if not p.solid and (p.top - 1) - under.floor < Layout.Clearance then
				table.insert(bad, p.name .. " under " .. (p.top - 1 - under.floor))
			end
		end
	end
	if #bad > 0 then
		log:warn(
			"headroom under Clearance",
			{ clearance = Layout.Clearance, spaces = table.concat(bad, ", ") }
		)
	end
end

Museum.dress = dress

function Museum.init() end

function Museum.start()
	local t0 = os.clock()
	rasterise()
	checkHeadroom()
	checkFloors()
	local folder = Instance.new("Folder")
	folder.Name = "Museum"
	local slabs = buildFloorsAndCeilings(folder)
	local walls = buildWalls(folder)
	buildPlatforms(folder)
	buildPillars(folder)
	buildMarkers(folder)
	local modelled = placeRooms(folder)

	local ax, az = planToStuds(Layout.Arrive)
	local arrive = CFrame.lookAt(world(ax, az, 4), world(ax, az - 10, 4)) -- facing north

	if Layout.SpawnHere then
		-- spawn in the Foyer: the only enabled SpawnLocation, so Roblox puts every new body
		-- here (and streams the museum in first); Station leaves it where it lands
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "MuseumSpawn"
		spawn.Anchored = true
		spawn.Size = Vector3.new(8, 1, 8)
		spawn.CFrame = CFrame.new(world(ax, az, -0.5)) * arrive.Rotation
		spawn.Transparency = 1
		spawn.CanCollide = false
		spawn.CanQuery = false
		spawn.Duration = 0 -- no forcefield bubble
		spawn.Neutral = true
		spawn.Parent = folder
		for _, d in workspace:GetDescendants() do
			if d:IsA("SpawnLocation") and d ~= spawn then
				d.Enabled = false
			end
		end
	end

	folder.Parent = workspace
	-- WADING, NOT SINKING (the user, 2026-12-05: "the pool, when I step in, I know it's supposed to
	-- be water, but I'm just sinking"): a room's water (a see-through "_Water" part, not solid) sits
	-- ON the room's floor, its surface 3.6 studs up (measured in the Roman Baths: you stood on the
	-- floor inside it, buried to the chest). An unseen floor WADE_DEPTH under its surface: a step
	-- up into it, then knee deep.
	-- ONLY A POOL YOU CAN WALK INTO: its surface at most WADE_POOL over the solid floor under it.
	-- The Ocean Hall's and Space's "_Water" are thin sheets high in tanks behind glass; a wade floor
	-- for the Ocean's (one sheet spanning every tank) was an unseen slab across the whole hall, 7.7
	-- over the walkway, that wedged a jumping player in the jump pose (the user, 2026-12-07: "when
	-- I jumped, I got stuck in that pose and I wasn't able to do anything").
	local WADE_DEPTH = 1.8
	local WADE_POOL = 4.5
	local floorRays = RaycastParams.new()
	floorRays.RespectCanCollide = true
	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") and string.sub(d.Name, -6) == "_Water" and not d.CanCollide then
			local top = d.Position.Y + d.Size.Y / 2
			local under = workspace:Raycast(
				Vector3.new(d.Position.X, top, d.Position.Z),
				Vector3.new(0, -(WADE_POOL + 1), 0),
				floorRays
			)
			if under == nil or top - under.Position.Y > WADE_POOL then
				continue
			end
			local wade = Instance.new("Part")
			wade.Name = "WadeFloor"
			wade.Anchored = true
			wade.Transparency = 1
			wade.CanQuery = true -- a floor to stand and crawl on (controllers/Night/abilities casts at it)
			wade.CanTouch = false
			wade.CastShadow = false
			wade.Size = Vector3.new(d.Size.X, 1, d.Size.Z)
			wade.CFrame = d.CFrame.Rotation
				+ Vector3.new(d.Position.X, top - WADE_DEPTH - 0.5, d.Position.Z)
			wade.Parent = d.Parent
		end
	end
	log:info("built", {
		scale = S,
		size = Vector2.new(PLAN_W * S, PLAN_H * S),
		slabs = slabs,
		walls = walls,
		modelled = modelled,
		ms = (os.clock() - t0) * 1000,
	})
end

return Museum
