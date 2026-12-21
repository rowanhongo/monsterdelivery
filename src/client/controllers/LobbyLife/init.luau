--!strict
-- LobbyLife  (client controller)  Skullduggery
--
-- OWNS: the lobby's small signs of life, drawn on this screen only (no server cost): fireflies
--   drifting round the tree's crown and over the flower beds, smoke rising from the hall's
--   chimney (LobbyLayout.Life). The user,
--   2026-11-25: the lobby "feels flat ... too empty"; part of that was that nothing moved.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage.Shared.config.LobbyLayout)

local LIFE = Layout.Life
local FIREFLY = Color3.fromRGB(255, 226, 140)

local LobbyLife = {}

-- Blender (x, y, z) from the courtyard's centre -> the world
local function at(t: { number }): Vector3
	return Layout.Centre + Vector3.new(t[1], t[3], -t[2])
end

local function holder(name: string, pos: Vector3, size: Vector3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = size
	p.Position = pos
	p.Parent = parent
	return p
end

function LobbyLife.init() end

function LobbyLife.start()
	local folder = Instance.new("Folder")
	folder.Name = "LobbyLife"
	folder.Parent = workspace
	for k, f in LIFE.fireflies do
		local box =
			holder("Fireflies" .. k, at(f.at), Vector3.new(f.size[1], f.size[3], f.size[2]), folder)
		local e = Instance.new("ParticleEmitter")
		e.Shape = Enum.ParticleEmitterShape.Box
		e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		e.Rate = f.rate
		e.Lifetime = NumberRange.new(4, 7)
		e.Speed = NumberRange.new(0.2, 0.6)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Acceleration = Vector3.new(0, 0.05, 0)
		e.Drag = 0.5
		e.RotSpeed = NumberRange.new(-20, 20)
		e.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.2, 0.18),
			NumberSequenceKeypoint.new(0.5, 0.1),
			NumberSequenceKeypoint.new(0.8, 0.2),
			NumberSequenceKeypoint.new(1, 0),
		})
		e.Color = ColorSequence.new(FIREFLY)
		e.LightEmission = 1
		e.LightInfluence = 0
		e.Brightness = 3
		e.Parent = box
	end
	-- the chimney's smoke: Roblox's own, faint and slow
	local top = holder("ChimneySmoke", at(LIFE.chimney), Vector3.new(1, 1, 1), folder)
	local smoke = Instance.new("Smoke")
	smoke.Color = Color3.fromRGB(150, 150, 160)
	smoke.Opacity = 0.08
	smoke.RiseVelocity = 3
	smoke.Size = 3
	smoke.TimeScale = 0.6
	smoke.Parent = top
end

return LobbyLife
