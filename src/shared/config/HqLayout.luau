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
	{ Name = "Hatchery", Short = "2", Z = 226 },
	{ Name = "Jobs & Gear", Short = "3", Z = 252 },
	{ Name = "Attic", Short = "4", Z = 278 },
}

-- Safe standing spot on Floor 2, out on the open deck in front of the house.
HqLayout.SPAWN = Vector3.new(0, -62, 226)

function HqLayout.world(pivot: CFrame, x: number, y: number, z: number): Vector3
	return pivot:PointToWorldSpace(Vector3.new(-x, z, y))
end

function HqLayout.findModel(): Model?
	return workspace:FindFirstChild(HqLayout.MODEL_NAME) :: Model?
end

return HqLayout
