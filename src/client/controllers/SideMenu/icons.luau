--!strict
-- SideMenu/icons  (client)  Skullduggery
--
-- THE GAME'S ICONS: one sheet the user drew (2026-12-11, image 122574014985463, 1023x682), twelve
-- icons in a 4x3 grid, read left to right, top to bottom: Shop, Daily Rewards, Inventory, Invite,
-- Records, Sit Out, Today, Doubloons, Hats, Pets, Knives, Revolvers. Each is shown by cropping its
-- cell out of the sheet into a 44 px box, popping out over it. The side menu's cards wear them, the Rewards window's
-- tabs, the Shop's and Inventory's tabs, and the lobby's pads (Wardrobe/pad).

local TweenService = game:GetService("TweenService")

local Paper = require(script.Parent.Parent.Night.paper)

local Icons = {}

local SHEET = "rbxassetid://122574014985463"
local CELL = Vector2.new(1023 / 4, 682 / 3)
local ORDER = {
	"SHOP",
	"REWARDS",
	"INVENTORY",
	"INVITE",
	"RECORDS",
	"SITOUT",
	"TODAY",
	"DOUBLOONS",
	"HATS",
	"PETS",
	"KNIVES",
	"REVOLVERS",
}

-- the icon `name` in `box`, POPPING OUT (the user, 2026-12-11: "just have them popping out"): a
-- size bigger than its box and lifted, so it stands up over its card's edge, a soft shadow under it
-- down and to the right, ALWAYS A LITTLE TILTED ("just have them like that tilted angle all the
-- time. It looks really good"); bigger and tipped further while hovered, and while its tab is the
-- open one ("when it's selected as that one, like keep it in that way": Wardrobe/locker marks the
-- open tab's button "Open")
local POP = TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local TILT, TILT_UP = -7, -11
local function crop(name: string): (box: Frame) -> ()
	local k = (table.find(ORDER, name) :: number) - 1
	local at = Vector2.new((k % 4) * CELL.X, math.floor(k / 4) * CELL.Y)
	return function(box: Frame)
		local size = UDim2.fromScale(1.65, 1.65)
		local big = UDim2.fromScale(1.85, 1.85)
		local lift = UDim2.fromScale(0.5, 0.3)
		local shadow = Paper.make("ImageLabel", {
			Name = "IconShadow",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = lift + UDim2.fromOffset(2.5, 3.5),
			Size = size,
			Rotation = TILT,
			BackgroundTransparency = 1,
			Image = SHEET,
			ImageRectOffset = at,
			ImageRectSize = CELL,
			ImageColor3 = Color3.new(0, 0, 0),
			ImageTransparency = 0.6,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 2,
		}, box)
		local icon = Paper.make("ImageLabel", {
			Name = "Icon",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = lift,
			Size = size,
			Rotation = TILT,
			BackgroundTransparency = 1,
			Image = SHEET,
			ImageRectOffset = at,
			ImageRectSize = CELL,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 3,
		}, box)
		-- popped while hovered or open (off the button it sits on, once it's parented in)
		task.defer(function()
			local button = box:FindFirstAncestorWhichIsA("GuiButton")
			if button == nil then
				return
			end
			local hovered = false
			local function show()
				local on = hovered or button:GetAttribute("Open") == true
				local goal =
					{ Size = if on then big else size, Rotation = if on then TILT_UP else TILT }
				TweenService:Create(icon, POP, goal):Play()
				TweenService:Create(shadow, POP, goal):Play()
			end
			button.MouseEnter:Connect(function()
				hovered = true
				show()
			end)
			button.MouseLeave:Connect(function()
				hovered = false
				show()
			end)
			button:GetAttributeChangedSignal("Open"):Connect(show)
			show()
		end)
	end
end

Icons.ICONS = {} :: { [string]: (box: Frame) -> () }
for _, name in ORDER do
	Icons.ICONS[name] = crop(name)
end

-- a tab's art (Wardrobe/locker's `draw`): the icon `name`, big, a little below the middle
function Icons.tab(name: string, scale: number?): (f: Frame) -> ()
	return function(f: Frame)
		local box = Paper.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.55),
			Size = UDim2.fromOffset(44, 44),
			BackgroundTransparency = 1,
		}, f)
		Paper.make("UIScale", { Scale = scale or 1.3 }, box)
		Icons.ICONS[name](box)
	end
end

return Icons
