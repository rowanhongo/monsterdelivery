--!strict
-- WindWisps  (client controller)
--
-- OWNS: Wisps of wind round the Aviary (D47): thin white ribbons riding the breeze that
--   circles the tower, out over the pods and down under the HQ. Each is a Trail between two
--   attachments on an invisible anchored part flown along an arc round the tube (the DevForum
--   wind-lines recipe), with a gentle rise and fall, so the head never spirals.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)

local COUNT = 26 -- alive at once
local LIFE = NumberRange.new(2.5, 4) -- seconds per wisp
local SPEED = 24 -- studs per second along the breeze
local WIDTH = 0.35 -- ribbon thickness
-- Where they blow, in Blender units round the tube: over the pods (deck z 226) and under the HQ.
-- D77: a third band far out past the pods, at eye level from a pod, with wider, longer
-- ribbons so they still read at a distance.
local BANDS = {
	{ Weight = 0.35, Radius = { 95, 230 }, Height = { 242, 260 }, Width = 1, Lifetime = 0.9 },
	{ Weight = 0.15, Radius = { 30, 140 }, Height = { 150, 195 }, Width = 1, Lifetime = 0.9 },
	{ Weight = 0.5, Radius = { 240, 520 }, Height = { 215, 300 }, Width = 3, Lifetime = 1.6 },
}

local WindWisps = {}

local rng = Random.new()
local folder: Folder

type Wisp = {
	Part: Part,
	Trail: Trail,
	Born: number,
	Life: number,
	Angle: number,
	Radius: number,
	Z: number,
	Phase: number,
}

local pivot: CFrame

local function newWisp(): Wisp
	local part = Instance.new("Part")
	part.Name = "Wisp"
	part.Size = Vector3.one * 0.1
	part.Transparency = 1
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.CastShadow = false
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, WIDTH / 2, 0)
	a0.Parent = part
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -WIDTH / 2, 0)
	a1.Parent = part
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.9
	trail.FaceCamera = true
	trail.LightEmission = 0.3
	trail.Color = ColorSequence.new(Color3.new(1, 1, 1))
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.WidthScale = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0.2),
	})
	trail.Parent = part
	part.Parent = folder
	return {
		Part = part,
		Trail = trail,
		Born = 0,
		Life = 0,
		Angle = 0,
		Radius = 0,
		Z = 0,
		Phase = 0,
	}
end

-- Where a wisp is `t` seconds into its life: along its arc round the tube (the breeze turns
-- the whole sky one way), rising and falling a little.
local function pathAt(w: Wisp, t: number): Vector3
	local a = w.Angle + SPEED * t / w.Radius
	local z = w.Z + math.sin(t * 1.6 + w.Phase) * 1.2
	return HqLayout.world(pivot, math.cos(a) * w.Radius, math.sin(a) * w.Radius, z)
end

local function respawn(w: Wisp, now: number)
	local roll, band = rng:NextNumber(), BANDS[#BANDS]
	for _, b in BANDS do
		roll -= b.Weight
		if roll < 0 then
			band = b
			break
		end
	end
	local half = WIDTH * band.Width / 2
	for _, a in w.Part:GetChildren() do
		if a:IsA("Attachment") then
			a.Position = Vector3.new(0, if a.Position.Y > 0 then half else -half, 0)
		end
	end
	w.Trail.Lifetime = band.Lifetime
	w.Angle = rng:NextNumber(0, math.pi * 2)
	w.Radius = rng:NextNumber(band.Radius[1], band.Radius[2])
	w.Z = rng:NextNumber(band.Height[1], band.Height[2])
	w.Phase = rng:NextNumber(0, math.pi * 2)
	w.Born = now
	w.Life = rng:NextNumber(LIFE.Min, LIFE.Max)
	w.Trail.Enabled = false
	w.Part.Position = pathAt(w, 0)
	w.Trail:Clear()
	w.Trail.Enabled = true
end

function WindWisps.start()
	local model = HqLayout.findModel() or workspace:WaitForChild(HqLayout.MODEL_NAME, 30) :: Model?
	if model == nil then
		return
	end
	pivot = model:GetPivot()
	folder = Instance.new("Folder")
	folder.Name = "WindWisps"
	folder.Parent = workspace
	local wisps: { Wisp } = {}
	local now = os.clock()
	for i = 1, COUNT do
		local w = newWisp()
		respawn(w, now)
		w.Born -= (i - 1) / COUNT * LIFE.Max -- stagger
		table.insert(wisps, w)
	end
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for _, w in wisps do
			local age = t - w.Born
			if age > w.Life then
				respawn(w, t)
				age = 0
			end
			w.Part.Position = pathAt(w, math.max(0, age))
		end
	end)
end

return WindWisps
