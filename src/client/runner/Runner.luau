--!strict
-- Local runner control. While State == "Running" the character always runs forward along
-- `heading`. The stick or A/D steers sideways, Space/W/Up jumps, and S/Down/C slides.
-- Steering into a corner's turn direction inside its Junction turns you 90°.
-- Running into a corner's dead end forces the turn and stumbles you. Clipping
-- a log or a side wall stumbles you. An empty juice meter stumbles you every few seconds.
-- The camera: during a run JJRunCam keeps it looking down the path (only corners turn it).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Device = require(ReplicatedStorage.Shared.util.Device)
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("runner"):WaitForChild("Config"))
local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("net"))
local Sfx = require(script.Parent.Sfx)
local Sounds = require(script.Parent.Parent.ui.Sounds)
local AudioBus =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("util"):WaitForChild("AudioBus"))
local Settings = require(script.Parent.Settings)
local ActionButton = require(script.Parent.ActionButton)
local Skate = require(script.Parent.Skate)
local Palette = require(ReplicatedStorage.Shared.config.Palette)

-- Why running looked fast but felt slow: Roblox's Animate script plays the run cycle at
-- WalkSpeed / 16, so at our run speed (35+) the legs cycle 2.2x+ too fast and look like a
-- sprint while the ground goes by at the same rate. During a run the run/walk tracks are held
-- to RUN_ANIM_MAX, and the camera widens with speed so the speed reads on screen.
local RUN_ANIM_MAX = 1.3
local FOV_BASE, FOV_RUN = 70, 84

local player = Players.LocalPlayer

local Runner = {}
Runner.onStumble = Instance.new("BindableEvent")
Runner.onBump = Instance.new("BindableEvent") -- an obstacle hit: the clock loses BumpSeconds
Runner.onNearMiss = Instance.new("BindableEvent") -- a close dodge: CLOSE! +NearMissGems
Runner.onPickup = Instance.new("BindableEvent")
Runner.onWarn = Instance.new("BindableEvent") -- (text, zone part): a hazard warning volume was entered

local controls: any = nil
task.spawn(function()
	local ok, mod = pcall(function()
		-- Newer Studio builds keep PlayerModule under StarterPlayer instead of PlayerScripts.
		local ps = player:WaitForChild("PlayerScripts")
		local mod = ps:FindFirstChild("PlayerModule")
			or game:GetService("StarterPlayer"):FindFirstChild("PlayerModule")
			or ps:WaitForChild("PlayerModule")
		return (require(mod :: ModuleScript) :: any):GetControls()
	end)
	if ok then
		controls = mod
	end
end)

-- Touch steering (phones): the default thumbstick has a dead zone and a fixed spot, and its
-- move vector lags, so during a run we read the finger ourselves. Put a thumb down anywhere
-- on the left 60% of the screen (not on a button) and drag: the sideways offset from where it
-- landed is the steer, full at TOUCH_FULL px. A quick flick left/right is a turn press (like
-- tapping A/D at a corner), a flick up jumps and a flick down slides.
local TOUCH_FULL = 55
local STEER_REACH = { 1.6, 1.3, 1, 0.8, 0.6 }
local touchId: InputObject? = nil
local touchStart = Vector2.zero
local touchAnchor = Vector2.zero
local touchStartTime = 0
local touchSteer = 0
local flickSign, flickTime = 0, 0
local arrowSteer: (number) -> number
local nearCorner: () -> boolean -- (below) a corner you haven't taken is just ahead

local heading = Vector3.new(0, 0, -1)
-- Lanes (2026-11-22, Subway Surfers): three fixed lanes LANE_W apart (TownCourse's LANES).
-- A press (key, arrow button, flick, stick) moves you one lane; you glide there in ~0.2 s and
-- stay. Turns keep your lane. Holding a key doesn't repeat: one press, one lane.
local LANE_W = 32 / 3
local lane = 0 -- -1 left, 0 middle, 1 right
local laneChangedAt = -1
-- a lane change is a quick fixed-time dash (LANE_DASH s, eased out) from where you were, so
-- every press reads as one clear hop like Subway Surfers, not a slow drift that tails off
local LANE_DASH = 0.12
local laneFrom, laneWant = 0, 0 -- lateral (studs from the street's middle) at the press; the eased target now
local laneLean = 0 -- the camera's little roll into a lane change
local stickWas = 0
local slideUntil = 0
local SLIDE_ANIM = "rbxassetid://131203084107880"
-- The slide clip is loaded ONCE per Animator and kept. (Loading it again every frame piled up
-- tracks until the Animator hit its limit and every animation froze: the "standing stiff,
-- floating" bug.) It never loops, and it is stopped whenever a run ends.
local slideTrack: AnimationTrack? = nil
local slideAnimator: Animator? = nil
local function slideTrackFor(hum: Humanoid): AnimationTrack?
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then
		return nil
	end
	if slideAnimator ~= animator then
		if slideTrack then
			slideTrack:Stop(0)
			slideTrack:Destroy()
		end
		local a = Instance.new("Animation")
		a.AnimationId = SLIDE_ANIM
		slideTrack = animator:LoadAnimation(a)
		slideAnimator = animator
		local tr = slideTrack :: AnimationTrack
		tr.Priority = Enum.AnimationPriority.Action4
		tr.Looped = false
	end
	return slideTrack
end
-- The clip is downloaded and loaded as soon as each character spawns, so the very first slide
-- plays it straight away (it used to sink into the greybox pose while it downloaded).
task.spawn(function()
	local a = Instance.new("Animation")
	a.AnimationId = SLIDE_ANIM
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync({ a })
	end)
end)
local function warmSlide(char: Model)
	local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
	if hum then
		hum:WaitForChild("Animator", 10)
		local tr = slideTrackFor(hum)
		if tr then
			-- play it once at zero weight so the clip is fully decoded before it is needed
			tr:Play(0, 0.001, 1)
			task.delay(0.1, function()
				tr:Stop(0)
			end)
		end
	end
end
if player.Character then
	task.spawn(warmSlide, player.Character)
end
player.CharacterAdded:Connect(warmSlide)
local function stopSlideAnim()
	if slideTrack and slideTrack.IsPlaying then
		slideTrack:Stop(0.1)
	end
end
local stumbleUntil = 0
local lastEmptyStumble = 0
local emptyPulses = 0 -- out-of-juice stumbles in a row; after 4 you start slowing down
local usedJunctions: { [Instance]: boolean } = {}
local extractSent: { [Instance]: number } = {} -- gate pods already asked to extract at (time)
local hitObstacles: { [Instance]: boolean } = {}
local nearChecked: { [Instance]: boolean } = {} -- obstacles already passed (near-miss check)
local collected: { [number]: boolean } = {}
local lastSteerSign = 0
local lastSteerTime = 0
local headingMismatchSince = 0
local baseHip: number? = nil
local SKATE_SPEED = 1.35 -- on the skateboard (Q in a run; server RouteRun welds it on)
local SKATE_LIFT = 1.2 -- the board's height (ServerStorage.Vehicles.Skateboard): added to the hip height while on it
local wasRunning = false
local lastLeap = 0
local lastRocket = 0
local flyY: number? = nil
local lastGroundY: number? = nil -- where you last stood: Glider lifts you back up to it
local tarUntil = 0
local mudUntil = 0 -- on the mud slide: faster
local windUntil, windSide, windRight = 0, 0, Vector3.zero -- in a wind gust stretch
local lastClock = os.clock()
local wasFov = false

-- Zipline ride (see Segments.zipline). Cables are parallel; lane 1 is leftmost.
local ZIP_HANG = 4.6
local ZIP_SWITCH = 0.28
type Zip = {
	cables: { BasePart },
	lane: number,
	s: number,
	from: number?,
	swStart: number,
	held: boolean,
}
local zip: Zip? = nil

-- Vine swing (see Segments.vines). s runs along the swing direction from the first pivot; on
-- vine k the hand sits on a circle of radius len round its pivot. Hand-over at the midpoint.
local VINE_HANG = 4.6
type Vine = { parts: { BasePart }, dir: Vector3, gap: number, len: number, s: number, endS: number }
local vine: Vine? = nil
local vineK = 0 -- the vine in hand (a swing sound on each catch)

local function cableAB(c: BasePart): (Vector3, Vector3)
	return c:GetAttribute("A") :: Vector3, c:GetAttribute("B") :: Vector3
end

local function zipPos(c: BasePart, s: number): Vector3
	local a, b = cableAB(c)
	return a + (b - a).Unit * s
end

-- Hanging pose for ziplines and vines: the character's own jump clip (arms up), held still on
-- its arms-up frame for the whole ride. Loaded once per Animator, like the slide clip.
local hangTrack: AnimationTrack? = nil
local hangAnimator: Animator? = nil
local function startHang(hum: Humanoid)
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	if hangAnimator ~= animator then
		if hangTrack then
			hangTrack:Destroy()
		end
		local animate = hum.Parent and hum.Parent:FindFirstChild("Animate")
		local src = animate and animate:FindFirstChild("jump")
		local clip = src and src:FindFirstChildOfClass("Animation")
		if not clip then
			return
		end
		hangTrack = animator:LoadAnimation(clip)
		hangAnimator = animator
		local tr = hangTrack :: AnimationTrack
		tr.Priority = Enum.AnimationPriority.Action4
		tr.Looped = true
	end
	local tr = hangTrack :: AnimationTrack
	if not tr.IsPlaying then
		tr:Play(0.15)
	end
	-- hold the arms-up frame (most of the way through the clip)
	task.defer(function()
		if tr.IsPlaying then
			tr.TimePosition = tr.Length * 0.6
			tr:AdjustSpeed(0)
		end
	end)
end
local function stopHang()
	if hangTrack and hangTrack.IsPlaying then
		hangTrack:Stop(0.2)
	end
end

local function endVine(hum: Humanoid?)
	local v = vine
	vine = nil
	if v then
		for _, p in v.parts do
			p.CFrame = p:GetAttribute("Rest") :: CFrame
		end
	end
	if hum and not zip then
		hum.PlatformStand = false
	end
	if not zip then
		stopHang()
	end
end

local zipSound: Sound? = nil
local function endZip(hum: Humanoid?)
	zip = nil
	if not vine then
		stopHang()
	end
	if zipSound then
		zipSound:Destroy()
		zipSound = nil
	end
	if hum then
		hum.PlatformStand = false
	end
end

local params = OverlapParams.new()
params.FilterType = Enum.RaycastFilterType.Include

local function snapQuarter(v: Vector3): Vector3
	if math.abs(v.X) > math.abs(v.Z) then
		return Vector3.new(math.sign(v.X), 0, 0)
	end
	return Vector3.new(0, 0, math.sign(v.Z))
end

local function rightOf(h: Vector3): Vector3
	return h:Cross(Vector3.yAxis)
end

-- Corner turns are a short curve, not a snap. The runner follows a quadratic arc:
-- from where they are, through the corner point on their current line, to the new
-- corridor's centreline. Duration = arc length / speed (clamped), so fast runs don't
-- overshoot. The camera swings 90° a bit faster than the runner and leans ~8° into the
-- turn, so the new path is in view straight away. Steering input is locked meanwhile.
type Turn = {
	p0: Vector3,
	c: Vector3,
	pe: Vector3,
	h0: Vector3,
	h1: Vector3,
	dir: number,
	dur: number,
	start: number,
	-- a bend (Segments.bend): run round `centre` at your own radius, a = angle so far
	arc: boolean?,
	a: number?,
	last: number?,
}
local turning: Turn? = nil
local TURN_ROLL = math.rad(8)
local turnRoll = 0
local turnCamLook = Vector3.new(0, 0, -1)
local runFov: number? = nil
local camLat, camAt = Vector3.zero, 0 -- the run camera's lagging focus (JJRunCam)

local function easeOutCubic(x: number): number
	return 1 - (1 - x) ^ 3
end

local function turnAt(dir: number, junction: BasePart)
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	local h0 = heading
	local h1 = snapQuarter(dir == 1 and rightOf(h0) or -rightOf(h0))
	heading = h1
	if not root then
		return
	end
	local p0 = root.Position
	local centre = Vector3.new(junction.Position.X, p0.Y, junction.Position.Z)
	-- depth < 0 means we are already past the centre (e.g. hit the dead end): the corner is
	-- then where we stand, and the lead-out is long enough to keep the curve under 45°.
	local depth = (centre - p0):Dot(h0)
	local cornerDepth = math.max(depth, 0)
	local corner = p0 + h0 * cornerDepth
	local lead = math.max(cornerDepth, math.abs(depth), 4)
	-- you come out of the corner in your own lane
	local pe = centre + h1 * ((corner - centre):Dot(h1) + lead) + rightOf(h1) * lane * LANE_W
	local len = (corner - p0).Magnitude + (pe - corner).Magnitude
	local speed = math.max(player:GetAttribute("RunSpeed") or Config.RunSpeedStart, 10)
	turning = {
		p0 = p0,
		c = corner,
		pe = pe,
		h1 = h1,
		dir = dir,
		dur = math.clamp(len / speed, 0.18, 0.35),
		start = os.clock(),
		h0 = h0,
	}
end

-- A bend: run round the curve's centre at the radius you came in on (so you keep your lane),
-- 90 degrees, at run speed. Steering waits until the curve ends; the camera turns with you.
local function bendAt(dir: number, centre: Vector3)
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local h0 = heading
	local h1 = snapQuarter(dir == 1 and rightOf(h0) or -rightOf(h0))
	heading = h1
	local p0 = root.Position
	turning = {
		p0 = Vector3.new(p0.X, 0, p0.Z),
		c = Vector3.new(centre.X, 0, centre.Z),
		pe = Vector3.zero,
		h0 = h0,
		h1 = h1,
		dir = dir,
		dur = 0,
		start = os.clock(),
		arc = true,
		a = 0,
		last = os.clock(),
	}
end

local function bendFrame(root: BasePart, hum: Humanoid, speed: number, tr: Turn): boolean
	local now = os.clock()
	local dt = math.min(now - (tr.last :: number), 0.1)
	tr.last = now
	local off = tr.p0 - tr.c
	local r = math.max(off.Magnitude, 4)
	local a = math.min((tr.a :: number) + speed * dt / r, math.pi / 2)
	tr.a = a
	local rot = CFrame.Angles(0, -tr.dir * a, 0)
	local p = tr.c + rot:VectorToWorldSpace(off)
	local tangent = rot:VectorToWorldSpace(tr.h0)
	local pos = Vector3.new(p.X, root.Position.Y, p.Z)
	root.CFrame = CFrame.lookAt(pos, pos + tangent)
	root.AssemblyLinearVelocity = tangent * speed + Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
	hum.WalkSpeed = speed
	hum:Move(tangent, false)
	turnCamLook = tangent
	turnRoll = -math.rad(4) * math.sin(2 * a) * tr.dir
	if a >= math.pi / 2 then
		turning = nil
		turnRoll = 0
		return false
	end
	return true
end

-- A street corner (2026-11-22): a quarter circle round the corner's inside at run speed, its
-- radius set by your lane, so the outer lanes turn as smoothly as the middle one.
local function cornerAt(dir: number, j: BasePart)
	local half = j.Size.X / 2
	bendAt(dir, j.Position + rightOf(heading) * dir * half - heading * half)
end

-- One frame of an active turn. Returns true while the turn is still running.
local function turnFrame(root: BasePart, hum: Humanoid, speed: number): boolean
	local tr = turning :: Turn
	if tr.arc then
		return bendFrame(root, hum, speed, tr)
	end
	local el = os.clock() - tr.start
	local u = math.min(el / tr.dur, 1)
	local e = easeOutCubic(u)
	local a, b = tr.p0:Lerp(tr.c, e), tr.c:Lerp(tr.pe, e)
	local pos = a:Lerp(b, e)
	local tangent = (b - a)
	tangent = tangent.Magnitude > 1e-3 and tangent.Unit or tr.h1
	local p = Vector3.new(pos.X, root.Position.Y, pos.Z)
	root.CFrame = CFrame.lookAt(p, p + tangent)
	root.AssemblyLinearVelocity = tangent * speed + Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
	hum.WalkSpeed = speed
	hum:Move(tangent, false)

	-- the camera's direction follows the same curve in the same time (drawn in JJRunCam)
	turnCamLook = CFrame.Angles(0, -tr.dir * e * math.pi / 2, 0):VectorToWorldSpace(tr.h0)
	turnRoll = if u < 1 then -TURN_ROLL * math.sin(math.pi * u) * tr.dir else 0
	if u >= 1 then
		turning = nil
		return false
	end
	return true
end

local shieldUsedAt = -99
function Runner.stumble(reason: string): boolean
	local t = os.clock()
	if t < stumbleUntil then
		return false
	end
	-- a Shell Shield takes the bump (the server clears it and every client pops it)
	if player:GetAttribute("Shield") and t - shieldUsedAt > 1 then
		shieldUsedAt = t
		player:SetAttribute("Shield", nil) -- one bump only (the server clears its copy at the end)
		stumbleUntil = t + 0.4 -- a short grace so the same obstacle doesn't hit twice
		-- (no shields in deliveries)
		return false
	end
	stumbleUntil = t + Config.StumbleSeconds
	Runner.onStumble:Fire(reason)
	return true
end

-- hit an obstacle: a stumble, and the delivery clock loses BumpSeconds (the server takes it)
local function bump(reason: string)
	Sfx.play("WallHit")
	if Runner.stumble(reason) then
		Net.fire("RunBump")
		Runner.onBump:Fire(Config.BumpSeconds)
	end
end

function Runner.isSliding(): boolean
	return os.clock() < slideUntil
end

local function running(): boolean
	return player:GetAttribute("State") == "Running"
end

local function shiftLane(side: number)
	-- at a corner the press is the turn, not a lane change (2026-11-22: it did both)
	if not running() or turning or nearCorner() then
		return
	end
	local to = math.clamp(lane + side, -1, 1)
	if to ~= lane then
		lane = to
		laneChangedAt = os.clock()
		laneFrom = laneWant
		laneLean = math.rad(2.5) * side
		local w = Sfx.play("Near")
		if w then
			w.Volume *= 0.45
			w.PlaybackSpeed = 1.25
		end
	end
end

local function slide()
	if not running() then
		return
	end
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if hum and hum.FloorMaterial ~= Enum.Material.Air then
		if os.clock() > slideUntil then
			Sfx.play("Slide")
		end
		slideUntil = os.clock() + Config.SlideSeconds
	end
end

-- Jump buffer + coyote time: a press counts for 0.2 s (so pressing just before landing still
-- jumps), and you can still jump 0.12 s after running off an edge or over a seam between tiles.
-- The jump is started with ChangeState, which acts this frame (Humanoid.Jump waits for the
-- humanoid's own state update).
local jumpWanted = -1
local lastGrounded = -1
-- Just after a jump the feet still read the floor for a few frames (FloorMaterial lags), which
-- let a quick second tap jump again in mid-air. The floor doesn't count until this long after.
local lastJumpAt = -1
local JUMP_LOCK = 0.35
local NEAR_WINDOW = 0.45 -- a dodge this soon before passing an obstacle is a near miss
local function jump()
	if not running() then
		return
	end
	jumpWanted = os.clock()
end

local headingFresh = false -- a new run: take the first street's heading straight away
local function resetRun()
	local h = player:GetAttribute("RunHeading")
	heading = if typeof(h) == "Vector3" then snapQuarter(h) else Vector3.new(0, 0, -1)
	headingFresh = true
	slideUntil, stumbleUntil = 0, 0
	lane, laneChangedAt, laneFrom, laneWant = 0, -1, 0, 0
	nearChecked = {}
	stopSlideAnim()
	usedJunctions, hitObstacles, collected = {}, {}, {}
	extractSent = {}
	headingMismatchSince = 0
	turning = nil
	tarUntil, mudUntil, windUntil = 0, 0, 0
	local c = player.Character
	endZip(c and c:FindFirstChildOfClass("Humanoid"))
	endVine(c and c:FindFirstChildOfClass("Humanoid"))
end

local function grabZip(trigger: Instance, root: BasePart, hum: Humanoid)
	local folder = trigger.Parent and trigger.Parent:FindFirstChild("Zips")
	if not folder then
		return
	end
	local cables: { BasePart } = {}
	for _, c in folder:GetChildren() do
		if c:IsA("BasePart") and c:GetAttribute("Lane") then
			cables[c:GetAttribute("Lane") :: number] = c
		end
	end
	if #cables == 0 then
		return
	end
	local right = rightOf(heading)
	local best, bestD = 1, math.huge
	for lane, c in cables do
		local a = cableAB(c)
		local d = math.abs((root.Position - a):Dot(right))
		if d < bestD then
			best, bestD = lane, d
		end
	end
	local a, b = cableAB(cables[best])
	local s = math.max(0, (root.Position - a):Dot((b - a).Unit))
	zip = { cables = cables, lane = best, s = s, from = nil, swStart = 0, held = true }
	hum.PlatformStand = true
	startHang(hum)
	if zipSound then
		zipSound:Destroy()
	end
	zipSound = Sfx.play("Zip")
end

local function grabVine(trigger: Instance, root: BasePart, hum: Humanoid)
	local folder = trigger.Parent and trigger.Parent:FindFirstChild("Vines")
	if not folder then
		return
	end
	local parts: { BasePart } = {}
	for i = 1, trigger:GetAttribute("N") :: number do
		local p = folder:FindFirstChild("V" .. i) :: BasePart?
		if not p then
			return
		end
		parts[i] = p
	end
	local gap = trigger:GetAttribute("Gap") :: number
	local dir = trigger:GetAttribute("Dir") :: Vector3
	local p1 = parts[1]:GetAttribute("Pivot") :: Vector3
	-- start where you are along the swing (never before the first catch point)
	local s = math.clamp((root.Position - p1):Dot(dir), -gap / 2, 0)
	vine = {
		parts = parts,
		dir = dir,
		gap = gap,
		len = trigger:GetAttribute("Len") :: number,
		s = s,
		endS = (#parts - 1) * gap + gap / 2,
	}
	hum.PlatformStand = true
	vineK = 0
	startHang(hum)
end

-- One frame on the vines: faster at the bottom of each swing, slower near the top.
local function vineFrame(root: BasePart, hum: Humanoid, speed: number, dt: number)
	local v = vine :: Vine
	local k = math.clamp(math.floor((v.s + v.gap / 2) / v.gap) + 1, 1, #v.parts)
	local pivot = v.parts[k]:GetAttribute("Pivot") :: Vector3
	if k ~= vineK then
		vineK = k
		Sfx.play("Vine")
	end
	local dz = v.s - (k - 1) * v.gap
	local drop = math.sqrt(math.max(v.len * v.len - dz * dz, 0))
	-- pendulum feel: 0.75x at the catch height, ~1.25x at the bottom
	local lowest = v.len - math.sqrt(v.len * v.len - (v.gap / 2) ^ 2)
	local depth = (drop - (v.len - lowest)) / lowest
	v.s += speed * (0.75 + 0.5 * depth) * dt
	local hand = pivot + v.dir * dz - Vector3.new(0, drop, 0)
	-- the vine you hold points at your hand; the others hang still
	for i, p in v.parts do
		if i == k then
			p.CFrame = CFrame.lookAt((pivot + hand) / 2, hand) * CFrame.Angles(math.pi / 2, 0, 0)
		else
			p.CFrame = p:GetAttribute("Rest") :: CFrame
		end
	end
	if v.s >= v.endS then
		-- thrown off the last vine onto the far ledge
		endVine(hum)
		root.CFrame = CFrame.lookAt(
			hand - Vector3.new(0, VINE_HANG, 0),
			hand - Vector3.new(0, VINE_HANG, 0) + heading
		)
		root.AssemblyLinearVelocity = heading * speed + Vector3.new(0, 16, 0)
		return
	end
	local at = hand - Vector3.new(0, VINE_HANG, 0)
	-- lean into the swing
	local tilt = math.atan2(dz, drop)
	root.CFrame = CFrame.lookAt(at, at + heading) * CFrame.Angles(-tilt * 0.5, 0, 0)
	root.AssemblyLinearVelocity = v.dir * speed
end

-- One frame on the zipline: slide up the cable, hop lanes on a left/right press, drop at a cut.
local function zipFrame(root: BasePart, hum: Humanoid, speed: number, steer: number, dt: number)
	local z = zip :: Zip
	local t = os.clock()
	local pressed = math.abs(steer) > 0.5
	if pressed and not z.held and not z.from then
		local target = z.lane + math.sign(steer)
		if z.cables[target] then
			z.from = z.lane
			z.lane = target
			z.swStart = t
		end
	end
	z.held = pressed
	local cable = z.cables[z.lane]
	local a, b = cableAB(cable)
	local len = (b - a).Magnitude
	local dir = (b - a).Unit
	z.s += speed * dt
	local p = zipPos(cable, z.s)
	if z.from then
		local u = math.min((t - z.swStart) / ZIP_SWITCH, 1)
		local e = easeOutCubic(u)
		p = zipPos(z.cables[z.from], z.s):Lerp(p, e)
			+ Vector3.new(0, 2.2 * math.sin(math.pi * u), 0)
		if u >= 1 then
			z.from = nil
		end
	end
	local cut = cable:GetAttribute("Cut") :: number
	if not z.from and cut < 1 and z.s >= len * cut then
		-- The line snapped: let go and fall.
		endZip(hum)
		root.AssemblyLinearVelocity = dir * speed * 0.5 + Vector3.new(0, -4, 0)
		Runner.onStumble:Fire("The line snapped!")
		return
	end
	if z.s >= len then
		endZip(hum)
		root.CFrame = CFrame.lookAt(p, p + heading) * CFrame.new(0, -ZIP_HANG + 3, -2)
		root.AssemblyLinearVelocity = heading * speed + Vector3.new(0, 10, 0)
		return
	end
	local at = p - Vector3.new(0, ZIP_HANG, 0)
	root.CFrame = CFrame.lookAt(at, at + heading)
	root.AssemblyLinearVelocity = dir * speed
end

-- What the sensors look at: your own course when the server named it (town courses share
-- streets, so another route's turns and walls must not touch you), else every course.
local function myPath(): Instance?
	local path = workspace:FindFirstChild("Path")
	local seed = player:GetAttribute("Course")
	if path and seed then
		return path:FindFirstChild("Course" .. tostring(seed)) or path
	end
	return path
end

local cornersOf: Instance? = nil
local corners: { BasePart } = {}
-- an untaken corner within reach: from just before the press window (Junction turns use a
-- press up to 0.35 s early) until you're through the square
nearCorner = function(): boolean
	local path = myPath()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if path == nil or root == nil then
		return false
	end
	local speed = (player:GetAttribute("RunSpeed") :: number?) or Config.RunSpeedStart
	if cornersOf ~= path then -- found once per course: a whole-course scan on every press hitched
		cornersOf, corners = path, {}
		for _, j in path:GetDescendants() do
			if j.Name == "Junction" and j:IsA("BasePart") and not j:GetAttribute("Auto") then
				table.insert(corners, j)
			end
		end
	end
	for _, j in corners do
		if j.Parent and not usedJunctions[j] then
			local rel = (j.Position - root.Position) * Vector3.new(1, 0, 1)
			local ahead = rel:Dot(heading)
			local half = j.Size.X / 2
			if
				ahead > -half
				and ahead < half + speed * 0.4
				and (rel - heading * ahead).Magnitude < half + 4
			then
				return true
			end
		end
	end
	return false
end

-- One tick per gem, a step higher for each gem in a row (like coins in Subway Surfers),
-- back to the bottom after a pause. Gems taken in the same frame were heard as one sound, so
-- each chime waits its turn, a beat after the last.
local gemStreak, lastGem, nextChime = 0, 0, 0
local function gemChime()
	local now = os.clock()
	gemStreak = if now - lastGem < 2 then math.min(gemStreak + 1, 12) else 0
	lastGem = now
	-- the same tick, climbing the same way, as the gem count on the delivery stamp screen
	local pitch = 1.1 + gemStreak * 0.07
	local at = math.max(now, nextChime)
	nextChime = at + 0.09
	task.delay(at - now, function()
		Sounds.play("Gem", pitch)
	end)
end

-- Juice, gems and boxes near you. Called every frame, also while swinging on a vine or riding a
-- zipline (those return early from step), with a tall box so cans over a jump still count.
local function collectNear(root: BasePart)
	local path = myPath()
	if not path then
		return
	end
	local p = OverlapParams.new()
	p.FilterType = Enum.RaycastFilterType.Include
	p.FilterDescendantsInstances = { path }
	local r = Config.BottlePickupRadius + 2
	local magnet = workspace:GetServerTimeNow() < (player:GetAttribute("MagnetUntil") or 0)
	local box = if magnet then Vector3.new(60, 24, 60) else Vector3.new(r, 14, r)
	for _, part in workspace:GetPartBoundsInBox(root.CFrame, box, p) do
		local far = (part.Position - root.Position).Magnitude > r
		if far and part:GetAttribute("Kind") ~= "Gem" then
			continue -- the magnet only pulls gems
		end
		if far and CollectionService:HasTag(part, "Bottle") then
			-- the gem flies to you (drawn here only), then counts as picked up
			local id = part:GetAttribute("BottleId") :: number
			if id and not collected[id] then
				local from = part.CFrame
				local t0 = os.clock()
				task.spawn(function()
					while os.clock() - t0 < 0.22 and root.Parent do
						local k = (os.clock() - t0) / 0.22
						part.CFrame = from:Lerp(root.CFrame, k * k)
						RunService.RenderStepped:Wait()
					end
				end)
			end
		end
		if CollectionService:HasTag(part, "Bottle") then
			local id = part:GetAttribute("BottleId") :: number
			if id and not collected[id] then
				collected[id] = true
				part.LocalTransparencyModifier = 1
				for _, d in part:GetDescendants() do
					if d:IsA("BasePart") then
						d.LocalTransparencyModifier = 1
					elseif d:IsA("SurfaceGui") or d:IsA("Light") or d:IsA("ParticleEmitter") then
						d.Enabled = false -- the ? box is drawn with these
					end
				end
				Runner.onPickup:Fire(part:GetAttribute("Kind") or "Juice")
				Net.fire("RunPickup", id)
				if part:GetAttribute("Kind") == "Gem" then
					gemChime()
				end
			end
		end
	end
end

local function step()
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	local isRunning = running()
	if isRunning ~= wasRunning then
		wasRunning = isRunning
		resetRun()
		if hum then
			if isRunning then
				baseHip = hum.HipHeight
				hum.AutoRotate = true
			elseif baseHip then
				hum.HipHeight = baseHip
				hum.WalkSpeed = 16
			end
		end
	end
	local cam = workspace.CurrentCamera
	if not isRunning or not hum or not root then
		-- (still on the board while dizzy after a crash: keep the riding pose)
		Skate.step(c, hum, player:GetAttribute("Skating") == true, 0, true, false, 1 / 60)
		if cam and wasFov then
			wasFov = false
			cam.FieldOfView = FOV_BASE
		end
		return
	end
	local animator = hum:FindFirstChildOfClass("Animator")
	if animator then
		for _, tr in animator:GetPlayingAnimationTracks() do
			local n = tr.Animation and tr.Animation.Name
			if (n == "RunAnim" or n == "WalkAnim") and tr.Speed > RUN_ANIM_MAX then
				tr:AdjustSpeed(RUN_ANIM_MAX)
			end
		end
	end
	if cam then
		wasFov = true
		local v = root.AssemblyLinearVelocity
		local flat = Vector3.new(v.X, 0, v.Z).Magnitude
		local kick = Settings.get("SpeedZoom") and (FOV_RUN - FOV_BASE) or 0
		local want = FOV_BASE + kick * math.clamp((flat - 16) / 30, 0, 1.3)
		cam.FieldOfView += (want - cam.FieldOfView) * 0.08
	end
	local t = os.clock()
	local dt = math.min(t - lastClock, 0.1)
	lastClock = t

	local hs = hum:GetState()
	if
		hum.FloorMaterial ~= Enum.Material.Air
		and hs ~= Enum.HumanoidStateType.Jumping
		and hs ~= Enum.HumanoidStateType.Freefall
		and t - lastJumpAt > JUMP_LOCK
	then
		lastGrounded = t
	end
	if
		t - jumpWanted < 0.2
		and t - lastGrounded < 0.12
		and hs ~= Enum.HumanoidStateType.Jumping
	then
		jumpWanted = -1
		lastGrounded = -1
		lastJumpAt = t
		slideUntil = 0
		hum:ChangeState(Enum.HumanoidStateType.Jumping)
		Sfx.play("Jump")
		if player:GetAttribute("Skating") then
			Skate.ollie()
		end
	end

	if turning then
		local speed = player:GetAttribute("RunSpeed") or Config.RunSpeedStart
		if t < stumbleUntil then
			speed *= Config.StumbleSpeedMul
		end
		turnFrame(root, hum, speed)
		return
	end

	-- Input
	-- Keyboard and gamepad are read directly (the control module's move vector stayed zero
	-- in testing); touch falls back to the control module's thumbstick.
	local steer = 0
	if
		UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left)
	then
		steer -= 1
	end
	if
		UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right)
	then
		steer += 1
	end
	-- the gamepad stick changes lane as it's pushed past halfway (once per push); keys change
	-- lane in JJLane, so a held key mustn't count here too (it moved you two lanes)
	local stick = 0
	for _, io in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
		if io.KeyCode == Enum.KeyCode.Thumbstick1 and math.abs(io.Position.X) > 0.15 then
			stick = io.Position.X
		end
	end
	if steer == 0 then
		steer = stick
	end
	local stickSide = if math.abs(stick) > 0.6 then math.sign(stick) else 0
	if stickSide ~= 0 and stickSide ~= stickWas then
		shiftLane(stickSide)
	end
	stickWas = stickSide
	if steer == 0 then
		steer = arrowSteer(t)
	end
	if steer == 0 and controls and not Device.prefersTouch() then
		local mv = controls:GetMoveVector()
		steer = mv.X
	end
	steer = math.clamp(steer, -1, 1)
	if math.abs(steer) > 0.45 then
		local s = math.sign(steer)
		if s ~= lastSteerSign or t - lastSteerTime > 0.05 then
			lastSteerSign = s
		end
		lastSteerTime = t
	end
	-- a flick that already ended still counts as a turn press for a moment
	if flickSign ~= 0 and t - flickTime < 0.35 and t - lastSteerTime > 0.02 then
		lastSteerSign = flickSign
		lastSteerTime = flickTime
	end

	-- Speed
	local speed = player:GetAttribute("RunSpeed") or Config.RunSpeedStart
	if t < stumbleUntil then
		speed *= Config.StumbleSpeedMul
	end
	if workspace:GetServerTimeNow() < (player:GetAttribute("SlowUntil") or 0) then
		speed *= Config.DartSlowMul
	end
	local st = workspace:GetServerTimeNow()
	if st < (player:GetAttribute("SpeedUntil") or 0) then
		speed *= 1.35
	end
	-- hit by someone's ability: hexed runs 10% slower; speared / frozen / bubbled stops dead
	if st < (player:GetAttribute("HexUntil") or 0) then
		speed *= 0.9
	end
	local held = st < (player:GetAttribute("HeldUntil") or 0)
	if held then
		speed = 0
		if player:GetAttribute("HeldKind") == "bubble" then
			-- the bubble floats you up a little
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(0, math.max(v.Y, 6), 0)
		end
	end
	if t < tarUntil then
		speed *= 0.45
	end
	if t < mudUntil then
		speed *= 1.25
	end
	if player:GetAttribute("Skating") then
		speed *= SKATE_SPEED
	end
	-- out of juice: the first 4 pulses only stumble, then every pulse costs 8% speed (down to 50%)
	if (player:GetAttribute("Juice") or 100) > 0 then
		emptyPulses = 0
	elseif emptyPulses > 4 then
		speed *= math.max(0.5, 1 - 0.08 * (emptyPulses - 4))
	end
	collectNear(root)
	-- the rider's pose on the board (off while hanging on a zip or vine: their own pose)
	Skate.step(
		c,
		hum,
		player:GetAttribute("Skating") == true and not zip and not vine,
		steer,
		hum.FloorMaterial ~= Enum.Material.Air,
		t < slideUntil,
		dt
	)
	if zip then
		zipFrame(root, hum, speed * 1.05, steer, dt)
		return
	end
	if vine then
		vineFrame(root, hum, speed, dt)
		return
	end

	-- Gadgets: Grapple Vine launches you forward; while flying you never drop below where you took off.
	local leapAt = player:GetAttribute("LeapAt") or 0
	if leapAt ~= lastLeap then
		lastLeap = leapAt
		if st - leapAt < 1 then
			flyY = root.Position.Y + 6
			root.AssemblyLinearVelocity = heading * 95 + Vector3.new(0, 45, 0)
		end
	end
	-- Rocket Boots: a huge jump straight up and on
	local rocketAt = player:GetAttribute("RocketAt") or 0
	if rocketAt ~= lastRocket then
		lastRocket = rocketAt
		if st - rocketAt < 1 then
			root.AssemblyLinearVelocity = heading * 50 + Vector3.new(0, 105, 0)
			Sfx.play("Jump")
		end
	end
	if hum.FloorMaterial ~= Enum.Material.Air then
		lastGroundY = root.Position.Y
	end
	if st < (player:GetAttribute("FlyUntil") or 0) then
		if not flyY then
			-- Glider used while falling (below where you last stood): it lifts you back up to
			-- just above that height, then you glide on
			local y = root.Position.Y
			flyY = if lastGroundY and y < lastGroundY - 2 then lastGroundY + 3 else y
		end
		local fy = flyY :: number
		if root.Position.Y < fy then
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity =
				Vector3.new(v.X, math.max(v.Y, math.min(70, (fy - root.Position.Y) * 10)), v.Z)
		end
	else
		flyY = nil
	end

	-- Slide pose (greybox: drop the hip so the body ducks under logs)
	local sliding = t < slideUntil
	local track = slideTrackFor(hum)
	if track then
		if sliding and not track.IsPlaying and not player:GetAttribute("Skating") then
			track:Play(0.08)
		elseif not sliding and track.IsPlaying then
			track:Stop(0.12) -- cut when the slide ends (or a jump cancels it)
		end
	end
	if baseHip then
		-- on the skateboard: stand on its deck
		local lift = if player:GetAttribute("Skating") then SKATE_LIFT else 0
		if baseHip > 1 then
			hum.HipHeight = (if sliding then math.max(0.4, baseHip - 1.6) else baseHip) + lift
		else
			hum.HipHeight = baseHip + lift
		end
	end

	-- Sensors: one box around the body (shorter while sliding) and one wider box for bottles.
	local path = myPath()
	if path then
		params.FilterDescendantsInstances = { path }
		local feetY = root.Position.Y - root.Size.Y / 2 - hum.HipHeight
		local bodyTop = sliding and 2.3 or 4.8
		local centre =
			Vector3.new(root.Position.X, feetY + 0.3 + (bodyTop - 0.3) / 2, root.Position.Z)
		local parts = workspace:GetPartBoundsInBox(
			CFrame.new(centre),
			Vector3.new(3, bodyTop - 0.3, 3),
			params
		)
		for _, part in parts do
			if CollectionService:HasTag(part, "Junction") then
				local dir = part:GetAttribute("Turn") :: number?
				local out = part:GetAttribute("Out") :: Vector3?
				if usedJunctions[part] or turning then
					-- already taken (or mid-turn)
				elseif part:GetAttribute("Bend") then
					-- a curve on a route: it runs you round it
					usedJunctions[part] = true
					bendAt(
						part:GetAttribute("Bend") :: number,
						part:GetAttribute("Centre") :: Vector3
					)
				elseif part:GetAttribute("Fork") then
					-- T-junction: swipe left or right to take that route (there is no straight on;
					-- no swipe and you hit the dead end, see TurnWall below)
					if lastSteerSign ~= 0 and t - lastSteerTime < 0.35 then
						usedJunctions[part] = true
						turnAt(lastSteerSign, part :: BasePart)
					end
				elseif out then
					-- merge: a side route coming in from the side is turned onto the way ahead
					usedJunctions[part] = true
					local side = rightOf(heading):Dot(out)
					if math.abs(side) > 0.5 then
						turnAt(side > 0 and 1 or -1, part :: BasePart)
					end
				elseif part:GetAttribute("Auto") and dir then
					-- a corner turns you itself (2026-11-22: every run, not just the tutorial)
					usedJunctions[part] = true
					cornerAt(dir, part :: BasePart)
				elseif dir and lastSteerSign == dir and t - lastSteerTime < 0.35 then
					usedJunctions[part] = true
					turnAt(dir, part :: BasePart)
				end
			elseif CollectionService:HasTag(part, "Extract") then
				-- on a gate's pod: extract (the server checks you really are there; ask again
				-- if no answer came, e.g. the first ask arrived while it still saw you on the path)
				local at = extractSent[part]
				if not at or t - at > 0.5 then
					extractSent[part] = t
				end
			elseif CollectionService:HasTag(part, "TurnWall") then
				-- TurnWall lives in the piece's Solid folder; the Junction is on the piece model.
				local model = part:FindFirstAncestorOfClass("Model")
				local j = model and model:FindFirstChild("Junction") :: BasePart?
				if j and not usedJunctions[j] then
					-- Missed the corner: forced turn, stumble. At a T-junction (Fork) there is no
					-- right way: a random side.
					usedJunctions[j] = true
					if part:GetAttribute("Fork") then
						turnAt(if math.random() < 0.5 then -1 else 1, j)
						bump("Pick a side!")
					else
						turnAt(part:GetAttribute("Turn") :: number, j)
						bump("Missed the turn")
					end
				end
			elseif CollectionService:HasTag(part, "Block") then
				if not hitObstacles[part] then
					hitObstacles[part] = true
					bump("Hit a wall")
				end
			elseif CollectionService:HasTag(part, "Spike") then
				if not hitObstacles[part] then
					hitObstacles[part] = true
					bump("Spiked")
				end
			elseif CollectionService:HasTag(part, "Tar") then
				tarUntil = t + 0.15
			elseif CollectionService:HasTag(part, "Mud") then
				mudUntil = t + 0.15
			elseif CollectionService:HasTag(part, "Wind") then
				windUntil = t + 0.15
				windSide = part:GetAttribute("Side") :: number
				windRight = part:GetAttribute("Right") :: Vector3
			elseif CollectionService:HasTag(part, "Warn") then
				if not usedJunctions[part] then
					usedJunctions[part] = true
					Runner.onWarn:Fire(part:GetAttribute("Text"), part)
				end
			elseif CollectionService:HasTag(part, "VineStart") then
				if not vine and not zip and not usedJunctions[part] then
					usedJunctions[part] = true
					grabVine(part, root, hum)
				end
			elseif CollectionService:HasTag(part, "ZipStart") then
				if not zip and not usedJunctions[part] then
					usedJunctions[part] = true
					grabZip(part, root, hum)
				end
			elseif CollectionService:HasTag(part, "Duck") then
				if not hitObstacles[part] then
					hitObstacles[part] = true
					bump("Bonk")
				end
			end
		end
		-- Safety: if the floor under us has a heading we don't match for a while
		-- (outside corners), snap to it.
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Include
		rp.FilterDescendantsInstances = { path }
		local hit = workspace:Raycast(root.Position, Vector3.new(0, -12, 0), rp)
		local floorHeading = hit and hit.Instance:GetAttribute("Heading") :: Vector3?
		local onCorner = hit and hit.Instance:GetAttribute("Corner")
		if onCorner then
			headingMismatchSince = 0
		elseif floorHeading then
			local fh = snapQuarter(floorHeading)
			if headingFresh then
				-- a run doesn't always start heading north (the tutorial starts part-way along
				-- a route): face the street you landed on at once
				heading, headingFresh = fh, false
				headingMismatchSince = 0
			elseif fh:Dot(heading) < 0.9 then
				if headingMismatchSince == 0 then
					headingMismatchSince = t
				elseif t - headingMismatchSince > 0.6 then
					heading = fh
					headingMismatchSince = 0
				end
			else
				headingMismatchSince = 0
			end
		end
	end

	-- Near misses (2026-11-22): an obstacle you pass without touching, close, right after you
	-- dodged it (a lane change, a jump or a slide within NEAR_WINDOW) is CLOSE! +gems
	if path then
		local wide = workspace:GetPartBoundsInBox(root.CFrame, Vector3.new(30, 12, 8), params)
		for _, part in wide do
			if nearChecked[part] or hitObstacles[part] then
				continue
			end
			local isBlock = CollectionService:HasTag(part, "Block")
			local isDuck = CollectionService:HasTag(part, "Duck")
			if not (isBlock or isDuck) then
				continue
			end
			local rel = part.Position - root.Position
			local along = rel:Dot(heading)
			if along > 1 then
				continue -- not reached yet
			end
			nearChecked[part] = true -- passed: decide once
			local close = false
			if isDuck then
				close = t < slideUntil and t - (slideUntil - Config.SlideSeconds) < NEAR_WINDOW
			elseif part.Name == "Root" then
				close = t - lastJumpAt < NEAR_WINDOW + 0.15
			else
				-- a lane blocker: how far your side was from its edge
				local half = part.Size.X / 2
				local gap = math.abs(rel:Dot(rightOf(heading))) - half - 1.5
				close = gap < 4 and t - laneChangedAt < NEAR_WINDOW
			end
			if close then
				Net.fire("NearMiss")
				Runner.onNearMiss:Fire(Config.NearMissGems)
			end
		end
	end

	-- Juice empty: stumble every few seconds
	if
		(player:GetAttribute("Juice") or 100) <= 0
		and t - lastEmptyStumble > Config.EmptyStumbleEvery
	then
		lastEmptyStumble = t
		emptyPulses += 1
		Runner.stumble(emptyPulses > 4 and "Out of juice - slowing!" or "Out of juice")
	end

	-- Drive: forward along heading, sideways only to get to your lane (measured from the
	-- street's middle: the floor part under you is centred on it), forward speed constant.
	if path then
		local rp2 = RaycastParams.new()
		rp2.FilterType = Enum.RaycastFilterType.Include
		rp2.FilterDescendantsInstances = { path }
		local fl = workspace:Raycast(root.Position, Vector3.new(0, -12, 0), rp2)
		if fl and CollectionService:HasTag(fl.Instance, "Floor") then
			local lat = (root.Position - fl.Instance.Position):Dot(rightOf(heading))
			local u = math.clamp((t - laneChangedAt) / LANE_DASH, 0, 1)
			u = 1 - (1 - u) * (1 - u)
			laneWant = laneFrom + (lane * LANE_W - laneFrom) * u
			-- placed exactly on the eased path each frame (no momentum: steering the Humanoid
			-- overshot the lane by ~2.6 studs and drifted back)
			local side = rightOf(heading)
			local fix = laneWant - lat
			if math.abs(fix) > 0.01 and math.abs(fix) < LANE_W * 2.5 then
				root.CFrame += side * fix
			end
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = v - side * v:Dot(side)
		end
	end
	local dir = heading * speed
	if t < windUntil then
		-- gusts: a steady push toward the open edge that swells and eases; full steer beats it
		local gust = 0.75 + 0.3 * math.sin(t * 2.6)
		dir += windRight * windSide * gust * Config.SteerFactor * 0.95 * speed
	end
	hum.WalkSpeed = dir.Magnitude
	hum:Move(dir.Unit, false)
end

-- Phone arrows: two buttons bottom-left instead of a joystick. Holding one steers that way at
-- full lock; a tap is a short nudge (length from the Steering setting) and also counts as a turn
-- press at a corner, registered the moment the finger goes DOWN (a swipe only registered when the
-- finger lifted, which made corners late on phones).
local NUDGE = { 0.1, 0.14, 0.18, 0.24, 0.3 }
local arrowHeld: { [number]: InputObject? } = { [-1] = nil, [1] = nil }
local arrowPress: { [number]: number } = { [-1] = 0, [1] = 0 }
local arrowGui: ScreenGui? = nil

arrowSteer = function(t: number): number
	local best, bestT = 0, -1
	for side, at in arrowPress do
		local active = arrowHeld[side] ~= nil or t - at < (NUDGE[Settings.get("Steer")] or 0.18)
		if active and at > bestT then
			best, bestT = side, at -- the most recent press wins, so switching is instant
		end
	end
	return best
end

local function pressArrow(side: number, io: InputObject)
	shiftLane(side)
	arrowHeld[side] = io
	arrowPress[side] = os.clock()
	lastSteerSign, lastSteerTime = side, os.clock()
	flickSign, flickTime = side, os.clock()
end

-- Phone layout during a run (all from ActionButton): arrows bottom-left, Jump and Slide
-- bottom-right (Slide left of Jump, both under the right thumb), gadget slots bottom-centre
-- (client/Lobby). Roblox's own jump button is hidden while running so there is only one.
local function layoutSize(): number
	local v = workspace.CurrentCamera.ViewportSize
	local short = math.min(v.X, v.Y)
	-- phones (short side < 500 px), tablets such as Samsung Tabs (larger): thumb-sized either way
	-- tablets get noticeably bigger buttons: the thumbs reach less far across a big screen
	return if short < 500 then 86 elseif short < 800 then 124 else 140
end

local function makeArrows()
	local pg = player:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "RunButtons"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Enabled = false
	gui.Parent = pg
	arrowGui = gui
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.Parent = gui
	local buttons: { [string]: GuiObject } = {}

	local function hookPress(
		b: GuiButton,
		setPressed: (boolean) -> (),
		onDown: (InputObject) -> (),
		onUp: (InputObject) -> ()?
	)
		local held: InputObject? = nil
		b.InputBegan:Connect(function(io)
			if
				io.UserInputType == Enum.UserInputType.Touch
				or io.UserInputType == Enum.UserInputType.MouseButton1
			then
				held = io
				setPressed(true)
				onDown(io)
			end
		end)
		-- released anywhere on screen (a GuiButton drops the touch once the finger slides off it)
		UserInputService.InputEnded:Connect(function(io)
			if held == io then
				held = nil
				setPressed(false)
				if onUp then
					onUp(io)
				end
			end
		end)
	end

	for _, side in { -1, 1 } do
		local b, setPressed =
			ActionButton.make(holder, layoutSize(), side < 0 and "left" or "right")
		buttons[side < 0 and "Left" or "Right"] = b
		hookPress(b, setPressed, function(io)
			pressArrow(side, io)
		end, function(io)
			if arrowHeld[side] == io then
				arrowHeld[side] = nil
			end
		end)
	end
	local jb, jumpPressed = ActionButton.make(holder, layoutSize(), "up")
	buttons.Jump = jb
	hookPress(jb, jumpPressed, function()
		jump()
	end)
	local sb, slidePressed = ActionButton.make(holder, layoutSize(), "down")
	buttons.Slide = sb
	hookPress(sb, slidePressed, function()
		slide()
	end)

	local function place()
		local s = layoutSize()
		local m, gap = 24, 18
		for _, b in buttons do
			b.Size = UDim2.fromOffset(s, s)
			b.AnchorPoint = Vector2.new(0, 1)
		end
		buttons.Left.Position = UDim2.new(0, m, 1, -m)
		buttons.Right.Position = UDim2.new(0, m + s + gap, 1, -m)
		buttons.Jump.AnchorPoint = Vector2.new(1, 1)
		buttons.Slide.AnchorPoint = Vector2.new(1, 1)
		-- Jump in the corner and a little higher (the thumb's resting spot), Slide beside it
		buttons.Jump.Position = UDim2.new(1, -m, 1, -m - s * 0.35)
		buttons.Slide.Position = UDim2.new(1, -m - s - gap, 1, -m)
	end
	place()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(place)

	-- Off the run (lobby, celebrating on the finish) the same gold jump arrow replaces Roblox's
	-- jump button, which stays hidden all the time.
	local lobbyGui = Instance.new("ScreenGui")
	lobbyGui.Name = "LobbyJump"
	lobbyGui.ResetOnSpawn = false
	lobbyGui.IgnoreGuiInset = true
	lobbyGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	lobbyGui.Parent = pg
	local lj, ljPressed = ActionButton.make(lobbyGui, layoutSize(), "up")
	lj.AnchorPoint = Vector2.new(1, 1)
	hookPress(lj, ljPressed, function()
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local st = hum and hum:GetState()
		if
			hum
			and hum.FloorMaterial ~= Enum.Material.Air
			and st ~= Enum.HumanoidStateType.Jumping
			and st ~= Enum.HumanoidStateType.Freefall
			and os.clock() - lastJumpAt > JUMP_LOCK
		then
			lastJumpAt = os.clock()
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end)
	local function placeLobby()
		local s = layoutSize()
		lj.Size = UDim2.fromOffset(s, s)
		lj.Position = UDim2.new(1, -24, 1, -24 - s * 0.35)
	end
	placeLobby()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(placeLobby)
	-- Roblox shows the move stick's resting "hint" ring at spawn, then fades it: hide it until
	-- the first touch, so the lobby doesn't flash a joystick that then disappears.
	local touchedOnce = false
	UserInputService.TouchStarted:Connect(function()
		touchedOnce = true
	end)
	-- our jump button on, Roblox's off, kept that way by events, not a timer:
	-- * ours shows in the lobby (not mid-run, not in the workshop): redone whenever the State
	--   or InWorkshop attribute or the run buttons change
	-- * Roblox's is hidden the moment its TouchGui makes one or shows it again (it does after
	--   GuiService.TouchControlsEnabled flips, which the workshop does)
	local function lobbyJump()
		local st = player:GetAttribute("State")
		lobbyGui.Enabled = not gui.Enabled
			and (st == nil or st == "Lobby" or st == "Finished")
			and not player:GetAttribute("InWorkshop") -- no jump button over the workshop
	end
	lobbyJump()
	player:GetAttributeChangedSignal("State"):Connect(lobbyJump)
	player:GetAttributeChangedSignal("InWorkshop"):Connect(lobbyJump)
	gui:GetPropertyChangedSignal("Enabled"):Connect(lobbyJump)
	local function watch(d: Instance)
		if d.Name == "JumpButton" and d:IsA("GuiObject") and d:FindFirstAncestor("TouchGui") then
			d.Visible = false
			d:GetPropertyChangedSignal("Visible"):Connect(function()
				if d.Visible then
					d.Visible = false
				end
			end)
		elseif
			not touchedOnce
			and (d.Name == "ThumbstickStart" or d.Name == "ThumbstickEnd")
			and d:IsA("ImageLabel")
		then
			d.ImageTransparency = 1 -- the stick's resting hint, until the first touch
		end
	end
	for _, d in pg:GetDescendants() do
		watch(d)
	end
	pg.DescendantAdded:Connect(watch)
end

local function initTouch()
	UserInputService.TouchStarted:Connect(function(io, processed)
		if processed or touchId or not running() then
			return
		end
		local cam = workspace.CurrentCamera
		if cam and io.Position.X > cam.ViewportSize.X * 0.6 then
			return
		end
		touchId = io
		touchStart = Vector2.new(io.Position.X, io.Position.Y)
		touchAnchor = touchStart
		touchStartTime = os.clock()
		touchSteer = 0
	end)
	UserInputService.TouchMoved:Connect(function(io)
		if io ~= touchId then
			return
		end
		local p = Vector2.new(io.Position.X, io.Position.Y)
		local dx = p.X - touchAnchor.X
		-- the anchor follows the finger past full lock, so reversing responds at once
		if math.abs(dx) > TOUCH_FULL then
			touchAnchor = Vector2.new(p.X - math.sign(dx) * TOUCH_FULL, touchAnchor.Y)
			dx = p.X - touchAnchor.X
		end
		-- Steering setting: how far a drag goes for full steer (Normal = TOUCH_FULL)
		touchSteer = dx / (TOUCH_FULL * STEER_REACH[Settings.get("Steer")])
	end)
	UserInputService.TouchEnded:Connect(function(io)
		if io ~= touchId then
			return
		end
		touchId = nil
		touchSteer = 0
		local d = Vector2.new(io.Position.X, io.Position.Y) - touchStart
		if os.clock() - touchStartTime < 0.3 and d.Magnitude > 40 then
			if math.abs(d.X) > math.abs(d.Y) then
				flickSign, flickTime = math.sign(d.X), os.clock()
				shiftLane(flickSign)
			elseif d.Y < 0 then
				jump()
			end -- swiping down does nothing: sliding is the Slide button only
		end
	end)
	-- the default thumbstick fights our steer during a run; hide it then, bring it back after
	player:GetAttributeChangedSignal("State"):Connect(function()
		if controls and Device.prefersTouch() then
			if running() then
				controls:Disable()
			else
				controls:Enable()
			end
		end
		touchId, touchSteer = nil, 0
		arrowHeld[-1], arrowHeld[1] = nil, nil
		if arrowGui then
			arrowGui.Enabled = running() or player:GetAttribute("State") == "Countdown"
		end
	end)
	if Device.prefersTouch() then
		task.spawn(makeArrows)
	end
end

-- The vehicle toggle during a run: bottom-centre, where Jungle Juice showed the gadget slots,
-- on every device. Only once you own a vehicle (server sets "Vehicle"); it shows the vehicle
-- itself (the pod pad's floating one, rendered) and tapping it gets on / off. Lit ring = riding.
local function makeVehicleButton()
	local gui = Instance.new("ScreenGui")
	gui.Name = "VehicleToggle"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")
	local touch = Device.prefersTouch()
	local function size(): number
		-- about a ninth of the screen's short side: thumb-sized on phones, small on big screens
		local v = workspace.CurrentCamera.ViewportSize
		local short = math.min(v.X, v.Y)
		if not touch then
			return math.clamp(math.floor(short * 0.08), 56, 72)
		end
		return math.clamp(math.floor(short * 0.16), 60, 88)
	end
	-- the look (the user's reference): a gold ring round a deep teal disc with the vehicle in
	-- it, a round cream key chip on the top-right, and a faint dashed circle round the button
	-- that turns butter and spins while you ride
	local Core = require(ReplicatedStorage.Shared.config.Palette).Core
	local b = Instance.new("TextButton")
	b.Name = "VehicleButton"
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundColor3 = Core.Butter
	b.AnchorPoint = Vector2.new(0.5, 1)
	b.Position = UDim2.new(0.5, 0, 1, -16)
	b.Size = UDim2.fromOffset(size(), size())
	Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
	local rim = Instance.new("UIStroke")
	rim.Color, rim.Thickness = Core.Walnut, 3
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Parent = b
	local press = Instance.new("UIScale")
	press.Parent = b
	b.Parent = gui
	local disc = Instance.new("Frame")
	disc.AnchorPoint = Vector2.new(0.5, 0.5)
	disc.Position = UDim2.fromScale(0.5, 0.5)
	disc.Size = UDim2.fromScale(0.74, 0.74)
	disc.BackgroundColor3 = Core.TealPressed
	Instance.new("UICorner", disc).CornerRadius = UDim.new(1, 0)
	local inner = Instance.new("UIStroke")
	inner.Color, inner.Thickness = Core.Walnut, 2
	inner.Parent = disc
	disc.Parent = b
	-- the dashed circle: small dots round the button
	local dashes = Instance.new("Frame")
	dashes.BackgroundTransparency = 1
	dashes.AnchorPoint = Vector2.new(0.5, 0.5)
	dashes.Position = UDim2.fromScale(0.5, 0.5)
	dashes.Size = UDim2.fromScale(1.5, 1.5)
	dashes.ZIndex = 0
	dashes.Parent = b
	local DASHES = 18
	for i = 1, DASHES do
		local a = i / DASHES * math.pi * 2
		local d = Instance.new("Frame")
		d.AnchorPoint = Vector2.new(0.5, 0.5)
		d.Position = UDim2.fromScale(0.5 + math.cos(a) * 0.5, 0.5 + math.sin(a) * 0.5)
		d.Size = UDim2.new(0.09, 0, 0.03, 0)
		d.Rotation = math.deg(a) + 90
		d.BackgroundColor3 = Core.CreamPaper
		d.BackgroundTransparency = 0.35
		d.BorderSizePixel = 0
		Instance.new("UICorner", d).CornerRadius = UDim.new(1, 0)
		d.Parent = dashes
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		b.Size = UDim2.fromOffset(size(), size())
	end)
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.AnchorPoint = Vector2.new(0.5, 0.5)
	vp.Position = UDim2.fromScale(0.5, 0.5)
	vp.Size = UDim2.fromScale(0.8, 0.8)
	vp.ZIndex = 6
	vp.Parent = disc
	local cam = Instance.new("Camera")
	cam.Parent = vp
	vp.CurrentCamera = cam
	if not touch then
		local k = Instance.new("TextLabel")
		k.BackgroundColor3 = Core.CreamPaper
		k.AnchorPoint = Vector2.new(0.5, 0.5)
		k.Position = UDim2.fromScale(0.92, 0.08)
		k.Size = UDim2.fromScale(0.36, 0.36)
		k.Font = Enum.Font.FredokaOne
		k.TextScaled = true
		k.Text = "Q"
		k.TextColor3 = Core.InkPlum
		k.ZIndex = 10
		Instance.new("UICorner", k).CornerRadius = UDim.new(1, 0)
		local ks = Instance.new("UIStroke", k)
		ks.Color, ks.Thickness = Core.InkPlum, 2
		ks.ApplyStrokeMode = Enum.ApplyStrokeMode.Border -- (else it outlines the letter)
		local kp = Instance.new("UIPadding", k)
		kp.PaddingTop, kp.PaddingBottom = UDim.new(0.14, 0), UDim.new(0.14, 0)
		k.Parent = b
	end
	local function setPressed(on: boolean)
		press.Scale = if on then 0.88 else 1
	end
	RunService.RenderStepped:Connect(function(dt)
		if gui.Enabled and player:GetAttribute("Skating") then
			dashes.Rotation += dt * 60
		end
	end)
	-- the picture: a copy of the floating vehicle on the pods' pads, side on
	-- a copy of the first floating vehicle seen (your pad, or the stall's), kept: out in town
	-- those have streamed away by the time the run starts
	local kept: Instance? = nil
	local function keep(v: Instance)
		if kept == nil and v:IsDescendantOf(workspace) then
			kept = v:Clone()
			for _, tag in (kept :: Instance):GetTags() do
				(kept :: Instance):RemoveTag(tag)
			end
		end
	end
	for _, v in CollectionService:GetTagged("VehicleFloat") do
		keep(v)
	end
	CollectionService:GetInstanceAddedSignal("VehicleFloat"):Connect(keep)
	local function picture()
		for _, c in vp:GetChildren() do
			if c ~= cam then
				c:Destroy() -- (not the camera: a destroyed one can't be parented again)
			end
		end
		if kept == nil then
			return false
		end
		local m = (kept :: Instance):Clone()
		for _, d in m:GetDescendants() do
			if d:IsA("Script") or d:IsA("LocalScript") then
				d:Destroy()
			end
		end
		m.Parent = vp
		local cf, sz =
			if m:IsA("Model") then (m :: Model):GetBoundingBox() else (m :: BasePart).CFrame,
			(m :: BasePart).Size
		-- (the floating copies have their mesh drawn twice the part's size)
		local mesh = m:FindFirstChildOfClass("SpecialMesh")
		local r = sz.Magnitude / 2 * (if mesh then 1.3 else 1)
		cam.FieldOfView = 30
		cam.CFrame =
			CFrame.lookAt(cf.Position + Vector3.new(r * 2.2, r * 1.6, r * 2.6), cf.Position)
		return true
	end
	local function refresh()
		-- only a ride (the old skateboard): stork skins like the bandana aren't ridden
		gui.Enabled = player:GetAttribute("Vehicle") == "Skateboard"
			and (running() or player:GetAttribute("State") == "Countdown")
		local riding = player:GetAttribute("Skating") == true
		for _, d in dashes:GetChildren() do
			local f = d :: Frame
			f.BackgroundColor3 = if riding then Core.Butter else Core.CreamPaper
			f.BackgroundTransparency = if riding then 0 else 0.35
		end
		if gui.Enabled and #vp:GetChildren() <= 1 then
			picture()
		end
	end
	for _, a in { "Vehicle", "State", "Skating" } do
		player:GetAttributeChangedSignal(a):Connect(refresh)
	end
	refresh()
	b.InputBegan:Connect(function(io)
		if
			io.UserInputType == Enum.UserInputType.Touch
			or io.UserInputType == Enum.UserInputType.MouseButton1
		then
			setPressed(true)
		end
	end)
	b.InputEnded:Connect(function()
		setPressed(false)
	end)
	b.Activated:Connect(function()
		if running() then
			Net.fire("Skate")
		end
	end)
end

-- Your footsteps (Roblox's Running sound on the root) turned up on a delivery, where the
-- default 0.65 was lost under the music, and back down at home (Jungle Juice ran 1.1).
local function louderSteps()
	RunService.Heartbeat:Connect(function()
		local c = player.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		local snd = root and root:FindFirstChild("Running")
		if snd and snd:IsA("Sound") then
			snd.Volume = if running() and player:GetAttribute("Skating") ~= true then 3 else 0.65 -- 1.6 was too quiet on a run (2026-11-21)
		end
	end)
end

-- The board's wheels: a rolling loop under the rider while skating, louder and higher the
-- faster you go, quiet in the air (ProSoundEffects' constant roll, its steady middle looped).
local function skateSound()
	local s = Instance.new("Sound")
	s.Name = "SkateRoll"
	s.SoundId = "rbxassetid://9125955674"
	s.Looped = true
	s.PlaybackRegionsEnabled = true
	s.LoopRegion = NumberRange.new(3, 23)
	s.Volume = 0
	AudioBus.route(s, AudioBus.SFX)
	s.Parent = SoundService
	RunService.Heartbeat:Connect(function()
		local c = player.Character
		local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		local on = root ~= nil
			and hum ~= nil
			and running()
			and player:GetAttribute("Skating") == true
		if not on then
			if s.IsPlaying then
				s:Stop()
			end
			return
		end
		local v = (root :: BasePart).AssemblyLinearVelocity
		local speed = Vector2.new(v.X, v.Z).Magnitude
		local grounded = (hum :: Humanoid).FloorMaterial ~= Enum.Material.Air
		local want = if grounded then math.clamp(speed / 40, 0, 1) * 0.5 else 0 -- under the music (was 1.4: too loud)
		s.Volume += (want - s.Volume) * 0.2
		s.PlaybackSpeed = 0.85 + math.clamp(speed / 60, 0, 0.4)
		if not s.IsPlaying then
			s.TimePosition = 3
			s:Play()
		end
	end)
end

function Runner.init()
	initTouch()
	task.spawn(makeVehicleButton)
	skateSound()
	louderSteps()
	-- After the PlayerModule's control step (Input priority) so our Move wins each frame, and
	-- BEFORE the camera (it was after it): the camera is then placed from where you are this
	-- frame, not last frame. On a phone at 30 fps that one frame was a visible lag on every turn.
	RunService:BindToRenderStep("JJRunner", Enum.RenderPriority.Camera.Value - 2, step)
	-- Run camera, after the camera module: during a run the camera always looks down the path
	-- (your heading), so steering sideways never swings it and you never come out of a corner
	-- angled. Only corners turn it (on the runner's own curve). The player's zoom and up/down tilt
	-- from the camera module are kept; only the direction is fixed.
	RunService:BindToRenderStep("JJRunCam", Enum.RenderPriority.Camera.Value + 1, function()
		local cam = workspace.CurrentCamera
		if not cam or not running() then
			turnRoll = 0
			if cam and runFov then -- back to the normal view after a run
				cam.FieldOfView = 70
				runFov = nil
			end
			return
		end
		-- the view widens with your speed (2026-11-22, the sense of speed: FOV is the main lever)
		local sp = (player:GetAttribute("RunSpeed") :: number?) or Config.RunSpeedStart
		local want = 72 + math.clamp((sp - 38) / 22, 0, 1) * 12
		runFov = (runFov or 70) + (want - (runFov or 70)) * 0.08
		cam.FieldOfView = runFov :: number
		local focus = cam.Focus.Position
		local cf = cam.CFrame
		local dist = (cf.Position - focus).Magnitude
		if dist < 0.5 then
			return -- first person: leave it
		end
		-- raised and looking down the street by default (2026-11-22: from behind and low you
		-- couldn't see what was coming); you can still tilt further down or zoom out
		-- Subway Surfers' camera (2026-11-22): close behind and above, looking down the street a
		-- little ahead of you, so you sit low on the screen and the road ahead fills it. Fixed
		-- during a run (the zoom and tilt come back after); close = it feels fast
		local flat = if turning then turnCamLook else heading
		-- the camera follows a lane change a beat behind (2026-11-22: locked to you, the street
		-- slid instead and the press felt late; now you dart across the screen at once)
		local now = os.clock()
		local dt = math.min(now - camAt, 0.1)
		camAt = now
		local side = flat:Cross(Vector3.yAxis)
		local lagLat = (camLat - focus):Dot(side)
		if turning or math.abs(lagLat) > LANE_W * 2.5 then
			lagLat = 0
		end
		lagLat *= math.exp(-dt * 9)
		focus += side * lagLat
		camLat = focus
		local eye = focus - flat * 10 + Vector3.new(0, 9, 0)
		local target = focus + flat * 9
		laneLean *= math.exp(-dt * 7) -- eases back out after a lane change
		cam.CFrame = CFrame.lookAt(eye, target) * CFrame.Angles(0, 0, turnRoll - laneLean)
		if not turning then
			turnRoll = 0
		end
	end)

	-- lanes: one press, one lane (A/D, the arrow keys, the d-pad)
	ContextActionService:BindAction(
		"JJLane",
		function(_, state, io)
			if state == Enum.UserInputState.Begin then
				local k = io.KeyCode
				shiftLane(
					if k == Enum.KeyCode.A
							or k == Enum.KeyCode.Left
							or k == Enum.KeyCode.DPadLeft
						then -1
						else 1
				)
			end
			return Enum.ContextActionResult.Pass
		end,
		false,
		Enum.KeyCode.A,
		Enum.KeyCode.D,
		Enum.KeyCode.Left,
		Enum.KeyCode.Right,
		Enum.KeyCode.DPadLeft,
		Enum.KeyCode.DPadRight
	)

	-- keys and gamepad only: phones get the Slide button from makeArrows
	ContextActionService:BindAction("JJSlide", function(_, state)
		if state == Enum.UserInputState.Begin then
			slide()
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.S, Enum.KeyCode.Down, Enum.KeyCode.C, Enum.KeyCode.ButtonB)

	-- Q: on / off the skateboard during a run
	ContextActionService:BindAction("JJSkate", function(_, state)
		if state == Enum.UserInputState.Begin and running() then
			Net.fire("Skate")
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.Q, Enum.KeyCode.ButtonY)

	-- Delivered: walk up to the house's door (the server waits for it before the confetti).
	-- Here, not on the server: the player's own controls cancel a server MoveTo.
	player:GetAttributeChangedSignal("DoorAt"):Connect(function()
		local to = player:GetAttribute("DoorAt") :: Vector3?
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if to == nil or hum == nil then
			return
		end
		if controls then
			controls:Disable()
		end
		-- the run's last steering frame can land after this and cancel the walk (DoorAt arrives
		-- just before State leaves "Running"): ask again every tick until we're there
		local t0 = os.clock()
		while player:GetAttribute("DoorAt") == to and os.clock() - t0 < 4 do
			if not running() then
				hum.WalkSpeed = 16
				hum:MoveTo(to)
			end
			task.wait(0.1)
		end
		if controls then
			controls:Enable()
		end
	end)

	-- Space, a gamepad A and the default touch jump button all raise JumpRequest
	UserInputService.JumpRequest:Connect(jump)
	ContextActionService:BindAction("JJJump", function(_, state)
		if state == Enum.UserInputState.Begin then
			jump()
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.W, Enum.KeyCode.Up) -- phones use Roblox's own jump button
end

return Runner
