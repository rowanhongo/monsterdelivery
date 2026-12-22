--!strict
-- Night/curator  (server)  Skullduggery
--
-- THE CURATOR, A STORK (the user, 2026-12-06: "maybe recycle the stork character. That would be
-- funny"; not a skeleton, so nobody takes it for a guest). It greets the guests in each room,
-- standing in front of them, and waits just outside the ring in the vote. (It used to walk ahead
-- to the next room; since the third pass the way there is shown on the map, controllers/Night/
-- travel, and everyone arrives together.)
-- This decides WHERE it is; every screen draws it (controllers/Night/curator) from the workspace
-- attributes below, so a late joiner sees it too:
--   CuratorAt     where it stands (on the floor)
--   CuratorLook   which way it faces
--   CuratorShown  false while the lights are out (it steps away in the dark)
-- It also knows THE WAY from room to room: the doorways in order (Curator.route), for the map.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Maps = require(ReplicatedStorage.Shared.config.Maps)
local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Curator")

local Curator = {}

-- a door's middle on the floor (plan units to studs: its map's Origin + plan * Scale)
local function doorPoint(door: any, L: any, y: number): Vector3
	local o = L.Origin
	return Vector3.new(o.X + door.at.X * L.Scale, y, o.Z + door.at.Y * L.Scale)
end

-- the rooms' door graph, breadth first: the doorways from `from` to `to`, in order (rooms and
-- corridors), at height `y`
function Curator.route(from: string, to: string, y: number): { Vector3 }
	if from == to then
		return {}
	end
	local prev: { [string]: { room: string, door: any, layout: any } } = {}
	local seen = { [from] = true }
	local queue = { from }
	while #queue > 0 do
		local room = table.remove(queue, 1) :: string
		if room == to then
			break
		end
		for _, m in Maps.list do
			for _, d in m.layout.Doors do
				local other = if d.a == room then d.b elseif d.b == room then d.a else nil
				if other and not seen[other] then
					seen[other] = true
					prev[other] = { room = room, door = d, layout = m.layout }
					table.insert(queue, other)
				end
			end
		end
	end
	local out = {}
	local room = to
	while prev[room] do
		table.insert(out, 1, doorPoint(prev[room].door, prev[room].layout, y))
		room = prev[room].room
	end
	return out
end

-- the stork's model goes where every screen can build it (it waits in the archive of
-- Monster Delivery's assets: util/StorkRig reads ReplicatedStorage.StorkAssets)
function Curator.init()
	if ReplicatedStorage:FindFirstChild("StorkAssets") then
		return
	end
	local archive = ServerStorage:FindFirstChild("Archive")
	local src = archive
		and archive:FindFirstChild("MonsterDelivery")
		and (archive :: any).MonsterDelivery:FindFirstChild("ReplicatedStorage")
		and (archive :: any).MonsterDelivery.ReplicatedStorage:FindFirstChild("StorkAssets")
	if src then
		src:Clone().Parent = ReplicatedStorage
	else
		log:warn("no StorkAssets in the archive: the Curator can't be drawn")
	end
end

-- stand at `p` (on the floor), facing `look`
function Curator.stand(p: Vector3, look: Vector3)
	workspace:SetAttribute("CuratorAt", p)
	workspace:SetAttribute("CuratorLook", look)
	workspace:SetAttribute("CuratorShown", true)
end

function Curator.show(on: boolean)
	workspace:SetAttribute("CuratorShown", on)
end

function Curator.clear()
	for _, k in { "CuratorAt", "CuratorLook", "CuratorShown" } do
		workspace:SetAttribute(k, nil)
	end
end

return Curator
