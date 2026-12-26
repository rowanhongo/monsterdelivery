--!strict
-- Night/chunky  (client)  Skullduggery
--
-- A BIG CARTOON BUTTON, a word or a price on it (the user, 2026-12-24, of the tutorial's first
-- pop-up: "The text is too long, and I feel like it's not colorful... look for references"). What
-- Pet Simulator 99 and the DevForum's cartoon kits do: green yes, red no, two shades and a darker
-- lip, a thick dark outline, fat white letters outlined too. Anchored by its middle; it swells
-- under the pointer and squashes when pressed. Used by the tutorial and BOOST OR BUY.

local TweenService = game:GetService("TweenService")

local Paper = require(script.Parent.paper)
local make = Paper.make

local Chunky = {}

Chunky.FONT = Font.fromEnum(Enum.Font.LuckiestGuy)

local SHADES = {
	green = { "#7BEA4F", "#2FB344", "#1A7A2E" },
	dark = { "#5A5148", "#342D27", "#1B1713" }, -- (not to be pressed yet)
	red = { "#FF7A6B", "#E0343F", "#971B2A" },
}
export type Button = { button: TextButton, set: (string, string) -> () }

function Chunky.new(
	parent: Instance,
	name: string,
	text: string,
	shade: string,
	textSize: number
): Button
	local b = make("TextButton", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),

		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 3,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0.2, 0) }, b)
	make("UIStroke", {
		Color = Paper.INK,
		Thickness = math.max(2.5, textSize * 0.09),
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, b)
	local face = make("Frame", {
		Size = UDim2.fromScale(1, 0.88),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 3,
	}, b)
	make("UICorner", { CornerRadius = UDim.new(0.2, 0) }, face)
	local sheen = make("UIGradient", { Rotation = 90 }, face)
	local words = make("TextLabel", {
		Position = UDim2.fromScale(0, 0.03), -- (this face sits high in its line)
		Size = UDim2.fromScale(1, 0.94),
		BackgroundTransparency = 1,
		FontFace = Chunky.FONT,
		TextSize = textSize,
		TextColor3 = Color3.new(1, 1, 1),
		ZIndex = 4,
	}, b)
	make("UIStroke", { Color = Paper.INK, Thickness = math.max(2, textSize * 0.08) }, words)
	local scale = make("UIScale", {}, b)
	local function to(size: number)
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Back), { Scale = size })
			:Play()
	end
	b.MouseEnter:Connect(function()
		to(1.06)
	end)
	b.MouseLeave:Connect(function()
		to(1)
	end)
	b.MouseButton1Down:Connect(function()
		to(0.93)
	end)
	b.MouseButton1Up:Connect(function()
		to(1)
	end)
	local function set(says: string, colour: string)
		local c = SHADES[colour]
		b.BackgroundColor3 = Color3.fromHex(c[3])
		sheen.Color = ColorSequence.new(Color3.fromHex(c[1]), Color3.fromHex(c[2]))
		words.Text = says
	end
	set(text, shade)
	return { button = b, set = set }
end

return Chunky
