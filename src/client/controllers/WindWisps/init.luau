--!strict
-- WindWisps  (client controller)
--
-- OWNS: Wisps of wind drifting past you (D47): thin white ribbons that sweep along the breeze
--   and curl into a little loop, the Wind Waker look. Each is a Trail between two attachments
--   on an invisible anchored part that this module flies along a path, the DevForum recipe for
--   stylised wind lines. A small pool, spawned around the camera, fading in and out.

local RunService = game:GetService("RunService")

local COUNT = 7 -- alive at once
local LIFE = NumberRange.new(2.5, 4) -- seconds per wisp
local SPAWN = NumberRange.new(25, 90) -- studs from the camera
local SPEED = 22 -- studs per second along the breeze
local WIND = Vector3.new(1, 0, 0.35).Unit -- breeze direction
local LOOP_RADIUS = 2.2 -- studs, the curl near the end
local WIDTH = 0.35 -- ribbon thickness

local WindWisps = {}

local rng = Random.new()
local folder: Folder

type Wisp = { Part: Part, Trail: Trail, Born: number, Life: number, Start: Vector3 }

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
	return { Part = part, Trail = trail, Born = 0, Life = 0, Start = Vector3.zero }
end

local function respawn(w: Wisp, now: number)
	local cam = workspace.CurrentCamera
	local at = if cam then cam.CFrame.Position else Vector3.zero
	local angle = rng:NextNumber(0, math.pi * 2)
	local d = rng:NextNumber(SPAWN.Min, SPAWN.Max)
	w.Start = at + Vector3.new(math.cos(angle) * d, rng:NextNumber(-15, 20), math.sin(angle) * d)
	w.Born = now
	w.Life = rng:NextNumber(LIFE.Min, LIFE.Max)
	w.Trail.Enabled = false
	w.Part.Position = w.Start
	w.Trail:Clear()
	w.Trail.Enabled = true
end

-- Where a wisp is `t` seconds into its life: along the breeze with a gentle wave, curling into
-- one loop over the last third.
local function pathAt(w: Wisp, t: number): Vector3
	local p = w.Start + WIND * SPEED * t + Vector3.yAxis * math.sin(t * 3) * 0.6
	local loopStart = w.Life * 0.6
	if t > loopStart then
		local a = (t - loopStart) / (w.Life - loopStart) * math.pi * 2
		p += (WIND * math.sin(a) - Vector3.yAxis * (1 - math.cos(a))) * LOOP_RADIUS - WIND * SPEED * (t - loopStart) * 0.7
	end
	return p
end

function WindWisps.start()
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
