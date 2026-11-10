--!strict
-- config/HqLayout
--
-- Where the Cloud Post HQ's floors and tube are, in the numbers tools/blender/hq_kit.py
-- builds with (Blender studs: x right, y back, z up). The imported model is
-- Workspace.CloudPostHQ_shell; its pivot is the Blender origin, and Blender (x, y, z) sits at
-- pivot * (-x, z, y) in Roblox. Everything that needs an HQ position asks HqLayout.world().

local HqLayout = {}

HqLayout.MODEL_NAME = "CloudPostHQ_shell"
HqLayout.TUBE_RADIUS = 12
HqLayout.TUBE_DOOR_DEG = -90 -- the doorway faces the front (Blender -y)
HqLayout.TILE_TOP = 1.4 -- walking surface above a floor's z

-- One entry per floor, bottom to top. z is the floor's Blender height.
HqLayout.FLOORS = {
	{ Name = "Mailroom", Short = "1", Z = 200 },
	{ Name = "Hatchery", Short = "2", Z = 226, Top = 1.85 },
	{ Name = "Jobs & Gear", Short = "3", Z = 252, Top = 1.85 },
	{ Name = "Attic", Short = "4", Z = 278, Top = 1.85 },
}

-- Safe standing spot on Floor 2, out on the open deck in front of the house.
HqLayout.SPAWN = Vector3.new(0, -62, 226)

-- The boss stork's office on Floor 2 (D42): first spawn is at (0, -24) facing -y; his desk
-- sits just ahead of it, he stands behind it, in the gap between the counter stands.
HqLayout.BOSS_DESK = Vector2.new(0, -30)
HqLayout.BOSS_SPOT = Vector2.new(0, -34.5)
HqLayout.BOSS_GREET = Vector2.new(0, -26) -- in front of the desk (front edge -28.35), wings clear of it
-- The chute (drop hatch) on Floor 1 is the gap at x -6.45..6.45, y -35.5..-22.5; the statues
-- of the boss and his sister stand either side of it, facing into the room (D44).
HqLayout.STATUES = { StorkBoss = Vector2.new(-11, -29), StorkSis = Vector2.new(11, -29) }
-- Where visiting storks land and take off: the roof deck, in front of the tube door.
HqLayout.ROOF_LANDING = Vector2.new(0, -34)

-- Feet height (world Y) on a floor, and a point on it.
function HqLayout.onFloor(pivot: CFrame, floor: number, xy: Vector2): Vector3
	-- upper floors walk on the core ring, 0.45 above the tile top (measured in Play)
	local f = HqLayout.FLOORS[floor] :: any
	return HqLayout.world(pivot, xy.X, xy.Y, f.Z + (f.Top or HqLayout.TILE_TOP))
end

function HqLayout.world(pivot: CFrame, x: number, y: number, z: number): Vector3
	return pivot:PointToWorldSpace(Vector3.new(-x, z, y))
end

function HqLayout.findModel(): Model?
	return workspace:FindFirstChild(HqLayout.MODEL_NAME) :: Model?
end

return HqLayout
