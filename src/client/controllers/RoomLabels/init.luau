--!strict
-- RoomLabels  (client controller)  Skullduggery
--
-- OWNS: hiding a room's floating name while you're inside that room (the user, 2026-11-24:
--   "it's good when I'm far away, but once I've entered the room, let that text disappear").
--   services/Museum tags each room and corridor label with the attribute Room = its name;
--   this checks a few times a second which rooms and corridors you're standing in
--   (config/MuseumLayout boxes) and fades those labels out, on this screen only, and back in
--   as you leave (the user, 2026-11-24: not a sudden pop, "fade smoothly and gracefully").

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Layout = require(ReplicatedStorage.Shared.config.MuseumLayout)

local CHECK = 0.2 -- seconds between checks
local MARGIN = 1 -- studs inside a room's walls before its label goes
local FADE = TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

local RoomLabels = {}

type Rect = { x0: number, z0: number, x1: number, z1: number }

-- each room's and corridor's floor as world rectangles
local function areas(): { [string]: { Rect } }
	local S, o = Layout.Scale, Layout.Origin
	local out: { [string]: { Rect } } = {}
	for _, list in { Layout.Rooms, Layout.Insets } do
		for _, r in list do
			local b = r.box
			out[r.name] = {
				{
					x0 = o.X + b[1] * S + MARGIN,
					z0 = o.Z + b[2] * S + MARGIN,
					x1 = o.X + (b[1] + b[3]) * S - MARGIN,
					z1 = o.Z + (b[2] + b[4]) * S - MARGIN,
				},
			}
		end
	end
	for _, c in Layout.Corridors do
		local rects = {}
		local hw = c.width / 2
		for k = 1, #c.points - 1 do
			local a, b = c.points[k], c.points[k + 1]
			table.insert(rects, {
				x0 = o.X + math.min(a.X, b.X) * S - hw,
				z0 = o.Z + math.min(a.Y, b.Y) * S - hw,
				x1 = o.X + math.max(a.X, b.X) * S + hw,
				z1 = o.Z + math.max(a.Y, b.Y) * S + hw,
			})
		end
		out[c.name] = rects
	end
	return out
end

local function inside(rects: { Rect }, p: Vector3): boolean
	for _, r in rects do
		if p.X >= r.x0 and p.X <= r.x1 and p.Z >= r.z0 and p.Z <= r.z1 then
			return true
		end
	end
	return false
end

local hidden: { [TextLabel]: boolean } = {}

local function fade(text: TextLabel, hide: boolean)
	if (hidden[text] or false) == hide then
		return
	end
	hidden[text] = hide
	local t = if hide then 1 else 0
	TweenService:Create(text, FADE, { TextTransparency = t, TextStrokeTransparency = t }):Play()
end

function RoomLabels.init() end

function RoomLabels.start()
	local where = areas()
	local player = Players.LocalPlayer
	task.spawn(function()
		local museum = workspace:WaitForChild("Museum", 60)
		if museum == nil then
			return
		end
		while true do
			task.wait(CHECK)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			for _, anchor in museum:GetChildren() do
				local room = anchor:GetAttribute("Room")
				local gui = type(room) == "string" and anchor:FindFirstChildOfClass("BillboardGui")
				local text = gui and gui:FindFirstChildOfClass("TextLabel")
				if text then
					local rects = where[room]
					fade(text, root ~= nil and rects ~= nil and inside(rects, root.Position))
				end
			end
		end
	end)
end

return RoomLabels
