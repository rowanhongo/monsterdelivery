--!strict
-- config/WorldLayout  (D28)
--
-- Where things sit in the sky. World studs, Roblox axes (Y up). The HQ's own insides are in
-- config/HqLayout (Blender numbers, placed through the model's pivot).
--
--   HQ_PIVOT        the HQ model's pivot (its Blender origin). Floor 1 stands ~700 up, high
--                   above the clouds, so the Drop is a real fall.
--   SKY_FLOOR_Y     a sky-blue floor far below everything: looking down through the clouds
--                   shows blue sky, never a grey baseplate.
--   Islands         each island's route zone: Start is where the Drop lands, the route runs
--                   along -Z (away from the HQ's front) to the house.

local WorldLayout = {}

WorldLayout.HQ_PIVOT = CFrame.new(0, 500, 0)
WorldLayout.SKY_FLOOR_Y = -400

-- Cloud Pods (D19-D20): 12 around Floor 2, centred every 30 deg from 15 deg, starter 52 x 52,
-- near edge at radius 134, bridges 12 wide from the shelf rim (radius 80).
WorldLayout.Pods = {
	Count = 12,
	FirstDeg = 15,
	NearEdge = 134, -- bridge 10% shorter (D37)
	Size = 52,
	BridgeWidth = 12,
	ShelfRim = 80,
}

WorldLayout.Islands = {
	town = {
		Origin = Vector3.new(0, 0, -260), -- centre of the island top
		Start = Vector3.new(0, 4, -190), -- where the Drop lands (route start, -Z goes forward)
		LaneDepth = 10,
		LaneWidth = 60,
	},
}

-- Greybox timings for the first-time player (the real numbers live in config/Rarities and
-- config/Tuning; the tutorial cocoon is fast on purpose so the first loop takes minutes).
WorldLayout.Tutorial = {
	WarmSeconds = 10,
	DropSeconds = 3.2,
	StorkSeconds = 3.5,
}

return WorldLayout
