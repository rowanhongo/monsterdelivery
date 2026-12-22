--!strict
-- ui/TourMapArt  (client)  Skullduggery
--
-- A tour map drawn from its plan, for a map with no picture yet (config/Maps `image` nil): the
-- ground, the lanes between the stops, and each stop as a rounded patch with its name. Drawn
-- into the travel map's and the clue card's picture frames, and faded with the picture (it
-- follows the frame's ImageTransparency).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maps = require(ReplicatedStorage.Shared.config.Maps)

local TourMapArt = {}

local GROUND = Color3.fromHex("#1E2E1B")
local LANE = Color3.fromHex("#6A5034")
local NAME = Color3.fromHex("#F4EBD9")

-- `toPx(x, z)`: a world point (x, z) to px in `frame`; `labels`: write each stop's name
function TourMapArt.draw(
	frame: ImageLabel,
	map: Maps.Map,
	toPx: (number, number) -> Vector2,
	labels: boolean
)
	local L = map.layout
	local S, o = L.Scale, L.Origin
	local parts: { { gui: GuiObject, base: number, text: boolean? } } = {}
	local function add(gui: GuiObject, base: number, text: boolean?)
		table.insert(parts, { gui = gui, base = base, text = text })
	end
	local bg = Instance.new("Frame")
	bg.Name = "Ground"
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = L.MapGround or GROUND
	bg.BorderSizePixel = 0
	bg.ZIndex = frame.ZIndex
	bg.Parent = frame
	add(bg, 0)
	local function centreOf(name: string): Vector2?
		for _, r in L.Rooms do
			if r.name == name then
				local b = r.box
				return toPx(o.X + (b[1] + b[3] / 2) * S, o.Z + (b[2] + b[4] / 2) * S)
			end
		end
		return nil
	end
	for _, d in L.Doors do
		local a, b = centreOf(d.a), centreOf(d.b)
		if a and b then
			local mid, len = (a + b) / 2, (b - a).Magnitude
			local w =
				math.max(3, (d.width or 12) * S * (len / math.max(1, (b - a).Magnitude)) * 0.25)
			local lane = Instance.new("Frame")
			lane.Name = "Lane"
			lane.AnchorPoint = Vector2.new(0.5, 0.5)
			lane.Position = UDim2.fromOffset(mid.X, mid.Y)
			lane.Size = UDim2.fromOffset(len, w)
			lane.Rotation = math.deg(math.atan2(b.Y - a.Y, b.X - a.X))
			lane.BackgroundColor3 = L.MapLane or LANE
			lane.BorderSizePixel = 0
			lane.ZIndex = frame.ZIndex
			lane.Parent = frame
			add(lane, 0)
		end
	end
	for _, r in L.Rooms do
		local b = r.box
		local p0 = toPx(o.X + b[1] * S, o.Z + b[2] * S)
		local p1 = toPx(o.X + (b[1] + b[3]) * S, o.Z + (b[2] + b[4]) * S)
		local room = Instance.new("Frame")
		room.Name = r.name
		room.Position = UDim2.fromOffset(p0.X, p0.Y)
		room.Size = UDim2.fromOffset(p1.X - p0.X, p1.Y - p0.Y)
		local h, s, v = (r.color :: Color3):ToHSV()
		room.BackgroundColor3 = Color3.fromHSV(h, s * 0.8, math.min(1, v * 1.25))
		room.BorderSizePixel = 0
		room.ZIndex = frame.ZIndex
		room.Parent = frame
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.18, 0)
		corner.Parent = room
		add(room, 0)
		if labels then
			local t = Instance.new("TextLabel")
			t.Size = UDim2.fromScale(1, 1)
			t.BackgroundTransparency = 1
			t.Font = Enum.Font.LuckiestGuy
			t.Text = r.label or r.name
			t.TextColor3 = NAME
			t.TextScaled = true
			t.ZIndex = frame.ZIndex
			t.Parent = room
			local pad = Instance.new("UIPadding")
			pad.PaddingLeft, pad.PaddingRight = UDim.new(0.04, 0), UDim.new(0.04, 0)
			pad.PaddingTop, pad.PaddingBottom = UDim.new(0.3, 0), UDim.new(0.3, 0)
			pad.Parent = t
			add(t, 0, true)
		end
	end
	-- fade with the picture
	local function follow()
		local f = frame.ImageTransparency
		for _, p in parts do
			local v = p.base + (1 - p.base) * f
			if p.text then
				(p.gui :: TextLabel).TextTransparency = v
			else
				p.gui.BackgroundTransparency = v
			end
		end
	end
	frame:GetPropertyChangedSignal("ImageTransparency"):Connect(follow)
	follow()
end

return TourMapArt
