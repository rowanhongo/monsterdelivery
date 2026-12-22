--!strict
-- ui/Cane  (client)  Skullduggery
--
-- THE EVENT'S CANDY CANE as a picture: beside a price, on the purse, the shop's EVENT button, the
-- result card, over the floor in the rooms (Night/coins). The user's own picture once config/Event
-- has its id (CaneIcon); till then one drawn here from striped bars, all in scale, so it's sharp
-- at any size.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Event = require(ReplicatedStorage.Shared.config.Event)

local Cane = {}

local RED = Color3.fromHex("#D3202E")
local WHITE = Color3.fromHex("#FFF6EA")
local INK = Color3.fromHex("#1A1410")

-- the canes' purse (Night/paper's Paper.purse): a red bar, a cane on its end
Cane.PURSE = {
	top = Color3.fromHex("#F2705F"),
	mid = Color3.fromHex("#C9303A"),
	low = Color3.fromHex("#8E1A26"),
	draw = function(f: Frame)
		Cane.icon(f, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.7, 0.7),
		})
	end,
}

local function make(class: string, props: { [string]: any }, parent: Instance): any
	local i = Instance.new(class) :: any
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end

-- hard-edged slanted stripes, `n` red ones
local function stripes(parent: Instance, n: number)
	local keys = {}
	local count = n * 2
	for k = 0, count - 1 do
		local c = if k % 2 == 0 then RED else WHITE
		table.insert(keys, ColorSequenceKeypoint.new(if k == 0 then 0 else k / count + 0.001, c))
		table.insert(keys, ColorSequenceKeypoint.new((k + 1) / count, c))
	end
	make("UIGradient", { Color = ColorSequence.new(keys), Rotation = 60 }, parent)
end

-- one pass of the cane's shape, `grow` wider all round (the ink behind, then the sweet)
local function shape(box: Frame, grow: number, ink: boolean)
	local W = 0.17 + grow * 2 -- the bar's width
	local z = if ink then 1 else 2
	local function bar(x: number, top: number, foot: number)
		local b = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(x, top),
			Size = UDim2.fromScale(W, foot - top + grow),
			BackgroundColor3 = if ink then INK else Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			ZIndex = z,
		}, box)
		make("UICorner", { CornerRadius = UDim.new(0.3, 0) }, b)
		if not ink then
			stripes(b, if foot - top > 0.4 then 4 else 2)
		end
	end
	-- the hook: the top half of a ring, its bottom half cut off
	local R = 0.175 -- to the middle of the bar
	local reach = R + W / 2
	local MID = 0.34
	local cut = make("Frame", {
		Position = UDim2.fromScale(0.5 - reach, MID - reach),
		Size = UDim2.fromScale(reach * 2, reach + 0.01),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = z,
	}, box)
	local ring = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, reach / (reach + 0.01)),
		Size = UDim2.fromScale(R / reach, R * 2 / (reach + 0.01)),
		BackgroundTransparency = 1,
		ZIndex = z,
	}, cut)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ring)
	local stroke = make("UIStroke", {
		Color = if ink then INK else Color3.new(1, 1, 1),
		StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize,
		BorderStrokePosition = Enum.BorderStrokePosition.Center,
		Thickness = W / (R * 2),
	}, ring)
	if not ink then
		stripes(stroke, 3)
	end
	bar(0.5 - R, MID - 0.02, 0.5)
	bar(0.5 + R, MID - 0.02, 0.92)
end

-- a candy cane in `parent` (`props`: its place and size; kept square)
function Cane.icon(parent: Instance, props: { [string]: any }): GuiObject
	local box: any
	if Event.CaneIcon ~= 0 then
		box = make("ImageLabel", {
			Name = "Cane",
			BackgroundTransparency = 1,
			Image = "rbxassetid://" .. Event.CaneIcon,
			ScaleType = Enum.ScaleType.Fit,
		}, parent)
	else
		box = make("Frame", { Name = "Cane", BackgroundTransparency = 1 }, parent)
		make("UIAspectRatioConstraint", {}, box)
		shape(box, 0.028, true)
		shape(box, 0, false)
	end
	for k, v in props do
		box[k] = v
	end
	return box
end

-- a pack's heap: `n` canes in a row, overlapping
function Cane.heap(n: number): (Frame) -> ()
	return function(f: Frame)
		local step = 0.6 / math.max(n, 3)
		for k = 1, n do
			Cane.icon(f, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5 + (k - (n + 1) / 2) * step, 0.5),
				Size = UDim2.fromScale(0.95, 0.95),
				ZIndex = 3 + k,
			})
		end
	end
end

return Cane
