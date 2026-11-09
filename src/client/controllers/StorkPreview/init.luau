--!strict
-- StorkPreview  (client controller, STUDIO ONLY, dev tool)
--
-- OWNS: A local preview of the boss stork and the base stork on Floor 2, next to the first
--   spawn, so their animations can be judged in Play: 1 = idle, 2 = walk, 3 = fly (in place).
--   Assets live in ReplicatedStorage.StorkAssets (imported models + KeyframeSequences in Anims).
--   Animations are not published yet, so this plays the KeyframeSequences itself: it samples
--   the keys every frame and sets each Bone.Transform (registering unpublished sequences did
--   not play). Delete this controller once the storks are wired for real.

local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)

local HEIGHT = { StorkBoss = 9, StorkBase = 8.6 } -- studs, standing (D39)
local DECK_Z = 227 -- Blender height of Floor 2's deck (as in Station)
local KEYS =
	{ [Enum.KeyCode.One] = "Idle", [Enum.KeyCode.Two] = "Walk", [Enum.KeyCode.Three] = "Fly" }

local StorkPreview = {}

type Stork = { Model: Model, Bones: { [string]: Bone } }
local storks: { Stork } = {}

-- Stand the imported model upright, beak facing `facing`, feet at `feet`.
local function place(model: Model, feet: Vector3, facing: Vector3)
	local function bone(n: string): Vector3
		return (model:FindFirstChild(n, true) :: Bone).WorldPosition
	end
	local up = (bone("Head") - bone("Hips")).Unit
	local fwd = (bone("Beak") - bone("Head"))
	fwd = (fwd - up * fwd:Dot(up)).Unit
	local now = CFrame.fromMatrix(Vector3.zero, up:Cross(-fwd).Unit, up, -fwd)
	local pivot = model:GetPivot()
	-- rotate so `up` -> world Y and `fwd` -> facing, about the pivot
	local want = CFrame.lookAt(Vector3.zero, facing)
	model:PivotTo(CFrame.new(pivot.Position) * want * now:Inverse() * pivot.Rotation)
	-- world-space bounds (GetExtentsSize is in the pivot's frame, which an import can tilt)
	local function bounds(): (Vector3, Vector3)
		local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				local h = p.Size / 2
				for _, c in
					{
						Vector3.new(1, 1, 1),
						Vector3.new(-1, 1, 1),
						Vector3.new(1, -1, 1),
						Vector3.new(1, 1, -1),
						Vector3.new(-1, -1, 1),
						Vector3.new(-1, 1, -1),
						Vector3.new(1, -1, -1),
						Vector3.new(-1, -1, -1),
					}
				do
					local w = p.CFrame:PointToWorldSpace(h * c)
					lo, hi = lo:Min(w), hi:Max(w)
				end
			end
		end
		return lo, hi
	end
	local lo, hi = bounds()
	model:ScaleTo(model:GetScale() * HEIGHT[model.Name] / (hi.Y - lo.Y))
	lo, hi = bounds()
	model:PivotTo(
		model:GetPivot() + (feet - Vector3.new((lo.X + hi.X) / 2, lo.Y, (lo.Z + hi.Z) / 2))
	)
end

-- A clip baked from a KeyframeSequence: sorted key times and, per key, each bone's pose.
type Clip = { Length: number, Times: { number }, Poses: { { [string]: CFrame } } }
local clips: { [string]: Clip } = {}
local current = "Idle"
local clock = 0

local function bake(ks: KeyframeSequence): Clip
	local keys = ks:GetKeyframes() :: { Keyframe }
	table.sort(keys, function(x, y)
		return x.Time < y.Time
	end)
	local clip: Clip = { Length = keys[#keys].Time, Times = {}, Poses = {} }
	for _, k in keys do
		local poses = {}
		for _, p in k:GetDescendants() do
			if p:IsA("Pose") then
				poses[p.Name] = p.CFrame
			end
		end
		table.insert(clip.Times, k.Time)
		table.insert(clip.Poses, poses)
	end
	return clip
end

local function spawn(name: string, feet: Vector3, facing: Vector3)
	local src = ReplicatedStorage:FindFirstChild("StorkAssets")
	local template = src and src:FindFirstChild(name)
	if template == nil then
		return
	end
	local model = template:Clone() :: Model
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
		end
	end
	model.Parent = workspace
	place(model, feet, facing)
	local bones = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Bone") then
			bones[d.Name] = d
		end
	end
	table.insert(storks, { Model = model, Bones = bones })
end

-- Sample the current clip at `t` (looping) and write each bone's Transform.
local function step(dt: number)
	local clip = clips[current]
	if clip == nil then
		return
	end
	clock = (clock + dt) % math.max(clip.Length, 1 / 30)
	local i = 1
	while i < #clip.Times and clip.Times[i + 1] <= clock do
		i += 1
	end
	local j = math.min(i + 1, #clip.Times)
	local span = clip.Times[j] - clip.Times[i]
	local a = if span > 0 then (clock - clip.Times[i]) / span else 0
	for _, s in storks do
		for n, bone in s.Bones do
			local p0, p1 = clip.Poses[i][n], clip.Poses[j][n]
			if p0 and p1 then
				bone.Transform = p0:Lerp(p1, a)
			elseif p0 then
				bone.Transform = p0
			end
		end
	end
end

local function play(clip: string)
	current, clock = clip, 0
end

function StorkPreview.start()
	if not RunService:IsStudio() then
		return
	end
	local model = HqLayout.findModel()
	if model == nil then
		return
	end
	local pivot = model:GetPivot()
	-- beside the first spawn (0,-24) on the blue core, facing it
	local a = HqLayout.world(pivot, -10, -14, DECK_Z)
	local b = HqLayout.world(pivot, 10, -14, DECK_Z)
	local toward = HqLayout.world(pivot, 0, -24, DECK_Z)
	local function flat(v: Vector3): Vector3
		return Vector3.new(v.X, 0, v.Z).Unit
	end
	spawn("StorkBoss", a, flat(toward - a))
	spawn("StorkBase", b, flat(toward - b))
	for _, ks in (ReplicatedStorage:WaitForChild("StorkAssets") :: any).Anims:GetChildren() do
		clips[ks.Name] = bake(ks)
	end
	play("Idle")
	RunService.RenderStepped:Connect(step)
	ContextActionService:BindAction("StorkPreview", function(_, state, input)
		if state == Enum.UserInputState.Begin then
			play(KEYS[input.KeyCode])
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three)
end

return StorkPreview
