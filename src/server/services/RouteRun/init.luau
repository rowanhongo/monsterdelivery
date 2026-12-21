--!strict
-- RouteRun  (server service)  GREYBOX (D28)
--
-- OWNS: A delivery, from choosing a house to the stork ride home.
--   1. Route Board (Floor 1): pick a house.  2. Drop hatch: "Shout: Sweet Town!" -- a stork
--   carries you out and lets go over the start of that house's course.  3. The run: the
--   Jungle Juice runner (client/runner) on a course built from the route seed
--   (server/runner/PathService, one per route, shared by everyone running it). The timer starts
--   on landing; falling off puts you back on the course a little behind.  4. The house door at
--   the end of the course: a medal from time used vs T, on a countdown (config/Medals, D78).
--   5. The stork lifts you home to your pod.  (docs/RUNNER_PORT.md)
--   Remotes: RunStarted(T) and RunFinished(result) to the runner.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Medals = require(ReplicatedStorage.Shared.config.Medals)
local TownConfig = require(ReplicatedStorage.Shared.config.JungleTown)
local Greybox = require(ReplicatedStorage.Shared.util.Greybox)
local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local TownIsland = require(ReplicatedStorage.Shared.content.islands.town) :: any
local WingPower = require(ReplicatedStorage.Shared.config.WingPower)
local WorldLayout = require(ReplicatedStorage.Shared.config.WorldLayout)

local Carry = require(script.Parent.Carry) :: any
local Data = require(script.Parent.Data) :: any
local Session = require(script.Parent.Session) :: any
local RouteZone = require(script.Parent.RouteZone) :: any
local Station = require(script.Parent.Station) :: any

local RunnerFolder = script.Parent.Parent.runner
local RunConfig = require(ReplicatedStorage.Shared.runner.Config)
local RunPalette = require(ReplicatedStorage.Shared.runner.Palette)

local log = Logger.new("RouteRun")

local BOARD_HOUSES = 3 -- greybox board lists the first three houses
-- what opening each stop costs in gems (stop 1 is free); the Route Board shows the same numbers
local DIZZY = 2

local RouteRun = {}

type Run = {
	Island: string,
	House: number,
	StartedAt: number,
	Dizzy: boolean,
	Key: string,
	Dist: number,
	Safe: CFrame?, -- the last spot the runner stood on the course (falls go back here)
	Bonus: number, -- seconds added by juice cans (D78), less BumpSeconds a bump
	Gems: number, -- gems picked up on the course
	Boxes: number, -- ? boxes carried (D81)
	Taken: { [number]: boolean },
	LastBump: number?, -- os.clock of the last bump that cost time
	LastClose: number?, -- and of the last near miss paid
}
local runs: { [Player]: Run } = {}
local boardPart: BasePart? = nil
local hatchPart: BasePart? = nil

function RouteRun.board(): BasePart?
	return boardPart
end

-- Unanchor a body the server moved and hand its physics straight back to its player. Anchoring
-- on the server takes ownership; left on Auto, the hand-back comes a beat late, and until then
-- the server corrects the runner's own movement: the snaps and hitches seen early in a run.
local function handBack(root: BasePart, player: Player)
	root.Anchored = false
	pcall(root.SetNetworkOwner, root, player)
end

local function rootOf(player: Player): BasePart?
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Moves an anchored root along points (each {pos, seconds}), facing the way it travels.
local function glide(root: BasePart, points: { { any } })
	root.Anchored = true
	for _, pt in points do
		local to: Vector3, t: number = pt[1], pt[2]
		local dir = to - root.Position
		local flat = Vector3.new(dir.X, 0, dir.Z)
		local look = if flat.Magnitude > 0.1 then flat.Unit else root.CFrame.LookVector
		local tw =
			TweenService:Create(root, TweenInfo.new(t, pt[3] or Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
				CFrame = CFrame.lookAt(to, to + look),
			})
		tw:Play()
		tw.Completed:Wait()
	end
end

-- Courses: one per route, built from the route seed (the same course every time), kept while
-- anyone is on it. Each is its own copy of the course builder, so routes can run side by side.
-- Course length: the house's route time T from the old island route (RouteZone, ~32-36 s),
-- run at the start speed, so a delivery takes as long as it did on the old map.
local FIRST_RUN_SCALE = 0.6
local function goalFor(island: string, house: number): number
	local route = RouteZone.route(island, house)
	-- the first stop is the shortest: a new player's first run must not drag
	local scale = if house == 1 then FIRST_RUN_SCALE else 1
	return (route and route.T or 34) * RunConfig.RunSpeedStart * scale
end
-- the time a course is meant to take (the clock's T)
local function courseT(course: any): number
	return course.Goal / RunConfig.RunSpeedStart * 1.05
end
local FLOOR_MIN = -24 -- the course's lowest floor (PathService LOW_FLOOR_MIN): below that is always a fall
-- Island 1 (jungle for now): all of its houses' courses, built once at server start, side by
-- side on one island east of the HQ. Water at the Jungle Juice level, an earth body under it.
local ISLAND_X, ISLAND_Z, COURSE_GAP = 6000, 0, 1800
local WATER_Y = -34.5

type Course = { Path: any, Goal: number, Refs: number, Slot: number, Seed: number, Ready: boolean }
local courses: { [string]: Course } = {}

local function islandNumber(island: string): number
	return if island == "town" then 1 else 2
end

local function buildDoor(course: Course, houseName: string)
	local path = course.Path
	local cf = path.pointAt(course.Goal)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = path.solids()
	local hit = workspace:Raycast(cf.Position + Vector3.new(0, 12, 0), Vector3.new(0, -40, 0), params)
	local y = hit and hit.Position.Y or cf.Position.Y
	local base = CFrame.new(cf.Position.X, y, cf.Position.Z) * cf.Rotation
	local W = RunConfig.PathWidth
	-- nothing standing in the doorway: clear obstacles a few studs either side of it
	local holder = workspace:FindFirstChild("Path") :: Instance
	local mine = holder and holder:FindFirstChild("Course" .. course.Seed)
	if mine == nil then
		return
	end
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = { mine }
	for _, q in workspace:GetPartBoundsInBox(base * CFrame.new(0, 8, 0), Vector3.new(W - 2, 14, 40), op) do
		if q.Position.Y - q.Size.Y / 2 > y - 0.6 and q.Position.Y + q.Size.Y / 2 > y + 0.5 then
			q:Destroy()
		end
	end
	-- greybox house front: two walls, a lintel with the house name, and the door itself
	local f = Greybox.folder(mine, "HouseDoor")
	for _, sx in { -1, 1 } do
		Greybox.part(
			f,
			"Wall",
			base * CFrame.new(sx * (W / 4 + 3), 9, -8),
			Vector3.new(W / 2 - 6, 18, 2),
			Palette.Core.CreamPaper
		)
	end
	Greybox.part(f, "Door", base * CFrame.new(0, 5, -8), Vector3.new(8, 10, 1), Palette.Core.StampRed, {
		CanCollide = false,
	})
	Greybox.sign(
		f,
		"HouseName",
		base * CFrame.new(0, 14, -6.8),
		Vector2.new(W - 4, 5),
		string.upper(houseName),
		Palette.Core.PostboxTeal,
		Palette.Core.CreamPaper
	)
	-- a wall a little past the door so nobody runs off the end of the course
	Greybox.part(f, "Stop", base * CFrame.new(0, 15, -14), Vector3.new(W + 24, 40, 2), Palette.Core.CreamPaper, {
		Transparency = 1,
	})
end

-- the town's routes, planned once per house at server start: PLAN_COUNT of them from the
-- shortest there is up to PLAN_LONGEST x the house's route time; a player never gets one of
-- their last PLAN_NO_REPEAT again
local PLAN_COUNT, PLAN_LONGEST, PLAN_NO_REPEAT = 20, 1.6, 5
-- a first-ever delivery: a short race at full speed
local FIRST_RUN_STUDS = 1500
local planned: { [number]: { any } } = {}
local recent: { [Player]: { [number]: { number } } } = {}
Players.PlayerRemoving:Connect(function(p)
	recent[p] = nil
end)

-- Keep a far-off spot loaded on this player's screen for `seconds` (an extra streaming focus,
-- research 2026-11-21): the island while you're kicked out to it, your pod while the stork
-- flies you home, so you arrive somewhere already built instead of watching it load in.
local function holdFocus(player: Player, at: Vector3, seconds: number)
	local anchor = Instance.new("Part")
	anchor.Name = "StreamFocus"
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = at
	anchor.Parent = workspace
	local ok = pcall(function()
		(player :: any):AddReplicationFocus(anchor)
	end)
	task.delay(seconds, function()
		if ok and player.Parent then
			pcall(function()
				(player :: any):RemoveReplicationFocus(anchor)
			end)
		end
		anchor:Destroy()
	end)
end

local function acquire(island: string, house: number, player: Player?): (string, Course)
	local seed = islandNumber(island) * 10000 + house * 10 + 1 -- route seed (spec), route 1
	local key = island .. ":" .. house
	local course
	local slot = house
	if workspace:FindFirstChild("JungleTown") then
		-- the jungle town is the course: a new random route for every run, to the house's door;
		-- some short, some long (up to round most of the island), so none can be memorised
		local rng = Random.new()
		seed = rng:NextInteger(1, 2 ^ 30)
		key = key .. ":" .. seed
		local TownCourse = require(RunnerFolder.TownCourse) :: any
		local list = planned[house]
		if list == nil then -- not planned yet (a drop right after server start)
			list = TownCourse.plan(house, goalFor(island, house) * PLAN_LONGEST, PLAN_COUNT)
			planned[house] = list
		end
		-- a random one of the house's routes, not one of the last few this player ran
		local mine = player and recent[player] or {}
		local seen = mine[house] or {}
		local pick
		repeat
			pick = rng:NextInteger(1, #list)
		until not table.find(seen, pick) or #seen >= #list
		-- a player's very first delivery is the shortest route there is: a quick first win
		-- (a long first run felt like a drag for kids, 2026-11-21)
		local route = list[pick]
		local data = player and Data.get(player)
		if data and data.Stats.Deliveries == 0 then
			-- cut to its last FIRST_RUN_STUDS: it is the tutorial run, with lessons first
			route = table.clone(TownCourse.trim(list[1], FIRST_RUN_STUDS))
			-- (it can turn: the tutorial's corners turn you by themselves, TownCourse)
			route.tutorial = true
		end
		table.insert(seen, pick)
		if #seen > PLAN_NO_REPEAT then
			table.remove(seen, 1)
		end
		mine[house] = seen
		if player then
			recent[player] = mine
		end
		local path = TownCourse.new(seed, house, 0, route)
		course = {
			Path = path,
			Goal = path.goal,
			Refs = 1,
			Slot = slot,
			Seed = seed,
			Ready = true,
			Tutorial = route.tutorial == true,
		}
		courses[key] = course
		log:info("town course", { key = key, studs = math.floor(path.goal) })
		return key, course
	end
	course = courses[key]
	if course then
		course.Refs += 1
		return key, course
	end
	local path = (require :: any)(RunnerFolder:Clone().PathService)
	local goal = goalFor(island, house)
	course = { Path = path, Goal = goal, Refs = 1, Slot = slot, Seed = seed, Ready = false }
	courses[key] = course
	task.spawn(function()
		local t0 = os.clock()
		-- each house has its own strip of the island, side by side, all heading north (-Z)
		path.reset(seed, CFrame.new(ISLAND_X + (house - 2) * COURSE_GAP, 0, ISLAND_Z))
		path.setBranchLimit(goal - 60)
		path.ensureAhead(goal)
		buildDoor(course, (TownIsland.Houses[house] or {}).Name or "House")
		course.Ready = true
		log:info("course built", { key = key, seed = seed, ms = math.floor((os.clock() - t0) * 1000) })
	end)
	return key, course
end

-- The island under the courses: a water sheet and an earth body, sized to what was built.
local function buildIsland()
	local holder = workspace:FindFirstChild("Path")
	if holder == nil then
		return
	end
	local lo, hi = Vector3.new(math.huge, 0, math.huge), Vector3.new(-math.huge, 0, -math.huge)
	for _, d in holder:GetDescendants() do
		if d:IsA("BasePart") then
			local p = d.Position
			lo = Vector3.new(math.min(lo.X, p.X), 0, math.min(lo.Z, p.Z))
			hi = Vector3.new(math.max(hi.X, p.X), 0, math.max(hi.Z, p.Z))
		end
	end
	if lo.X == math.huge then
		return
	end
	lo -= Vector3.new(120, 0, 120)
	hi += Vector3.new(120, 0, 120)
	local f = Greybox.folder(workspace, "JungleIsland")
	-- parts top out at 2048 studs a side, so the island is laid in tiles
	local TILE = 2000
	local x = lo.X
	while x < hi.X do
		local z = lo.Z
		local w = math.min(TILE, hi.X - x)
		while z < hi.Z do
			local d = math.min(TILE, hi.Z - z)
			local c = Vector3.new(x + w / 2, 0, z + d / 2)
			Greybox.part(f, "Water", CFrame.new(c.X, WATER_Y, c.Z), Vector3.new(w, 1, d), RunPalette.Water, {
				CanCollide = false,
				CanQuery = false,
				Material = Enum.Material.SmoothPlastic,
				Transparency = 0.15,
			})
			Greybox.part(f, "Earth", CFrame.new(c.X, WATER_Y - 46, c.Z), Vector3.new(w, 90, d), RunPalette.Cliff, {
				CanCollide = false,
				CanQuery = false,
			})
			z += d
		end
		x += w
	end
	log:info("island built", { size = tostring(hi - lo) })
end

local function release(key: string)
	local course = courses[key]
	if course == nil then
		return
	end
	course.Refs -= 1
	if course.Refs <= 0 then
		courses[key] = nil
		course.Path.destroy()
	end
end

-- A greybox stork (cream body, butter beak) welded above the runner's head, carrying them.
local function makeStork(root: BasePart, from: Vector3?): Folder
	local bird = Instance.new("Folder")
	bird.Name = "Stork"
	local body = Greybox.ball(
		bird,
		"Body",
		root.Position + Vector3.new(0, 7, 0),
		5,
		Palette.Core.CreamPaper,
		{ CanCollide = false }
	)
	local beak = Greybox.part(
		bird,
		"Beak",
		body.CFrame * CFrame.new(0, 0, -3.5),
		Vector3.new(1, 1, 3),
		Palette.Core.Butter,
		{ CanCollide = false }
	)
	local wings = Greybox.part(
		bird,
		"Wings",
		body.CFrame,
		Vector3.new(14, 0.6, 3),
		Palette.Core.CreamPaper,
		{ CanCollide = false }
	)
	for _, p in { beak, wings } do
		p.Anchored = false
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = body, p
		w.Parent = p
	end
	bird.Parent = workspace
	if from then
		-- swoops in from `from` and catches you (it is welded on once it's there)
		local to = body.CFrame
		body.Anchored = true
		body.CFrame = CFrame.lookAt(from, to.Position)
		local tw = TweenService:Create(body, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.lookAt(to.Position, to.Position + (to.Position - from) * Vector3.new(1, 0, 1)),
		})
		tw:Play()
		tw.Completed:Wait()
		body.CFrame = CFrame.new(root.Position + Vector3.new(0, 7, 0)) * body.CFrame.Rotation
	end
	body.Anchored = false
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = root, body
	w.Parent = body
	return bird
end

-- Fired out of the launch tube in one big arc, over to the island's start. The client draws the
-- aura, the cannon boom and the landing clip (LaunchFx); here only the body moves.
local KICK_SECONDS = 0.75 -- the leg's wind-up, swing and contact hold (client Launch), plus a little for ping
local function fly(root: BasePart, from: Vector3, to: Vector3, secs: number, onPeak: (() -> ())?)
	root.Anchored = true
	local peak = math.max(from.Y, to.Y) + 120
	local mid = Vector3.new((from.X + to.X) / 2, peak, (from.Z + to.Z) / 2)
	local t0 = os.clock()
	local last = from
	while true do
		local u = math.min(1, (os.clock() - t0) / secs)
		-- a curve through the peak: fast out of the tube, hanging at the top, diving in
		local a, b = from:Lerp(mid, u), mid:Lerp(to, u)
		local pos = a:Lerp(b, u)
		local dir = pos - last
		root.CFrame = if dir.Magnitude > 0.05
			then CFrame.lookAt(pos, pos + dir) * CFrame.Angles(-math.pi / 2, 0, 0) -- head first
			else CFrame.new(pos)
		last = pos
		if onPeak and u >= 0.5 then -- up through the clouds
			onPeak()
			onPeak = nil
		end
		if u >= 1 then
			break
		end
		task.wait()
	end
end

local building: { [Player]: boolean } = {}
local function drop(player: Player)
	local s = Session.get(player)
	local root = rootOf(player)
	if s == nil or root == nil or runs[player] or s.Carrying == nil or s.House == nil or hatchPart == nil then
		return
	end
	if (root.Position - hatchPart.Position).Magnitude > 9 or building[player] then
		return
	end
	building[player] = true -- the route search yields: no second drop meanwhile
	local key, course = acquire("town", s.House, player)
	building[player] = nil
	local run: Run = {
		Island = "town",
		House = s.House,
		StartedAt = math.huge,
		Dizzy = false,
		Key = key,
		Dist = -10,
		Bonus = 0,
		Gems = 0,
		Boxes = 0, -- ? boxes this delivery brings home (set when you deliver)
		Taken = {},
	}
	runs[player] = run
	player:SetAttribute("InRun", true)
	player:SetAttribute("Course", course.Seed)
	player:SetAttribute("State", "Landing")
	local hatch = hatchPart.Position
	-- charging up in the tube (the aura builds) while the course finishes building
	root.Anchored = true
	Net.fireAllClients("LaunchFx", player, "Charge")
	local waited = os.clock()
	while not course.Ready and os.clock() - waited < 20 do
		task.wait(0.1)
	end
	task.wait(math.max(0, 1.2 - (os.clock() - waited))) -- at least a short charge
	if runs[player] ~= run or not course.Ready then
		Net.fireAllClients("LaunchFx", player, "Stop")
		return
	end
	local start = course.Path.startCFrame()
	local land = start.Position
	holdFocus(player, land, 15)
	pcall(function()
		player:RequestStreamAroundAsync(land, 5)
	end)
	-- a giant boot swings down behind you and kicks you out (drawn on the clients)
	Net.fireAllClients("LaunchFx", player, "Kick", land)
	task.wait(KICK_SECONDS)
	if runs[player] ~= run then
		return
	end
	Net.fireAllClients("LaunchFx", player, "Fire")
	-- through the clouds you glow and come out a stork (clients draw it: StorkForm)
	fly(root, hatch, land, WorldLayout.Tutorial.DropSeconds, function()
		player:SetAttribute("StorkForm", true)
	end)
	if runs[player] ~= run then
		return
	end
	root.CFrame = start
	Net.fireAllClients("LaunchFx", player, "Land")
	task.wait(0.5) -- the landing clip plays out before the run starts
	root.AssemblyLinearVelocity = Vector3.zero
	handBack(root, player)
	run.StartedAt = os.clock()
	player:SetAttribute("RunSpeed", RunConfig.RunSpeedStart)
	player:SetAttribute("Distance", 0)
	player:SetAttribute("RunTutorial", course.Tutorial == true) -- the HUD keeps quiet over the lessons
	player:SetAttribute("RunGoal", math.floor(course.Goal / RunConfig.StudsPerMetre)) -- the run's progress bar
	player:SetAttribute("RunHeading", start.LookVector) -- the first street's way (not always north)
	player:SetAttribute("State", "Running")
	local T = courseT(course)
	-- the one item you equipped (Inventory) is used up now
	local Unboxer = require(script.Parent.Unboxer) :: any
	local used = Unboxer.useEquipped(player)
	player:SetAttribute("RunItem", used) -- the run's item, shown bottom right (client RunItem)
	if used == "JuiceCan" then
		run.Bonus += 5
		Net.fireClient("RunBonus", player, run.Bonus)
	elseif used == "Magnet" then
		player:SetAttribute("MagnetUntil", workspace:GetServerTimeNow() + T * 3)
	elseif used == "BumpShield" then
		player:SetAttribute("Shield", true)
	end
	Net.fireClient("RunStarted", player, T, s.House, T * Medals.StartRatio)
	log:info("drop", { player = player.UserId, house = s.House, course = key })
end

-- where the stork sets you down after a delivery: the attic's cuckoo balcony (its stork pad),
-- facing in toward the doors; else your pod
local function landing(player: Player): CFrame?
	local model = HqLayout.findModel()
	local balcony = model and model:FindFirstChild("Cuckoo_Balcony", true) :: BasePart?
	if balcony then
		local at = balcony.Position + Vector3.new(0, balcony.Size.Y / 2 + 3, 0)
		local inward = model:GetPivot().Position - at
		return CFrame.lookAt(at, at + Vector3.new(inward.X, 0, inward.Z))
	end
	local pod = Station.pod(player)
	return pod and pod.Spawn
end

local function stork(player: Player)
	local root = rootOf(player)
	local spot = landing(player)
	if root == nil or spot == nil then
		return
	end
	local bird = makeStork(root)
	local home = spot.Position
	task.spawn(function() -- the pod streams in while the stork flies you there
		pcall(player.RequestStreamAroundAsync, player, home, 5)
	end)
	local up = Vector3.new(root.Position.X, home.Y + 60, root.Position.Z)
	local secs = WorldLayout.Tutorial.StorkSeconds
	glide(root, { { up, secs * 0.5 } })
	player:SetAttribute("StorkForm", nil) -- up through the clouds: yourself again
	glide(root, {
		{ home + Vector3.new(0, 20, 0), secs * 0.4 },
		{ home, secs * 0.1 },
	})
	bird:Destroy()
	handBack(root, player)
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = spot
end

-- On / off the skateboard during a run, for players who own one (the "Vehicle" attribute):
-- the board is welded under the feet; the runner goes faster and stands on it (client Runner).
local function setSkate(player: Player, on: boolean)
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	local old = c and c:FindFirstChild("RunBoard")
	if old then
		old:Destroy()
	end
	player:SetAttribute("Skating", nil)
	local folder = game:GetService("ServerStorage"):FindFirstChild("Vehicles")
	local template = folder and folder:FindFirstChild(tostring(player:GetAttribute("Vehicle"))) :: BasePart?
	if not on or root == nil or template == nil then
		return
	end
	local b = template:Clone()
	b.Name = "RunBoard"
	b.Anchored = false
	b.CanCollide = false
	b.CanQuery = false
	b.CanTouch = false
	b.Massless = true
	-- the deck's top at the feet: half the root plus the hip height (R6: hip 0, legs 2). The
	-- runner's client then lifts the hip by the board's height (Runner SKATE_LIFT), so the board clears the street.
	local hum = (c :: Model):FindFirstChildOfClass("Humanoid")
	local hip = if hum and hum.RigType == Enum.HumanoidRigType.R15 then hum.HipHeight else 2
	local feet = -(root.Size.Y / 2 + hip)
	b.CFrame = root.CFrame * CFrame.new(0, feet - b.Size.Y / 2, 0)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = root, b
	w.Parent = b
	b.Parent = c
	player:SetAttribute("Skating", true)
end

-- Reached the house door at the end of the course.
local function deliver(player: Player)
	local run = runs[player]
	local s = Session.get(player)
	local course = run and courses[run.Key]
	if run == nil or s == nil or s.Carrying == nil or course == nil or run.StartedAt == math.huge then
		return
	end
	local T = courseT(course)
	local elapsed = os.clock() - run.StartedAt
	-- the clock counts down from T x StartRatio; juice cans add time (D78)
	local used = elapsed - run.Bonus
	local left = T * Medals.StartRatio - used
	local grade = Medals.Late
	if left > 0 then
		for _, m in Medals.Order do
			if m.MaxRatio == nil or used <= T * m.MaxRatio then
				grade = m
				break
			end
		end
	end
	local goldBy = used - T * (Medals.Order[1].MaxRatio :: number)
	local soClose = if grade ~= Medals.Order[1]
			and goldBy > 0
			and goldBy <= Medals.SoClose
		then math.ceil(goldBy * 10) / 10
		else nil
	local baby = s.Carrying
	-- each rebirth adds to what a delivery pays (config/Rebirths TipsBonusPerRebirth)
	local Rebirth = require(script.Parent.Rebirth) :: any
	local tips = math.floor((baby.Tips + grade.Bonus + run.Gems * Medals.GemPickup) * Rebirth.bonus(player) + 0.5)
	s.Carrying = nil
	Session.addTips(player, tips)
	runs[player] = nil
	player:SetAttribute("MagnetUntil", nil)
	player:SetAttribute("Shield", nil)
	player:SetAttribute("RunItem", nil)
	setSkate(player, false)
	local podSpot = landing(player)
	if podSpot then -- home starts loading now, while you celebrate at the door
		holdFocus(player, podSpot.Position, 25)
	end
	local root = rootOf(player)
	local door = course.Path.door
	if root and door then
		-- the end of the route: the runner's client walks you up to the house's door (a server
		-- MoveTo is cancelled by the player's own controls); wait for it, at most 4 s
		local to = Vector3.new(door.X, root.Position.Y, door.Z)
		player:SetAttribute("DoorAt", to)
		player:SetAttribute("State", "Delivered")
		local t0 = os.clock()
		while
			os.clock() - t0 < 4
			and root.Parent
			and (Vector3.new(root.Position.X, to.Y, root.Position.Z) - to).Magnitude > 4
		do
			task.wait(0.1)
		end
		player:SetAttribute("DoorAt", nil)
	else
		player:SetAttribute("State", "Delivered")
	end
	if root then
		root.AssemblyLinearVelocity = Vector3.zero
		root.Anchored = true
		Net.fireAllClients("Confetti", root.Position + Vector3.new(0, 4, 0))
	end
	-- the sack stays on the stork all the way to the door (it vanished at the start of the walk
	-- up, 2026-11-22), and goes as the confetti pops
	Carry.drop(player)
	-- the delivery count, and ? boxes for your Unboxer: awarded here at the end, one per box
	-- slot (slots grow with rebirths), not picked up on the street (2026-11-22)
	local data = Data.get(player)
	run.Boxes = if data then math.max(1, data.BoxSlots) else 1
	if run.Boxes > 0 then
		local Unboxer = require(script.Parent.Unboxer) :: any
		Unboxer.addBoxes(player, run.Island or "town", run.Boxes)
	end
	if data then
		data.Stats.Deliveries += 1
		local house = run.House or 1
		if house > data.StopsDone then
			data.StopsDone = house
			player:SetAttribute("StopsDone", house)
		end
		player:SetAttribute("Deliveries", data.Stats.Deliveries)
	end
	Net.fireClient("RunFinished", player, {
		Boxes = run.Boxes,
		Medal = grade.Id,
		Line = grade.Line,
		SoClose = soClose,
		Gems = run.Gems * Medals.GemPickup,
		Base = baby.Tips, -- the order's gems (what the card said, less for fewer build stars)
		Bonus = grade.Bonus,
		Tips = tips,
		Baby = baby.Name,
		Seconds = math.floor(elapsed * 10) / 10,
		T = math.floor(T * 10) / 10,
		House = (TownIsland.Houses[run.House] or {}).Name,
	})
	log:info("delivered", { player = player.UserId, grade = grade.Id, tips = tips, seconds = elapsed })
	if baby.OnDelivered then
		baby.OnDelivered(player)
	end
	if baby.Xp then -- an order from the board: XP and stars (required here: Orders needs Workshop)
		local Orders = require(script.Parent.Orders) :: any
		Orders.delivered(player, baby.Xp)
	end
	task.wait(2.2)
	stork(player)
	release(run.Key)
	player:SetAttribute("InRun", nil)
	player:SetAttribute("Course", nil)
	player:SetAttribute("State", nil)
	s.House = nil
	player:SetAttribute("Stop", nil)
end

-- Fell off the course: stars round your head, then back on the course a little behind.
local function hit(player: Player)
	local run = runs[player]
	local root = rootOf(player)
	local course = run and courses[run.Key]
	if run == nil or root == nil or course == nil or run.Dizzy or run.StartedAt == math.huge then
		return
	end
	run.Dizzy = true
	Net.fireAllClients("Dizzy", player, DIZZY)
	player:SetAttribute("State", "Landing") -- the runner lets go of the character
	root.AssemblyLinearVelocity = Vector3.zero
	root.Anchored = true
	task.wait(DIZZY)
	if runs[player] == run then
		local back = course.Path.respawnBack
		if back then
			-- a run-up before what you fell in (the last spot stood on is the pit's very edge)
			run.Dist = math.max(0, run.Dist - back)
			root.CFrame = course.Path.pointAt(run.Dist) + Vector3.new(0, 3, 0)
		else
			root.CFrame = (run.Safe or course.Path.startCFrame()) + Vector3.new(0, 3, 0)
		end
		handBack(root, player)
		player:SetAttribute("RunHeading", root.CFrame.LookVector) -- back on the street, facing along it
		player:SetAttribute("State", "Running")
	end
	run.Dizzy = false
end

-- Each tick: how far along the course the runner is, the door, and falls.
local function track(player: Player, run: Run)
	local root = rootOf(player)
	local course = courses[run.Key]
	if root == nil or course == nil or root.Anchored or run.Dizzy or run.StartedAt == math.huge then
		return
	end
	local dist, seg = course.Path.progress(root.Position, run.Dist)
	run.Dist = dist
	-- standing on the course: remember the spot (and facing) for a fall
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = course.Path.solids()
	if workspace:Raycast(root.Position, Vector3.new(0, -6, 0), params) then
		run.Safe = root.CFrame
	end
	player:SetAttribute("Distance", math.floor(dist / RunConfig.StudsPerMetre))
	if dist >= course.Goal - (course.Path.goalSlack or 8) then
		run.Dizzy = true -- (busy) no second delivery while this one runs
		deliver(player)
	elseif
		root.Position.Y < FLOOR_MIN - RunConfig.FallDepth
		or (seg and root.Position.Y < course.Path.floorY(seg) - (course.Path.fallDepth or RunConfig.FallDepth))
	then
		hit(player)
	end
end

local function buildHq(model: Model)
	local pivot = model:GetPivot()
	local f = Greybox.folder(model, "Delivery")
	local Z = 201.4
	-- Route Board: a hologram table by the west wall of Floor 1, one pad per house
	local boardCf = CFrame.lookAt(HqLayout.world(pivot, -38, 8, Z + 3), HqLayout.world(pivot, 0, 8, Z + 3))
	Greybox.part(f, "Table", boardCf * CFrame.new(0, -1.5, 0), Vector3.new(16, 3, 6), Palette.Core.InkPlum)
	boardPart = Greybox.sign(
		f,
		"RouteBoard",
		boardCf * CFrame.new(0, 6, 1.5),
		Vector2.new(16, 4),
		"ROUTE BOARD",
		Palette.Core.PostboxTeal,
		Palette.Core.CreamPaper
	)
	-- the house is picked on the board's map (client RouteBoard -> PickStop), not on pads
	-- the Drop hatch: stand on it and shout where you're going
	hatchPart = Greybox.part(
		f,
		"DropShout",
		CFrame.new(HqLayout.world(pivot, 0, -29, Z + 3)),
		Vector3.new(4, 4, 4),
		Palette.Core.StampRed,
		{
			Transparency = 1,
			CanCollide = false,
		}
	)
	-- the hatch stays shut under your feet; the Drop carries you through it
	Greybox.disc(f, "HatchLid", HqLayout.world(pivot, 0, -29, Z - 0.2), 13, 0.4, Palette.Core.TealPressed)
	local pr = Greybox.prompt(hatchPart :: BasePart, "LAUNCH!", "")
	pr.Triggered:Connect(function(player)
		task.spawn(drop, player)
	end)
end

-- Studio test hook: player:SetAttribute("DevDrop", house) carries a test baby (if you have
-- none) through the hatch to that house's course, as if you had used the Route Board and hatch.
local function devHooks()
	if not game:GetService("RunService"):IsStudio() then
		return
	end
	local function watch(player: Player)
		-- DevWarp = studs before the door: moves your run there (the client must move the
		-- character too: it owns it). The test reads DevWarpTo for where.
		player:GetAttributeChangedSignal("DevWarp"):Connect(function()
			local before = player:GetAttribute("DevWarp")
			local run = runs[player]
			local course = run and courses[run.Key]
			if type(before) ~= "number" or run == nil or course == nil then
				return
			end
			player:SetAttribute("DevWarp", nil)
			run.Dist = course.Goal - before
			local cf = course.Path.pointAt(run.Dist) + Vector3.new(0, 4, 0)
			run.Safe = cf
			player:SetAttribute("DevWarpTo", cf)
		end)
		player:GetAttributeChangedSignal("DevDrop"):Connect(function()
			local house = player:GetAttribute("DevDrop")
			local s = Session.get(player)
			local root = rootOf(player)
			if type(house) ~= "number" or s == nil or root == nil or hatchPart == nil then
				return
			end
			player:SetAttribute("DevDrop", nil)
			s.Carrying = s.Carrying or { Name = "Test baby", Tips = 10 }
			s.House = house
			root.CFrame = hatchPart.CFrame
			task.spawn(drop, player)
		end)
	end
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerAdded:Connect(watch)
end

function RouteRun.init()
	devHooks()
	local function endRun(p: Player)
		local run = runs[p]
		runs[p] = nil
		p:SetAttribute("StorkForm", nil)
		p:SetAttribute("MagnetUntil", nil)
		p:SetAttribute("Shield", nil)
		p:SetAttribute("RunItem", nil)
		if run then
			release(run.Key)
		end
	end
	Players.PlayerRemoving:Connect(endRun)
	Net.listen("Skate", function(p: Player)
		local run = runs[p]
		if run and p:GetAttribute("State") == "Running" and p:GetAttribute("Vehicle") then
			setSkate(p, not p:GetAttribute("Skating"))
		end
	end)
	-- the stop picked on the Route Board's map: which house this delivery goes to
	-- stops are opened in order with Wing Power (never spent) AND gems (config/WingPower): "StopsUnlocked"
	-- (saved) is how many are open
	Data.onLoaded(function(p, data)
		p:SetAttribute("StopsUnlocked", data.StopsUnlocked)
		p:SetAttribute("StopsDone", data.StopsDone)
	end)
	Net.listen("BuyStop", function(p, stop)
		local data = Data.get(p)
		local sess = Session.get(p)
		if data == nil or sess == nil or type(stop) ~= "number" then
			return
		end
		local need, cost = WingPower.Need[stop], WingPower.Gems[stop]
		-- a stop opens only once the one before it has been delivered to
		if
			stop ~= data.StopsUnlocked + 1
			or data.StopsDone < stop - 1
			or stop > BOARD_HOUSES
			or need == nil
			or (data.WingPower or 0) < need
			or sess.Tips < cost
		then
			return
		end
		Session.addTips(p, -cost)
		data.StopsUnlocked = stop
		p:SetAttribute("StopsUnlocked", stop)
		log:info("stop opened", { player = p.UserId, stop = stop, need = need })
	end)
	Net.listen("PickStop", function(p, stop)
		local sess = Session.get(p)
		local data = Data.get(p)
		local open = if data then data.StopsUnlocked else 1
		if type(stop) == "number" and stop % 1 == 0 and stop >= 1 and stop <= math.min(open, BOARD_HOUSES) and sess then
			if sess.Carrying and runs[p] == nil then
				sess.House = stop
				p:SetAttribute("Stop", stop)
			end
		end
	end)
	-- a pickup on the course (the client sees it; checked here: in a run, near it, once)
	Net.listen("RunPickup", function(p: Player, id: any)
		local run = runs[p]
		local root = rootOf(p)
		if run == nil or root == nil or run.StartedAt == math.huge or type(id) ~= "number" then
			return
		end
		if run.Taken[id] then
			return
		end
		local part
		for _, b in CollectionService:GetTagged("Bottle") do
			if b:GetAttribute("BottleId") == id then
				part = b
				break
			end
		end
		if part == nil or (part.Position - root.Position).Magnitude > 80 then
			return
		end
		run.Taken[id] = true
		if part:GetAttribute("Kind") == "Gem" then
			run.Gems += 1
		else
			run.Bonus += Medals.TimePickup
			Net.fireClient("RunBonus", p, run.Bonus)
		end
	end)
	-- a bump (the runner's client sees it): the clock loses BumpSeconds, the baby wakes sooner.
	-- At most one every 0.5 s (one obstacle can touch twice).
	Net.listen("RunBump", function(p: Player)
		local run = runs[p]
		if run == nil or run.StartedAt == math.huge or os.clock() - (run.LastBump or 0) < 0.5 then
			return
		end
		run.LastBump = os.clock()
		run.Bonus -= RunConfig.BumpSeconds
		Net.fireClient("RunBonus", p, run.Bonus)
	end)
	-- a close dodge ("CLOSE!"): NearMissGems, paid with the run's gems. Limited to one every
	-- 0.6 s (rows are ~0.75 s apart at full speed), so a cheat can't pile them up.
	Net.listen("NearMiss", function(p: Player)
		local run = runs[p]
		if run == nil or run.StartedAt == math.huge or os.clock() - (run.LastClose or 0) < 0.6 then
			return
		end
		run.LastClose = os.clock()
		run.Gems += RunConfig.NearMissGems / Medals.GemPickup
	end)
	-- a new character (reset, died) starts outside any run
	local function watchSpawns(p: Player)
		p.CharacterAdded:Connect(function()
			if runs[p] then
				endRun(p)
				p:SetAttribute("InRun", nil)
				p:SetAttribute("Skating", nil)
				p:SetAttribute("StorkForm", nil)
				p:SetAttribute("Course", nil)
				p:SetAttribute("State", nil)
			end
		end)
	end
	for _, p in Players:GetPlayers() do
		watchSpawns(p)
	end
	Players.PlayerAdded:Connect(watchSpawns)
end

function RouteRun.start()
	local model = HqLayout.findModel() or workspace:WaitForChild(HqLayout.MODEL_NAME, 30) :: Model?
	if model == nil then
		return
	end
	buildHq(model)
	-- island 1's courses, built once and kept (the extra reference is never released)
	task.spawn(function()
		if workspace:FindFirstChild("JungleTown") then
			-- town courses are built per run; plan each house's routes now
			local TownCourse = require(RunnerFolder.TownCourse) :: any
			for h in TownIsland.Houses do
				if planned[h] == nil and require(ReplicatedStorage.Shared.config.JungleTown).Houses[h] then
					planned[h] = TownCourse.plan(h, goalFor("town", h) * PLAN_LONGEST, PLAN_COUNT)
				end
			end
			return
		end
		local list = {}
		for h = 1, BOARD_HOUSES do
			local _, c = acquire("town", h)
			table.insert(list, c)
		end
		for _, c in list do
			while not c.Ready do
				task.wait(0.2)
			end
		end
		if not workspace:FindFirstChild("JungleTown") then
			buildIsland() -- the floating courses' sea (the town has its own ground)
		end
	end)
	-- every runner: progress along their course, the door, and falls
	task.spawn(function()
		while true do
			task.wait(0.1)
			for player, run in runs do
				task.spawn(track, player, run)
			end
		end
	end)
end

return RouteRun
