--!strict
-- Doubloons  (server service)  Skullduggery
--
-- OWNS: the doubloon balance (the player attribute "Doubloons", from the profile) and the museum's
--   open floor spots (Doubloons.floorSpots), where the night's bots start (services/Night).
-- The coins lying about the museum during a round were cut (the user, 2026-11-29: step 1 of the direction reset, docs/skeleton/HANDOFF.md).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.config.Doubloons)
local Maps = require(ReplicatedStorage.Shared.config.Maps)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Data = require(script.Parent.Data)

local log = Logger.new("Doubloons")

local Doubloons = {}

local spots: { [string]: { Vector3 } } = {} -- on the rooms' floors, by map

-- a grid over each room's floor, kept off the walls, each spot looked at from above so it is floor
-- (not a table, a case or a plinth) with headroom
local function findSpots(map: Maps.Map, model: Instance)
	local Layout = map.layout
	local S, o = Layout.Scale, Layout.Origin
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { model }
	local gap, step = Config.WallGap, Config.GridStep
	local found: { Vector3 } = {}
	for _, room in Layout.Rooms do
		local b = room.box
		local x0, x1 = o.X + b[1] * S + gap, o.X + (b[1] + b[3]) * S - gap
		local z0, z1 = o.Z + b[2] * S + gap, o.Z + (b[2] + b[4]) * S - gap
		local top = o.Y + (room.ceiling or 40) * S - 1
		local x = x0
		while x <= x1 do
			local z = z0
			while z <= z1 do
				local hit = workspace:Raycast(
					Vector3.new(x, top, z),
					Vector3.new(0, o.Y - top - 3, 0),
					params
				)
				if hit and hit.Normal.Y > 0.9 and hit.Position.Y - o.Y < Config.FloorBand then
					-- headroom: nothing hanging low over it (a sign, a skeleton's jaw)
					local up = workspace:Raycast(
						hit.Position + Vector3.new(0, 0.2, 0),
						Vector3.new(0, Config.Headroom, 0),
						params
					)
					if up == nil then
						table.insert(found, hit.Position)
					end
				end
				z += step
			end
			x += step
		end
	end
	spots[map.name] = found
	log:info("spots found", { map = map.name, floor = #found })
end

-- the open floor spots over every room of tonight's map (on the floor, clear of furniture). Only
-- tonight's: with every map's in one list, half of each guest's coins lay on the other map
function Doubloons.floorSpots(): { Vector3 }
	return table.clone(spots[Maps.current().name] or {})
end

function Doubloons.init()
	Data.onLoaded(function(player, data)
		player:SetAttribute("Doubloons", data.Doubloons)
	end)
end

function Doubloons.start()
	task.spawn(function()
		-- the museum's rooms are built by services/Museum.start; look once they are in
		-- (and the yacht's, by services/Yacht: every map's floor, config/Maps)
		for _, map in Maps.list do
			local model = workspace:WaitForChild(map.model, 60)
			if model then
				task.wait(2)
				findSpots(map, model)
			end
		end
	end)
end

return Doubloons
