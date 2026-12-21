--!strict
-- util/StorkRig  (CLIENT use; statue() also runs on the server)
--
-- A local, animated stork built from the imported models in ReplicatedStorage.StorkAssets
-- (StorkBoss, StorkBase, Anims/Idle, Walk, Fly) (D40-D42).
--
--   StorkRig.new(kind)        clone + colour + stand upright at the origin; parented to workspace
--   rig:moveTo(cf)            feet at cf.Position, beak along cf.LookVector
--   rig:play(clip)            "Idle" | "Walk" | "Fly" | "Flex" (boss), looping
--   rig:has(clip)             whether that clip was imported
--   rig:destroy()
--   StorkRig.length(clip)     seconds in one loop of a clip
--   StorkRig.statue(kind, clip, t, height, colour)  a still, posed, single-colour copy (D44)
--
-- Animations are not published, so they are played here: the KeyframeSequences are sampled
-- each frame and written to Bone.Transform (registering unpublished sequences loaded but
-- never played, D41). One RenderStepped drives every rig.
-- Meshes are split by material and coloured by name from Palette.Stork (D42).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Palette = require(script.Parent.Parent.config.Palette)

-- The clips stand the storks a touch back on their heels; tip them forward about the feet.
local LEAN = CFrame.Angles(-math.rad(8), 0, 0)

local WALK_WING_SWING = 2.2 -- the Walk clip's wing rotations are multiplied by this (D72)

local HEIGHT = { StorkBoss = 9, StorkBase = 8.6, StorkSis = 8.6 } -- studs, standing (D39)

type Clip = { Length: number, Times: { number }, Poses: { { [string]: CFrame } } }

export type Rig = {
	Model: Model,
	Bones: { [string]: Bone },
	Clip: string,
	Clock: number,
	Rest: CFrame,
	moveTo: (self: Rig, cf: CFrame) -> (),
	play: (self: Rig, clip: string) -> (),
	has: (self: Rig, clip: string) -> boolean,
	destroy: (self: Rig) -> (),
}

local StorkRig = {}
StorkRig.__index = StorkRig

local clips: { [string]: Clip } = {}
local live: { [Rig]: true } = {}
local stepping = false

local function assets(): Instance
	return ReplicatedStorage:WaitForChild("StorkAssets")
end

local function bake(ks: KeyframeSequence): Clip
	local keys = ks:GetKeyframes() :: { Keyframe }
	table.sort(keys, function(a, b)
		return a.Time < b.Time
	end)
	local clip: Clip = { Length = keys[#keys].Time, Times = {}, Poses = {} }
	for _, k in keys do
		local poses = {}
		for _, p in k:GetDescendants() do
			if p:IsA("Pose") then
				poses[p.Name] = p.CFrame
			end
		end
		if ks.Name == "Walk" then
			-- the walk bends the knees backwards; reverse each shin's bend and turn the foot by
			-- twice that (both bend about the same axis) so it still lands flat
			for _, side in { "L", "R" } do
				local shin, foot = poses["Shin." .. side], poses["Foot." .. side]
				if shin and foot then
					local bend = shin.Rotation
					poses["Shin." .. side] = CFrame.new(shin.Position) * bend:Inverse()
					poses["Foot." .. side] = CFrame.new(foot.Position) * bend * bend * foot.Rotation
				end
			end
		end
		table.insert(clip.Times, k.Time)
		table.insert(clip.Poses, poses)
	end
	if ks.Name == "Walk" then
		-- authored back to front: the planted foot slid forward, so play it in reverse
		local times, list = {}, {}
		for i = #clip.Times, 1, -1 do
			table.insert(times, clip.Length - clip.Times[i])
			table.insert(list, clip.Poses[i])
		end
		clip.Times, clip.Poses = times, list
	end
	return clip
end

local function sample(rig: Rig, dt: number)
	local clip = clips[rig.Clip]
	if clip == nil then
		return
	end
	rig.Clock = (rig.Clock + dt) % math.max(clip.Length, 1 / 30)
	local t = rig.Clock
	local i = 1
	while i < #clip.Times and clip.Times[i + 1] <= t do
		i += 1
	end
	local j = math.min(i + 1, #clip.Times)
	local span = clip.Times[j] - clip.Times[i]
	local a = if span > 0 then (t - clip.Times[i]) / span else 0
	for n, bone in rig.Bones do
		local p0, p1 = clip.Poses[i][n], clip.Poses[j][n]
		if p0 and p1 then
			bone.Transform = p0:Lerp(p1, a)
		end
	end
end

-- World-space bounds (GetExtentsSize is in the pivot's frame, which an import can tilt).
local function bounds(model: Model): (Vector3, Vector3)
	local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, p in model:GetDescendants() do
		-- meshes only: the importer's RootPart box hangs below the feet and lifted every stork
		if p:IsA("MeshPart") then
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

-- Stand the import upright, beak along -Z, feet centred on the origin; returns that pivot.
local function standUp(model: Model): CFrame
	local function bone(n: string): Vector3
		return (model:FindFirstChild(n, true) :: Bone).WorldPosition
	end
	local up = (bone("Head") - bone("Hips")).Unit
	local fwd = bone("Beak") - bone("Head")
	fwd = (fwd - up * fwd:Dot(up)).Unit
	local now = CFrame.fromMatrix(Vector3.zero, up:Cross(-fwd).Unit, up, -fwd)
	local pivot = model:GetPivot()
	model:PivotTo(CFrame.new(pivot.Position) * now:Inverse() * pivot.Rotation)
	local lo, hi = bounds(model)
	model:ScaleTo(model:GetScale() * HEIGHT[model.Name] / (hi.Y - lo.Y))
	lo, hi = bounds(model)
	model:PivotTo(model:GetPivot() - Vector3.new((lo.X + hi.X) / 2, lo.Y, (lo.Z + hi.Z) / 2))
	return model:GetPivot()
end

local function loadClips()
	if next(clips) == nil then
		for _, ks in (assets() :: any).Anims:GetChildren() do
			clips[ks.Name] = bake(ks)
		end
	end
end

function StorkRig.new(kind: string): Rig
	loadClips()
	local model = (assets():WaitForChild(kind) :: Model):Clone()
	local bones = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
			local suffix = string.match(d.Name, "^%a+_(%a+)")
			local colour = suffix and (Palette.Stork :: any)[suffix]
			if colour then
				d.Color = colour
				if d:IsA("MeshPart") then
					d.TextureID = ""
				end
			end
		elseif d:IsA("Bone") then
			bones[d.Name] = d
		end
	end
	model.Parent = workspace
	local self = setmetatable({
		Model = model,
		Bones = bones,
		Clip = "Idle",
		Clock = 0,
		Rest = standUp(model),
	}, StorkRig) :: any
	(self :: any).Phase = math.random(0, 11)
	live[self] = true
	if not stepping then
		stepping = true
		-- Level of detail (D76): every bone write re-skins the mesh, so far storks pose less
		-- often (their clocks still run on), and storks behind the camera not at all.
		local frame = 0
		RunService.RenderStepped:Connect(function(dt)
			frame += 1
			local cam = workspace.CurrentCamera
			local camPos, look = cam.CFrame.Position, cam.CFrame.LookVector
			for r in live do
				local rr = r :: any
				rr.Pending = (rr.Pending or 0) + dt
				local to = r.Model:GetPivot().Position - camPos
				local dist = to.Magnitude
				local every = if dist < 120 then 1 elseif dist < 300 then 3 else 6
				if dist > 20 and to:Dot(look) < 0 then
					every = 12 -- behind the camera
				end
				if (frame + rr.Phase) % every == 0 then
					sample(r, rr.Pending)
					rr.Pending = 0
				end
			end
		end)
	end
	return self
end

function StorkRig.moveTo(self: Rig, cf: CFrame)
	self.Model:PivotTo(cf * LEAN * self.Rest)
end

function StorkRig.play(self: Rig, clip: string)
	if self.Clip ~= clip then
		self.Clip, self.Clock = clip, 0
	end
end

-- stop the clip: the bones keep whatever Transform the caller gives them (the workshop judge
-- holds its wings out by hand; a clip sampled after it overwrote that every frame)
function StorkRig.still(self: Rig)
	self.Clip = ""
end

function StorkRig.has(_self: Rig, clip: string): boolean
	return clips[clip] ~= nil
end

function StorkRig.length(clip: string): number
	loadClips()
	local c = clips[clip]
	return if c then c.Length else 0
end

-- A still copy posed at `t` seconds into `clip`, every mesh one colour (no textures),
-- feet centred on the origin and scaled to `height`. Not parented; nothing animates it.
function StorkRig.statue(
	kind: string,
	clip: string,
	t: number,
	height: number,
	colour: Color3
): Model
	loadClips()
	local model = (assets():WaitForChild(kind) :: Model):Clone()
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide, d.CanTouch = false, false
			d.Color = colour
			d.Material = Enum.Material.Limestone
			if d:IsA("MeshPart") then
				d.TextureID = ""
			end
		end
	end
	standUp(model)
	local c = clips[clip]
	if c then
		local i = 1
		while i < #c.Times and c.Times[i + 1] <= t do
			i += 1
		end
		for _, d in model:GetDescendants() do
			local pose = d:IsA("Bone") and c.Poses[i][d.Name]
			if pose then
				(d :: Bone).CFrame *= pose
			end
		end
	end
	local lo, hi = bounds(model)
	model:ScaleTo(model:GetScale() * height / (hi.Y - lo.Y))
	lo, hi = bounds(model)
	model:PivotTo(model:GetPivot() - Vector3.new((lo.X + hi.X) / 2, lo.Y, (lo.Z + hi.Z) / 2))
	model:PivotTo(LEAN * model:GetPivot()) -- the same forward lean as the live storks
	return model
end

function StorkRig.destroy(self: Rig)
	live[self] = nil
	self.Model:Destroy()
end

return StorkRig
