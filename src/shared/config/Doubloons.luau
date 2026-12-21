--!strict
-- config/Doubloons  Skullduggery
--
-- The museum's open floor spots (services/Doubloons.floorSpots). The coins that lay on them
-- during a round were cut (the user, 2026-11-29: step 1 of the direction reset, docs/skeleton/HANDOFF.md).

local Doubloons = {}

Doubloons.GridStep = 9 -- studs between spots
Doubloons.WallGap = 3 -- studs kept from a room's walls
Doubloons.FloorBand = 1.5 -- a hit higher than this above the floor is furniture, not floor
Doubloons.Headroom = 5 -- studs of clear air a spot needs above the floor

return Doubloons
