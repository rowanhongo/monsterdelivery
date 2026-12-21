--!strict
-- SkyStorks  (client controller)
--
-- OWNS: The base storks that fly round the Aviary (D42, D47). Rings of them circle the HQ:
--   the main ring from Floor 1 to above the roof, a few below the HQ, and a pair high up
--   near the portal. A few more cross the sky in straight lines at different heights, right
--   under the portal, so looking up there is always one passing across it.
--   Every 2 to 6 minutes one of them visits: it lands on the roof deck, walks into the tube,
--   rides down to a random floor, wanders a little, rides back up, walks out and flies off
--   to rejoin the circle. It rides the tube as a player does: it stops at the doorway,
--   drifts into the shaft, shoots up or down, and drifts out at the other floor's doorway. Client-side ambience: each player sees their own flock.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local StorkRig = require(ReplicatedStorage.Shared.util.StorkRig)

-- Circling rings: how many, how far from the tube (studs) and their Blender z band. Only the
-- main ring's storks drop in on the HQ.
local RINGS = {
	-- this ring is over the pods (77-186 studs out, tops at z ~241): it flies just above them,
	-- never through a pod (2026-11-21)
	{ Count = 7, Radius = { 135, 175 }, Height = { 258, 330 }, Visits = true },
	{ Count = 3, Radius = { 120, 190 }, Height = { 110, 165 }, Visits = false }, -- below the HQ
	{ Count = 2, Radius = { 55, 95 }, Height = { 410, 450 }, Visits = false }, -- near the portal
	-- the far sky (D75), so no stretch of it is empty: a middle ring and a distant one
	{ Count = 6, Radius = { 280, 420 }, Height = { 150, 420 }, Visits = false },
	-- D77: just past the pods at eye level, so looking out from your base there are storks
	{ Count = 8, Radius = { 230, 360 }, Height = { 215, 285 }, Visits = false },
	{ Count = 7, Radius = { 520, 800 }, Height = { 120, 520 }, Visits = false },
}
-- Storks crossing the sky in straight lines over the HQ, under the portal (z 480).
local CROSSERS = { 360, 405, 445 } -- one per Blender z
local CROSS_REACH = 650 -- studs from the tube where a crossing starts and ends
local CROSS_SPEED = 26
local FLY_SPEED = 20 -- studs per second
local WALK_SPEED = 5
local TUBE_SPEED = 45 -- up and down the shaft, as fast as a player rides it
local SETTLE = 0.35 -- seconds to drift between the doorway and the shaft, as a player does
local VISIT_EVERY = { 120, 360 } -- seconds, varied
local ROOF = #HqLayout.FLOORS

local SkyStorks = {}

type Flyer = {
	Rig: StorkRig.Rig,
	Angle: number,
	Radius: number,
	Z: number,
	Dir: number,
	Busy: boolean,
	Visits: boolean,
}

local pivot: CFrame
local flyers: { Flyer } = {}
local rng = Random.new()

local function circlePoint(f: Flyer, t: number): Vector3
	local bob = math.sin(t * 0.7 + f.Radius) * 4
	return HqLayout.world(
		pivot,
		math.cos(f.Angle) * f.Radius,
		math.sin(f.Angle) * f.Radius,
		f.Z + bob
	)
end

-- Move a rig in a straight line at `speed`, facing its way (level) unless `face` is given.
local function travel(
	rig: StorkRig.Rig,
	from: Vector3,
	to: Vector3,
	speed: number,
	clip: string,
	face: Vector3?
)
	rig:play(clip)
	local dist = (to - from).Magnitude
	local flat = (to - from) * Vector3.new(1, 0, 1)
	local look = if face
		then face
		else (if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1))
	local t = 0
	while dist > 0 and t < dist / speed do
		t += RunService.RenderStepped:Wait()
		local p = from:Lerp(to, math.min(1, t * speed / dist))
		rig:moveTo(CFrame.lookAt(p, p + look))
	end
	rig:moveTo(CFrame.lookAt(to, to + look))
end

local function onFloor(floor: number, x: number, y: number): Vector3
	return HqLayout.onFloor(pivot, floor, Vector2.new(x, y))
end

-- Land on the roof, ride the tube down to a random floor, wander, and go back out.
local function visit(f: Flyer)
	f.Busy = true
	local rig = f.Rig
	local start = rig.Model:GetPivot().Position
	local landing = onFloor(ROOF, HqLayout.ROOF_LANDING.X, HqLayout.ROOF_LANDING.Y)
	local outside = onFloor(ROOF, 0, -70) + Vector3.new(0, 14, 0) -- approach from the front
	local door = onFloor(ROOF, 0, -(HqLayout.TUBE_RADIUS + 5)) -- where a player stands to ride
	local centre = onFloor(ROOF, 0, 0)
	travel(rig, start, outside, FLY_SPEED, "Fly")
	travel(rig, outside, landing, FLY_SPEED * 0.6, "Fly")
	rig:play("Idle")
	task.wait(1.5)
	travel(rig, landing, door, WALK_SPEED, "Walk")
	local floor = rng:NextInteger(1, ROOF - 1)
	local fDoor = onFloor(floor, 0, -(HqLayout.TUBE_RADIUS + 5))
	local outward = (door - centre).Unit
	-- ride the tube like a player: wait at the door, drift in, drop, drift out
	local function ride(fromDoor: Vector3, toDoor: Vector3)
		-- facing the tube while it waits and drifts in; turned to the doorway once inside
		rig:moveTo(CFrame.lookAt(fromDoor, fromDoor - outward))
		rig:play("Idle")
		task.wait(1)
		local a = Vector3.new(centre.X, fromDoor.Y, centre.Z)
		local b = Vector3.new(centre.X, toDoor.Y, centre.Z)
		travel(rig, fromDoor, a, (a - fromDoor).Magnitude / SETTLE, "Idle", -outward)
		travel(rig, a, b, TUBE_SPEED, "Idle", outward)
		travel(rig, b, toDoor, (toDoor - b).Magnitude / SETTLE, "Idle", outward)
	end
	ride(door, fDoor)
	-- wander out in front of the tube and back
	local last = fDoor
	for _ = 1, 2 do
		local spot = onFloor(floor, rng:NextNumber(-14, 14), rng:NextNumber(-26, -18))
		travel(rig, last, spot, WALK_SPEED, "Walk")
		rig:play("Idle")
		task.wait(rng:NextNumber(2, 4))
		last = spot
	end
	travel(rig, last, fDoor, WALK_SPEED, "Walk")
	-- back up and away
	ride(fDoor, door)
	travel(rig, door, landing, WALK_SPEED, "Walk")
	rig:play("Idle")
	task.wait(1)
	travel(rig, landing, outside, FLY_SPEED * 0.6, "Fly")
	travel(rig, outside, circlePoint(f, os.clock()), FLY_SPEED, "Fly")
	f.Busy = false
end

-- One stork crossing the sky over and over: each pass on a new heading through a point near
-- the tube, at Blender height `z`, then out of sight and round again.
local function cross(z: number, delay: number)
	local rig = StorkRig.new("StorkBase")
	rig:moveTo(CFrame.new(0, -10000, 0))
	task.wait(delay)
	while rig.Model.Parent do
		local heading = rng:NextNumber(0, math.pi * 2)
		local dir = Vector2.new(math.cos(heading), math.sin(heading))
		local side = Vector2.new(-dir.Y, dir.X) * rng:NextNumber(-40, 40)
		local a = (side - dir * CROSS_REACH)
		local b = (side + dir * CROSS_REACH)
		local from = HqLayout.world(pivot, a.X, a.Y, z)
		local to = HqLayout.world(pivot, b.X, b.Y, z + rng:NextNumber(-15, 15))
		travel(rig, from, to, CROSS_SPEED, "Fly")
		task.wait(rng:NextNumber(2, 8))
	end
end

function SkyStorks.start()
	local model = HqLayout.findModel() or workspace:WaitForChild(HqLayout.MODEL_NAME, 30) :: Model?
	if model == nil then
		return
	end
	pivot = model:GetPivot()
	for _, ring in RINGS do
		local start = rng:NextNumber(0, math.pi * 2)
		for i = 1, ring.Count do
			local f: Flyer = {
				Rig = StorkRig.new("StorkBase"),
				Angle = start + (i - 1) / ring.Count * math.pi * 2,
				Radius = rng:NextNumber(ring.Radius[1], ring.Radius[2]),
				Z = ring.Height[1] + (i - 0.5) / ring.Count * (ring.Height[2] - ring.Height[1]),
				Dir = if i % 2 == 0 then 1 else -1,
				Busy = false,
				Visits = ring.Visits,
			}
			f.Rig:play("Fly")
			table.insert(flyers, f)
		end
	end
	for i, z in CROSSERS do
		task.spawn(cross, z, (i - 1) * 9)
	end
	RunService.RenderStepped:Connect(function(dt)
		local t = os.clock()
		for _, f in flyers do
			if not f.Busy then
				f.Angle += f.Dir * FLY_SPEED / f.Radius * dt
				local p = circlePoint(f, t)
				f.Angle += f.Dir * 0.02
				local ahead = circlePoint(f, t)
				f.Angle -= f.Dir * 0.02
				f.Rig:play("Fly")
				f.Rig:moveTo(CFrame.lookAt(p, Vector3.new(ahead.X, p.Y, ahead.Z)))
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(rng:NextNumber(VISIT_EVERY[1], VISIT_EVERY[2]))
			local f = flyers[rng:NextInteger(1, #flyers)]
			if f.Visits and not f.Busy then
				visit(f)
			end
		end
	end)
end

return SkyStorks
