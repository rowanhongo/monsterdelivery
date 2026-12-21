--!strict
-- Skate: the rider's pose on the skateboard (Runner calls Skate.step every frame of a run).
--
-- The poses come from the classic Roblox skateboard's five clips (workspace.Board: coasting
-- pose, board kick, left turn, right turn, ollie). Those are R6 clips, so they are rebuilt
-- here as joint angles, frame by frame, for both rigs:
--   R6:  the clips' own angles (each Motor6D's C0 turned by the pose, as the clip would).
--   R15: the same poses authored for R15 joints (AnimationConstraint Attachment0 or Motor6D C0).
-- Layers, so nothing fights: one base (coasting, leaned into the turn by the steer), with at
-- most one clip on top (board kick now and then on the ground, ollie on a jump); a slide
-- plays the board-slide animation with the pose off. The Animate script is switched off while skating so the walk/run clips never mix
-- in; everything is put back when you step off. Only the rider's client poses (others see
-- the board under a standing rider).

local Players = game:GetService("Players")

local player = Players.LocalPlayer
local R = math.rad

type Pose = { [string]: Vector3 } -- the joint's Part1 name -> degrees (x, y, z)
type Clip = { { any } } -- { time, Pose }

local Skate = {}

-- R6: angles straight from the clips (CFrame.Angles(x, y, z) on each joint)
local R6 = {
	coast = {
		Torso = Vector3.new(0, 0, -66),
		Head = Vector3.new(0, 0, 57),
		["Right Arm"] = Vector3.new(-12, -11, 0),
		["Left Arm"] = Vector3.new(-17, -10, -2),
		["Right Leg"] = Vector3.new(-18, -17, -5),
		["Left Leg"] = Vector3.new(-12, 0, 0),
	} :: Pose,
	left = {
		Torso = Vector3.new(4, -9, -66),
		Head = Vector3.new(0, 0, 83),
		["Right Arm"] = Vector3.new(-12, -22, 0),
		["Left Arm"] = Vector3.new(-27, 2, -3),
		["Right Leg"] = Vector3.new(-18, -17, -15),
		["Left Leg"] = Vector3.new(-12, 0, 12),
	} :: Pose,
	right = {
		Torso = Vector3.new(-2, 5, -66),
		Head = Vector3.new(0, 0, 21),
		["Right Arm"] = Vector3.new(-25, 21, -8),
		["Left Arm"] = Vector3.new(-31, -28, -8),
		["Right Leg"] = Vector3.new(-18, -17, -17),
		["Left Leg"] = Vector3.new(-13, 13, 4),
	} :: Pose,
}
R6.kick = {
	{ 0, R6.coast },
	{
		0.5,
		{
			Torso = Vector3.new(-9, 0, 0),
			Head = Vector3.new(-9, 0, 0),
			["Right Arm"] = Vector3.new(-1, -13, 51),
			["Left Arm"] = Vector3.new(-12, 3, 27),
			["Right Leg"] = Vector3.new(-16, 3, 24),
			["Left Leg"] = Vector3.new(-12, 0, 13),
		},
	},
	{
		0.7,
		{
			Torso = Vector3.new(-19, 0, 0),
			Head = Vector3.new(-8, -4, -8),
			["Right Arm"] = Vector3.new(-1, -13, 63),
			["Left Arm"] = Vector3.new(-12, 3, 45),
			["Right Leg"] = Vector3.new(-16, 3, 44),
			["Left Leg"] = Vector3.new(-12, 0, 13),
		},
	},
	{
		1.0,
		{
			Torso = Vector3.new(-19, 0, -34),
			Head = Vector3.new(-17, -11, 24),
			["Right Arm"] = Vector3.new(-17, 21, -50),
			["Left Arm"] = Vector3.new(-7, 20, -71),
			["Right Leg"] = Vector3.new(-16, 3, -2),
			["Left Leg"] = Vector3.new(-35, 14, -29),
		},
	},
	{
		1.1,
		{
			Torso = Vector3.new(-6, 1, -33),
			Head = Vector3.new(-1, -4, 26),
			["Right Arm"] = Vector3.new(-17, 21, -27),
			["Left Arm"] = Vector3.new(-7, 20, -51),
			["Right Leg"] = Vector3.new(-33, 38, -11),
			["Left Leg"] = Vector3.new(-14, 8, -19),
		},
	},
	{ 1.3, R6.coast },
} :: Clip
local R6_OLLIE_UP: Pose = { -- the clip at its middle (it was played at 4x: 0.75 s in all)
	Torso = Vector3.new(9, 4, -67),
	Head = Vector3.new(0, 0, 57),
	["Right Arm"] = Vector3.new(-34, -10, -4),
	["Left Arm"] = Vector3.new(-35, -16, -5),
	["Right Leg"] = Vector3.new(-12, -9, -37),
	["Left Leg"] = Vector3.new(-12, -11, 0),
}
R6.ollie = {
	{ 0, R6.coast },
	{ 0.2, R6_OLLIE_UP },
	{
		0.45,
		{
			Torso = Vector3.new(17, 1, -67),
			Head = Vector3.new(-8, -12, 56),
			["Right Arm"] = Vector3.new(-54, -22, -8),
			["Left Arm"] = Vector3.new(-57, -14, -11),
			["Right Leg"] = Vector3.new(-22, -6, -16),
			["Left Leg"] = Vector3.new(-12, -11, 0),
		},
	},
	{ 0.7, R6.coast },
} :: Clip

-- R15: the same stance. Body turned side-on (left foot to the front), head round to the road,
-- knees soft, arms out. Angles are applied as Rz * Rx * Ry, so a LowerTorso z is a lean into
-- the turn about the road's own line. +x swings a hip forward, -x bends a knee.
local function r15(t: { [string]: Vector3 }): Pose
	local base: Pose = {
		LowerTorso = Vector3.new(0, -70, 0),
		UpperTorso = Vector3.new(0, 12, 0),
		Head = Vector3.new(0, 52, 0),
		RightUpperArm = Vector3.new(8, 0, 32),
		LeftUpperArm = Vector3.new(8, 0, -32),
		RightLowerArm = Vector3.new(15, 0, 0),
		LeftLowerArm = Vector3.new(15, 0, 0),
		RightUpperLeg = Vector3.new(14, 0, 12),
		LeftUpperLeg = Vector3.new(14, 0, -12),
		RightLowerLeg = Vector3.new(-24, 0, 0),
		LeftLowerLeg = Vector3.new(-24, 0, 0),
	}
	for k, v in t do
		base[k] = v
	end
	return base
end
local R15 = {
	coast = r15({}),
	left = r15({ -- heel side: lean left, front arm out for balance, look into the turn
		LowerTorso = Vector3.new(0, -70, 14),
		Head = Vector3.new(0, 68, 0),
		LeftUpperArm = Vector3.new(10, 0, -58),
		RightUpperArm = Vector3.new(-10, 0, 20),
	}),
	right = r15({ -- toe side: lean right, knees deeper, back arm out
		LowerTorso = Vector3.new(0, -70, -14),
		Head = Vector3.new(0, 40, 0),
		RightUpperArm = Vector3.new(15, 0, 55),
		RightUpperLeg = Vector3.new(26, 0, 12),
		LeftUpperLeg = Vector3.new(26, 0, -12),
		RightLowerLeg = Vector3.new(-40, 0, 0),
		LeftLowerLeg = Vector3.new(-40, 0, 0),
	}),
	crouch = r15({
		UpperTorso = Vector3.new(18, 12, 0),
		RightUpperLeg = Vector3.new(42, 0, 12),
		LeftUpperLeg = Vector3.new(42, 0, -12),
		RightLowerLeg = Vector3.new(-70, 0, 0),
		LeftLowerLeg = Vector3.new(-70, 0, 0),
		RightUpperArm = Vector3.new(10, 0, 50),
		LeftUpperArm = Vector3.new(10, 0, -50),
	}),
}
-- board kick: turn to face the road, front knee bends, back foot steps off and pushes back
local KICK_READY = r15({
	LowerTorso = Vector3.new(0, -22, 0),
	UpperTorso = Vector3.new(10, 0, 0),
	Head = Vector3.new(0, 18, 0),
	LeftUpperLeg = Vector3.new(26, 0, -4),
	LeftLowerLeg = Vector3.new(-46, 0, 0),
	RightUpperLeg = Vector3.new(28, 0, 6),
	RightLowerLeg = Vector3.new(-34, 0, 0),
	RightUpperArm = Vector3.new(-28, 0, 14),
	LeftUpperArm = Vector3.new(30, 0, -14),
})
local KICK_PUSH = r15({
	LowerTorso = Vector3.new(0, -22, 0),
	UpperTorso = Vector3.new(12, 0, 0),
	Head = Vector3.new(0, 18, 0),
	LeftUpperLeg = Vector3.new(26, 0, -4),
	LeftLowerLeg = Vector3.new(-46, 0, 0),
	RightUpperLeg = Vector3.new(-38, 0, 6),
	RightLowerLeg = Vector3.new(-14, 0, 0),
	RightUpperArm = Vector3.new(30, 0, 14),
	LeftUpperArm = Vector3.new(-26, 0, -14),
})
R15.kick = {
	{ 0, R15.coast },
	{ 0.3, KICK_READY },
	{ 0.6, KICK_PUSH },
	{ 0.75, KICK_PUSH },
	{ 1.1, R15.coast },
} :: Clip
R15.ollie = {
	{ 0, R15.coast },
	{ 0.1, R15.crouch },
	{
		0.35,
		r15({ -- knees tucked up in the air
			UpperTorso = Vector3.new(14, 12, 0),
			RightUpperLeg = Vector3.new(58, 0, 12),
			LeftUpperLeg = Vector3.new(58, 0, -12),
			RightLowerLeg = Vector3.new(-84, 0, 0),
			LeftLowerLeg = Vector3.new(-84, 0, 0),
			RightUpperArm = Vector3.new(0, 0, 70),
			LeftUpperArm = Vector3.new(0, 0, -70),
		}),
	},
	{ 0.7, R15.coast },
} :: Clip

-- joints by their Part1's name; what turns them: a Motor6D's C0 or an AnimationConstraint's
-- parent-side attachment
type Joint = { inst: Instance, base: CFrame }
local joints: { [string]: Joint } = {}
local rigged: Model? = nil
local isR6 = false
local animate: LocalScript? = nil

local function part1(j: Instance): Instance?
	if j:IsA("Motor6D") then
		return j.Part1
	elseif j:IsA("AnimationConstraint") then
		return j.Attachment1 and j.Attachment1.Parent
	end
	return nil
end

local function getCf(j: Instance): CFrame
	if j:IsA("Motor6D") then
		return j.C0
	end
	return ((j :: AnimationConstraint).Attachment0 :: Attachment).CFrame
end

local function setCf(j: Instance, cf: CFrame)
	if j:IsA("Motor6D") then
		j.C0 = cf
	elseif j:IsA("AnimationConstraint") and j.Attachment0 then
		j.Attachment0.CFrame = cf
	end
end

-- The board on your own screen: a copy that rides under your front foot, so it pops up with the
-- ollie, leans into turns and turns with you (the server's welded board stays put under the
-- root for everyone else, and is hidden here).
local DECK = 0.45 -- the deck's top above the board part's middle
local board: BasePart? = nil
local serverBoard: BasePart? = nil

local function release()
	if board then
		board:Destroy()
		board = nil
	end
	if serverBoard and serverBoard.Parent then
		serverBoard.LocalTransparencyModifier = 0
	end
	serverBoard = nil
	for _, j in joints do
		if j.inst.Parent then
			setCf(j.inst, j.base)
		end
	end
	table.clear(joints)
	if animate and animate.Parent then
		animate.Enabled = true
	end
	animate = nil
	rigged = nil
end

local function rig(c: Model, hum: Humanoid)
	release()
	isR6 = hum.RigType == Enum.HumanoidRigType.R6
	local names = if isR6 then R6.coast else R15.coast
	for _, j in c:GetDescendants() do
		if j:IsA("Motor6D") or (j:IsA("AnimationConstraint") and j.Attachment0) then
			local p = part1(j)
			if p and names[p.Name] and not joints[p.Name] then
				joints[p.Name] = { inst = j, base = getCf(j) }
			end
		end
	end
	-- no walk/run/jump clips under the pose
	animate = c:FindFirstChild("Animate") :: LocalScript?
	if animate then
		animate.Enabled = false
	end
	local animator = hum:FindFirstChildOfClass("Animator")
	if animator then
		for _, tr in animator:GetPlayingAnimationTracks() do
			tr:Stop(0.1)
		end
	end
	rigged = c
end

local function lerpPose(a: Pose, b: Pose, t: number): Pose
	local out: Pose = {}
	for k, v in a do
		out[k] = v:Lerp(b[k] or v, t)
	end
	return out
end

local function sample(clip: Clip, t: number): (Pose?, number)
	local last = clip[#clip]
	if t >= last[1] then
		return nil, last[1]
	end
	for i = 2, #clip do
		local k1 = clip[i]
		if t < k1[1] then
			local k0 = clip[i - 1]
			local u = (t - k0[1]) / (k1[1] - k0[1])
			u = u * u * (3 - 2 * u) -- ease each keyframe in and out
			return lerpPose(k0[2], k1[2], u), last[1]
		end
	end
	return nil, last[1]
end

-- sliding on the board: the user's own board-slide clip (not the run's slide), played with
-- the pose taken off so the two never mix
-- (catalog item 109468717300474, "Skater Animation Pack - Swim": the swim clip inside it)
local SLIDE_ANIM = "rbxassetid://84327447783021"
local slideTrack: AnimationTrack? = nil
local slideFor: Humanoid? = nil
local function boardSlide(hum: Humanoid, on: boolean)
	if on and slideFor ~= hum then
		local animator = hum:FindFirstChildOfClass("Animator")
		if animator == nil then
			return
		end
		local a = Instance.new("Animation")
		a.AnimationId = SLIDE_ANIM
		slideTrack = animator:LoadAnimation(a)
		slideFor = hum
		local tr = slideTrack :: AnimationTrack
		tr.Priority = Enum.AnimationPriority.Action4
		tr.Looped = true
	end
	local tr = slideTrack
	if tr and on and not tr.IsPlaying then
		tr:Play(0.1)
	elseif tr and not on and tr.IsPlaying then
		tr:Stop(0.15)
	end
end

local lean = 0 -- -1 left .. 1 right, eased
local clip: Clip? = nil
local clipAt = 0
local nextKick = 0

local clipName = ""
local function play(which: string)
	local set = if isR6 then R6 else R15
	clip = (set :: any)[which]
	clipName = which
	clipAt = os.clock()
end

local function bottomY(p: BasePart): number
	local lo = math.huge
	for _, x in { -1, 1 } do
		for _, y in { -1, 1 } do
			for _, z in { -1, 1 } do
				lo = math.min(lo, (p.CFrame * (p.Size * Vector3.new(x, y, z) / 2)).Y)
			end
		end
	end
	return lo
end

local function placeBoard(c: Model, root: BasePart, roll: number, t: number)
	local sb = c:FindFirstChild("RunBoard") :: BasePart?
	if sb == nil then
		return
	end
	if board == nil or serverBoard ~= sb then
		if board then
			board:Destroy()
		end
		serverBoard = sb
		local b = sb:Clone()
		for _, k in b:GetChildren() do
			if not k:IsA("DataModelMesh") then
				k:Destroy()
			end
		end
		b.Name = "LocalBoard"
		b.Anchored = true
		b.Parent = workspace
		board = b
	end
	sb.LocalTransparencyModifier = 1
	-- the front (left) foot stays on the deck, even through the kick
	local foot = c:FindFirstChild(if isR6 then "Left Leg" else "LeftFoot") :: BasePart?
	local y = if foot then bottomY(foot) - DECK else sb.Position.Y
	local pitch = 0
	if clipName == "ollie" and clip then
		local u = (t - clipAt) / 0.7
		pitch = math.sin(math.clamp(u / 0.45, 0, 1) * math.pi) * R(18) -- nose up, then level
	end
	-- never into the street: the ollie's crouch pulls the foot down, and the tilt drops the tail
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { c, board :: Instance }
	local hit = workspace:Raycast(
		Vector3.new(sb.Position.X, y + 3, sb.Position.Z),
		Vector3.new(0, -8, 0),
		params
	)
	if hit then
		local half = math.max(sb.Size.X, sb.Size.Z) / 2
		y = math.max(y, hit.Position.Y + sb.Size.Y / 2 + math.sin(pitch) * half + 0.05)
	end
	local flat = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	local p = Vector3.new(sb.Position.X, y, sb.Position.Z);
	(board :: BasePart).CFrame = CFrame.lookAt(p, p + flat)
		* CFrame.Angles(0, 0, roll)
		* CFrame.Angles(pitch, 0, 0)
		* root.CFrame.Rotation:ToObjectSpace(sb.CFrame.Rotation) -- (the mesh's own turn on the root)
end

-- a jump on the board: the ollie
function Skate.ollie()
	if rigged then
		play("ollie")
		nextKick = os.clock() + 2.5
	end
end

-- Every frame of a run. `on` = on the board and free to pose (not hanging on a zip or vine);
-- steer -1..1; grounded; sliding.
function Skate.step(
	c: Model?,
	hum: Humanoid?,
	on: boolean,
	steer: number,
	grounded: boolean,
	sliding: boolean,
	dt: number
)
	if hum then
		boardSlide(hum, on and sliding)
	end
	if not on or c == nil or hum == nil then
		if rigged then
			release()
		end
		return
	end
	if rigged ~= c then
		rig(c, hum)
		lean, clip = 0, nil
		nextKick = os.clock() + 1.5
	end
	local t = os.clock()
	local set: any = if isR6 then R6 else R15
	lean += (math.clamp(steer, -1, 1) - lean) * math.min(1, dt * 8)
	local pose: Pose = if lean < 0
		then lerpPose(set.coast, set.left, -lean)
		else lerpPose(set.coast, set.right, lean)
	-- a push every few seconds on the ground, riding straight (looks only: no speed)
	if clip == nil and grounded and not sliding and math.abs(steer) < 0.3 and t > nextKick then
		play("kick")
		nextKick = t + 3.5 + math.random() * 2
	end
	if clip then
		local p = sample(clip, t - clipAt)
		if p then
			pose = lerpPose(pose, p, 1)
		else
			clip = nil
		end
	end
	for name, j in joints do
		local a = if sliding then nil else pose[name]
		if sliding and j.inst.Parent then
			setCf(j.inst, j.base) -- the slide clip has the body
		elseif a and j.inst.Parent then
			local rot = if isR6
				then CFrame.Angles(R(a.X), R(a.Y), R(a.Z))
				else CFrame.Angles(0, 0, R(a.Z)) * CFrame.Angles(R(a.X), 0, 0) * CFrame.Angles(
					0,
					R(a.Y),
					0
				)
			setCf(j.inst, j.base * rot)
		end
	end
	local root = c:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		local lt = pose.LowerTorso or pose.Torso
		placeBoard(c, root, if isR6 then 0 else R(lt.Z) * 0.6, t)
	end
end

return Skate
