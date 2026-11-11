--!strict
-- StorkPlayer  (client controller)  GREYBOX (D71, D72)
--
-- OWNS: Everyone is a stork. On this screen every player's avatar is hidden and a stork
--   (StorkRig "StorkBase") stands in for it, playing Idle / Walk / Fly; Fly comes from the
--   player's "Flying" attribute (server, services/Stork), so you see each other fly.
--   Your own flight:
--   * Fly (Q on PC, the FLY button on phones, R1 on a pad) takes off: a little lift, then you
--     hover in place. The stick / WASD moves you, speeding up to MAX_SPEED; let go and you
--     slow to a hover. Point the camera up or down while moving to climb or dive. Press Fly
--     again to land (you drop to the ground).
--   Physics is yours (the client owns its character): a LinearVelocity and an AlignOrientation
--   on the root while flying. The camera is Roblox's normal one.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = require(ReplicatedStorage.Shared.net)
local StorkRig = require(ReplicatedStorage.Shared.util.StorkRig)

local Input = require(script.Parent.Input) :: any

local player = Players.LocalPlayer

local MAX_SPEED = 63 -- studs/s at full flight speed (3x the old 21 walk the user tested, D71)
local ACCEL = 28 -- studs/s^2 while you hold a direction
local BRAKE = 55 -- studs/s^2 back down to a hover when you let go
local LIFT = 14 -- studs/s upward for LIFT_SECONDS on take-off
local LIFT_SECONDS = 0.45
local CLIMB = 1.0 -- how much camera pitch turns into climb/dive while moving

local StorkPlayer = {}

local rigs: { [Player]: StorkRig.Rig } = {}
local flying = false
local speed = 0
local liftUntil = 0
local heading = Vector3.new(0, 0, -1)
local attach: Attachment? = nil
local mover: LinearVelocity? = nil
local turner: AlignOrientation? = nil

local function parts(who: Player): (Model?, Humanoid?, BasePart?)
	local character = who.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return character, humanoid, root
end

local function land()
	flying = false
	speed = 0
	for _, x in { mover, turner, attach } :: { Instance? } do
		if x then
			x:Destroy()
		end
	end
	mover, turner, attach = nil, nil, nil
	Net.fire("StorkFly", false)
	local _, humanoid = parts(player)
	if humanoid then
		humanoid.PlatformStand = false
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end
end

local function takeOff()
	local _, humanoid, root = parts(player)
	if humanoid == nil or root == nil or humanoid.Health <= 0 then
		return
	end
	flying = true
	speed = 0
	liftUntil = os.clock() + LIFT_SECONDS
	heading = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	heading = if heading.Magnitude > 0.01 then heading.Unit else Vector3.new(0, 0, -1)
	humanoid.PlatformStand = true
	local a = Instance.new("Attachment")
	a.Name = "StorkFly"
	a.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = a
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.MaxForce = math.huge
	lv.VectorVelocity = Vector3.zero
	lv.Parent = root
	local ao = Instance.new("AlignOrientation")
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = a
	ao.MaxTorque = math.huge
	ao.Responsiveness = 18
	ao.CFrame = CFrame.lookAt(Vector3.zero, heading)
	ao.Parent = root
	attach, mover, turner = a, lv, ao
	Net.fire("StorkFly", true)
end

local function fly(dt: number)
	local _, humanoid, _ = parts(player)
	if not flying or humanoid == nil or mover == nil or turner == nil then
		return
	end
	local move = humanoid.MoveDirection * Vector3.new(1, 0, 1)
	local cam = workspace.CurrentCamera
	local v: Vector3
	if move.Magnitude > 0.1 then
		speed = math.min(MAX_SPEED, speed + ACCEL * dt)
		local flat = move.Unit
		heading = flat
		-- climb or dive with the camera's pitch, only when flying the way the camera faces
		local camFlat = cam.CFrame.LookVector * Vector3.new(1, 0, 1)
		local along = if camFlat.Magnitude > 0.01 then flat:Dot(camFlat.Unit) else 0
		local up = cam.CFrame.LookVector.Y * CLIMB * math.max(0, along)
		v = (flat + Vector3.new(0, up, 0)).Unit * speed
	else
		speed = math.max(0, speed - BRAKE * dt)
		v = heading * speed
	end
	if os.clock() < liftUntil then
		v += Vector3.new(0, LIFT, 0)
	end
	mover.VectorVelocity = v
	-- lean forward a little when fast
	local tilt = -math.rad(12) * (speed / MAX_SPEED)
	turner.CFrame = CFrame.lookAt(Vector3.zero, heading) * CFrame.Angles(tilt, 0, 0)
end

-- every player's stork stands where their avatar is; the avatar is hidden on this screen
local function draw()
	for _, who in Players:GetPlayers() do
		local character, humanoid, root = parts(who)
		local rig = rigs[who]
		if character == nil or humanoid == nil or root == nil then
			if rig then
				rig:moveTo(CFrame.new(0, -1000, 0))
			end
			continue
		end
		if rig == nil then
			rig = StorkRig.new("StorkBase")
			rig.Model.Name = "Stork_" .. who.Name
			rigs[who] = rig
		end
		for _, d in character:GetDescendants() do
			if d:IsA("BasePart") or d:IsA("Decal") then
				(d :: any).LocalTransparencyModifier = 1
			end
		end
		local hip = humanoid.HipHeight + root.Size.Y / 2
		local feet = root.Position - Vector3.new(0, hip, 0)
		local face = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		face = if face.Magnitude > 0.01 then face.Unit else Vector3.new(0, 0, -1)
		rig:moveTo(CFrame.lookAt(feet, feet + face))
		local up = if who == player then flying else who:GetAttribute("Flying") == true
		local moving = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude > 1.5
		rig:play(if up then "Fly" elseif moving then "Walk" else "Idle")
	end
end

function StorkPlayer.init()
	Input.onPressed("Fly", function()
		if flying then
			land()
		else
			takeOff()
		end
	end)
end

function StorkPlayer.start()
	player.CharacterAdded:Connect(function(character)
		flying = false
		speed = 0
		mover, turner, attach = nil, nil, nil
		Net.fire("StorkFly", false)
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		humanoid.Died:Connect(function()
			if flying then
				land()
			end
		end)
	end)
	Players.PlayerRemoving:Connect(function(who)
		local rig = rigs[who]
		if rig then
			rig:destroy()
			rigs[who] = nil
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		fly(dt)
		draw()
	end)
end

return StorkPlayer
