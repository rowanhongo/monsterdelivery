--!strict
-- Wardrobe/locker  (client)  Skullduggery
--
-- THE SHOP'S AND THE INVENTORY'S WINDOW: Murder Mystery 2's structure, on the result slip's paper.
--
-- THE FIFTEENTH PASS (2026-12-07). The user, beside MM2's shop and inventory: "make it look like
-- the paper, like the one that tells you at the end of the game... the difference between a
-- category and a listing in terms of just how it's sized, how it looks... just make the structure
-- the same as theirs. Just keep our now like paper looking design"; "the unnecessary spiral effect
-- and background effect... just did not have, and it just makes it look weird"; "it's such a
-- confusing mess. Clear size, clear design language". What MM2 does, and so what this does:
--   * THE WINDOW is the result slip, as big as a window (Night/paper's Paper.window): cream paper,
--     a hard shadow, a printed hairline, a torn foot; its name in ransom letters across its top
--     edge, as the result card's title stands over its slip.
--   * A CATEGORY IS A TAB, NEVER A LISTING: short and wide, a strong colour lit from above, its
--     thing popping up out of it, its name in chunky white along its foot. The open one stands up,
--     ringed in ink; the others are washed out with paper.
--   * A LISTING IS A PHOTOGRAPH: a dark, plain square (no halo, no rays, no colour fill: MM2's grey
--     tile), the thing on it, its name on a band of its rarity's colour along its foot, its price
--     over the band's right end in white with a doubloon, a small word for its kind on the left.
--     One shape, so a listing never looks like a category.
--   * SIZES SAY WHAT MATTERS (MM2's shop front, Rivals', Fortnite's): not one straight row. A shop
--     page is laid out by Locker.bento: the best thing big, the rest stacked beside it, then rows;
--     the doubloon packs as wide photographs with their art and a price (Locker.pack). The
--     inventory stays MM2's even grid.
--   * YOUR DOUBLOONS: the gold bar with its shine (Paper.purse), top right.
--   * A LISTING PRESSED opens it over the window as a slip of its own (MM2's item view): its rarity
--     on the slip's tab, its photograph, its name in ransom letters, a typed line, its buttons.
--   * WEARING down the right (the inventory; MM2's equipped column): a photograph a kind.
--   * A typed line along the foot: what just happened, or when the stock turns.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Cosmetics = require(ReplicatedStorage.Shared.config.Cosmetics)
local ItemIcons = require(ReplicatedStorage.Shared.config.ItemIcons)
local Cane = require(script.Parent.Parent.Parent.ui.Cane)
local G = require(script.Parent.Parent.Night.gallery)
local Paper = require(script.Parent.Parent.Night.paper)
local S = require(script.Parent.Parent.Night.state)
local picture = require(script.Parent.picture)

local make = G.make

local Locker = {}

local PAD = 20
local FOOT = 38 -- the typed line's strip at the foot
local GAP = 12 -- between listings
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local INK = Paper.INK
local DIM = 0.45 -- the item view's dim over the window
-- GREY, NOT BLACK (2026-12-17; the user, of OBSIDIAN's revolver, the one card then lifted toward
-- grey so its dark outline read: "they can all have the gray background, not the black one... I
-- think it's actually quite nice"): every card's face and the item view's photograph are that grey,
-- a little lighter at the top. The colour keeps to the band and a faint rim of light at the foot.
-- (the item view's keeps a trace of the old sepia)
local PHOTO_TOP = Color3.fromHex("#5F5C5E")
local PHOTO_LOW = Color3.fromHex("#333132")
local CARD_TOP = Color3.fromHex("#555961")
local CARD_LOW = Color3.fromHex("#292B2F")
-- the doubloon packs' photographs: the same dark, warmed toward gold
local PACK_TOP = Color3.fromHex("#4A3820")
local PACK_LOW = Color3.fromHex("#1F170D")

export type Tab = {
	name: string,
	colour: Color3, -- its tab's colour
	draw: (Frame) -> (), -- its thing, popping up out of the tab
}

export type Spec = {
	title: string,
	tabs: { Tab },
	column: boolean, -- tabs down the left (else in a row across the top)
	purse: boolean, -- your doubloons top right
	plus: (() -> ())?, -- the purse's +
	wearing: boolean, -- the WEARING column down the right
	w: number,
	h: number,
	right: boolean, -- on the right half of the screen (you stand on the left), else centred
	pick: (string) -> (),
	close: () -> (),
}

export type Locker = {
	holder: Frame,
	panel: Frame,
	mark: (string) -> (),
	grid: ScrollingFrame, -- the listings' page (place them with Locker.card/pack, in px)
	width: number, -- the page's width for listings, px
	height: number, -- the page's height in view, px
	foot: TextLabel,
	purse: TextLabel?,
	wearing: Frame?,
	view: Frame, -- the item view's layer (over the window)
}

export type Rect = { x: number, y: number, w: number, h: number }

-- a picked item's look in the item view: the item (or `draw` for something else), its kicker (on
-- the slip's tab, in `colour`), its name and a line under it
export type Shown = {
	kind: string?,
	item: any?,
	draw: ((Frame) -> ())?,
	kicker: string,
	colour: Color3,
	name: string,
	line: string?,
}

Locker.GAP = GAP
-- A GRID CARD'S WIDTH TO AIM FOR (2026-12-17; were 116): the pictures are 3D drawn at the card's
-- few pixels, and a small one came out soft (the user: "the images are still so low quality");
-- bigger cards, fewer to a row
Locker.CARD = 170

-- THE TABS' COLOURS: MM2's red, orange, yellow, green, blue, purple tabs, in printer's inks (they
-- sit on cream paper; MM2's neon would shout over everything)
Locker.TAB_COLOUR = {
	TODAY = Color3.fromHex("#3C8A4C"),
	HATS = Color3.fromHex("#B3242F"),
	KNIVES = Color3.fromHex("#2F6DB0"),
	REVOLVERS = Color3.fromHex("#C8691E"),
	DOUBLOONS = Color3.fromHex("#C99A22"),
} :: { [string]: Color3 }

local function deep(c: Color3, f: number): Color3
	return c:Lerp(BLACK, f)
end

local function lit(c: Color3, f: number): Color3
	return c:Lerp(WHITE, f)
end

local function edged(o: GuiObject, thickness: number)
	make("UIStroke", {
		Color = INK,
		Thickness = thickness,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, o)
end

-- 4000 -> "4,000"
local function commas(n: number): string
	local s = tostring(math.floor(n))
	local out = string.reverse((string.gsub(string.reverse(s), "(%d%d%d)", "%1,")))
	return (string.gsub(out, "^,", ""))
end
Locker.commas = commas

-- chunky words: bold condensed capitals, white with an ink outline (MM2's)
local function chunky(parent: Instance, props: { [string]: any }): TextLabel
	local l = make("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = Paper.LABEL,
		TextColor3 = WHITE,
		TextSize = 19,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, parent)
	for k, v in props do
		(l :: any)[k] = v
	end
	make("UIStroke", { Color = INK, Thickness = 2 }, l)
	return l
end
Locker.chunky = chunky

-- typed words (the slip's typewriter)
local function typed(parent: Instance, props: { [string]: any }): TextLabel
	local l = make("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = Paper.TYPE,
		TextColor3 = Paper.FADED,
		TextSize = 17,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, parent)
	for k, v in props do
		(l :: any)[k] = v
	end
	return l
end

-- grows a little under the pointer (unless `held` says it's held up already)
local function hover(b: GuiButton, lift: UIScale, held: (() -> boolean)?, by: number?)
	local function to(s: number)
		TweenService:Create(lift, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = s }):Play()
	end
	b.MouseEnter:Connect(function()
		if not (held and held()) then
			to(by or 1.04)
		end
	end)
	b.MouseLeave:Connect(function()
		if not (held and held()) then
			to(1)
		end
	end)
end

-- RANSOM WORDS (Night/paper) in `row`, centred (or `left`), shrunk to fit its width when too wide
local function ransom(row: Frame, height: number, text: string, left: boolean?)
	local r = Paper.ransom(row, height, {
		AnchorPoint = if left then Vector2.new(0, 0.5) else Vector2.new(0.5, 0.5),
		Position = if left then UDim2.fromScale(0, 0.5) else UDim2.fromScale(0.5, 0.5),
	})
	local shrink = make("UIScale", {}, r.frame)
	local function fit()
		-- (a little short of the row's edge: the last scrap sat flush on it)
		local room = row.AbsoluteSize.X * 0.94
		local wide = r.frame.AbsoluteSize.X / math.max(shrink.Scale, 0.01)
		if room > 0 and wide > 0 then
			-- (only a real change: pixel rounding nudged it each pass, and setting it resized
			-- the words, which fitted it again, round and round: "Maximum event re-entrancy
			-- depth", 2026-12-10)
			local want = math.min(1, room / wide)
			if math.abs(want - shrink.Scale) > 0.005 then
				shrink.Scale = want
			end
		end
	end
	r.set(text, "bright")
	r.frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		task.defer(fit)
	end)
	row:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	task.defer(fit)
	return r
end

-- a button in `parent` at `r`, with a hard shadow and a lift for the pointer. Returns the button,
-- its face (a dark photograph, or `top`..`low`) and its lift.
local function photo(
	parent: Instance,
	props: { [string]: any },
	top: Color3,
	low: Color3,
	radius: number
): (TextButton, Frame, UIScale, UIStroke)
	local b = make("TextButton", {
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
	}, parent)
	for k, v in props do
		(b :: any)[k] = v
	end
	local lift = make("UIScale", {}, b)
	local shadow = make("Frame", {
		Name = "Shadow",
		Position = UDim2.fromOffset(0, 5),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = BLACK,
		BackgroundTransparency = 0.6,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, b)
	G.corner(shadow, radius)
	local face = make("Frame", {
		Name = "Face",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, b)
	G.corner(face, radius)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(top, low) }, face)
	local edge = make("UIStroke", {
		Color = INK,
		Thickness = 2.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, face)
	return b, face, lift, edge
end

-- a coloured chip with chunky words (OWNED, ON, a ribbon, a rarity)
local function chip(
	parent: Instance,
	props: { [string]: any },
	colour: Color3,
	text: string,
	size: number?
)
	local h = (size or 14) + 10
	local c = make("Frame", {
		Name = "Chip",
		Size = UDim2.fromOffset(0, h),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = colour,
		BorderSizePixel = 0,
		ZIndex = 8,
	}, parent)
	for k, v in props do
		(c :: any)[k] = v
	end
	G.corner(c, 4)
	edged(c, 2)
	make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, c)
	chunky(c, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, h),
		TextSize = size or 14,
		Text = text,
	})
	return c
end

-- A HEAP OF DOUBLOONS (config/ItemIcons.Piles: "Handful", or a pack's id): its render, fitted to
-- the frame (the drawn coin stacks it replaced were deleted 2026-12-19)
function Locker.pile(name: string): (Frame) -> ()
	local at = ItemIcons.Piles[name] or ItemIcons.Piles.Pouch
	return function(f: Frame)
		make("ImageLabel", {
			Name = "Pile",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Image = "rbxassetid://" .. ItemIcons.PilesSheet,
			ImageRectOffset = at,
			ImageRectSize = ItemIcons.PILE,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 4,
		}, f)
	end
end

-- A TAB: its colour lit from above, its thing popping up out of its top, its name in chunky white
type TabUi = { b: TextButton, edge: UIStroke, lift: UIScale, wash: Frame, face: Frame }
local function tab(
	parent: Instance,
	order: number,
	t: Tab,
	w: number,
	h: number,
	pick: (string) -> (),
	isOpen: (string) -> boolean
): TabUi
	local b, face, lift, edge = photo(parent, {
		Name = t.name,
		LayoutOrder = order,
		Size = UDim2.fromOffset(w, h),
	}, lit(t.colour, 0.18), deep(t.colour, 0.2), 8)
	Paper.gloss(face, 6, 0.7)
	-- its thing, rising out over the top edge (MM2's knife over its tab)
	local art = make("Frame", {
		Name = "Art",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(math.min(w - 8, h + 10), h + 6),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, face)
	t.draw(art)
	chunky(face, {
		Name = "Name",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -3),
		Size = UDim2.new(1, -6, 0, 24),
		TextSize = 20,
		Text = t.name,
		ZIndex = 4,
	})
	-- (a closed tab washed out with paper, its thing too: so the open one is plain to see)
	local wash = make("Frame", {
		Name = "Wash",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, -2, 1, 2),
		Size = UDim2.new(1, 4, 1, h * 0.5),
		BackgroundColor3 = Paper.PAPER,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 9,
	}, face)
	b.Activated:Connect(function()
		pick(t.name)
	end)
	hover(b, lift, function()
		return isOpen(t.name)
	end, 1.05)
	return { b = b, edge = edge, lift = lift, wash = wash, face = face }
end
Locker.tab = tab
Locker.chip = chip

-- a tab open (stood up, ringed, in full colour) or shut (washed out with paper)
function Locker.markTab(it: TabUi, on: boolean)
	it.edge.Thickness = if on then 3.5 else 2.5
	it.wash.BackgroundTransparency = if on then 1 else 0.45
	it.lift.Scale = if on then 1.06 else 1
	-- (its icon stays popped while open: SideMenu/icons)
	it.b:SetAttribute("Open", on)
	-- (the open one over its neighbours)
	it.b.ZIndex = if on then 3 else 1
end

-- THE WINDOW in `gui`
function Locker.build(gui: ScreenGui, spec: Spec): Locker
	local phone = S.phone()
	local W, H = spec.w, G.tall(spec.h)
	local holder, panel = Paper.window(gui, {
		Name = "Window",
		AnchorPoint = if spec.right then Vector2.new(1, 0.5) else Vector2.new(0.5, 0.5),
		Position = if spec.right then UDim2.new(1, -28, 0.53, 0) else UDim2.fromScale(0.5, 0.54),
		Size = UDim2.fromOffset(W, H),
	}, W)
	if spec.right and not phone then
		-- (you stand on the left half of the screen: the window keeps to the right half)
		G.fit(holder, W * 2 + 80, H + 100)
	else
		G.fit(holder, W + 40, H + 100)
	end

	-- THE HEADER: its name in ransom letters across the top edge, the X, your doubloons
	local title = make("Frame", {
		Name = "Title",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.new(1, -2 * (if spec.purse then 260 else 76), 0, 66),
		BackgroundTransparency = 1,
		ZIndex = 6,
	}, panel)
	ransom(title, 66, string.upper(spec.title))
	Paper.close(panel, { ZIndex = 7 }, spec.close)
	local count: TextLabel? = nil
	if spec.purse then
		local _, n = Paper.purse(panel, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -PAD, 0, 17),
			Size = UDim2.fromOffset(220, 46),
			ZIndex = 7,
		}, spec.plus)
		count = n
	end

	-- THE TABS
	local tabs: { [string]: TabUi } = {}
	local open: string? = nil
	local function isOpen(name: string): boolean
		return open == name
	end
	local pageX, pageY, pageR = PAD, 84, PAD
	if spec.column then
		-- down the left
		local TW, TH = 108, 74
		local col = make("Frame", {
			Name = "Kinds",
			Position = UDim2.fromOffset(PAD, 112),
			Size = UDim2.fromOffset(TW, H - 112 - FOOT),
			BackgroundTransparency = 1,
			ZIndex = 2,
		}, panel)
		make("UIListLayout", {
			Padding = UDim.new(0, 34),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, col)
		for k, t in spec.tabs do
			tabs[t.name] = tab(col, k, t, TW, TH, spec.pick, isOpen)
		end
		pageX = PAD + TW + 16
	else
		-- in a row across the top
		local n = #spec.tabs
		local gap = 12
		local TW = math.floor((W - PAD * 2 - gap * (n - 1)) / n)
		local TH = if phone then 54 else 64
		local TY = if phone then 106 else 100
		local row = make("Frame", {
			Name = "Kinds",
			Position = UDim2.fromOffset(PAD, TY),
			Size = UDim2.new(1, -PAD * 2, 0, TH),
			BackgroundTransparency = 1,
			ZIndex = 2,
		}, panel)
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, gap),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, row)
		for k, t in spec.tabs do
			tabs[t.name] = tab(row, k, t, TW, TH, spec.pick, isOpen)
		end
		pageY = TY + TH + (if phone then 10 else 16)
	end
	local function mark(name: string)
		open = name
		for n, it in tabs do
			Locker.markTab(it, n == name)
		end
	end

	-- WEARING, down the right
	local wearing: Frame? = nil
	if spec.wearing then
		local WW = 140
		pageR = PAD + WW + 14
		local col = make("Frame", {
			Name = "Wearing",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -PAD, 0, pageY),
			Size = UDim2.fromOffset(WW, H - pageY - FOOT),
			BackgroundColor3 = Color3.fromHex("#DCCBA6"),
			BorderSizePixel = 0,
			ZIndex = 2,
		}, panel)
		G.corner(col, 5)
		make("UIStroke", { Color = INK, Thickness = 1.5, Transparency = 0.5 }, col)
		make("UIPadding", {
			PaddingTop = UDim.new(0, 8),
			PaddingLeft = UDim.new(0, 9),
			PaddingRight = UDim.new(0, 9),
		}, col)
		make("UIListLayout", {
			Padding = UDim.new(0, 12),
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, col)
		local head = make("Frame", {
			Name = "Head",
			LayoutOrder = 0,
			Size = UDim2.new(1, 0, 0, 28),
			BackgroundTransparency = 1,
		}, col)
		-- (21 tall: EQUIPPED fits the column as it is, no shrinking to fit)
		ransom(head, 21, "EQUIPPED")
		wearing = col
	end

	-- THE PAGE OF LISTINGS (placed in px by Locker.card/pack/bento/rows)
	local grid = make("ScrollingFrame", {
		Name = "Items",
		Position = UDim2.fromOffset(pageX - 6, pageY - 6),
		Size = UDim2.new(1, -pageX - pageR + 6, 1, -pageY - FOOT + 6),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 10,
		ScrollBarImageColor3 = INK,
		ScrollBarImageTransparency = 0,
		VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		CanvasSize = UDim2.new(),
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 2,
	}, panel)
	-- (room round the listings for their shadows, and to grow under the pointer)
	make("UIPadding", {
		PaddingTop = UDim.new(0, 8),
		PaddingLeft = UDim.new(0, 6),
	}, grid)
	local width = W - pageX - pageR - 20

	-- THERE'S MORE BELOW (the user, 2026-12-08: "the slider though on the shop, like sometimes you
	-- can't tell it slides down. So it should be intuitive"): the scroll bar runs in a groove the
	-- page's height, the page's foot fades into the paper, and an ink tag, SCROLL FOR MORE with a
	-- bobbing arrow, sits on the fade till you reach the bottom.
	local groove = make("Frame", {
		Name = "Groove",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -pageR + 4, 0, pageY - 2),
		Size = UDim2.new(0, 10, 1, -pageY - FOOT + 2),
		BackgroundColor3 = INK,
		BackgroundTransparency = 0.85,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 1,
	}, panel)
	G.corner(groove, 5)
	local fade = make("Frame", {
		Name = "Fade",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, pageX - 6, 1, -FOOT),
		Size = UDim2.new(1, -pageX - pageR - 8, 0, 70),
		BackgroundColor3 = Paper.PAPER_LOW,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 4,
	}, panel)
	make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0) }, fade)
	local more = make("Frame", {
		Name = "More",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -6),
		Size = UDim2.fromOffset(196, 32),
		BackgroundColor3 = INK,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, fade)
	G.corner(more, 16)
	make("TextLabel", {
		Position = UDim2.fromOffset(16, 0),
		Size = UDim2.new(1, -46, 1, 0),
		BackgroundTransparency = 1,
		FontFace = Paper.LABEL,
		TextSize = 17,
		TextColor3 = Paper.PAPER,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "SCROLL FOR MORE",
		ZIndex = 6,
	}, more)
	-- the arrow: two bars in a V (squares turned: no words on them, nothing to blur)
	local arrow = make("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, -2),
		Size = UDim2.fromOffset(18, 12),
		BackgroundTransparency = 1,
		ZIndex = 6,
	}, more)
	for _, side in { -1, 1 } do
		make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, side * 4, 0.5, 0),
			Size = UDim2.fromOffset(12, 3),
			Rotation = side * -40,
			BackgroundColor3 = Paper.PAPER,
			BorderSizePixel = 0,
			ZIndex = 6,
		}, arrow)
	end
	local function moreBelow()
		local view = grid.AbsoluteWindowSize.Y
		local full = grid.AbsoluteCanvasSize.Y
		local long = full > view + 12
		groove.Visible = long
		fade.Visible = long and grid.CanvasPosition.Y < full - view - 12
	end
	grid:GetPropertyChangedSignal("CanvasPosition"):Connect(moreBelow)
	grid:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(moreBelow)
	grid:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(moreBelow)
	task.spawn(function()
		local t = 0
		while panel.Parent do
			t += task.wait()
			if fade.Visible then
				arrow.Position = UDim2.new(1, -14, 0.5, -2 + math.sin(t * 5) * 3)
			end
		end
	end)

	-- the typed line along the foot
	local foot = typed(panel, {
		Name = "Foot",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, PAD + 4, 1, -10),
		Size = UDim2.new(1, -PAD * 2, 0, 22),
		Text = "",
		ZIndex = 2,
	})

	-- the item view's layer: over everything, a dim to press away
	local view = make("TextButton", {
		Name = "View",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = BLACK,
		BackgroundTransparency = DIM,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		ZIndex = 20,
	}, panel)

	return {
		holder = holder,
		panel = panel,
		mark = mark,
		grid = grid,
		width = width,
		height = H - pageY - FOOT,
		foot = foot,
		purse = count,
		wearing = wearing,
		view = view,
	}
end

-- empty the page and the wearing column (the item view stays: Locker.shut shuts it)
function Locker.clear(l: Locker)
	for _, c in l.grid:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	l.grid.CanvasSize = UDim2.new()
	if l.wearing then
		for _, c in l.wearing:GetChildren() do
			if c:IsA("GuiObject") and c.LayoutOrder > 0 then
				c:Destroy()
			end
		end
	end
end

-- the page is `height` px tall (its listings placed): its scroll
function Locker.finish(l: Locker, height: number)
	l.grid.CanvasSize = UDim2.fromOffset(0, height + 16)
end

-- the colour of `item`'s rarity, and its word
function Locker.rarity(item: any): (Color3, string)
	local r = Cosmetics.Rarities[item.rarity or "Common"]
	return Color3.fromHex(r.colour), r.label
end

-- the word for a kind on a listing (MM2's "Mystery Box", "Effect")
Locker.KIND_WORD = { Hats = "HAT", Knife = "KNIFE", Revolver = "REVOLVER" } :: { [string]: string }

------------------------------------------------------------------------------ laying out a page

-- A SECTION'S HEADING at `y`, in ransom letters on the left, a ruled line after it. Returns the y
-- under it.
-- `plain`: in plain ink letters instead (the inventory's: the user, 2026-12-17, "It's very hard to
-- read, especially the colors you've picked. Kind of simplify it")
function Locker.heading(l: Locker, y: number, text: string, plain: boolean?): number
	local row = make("Frame", {
		Name = "Heading",
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.fromOffset(l.width, 34),
		BackgroundTransparency = 1,
	}, l.grid)
	local r = if plain
		then {
			frame = make("TextLabel", {
				Name = "Words",
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 34),
				BackgroundTransparency = 1,
				FontFace = Paper.LABEL,
				TextSize = 30,
				TextColor3 = INK,
				TextXAlignment = Enum.TextXAlignment.Left,
				Text = text,
			}, row),
		}
		else ransom(row, 32, text, true)
	local rule = make("Frame", {
		Name = "Rule",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 2),
		Size = UDim2.new(1, -20, 0, 2),
		BackgroundColor3 = INK,
		BackgroundTransparency = 0.6,
		BorderSizePixel = 0,
	}, row)
	-- (the rule starts where the letters end)
	local function place()
		local w = r.frame.AbsoluteSize.X / math.max(row.AbsoluteSize.X, 1) * l.width
		rule.Size = UDim2.fromOffset(math.max(0, l.width - w - 14), 2)
	end
	r.frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	task.defer(place)
	return y + 34 + 10
end

-- the cell size for `cols` columns across the page
function Locker.cell(l: Locker, cols: number): number
	return math.floor((l.width - GAP * (cols - 1)) / cols)
end

-- AN EVEN GRID (the inventory, MM2's): `n` square listings from `y`, as many across as fit at about
-- `want` px. `place(k, rect)` draws each. Returns the y under it.
function Locker.rows(
	l: Locker,
	y: number,
	n: number,
	want: number,
	place: (number, Rect) -> ()
): number
	if n == 0 then
		return y
	end
	local cols = math.max(1, math.floor((l.width + GAP) / (want + GAP)))
	local s = Locker.cell(l, cols)
	for k = 1, n do
		local c, r = (k - 1) % cols, (k - 1) // cols
		place(k, { x = c * (s + GAP), y = y + r * (s + GAP), w = s, h = s })
	end
	return y + math.ceil(n / cols) * (s + GAP)
end

-- A SHOP PAGE'S LAYOUT (MM2's shop front, Fortnite's, Rivals': the best thing big, the rest
-- stacked beside it, never one straight row): `n` listings from `y`, the first the biggest.
--   1: one wide listing across the page;
--   2: two big ones side by side;
--   5 (the shop's hourly stock since 2026-12-18): the first big on the left, stretched across
--       whatever the other four leave, those four two by two on the right: one even block;
--   3+: the first two cells wide and two tall on the left, the rest filling the cells beside it,
--       then rows under it.
-- `place(k, rect)` draws each. Returns the y under it.
function Locker.bento(l: Locker, y: number, n: number, place: (number, Rect) -> ()): number
	if n == 0 then
		return y
	end
	local W = l.width
	-- (one or two fill the page's height: no bare paper under them)
	local tall = math.max(250, l.height - y - 24)
	if n == 1 then
		place(1, { x = 0, y = y, w = W, h = tall })
		return y + tall + GAP
	end
	if n == 2 then
		local w = math.floor((W - GAP) / 2)
		place(1, { x = 0, y = y, w = w, h = tall })
		place(2, { x = w + GAP, y = y, w = w, h = tall })
		return y + tall + GAP
	end
	local cols = math.max(3, math.floor((W + GAP) / (140 + GAP)))
	local s = Locker.cell(l, cols)
	local big = s * 2 + GAP
	if n == 5 then
		-- (three beside it and one alone under them left a hole: four make a square)
		local left = W - big - GAP
		place(1, { x = 0, y = y, w = left, h = big })
		for k = 2, 5 do
			local c, r = (k - 2) % 2, (k - 2) // 2
			place(k, { x = left + GAP + c * (s + GAP), y = y + r * (s + GAP), w = s, h = s })
		end
		return y + big + GAP
	end
	place(1, { x = 0, y = y, w = big, h = big })
	-- the cells beside the big one, then full rows
	local k = 2
	local row = 0
	while k <= n do
		local from = if row < 2 then 2 else 0
		for c = from, cols - 1 do
			if k > n then
				break
			end
			place(k, { x = c * (s + GAP), y = y + row * (s + GAP), w = s, h = s })
			k += 1
		end
		row += 1
	end
	return y + math.max(2, row) * (s + GAP)
end

------------------------------------------------------------------------------ a listing

export type Card = {
	kind: string?,
	item: any?,
	draw: ((Frame) -> ())?,
	name: string,
	colour: Color3, -- its rarity's (its band)
	word: string?, -- its kind, small, on the left (HAT, KNIFE)
	price: number?, -- with a doubloon, over the band's right end
	canes: boolean?, -- its price is in the event's candy canes
	priceText: string?, -- or words there instead
	tag: string?, -- a chip top left (OWNED, ON)
	ribbon: string?, -- a chip top left on a big one (its rarity), in `colour`
	dim: boolean?, -- washed out (OWNED in the shop)
	locked: boolean?, -- not yours: a dark shape of it, nothing more (the inventory's IN THE SHOP NOW)
	still: boolean?, -- not to press: no lift under the pointer
	tagInk: Color3?, -- the tag's colour, if not the one its word gives it
	tagBig: boolean?, -- the tag in big words (the inventory's EQUIPPED)
	stamp: string?, -- a rubber stamp across the middle (the shop's NO STOCK, OWNED, REWARD)
	stampInk: Color3?, -- its colour (red if not given)
	faded: boolean?, -- the picture greyed and dimmed (not to be had right now)
	ring: Color3?, -- an outline in this colour, beating (the shop's IN STOCK: buy it now)
}

-- A LISTING at `r` on the page: a dark photograph of the thing, its name on a band of its rarity's
-- colour, its price over the band's right end, its kind on the left. Bigger listings, bigger words.
function Locker.card(l: Locker, r: Rect, c: Card): TextButton
	local big = r.h >= 200
	local NAME_H = if big then 42 else 32
	local b, face, lift = photo(l.grid, {
		Name = c.name,
		Position = UDim2.fromOffset(r.x, r.y),
		Size = UDim2.fromOffset(r.w, r.h),
	}, CARD_TOP, CARD_LOW, 4)
	-- LIT FROM BELOW IN ITS RARITY'S COLOUR (2026-12-16; the user: "the background for each should
	-- be maybe a different color or the same... I'll let you decide"): one dark display case for
	-- everything, so the cards still read as a set, with a glow of the band's colour rising behind
	-- the thing. It says how rare it is at a glance and gives a dark weapon something to stand on.
	local glow = make("Frame", {
		Name = "Glow",
		Size = UDim2.new(1, 0, 1, -NAME_H),
		BackgroundColor3 = c.colour,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, face)
	G.corner(glow, 4)
	make("UIGradient", {
		Rotation = -90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.78),
			NumberSequenceKeypoint.new(0.3, 0.97),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, glow)
	-- the thing, on the case
	local inner = make("Frame", {
		Name = "Item",
		Position = UDim2.fromOffset(6, if big then 10 else 6),
		Size = UDim2.new(1, -12, 1, -NAME_H - (if big then 18 else 12)),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, face)
	-- ITS PICTURE (2026-12-18, the user: "we stopped using the 3D models... I think that might be
	-- contributing to the low FPS... when I move and they flicker"): a still photograph of it
	-- (Wardrobe/picture), not the thing live in the world behind a hole in the page (2026-12-17 to 18)
	if c.draw then
		c.draw(inner)
	elseif c.kind and c.item then
		picture(inner, c.kind, c.item)
	end
	-- the band of its rarity's colour along the foot, an ink line over it
	local band = make("Frame", {
		Name = "Band",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, NAME_H),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, face)
	G.corner(band, 4)
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(lit(c.colour, 0.12), deep(c.colour, 0.12)),
	}, band)
	-- (square at its top: only its foot follows the photograph's round corners)
	make("Frame", {
		Name = "Square",
		Size = UDim2.fromScale(1, 0.5),
		BackgroundColor3 = lit(c.colour, 0.1),
		BorderSizePixel = 0,
		ZIndex = 1,
	}, band)
	make("Frame", {
		Name = "Line",
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = INK,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, band)
	chunky(band, {
		Name = "Name",
		Position = UDim2.fromOffset(6, 1),
		Size = UDim2.new(1, -12, 1, 0),
		TextSize = if big then 28 else 20,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = string.upper(c.name),
		ZIndex = 4,
	})
	-- its price, over the band's right end
	if c.price or c.priceText then
		local row = make("Frame", {
			Name = "Price",
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -7, 1, -NAME_H - 3),
			Size = UDim2.fromOffset(0, if big then 34 else 26),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			ZIndex = 5,
		}, face)
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 4),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, row)
		chunky(row, {
			LayoutOrder = 1,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromScale(0, 1),
			TextSize = if big then 30 else 21,
			Text = c.priceText or commas(c.price or 0),
		})
		if c.price then
			local money = if c.canes then Cane.icon else G.coin
			money(row, {
				LayoutOrder = 2,
				Size = UDim2.fromOffset(if big then 32 else 24, if big then 32 else 24),
			})
		end
	end
	-- its kind, small, on the left
	if c.word then
		make("TextLabel", {
			Name = "Word",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 8, 1, -NAME_H - 4),
			Size = UDim2.fromOffset(100, if big then 24 else 18),
			BackgroundTransparency = 1,
			FontFace = Paper.LABEL,
			TextSize = if big then 19 else 14,
			TextColor3 = Color3.fromHex("#A89C8C"),
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = c.word,
			ZIndex = 5,
		}, face)
	end
	-- a chip top left
	if c.tag then
		chip(
			face,
			{ Position = UDim2.fromOffset(7, 7) },
			if c.tagInk
				then c.tagInk
				elseif
					c.tag == "EQUIPPED"
					or c.tag == "TODAY"
					or c.tag == "IN STOCK"
				then Paper.GREEN
				elseif c.tag == "THIS HOUR" then Paper.BLOOD
				else INK,
			c.tag,
			if c.tagBig then (if big then 22 else 18) else nil
		)
	elseif c.ribbon and big then
		chip(face, { Position = UDim2.fromOffset(9, 9) }, c.colour, c.ribbon, 17)
	end
	-- LOCKED: the thing itself under a grey tint, the way a game shows what you haven't got (the
	-- user, 2026-12-17: "like in games when something is locked... you can see it behind there";
	-- of a black shape, "I actually can't tell what's there"; of a grey statue, "show the actual
	-- one, just not with its exact color, grayish, like it has a gray tint on top of it"); no glow
	-- (its rarity stays a surprise till it's opened); the caller greys its band
	if c.locked then
		glow.Visible = false
		-- (a translucent grey sheet over the picture's part of the card: under it the thing keeps
		-- its shape and its shading, its colours washed toward grey)
		local sheet = make("Frame", {
			Name = "Locked",
			Size = UDim2.new(1, 0, 1, -NAME_H),
			BackgroundColor3 = Color3.fromHex("#9A9690"),
			BackgroundTransparency = 0.5,
			BorderSizePixel = 0,
			ZIndex = 3,
		}, face)
		G.corner(sheet, 4)
	end
	-- (the shop's ALL page, Grow a Garden's seed shop: everything shown, only what's in stock to buy)
	if c.faded then
		-- (no grey over the card: the user, 2026-12-17, "why are the backgrounds different colors?";
		-- every card the one dark, its stamp, NO STOCK or OWNED, says it can't be bought)
		local shot = inner:FindFirstChild("Picture") :: ImageLabel?
		if shot then
			-- (a light grey over it, not a dark one: a pale revolver vanished into the card)
			shot.ImageColor3 = Color3.fromHex("#BDBBB8")
			shot.ImageTransparency = 0.12
			-- (its shine, sparkle or spin still plays, Wardrobe/effects: the user, 2026-12-19, "I
			-- should still see [the effects] even in the smaller one... that's what's going to guide
			-- me to the intrigue to click it")
		end
		glow.BackgroundTransparency = 0.6
	end
	if c.stamp then
		Paper.stamp(face, c.stamp, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, -NAME_H / 2),
			Size = UDim2.fromOffset(0, if big then 40 else 30),
			Rotation = -9,
			ZIndex = 9,
		}, c.stampInk)
	end
	if c.ring then
		local edge = face:FindFirstChildOfClass("UIStroke")
		if edge then
			edge.Color = c.ring
			edge.Thickness = 3.5
			TweenService:Create(
				edge,
				TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Thickness = 5.5 }
			):Play()
		end
	end
	if c.dim then
		make("Frame", {
			Name = "Dim",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Paper.PAPER,
			BackgroundTransparency = 0.5,
			BorderSizePixel = 0,
			ZIndex = 7,
		}, face)
	end
	if not c.still then
		hover(b, lift)
	end
	return b
end

export type Pack = {
	name: string,
	doubloons: number,
	price: string,
	ready: boolean,
	ribbon: string?,
	pile: string, -- its heap's picture (config/ItemIcons.Piles)
}

-- A DOUBLOON PACK at `r`: a photograph warmed toward gold, its heap of coins, its name, how many,
-- its price on a button (green, or ink while it's SOON), a ribbon on its corner (MOST POPULAR).
-- `banner`: the big one (MM2's shop-front banner): its name in ransom letters.
function Locker.pack(l: Locker, r: Rect, p: Pack, banner: boolean?): TextButton
	local b, face, lift = photo(l.grid, {
		Name = p.name,
		Position = UDim2.fromOffset(r.x, r.y),
		Size = UDim2.fromOffset(r.w, r.h),
	}, PACK_TOP, PACK_LOW, 4)
	local tall = r.h
	-- the heap, on the left
	local short = not banner and tall < 120 -- a row with its button beside its words, not under them
	local heapW = if banner
		then math.floor(r.w * 0.5)
		else math.min(math.floor(r.w * 0.42), if short then tall else tall + 20)
	-- (THE BANNER top to bottom since 2026-12-19: its name, its heap big across it, how many in big
	-- gold numbers, its button; beside the heap the number had no room once it was big)
	local BANNER_PRICE_H, BANNER_AMOUNT_H = 64, 56
	local art = make("Frame", {
		Name = "Art",
		Position = UDim2.fromOffset(8, if banner then 106 else 10),
		Size = if banner
			then UDim2.new(1, -16, 1, -(106 + 10 + BANNER_PRICE_H + 12 + BANNER_AMOUNT_H + 8))
			else UDim2.new(0, heapW, 1, -18),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, face)
	Locker.pile(p.pile)(art)
	-- the words, on the right
	local words = make("Frame", {
		Name = "Words",
		Position = UDim2.fromOffset(if banner then 0 else heapW + 14, 0),
		Size = if banner then UDim2.fromScale(1, 1) else UDim2.new(1, -heapW - 24, 1, 0),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, face)
	-- (the NAME small and HOW MANY big since 2026-12-19, the user: "the amount of doubloons you get
	-- here, they are so small, it looks and feels scammy. Like you don't want people to actually
	-- see what they're going to get")
	local nameH = if banner then 58 elseif short then 18 else 24
	local nameRow = make("Frame", {
		Name = "Name",
		Position = UDim2.fromOffset(0, if banner then 44 else 8),
		Size = UDim2.new(1, 0, 0, nameH),
		BackgroundTransparency = 1,
	}, words)
	if banner then
		ransom(nameRow, nameH, p.name)
	else
		chunky(nameRow, {
			Size = UDim2.fromScale(1, 1),
			TextSize = nameH,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = p.name,
		})
	end
	-- how many
	local amount = make("Frame", {
		Name = "Amount",
		AnchorPoint = if banner then Vector2.new(0.5, 1) else Vector2.new(0, 0),
		Position = if banner
			then UDim2.new(0.5, 0, 1, -(10 + BANNER_PRICE_H + 12))
			else UDim2.fromOffset(0, 8 + nameH + 2),
		Size = UDim2.fromOffset(0, if banner then BANNER_AMOUNT_H elseif short then 36 else 40),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
	}, words)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 5),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, amount)
	G.coin(amount, {
		LayoutOrder = 1,
		Size = UDim2.fromOffset(
			if banner then 46 elseif short then 30 else 34,
			if banner then 46 elseif short then 30 else 34
		),
	})
	chunky(amount, {
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		TextSize = if banner then 54 elseif short then 34 else 38,
		TextColor3 = Color3.fromHex("#FFD66B"),
		Text = "+" .. commas(p.doubloons),
	})
	-- its price on a button, bottom right (MM2's View)
	-- (bigger since 2026-12-19, the user: "enlarge them a bit more so they press"; a press anywhere
	-- on the pack opens Roblox's prompt, controllers/Shop)
	local priceW = if banner then 210 elseif short then 106 else 150
	local priceH = if banner then BANNER_PRICE_H elseif short then 44 else 50
	local price = make("Frame", {
		Name = "Price",
		AnchorPoint = if banner then Vector2.new(0.5, 1) else Vector2.new(1, 1),
		Position = if banner then UDim2.new(0.5, 0, 1, -10) else UDim2.new(1, -10, 1, -10),
		Size = UDim2.fromOffset(priceW, priceH),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, face)
	G.corner(price, 6)
	make("UIGradient", {
		Rotation = 90,
		Color = if p.ready
			then ColorSequence.new(Paper.GREEN_HI, Paper.GREEN)
			else ColorSequence.new(Color3.fromHex("#3A322C"), INK),
	}, price)
	edged(price, 2.5)
	Paper.gloss(price, 4, 0.6)
	chunky(price, {
		Size = UDim2.fromScale(1, 1),
		TextSize = if banner then 34 elseif short then 24 else 26,
		Text = p.price,
		ZIndex = 5,
	})
	if p.ribbon then
		chip(
			face,
			{ Position = UDim2.fromOffset(9, 9) },
			Paper.BLOOD,
			p.ribbon,
			if banner then 18 else 14
		)
	end
	hover(b, lift, nil, if banner then 1.02 else 1.03)
	return b
end

-- THE SKULL CLUB'S CARD, first on the shop's TODAY page (config/Club; controllers/Shop): the pack
-- cards' dark wood, the month's heap on the left, SKULL CLUB in ransom letters, what it gives in the
-- packs' big gold, and its price on a green button on the right with EVERY MONTH under it (Roblox's
-- rules: say the price and how long); MEMBER on it once you are. Returns the card, to press.
-- (the 2x pass uses it too, 2026-12-21: its own `title`, `pile`, `note` under the price and
-- `have` once it's yours)
export type ClubCard = {
	price: string,
	member: boolean,
	perks: { string },
	title: string?,
	pile: string?,
	note: string?,
	have: string?,
}
function Locker.club(l: Locker, r: Rect, c: ClubCard): TextButton
	local b, face, lift = photo(l.grid, {
		Name = if c.title then "Offer" else "SkullClub",
		Position = UDim2.fromOffset(r.x, r.y),
		Size = UDim2.fromOffset(r.w, r.h),
	}, PACK_TOP, PACK_LOW, 4)
	local artW = math.floor(r.h * 1.2)
	local art = make("Frame", {
		Name = "Art",
		Position = UDim2.fromOffset(8, 10),
		Size = UDim2.new(0, artW, 1, -20),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, face)
	Locker.pile(c.pile or "Hoard")(art)
	local BUTTON_W = 200
	local words = make("Frame", {
		Name = "Words",
		Position = UDim2.fromOffset(artW + 16, 0),
		Size = UDim2.new(1, -(artW + 16) - BUTTON_W - 30, 1, 0),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, face)
	local nameRow = make("Frame", {
		Name = "Name",
		Position = UDim2.fromOffset(0, 12),
		Size = UDim2.new(1, 0, 0, 46),
		BackgroundTransparency = 1,
	}, words)
	ransom(nameRow, 46, c.title or "SKULL CLUB", true)
	local list = make("Frame", {
		Name = "Perks",
		Position = UDim2.fromOffset(0, 68),
		Size = UDim2.new(1, 0, 1, -76),
		BackgroundTransparency = 1,
	}, words)
	make("UIListLayout", {
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, list)
	for k, perk in c.perks do
		local t = chunky(list, {
			LayoutOrder = k,
			Size = UDim2.new(1, 0, 0, 28),
			TextScaled = true,
			TextColor3 = Color3.fromHex("#FFD66B"),
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = perk,
		})
		make("UITextSizeConstraint", { MaxTextSize = 24 }, t)
	end
	-- its price (a month) on a green button, or MEMBER
	local price = make("Frame", {
		Name = "Price",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -16, 0.5, -12),
		Size = UDim2.fromOffset(BUTTON_W, 64),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, face)
	G.corner(price, 6)
	make("UIGradient", {
		Rotation = 90,
		Color = if c.member
			then ColorSequence.new(Color3.fromHex("#3A322C"), INK)
			else ColorSequence.new(Paper.GREEN_HI, Paper.GREEN),
	}, price)
	edged(price, 2.5)
	Paper.gloss(price, 4, 0.6)
	chunky(price, {
		Size = UDim2.fromScale(1, 1),
		TextSize = 34,
		Text = if c.member then (c.have or "MEMBER") else c.price,
		ZIndex = 5,
	})
	chunky(face, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0.5, 26),
		Size = UDim2.fromOffset(BUTTON_W, 22),
		TextSize = 17,
		TextColor3 = Color3.fromHex("#E9DCC2"),
		Text = if c.member then "THANK YOU!" else (c.note or "EVERY MONTH. CANCEL ANY TIME."),
		ZIndex = 4,
	})
	hover(b, lift, nil, 1.015)
	return b
end

------------------------------------------------------------------------------ the inventory's column

-- A WORN THING in the WEARING column: a small photograph of it (or NONE), its name on its band,
-- its kind over it. Returns the listing, to press.
function Locker.worn(l: Locker, order: number, label: string, kind: string, item: any?): TextButton?
	local col = l.wearing
	if col == nil then
		return nil
	end
	local H = 96
	local colour = if item then (Locker.rarity(item)) else Color3.fromHex("#5A5148")
	local b, face, lift = photo(col, {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, H),
	}, PHOTO_TOP, PHOTO_LOW, 4)
	local NAME_H = 26
	if item then
		local inner = make("Frame", {
			Position = UDim2.fromOffset(4, 4),
			Size = UDim2.new(1, -8, 1, -NAME_H - 8),
			BackgroundTransparency = 1,
			ZIndex = 2,
		}, face)
		picture(inner, kind, item)
		hover(b, lift)
	end
	make("TextLabel", {
		Name = "Word",
		Position = UDim2.fromOffset(6, 3),
		Size = UDim2.fromOffset(100, 16),
		BackgroundTransparency = 1,
		FontFace = Paper.LABEL,
		TextSize = 13,
		TextColor3 = Color3.fromHex("#A89C8C"),
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = Locker.KIND_WORD[kind] or label,
		ZIndex = 4,
	}, face)
	local band = make("Frame", {
		Name = "Band",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, NAME_H),
		BackgroundColor3 = colour,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, face)
	G.corner(band, 4)
	make("Frame", {
		Size = UDim2.fromScale(1, 0.5),
		BackgroundColor3 = colour,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, band)
	make("Frame", {
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = INK,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, band)
	chunky(band, {
		Position = UDim2.fromOffset(4, 1),
		Size = UDim2.new(1, -8, 1, 0),
		TextSize = 16,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = if item then string.upper(item.name) else "NO " .. (Locker.KIND_WORD[kind] or label),
		ZIndex = 4,
	})
	return b
end

------------------------------------------------------------------------------ the item view

-- THE ITEM VIEW, over the window: a slip of its own (cream, a hard shadow, a torn foot), its kicker
-- on a tab of its colour along its top edge, its photograph, its name in ransom letters, a typed
-- line, its buttons. Returns the strip for its buttons (a 46 tall row; two buttons share it by
-- halves) and the slip (a second row of buttons goes 54 above the strip).
function Locker.open(l: Locker, s: Shown, shut: () -> ()): (Frame, Frame)
	for _, c in l.view:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	l.view.Visible = true
	-- WIDE, THE PICTURE BIG ON THE LEFT (2026-12-19, the user: "the whole point of clicking on them
	-- is to be able to see them larger. So make the image like larger. You can increase maybe the
	-- size of the pop-up as well. You can not focus on the text"): was a tall 420 x 546 slip with a
	-- 384 x 252 photograph (a square picture in it ~230 across) that stood out past the window's
	-- top; now nearly the window's size (up to 820 x 540), the photograph a square down its left
	-- side (up to 452 across, the picture in it twice the old one's), the name, a line and one big
	-- button down the right.
	local scale = 1
	local up: Instance? = l.view
	while up and up:IsA("GuiObject") do
		local u = up:FindFirstChildOfClass("UIScale")
		if u then
			scale *= u.Scale
		end
		up = up.Parent
	end
	local room = l.view.AbsoluteSize / math.max(scale, 0.01)
	local W = math.floor(math.min(820, (if room.X > 0 then room.X else 820) - 24))
	local H = math.floor(math.min(520, (if room.Y > 0 then room.Y else 520) - 40))
	-- (a little low of the middle: its kicker's tab on its top edge clears the window's title)
	local DY = 14
	-- (its shadow beside it, not in it: this window's gui draws children over their parent)
	-- ONLY WHERE IT PEEKS OUT (2026-12-17; the user: RUBY "bright on its card, dark when opened"):
	-- the shadow was one slip-sized panel, 7 right and 12 down, behind the slip. On paper that's
	-- hidden, but the live view's photograph is a hole through the slip, and the panel's 45% black
	-- lay across the item in it (measured: its red at 45% of the card's). Now two strips, the ones
	-- that show past the slip's right edge and foot, the same shadow drawn nowhere near the hole.
	for _, strip in
		{
			-- down the right edge
			{ UDim2.new(0.5, W / 2, 0.5, -H / 2 + 8.5 + DY), UDim2.fromOffset(7, H + 7) },
			-- along the foot
			{ UDim2.new(0.5, -W / 2 + 7, 0.5, H / 2 + DY), UDim2.fromOffset(W - 7, 15.5) },
		}
	do
		make("Frame", {
			Name = "Shadow",
			Position = strip[1],
			Size = strip[2],
			BackgroundColor3 = BLACK,
			BackgroundTransparency = 0.45,
			BorderSizePixel = 0,
			ZIndex = 1,
		}, l.view)
	end
	local slip = make("Frame", {
		Name = "Item",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, DY),
		Size = UDim2.fromOffset(W, H),
		BackgroundColor3 = Paper.WHITE,
		BorderSizePixel = 0,
		Active = true, -- (presses on it don't fall through to the dim)
		ZIndex = 2,
	}, l.view)
	Paper.torn(slip, Paper.WHITE, W)
	l.view.BackgroundTransparency = DIM
	-- its kicker on a tab of its colour along the top edge
	local t, words = Paper.tab(slip, s.kicker)
	t.Size = UDim2.fromOffset(0, 28)
	t.BackgroundColor3 = s.colour
	words.FontFace = Paper.LABEL
	words.TextSize = 18
	words.TextColor3 = WHITE
	make("UIStroke", { Color = INK, Thickness = 1.5 }, words)
	edged(t, 2)
	local x = Paper.close(slip, { ZIndex = 5 }, shut)
	-- the photograph
	-- (its top 14 lower since 2026-12-17, the user: the X "needs better placement", sat touching the
	-- photograph; the X stays where every window's is. Under the X's REAL size since 2026-12-19, the
	-- user again: "the X buttons on these pages needs to be adjusted": the X keeps its size on the
	-- screen however small the window is fitted, so on a small screen it grew into the photograph)
	local PHOTO_Y = math.max(62, math.ceil(x.Position.Y.Offset + x.Size.Y.Offset + 14))
	local CASE = math.min(H - PHOTO_Y - 26, math.floor(W * 0.56))
	local COL_X = 18 + CASE + 20 -- the right side's left edge
	local COL_W = W - COL_X - 22
	local case = make("Frame", {
		Name = "Photo",
		Position = UDim2.fromOffset(18, PHOTO_Y),
		Size = UDim2.fromOffset(CASE, CASE),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
	}, slip)
	G.corner(case, 4)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(PHOTO_TOP, PHOTO_LOW) }, case)
	edged(case, 2.5)
	-- (a strip of its colour along the photograph's foot: its rarity, as a listing's band)
	make("Frame", {
		Name = "Band",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 6),
		BackgroundColor3 = s.colour,
		BorderSizePixel = 0,
	}, case)
	local inner = make("Frame", {
		Name = "Item",
		Position = UDim2.fromOffset(10, 10),
		Size = UDim2.new(1, -20, 1, -24),
		BackgroundTransparency = 1,
	}, case)
	if s.draw then
		s.draw(inner)
	elseif s.kind and s.item then
		picture(inner, s.kind, s.item)
	end
	-- its name in the ransom letters
	local nameRow = make("Frame", {
		Name = "Name",
		Position = UDim2.fromOffset(COL_X, PHOTO_Y + 18),
		Size = UDim2.fromOffset(COL_W, 48),
		BackgroundTransparency = 1,
	}, slip)
	ransom(nameRow, 44, string.upper(s.name))
	if s.line then
		typed(slip, {
			Position = UDim2.fromOffset(COL_X + 4, PHOTO_Y + 80),
			Size = UDim2.fromOffset(COL_W - 8, 96),
			TextSize = 16,
			TextColor3 = Paper.FADED,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Top,
			Text = s.line,
		})
	end
	-- ONE BIG BUTTON at the foot of the right side (the user, 2026-12-19: "the buy button also...
	-- it's long and it doesn't focus on the buy for 1,400")
	local act = make("Frame", {
		Name = "Act",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromOffset(COL_X, PHOTO_Y + CASE),
		Size = UDim2.fromOffset(COL_W, 66),
		BackgroundTransparency = 1,
	}, slip)
	-- (its buttons get the ink edge everything else has)
	act.ChildAdded:Connect(function(c)
		if c:IsA("GuiButton") and c:FindFirstChildOfClass("UIStroke") == nil then
			edged(c, 2.5)
		end
	end)
	slip.ChildAdded:Connect(function(c)
		if
			c:IsA("GuiButton")
			and c.Name ~= "Close"
			and c:FindFirstChildOfClass("UIStroke") == nil
		then
			edged(c, 2.5)
		end
	end)
	return act, slip
end

-- shut the item view
-- AN ITEM VIEW FOR A WINDOW THAT ISN'T A LOCKER (2026-12-17; the user: the daily rewards' cards
-- "can't be opened"; the invite's prizes the same): the same layer over `panel` that a locker's
-- window has (Locker.build), a dim pressed to close. Returns what Locker.open takes, and its shut.
function Locker.viewer(panel: GuiObject): (Locker, () -> ())
	local view = make("TextButton", {
		Name = "View",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = BLACK,
		BackgroundTransparency = DIM,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		ZIndex = 20,
	}, panel)
	local l = ({ view = view } :: any) :: Locker
	local function shut()
		Locker.shut(l)
	end
	view.Activated:Connect(shut)
	return l, shut
end

function Locker.shut(l: Locker)
	l.view.Visible = false
	for _, c in l.view:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

-- a button's words with a doubloon after the number ("BUY" 300 coin); `words` before it
-- (`canes`: a candy cane instead)
function Locker.price(b: G.Button, words: string?, n: number, style: string, canes: boolean?)
	b.set("", style)
	local row = make("Frame", {
		Name = "Price",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, -1),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 34),
		BackgroundTransparency = 1,
		ZIndex = b.button.ZIndex,
	}, b.button)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, row)
	if words then
		G.label(row, {
			LayoutOrder = 1,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 34),
			FontFace = G.LABEL_BOLD,
			TextSize = 26,
			TextColor3 = b.button.TextColor3,
			Text = words,
			ZIndex = b.button.ZIndex,
		})
	end
	G.label(row, {
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 34),
		FontFace = G.LABEL_BOLD,
		TextSize = 30,
		TextColor3 = b.button.TextColor3,
		Text = commas(n),
		ZIndex = b.button.ZIndex,
	})
	local money = if canes then Cane.icon else G.coin
	money(row, { LayoutOrder = 3, Size = UDim2.fromOffset(34, 34), ZIndex = b.button.ZIndex })
end

-- nothing to show: a typed line on the page at `y`. Returns the y under it.
function Locker.empty(l: Locker, y: number, text: string): number
	typed(l.grid, {
		Position = UDim2.fromOffset(4, y + 6),
		Size = UDim2.fromOffset(l.width - 8, 50),
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = text,
	})
	return y + 60
end

return Locker
