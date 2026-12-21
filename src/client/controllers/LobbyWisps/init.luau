--!strict
-- LobbyWisps  (client controller)  Skullduggery
--
-- OWNS: WIND WISPS through the lobby (the user, 2026-12-07: "some wind wisp effect in the lobby
--   would be really cool. You can search how to do them on Roblox"), on this screen only.
-- HOW (the DevForum's wind-lines recipe, the one Monster Delivery's Aviary used: controllers/
--   WindWisps): each wisp is a Trail between two attachments on an invisible anchored part, flown
--   along the breeze. The part is never seen; the trail it leaves is the ribbon. A wisp rides the
--   breeze (LobbyLayout.Wisps.wind) with a slow curl round its own path, so the ribbon loops the
--   way wind lines do in cartoons, thinning and fading toward its tail; each lives a few seconds,
--   then starts again somewhere else in the courtyard. Off while you're away on the tour.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Layout = require(ReplicatedStorage.Shared.config.LobbyLayout)

local LobbyWisps = {}

local W = Layout.Wisps
local rng = Random.new()

type Wisp = {
	part: Part,
	trail: Trail,
	born: number,
	life: number,
	from: Vector3,
	phase: number,
	curl: number, -- radians a second round its path
	loop: number, -- the curl's radius
}

-- Blender (x, y, z) round the courtyard's centre -> the world
local function world(x: number, y: number, z: number): Vector3
	return Layout.Centre + Vector3.new(x, z, -y)
end

function LobbyWisps.init() end

function LobbyWisps.start()
	local player = Players.LocalPlayer
	local folder = Instance.new("Folder")
	folder.Name = "LobbyWisps"
	folder.Parent = workspace
	local wind = Vector3.new(W.wind[1], 0, -W.wind[2]).Unit -- (Blender y is world -z)
	local side = wind:Cross(Vector3.yAxis).Unit

	local function newWisp(): Wisp
		local part = Instance.new("Part")
		part.Name = "Wisp"
		part.Size = Vector3.one * 0.1
		part.Transparency = 1
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.CastShadow = false
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, W.width / 2, 0)
		a0.Parent = part
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -W.width / 2, 0)
		a1.Parent = part
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a0, a1
		trail.Lifetime = 1.1
		trail.FaceCamera = true
		trail.LightEmission = 0.35
		trail.Color = ColorSequence.new(Color3.fromHex("#F4F1FF"))
		trail.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.3),
			NumberSequenceKeypoint.new(0.5, 0.6),
			NumberSequenceKeypoint.new(1, 1),
		})
		trail.WidthScale = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(1, 0.15),
		})
		trail.Parent = part
		part.Parent = folder
		return {
			part = part,
			trail = trail,
			born = 0,
			life = 1,
			from = Vector3.zero,
			phase = 0,
			curl = 0,
			loop = 0,
		}
	end

	-- where a wisp is `t` seconds into its life: along the breeze, curling round its own path,
	-- a little rise and fall
	local function at(w: Wisp, t: number): Vector3
		local a = w.phase + t * w.curl
		local grow = math.clamp(t / 0.6, 0, 1) -- (it starts straight, then curls)
		return w.from
			+ wind * (W.speed * t)
			+ side * (math.cos(a) * w.loop * grow)
			+ Vector3.yAxis * (math.sin(a) * w.loop * grow + math.sin(t * 1.3 + w.phase) * 0.8)
	end

	local function respawn(w: Wisp, now: number)
		local A = W.area
		w.from = world(
			rng:NextNumber(A.x[1], A.x[2]),
			rng:NextNumber(A.y[1], A.y[2]),
			rng:NextNumber(A.z[1], A.z[2])
		)
		w.phase = rng:NextNumber(0, math.pi * 2)
		w.curl = rng:NextNumber(2.2, 3.6) * (if rng:NextNumber() < 0.5 then -1 else 1)
		-- most curl gently, some loop right round
		w.loop = if rng:NextNumber() < 0.35
			then rng:NextNumber(1.4, 2.2)
			else rng:NextNumber(0.3, 0.8)
		w.born = now
		w.life = rng:NextNumber(W.life[1], W.life[2])
		w.trail.Enabled = false
		w.part.Position = at(w, 0)
		w.trail:Clear()
		w.trail.Enabled = true
	end

	local wisps: { Wisp } = {}
	local now = os.clock()
	for i = 1, W.count do
		local w = newWisp()
		respawn(w, now)
		w.born -= (i - 1) / W.count * W.life[2] -- staggered
		table.insert(wisps, w)
	end
	local shown = true
	RunService.RenderStepped:Connect(function()
		-- (only while you're in the lobby)
		local here = player:GetAttribute("InRound") ~= true
		if here ~= shown then
			shown = here
			for _, w in wisps do
				w.trail.Enabled = here
				w.trail:Clear()
			end
		end
		if not here then
			return
		end
		local t = os.clock()
		for _, w in wisps do
			local age = t - w.born
			if age > w.life then
				respawn(w, t)
				age = 0
			end
			w.part.Position = at(w, math.max(0, age))
		end
	end)
end

return LobbyWisps
