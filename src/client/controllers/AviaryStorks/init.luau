--!strict
-- AviaryStorks  (client controller)  GREYBOX (D73)
--
-- OWNS: The busy aviary: COUNT worker storks (StorkRig "StorkBase", drawn on each client)
--   walking about the Cloud Post HQ's floors. Each one loops through little errands:
--     * stroll to a spot on its floor and stand a moment;
--     * walk up to the Boss's desk (Floor 2) and "talk" to him for a few seconds;
--     * take the tube to another floor (walk into the tube door, vanish, step out upstairs).
--   Walkable spots are found once at start by raycasting each floor in rings round the tube,
--   so they follow the real model. Purely visual: no collisions, nothing on the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local StorkRig = require(ReplicatedStorage.Shared.util.StorkRig)

local COUNT = 7
local WALK = 9 -- studs/s
local TUBE_SECONDS = 2.5 -- inside the tube between floors
local TALK_SECONDS = 4

local AviaryStorks = {}

type Worker = {
	Rig: StorkRig.Rig,
	Floor: number,
	At: Vector3,
	Face: Vector3,
	Path: { Vector3 },
	Wait: number,
	Next: () -> (),
}

local rng = Random.new()
local spots: { [number]: { Vector3 } } = {}
local doors: { [number]: Vector3 } = {}
local centres: { [number]: Vector3 } = {} -- the tube's middle on each floor
local bossFront: Vector3? = nil
local workers: { Worker } = {}

local function findSpots(model: Model)
	local pivot = model:GetPivot()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { model }
	for f, floor in HqLayout.FLOORS do
		local list = {}
		local feetY = HqLayout.onFloor(pivot, f, Vector2.zero).Y
		for ring = 18, 46, 7 do
			for k = 0, 11 do
				local a = k / 12 * math.pi * 2
				local p =
					HqLayout.world(pivot, math.cos(a) * ring, math.sin(a) * ring, (floor :: any).Z)
				local hit = workspace:Raycast(
					Vector3.new(p.X, feetY + 4, p.Z),
					Vector3.new(0, -8, 0),
					params
				)
				if hit and math.abs(hit.Position.Y - feetY) < 1.5 then
					-- room overhead, so it is a floor and not under a counter
					local up = workspace:Raycast(
						hit.Position + Vector3.new(0, 0.5, 0),
						Vector3.new(0, 9, 0),
						params
					)
					if up == nil or up.Distance > 9 then
						table.insert(list, hit.Position)
					end
				end
			end
		end
		spots[f] = list
		centres[f] = HqLayout.onFloor(pivot, f, Vector2.zero)
		local a = math.rad(HqLayout.TUBE_DOOR_DEG)
		local r = HqLayout.TUBE_RADIUS + 3
		doors[f] = HqLayout.onFloor(pivot, f, Vector2.new(math.cos(a) * r, math.sin(a) * r))
	end
	bossFront = HqLayout.onFloor(pivot, 2, HqLayout.BOSS_DESK + Vector2.new(0, 6))
end

local errand: (w: Worker) -> ()

-- Walk round the tube, never through it (D75): a leg that passes too close to the tube's
-- middle gets a corner beside the tube on the side it was already passing.
local CLEAR = HqLayout.TUBE_RADIUS + 4

local function route(centre: Vector3, from: Vector3, to: Vector3, depth: number): { Vector3 }
	local a = (from - centre) * Vector3.new(1, 0, 1)
	local d = (to - from) * Vector3.new(1, 0, 1)
	local len2 = d:Dot(d)
	local k = if len2 > 0 then math.clamp(-a:Dot(d) / len2, 0, 1) else 0
	local near = a + d * k
	if depth >= 3 or near.Magnitude >= CLEAR then
		return { to }
	end
	local side = if near.Magnitude > 0.1 then near.Unit else d:Cross(Vector3.yAxis).Unit
	local corner = centre + side * CLEAR * 1.5
	corner = Vector3.new(corner.X, from.Y + (to.Y - from.Y) * k, corner.Z)
	local path = route(centre, from, corner, depth + 1)
	for _, p in route(centre, corner, to, depth + 1) do
		table.insert(path, p)
	end
	return path
end

local function goTo(w: Worker, target: Vector3, after: () -> ())
	local centre = centres[w.Floor]
	w.Path = if centre then route(centre, w.At, target, 0) else { target }
	w.Next = after
end

local function stroll(w: Worker)
	local list = spots[w.Floor]
	if list == nil or #list == 0 then
		w.Wait = 2
		w.Next = function()
			errand(w)
		end
		return
	end
	goTo(w, list[rng:NextInteger(1, #list)], function()
		w.Wait = rng:NextNumber(1.5, 4)
		w.Next = function()
			errand(w)
		end
	end)
end

local function visitBoss(w: Worker)
	local front = bossFront
	if w.Floor ~= 2 or front == nil then
		return stroll(w)
	end
	local spot = front + Vector3.new(rng:NextNumber(-5, 5), 0, 0)
	goTo(w, spot, function()
		w.Face = ((front - Vector3.new(0, 0, 6)) - spot) * Vector3.new(1, 0, 1)
		w.Wait = TALK_SECONDS
		w.Next = function()
			errand(w)
		end
	end)
end

local function rideTube(w: Worker)
	local door = doors[w.Floor]
	if door == nil then
		return stroll(w)
	end
	local to = w.Floor
	while to == w.Floor do
		to = rng:NextInteger(1, #HqLayout.FLOORS)
	end
	goTo(w, door, function()
		w.Rig:moveTo(CFrame.new(0, -1000, 0)) -- inside the tube
		w.At = Vector3.new(0, -1000, 0)
		w.Wait = TUBE_SECONDS
		w.Next = function()
			w.Floor = to
			w.At = doors[to]
			stroll(w)
		end
	end)
end

function errand(w: Worker)
	local roll = rng:NextNumber()
	if roll < 0.2 then
		rideTube(w)
	elseif roll < 0.4 then
		visitBoss(w)
	else
		stroll(w)
	end
end

local function step(dt: number)
	for _, w in workers do
		if w.Wait > 0 then
			w.Wait -= dt
			if w.Wait <= 0 then
				w.Next()
			end
			if w.At.Y > -500 then
				w.Rig:play("Idle")
				local face = if w.Face.Magnitude > 0.01 then w.Face.Unit else Vector3.new(0, 0, -1)
				w.Rig:moveTo(CFrame.lookAt(w.At, w.At + face))
			end
			continue
		end
		local target = w.Path[1]
		if target == nil then
			w.Wait = 0.01
			continue
		end
		local d = target - w.At
		local flat = d * Vector3.new(1, 0, 1)
		if flat.Magnitude <= WALK * dt then
			w.At = target
			table.remove(w.Path, 1)
			if #w.Path == 0 then
				w.Wait = 0.01
				local after = w.Next
				w.Next = function() end
				after()
				if w.Wait <= 0.01 and #w.Path == 0 then
					w.Wait = 0.01
				end
			end
		else
			w.Face = flat.Unit
			w.At += flat.Unit * WALK * dt + Vector3.new(0, d.Y, 0) * math.min(1, dt * 4)
		end
		w.Rig:play("Walk")
		w.Rig:moveTo(CFrame.lookAt(w.At, w.At + w.Face))
	end
end

function AviaryStorks.init() end

function AviaryStorks.start()
	task.spawn(function()
		local model = HqLayout.findModel()
			or workspace:WaitForChild(HqLayout.MODEL_NAME, 60) :: Model?
		if model == nil then
			return
		end
		-- let the HQ stream in round the player before probing its floors
		if Players.LocalPlayer.Character == nil then
			Players.LocalPlayer.CharacterAdded:Wait()
		end
		task.wait(2)
		findSpots(model)
		for i = 1, COUNT do
			local floor = (i - 1) % #HqLayout.FLOORS + 1
			local list = spots[floor]
			local at = if list and #list > 0 then list[rng:NextInteger(1, #list)] else doors[floor]
			local rig = StorkRig.new("StorkBase")
			rig.Model.Name = "AviaryStork"
			local w: Worker = {
				Rig = rig,
				Floor = floor,
				At = at,
				Face = Vector3.new(0, 0, -1),
				Path = {},
				Wait = rng:NextNumber(0, 3),
				Next = function() end,
			}
			w.Next = function()
				errand(w)
			end
			table.insert(workers, w)
		end
		RunService.RenderStepped:Connect(step)
	end)
end

return AviaryStorks
