--!strict
-- A delivery course through the jungle town (workspace.JungleTown). The town is the scenery and
-- the floor; this only adds what the runner needs, invisible and non-colliding for everyone:
--   - the route: landing pad -> streets -> the street in front of the house's door, picked from
--     the seed so it is the same every time, about `goal` studs long, never on a street twice;
--   - per straight: Floor parts (heading, the safe-spot raycast) and side walls;
--   - per turn: a Junction (swipe to turn), a TurnWall on the way straight on, a Barricade there;
--   - three fixed lanes (W/3 apart) with dashed lines between them (the Guide folder); you
--     bump into things, you never fall (2026-11-22: no pits, Subway Surfers style):
--     parcel stacks blocking one lane, plank walls blocking two, logs to slide under and
--     roots to hop, from the town plan and the run's own, about one every 0.75-1.1 s;
--   - nothing right after a turn (time to settle in) or right before one.
-- The runner's own client shows its course's Guide and Barricades and makes its walls solid
-- (client/controllers/TownGuide), so courses that share a street never get in each other's way.
--
-- Same interface as PathService for RouteRun: progress, pointAt, floorY, solids, startCFrame,
-- destroy; plus .goal (studs), .fallDepth and .goalSlack.

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local Town = require(game:GetService("ReplicatedStorage").Shared.config.JungleTown) :: any
local RunConfig = require(game:GetService("ReplicatedStorage").Shared.runner.Config)
local PAL = require(game:GetService("ReplicatedStorage").Shared.config.Palette).Core
local RunnerPalette = require(game:GetService("ReplicatedStorage").Shared.runner.Palette)

local W = Town.StreetWidth
local HALF = W / 2
local WALL_H = RunConfig.WallHeight + 3
local LEAD = 70 -- studs of clear street after the start of a run
local TAIL = 90 -- and before its end
local GUIDE_Y = 0.665 -- the street stone tops out at 0.65: a paint-thin line just on it (boards stay seen)
-- pace (2026-11-21, "match Subway Surfers"): at the start speed of 40 studs/s an obstacle
-- every 45-65 studs is one every 1.1-1.6 s, about 45 a minute, and the gem trails between
-- them sit in a different lane each time, so you move between nearly every pair
local GAP_MIN, GAP_MAX = 45, 65
local GEM_STEP = 6 -- studs between gems in a trail (spread out, not a solid line)
local GEM_MAX = 6 -- gems in one trail
local GEM_CLEAR = 9 -- no trail gems this close to a hazard
local LANES = { -W / 3, 0, W / 3 } -- lane centres, left to right (the runner snaps to these)
local AFTER_TURN, BEFORE_TURN = 70, 40 -- studs kept clear after a corner and before the next
-- the tutorial run (one race, ramping): lessons in its first 10 s, gems only in the next 10,
-- the real thing after (RouteRun ramps the speed: 38, 49, then 60 studs/s)
local TUT_LESSONS_END, TUT_REAL_FROM = 380, 870
local nextGemId = 900000 -- course gems' BottleIds (above the floating courses' own)

-- a gem to pick up on the run (RouteRun's RunPickup counts it): the Jungle Juice diamond,
-- tagged Bottle with Kind "Gem" like the old courses' pickups
local function gem(parent: Instance, at: Vector3, turn: number)
	nextGemId += 1
	local b = Instance.new("Part")
	b.Name = "Gem"
	b.Anchored = true
	b.CanCollide = false
	b.CanTouch = false
	b.CastShadow = false
	b.Size = Vector3.new(1.6, 1.6, 1.6)
	b.CFrame = CFrame.new(at) * CFrame.Angles(math.rad(45), turn, math.rad(45))
	b.Material = Enum.Material.Glass
	b.Color = RunnerPalette.Gem
	b.Transparency = 0.15
	b.Reflectance = 0.3
	local assets = game:GetService("ReplicatedStorage"):FindFirstChild("Assets")
	local kit = assets and assets:FindFirstChild("MapKit")
	local model = kit and kit:FindFirstChild("K16_Gem") :: Model?
	if model then
		local g = model:Clone()
		g:PivotTo(CFrame.new(at) * CFrame.Angles(0, turn, 0))
		g.Parent = b
		b.Transparency = 1
	end
	b:SetAttribute("BottleId", nextGemId)
	b:SetAttribute("Kind", "Gem")
	CollectionService:AddTag(b, "Bottle")
	b.Parent = parent
end

local TownCourse = {}

type Leg = { a: Vector3, b: Vector3, d0: number, len: number, dir: Vector3 }

local function key(p: Vector2): string
	return string.format("%d,%d", math.round(p.X), math.round(p.Y))
end

-- the street graph: junction -> { neighbour, segment }
local graph: { [string]: { { to: Vector2, seg: any } } } = {}
for _, s in Town.Segments do
	for _, e in { { s.A, s.B }, { s.B, s.A } } do
		local k = key(e[1])
		graph[k] = graph[k] or {}
		table.insert(graph[k], { to = e[2], seg = s })
	end
end

local function onSeg(p: Vector2, s: any): boolean
	local a, b = s.A, s.B
	if a.X == b.X then
		return math.abs(p.X - a.X) < 1 and p.Y <= math.max(a.Y, b.Y) and p.Y >= math.min(a.Y, b.Y)
	end
	return math.abs(p.Y - a.Y) < 1 and p.X <= math.max(a.X, b.X) and p.X >= math.min(a.X, b.X)
end

-- Every simple route from the T at the top of the landing spur to `goal` (a street point),
-- as junction lists, with their length from the landing pad.
local function routes(goal: Vector2, maxLen: number): { { pts: { Vector2 }, len: number } }
	local landing: Vector2 = Town.Landing
	local tee = Vector2.new(landing.X, 0)
	local spur = landing.Y - tee.Y
	local startSeg
	for _, s in Town.Segments do
		if onSeg(tee, s) then
			startSeg = s
		end
	end
	local goalSeg
	for _, s in Town.Segments do
		if onSeg(goal, s) then
			goalSeg = s
		end
	end
	assert(startSeg and goalSeg, "TownCourse: start or goal is not on a street")
	local out = {}
	local steps = 0
	local function walk(pts: { Vector2 }, used: { [any]: boolean }, seen: { [string]: boolean }, len: number)
		if #out > 4000 or len > maxLen then
			return
		end
		steps += 1
		if steps % 3000 == 0 then
			task.wait() -- long routes take a while to search: never stall the server
		end
		local at = pts[#pts]
		for _, e in graph[key(at)] or {} do
			if used[e.seg] then
				continue
			end
			if e.seg == goalSeg then
				local p = table.clone(pts)
				table.insert(p, goal)
				table.insert(out, { pts = p, len = len + (goal - at).Magnitude })
			elseif not seen[key(e.to)] then
				used[e.seg] = true
				seen[key(e.to)] = true
				table.insert(pts, e.to)
				walk(pts, used, seen, len + (e.to - at).Magnitude)
				table.remove(pts)
				seen[key(e.to)] = nil
				used[e.seg] = nil
			end
		end
	end
	for _, first in { startSeg.A, startSeg.B } do
		walk({ landing, tee, first }, { [startSeg] = true }, { [key(first)] = true }, spur + (first - tee).Magnitude)
	end
	return out
end

local function v3(p: Vector2, y: number?): Vector3
	return Vector3.new(p.X, y or 0, p.Y)
end

local function part(parent: Instance, name: string, cf: CFrame, size: Vector3, tag: string?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	if tag then
		CollectionService:AddTag(p, tag)
	end
	p.Parent = parent
	return p
end

-- run-only scenery: hidden and non-colliding for everyone; the runner's client shows it
-- (the "Show" attribute keeps each part's own transparency)
local function hide(p: BasePart)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p:SetAttribute("Show", p.Transparency)
	p.Transparency = 1
end

local function hideClone(template: Model, parent: Instance, at: CFrame)
	local c = template:Clone()
	c:PivotTo(at)
	for _, p in c:GetDescendants() do
		if p:IsA("BasePart") then
			hide(p)
		end
	end
	c.Parent = parent
end

-- a wooden wall across half the street: two posts and three planks (at = its foot, middle)
local function plankWall(parent: Instance, at: CFrame)
	local m = Instance.new("Model")
	m.Name = "PlankWall"
	local function piece(cf: CFrame, size: Vector3, color: Color3)
		local p = part(m, "Plank", at * cf, size)
		p.Transparency = 0 -- (part() makes sensors see-through; hide() keeps this as Show)
		p.Material = Enum.Material.WoodPlanks
		p.Color = color
		hide(p)
	end
	for _, x in { -8.5, 8.5 } do
		piece(CFrame.new(x, 5.5, 0), Vector3.new(1.6, 11, 1.6), PAL.Walnut)
	end
	for k, y in { 2, 5.2, 8.4 } do
		piece(
			CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.rad((k - 2) * 2)),
			Vector3.new(19, 2.6, 0.8),
			if k == 2 then PAL.ParcelKraft else PAL.Walnut
		)
	end
	m.Parent = parent
end

-- What a jump or a dive looks like (2026-11-22, the user: "not clear at all"): a Root is a low
-- row of crates right across the street (you fly over it); a Log carries a tall stack of crates
-- on top (no way over it: you dive under). The crates are only the look; the sensor is the Root
-- or Log part.
local function hazardLook(parent: Instance, at: CFrame, kind: string, kit: Instance?)
	local m = Instance.new("Model")
	m.Name = "Hazard" .. kind
	local function crate(cf: CFrame, size: Vector3, tint: Color3)
		local p = part(m, "Crate", at * cf, size)
		p.Transparency = 0
		p.Material = Enum.Material.WoodPlanks
		p.Color = tint
		hide(p)
		local band = part(m, "Band", at * cf, size + Vector3.new(0.06, -size.Y * 0.7, 0.06))
		band.Transparency = 0
		band.Material = Enum.Material.Wood
		band.Color = PAL.Walnut
		hide(band)
	end
	local n = 5
	local cw = W / n
	if kind == "Root" then
		for k = 1, n do
			local x = -W / 2 + cw * (k - 0.5)
			crate(CFrame.new(x, 1.5, 0) * CFrame.Angles(0, math.rad((k % 2) * 6 - 3), 0), Vector3.new(cw - 0.4, 3, 3.4), if k % 2 == 0 then PAL.Walnut else PAL.ParcelKraft)
		end
	else
		local model = kit and kit:FindFirstChild("Hazard_Log") :: Model?
		if model then
			hideClone(model, parent, at * CFrame.Angles(0, math.pi, 0))
		end
		for k = 1, n do -- two rows of crates stacked on the log, up past any jump
			local x = -W / 2 + cw * (k - 0.5)
			crate(CFrame.new(x, 8.8, 0), Vector3.new(cw - 0.3, 3.6, 3.4), if k % 2 == 0 then PAL.Walnut else PAL.ParcelKraft)
			crate(CFrame.new(x + (k % 2 - 0.5) * 0.6, 12.4, 0), Vector3.new(cw - 0.6, 3.6, 3.2), if k % 2 == 1 then PAL.Walnut else PAL.ParcelKraft)
		end
	end
	m.Parent = parent
end

-- a stack of big parcels filling one lane (at = its foot, middle): too tall to jump, so you
-- change lanes. The sensor is a Block (a bump) with its Lane, for the near-miss check.
local function parcels(parent: Instance, props: Instance, at: CFrame, lane: number)
	local lw = W / 3 - 1.2
	local sensor = part(parent, "Parcels", at * CFrame.new(0, 4.5, 0), Vector3.new(lw, 9, 4), "Block")
	sensor:SetAttribute("Lane", lane)
	local m = Instance.new("Model")
	m.Name = "Parcels"
	local function piece(cf: CFrame, size: Vector3, color: Color3, mat: Enum.Material?)
		local p = part(m, "Parcel", at * cf, size)
		p.Transparency = 0
		p.Material = mat or Enum.Material.Cardboard
		p.Color = color
		hide(p)
	end
	-- two big ones at the bottom, one on top, a little turned; tape across each
	local boxes = {
		{ CFrame.new(-lw / 4, 2.4, 0) * CFrame.Angles(0, math.rad(4), 0), Vector3.new(lw / 2 - 0.2, 4.8, 4.4) },
		{ CFrame.new(lw / 4, 2.4, 0) * CFrame.Angles(0, math.rad(-3), 0), Vector3.new(lw / 2 - 0.2, 4.8, 4.4) },
		{ CFrame.new(0.6, 6.9, 0) * CFrame.Angles(0, math.rad(8), 0), Vector3.new(lw * 0.6, 4.2, 4) },
	}
	for _, b in boxes do
		piece(b[1], b[2], PAL.ParcelKraft)
		piece(b[1], Vector3.new(b[2].X + 0.05, 0.9, b[2].Z + 0.05), PAL.CreamPaper, Enum.Material.SmoothPlastic)
	end
	m.Parent = props
end

-- `count` different routes to a house, their lengths spread from the shortest there is up to
-- `longest` studs (round much of the island). Yields: call it at server start.
function TownCourse.plan(house: number, longest: number, count: number): { any }
	local info = Town.Houses[house]
	assert(info, "TownCourse: no house " .. house)
	local all = routes(info.Street, longest)
	local reach = longest
	while #all == 0 and reach < 20000 do -- shorter than any route there
		reach *= 1.5
		all = routes(info.Street, reach)
	end
	table.sort(all, function(a, b)
		return a.len < b.len
	end)
	if count == 1 then
		return { all[#all] } -- the one closest to `longest` (all are at most that long)
	end
	local out, used = {}, {}
	for k = 0, count - 1 do
		local want = all[1].len + (all[#all].len - all[1].len) * k / (count - 1)
		local best, bestD = nil, math.huge
		for i, r in all do
			local d = math.abs(r.len - want)
			if not used[i] and d < bestD then
				best, bestD = i, d
			end
		end
		if best then
			used[best] = true
			table.insert(out, all[best])
		end
	end
	return out
end

-- a course along `route` (from plan), or the route closest to `target` studs
-- The last `maxLen` studs of a route (it starts part-way along: any point on it is a street).
function TownCourse.trim(route: any, maxLen: number): any
	if route.len <= maxLen then
		return route
	end
	local pts = route.pts
	local left = maxLen
	local out = { pts[#pts] }
	for i = #pts, 2, -1 do
		local a, b = pts[i - 1], pts[i]
		local seg = (b - a).Magnitude
		if seg >= left then
			table.insert(out, 1, b + (a - b).Unit * left)
			break
		end
		left -= seg
		table.insert(out, 1, a)
	end
	return { pts = out, len = maxLen }
end

function TownCourse.new(seed: number, house: number, target: number, route: any?): any
	local self: any = {}
	local info = Town.Houses[house]
	assert(info, "TownCourse: no house " .. house)
	-- pick the route: as close to the target length as the streets allow, the seed picks among
	-- the close ones (within 8%) so routes differ between houses
	local rng = Random.new(seed)
	route = route or TownCourse.plan(house, target, 1)[1]

	-- legs (straight lines between turning points; straight-through junctions are merged)
	local pts: { Vector2 } = { route.pts[1] }
	for i = 2, #route.pts - 1 do
		local a, b, c = pts[#pts], route.pts[i], route.pts[i + 1]
		local d1, d2 = (b - a).Unit, (c - b).Unit
		if d1:Dot(d2) < 0.99 then
			table.insert(pts, b)
		end
	end
	table.insert(pts, route.pts[#route.pts])
	local legs: { Leg } = {}
	local d = 0
	for i = 1, #pts - 1 do
		local a, b = v3(pts[i]), v3(pts[i + 1])
		local len = (b - a).Magnitude
		table.insert(legs, { a = a, b = b, d0 = d, len = len, dir = (b - a).Unit })
		d += len
	end
	self.goal = d
	self.fallDepth = 8 -- the town's pits are 17 deep: in one is a fall
	self.goalSlack = 14 -- a hazard can sit right at the door's street point: finish before it
	self.legs = legs

	local holder = workspace:FindFirstChild("Path")
	if not holder then
		holder = Instance.new("Folder")
		holder.Name = "Path"
		holder.Parent = workspace
	end
	local root = Instance.new("Folder")
	root.Name = "Course" .. seed
	root:SetAttribute("Town", true)
	local solid = Instance.new("Folder")
	solid.Name = "Solid"
	solid.Parent = root
	local walls = Instance.new("Folder")
	walls.Name = "Walls"
	walls.Parent = root
	local guide = Instance.new("Folder")
	guide.Name = "Guide"
	guide.Parent = root
	local blocks = Instance.new("Folder")
	blocks.Name = "Barricades"
	blocks.Parent = root
	local props = Instance.new("Folder")
	props.Name = "Props"
	props.Parent = root
	self.root = root
	self.solid = solid

	local kit = ServerStorage:FindFirstChild("JungleKit")
	-- the tutorial run (route.tutorial): no town hazards or random ones; instead three of each
	-- lesson in order, with a breather between: steer round walls, jump roots, slide logs.
	-- Each obstacle carries a Lesson attribute so the client can show the key to press.
	local lessons: { { at: number, kind: string, side: number } } = {}
	if route.tutorial then
		-- no lesson near a turn: the street bending while you're told to press an arrow
		-- muddled which did what (2026-11-21), so each sits MARGIN studs clear of a corner
		local MARGIN = 75 -- the prompt shows 60 studs out (RunHud): all of that on the straight
		local function clearAt(D: number): number
			for i, leg in legs do
				local s0 = if i == 1 then 0 else HALF
				local s1 = if i == #legs then leg.len else leg.len - HALF
				local along = D - leg.d0
				if along >= -HALF and along < s0 + MARGIN then
					return leg.d0 + s0 + MARGIN
				elseif along > s1 - MARGIN and along <= leg.len then
					return leg.d0 + leg.len + HALF + MARGIN
				end
			end
			return D
		end
		-- the first 10 s, one thing at a time: SWIPE LEFT, SWIPE RIGHT, JUMP (each says GOOD!
		-- when you clear it, RunHud); then 10 s of gems, then the real run (TUT_REAL_FROM)
		local D = 90
		for _, kind in { "Left", "Right", "Jump" } do
			for _ = 1, 4 do -- a short street can push it onto the next corner: settle
				D = clearAt(D)
			end
			-- Left: the wall stands on the right, so you move left (and the other way)
			table.insert(lessons, { at = D, kind = kind, side = if kind == "Left" then 1 else -1 })
			D += 100
		end
	end
	local function rightOf(dir: Vector3): Vector3
		return Vector3.new(-dir.Z, 0, dir.X)
	end

	-- a lane dash: a bold yellow stripe on a dark rim so it reads on any stone, kept going
	-- through the corners (they vanished there and you lost your lane, 2026-11-22)
	local DASH, GAP = 7, 5
	local function dash(parent: Instance, at: CFrame, len: number?)
		local l = len or DASH
		local rim = part(parent, "Lane", at * CFrame.new(0, GUIDE_Y, 0), Vector3.new(2, 0.02, l + 0.6))
		local g = part(parent, "Lane", at * CFrame.new(0, GUIDE_Y + 0.02, 0), Vector3.new(1.2, 0.02, l))
		for k, q in { rim, g } do
			-- not Neon: its bloom drew over the feet and the board standing on it
			q.Material = Enum.Material.SmoothPlastic
			q.Color = if k == 1 then PAL.InkPlum else PAL.Butter
			q.CastShadow = false
			q.CanQuery = false -- the runner's floor ray hit the dashes and skipped lane frames (a stutter)
		end
	end
	-- floors and walls per leg: from the end of the turn before to the start of the turn after
	for i, leg in legs do
		local cf = CFrame.lookAt(leg.a, leg.b)
		local s0 = if i == 1 then 0 else HALF -- corners own the junction square
		local s1 = if i == #legs then leg.len else leg.len - HALF
		-- nothing in the way right at the start or just before the door (LEAD / TAIL studs of
		-- the whole route, not just the first and last legs: a short last leg let a pit sit
		-- right before the door, and you fell in instead of delivering, 2026-11-21)
		local lead = LEAD - leg.d0
		local tail = (d - TAIL) - leg.d0
		local busy = {} -- spots along the leg with something in the way (no gems there)
		local sideWalls = {} -- { along, the lane that's open beside it }
		for _, ls in lessons do
			local along = ls.at - leg.d0
			if along >= s0 and along <= s1 and ls.at < d - TAIL then
				local at = cf * CFrame.new(0, 0, -along)
				table.insert(busy, along)
				local p: Part
				if ls.kind == "Left" or ls.kind == "Right" then
					local wcf = at * CFrame.new(ls.side * (HALF - W / 3), 0, 0)
					p = part(root, "SideWall", wcf * CFrame.new(0, 5, 0), Vector3.new(W * 2 / 3, 10, 2), "Block")
					table.insert(sideWalls, { along, if ls.side < 0 then 3 else 1 })
					plankWall(props, wcf)
					-- gems you can't have (2026-11-22): a row in the walled lane, fenced off from
					-- the rest of the street, so you see them go by. Later, the gem magnet you get
					-- from your first box pulls in rows like these
					for n = 0, 4 do
						gem(root, (at * CFrame.new(ls.side * W / 3, 2.6, -(6 + n * 7))).Position, n)
					end
				else
					local kind = if ls.kind == "Jump" then "Root" else "Log"
					if kind == "Log" then
						p = part(root, "Log", at * CFrame.new(0, 5.6, 0), Vector3.new(W + 4, 2.8, 2.8), "Duck")
					else
						p = part(root, "Root", at * CFrame.new(0, 1.6, 0), Vector3.new(W, 3, 4), "Block")
					end
					hazardLook(props, at, kind, kit)
				end
				p:SetAttribute("Lesson", ls.kind)
			end
		end
		for _, seg in (if route.tutorial then {} else Town.Segments) :: any do
			if
				(seg.Hazard == "Log" or seg.Hazard == "Root")
				and onSeg((seg.A + seg.B) / 2, { A = Vector2.new(leg.a.X, leg.a.Z), B = Vector2.new(leg.b.X, leg.b.Z) })
			then
				local mid = v3((seg.A + seg.B) / 2)
				local along = (mid - leg.a):Dot(leg.dir)
				if along < s0 or along > s1 or along < lead or along > tail then
					continue
				end
				local at = cf * CFrame.new(0, 0, -along)
				table.insert(busy, along)
				if seg.Hazard == "Log" then
					part(root, "Log", at * CFrame.new(0, 5.6, 0), Vector3.new(W + 4, 2.8, 2.8), "Duck")
				elseif seg.Hazard == "Root" then
					part(root, "Root", at * CFrame.new(0, 1.6, 0), Vector3.new(W, 3, 4), "Block")
				end
			end
		end
		-- the run's own obstacles between the town's: one "row" every GAP studs, never two rows
		-- that need you in different lanes too close. Only the runner sees them (Props).
		local pos = math.max(s0 + AFTER_TURN, lead) + rng:NextNumber(0, 15)
		local stop = math.min(s1 - BEFORE_TURN, tail)
		local open = rng:NextInteger(1, 3) -- the lane left open by the row before
		while pos < stop do
			local D = leg.d0 + pos
			if route.tutorial and D < TUT_REAL_FROM then -- lessons, then gems only
				pos = TUT_REAL_FROM - leg.d0
				continue
			end
			local clear = true
			for _, seg in Town.Segments do
				if seg.Hazard == "Log" or seg.Hazard == "Root" then
					local mid = v3((seg.A + seg.B) / 2)
					local rel = mid - leg.a
					local off = (rel - leg.dir * rel:Dot(leg.dir)).Magnitude
					if off < 2 and math.abs(rel:Dot(leg.dir) - pos) < 34 then
						clear = false
					end
				end
			end
			if not clear then
				pos += 20
				continue
			end
			local at = cf * CFrame.new(0, 0, -pos)
			table.insert(busy, pos)
			local roll = rng:NextNumber()
			if roll < 0.38 then
				-- a parcel stack in one or two lanes (never the one you'd need to dodge into from
				-- the last row's open lane in one move: the open lane moves at most one over)
				local nextOpen = math.clamp(open + rng:NextInteger(-1, 1), 1, 3)
				local others = {}
				for lane = 1, 3 do
					if lane ~= nextOpen then
						table.insert(others, lane)
					end
				end
				if rng:NextNumber() < 0.55 then -- just one of them blocked: two ways through
					table.remove(others, rng:NextInteger(1, 2))
				end
				for _, lane in others do
					parcels(root, props, at * CFrame.new(LANES[lane], 0, 0), lane)
				end
				table.insert(sideWalls, { pos, nextOpen })
				open = nextOpen
			elseif roll < 0.66 then -- a plank wall over two lanes: one way through
				local side = if open == 1 then 1 elseif open == 3 then -1 elseif rng:NextNumber() < 0.5 then -1 else 1
				local wcf = at * CFrame.new(side * (HALF - W / 3), 0, 0)
				part(root, "SideWall", wcf * CFrame.new(0, 5, 0), Vector3.new(W * 2 / 3, 10, 2), "Block")
				open = if side < 0 then 3 else 1
				table.insert(sideWalls, { pos, open })
				plankWall(props, wcf)
			else
				local kind = if roll < 0.83 then "Log" else "Root" -- slide under, jump over
				if kind == "Log" then
					part(root, "Log", at * CFrame.new(0, 5.6, 0), Vector3.new(W + 4, 2.8, 2.8), "Duck")
				else
					part(root, "Root", at * CFrame.new(0, 1.6, 0), Vector3.new(W, 3, 4), "Block")
				end
				hazardLook(props, at, kind, kit)
			end
			pos += rng:NextNumber(GAP_MIN, GAP_MAX)
		end
		-- one floor for the whole leg (no pits since 2026-11-22); the first leg's runs on behind
		-- the start, so you never begin at an edge
		local from = if i == 1 then -60 else s0
		local f = part(solid, "Floor", cf * CFrame.new(0, -1.5, -(from + s1) / 2), Vector3.new(W, 3, s1 - from), "Floor")
		f:SetAttribute("Heading", leg.dir)
		for _, side in { -1, 1 } do
			local w = part(
				walls,
				"Wall",
				cf * CFrame.new(side * (HALF + 1), WALL_H / 2 - 1, -(s0 + s1) / 2),
				Vector3.new(2, WALL_H, s1 - s0),
				"Wall"
			)
			w:SetAttribute("Side", side)
		end
		-- gems: a trail in each clear stretch between obstacles, never in the lane of the trail
		-- before (so you move across), sometimes stepping over a lane halfway; and a few in the
		-- open lane beside each side wall, as the reward for steering round it
		local g0 = math.max(s0 + 20, lead + 10)
		local g1 = math.min(s1 - 20, tail)
		table.sort(busy)
		local edges = { g0 - GEM_CLEAR }
		for _, b in busy do
			if b > g0 and b < g1 then
				table.insert(edges, b)
			end
		end
		table.insert(edges, g1 + GEM_CLEAR)
		local lastLane = rng:NextInteger(1, 3)
		local function trailGem(lane: number, along: number)
			gem(root, (cf * CFrame.new(LANES[lane], 2.6, -along)).Position, rng:NextNumber(0, math.pi))
		end
		for k = 1, #edges - 1 do
			local from, to = edges[k] + GEM_CLEAR, edges[k + 1] - GEM_CLEAR
			local count = math.min(GEM_MAX, math.floor((to - from) / GEM_STEP) + 1)
			if count < 2 then
				continue
			end
			local lane = (lastLane + rng:NextInteger(1, 2) - 1) % 3 + 1 -- any lane but the last
			local shift = if count >= 4 and rng:NextNumber() < 0.35
				then (if lane == 2 then (if rng:NextNumber() < 0.5 then 1 else 3) else 2)
				else lane
			local start = from + ((to - from) - (count - 1) * GEM_STEP) / 2
			for n = 0, count - 1 do
				trailGem(if n >= count / 2 then shift else lane, start + n * GEM_STEP)
			end
			lastLane = shift
		end
		for _, w in sideWalls do
			for n = -1, 1 do
				trailGem(w[2], w[1] + n * GEM_STEP)
			end
		end
		-- the lanes: two dashed lines between them, the leg's whole straight (corners: below)
		for _, x in { -W / 6, W / 6 } do
			local z = s0 - 1
			while z + DASH < s1 + 1 do
				dash(guide, cf * CFrame.new(x, 0, -(z + DASH / 2)))
				z += DASH + GAP
			end
		end
	end

	-- turns
	for i = 1, #legs - 1 do
		local a, b = legs[i], legs[i + 1]
		local turn = if rightOf(a.dir):Dot(b.dir) > 0 then 1 else -1
		local entry = CFrame.lookAt(a.b - a.dir * HALF, a.b)
		local m = Instance.new("Model")
		m.Name = string.format("Turn%02d", i)
		local j = part(m, "Junction", entry * CFrame.new(0, 6, -HALF), Vector3.new(W, 14, W), "Junction")
		j:SetAttribute("Turn", turn)
		j:SetAttribute("Auto", true) -- every corner turns you itself (2026-11-22, the user: way better)
		local cs = Instance.new("Folder")
		cs.Name = "Solid"
		cs.Parent = m
		local fl = part(cs, "Floor", entry * CFrame.new(0, -1.5, -HALF), Vector3.new(W, 3, W), "Floor")
		fl:SetAttribute("Heading", a.dir)
		fl:SetAttribute("Corner", true)
		-- the dead end is a curved barricade round the corner's outside (a quarter circle about
		-- the inner corner, as the lane lines), not a flat one far across the square
		-- (2026-11-22): miss the turn and you meet it right where the street bends
		local right0 = rightOf(a.dir)
		local o0 = (a.b - a.dir * HALF) + right0 * turn * HALF
		local u0 = -right0 * turn
		local R, N = W + 1.5, 9
		for k = 0, N - 1 do
			local th = (k + 0.5) / N * math.pi / 2
			local at = o0 + (u0 * math.cos(th) + a.dir * math.sin(th)) * R
			local tan = -u0 * math.sin(th) + a.dir * math.cos(th)
			local seg = math.pi / 2 * R / N + 0.6
			local cfk = CFrame.lookAt(at, at + tan)
			local wall = part(
				cs,
				"TurnWall",
				cfk * CFrame.new(0, RunConfig.WallHeight / 2 + 1, 0),
				Vector3.new(2, RunConfig.WallHeight + 6, seg),
				"TurnWall"
			)
			wall:SetAttribute("Turn", turn)
			CollectionService:AddTag(wall, "TownWall")
			-- what you see: red and cream boards on posts, like the kit's barricade
			for r, y in { 2.2, 4.4 } do
				local board = Instance.new("Part")
				board.Anchored = true
				board.CanCollide = false
				board.CanQuery = false
				board.CanTouch = false
				board.Material = Enum.Material.SmoothPlastic
				board.Color = if (k + r) % 2 == 0 then PAL.StampRed else PAL.CreamPaper
				board.Size = Vector3.new(0.5, 1.4, seg - 0.4)
				board.CFrame = cfk * CFrame.new(0, y, 0)
				board.Parent = blocks
			end
			local post = Instance.new("Part")
			post.Anchored = true
			post.CanCollide = false
			post.CanQuery = false
			post.CanTouch = false
			post.Material = Enum.Material.Wood
			post.Color = PAL.Walnut
			post.Size = Vector3.new(0.7, 5.6, 0.7)
			post.CFrame = cfk * CFrame.new(0, 2.8, seg / 2)
			post.Parent = blocks
		end
		-- the lane lines on round the corner: quarter circles about its inner corner, so
		-- each one meets the same line on the next street
		local right = rightOf(a.dir)
		local o = (a.b - a.dir * HALF) + right * turn * HALF
		local u = -right * turn
		for _, x in { -W / 6, W / 6 } do
			local r = HALF - turn * x
			local arc = math.pi / 2 * r
			local n = math.max(1, math.floor((arc + GAP) / (DASH + GAP)))
			local step = arc / n
			local len = math.min(DASH, step * 0.6)
			for k = 0, n - 1 do
				local th = (k + 0.5) * step / r
				local at = o + (u * math.cos(th) + a.dir * math.sin(th)) * r
				local tan = -u * math.sin(th) + a.dir * math.cos(th)
				dash(guide, CFrame.lookAt(Vector3.new(at.X, a.b.Y, at.Z), Vector3.new(at.X, a.b.Y, at.Z) + tan), len)
			end
		end
		m.Parent = root
	end
	for _, w in walls:GetChildren() do
		CollectionService:AddTag(w, "TownWall")
	end
	root.Parent = holder
	-- called like PathService (dot calls), so RouteRun treats both the same
	return {
		goal = self.goal,
		fallDepth = self.fallDepth,
		goalSlack = self.goalSlack,
		door = v3(info.Door), -- the house's door: the runner walks up to it at the end
		respawnBack = 30, -- after a fall: back this far, a run-up to jump what you fell in
		progress = function(pos: Vector3, hint: number)
			return TownCourse.progress(self, pos, hint)
		end,
		pointAt = function(dist: number)
			return TownCourse.pointAt(self, dist)
		end,
		floorY = function(seg: any)
			return TownCourse.floorY(self, seg)
		end,
		solids = function()
			return TownCourse.solids(self)
		end,
		startCFrame = function()
			return TownCourse.startCFrame(self)
		end,
		destroy = function()
			TownCourse.destroy(self)
		end,
	}
end

-- (race distance, the leg as a "segment") for a world position near the last known distance
function TownCourse.progress(self: any, pos: Vector3, hint: number): (number, any)
	local best, bestD, bestScore = nil, hint, math.huge
	for _, leg in self.legs do
		if (leg.d0 > hint + 300 or leg.d0 + leg.len < hint - 60) and hint >= 0 then
			continue
		end
		local rel = Vector3.new(pos.X, 0, pos.Z) - leg.a
		local along = math.clamp(rel:Dot(leg.dir), 0, leg.len)
		local off = (rel - leg.dir * along).Magnitude
		local dist = leg.d0 + along
		local score = off * 4 + (if hint >= 0 then math.abs(dist - hint) else 0)
		if off < HALF + 20 and score < bestScore then
			best, bestD, bestScore = leg, dist, score
		end
	end
	if best == nil and hint >= 0 then
		-- lost (a teleport, a long fall): look along the whole route
		return TownCourse.progress(self, pos, -1)
	end
	return bestD, best and { entry = CFrame.new(best.a), exit = CFrame.new(best.b), route = 0 }
end

function TownCourse.pointAt(self: any, dist: number): CFrame
	for _, leg in self.legs do
		if dist <= leg.d0 + leg.len then
			local p = leg.a + leg.dir * math.clamp(dist - leg.d0, 0, leg.len)
			return CFrame.lookAt(p, p + leg.dir)
		end
	end
	local last = self.legs[#self.legs]
	return CFrame.lookAt(last.b, last.b + last.dir)
end

function TownCourse.floorY(_self: any, _seg: any): number
	return 0
end

function TownCourse.solids(self: any): { Instance }
	return { self.root }
end

function TownCourse.startCFrame(self: any): CFrame
	local l = self.legs[1]
	return CFrame.lookAt(l.a + Vector3.new(0, 3, 0), l.a + Vector3.new(0, 3, 0) + l.dir)
end

function TownCourse.destroy(self: any)
	self.root:Destroy()
end

return TownCourse
