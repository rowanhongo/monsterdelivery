--!strict
-- Displays  (server service)  (back 2026-11-22)
--
-- OWNS: the showcase cloud stands in every claimed pod: small floating clouds round
--   the Unboxer in the back-left corner, each showing off a stork of yours: your stork first, then one per
--   skin you own, wearing it (2026-11-22). 3 clouds before your first rebirth, +1 a rebirth.
--   The modelled cloud is ServerStorage.PodProps.CloudStand; every client bobs anything
--   tagged "CloudBob" (client CloudBob). More stands come with more pod floors (rebirth).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Bandana = require(ReplicatedStorage.Shared.util.Bandana)
local Greybox = require(ReplicatedStorage.Shared.util.Greybox)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local StorkRig = require(ReplicatedStorage.Shared.util.StorkRig)
local VehicleConfig = require(ReplicatedStorage.Shared.config.Vehicles)

local Station = require(script.Parent.Station) :: any

local Displays = {}

-- beside the Unboxer in the back-left corner (it's at (-13.5, 14.5)): first its right, then its
-- left, then down the left wall. None behind it, where it hid them (2026-11-22). One to start,
-- one more for each rebirth.
local SPOTS = { -- pod-local (the front is -Z)
	Vector3.new(-5.5, 0, 14.5),
	Vector3.new(-21.5, 0, 14.5),
	Vector3.new(-20.5, 0, 5),
	Vector3.new(-20.5, 0, -3),
	Vector3.new(-20.5, 0, -11),
}
local FLOAT = 4 -- the cloud's middle above the deck
local BASE_CLOUDS = 1
local STATUE_H = 3.6
-- where the bandana sits on a stork STATUE_H tall (scaled from the live rig's neck spot)
local RIG_H, NECK_Y, NECK_Z = 7, 5.4, -0.5

-- a stork on the cloud's plate, in its feathers, wearing `skin` if it has one
local function showcase(cloud: Model, top: BasePart, skin: string?)
	local ok, statue = pcall(StorkRig.statue, "StorkBase", "Idle", 0, STATUE_H, Palette.Stork.Feather)
	if not ok then
		return
	end
	local at = CFrame.new(top.Position + Vector3.new(0, top.Size.Y / 2, 0)) * (top.CFrame - top.Position)
	statue:PivotTo(at * statue:GetPivot())
	if skin == "Bandana" then
		local k = STATUE_H / RIG_H
		local b = Bandana.build(0.9 * k)
		b.CFrame = at * CFrame.new(0, NECK_Y * k, NECK_Z * k)
		b.Parent = statue
	end
	statue.Name = "Showcase"
	statue.Parent = cloud
end

local function stand(parent: Instance, frame: CFrame, slot: number, skin: string?, show: boolean)
	local f = Greybox.folder(parent, "Stand" .. slot)
	-- the modelled cloud (tools/blender/workshop_props.py): pivot at its base, plate 2.95 above it
	local m = ServerStorage:WaitForChild("PodProps"):WaitForChild("CloudStand"):Clone()
	m:PivotTo(frame * CFrame.new(0, FLOAT + 1.3 - 2.95, 0))
	m:SetAttribute("Home", m:GetPivot())
	m:SetAttribute("Phase", slot * 1.3) -- out of step with the next cloud
	CollectionService:AddTag(m, "CloudBob")
	m.Parent = f
	local top = m:FindFirstChild("Top", true) :: BasePart?
	if top then
		top:SetAttribute("Slot", slot)
		if show then
			showcase(m, top, skin)
		end
	end
end

local function build(player: Player)
	local pod
	for _ = 1, 100 do
		pod = Station.pod(player)
		if pod then
			break
		end
		task.wait(0.2)
	end
	if pod == nil or player.Parent == nil then
		return
	end
	local old = pod.Folder:FindFirstChild("Displays")
	if old then
		old:Destroy()
	end
	-- what goes on show: your stork, then each skin you own (in shop order)
	local owned = string.split((player:GetAttribute("Vehicles") :: string?) or "", ",")
	local shows: { string } = { "" }
	for _, v in VehicleConfig.List do
		if table.find(owned, v.Id) then
			table.insert(shows, v.Id)
		end
	end
	local clouds = math.min(#SPOTS, BASE_CLOUDS + ((player:GetAttribute("Rebirths") :: number?) or 0))
	local f = Greybox.folder(pod.Folder, "Displays")
	for i = 1, clouds do
		local skin = shows[i]
		stand(f, pod.Frame * CFrame.new(SPOTS[i]), i, if skin ~= "" then skin else nil, skin ~= nil)
	end
end

function Displays.init() end

function Displays.start()
	local function go(p: Player)
		task.spawn(build, p)
		for _, a in { "Rebirths", "Vehicles" } do
			p:GetAttributeChangedSignal(a):Connect(function()
				task.spawn(build, p)
			end)
		end
	end
	Players.PlayerAdded:Connect(go)
	for _, p in Players:GetPlayers() do
		go(p)
	end
end

return Displays
