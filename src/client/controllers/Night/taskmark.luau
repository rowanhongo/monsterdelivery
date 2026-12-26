--!strict
-- Night/taskmark  (client)  Skullduggery
--
-- A TASK'S MARK: the minimap's yellow "!" badge with a point under it, and the yellow glow on the
-- task itself. One look, wherever a task is pointed out: a round (Night/pointers) and the tutorial
-- (controllers/Practice), so what you learn there is what you look for here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiFont = require(ReplicatedStorage.Shared.util.UiFont)
local Paper = require(script.Parent.paper)

local TaskMark = {}

local make = Paper.make

TaskMark.YELLOW = Color3.fromHex("#FFD92E") -- (the minimap's)
TaskMark.SIZE = 34 -- px across, at scale 1

-- the badge, its point at the frame's foot
function TaskMark.badge(parent: Instance): Frame
	local mark = make("Frame", {
		Name = "Pointer",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(TaskMark.SIZE, TaskMark.SIZE * 1.5),
		BackgroundTransparency = 1,
	}, parent)
	local point = make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(TaskMark.SIZE, TaskMark.SIZE * 0.7),
		BackgroundTransparency = 1,
		FontFace = UiFont.TITLE,
		TextSize = TaskMark.SIZE * 0.7,
		TextColor3 = TaskMark.YELLOW,
		Text = "▼",
	}, mark)
	make("UIStroke", { Color = Paper.INK, Thickness = 2.5 }, point)
	local disc = make("Frame", {
		Size = UDim2.fromOffset(TaskMark.SIZE, TaskMark.SIZE),
		BackgroundColor3 = TaskMark.YELLOW,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, mark)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, disc)
	make("UIStroke", { Color = Paper.INK, Thickness = 3 }, disc)
	make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		FontFace = UiFont.TITLE,
		TextSize = TaskMark.SIZE * 0.86,
		TextColor3 = Paper.INK,
		Text = "!",
	}, disc)
	return mark
end

-- the glow, off till it's given a task (Adornee) and Enabled
function TaskMark.glow(parent: Instance): Highlight
	return make("Highlight", {
		Name = "TaskGlow",
		FillColor = TaskMark.YELLOW,
		FillTransparency = 0.7,
		OutlineColor = TaskMark.YELLOW,
		DepthMode = Enum.HighlightDepthMode.Occluded, -- (never through a wall)
		Enabled = false,
	}, parent)
end

return TaskMark
