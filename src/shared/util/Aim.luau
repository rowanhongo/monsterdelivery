--!strict
-- Aim  (shared)  Skullduggery
--
-- THE REVOLVER ARM ON ITS MARK. The shoulder's pose that lays a skeleton's barrel on a point, worked
-- out the same way on the server (services/Night/hands: the shoulder's C0) and on every screen
-- (controllers/Night/hands: each frame, against that screen's own bodies). The arm's own animation
-- is left out (shoulder, elbow and wrist straight), so nothing it plays can move the barrel off.
-- (Before, 2026-12-10, only the server worked it out, from its copy of your skeleton, a beat behind
-- yours and in another frame of its idle: your own arm shook. The user: "my skeleton when pointing
-- the gun was still tweaking".)
-- "AimAt" (an ObjectValue in the skeleton, the guest it aims at) says who; services/Night sets it.

local Aim = {}

-- how far round the right arm points: across the chest, and out to the right (radians from ahead)
local REACH_ACROSS = math.rad(45)
local REACH_OUT = math.rad(100)

local function joint(part: Instance?, name: string): Motor6D?
	local m = part and part:FindFirstChild(name)
	return if m and m:IsA("Motor6D") then m else nil
end

-- the skeleton's right arm: the shoulder, elbow and wrist, and its revolver's barrel
function Aim.parts(model: Model): (Motor6D?, Motor6D?, Motor6D?, BasePart?)
	local shoulder = joint(model:FindFirstChild("RightUpperArm"), "RightShoulder")
	local elbow = joint(model:FindFirstChild("RightLowerArm"), "RightElbow")
	local wrist = joint(model:FindFirstChild("RightHand"), "RightWrist")
	local ref = model:FindFirstChild("Arms") :: ObjectValue?
	local arms = ref and ref.Value
	local barrel = arms and arms:FindFirstChild("Barrel", true) :: BasePart?
	return shoulder, elbow, wrist, barrel
end

-- where it aims: the chest of the guest in "AimAt"
function Aim.mark(model: Model): Vector3?
	local ref = model:FindFirstChild("AimAt") :: ObjectValue?
	local who = ref and ref.Value
	local chest = who
		and (who:FindFirstChild("UpperTorso") or who:FindFirstChild("Head")) :: BasePart?
	return chest and chest.Position
end

-- the shoulder's C0 that lays the barrel on `at` (world), the shoulder where `pivot` (in the torso)
-- puts it; nil if it can't be worked out
function Aim.c0(model: Model, pivot: Vector3, at: Vector3): CFrame?
	local shoulder, elbow, wrist, barrel = Aim.parts(model)
	local torso = shoulder and shoulder.Part0
	local hand = wrist and wrist.Part1
	if
		shoulder == nil
		or elbow == nil
		or wrist == nil
		or barrel == nil
		or torso == nil
		or hand == nil
	then
		return nil
	end
	local target = torso.CFrame:PointToObjectSpace(at)
	-- NO FURTHER ROUND THAN A RIGHT ARM GOES: from across the chest to out at the right side. A mark
	-- behind the guest had the arm laid straight back through the shoulder (the user, 2026-12-16:
	-- "Yellow's hands twisted back"); now it stops at the edge, pointing as near as it can.
	local flat = Vector2.new(target.X - pivot.X, target.Z - pivot.Z)
	if flat.Magnitude > 1e-3 then
		local yaw = math.atan2(flat.X, -flat.Y) -- (0 ahead, + to the right)
		local kept = math.clamp(yaw, -REACH_ACROSS, REACH_OUT)
		if kept ~= yaw then
			local r = flat.Magnitude
			target =
				Vector3.new(pivot.X + math.sin(kept) * r, target.Y, pivot.Z - math.cos(kept) * r)
		end
	end
	-- the barrel in the shoulder's frame, the arm straight (Part1 = Part0 * C0 * Transform * C1:Inverse())
	local inShoulder = shoulder.C1:Inverse()
		* elbow.C0
		* elbow.C1:Inverse()
		* wrist.C0
		* wrist.C1:Inverse()
		* hand.CFrame:ToObjectSpace(barrel.CFrame)
	local way = inShoulder:VectorToWorldSpace(-Vector3.xAxis) -- (the muzzle is at -X)
	-- (only how far the barrel's line runs to the side of the shoulder moves the line, not how far
	-- down the arm the muzzle is: solving from the muzzle itself crept up on it, 10 degrees off
	-- after six goes; measured in Studio 2026-12-10)
	local muzzle = inShoulder.Position
	local aside = muzzle - way * muzzle:Dot(way)
	-- the turn that lays `way` on the line through the mark (a few goes: the line's offset turns
	-- with it)
	local turn = CFrame.identity
	for _ = 1, 4 do
		local d = target - (pivot + turn:VectorToWorldSpace(aside))
		if d.Magnitude < 1e-3 then
			return nil
		end
		d = d.Unit
		local up = if math.abs(d.Y) > 0.98 then Vector3.zAxis else Vector3.yAxis
		local r = CFrame.lookAt(Vector3.zero, d, up) * CFrame.Angles(math.pi / 2, 0, 0)
		local b = r:VectorToWorldSpace(way)
		local axis = b:Cross(d)
		if axis.Magnitude > 1e-5 then
			local angle = math.acos(math.clamp(b:Dot(d), -1, 1))
			r = CFrame.fromAxisAngle(axis.Unit, angle) * r
		end
		turn = r
	end
	return CFrame.new(pivot) * turn
end

return Aim
