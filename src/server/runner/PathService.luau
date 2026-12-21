--!strict
-- Endless path. It joins pieces end to end from a seed, keeps Config.GenerateAhead studs
-- built past the leader, and deletes pieces behind the Guardian.
--
-- Turns are limited so the heading stays within ±90° of the start heading (-Z). The path then
-- always makes progress along -Z and can never cross itself. Each new piece first clears older
-- decor out of its corridor, and decor is never placed over floors or walls.
--
-- Routes (docs/research/05-routes-strip-guardian.md): now and then a crossroads block is built
-- in one go: a crossroads, three routes side by side (centre = the spine, left and right = side
-- routes with their own pieces), and a merge where they meet again. Every segment has a `route`
-- (0 spine, -1 left, 1 right). Distances are RACE distance (progress toward the finish): a side
-- route is physically longer than the centre, so each stud run on it counts `rate` (< 1) studs
-- of race distance. `length` and `startDist` are race distance; physical length = length / rate.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("runner")
local Config = require(Shared.Config)
local Segments = require(script.Parent.Segments)

local W = Config.PathWidth

export type Segment = {
	index: number,
	kind: string,
	entry: CFrame,
	exit: CFrame,
	length: number,
	startDist: number,
	turn: number,
	model: Model,
	solid: Folder,
	decor: Folder,
	route: number, -- 0 = the spine, -1 / 1 = the left / right side route of a crossroads block
	rate: number, -- race studs per physical stud (1 on the spine)
}

local PathService = {}

local root: Folder
local segments: { Segment } = {}
local rng = Random.new()
local quarter = 0 -- -1, 0, +1 : heading relative to -Z
local sinceTurn = 0
local elevation = 0
local bottleId = 0
local builtDist = 0
local spineLast: Segment -- the last piece on the spine (the next piece joins its exit)
local spineCount = 0
local sinceBranch = 0 -- spine pieces since the last merge
local branchLimit = math.huge -- no crossroads block may reach past this race distance (the finish)
-- extraction gates: race distances (studs) where the next gate piece goes, in order
local gates: { number } = {}
local nextGate = 1
local gateAt: { number } = {} -- where each gate was actually built (its start)

local function solidFolders(): { Instance }
	local t = {}
	for _, s in segments do
		table.insert(t, s.solid)
	end
	return t
end

local function decorFolders(): { Instance }
	local t = {}
	for _, s in segments do
		table.insert(t, s.decor)
	end
	return t
end

-- Scenery that reaches into a runner's corridor (cf, size):
--  * a tree goes as a whole (never a trunk with no top, or a canopy with no trunk);
--  * a big land or cliff block is cut back at the face nearest the corridor, so the land stays
--    and only the part poking into the path goes (gone only if most of it is in the way);
--  * anything else in the way goes.
local function touches(part: BasePart, cf: CFrame, size: Vector3): boolean
	local p = OverlapParams.new()
	p.FilterType = Enum.RaycastFilterType.Include
	p.FilterDescendantsInstances = { part }
	return #workspace:GetPartBoundsInBox(cf, size, p) > 0
end

local function trim(part: BasePart, cf: CFrame, size: Vector3)
	local cf0, s0 = part.CFrame, part.Size
	local best: { cf: CFrame, size: Vector3, cut: number }? = nil
	for _, axis in { Vector3.xAxis, Vector3.zAxis } do
		local full = (s0 * axis).Magnitude
		for _, dir in { -1, 1 } do
			for step = 1, 8 do
				local cut = full * step * 0.1
				if best and cut >= best.cut then
					break
				end
				-- cut `cut` studs off the face on side `dir`: the centre moves the other way by half
				part.Size = s0 - axis * cut
				part.CFrame = cf0 * CFrame.new(-axis * dir * cut / 2)
				if not touches(part, cf, size) then
					best = { cf = part.CFrame, size = part.Size, cut = cut }
					break
				end
			end
		end
	end
	if best then
		part.Size = best.size
		part.CFrame = best.cf
	else
		part:Destroy()
	end
end

local function clearBox(cf: CFrame, size: Vector3, params: OverlapParams)
	for _, part in workspace:GetPartBoundsInBox(cf, size, params) do
		if not part.Parent then
			continue
		end
		local treeId = part:GetAttribute("Tree")
		if treeId then
			for _, other in (part.Parent :: Instance):GetChildren() do
				if other ~= part and other:GetAttribute("Tree") == treeId then
					other:Destroy()
				end
			end
			part:Destroy()
		elseif
			part:IsA("Part")
			and part.Shape == Enum.PartType.Block
			and math.max(part.Size.X, part.Size.Z) > 16
		then
			trim(part, cf, size)
		else
			part:Destroy()
		end
	end
end

local function overlap(include: { Instance }): OverlapParams
	local p = OverlapParams.new()
	p.FilterType = Enum.RaycastFilterType.Include
	p.FilterDescendantsInstances = include
	return p
end

-- every run opens with these three obstacles, in a random order (set in reset)
-- Monster Delivery: no opening set piece (kids' courses keep to the simple pieces)
local OPENERS = {}
local openers: { string } = {}
-- juice comes 3-4 cans at a time for the first 5 minutes of a run
-- (by distance, not time, so a floor's seed always builds the same course)
local RICH_JUICE_STUDS = 3000
local corridors: { { cf: CFrame, size: Vector3 } } = {} -- the last few pieces' corridors

-- A crossroads block is about this long on the spine; one is never started if it could reach
-- the finish.
local BRANCH_SPAN = 760

-- Monster Delivery keeps the simple pieces: lanes, ducks, small gaps, stairs, turns. No
-- T-junctions, wind, tiger, ziplines, planks, vines, boulders or spikes.
local SIMPLE = true
local OFF =
	{ "zipline", "plank", "plankGap", "fork", "boulders", "vines", "tiger", "wind", "spikes" }

local function pickKind(): string
	local n = spineCount
	if n < 3 then
		return "straight"
	end
	-- Studio test hook: workspace attribute DevEarlyCross puts a crossroads right after the start
	if
		n == 3
		and workspace:GetAttribute("DevEarlyCross")
		and game:GetService("RunService"):IsStudio()
	then
		return "branch"
	end
	if openers[n - 2] then
		return openers[n - 2]
	end
	-- Crossroads: only while heading straight down the course (the side routes go out sideways
	-- and must never point back), two pieces after a turn, a few pieces after the last block.
	if
		SIMPLE == false
		and quarter == 0
		and sinceTurn >= 2
		and n > 6
		and sinceBranch >= 4
		and builtDist + BRANCH_SPAN < branchLimit
		and (gates[nextGate] == nil or builtDist + BRANCH_SPAN < gates[nextGate])
	then
		if sinceBranch >= 7 or rng:NextNumber() < 0.45 then
			return "branch"
		end
	end
	local d = math.clamp(builtDist / 4000, 0, 1)
	local weights: { [string]: number } = {
		straight = 3.5 - 2 * d,
		duck = 1.4 + 1.0 * d,
		gap = 0.9 + 1.3 * d,
		bridge = 0.7,
		halfWall = 1.1 + 0.8 * d,
		tar = 0, -- retired; something else replaces it later
		zipline = (elevation < 24 and n > 4) and 0.6 or 0,
		stairsUp = elevation < 24 and 0.7 or 0,
		stairsDown = elevation > -8 and 0.7 or 0,
		plank = n > 4 and 0.7 + 0.4 * d or 0,
		plankGap = n > 3 and 0.7 or 0,
		fork = n > 4 and 0.6 or 0,
		split = n > 3 and 0.6 or 0,
		slide = (elevation > -4 and n > 3) and 0.8 or 0,
		boulders = n > 4 and 0.6 + 0.5 * d or 0,
		vines = n > 4 and 0.6 or 0,
		tiger = n > 5 and 0.5 + 0.4 * d or 0,
		wind = n > 5 and 0.5 + 0.3 * d or 0,
		spikes = n > 3 and 0.9 + 0.6 * d or 0,
	}
	if SIMPLE then
		for _, k in OFF do
			weights[k] = 0
		end
	end
	if sinceTurn >= 2 then
		local tw = 1.5
		if quarter > -1 then
			weights.turnLeft = tw
		end
		if quarter < 1 then
			weights.turnRight = tw
		end
	end
	-- Never two hard obstacles in a row early on
	local last = spineLast.kind
	if
		d < 0.4
		and (
			last == "gap"
			or last == "duck"
			or last == "halfWall"
			or last == "tar"
			or last == "zipline"
			or last == "plank"
			or last == "plankGap"
			or last == "fork"
			or last == "slide"
			or last == "boulders"
			or last == "vines"
			or last == "tiger"
			or last == "wind"
			or last == "spikes"
		)
	then
		weights.gap, weights.duck, weights.halfWall, weights.tar, weights.zipline, weights.plank =
			0, 0, 0, 0, 0, 0
		weights.slide, weights.boulders, weights.vines, weights.tiger, weights.wind = 0, 0, 0, 0, 0
		weights.spikes, weights.plankGap, weights.fork = 0, 0, 0
	end
	-- a new player's first run: no ziplines or planks, hard obstacles half as common
	if false then -- (EasyRun no longer changes a floor's fixed course)
		weights.zipline, weights.plank, weights.tar = 0, 0, 0
		for _, k in
			{ "gap", "duck", "halfWall", "slide", "boulders", "vines", "tiger", "wind", "spikes" }
		do
			weights[k] *= 0.5
		end
	end
	local total = 0
	for _, w in weights do
		total += w
	end
	local r = rng:NextNumber() * total
	for k, w in weights do
		r -= w
		if r <= 0 then
			return k
		end
	end
	return "straight"
end

type Opts = {
	gate: number?,
	mult: number?,
	route: number?,
	len: number?,
	theme: string?,
	auto: boolean?,
	signs: { [number]: string }?,
	rise: number?,
	turn: number?,
	virtual: boolean?,
}

local function build(kind: string, entry: CFrame, opts: Opts?): Segment
	local o: Opts = opts or {}
	local route = o.route or 0
	local model = Instance.new("Model")
	model.Name = string.format(
		"%03d_%s%s",
		#segments + 1,
		kind,
		route == 0 and "" or (route < 0 and "_L" or "_R")
	)
	local solid = Instance.new("Folder")
	solid.Name = "Solid"
	solid.Parent = model
	local decor = Instance.new("Folder")
	decor.Name = "Decor"
	decor.Parent = model

	-- Clear older decor out of this piece's corridor.
	-- Box is kept just inside the floor + walls (banks start at W/2 + 2) and short of the
	-- entry, so neighbouring banks that merely touch the corridor survive.
	local len, extra = Segments.footprint(kind, if kind == "ramp" then o.rise else o.len)
	-- tall enough for ramps: from 50 under the entry (down ramps) to 70 over it (up ramps)
	local corridorCF = entry * CFrame.new(0, 10, -len / 2 - 1)
	local corridorSize = Vector3.new(W + 2 + extra, 120, math.max(len - 4, 1))
	-- a bend's corridor is a curve: boxes along it (a straight box missed the scenery round it)
	local boxes = { { cf = corridorCF, size = corridorSize } }
	if kind == "bend" then
		boxes = {}
		local d = o.turn or 1
		local R = Segments.BEND_R
		for i = 0, 5 do
			local ang = (i + 0.5) * (math.pi / 2) / 6
			local at = entry
				* CFrame.new(d * R * (1 - math.cos(ang)), 30, -R * math.sin(ang))
				* CFrame.Angles(0, -d * ang, 0)
			table.insert(boxes, {
				cf = at * CFrame.new(0, -20, 0),
				size = Vector3.new(W + 10, 120, R * math.pi / 12 + 4),
			})
		end
	end
	for _, box in boxes do
		clearBox(box.cf, box.size, overlap(decorFolders()))
	end

	local solids = solidFolders()
	table.insert(solids, solid)
	local params = overlap(solids)

	local ctx: Segments.Ctx = {
		rng = rng,
		entry = entry,
		model = model,
		solid = solid,
		decor = decor,
		difficulty = math.clamp(builtDist / 4000, 0, 1),
		richJuice = builtDist < RICH_JUICE_STUDS,
		nextBottleId = function()
			bottleId += 1
			return bottleId
		end,
		isFree = function(cf: CFrame, size: Vector3): boolean
			return #workspace:GetPartBoundsInBox(cf, size, params) == 0
		end,
		len = o.len,
		theme = o.theme,
		auto = o.auto,
		signs = o.signs,
		rise = o.rise,
		turn = o.turn,
		virtual = o.virtual,
		gate = o.gate,
		mult = o.mult,
	}
	local builder = (Segments :: any)[kind]
	local res: Segments.Result = builder(ctx)
	model.Parent = root
	-- ...and this piece's own scenery out of the older pieces' corridors (after a turn the new
	-- piece's land can reach back across the path already built)
	local mine = overlap({ decor })
	for _, cor in corridors do
		clearBox(cor.cf, cor.size, mine)
	end
	for _, box in boxes do
		table.insert(corridors, box)
	end
	while #corridors > 200 do
		table.remove(corridors, 1)
	end

	local seg: Segment = {
		index = #segments + 1,
		kind = kind,
		entry = entry,
		exit = res.exit,
		length = res.length,
		startDist = builtDist,
		turn = res.turn,
		model = model,
		solid = solid,
		decor = decor,
		route = route,
		rate = 1,
	}
	model:SetAttribute("Route", route)
	if kind == "bend" then
		model:SetAttribute("Turn", o.turn or 1)
	end
	table.insert(segments, seg)
	if route ~= 0 then
		-- a side route piece: its race distance is set once the whole route is built (buildBranch)
		return seg
	end
	model:SetAttribute("StartDist", builtDist)
	spineLast = seg
	spineCount += 1
	sinceBranch += 1
	builtDist += res.length
	if res.turn ~= 0 then
		quarter += res.turn
		sinceTurn = 0
	else
		sinceTurn += 1
	end
	if kind == "stairsUp" then
		elevation += 8
	elseif kind == "stairsDown" then
		elevation -= 8
	elseif kind == "zipline" then
		elevation += 16
	elseif kind == "slide" then
		elevation -= 20
	end
	return seg
end

-- What goes on each route of a block (a T-junction: left or right, no straight on). High: climbs
-- far above the course on long ramps, a gem line, one medium obstacle. Low: drops far below
-- toward the water, a juice line, one easy obstacle. Which side is high is random per block.
local HIGH_MID = { "plank", "plankGap", "bridge", "gap" }
local LOW_EASY = { "duck", "bridge", "straight" }
local HIGH_RISE = 44 -- studs the high route climbs (two ramps)
local LOW_DROP = 26 -- studs the low route drops (two ramps), less where the water is near
local LOW_FLOOR_MIN = -24 -- the low route's floor never goes below this (the water is at -34)
-- studs of straight between the T-junction square and a route's first bend
local SIDE_OUT = 28
local BEND_R = Segments.BEND_R
local GATE_MULT = require(Shared.Floors).GateMult

local function pick(list: { string }, avoid: { [string]: boolean }?): string
	for _ = 1, 8 do
		local k = list[rng:NextInteger(1, #list)]
		if not (avoid and avoid[k]) then
			return k
		end
	end
	return list[1]
end

type Step = { kind: string, rise: number? }
local function planLen(plan: { Step }): number
	local n = 0
	for _, st in plan do
		n += (Segments.footprint(st.kind, st.rise))
	end
	return n
end

-- Build `plan` from `entry` on `route`, then filler so the whole run is exactly `len` long.
local function buildRun(
	plan: { Step },
	entry: CFrame,
	len: number,
	route: number,
	theme: string?
): (CFrame, { Segment })
	local out = {}
	local e = entry
	local done = 0
	for _, st in plan do
		local seg = build(st.kind, e, { route = route, rise = st.rise })
		table.insert(out, seg)
		e = seg.exit
		done += seg.length
	end
	-- the rest as filler pieces of at most 60 studs (the routes carry their prize on them)
	local rest = len - done
	if rest < 1 then
		warn(string.format("[JJ.Path] route %d overran its stretch by %.1f studs", route, -rest))
		return e, out
	end
	local n = math.max(1, math.ceil(rest / 60))
	for _ = 1, n do
		local seg = build("filler", e, { route = route, len = rest / n, theme = theme })
		table.insert(out, seg)
		e = seg.exit
	end
	return e, out
end

-- A whole route block. With C the middle of the T-junction square, each side s goes:
--   out sideways SIDE_OUT, a bend onto the course direction, the run (ramps up or down and back),
--   a bend back in, a short straight, then a curve inside the merge plaza onto the way ahead.
-- The spine between the T and the plaza is a ghost: race distance only, no floor (a T has no
-- straight on). Forward from C to the plaza entry = 2 * BEND_R + run on both sides and the spine.
local function buildBranch()
	local highSide = rng:NextNumber() < 0.5 and -1 or 1
	local y = spineLast.exit.Y
	local drop = math.min(LOW_DROP, math.max(0, math.floor(y - LOW_FLOOR_MIN)))
	local h1 = math.floor(HIGH_RISE / 2)
	local high: { Step } = {
		{ kind = "ramp", rise = h1 },
		{ kind = "ramp", rise = HIGH_RISE - h1 },
		{ kind = pick(HIGH_MID) },
		{ kind = "ramp", rise = -(HIGH_RISE - h1) },
		{ kind = "ramp", rise = -h1 },
	}
	local low: { Step } = {}
	local d1 = math.floor(drop / 2)
	if d1 >= 4 then
		table.insert(low, { kind = "ramp", rise = -d1 })
		table.insert(low, { kind = "ramp", rise = -(drop - d1) })
	end
	local easy = pick(LOW_EASY)
	table.insert(low, { kind = easy })
	if d1 >= 4 then
		table.insert(low, { kind = "ramp", rise = drop - d1 })
		table.insert(low, { kind = "ramp", rise = d1 })
	end
	-- the forward run every side covers (filler pads each to exactly this)
	local run = math.max(planLen(high), planLen(low)) + 30
	local half = W / 2
	local signs = { [highSide] = "GEMS", [-highSide] = "JUICE" }
	local cross = build("crossroads", spineLast.exit, { signs = signs })
	cross.model:SetAttribute("HighSide", highSide)
	build("ghost", cross.exit, { len = 2 * BEND_R + run - half })
	local sideSegs: { [number]: { Segment } } = {}
	for _, s in { -1, 1 } do
		local segs: { Segment } = {}
		local e = cross.entry
			* CFrame.new(0, 0, -half)
			* CFrame.Angles(0, s == 1 and -math.pi / 2 or math.pi / 2, 0)
			* CFrame.new(0, 0, -half)
		local g = build("filler", e, { route = s, len = SIDE_OUT })
		table.insert(segs, g)
		-- heading out sideways, the course direction is a turn toward the centre (-s)
		g = build("bend", g.exit, { route = s, turn = -s })
		table.insert(segs, g)
		local isHigh = s == highSide
		local runEnd, segsRun = buildRun(
			if isHigh then high else low,
			g.exit,
			run,
			s,
			if isHigh then "Gem" else "Juice"
		)
		for _, r in segsRun do
			table.insert(segs, r)
		end
		g = build("bend", runEnd, { route = s, turn = -s })
		table.insert(segs, g)
		-- a short straight in to where the plaza's curve starts (BEND_R out from the centre line)
		g = build("filler", g.exit, { route = s, len = half + SIDE_OUT - BEND_R })
		table.insert(segs, g)
		-- the plaza's curve onto the way ahead (its floor is the plaza's)
		g = build("bend", g.exit, { route = s, turn = s, virtual = true })
		table.insert(segs, g)
		sideSegs[s] = segs
	end
	local merge = build("merge", spineLast.exit)
	-- race distance on the side routes: from the side of the T square to the plaza's exit (the
	-- same race span as the spine), spread over their own physical length
	local from = cross.startDist + half
	local span = merge.startDist + merge.length - from
	for _, segs in sideSegs do
		local phys = 0
		for _, g in segs do
			phys += g.length
		end
		local rate = span / phys
		local at = from
		for _, g in segs do
			g.rate = rate
			g.startDist = at
			g.length *= rate
			g.model:SetAttribute("StartDist", at)
			g.model:SetAttribute("Rate", rate)
			at += g.length
		end
	end
	-- Final sweep: clear any scenery off both routes along the line actually run (one route's
	-- cliffs and banks could still stand on the other's, in its curves and over its ramps)
	local all = overlap(decorFolders())
	for _, r in { -1, 1 } do
		local d = from
		while d < merge.startDist + merge.length do
			local cf = PathService.pointAt(d, r)
			clearBox(cf * CFrame.new(0, 10, 0), Vector3.new(W + 6, 120, 8), all)
			d += 6
		end
	end
	sinceBranch = 0
	sinceTurn = 0
	print(
		string.format(
			"[JJ.Path] T-junction at %d m: high (%s, +%d) %s | low (-%d) %s | rate %.2f",
			math.floor(cross.startDist / Config.StudsPerMetre),
			highSide < 0 and "left" or "right",
			HIGH_RISE,
			high[3].kind,
			drop,
			easy,
			sideSegs[1][1].rate
		)
	)
end

function PathService.reset(seed: number, origin: CFrame?)
	if root then
		root:Destroy()
	end
	root = Instance.new("Folder")
	-- every course lives under workspace.Path (the runner's sensors look there); one per route
	local holder = workspace:FindFirstChild("Path")
	if not holder then
		holder = Instance.new("Folder")
		holder.Name = "Path"
		holder.Parent = workspace
	end
	root.Name = "Course" .. seed
	root.Parent = holder
	segments = {}
	rng = Random.new(seed)
	corridors = {}
	openers = table.clone(OPENERS)
	for i = #openers, 2, -1 do
		local k = rng:NextInteger(1, i)
		openers[i], openers[k] = openers[k], openers[i]
	end
	gates, nextGate, gateAt = {}, 1, {}
	quarter, sinceTurn, elevation, bottleId, builtDist = 0, 0, 0, 0, 0
	spineCount, sinceBranch, branchLimit = 0, 0, math.huge
	build("start", origin or CFrame.new(0, 0, 0))
	-- The start piece's gate is at z = 50; distance 0 is at the gate.
	builtDist -= 50
	segments[1].startDist = -50
	segments[1].model:SetAttribute("StartDist", -50)
end

function PathService.destroy()
	if root then
		root:Destroy()
	end
	segments = {}
end

function PathService.all(): { Segment }
	return segments
end

-- No crossroads block may reach past this race distance (set once the run's goal is rolled).
function PathService.setBranchLimit(dist: number)
	branchLimit = dist
end

-- Extraction gates for this floor: race distances in studs (set before the course is built).
function PathService.setGates(list: { number })
	gates, nextGate, gateAt = table.clone(list), 1, {}
end

-- Where each gate piece was built: { [gate number] = race distance of the pod's middle }.
function PathService.gatePositions(): { number }
	return gateAt
end

function PathService.ensureAhead(leaderDist: number)
	while builtDist < leaderDist + Config.GenerateAhead do
		local due = gates[nextGate]
		if due and builtDist >= due - 30 and spineCount > 3 then
			-- the next extraction gate (sides alternate, so you look for it on both walls)
			local k = nextGate
			nextGate += 1
			local seg = build("gate", spineLast.exit, {
				turn = if k % 2 == 1 then 1 else -1,
				gate = k,
				mult = GATE_MULT(k),
			})
			gateAt[k] = seg.startDist + (Segments.GATE.z0 + Segments.GATE.z1) / 2
			continue
		end
		local kind = pickKind()
		if kind == "branch" then
			buildBranch()
		else
			build(kind, spineLast.exit)
		end
	end
end

function PathService.trimBehind(dist: number)
	local i = 1
	while i <= #segments do
		local s = segments[i]
		if
			#segments > 2
			and s ~= spineLast
			and s.startDist + s.length < dist - Config.DeleteBehind
		then
			table.remove(segments, i)
			s.model:Destroy()
		else
			i += 1
		end
	end
end

-- The piece at race distance `dist` on `route` (the spine where that route has no piece).
local function segmentAt(dist: number, route: number?): Segment
	local r = route or 0
	if r ~= 0 then
		for i = #segments, 1, -1 do
			local s = segments[i]
			if s.route == r and s.startDist <= dist and dist < s.startDist + s.length then
				return s
			end
		end
	end
	for i = #segments, 1, -1 do
		local s = segments[i]
		if s.route == 0 and s.startDist <= dist then
			return s
		end
	end
	return segments[1]
end

-- Run-speed multiplier on piece `s`. A side route is longer than the centre, so without help its
-- runners fall behind the Guardian's pace line (it paces on race distance). On a side route you
-- run faster, enough that the route costs SIDE_RACE_SPEED of the centre's race speed: the centre
-- stays the quickest way (about 5%), a side route never gets you caught just for taking it.
local SIDE_RACE_SPEED = 0.95
function PathService.speedMul(s: Segment?): number
	if not s or s.route == 0 then
		return 1
	end
	return math.clamp(SIDE_RACE_SPEED / s.rate, 1, 1.35)
end

-- Physical studs into piece `s` at race distance `dist`.
function PathService.along(s: Segment, dist: number): number
	return (dist - s.startDist) / s.rate
end

-- CFrame on the path centreline at a race distance (on `route`), facing the run heading there.
function PathService.pointAt(dist: number, route: number?): CFrame
	local s = segmentAt(dist, route)
	if s.kind == "ghost" and (route or 0) == 0 then
		-- nobody runs the ghost: the Guardian (and anything else on the main course) takes the left route
		s = segmentAt(dist, -1)
	end
	local phys = s.length / s.rate
	local t = math.clamp((dist - s.startDist) / s.rate, 0, phys)
	if s.kind == "bend" then
		local d = s.model:GetAttribute("Turn") :: number
		local R = Segments.BEND_R
		local a = t / R
		local pos = s.entry * CFrame.new(d * R * (1 - math.cos(a)), 0, -R * math.sin(a))
		return CFrame.new(pos.Position) * s.entry.Rotation * CFrame.Angles(0, -d * a, 0)
	end
	if s.turn == 0 then
		local a = t / phys
		local pos = s.entry.Position:Lerp(s.exit.Position, a)
		return CFrame.lookAt(pos, pos + s.entry.LookVector)
	end
	local half = phys / 2
	if t <= half then
		return s.entry * CFrame.new(0, 0, -t)
	end
	local centre = s.entry * CFrame.new(0, 0, -half)
	local exitRot = s.exit.Rotation
	return CFrame.new(centre.Position) * exitRot * CFrame.new(0, 0, -(t - half))
end

-- Race distance for a world position, and the piece it is on (its .route says which route).
-- hintDist = the last known distance. Pieces near it on every route are tried: one you are
-- squarely over beats a loose match, then the one whose distance is nearest the hint.
function PathService.progress(pos: Vector3, hintDist: number): (number, Segment?)
	local best: Segment? = nil
	local bestD, bestScore = hintDist, math.huge
	for _, s in segments do
		if s.startDist > hintDist + 300 or s.startDist + s.length < hintDist - 60 then
			continue
		end
		local lp = s.entry:PointToObjectSpace(pos)
		-- (below: deep enough that a runner falling off still has a piece for the Fell check)
		if lp.Y < -90 or lp.Y > 45 then
			continue
		end
		local phys = s.length / s.rate
		local f = -lp.Z
		local along: number? = nil
		local square = false
		if s.kind == "ghost" then
			continue
		elseif s.kind == "bend" then
			local d = s.model:GetAttribute("Turn") :: number
			local R = Segments.BEND_R
			local u = R - d * lp.X -- distance from the centre toward the entry point
			local r = math.sqrt(u * u + f * f)
			local a = math.atan2(f, u)
			if a > -0.15 and a < math.pi / 2 + 0.15 and math.abs(r - R) < W / 2 + 10 then
				along = math.clamp(a, 0, math.pi / 2) * R
				square = math.abs(r - R) <= W / 2 + 1
			end
		elseif s.kind == "merge" then
			local hx = Segments.BEND_R + W / 2
			if f >= -W / 2 - 1 and f <= phys + 1 and math.abs(lp.X) < hx + 4 then
				along = math.clamp(f, 0, phys)
				square = math.abs(lp.X) <= W / 2 + 1
			end
		elseif s.turn == 0 then
			if f >= -1 and f <= phys + 1 and math.abs(lp.X) < W / 2 + 10 then
				along = math.clamp(f, 0, phys)
				square = math.abs(lp.X) <= W / 2 + 1
			end
		elseif f >= -1 and f <= phys + 2 and math.abs(lp.X) < W / 2 + 10 then
			local half = phys / 2
			along = math.clamp(f, 0, half) + math.clamp(lp.X * s.turn, 0, half)
			square = math.abs(lp.X) <= W / 2 + 1 and f <= phys + 1
		end
		if along then
			local d = s.startDist + along * s.rate
			local score = (square and 0 or 1000) + math.abs(d - hintDist)
			if score < bestScore then
				best, bestD, bestScore = s, d, score
			end
		end
	end
	return bestD, best
end

function PathService.floorY(seg: Segment): number
	return math.min(seg.entry.Y, seg.exit.Y)
end

PathService.segmentAt = segmentAt

-- Every built piece's Solid folder (floors, walls, blocks).
function PathService.solids(): { Instance }
	local t = {}
	for _, s in segments do
		table.insert(t, s.solid)
	end
	return t
end

function PathService.builtDist(): number
	return builtDist
end

function PathService.startCFrame(): CFrame
	return segments[1].entry * CFrame.new(0, 3, -40)
end

function PathService.bottle(id: number): BasePart?
	if not root then
		return nil
	end
	for _, s in segments do
		for _, c in s.model:GetChildren() do
			if c:IsA("BasePart") and c:GetAttribute("BottleId") == id then
				return c
			end
		end
	end
	return nil
end

return PathService
