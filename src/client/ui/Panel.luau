--!strict
-- ui/Panel: the shared pieces of the screens: a small centred cream card with a title and an
-- X (Panel.open: Unboxer, Odds), the big Jungle Juice menu (Panel.screen: Inventory, Gem Shop,
-- Babydex, Rebirth), labels, buttons. Colours from the Palette only. Every one hides the HUD
-- while it's up (ui/Menu).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Palette = require(ReplicatedStorage.Shared.config.Palette)
local Menu = require(script.Parent.Menu)
local Sounds = require(script.Parent.Sounds)

local C = Palette.Core

local Panel = {}

function Panel.edge(p: GuiObject, radius: number, thickness: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = p
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness = C.InkPlum, thickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
end

function Panel.text(
	parent: Instance,
	t: string,
	colour: Color3,
	size: number,
	font: Enum.Font?
): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = font or Enum.Font.FredokaOne
	l.Text = t
	l.TextColor3 = colour
	l.TextSize = size
	l.TextWrapped = true
	l.Size = UDim2.new(1, 0, 0, size + 6)
	l.Parent = parent
	return l
end

function Panel.button(parent: Instance, t: string, colour: Color3): TextButton
	local b = Instance.new("TextButton")
	b.BackgroundColor3 = colour
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.Text = t
	b.TextColor3 = C.CreamPaper
	b.TextStrokeColor3 = C.InkPlum
	b.TextStrokeTransparency = 0
	b.Size = UDim2.fromOffset(220, 50)
	Panel.edge(b, 12, 3)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
	pad.Parent = b
	b.Parent = parent
	return b
end

-- a centred card: returns the card's content frame (a vertical list) and a close function
function Panel.open(
	name: string,
	title: string,
	titleColour: Color3,
	width: number?
): (Frame, () -> ())
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	local old = pg:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local sg = Instance.new("ScreenGui")
	sg.Name = name
	sg.IgnoreGuiInset = true
	sg.ResetOnSpawn = false
	sg.DisplayOrder = 30
	local shade = Instance.new("TextButton")
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = C.InkPlum
	shade.BackgroundTransparency = 0.45
	shade.Size = UDim2.fromScale(1, 1)
	shade.Parent = sg
	-- the card sits in a plain wrapper so the X can hang off its corner, outside the list
	local wrap = Instance.new("Frame")
	wrap.BackgroundTransparency = 1
	wrap.AnchorPoint = Vector2.new(0.5, 0.5)
	wrap.Position = UDim2.fromScale(0.5, 0.5)
	wrap.Size = UDim2.new(0.92, 0, 0, 0)
	wrap.AutomaticSize = Enum.AutomaticSize.Y
	wrap.Parent = sg
	local cap = Instance.new("UISizeConstraint")
	cap.MaxSize = Vector2.new(width or 460, 2000)
	cap.Parent = wrap
	local card = Instance.new("Frame")
	card.Size = UDim2.fromScale(1, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BackgroundColor3 = C.CreamPaper
	Panel.edge(card, 18, 4)
	card.Parent = wrap
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 14), UDim.new(0, 18)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 18), UDim.new(0, 18)
	pad.Parent = card
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = card
	local head = Panel.text(card, title, titleColour, 38, Enum.Font.LuckiestGuy)
	head.TextStrokeColor3 = C.InkPlum
	head.TextStrokeTransparency = 0
	head.LayoutOrder = -1
	local x = Instance.new("TextButton")
	x.AnchorPoint = Vector2.new(0.5, 0.5)
	x.Position = UDim2.new(1, -6, 0, 6)
	x.ZIndex = 5
	x.Size = UDim2.fromOffset(42, 42)
	x.BackgroundColor3 = C.StampRed
	x.Font = Enum.Font.FredokaOne
	x.Text = "X"
	x.TextColor3 = C.CreamPaper
	x.TextSize = 24
	Panel.edge(x, 21, 3)
	x.Parent = wrap
	local sc = Instance.new("UIScale")
	sc.Scale = 0.6
	sc.Parent = wrap
	Menu.mark(sg)
	sg.Parent = pg
	TweenService
		:Create(
			sc,
			TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = 1 }
		)
		:Play()
	local function close()
		sg:Destroy()
	end
	x.Activated:Connect(function()
		Sounds.play("Ui")
		close()
	end)
	shade.Activated:Connect(close)
	return card, close
end

-- the gem from Jungle Juice's icon sheet (as the HUD)
local GEM_SHEET = "rbxassetid://89148085552985"
local GEM_OFFSET, GEM_SIZE = Vector2.new(16, 168), Vector2.new(232, 200)

function Panel.gem(parent: Instance, size: number): ImageLabel
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.Image = GEM_SHEET
	i.ImageRectOffset, i.ImageRectSize = GEM_OFFSET, GEM_SIZE
	i.Size = UDim2.fromOffset(math.floor(size * 1.16), size)
	i.Parent = parent
	return i
end

-- Jungle Juice's menu (its Lobby.luau): designed at 1280x760 and UI-scaled to the screen, as
-- wide as fits up to 1080, between Roblox's buttons on top and the bottom edge, centred. The
-- HUD steps out while it's up (ui/Menu), so nothing sits under or over it. A dark bar on top
-- holds the title, the tabs, your gems and the X; the body below is returned with a close.
local DESIGN = Vector2.new(1280, 760)
local TOP, BOTTOM, MAXW, MAXH = 64, 20, 1080, 640

function Panel.screen(
	name: string,
	title: string,
	titleColour: Color3,
	tabs: { string }?,
	current: string?,
	onTab: ((string) -> ())?
): (Frame, () -> ())
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	local old = pg:FindFirstChild(name)
	local fresh = old == nil
	if old then
		old:Destroy()
	end
	local sg = Instance.new("ScreenGui")
	sg.Name = name
	sg.IgnoreGuiInset = true
	sg.ResetOnSpawn = false
	sg.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	sg.DisplayOrder = 30
	local shade = Instance.new("TextButton")
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = C.InkPlum
	shade.BackgroundTransparency = 0.45
	shade.Size = UDim2.new(1, 0, 1, 200)
	shade.Position = UDim2.fromOffset(0, -100)
	shade.Parent = sg
	local root = Instance.new("Frame")
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = sg
	local scale = Instance.new("UIScale")
	scale.Parent = root
	local panel = Instance.new("Frame")
	panel.BackgroundColor3 = C.CreamPaper
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	Panel.edge(panel, 22, 4)
	panel.Parent = root
	local function fit()
		local v = sg.AbsoluteSize
		if v.X < 2 then
			v = workspace.CurrentCamera.ViewportSize
		end
		local sc = math.clamp(math.min(v.X / DESIGN.X, v.Y / DESIGN.Y), 0.5, 1.2)
		scale.Scale = sc
		local w, h = v.X / sc, v.Y / sc
		root.Size = UDim2.fromOffset(w, h)
		panel.Size = UDim2.fromOffset(math.min(MAXW, w - 32), math.min(MAXH, h - TOP - BOTTOM))
		panel.Position = UDim2.fromOffset(w / 2, TOP + (h - TOP - BOTTOM) / 2)
	end
	sg:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

	local bar = Instance.new("Frame")
	bar.BackgroundColor3 = C.InkPlum
	bar.Size = UDim2.new(1, -24, 0, 60)
	bar.Position = UDim2.fromOffset(12, 12)
	Panel.edge(bar, 12, 2)
	bar.Parent = panel
	local bp = Instance.new("UIPadding")
	bp.PaddingLeft, bp.PaddingRight = UDim.new(0, 12), UDim.new(0, 10)
	bp.Parent = bar
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, -230, 1, 0)
	row.Parent = bar
	local rl = Instance.new("UIListLayout")
	rl.FillDirection = Enum.FillDirection.Horizontal
	rl.VerticalAlignment = Enum.VerticalAlignment.Center
	rl.SortOrder = Enum.SortOrder.LayoutOrder
	rl.Padding = UDim.new(0, 10)
	rl.Parent = row
	local head = Instance.new("TextLabel")
	head.BackgroundTransparency = 1
	head.Font = Enum.Font.LuckiestGuy
	head.Text = title
	head.TextSize = 34
	head.TextColor3 = titleColour
	head.Size = UDim2.fromOffset(0, 44)
	head.AutomaticSize = Enum.AutomaticSize.X
	head.LayoutOrder = 0
	head.Parent = row
	local buttons: { TextButton } = {}
	for i, t in tabs or {} do
		local on = t == current
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(0, 44)
		b.AutomaticSize = Enum.AutomaticSize.X
		b.BackgroundColor3 = if on then C.CreamPaper else C.MutedPlum
		b.Font = Enum.Font.FredokaOne
		b.Text = t
		b.TextSize = 22
		b.TextColor3 = if on then C.InkPlum else C.CreamPaper
		b.LayoutOrder = i
		Panel.edge(b, 8, 2)
		local p = Instance.new("UIPadding")
		p.PaddingLeft, p.PaddingRight = UDim.new(0, 16), UDim.new(0, 16)
		p.Parent = b
		b.Parent = row
		table.insert(buttons, b)
		b.Activated:Connect(function()
			if not on and onTab then
				Sounds.play("Ui")
				onTab(t)
			end
		end)
	end
	-- long tab names on a narrow screen: shrink the text until the row fits (as Jungle Juice)
	task.defer(function()
		for ts = 21, 12, -1 do
			task.wait()
			if row.Parent == nil or rl.AbsoluteContentSize.X <= row.AbsoluteSize.X then
				break
			end
			for _, b in buttons do
				b.TextSize = ts
			end
			head.TextSize = ts + 10
		end
	end)
	-- your gems, then the X
	local chip = Instance.new("Frame")
	chip.BackgroundTransparency = 1
	chip.AnchorPoint = Vector2.new(1, 0.5)
	chip.Position = UDim2.new(1, -56, 0.5, 0)
	chip.Size = UDim2.fromOffset(160, 40)
	chip.Parent = bar
	local gem = Panel.gem(chip, 30)
	gem.AnchorPoint = Vector2.new(0, 0.5)
	gem.Position = UDim2.fromScale(0, 0.5)
	local gems = Instance.new("TextLabel")
	gems.BackgroundTransparency = 1
	gems.Font = Enum.Font.LuckiestGuy
	gems.TextSize = 28
	gems.TextColor3 = C.Butter
	gems.TextXAlignment = Enum.TextXAlignment.Left
	gems.Position = UDim2.fromOffset(42, 0)
	gems.Size = UDim2.new(1, -42, 1, 0)
	gems.Parent = chip
	local function count()
		gems.Text = tostring((Players.LocalPlayer:GetAttribute("Tips") :: number?) or 0)
	end
	count()
	local gc = Players.LocalPlayer:GetAttributeChangedSignal("Tips"):Connect(count)
	local x = Instance.new("TextButton")
	x.AnchorPoint = Vector2.new(1, 0.5)
	x.Position = UDim2.new(1, 0, 0.5, 0)
	x.Size = UDim2.fromOffset(44, 44)
	x.BackgroundColor3 = C.StampRed
	x.Text = ""
	Panel.edge(x, 10, 2)
	x.Parent = bar
	for _, r in { 45, -45 } do -- a drawn cross, not a letter X
		local stroke = Instance.new("Frame")
		stroke.BackgroundColor3 = C.CreamPaper
		stroke.BorderSizePixel = 0
		stroke.Size = UDim2.new(0.56, 0, 0, 6)
		stroke.AnchorPoint = Vector2.new(0.5, 0.5)
		stroke.Position = UDim2.fromScale(0.5, 0.5)
		stroke.Rotation = r
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 3)
		c.Parent = stroke
		stroke.Parent = x
	end

	local body = Instance.new("Frame")
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromOffset(22, 86)
	body.Size = UDim2.new(1, -44, 1, -104)
	body.ClipsDescendants = true
	body.Parent = panel

	Menu.mark(sg)
	sg.Parent = pg
	fit()
	if fresh then -- the pop only as it opens, not on every tab change
		local pop = Instance.new("UIScale")
		pop.Scale = 0.7
		pop.Parent = panel
		TweenService:Create(
			pop,
			TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = 1 }
		):Play()
	end
	local function close()
		gc:Disconnect()
		sg:Destroy()
	end
	x.Activated:Connect(function()
		Sounds.play("Ui")
		close()
	end)
	shade.Activated:Connect(close)
	return body, close
end

-- a scrolling list filling `parent` (or the given size), its children stacked and centred
function Panel.scroll(parent: Instance, size: UDim2?, pos: UDim2?): ScrollingFrame
	local s = Instance.new("ScrollingFrame")
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.Size = size or UDim2.fromScale(1, 1)
	s.Position = pos or UDim2.new()
	s.CanvasSize = UDim2.new()
	s.AutomaticCanvasSize = Enum.AutomaticSize.Y
	s.ScrollBarThickness = 6
	s.ScrollBarImageColor3 = C.InkPlum
	s.Parent = parent
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, 10)
	l.HorizontalAlignment = Enum.HorizontalAlignment.Center
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = s
	local p = Instance.new("UIPadding")
	p.PaddingTop, p.PaddingBottom = UDim.new(0, 4), UDim.new(0, 8)
	p.PaddingLeft, p.PaddingRight = UDim.new(0, 4), UDim.new(0, 10)
	p.Parent = s
	return s
end

-- Jungle Juice's section (its tableBox): a faint box in a scroll page with an accent bar, a
-- title and a grey line under it, then a wrapping grid of `cell`-sized cells. Returns the grid.
function Panel.section(
	page: Instance,
	order: number,
	title: string,
	sub: string,
	cell: Vector2,
	accent: Color3?
): Frame
	local box = Instance.new("Frame")
	box.BackgroundColor3 = C.InkPlum
	box.BackgroundTransparency = 0.94
	box.Size = UDim2.new(1, 0, 0, 0)
	box.AutomaticSize = Enum.AutomaticSize.Y
	box.LayoutOrder = order
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 10)
	c.Parent = box
	local p = Instance.new("UIPadding")
	p.PaddingLeft, p.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	p.PaddingTop, p.PaddingBottom = UDim.new(0, 10), UDim.new(0, 12)
	p.Parent = box
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, 8)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = box
	box.Parent = page
	local h = Instance.new("Frame")
	h.BackgroundTransparency = 1
	h.Size = UDim2.new(1, 0, 0, 48)
	h.LayoutOrder = 1
	h.Parent = box
	local bar = Instance.new("Frame")
	bar.BackgroundColor3 = accent or C.PostboxTeal
	bar.BorderSizePixel = 0
	bar.Size = UDim2.fromOffset(5, 44)
	bar.Parent = h
	for i, t in { title, sub } do
		local x = Instance.new("TextLabel")
		x.BackgroundTransparency = 1
		x.Font = if i == 1 then Enum.Font.LuckiestGuy else Enum.Font.FredokaOne
		x.TextSize = if i == 1 then 24 else 15
		x.TextColor3 = if i == 1 then C.InkPlum else C.MutedPlum
		x.TextXAlignment = Enum.TextXAlignment.Left
		x.Text = t
		x.Position = UDim2.fromOffset(14, if i == 1 then 0 else 27)
		x.Size = UDim2.new(1, -14, 0, if i == 1 then 26 else 18)
		x.Parent = h
	end
	local g = Instance.new("Frame")
	g.BackgroundTransparency = 1
	g.Size = UDim2.new(1, 0, 0, 0)
	g.AutomaticSize = Enum.AutomaticSize.Y
	g.LayoutOrder = 2
	g.Parent = box
	local gl = Instance.new("UIGridLayout")
	gl.CellSize = UDim2.fromOffset(cell.X, cell.Y)
	gl.CellPadding = UDim2.fromOffset(12, 12)
	gl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	gl.SortOrder = Enum.SortOrder.LayoutOrder
	gl.Parent = g
	return g
end

return Panel
