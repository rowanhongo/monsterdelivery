--!strict
-- util/Bandana  (2026-11-22)
--
-- The Blue Bandana, the Stork Shop's first stork skin (config/Vehicles): a band round the
-- neck with a triangle hanging at the front, like the stork in the game's cover art. Built
-- from parts in the Palette's Denim; the first part returned is the root (everything else is
-- welded to an invisible upright root, so moving the root moves it all). `scale` 1 fits a worker stork's neck.

local Palette = require(script.Parent.Parent.config.Palette)

local Bandana = {}

local BLUE = Palette.Stork.Denim

function Bandana.build(scale: number): BasePart
	local function piece(class: string, size: Vector3): BasePart
		local p = Instance.new(class) :: BasePart
		p.Anchored = false
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.Massless = true
		p.Material = Enum.Material.Fabric
		p.Color = BLUE
		p.Size = size * scale
		return p
	end
	-- the root: an invisible core, upright (whoever moves it sets its whole CFrame)
	local root = piece("Part", Vector3.new(0.2, 0.2, 0.2))
	root.Name = "Bandana"
	root.Transparency = 1
	root.Anchored = true
	-- the band: a flat ring round the neck (a short cylinder, its axis up)
	local band = piece("Part", Vector3.new(0.45, 1.5, 1.5))
	;(band :: Part).Shape = Enum.PartType.Cylinder
	band.CFrame = CFrame.Angles(0, 0, math.pi / 2)
	-- the triangle at the front, pointing down, and the knot over it
	local tri = piece("WedgePart", Vector3.new(0.12, 1.1, 0.9))
	tri.CFrame = CFrame.new(0, -0.55 * scale, -0.7 * scale) * CFrame.Angles(math.pi, 0, 0)
	local knot = piece("Part", Vector3.new(0.35, 0.35, 0.35))
	;(knot :: Part).Shape = Enum.PartType.Ball
	knot.CFrame = CFrame.new(0, 0, -0.72 * scale)
	for _, p in { band, tri, knot } do
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = root, p
		w.Parent = p
		p.Parent = root
	end
	return root
end

return Bandana
