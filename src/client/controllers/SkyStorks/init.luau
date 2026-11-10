--!strict
-- SkyStorks  (client controller)
--
-- OWNS: The base storks that fly round the Aviary (D42). A few circle the HQ at a distance,
--   at heights spread from Floor 1 to above the roof, so some are in view from every floor.
--   Every 2 to 6 minutes one of them visits: it lands on the roof deck, walks into the tube,
--   rides down to a random floor, wanders a little, rides back up, walks out and flies off
--   to rejoin the circle. It rides the tube as a player does: it stops at the doorway,
--   drifts into the shaft, shoots up or down, and drifts out at the other floor's doorway. Client-side ambience: each player sees their own flock.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local StorkRig = require(ReplicatedStorage.Shared.util.StorkRig)

local COUNT = 7
local RADIUS = { 135, 175 } -- studs from the tube, well outside the pod ring
local HEIGHT = { 190, 310 } -- Blender z band: Floor 1 (200) to above the roof (278)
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

function SkyStorks.start()
	local model = HqLayout.findModel() or workspace:WaitForChild(HqLayout.MODEL_NAME, 30) :: Model?
	if model == nil then
		return
	end
	pivot = model:GetPivot()
	for i = 1, COUNT do
		local f: Flyer = {
			Rig = StorkRig.new("StorkBase"),
			Angle = (i - 1) / COUNT * math.pi * 2,
			Radius = rng:NextNumber(RADIUS[1], RADIUS[2]),
			Z = HEIGHT[1] + (i - 0.5) / COUNT * (HEIGHT[2] - HEIGHT[1]),
			Dir = if i % 2 == 0 then 1 else -1,
			Busy = false,
		}
		f.Rig:play("Fly")
		table.insert(flyers, f)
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
			if not f.Busy then
				visit(f)
			end
		end
	end)
end

return SkyStorks
