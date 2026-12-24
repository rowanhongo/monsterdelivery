--!strict
-- Night/curator  (server)  Skullduggery
--
-- THE CURATOR, A STORK (the user, 2026-12-06: "maybe recycle the stork character. That would be
-- funny"; not a skeleton, so nobody takes it for a guest). It greets the guests in the first room,
-- standing in front of them, and waits just outside the ring at a meeting.
-- This decides WHERE it is; every screen draws it (controllers/Night/curator) from the workspace
-- attributes below, so a late joiner sees it too:
--   CuratorAt     where it stands (on the floor)
--   CuratorLook   which way it faces
--   CuratorShown  false while the lights are out (it steps away in the dark)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Curator")

local Curator = {}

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
