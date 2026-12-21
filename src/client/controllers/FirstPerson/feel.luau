--!strict
-- FirstPerson/feel  (client)  Skullduggery
--
-- HOW THE FIRST-PERSON VIEW MOVES WITH YOU, from the "Better First Person" model the user put in
-- Workspace (2026-11-30; by isPauI, free to use, credit appreciated). Each frame, on your own screen:
--   * WOBBLE: a slow side-to-side tilt while you move, sin(t * 2.5) * 0.4 * speed / 12 degrees
--     (the model's own; the user kept it: "everything else is alright")
--   * LEAN: the view tilts a little into a turn and eases back, at most LEAN degrees
--   * FOV: wider by sqrt(speed)
--   * BLUR: a motion blur while turning fast (the model's: the turn eased in, clamped -3..1,
--     times 3, at most 6)
-- TONED DOWN (the user, 2026-11-30, after trying the port): "remove the head bob, the lean when you
-- turn... is too much... too steep, too sharp. The slow sway, I'm not a fan". So the bob and the
-- eye's slow circle are gone, and the lean is the model's CameraSway turn
-- cut from 6 degrees at 6 a second to LEAN at LEAN_RATE (only one lean: the model added its
-- drift on top, up to 7 degrees in all).
-- Changes from the model, and why: the turn comes from the camera's own turning, not the mouse, so
-- a phone's thumb tilts the view too (mobile is first-class; GetMouseDelta is zero on touch); with
-- the viewfinder up ("Aiming", controllers/Night/photos) there's no blur and the zoom is left to
-- the viewfinder, so photos come out sharp.

local Lighting = game:GetService("Lighting")

local Feel = {}

local WOBBLE_RATE, WOBBLE, WOBBLE_SPEED = 2.5, 0.4, 12 -- the model's BaseRot, SetRot, BaseMult
local LEAN = 1.5 -- degrees at most
local LEAN_RATE = 3 -- a second: how fast it eases in and back (the model's 6 was "too sharp")
local VEL_LERP = 0.25
local DRIFT_MIN, DRIFT_MAX = -3, 1
local DRIFT_RATE = 12
local BLUR_MULT, MAX_BLUR = 3, 6
local BASE_FOV = 70 -- Roblox's own, as the game leaves it
local FOV_EASE = 8 -- a second: back from the viewfinder's zoom smoothly
local PX_PER_DEGREE = 2.5 -- a turn of the camera as the mouse pixels it would take

local vel = 0
local drift = 0
local lean = 0
local lastYaw: number? = nil
local blur: BlurEffect? = nil

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

local function getBlur(): BlurEffect
	local b = blur
	if b and b.Parent then
		return b
	end
	local made = Instance.new("BlurEffect")
	made.Name = "MotionBlur"
	made.Size = 0
	made.Parent = Lighting
	blur = made
	return made
end

-- the view's yaw change this frame, in degrees (left is +)
local function yawStep(cam: Camera): number
	local look = cam.CFrame.LookVector
	local yaw = math.deg(math.atan2(-look.X, -look.Z))
	local was = lastYaw
	lastYaw = yaw
	if was == nil then
		return 0
	end
	local d = yaw - was
	if d > 180 then
		d -= 360
	elseif d < -180 then
		d += 360
	end
	return d
end

-- after Roblox's camera has moved this frame
function Feel.step(dt: number, cam: Camera, root: BasePart, aiming: boolean)
	vel = lerp(vel, math.round(root.AssemblyLinearVelocity.Magnitude), VEL_LERP)
	-- the turn, as mouse pixels this frame (right is +), at 60 frames a second
	local px = -yawStep(cam) * PX_PER_DEGREE * math.clamp(1 / 60 / math.max(dt, 1e-3), 0.25, 4)
	drift = lerp(drift, math.clamp(px, DRIFT_MIN, DRIFT_MAX), math.min(1, DRIFT_RATE * dt))
	lean = lerp(lean, math.clamp(px, -LEAN, LEAN), math.min(1, LEAN_RATE * dt))
	local wobble = math.sin(os.clock() * WOBBLE_RATE) * WOBBLE * vel / WOBBLE_SPEED
	cam.CFrame = cam.CFrame * CFrame.Angles(0, 0, math.rad(lean + wobble))
	local b = getBlur()
	if aiming then
		b.Size = 0
		return
	end
	b.Size = math.clamp(math.abs(drift * BLUR_MULT), 0, MAX_BLUR)
	cam.FieldOfView = lerp(cam.FieldOfView, BASE_FOV + math.sqrt(vel), math.min(1, FOV_EASE * dt))
end

-- out behind you, or no body: everything back to rest
function Feel.rest()
	vel, drift, lean, lastYaw = 0, 0, 0, nil
	if blur then
		blur.Size = 0
	end
end

return Feel
