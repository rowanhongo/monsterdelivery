--!strict
-- ThirdPerson  (client controller)  Skullduggery
--
-- OWNS: the camera, THIRD PERSON FOR EVERYONE (the user, 2026-12-06, after first person: "I'm seeing
--   the bones of my character like blocking my vision as I move... should we make it third person
--   versus first person since people are customizing the skeletons?"). Roblox's own Classic camera
--   behind you: the mouse is free (right-drag turns the view, the wheel zooms between MIN_ZOOM and
--   MAX_ZOOM), a phone drags with a thumb, a controller turns with the right stick.
--   NEVER BEHIND A WALL (2026-12-06, the user: "the camera is like outside the wall of that room.
--   So I'm seeing the wall instead of my character"): Roblox's own camera only pulls in before
--   parts that are solid AND visible, and the museum's walls are each half of that: a visible
--   mesh that isn't solid, over an invisible solid wall. So after Roblox's camera each frame, a
--   sphere is swept from your head to the camera through everything solid (seen or not) and the
--   camera stops short of the first wall, its near edge clear of it (ThirdPerson.clear, also used
--   by the vote's aim camera, controllers/Night/hands). Why third person (better awareness of the space round you, less sickness): docs/
--   skeleton/murder-tour.md, "Second pass".
-- The vote's over-the-shoulder aim takes the camera for its 12 seconds (controllers/Night/hands).
--   BOTS NEVER PULL IT IN (2026-12-17, the user: "my camera tweaking when people pass nearby me...
--   stands near me and then zooms"): Roblox's camera pulls in before anything solid between it
--   and you, other players' bodies excepted, but a bot isn't a player: its body was a wall. Here,
--   on this screen only, every bot's body goes in services/Bodies' "Crowd", which touches nothing
--   (bots walk on the server; players already pass through them), so the camera's rays pass by.

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local MIN_ZOOM = 6
local MAX_ZOOM = 18
local START_ZOOM = 11
local CLEARANCE = 1.1 -- the camera's sphere: wide enough that the screen's edges stay this side
local MOVED = 0.05 -- studs: a camera pulled in by less than this isn't moved

local ThirdPerson = {}

local player = Players.LocalPlayer

local function setup(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if humanoid then
		humanoid.CameraOffset = Vector3.zero
	end
end

-- everything that blocks the camera: solid parts, seen or not, but no skeletons, bones or
-- storks (they're never walls)
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true
local function ignore(): { Instance }
	local out: { Instance } = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(out, p.Character)
		end
	end
	for _, name in { "NightBots", "NightBodies", "Curator" } do
		local f = workspace:FindFirstChild(name)
		if f then
			table.insert(out, f)
		end
	end
	return out
end

-- where a camera wanted at `want`, looking from `pivot` (inside the room), may stand: short of the
-- first wall between them
function ThirdPerson.clear(pivot: Vector3, want: Vector3): Vector3
	local d = want - pivot
	-- (too close to matter; or the camera hasn't caught up with a teleport yet, the lobby to the
	-- yacht is 6,000 studs, and Roblox refuses any cast past 1,024: it threw every frame there)
	if d.Magnitude < 1e-3 or d.Magnitude > 1000 then
		return want
	end
	params.FilterDescendantsInstances = ignore()
	local hit = workspace:Spherecast(pivot, CLEARANCE, d, params)
	if hit == nil then
		return want
	end
	return pivot + d.Unit * math.max(hit.Distance, 0.5)
end

-- a bot's body (BOTS NEVER PULL IT IN): in "Crowd", and kept there
local CROWD = "Crowd"
local function crowd(model: Instance)
	-- (nor the tutorial's guests, controllers/Practice: their bones land on the floor)
	if
		not model:IsA("Model")
		or Players:GetPlayerFromCharacter(model)
		or model:GetAttribute("Practice") == true
	then
		return
	end
	local function put(d: Instance)
		if d:IsA("BasePart") then
			d.CollisionGroup = CROWD
			d:GetPropertyChangedSignal("CollisionGroup"):Connect(function()
				if d.CollisionGroup ~= CROWD then
					d.CollisionGroup = CROWD
				end
			end)
		end
	end
	for _, d in model:GetDescendants() do
		put(d)
	end
	model.DescendantAdded:Connect(put)
end

function ThirdPerson.init() end

function ThirdPerson.start()
	player.CameraMode = Enum.CameraMode.Classic
	-- start at START_ZOOM: Roblox's camera puts the zoom inside the limits, so pin both there
	-- for a moment, then open them up
	player.CameraMinZoomDistance = START_ZOOM
	player.CameraMaxZoomDistance = START_ZOOM
	task.delay(0.5, function()
		player.CameraMinZoomDistance = MIN_ZOOM
		player.CameraMaxZoomDistance = MAX_ZOOM
	end)
	if player.Character then
		task.spawn(setup, player.Character)
	end
	player.CharacterAdded:Connect(setup)
	-- the bots in the crowd, once the server has made the group
	task.spawn(function()
		while not PhysicsService:IsCollisionGroupRegistered(CROWD) do
			task.wait(1)
		end
		for _, d in workspace:GetDescendants() do
			if d:IsA("Humanoid") and d.Parent then
				crowd(d.Parent)
			end
		end
		workspace.DescendantAdded:Connect(function(d)
			if d:IsA("Humanoid") then
				task.defer(function()
					if d.Parent then
						crowd(d.Parent)
					end
				end)
			end
		end)
	end)
	-- after Roblox's camera each frame: never behind a wall
	RunService:BindToRenderStep("CameraClear", Enum.RenderPriority.Camera.Value + 1, function()
		local cam = workspace.CurrentCamera
		if cam.CameraType ~= Enum.CameraType.Custom then
			return
		end
		local c = player.Character
		local head = c and c:FindFirstChild("Head") :: BasePart?
		if head == nil then
			return
		end
		local at = cam.CFrame.Position
		local ok = ThirdPerson.clear(head.Position, at)
		if (ok - at).Magnitude > MOVED then
			cam.CFrame = cam.CFrame.Rotation + ok
		end
	end)
end

return ThirdPerson
