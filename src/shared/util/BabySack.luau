--!strict
-- BabySack  (shared util)  (2026-11-22)
--
-- The courier sack a baby rides in (the game icon: a brown satchel, the baby peeking over the
-- top, a strap up to whoever carries it). sack(baby) wraps a built baby (BabyLook.build) in it:
-- the sack is sized from the baby, its bottom half hidden in the sack, the strap loops over
-- the top. The parts go into the baby's model, welded to its PrimaryPart (call before
-- BabyLook.weld, or weld them yourself: they are left Anchored like the baby's).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.config.Palette)

local BabySack = {}

local function piece(m: Model, name: string, cf: CFrame, size: Vector3, colour: Color3, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	p.CastShadow = false
	p.Material = Enum.Material.Fabric
	p.Color = colour
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.CFrame = cf
	p.Parent = m
	return p
end

function BabySack.wrap(m: Model): Vector3
	local cf, size = m:GetBoundingBox()
	local d = math.max(size.X, size.Z) * 1.2
	local h = size.Y * 0.62
	local bottom = cf * CFrame.new(0, -size.Y / 2 - 0.2, 0)
	local mid = bottom * CFrame.new(0, h / 2, 0)
	-- the body: an upright round sack (a cylinder stood on end), a rim, a leather patch at the front
	piece(m, "Sack", mid * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(h, d, d), Palette.Core.Walnut, Enum.PartType.Cylinder)
	local rim = mid * CFrame.new(0, h / 2, 0)
	piece(m, "SackRim", rim * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(0.35, d + 0.25, d + 0.25), Palette.Stork.Strap, Enum.PartType.Cylinder)
	piece(m, "SackPatch", mid * CFrame.new(0, -h * 0.05, -d / 2 - 0.02), Vector3.new(d * 0.42, h * 0.34, 0.08), Palette.Core.ParcelKraft)
	-- the strap: up from both sides of the rim to a loop over the baby
	local top = size.Y * 0.55
	for _, sx in { -1, 1 } do
		local a = (rim * CFrame.new(sx * d / 2, 0, 0)).Position
		local b = (cf * CFrame.new(sx * d * 0.18, top, 0)).Position
		local len = (b - a).Magnitude
		piece(m, "Strap", CFrame.lookAt((a + b) / 2, b), Vector3.new(0.3, 0.12, len), Palette.Stork.Strap)
	end
	local over = cf * CFrame.new(0, top, 0)
	piece(m, "StrapTop", over, Vector3.new(d * 0.36 + 0.3, 0.12, 0.3), Palette.Stork.Strap)
	return over.Position -- where the strap hangs from
end

return BabySack
