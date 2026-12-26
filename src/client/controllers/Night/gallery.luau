--!strict
-- Night/gallery  (client)  Skullduggery
--
-- THE MUSEUM AFTER DARK: the look of every panel you choose things in (the shop, the inventory,
-- the ghosts' lineup, the result card). The tenth pass (2026-12-07; the user: "All of the UI, to be
-- honest, looks AI. Try and figure that out... even the UI is kind of fuzzy"). What was wrong, and
-- the rule each part of this kit follows (docs/skeleton/murder-tour.md, "Tenth pass"):
--   * FUZZY: tilted words. Roblox draws a rotated GuiObject's text without anti-aliasing (measured
--     in Studio 2026-12-07: a UIScale of 1.25 left the text as sharp as full size; a 2-degree tilt
--     blurred it). Every folder, card, title and slip was tilted a degree or two. RULE: nothing that
--     holds words is ever rotated (a stamp or a coin may move, never tilt).
--   * ONE TEMPLATE FOR EVERYTHING: every box was the same cream card with the same black outline
--     and the same hairline inner border, so nothing stood out from anything else. RULE: outlines
--     are gone; things are told apart by fill (dark panel, darker wells, brass for what you press)
--     and by size; one strong thing per panel.
--   * A GIMMICK ON EVERY TITLE: ransom letters were the headline of every panel, a novelty become
--     noise. RULE: ransom letters only at the tour's big moments (the role card, the winners'
--     banner); panel titles are set in one heavy serif, left-aligned, like a museum's plaques.
--   * NOTHING TO LOOK AT: a knife skin was three coloured dots. RULE: every item is shown as itself,
--     lit in a display case tinted by its rarity.
-- The palette: night-dark panels (the museum after closing), brass (its plaques and rails) for
-- titles and what you press, bone for words, blood for danger.

local Paper = require(script.Parent.paper)
local S = require(script.Parent.state)

local GuiService = game:GetService("GuiService")

local Gallery = {}

local make = Paper.make
Gallery.make = make

Gallery.NIGHT = Color3.fromHex("#17120F") -- a panel
Gallery.NIGHT_2 = Color3.fromHex("#221B17") -- raised: a card
Gallery.NIGHT_3 = Color3.fromHex("#2E2520") -- a well, an idle tab, a spent button
Gallery.LINE = Color3.fromHex("#3D322B") -- a rule between parts
Gallery.BRASS = Color3.fromHex("#C9A24A")
Gallery.BRASS_HI = Color3.fromHex("#E9CB7E")
Gallery.BRASS_LO = Color3.fromHex("#8A6A25")
Gallery.BONE = Color3.fromHex("#EFE4CB") -- words
Gallery.BONE_DIM = Color3.fromHex("#A3957F") -- quieter words
Gallery.BLOOD = Color3.fromHex("#B3242F")
Gallery.BLOOD_HI = Color3.fromHex("#D6404B")
Gallery.GREEN = Color3.fromHex("#2E9E4E")
Gallery.GREEN_HI = Color3.fromHex("#45BF66")

local function weight(e: Enum.Font, w: Enum.FontWeight): Font
	return Font.new(Font.fromEnum(e).Family, w)
end
-- a heavy serif for titles (a museum plaque), a condensed sans for labels and numbers, a serif
-- for sentences
Gallery.TITLE = weight(Enum.Font.Merriweather, Enum.FontWeight.Heavy)
Gallery.LABEL = weight(Enum.Font.Oswald, Enum.FontWeight.SemiBold)
Gallery.LABEL_BOLD = weight(Enum.Font.Oswald, Enum.FontWeight.Bold)
Gallery.BODY = weight(Enum.Font.Merriweather, Enum.FontWeight.Regular)
Gallery.BODY_BOLD = weight(Enum.Font.Merriweather, Enum.FontWeight.Bold)

-- words: no background, left-aligned unless told
function Gallery.text(parent: Instance, props: { [string]: any }): TextLabel
	local l = make("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = Gallery.BODY,
		TextColor3 = Gallery.BONE,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		RichText = true,
	}, parent)
	for k, v in props do
		(l :: any)[k] = v
	end
	return l
end

-- a label: condensed capitals
function Gallery.label(parent: Instance, props: { [string]: any }): TextLabel
	local l = Gallery.text(parent, { FontFace = Gallery.LABEL, TextSize = 14 })
	for k, v in props do
		(l :: any)[k] = v
	end
	return l
end

local function corner(o: Instance, r: number)
	make("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end
Gallery.corner = corner

-- A WINDOW: a dark panel on a hard shadow, with a fine brass rule along its top edge. Returns the
-- holder (place and size this) and the panel inside it (put things in this).
function Gallery.window(parent: Instance, props: { [string]: any }): (Frame, Frame)
	local holder = make("Frame", { BackgroundTransparency = 1 }, parent)
	for k, v in props do
		(holder :: any)[k] = v
	end
	local shadow = make("Frame", {
		Name = "Shadow",
		Position = UDim2.fromOffset(0, 8),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
	}, holder)
	corner(shadow, 10)
	local panel = make("Frame", {
		Name = "Panel",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Gallery.NIGHT,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, holder)
	corner(panel, 10)
	-- (a faint warm light from above, as a gallery's lamps)
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.fromHex("#2A201A"), Gallery.NIGHT),
	}, panel)
	make("Frame", {
		Name = "Rule",
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 0, 3),
		BackgroundColor3 = Gallery.BRASS,
		BorderSizePixel = 0,
	}, panel)
	return holder, panel
end

-- a title, a museum plaque's heavy serif, and a small label over it (the kicker)
function Gallery.heading(
	parent: Instance,
	kicker: string,
	title: string,
	at: UDim2
): (TextLabel, TextLabel)
	local k = Gallery.label(parent, {
		Name = "Kicker",
		Position = at,
		Size = UDim2.fromOffset(300, 16),
		TextSize = 14,
		TextColor3 = Gallery.BRASS,
		Text = kicker,
	})
	local t = Gallery.text(parent, {
		Name = "Title",
		Position = at + UDim2.fromOffset(0, 16),
		Size = UDim2.fromOffset(360, 38),
		FontFace = Gallery.TITLE,
		TextSize = 32,
		Text = title,
	})
	return k, t
end

-- A BUTTON. `style`: "brass" (the thing to press), "blood" (a second press to be sure), "green"
-- (Robux), "dark" (done, or nothing to do). A darker lip under it, so it looks pressable.
export type Button = { button: TextButton, set: (text: string, style: string) -> () }
local STYLES = {
	brass = { Gallery.BRASS_HI, Gallery.BRASS, Gallery.BRASS_LO, Gallery.NIGHT },
	blood = { Gallery.BLOOD_HI, Gallery.BLOOD, Color3.fromHex("#6E141B"), Gallery.BONE },
	green = { Gallery.GREEN_HI, Gallery.GREEN, Color3.fromHex("#1B5E2E"), Color3.new(1, 1, 1) },
	dark = { Gallery.NIGHT_3, Gallery.NIGHT_3, Gallery.NIGHT_3, Gallery.BONE_DIM },
}
function Gallery.button(parent: Instance, props: { [string]: any }): Button
	local b = make("TextButton", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		AutoButtonColor = true,
		FontFace = Gallery.LABEL_BOLD,
		TextSize = 17,
		Text = "",
	}, parent)
	for k, v in props do
		(b :: any)[k] = v
	end
	corner(b, 6)
	local grad = make("UIGradient", { Rotation = 90 }, b)
	local lip = make("Frame", {
		Name = "Lip",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 3),
		BorderSizePixel = 0,
		ZIndex = b.ZIndex,
	}, b)
	corner(lip, 6)
	-- (the words on a label of their own: a UIGradient tints its object's own text too, so words
	-- set on the button came out red on red, green on green; measured in Studio 2026-12-07)
	local words = Gallery.label(b, {
		Name = "Words",
		Size = UDim2.new(1, 0, 1, -2),
		FontFace = Gallery.LABEL_BOLD,
		TextSize = b.TextSize,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = b.ZIndex,
	})
	local function set(text: string, style: string)
		local s = STYLES[style] or STYLES.brass
		grad.Color = ColorSequence.new(s[1], s[2])
		lip.BackgroundColor3 = s[3]
		lip.Visible = style ~= "dark"
		b.TextColor3 = s[4]
		words.TextColor3 = s[4]
		words.Text = text
		b.AutoButtonColor = style ~= "dark"
	end
	set("", "brass")
	return { button = b, set = set }
end

-- the doubloon
function Gallery.coin(parent: Instance, props: { [string]: any }): ImageLabel
	local i = make("ImageLabel", {
		BackgroundTransparency = 1,
		Image = "rbxassetid://75613452081989", -- (config/LobbyLayout.DoubloonIcon)
		ScaleType = Enum.ScaleType.Fit,
	}, parent)
	for k, v in props do
		(i :: any)[k] = v
	end
	return i
end

-- YOUR DOUBLOONS: a dark well with the coin and the count. Returns the well and its number.
function Gallery.purse(parent: Instance, props: { [string]: any }): (Frame, TextLabel)
	local well = make("Frame", {
		BackgroundColor3 = Gallery.NIGHT_3,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(0, 36),
		AutomaticSize = Enum.AutomaticSize.X,
	}, parent)
	for k, v in props do
		(well :: any)[k] = v
	end
	corner(well, 18)
	make("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 14) }, well)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, well)
	Gallery.coin(well, { LayoutOrder = 1, Size = UDim2.fromOffset(28, 28) })
	local n = Gallery.label(well, {
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 36),
		FontFace = Gallery.LABEL_BOLD,
		TextSize = 20,
		Text = "0",
	})
	return well, n
end

-- a close button: a red round with an X (red, as every close: the user, 2026-12-17)
function Gallery.close(parent: Instance, props: { [string]: any }, onClose: () -> ()): TextButton
	local b = make("TextButton", {
		Size = UDim2.fromOffset(36, 36),
		BackgroundColor3 = Color3.fromHex("#B3242F"),
		BorderSizePixel = 0,
		FontFace = Gallery.LABEL_BOLD,
		TextSize = 20,
		TextColor3 = Gallery.BONE,
		Text = "X",
		AutoButtonColor = true,
	}, parent)
	for k, v in props do
		(b :: any)[k] = v
	end
	corner(b, 18)
	b.Activated:Connect(onClose)
	return b
end

-- TABS: words in a row, the open one bright with a brass bar under it, the rest dim. Returns a
-- function that marks which is open.
function Gallery.tabs(
	parent: Instance,
	names: { string },
	props: { [string]: any },
	pick: (name: string) -> ()
): (string) -> ()
	local row =
		make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 34) }, parent)
	for k, v in props do
		(row :: any)[k] = v
	end
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 22),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, row)
	local items: { [string]: { b: TextButton, bar: Frame } } = {}
	for k, name in names do
		local b = make("TextButton", {
			LayoutOrder = k,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromScale(0, 1),
			BackgroundTransparency = 1,
			FontFace = Gallery.LABEL_BOLD,
			TextSize = 17,
			TextColor3 = Gallery.BONE_DIM,
			Text = name,
			AutoButtonColor = false,
		}, row)
		local bar = make("Frame", {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, 3),
			BackgroundColor3 = Gallery.BRASS,
			BorderSizePixel = 0,
			Visible = false,
		}, b)
		b.Activated:Connect(function()
			pick(name)
		end)
		items[name] = { b = b, bar = bar }
	end
	return function(open: string)
		for name, it in items do
			local on = name == open
			it.b.TextColor3 = if on then Gallery.BONE else Gallery.BONE_DIM
			it.bar.Visible = on
		end
	end
end

-- A DISPLAY CASE: a card whose top is a lit case, its light the item's rarity colour rising from
-- a strip along the case's foot. Returns the card and the case (put the item's picture in it).
function Gallery.case(
	parent: Instance,
	props: { [string]: any },
	light: Color3,
	caseH: number
): (Frame, Frame)
	local card = make("Frame", {
		BackgroundColor3 = Gallery.NIGHT_2,
		BorderSizePixel = 0,
	}, parent)
	for k, v in props do
		(card :: any)[k] = v
	end
	corner(card, 8)
	local case = make("Frame", {
		Name = "Case",
		Position = UDim2.fromOffset(6, 6),
		Size = UDim2.new(1, -12, 0, caseH),
		BackgroundColor3 = Color3.fromHex("#0F0B09"),
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, card)
	corner(case, 6)
	-- the light: the rarity's colour, strong at the case's foot, gone by its top
	local glow = make("Frame", {
		Name = "Light",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = light,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, case)
	make("UIGradient", {
		Rotation = -90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.35),
			NumberSequenceKeypoint.new(0.55, 0.85),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, glow)
	make("Frame", {
		Name = "Strip",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 3),
		BackgroundColor3 = light,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, case)
	return card, case
end

-- A WINDOW'S HEIGHT ON A PHONE (2026-12-24, the user: "Mobile needs to be actively researched and
-- resized"): drawn 600 and more tall and shrunk to a phone's 340, a window's words came out 6 or 7
-- px high. Drawn shorter it shrinks less, so everything in it is bigger; its page scrolls.
Gallery.PHONE_H = 490
local PHONE_FILL = 0.82
function Gallery.tall(h: number): number
	return if S.phone() then math.min(h, Gallery.PHONE_H) else h
end

-- a panel's size on this screen: drawn for `w` x `h`, shrunk to fit (never grown: a UIScale keeps
-- words sharp, but the panels are drawn at the size they read best), except on a console's TV, read
-- from across the room (Creator Docs, "Build for the 10ft experience"): there up to TV_MOST
local TV_MOST = 1.4
function Gallery.fit(o: GuiObject, w: number, h: number): UIScale
	local u = make("UIScale", {}, o)
	local function fit()
		local v = workspace.CurrentCamera.ViewportSize
		if S.phone() then
			-- (`h` has some 50 px of margin to spare. PHONE_FILL of the height: the whole of it was
			-- "too big of a menu", the user, 2026-12-24)
			u.Scale = math.clamp(math.min(v.Y * PHONE_FILL / (h - 50), (v.X - 40) / w), 0.4, 1)
			return
		end
		local most = if GuiService:IsTenFootInterface() then TV_MOST else 1
		u.Scale = math.clamp(math.min((v.Y - 60) / h, (v.X - 40) / w), 0.45, most)
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	return u
end

return Gallery
