--!strict
-- Minimap  (client controller)  Skullduggery
--
-- OWNS: the small map in the top-right corner (the user, 2026-11-24: first person in a dark
--   museum makes it hard to know where you're going). The user's rules for it:
--   * the area right around you only, north-up, never rotating (only your pointer turns);
--   * small, at the very top of the screen level with Roblox's own buttons, not pushed down
--     below Roblox's bar;
--   * it shows the museum as it is, "without the roof": the real floors, walls, furniture and
--     exhibits seen from above, not coloured blocks;
--   * no names inside it; the room you're in is named under it.
--   Among Us has no corner map (a map button opens the whole ship). This one shows only the
--   building and you, never other players, so it can't give the Bad Bone away.
-- HOW: one picture of the whole finished museum seen straight down, roofs left out, lit flat
--   (MuseumLayout.MapImage: rendered once in Blender by tools/blender/render_map.py, framed on
--   the rooms' plan box times FULL_PAD, north at the top). The corner map shows the piece of it
--   around you (the image's own crop, ImageRectOffset/Size, on a rounded ImageLabel; a
--   CanvasGroup's clipping drops out at lower graphics quality and the whole picture spilled
--   out of the circle). You stay in the middle, except near the museum's edges, where the map
--   stops at the picture's edge and your marker moves toward it. It used to be a live 3D copy of the museum in a
--   ViewportFrame, which visibly re-drew every time the full map opened and cost frames (the
--   user, 2026-11-25: "just take one snapshot of the minimap... so that the rooms don't have to
--   reload").
-- THE FULL MAP (the user, 2026-11-24: "when I press M, allow me to open the minimap and put a
--   sign there so that I know I can do that... don't let it be under other UI"): M (D-pad up,
--   or a tap on the corner map) opens the whole museum in the middle of the screen, over every
--   other piece of UI, with the rooms named and your headshot and arrow where you are. The same
--   picture is moved into it whole, and moved back on close. A key-cap hint
--   under the corner map says how. No pings: marking where you think the killer is would be
--   unfair to the killer (the user, 2026-11-24).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UiFont = require(ReplicatedStorage.Shared.util.UiFont)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)

local Device = require(ReplicatedStorage.Shared.util.Device)
local Input = require(script.Parent.Input) :: any
local Layout = require(ReplicatedStorage.Shared.config.MuseumLayout)

-- Skullduggery's UI palette (docs/skeleton/draft-v2.md decisions block)
local INK_NIGHT = Color3.fromHex("#1E1A33")
local BONE_IVORY = Color3.fromHex("#F4EBD9")
local MUSEUM_GOLD = Color3.fromHex("#FFC94A")

local VIEW_STUDS = 80 -- how much of the museum the map shows, across
local EDGE = 10 -- px from the screen's top and right edges
local FULL_PAD = 1.06 -- the full map shows this much more than the museum, a margin round it
local FULL_SCREEN = 0.82 -- the most of the screen's width or height the full map takes

local Minimap = {}

-- TASK MARKS (controllers/Night/tasks): gold marks at your own unfinished tasks, on the corner
-- map and the full map, like Among Us's (research 2026-11-25). World positions.
local marks: { Vector3 } = {}
local marksChanged = false

function Minimap.setMarks(list: { Vector3 })
	marks = list
	marksChanged = true
end

local player = Players.LocalPlayer

type Rect = { x0: number, z0: number, x1: number, z1: number }
type Area = { label: string, rects: { Rect } }

-- named rooms and corridors (for the name under the map), as rectangles in studs from the
-- plan origin; sub-rooms come after their rooms, so they win
local function named(): { Area }
	local S = Layout.Scale
	local out: { Area } = {}
	for _, c in Layout.Corridors do
		local rects = {}
		local hw = c.width / 2
		for k = 1, #c.points - 1 do
			local a, b = c.points[k], c.points[k + 1]
			table.insert(rects, {
				x0 = math.min(a.X, b.X) * S - hw,
				z0 = math.min(a.Y, b.Y) * S - hw,
				x1 = math.max(a.X, b.X) * S + hw,
				z1 = math.max(a.Y, b.Y) * S + hw,
			})
		end
		table.insert(out, { label = c.label, rects = rects })
	end
	for _, list in { Layout.Rooms, Layout.Insets } do
		for _, r in list do
			if r.label then
				local b = r.box
				table.insert(out, {
					label = r.label :: string,
					rects = {
						{
							x0 = b[1] * S,
							z0 = b[2] * S,
							x1 = (b[1] + b[3]) * S,
							z1 = (b[2] + b[4]) * S,
						},
					},
				})
			end
		end
	end
	return out
end

-- the picture's frame, in studs from the plan origin: the rooms' plan box, padded (the render
-- is framed the same way, so a point lands where it is on the picture)
local function mapFrame(): (number, number, number, number)
	local S = Layout.Scale
	local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
	for _, r in Layout.Rooms do
		local b = r.box
		x0, z0 = math.min(x0, b[1] * S), math.min(z0, b[2] * S)
		x1, z1 = math.max(x1, (b[1] + b[3]) * S), math.max(z1, (b[2] + b[4]) * S)
	end
	return (x0 + x1) / 2, (z0 + z1) / 2, (x1 - x0) * FULL_PAD, (z1 - z0) * FULL_PAD
end

-- the full map's framing (the same as the picture's): its middle and size in studs from the
-- plan origin (Night/travel draws the way to the next room on the same picture)
function Minimap.frame(): (number, number, number, number)
	return mapFrame()
end

function Minimap.init() end

function Minimap.start()
	local areas = named()
	local size = if Device.prefersTouch() then 100 else 124 -- px

	local gui = Instance.new("ScreenGui")
	gui.Name = "Minimap"
	gui.IgnoreGuiInset = true -- the very top of the screen, not below Roblox's bar
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5

	local holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(1, 0)
	holder.Size = UDim2.fromOffset(size, size + 40)
	holder.Parent = gui
	-- level with the top of Roblox's own buttons
	local function place()
		holder.Position = UDim2.new(1, -EDGE, 0, GuiService.TopbarInset.Min.Y + EDGE)
	end
	place()
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(place)

	-- the map: a round piece (the user, 2026-11-24: "make it circular, I don't like the square")
	-- of the museum's picture. A UICorner on the ImageLabel itself rounds the picture.
	local cx, cz, spanX, spanZ = mapFrame()
	local imgW, imgH = Layout.MapImageSize[1], Layout.MapImageSize[2]
	local pxPerStud = imgW / spanX -- the picture's own pixels per stud
	local cut = VIEW_STUDS * pxPerStud -- the square of the picture the corner map shows
	local view = Instance.new("ImageLabel")
	view.Name = "View"
	view.Size = UDim2.fromOffset(size, size)
	view.BackgroundColor3 = INK_NIGHT
	view.BorderSizePixel = 0
	view.Image = Layout.MapImage
	view.ScaleType = Enum.ScaleType.Stretch
	view.ImageRectSize = Vector2.new(cut, cut)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = view
	view.Parent = holder

	local rim = Instance.new("Frame")
	rim.Name = "Rim"
	rim.BackgroundTransparency = 1
	rim.Size = view.Size
	rim.ZIndex = 20
	local rc = Instance.new("UICorner")
	rc.CornerRadius = UDim.new(0.5, 0)
	rc.Parent = rim
	local stroke = Instance.new("UIStroke")
	stroke.Color = MUSEUM_GOLD
	stroke.Thickness = 2
	stroke.Transparency = 0.15
	stroke.Parent = rim
	rim.Parent = holder

	-- you: your own Roblox headshot in a gold ring in the middle (the user, 2026-11-24: an arrow
	-- was "very hard to follow"), with a gold arrow just ahead of the ring showing which way you
	-- face (a small tip on the ring itself made it "really hard to know where I'm looking")
	local face = if Device.prefersTouch() then 15 else 18 -- px (26 was "a bit too big")
	local me = Instance.new("ImageLabel")
	me.Name = "You"
	me.AnchorPoint = Vector2.new(0.5, 0.5)
	me.Position = UDim2.fromOffset(size / 2, size / 2)
	me.Size = UDim2.fromOffset(face, face)
	me.BackgroundColor3 = INK_NIGHT
	me.ZIndex = 22
	local mc = Instance.new("UICorner")
	mc.CornerRadius = UDim.new(0.5, 0)
	mc.Parent = me
	local ms = Instance.new("UIStroke")
	ms.Color = MUSEUM_GOLD
	ms.Thickness = 1.5
	ms.Parent = me
	me.Parent = holder
	task.spawn(function()
		local ok, image = pcall(function()
			return Players:GetUserThumbnailAsync(
				player.UserId,
				Enum.ThumbnailType.HeadShot,
				Enum.ThumbnailSize.Size48x48
			)
		end)
		if ok then
			me.Image = image
		end
	end)
	-- the arrow: a frame the size of the ring plus room for the arrow on each side, turned with
	-- you; the arrow sits at its top edge, so turning the frame carries it round, always ahead
	local arrow = if Device.prefersTouch() then 15 else 18 -- px, the arrow's height
	local turn = Instance.new("Frame")
	turn.Name = "Facing"
	turn.BackgroundTransparency = 1
	turn.AnchorPoint = Vector2.new(0.5, 0.5)
	turn.Position = me.Position
	turn.Size = UDim2.fromOffset(face + 2 * (arrow + 2), face + 2 * (arrow + 2))
	turn.ZIndex = 21
	turn.Parent = holder
	local tip = Instance.new("TextLabel")
	tip.BackgroundTransparency = 1
	tip.AnchorPoint = Vector2.new(0.5, 0)
	tip.Position = UDim2.fromScale(0.5, 0)
	tip.Size = UDim2.fromOffset(arrow + 4, arrow)
	tip.FontFace = UiFont.BOLD
	tip.Text = "▲"
	tip.TextSize = arrow + 4
	tip.TextColor3 = MUSEUM_GOLD
	tip.TextStrokeColor3 = INK_NIGHT
	tip.TextStrokeTransparency = 0.2 -- a dark edge so it reads over the lit map
	tip.ZIndex = 21
	tip.Parent = turn

	local name = Instance.new("TextLabel")
	name.Name = "RoomName"
	name.BackgroundTransparency = 1
	name.Position = UDim2.fromOffset(0, size + 3)
	name.Size = UDim2.fromOffset(size, 16)
	name.FontFace = UiFont.TITLE
	name.TextSize = 13
	name.TextColor3 = BONE_IVORY
	name.TextStrokeColor3 = INK_NIGHT
	name.TextStrokeTransparency = 0.3
	name.TextTruncate = Enum.TextTruncate.AtEnd
	name.Text = ""
	name.Parent = holder

	-- the hint: a key cap and FULL MAP (on a phone, TAP FOR MAP)
	local function keyHint(): (Frame, TextLabel, TextLabel)
		local row = Instance.new("Frame")
		row.Name = "Hint"
		row.BackgroundTransparency = 1
		local list = Instance.new("UIListLayout")
		list.FillDirection = Enum.FillDirection.Horizontal
		list.HorizontalAlignment = Enum.HorizontalAlignment.Center
		list.VerticalAlignment = Enum.VerticalAlignment.Center
		list.Padding = UDim.new(0, 5)
		list.Parent = row
		local cap = Instance.new("TextLabel")
		cap.Name = "Key"
		cap.Size = UDim2.fromOffset(16, 16)
		cap.BackgroundColor3 = INK_NIGHT
		cap.BackgroundTransparency = 0.2
		cap.FontFace = UiFont.HEAVY
		cap.Text = "M"
		cap.TextSize = 11
		cap.TextColor3 = MUSEUM_GOLD
		local capRound = Instance.new("UICorner")
		capRound.CornerRadius = UDim.new(0, 4)
		capRound.Parent = cap
		local capEdge = Instance.new("UIStroke")
		capEdge.Color = MUSEUM_GOLD
		capEdge.Thickness = 1
		capEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		capEdge.Parent = cap
		cap.Parent = row
		local words = Instance.new("TextLabel")
		words.Name = "Words"
		words.BackgroundTransparency = 1
		words.AutomaticSize = Enum.AutomaticSize.X
		words.Size = UDim2.fromOffset(0, 16)
		words.FontFace = UiFont.BOLD
		words.TextSize = 11
		words.TextColor3 = BONE_IVORY
		words.TextTransparency = 0.15
		words.TextStrokeColor3 = INK_NIGHT
		words.TextStrokeTransparency = 0.4
		words.Parent = row
		return row, cap, words
	end
	local hint, hintCap, hintText = keyHint()
	hint.Position = UDim2.fromOffset(0, size + 21)
	hint.Size = UDim2.fromOffset(size, 16)
	hint.Parent = holder
	local function showHint()
		local touch = Device.prefersTouch()
		hintCap.Visible = not touch
		hintText.Text = if touch then "TAP FOR MAP" else "FULL MAP"
	end
	showHint()
	Device.onPreferredInputChanged(showHint)

	-- THE FULL MAP: its own ScreenGui above every other one
	local full = Instance.new("ScreenGui")
	full.Name = "FullMap"
	full.IgnoreGuiInset = true
	full.ResetOnSpawn = false
	full.DisplayOrder = 100
	full.ScreenInsets = Enum.ScreenInsets.None
	full.Enabled = false
	local dim = Instance.new("TextButton") -- a tap anywhere closes it on a phone
	dim.Name = "Dim"
	dim.AutoButtonColor = false
	dim.Text = ""
	dim.Size = UDim2.fromScale(1, 1)
	dim.BackgroundColor3 = Color3.new(0, 0, 0)
	dim.BackgroundTransparency = 0.15 -- dark enough that the UI under it doesn't compete
	dim.BorderSizePixel = 0
	dim.Parent = full
	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.BackgroundTransparency = 1
	panel.Parent = full
	local panelRim = Instance.new("Frame")
	panelRim.Name = "Rim"
	panelRim.BackgroundTransparency = 1
	panelRim.Size = UDim2.fromScale(1, 1)
	panelRim.ZIndex = 20
	local prc = Instance.new("UICorner")
	prc.CornerRadius = UDim.new(0, 12)
	prc.Parent = panelRim
	local prs = Instance.new("UIStroke")
	prs.Color = MUSEUM_GOLD
	prs.Thickness = 2.5
	prs.Parent = panelRim
	panelRim.Parent = panel
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.AnchorPoint = Vector2.new(0.5, 1)
	title.Position = UDim2.new(0.5, 0, 0, -8)
	title.Size = UDim2.new(1, 0, 0, 26)
	title.FontFace = UiFont.TITLE
	title.Text = "THE BONE MUSEUM"
	title.TextSize = 22
	title.TextColor3 = MUSEUM_GOLD
	title.TextStrokeColor3 = INK_NIGHT
	title.TextStrokeTransparency = 0.3
	title.Parent = panel
	local closeHint, closeCap, closeText = keyHint()
	closeHint.AnchorPoint = Vector2.new(0.5, 0)
	closeHint.Position = UDim2.new(0.5, 0, 1, 8)
	closeHint.Size = UDim2.new(1, 0, 0, 18)
	closeHint.Parent = panel
	-- where a point (studs from the plan origin) sits on the full map
	local S = Layout.Scale
	local function at(x: number, z: number): UDim2
		return UDim2.fromScale(0.5 + (x - cx) / spanX, 0.5 + (z - cz) / spanZ)
	end
	-- the rooms' names, at their middles
	for _, list in { Layout.Rooms, Layout.Insets } do
		for _, r in list do
			if r.label then
				local b = r.box
				local t = Instance.new("TextLabel")
				t.BackgroundTransparency = 1
				t.AnchorPoint = Vector2.new(0.5, 0.5)
				t.Position = at((b[1] + b[3] / 2) * S, (b[2] + b[4] / 2) * S)
				t.Size = UDim2.fromScale(b[3] * S / spanX, 0.06)
				t.FontFace = UiFont.TITLE
				t.Text = r.label :: string
				t.TextScaled = true
				t.TextColor3 = BONE_IVORY
				t.TextStrokeColor3 = INK_NIGHT
				t.TextStrokeTransparency = 0.1
				t.ZIndex = 15
				local most = Instance.new("UITextSizeConstraint")
				most.MaxTextSize = 15
				most.Parent = t
				t.Parent = panel
			end
		end
	end
	-- you, on the full map: the same headshot and arrow, larger
	local bigFace = face + 8
	local bigArrow = arrow + 4
	local fullMe = me:Clone()
	fullMe.Size = UDim2.fromOffset(bigFace, bigFace)
	fullMe.ZIndex = 32
	fullMe.Parent = panel
	local fullTurn = turn:Clone()
	fullTurn.Size = UDim2.fromOffset(bigFace + 2 * (bigArrow + 2), bigFace + 2 * (bigArrow + 2))
	fullTurn.ZIndex = 31
	local fullTip = fullTurn:FindFirstChildOfClass("TextLabel") :: TextLabel
	fullTip.Size = UDim2.fromOffset(bigArrow + 4, bigArrow)
	fullTip.TextSize = bigArrow + 4
	fullTip.ZIndex = 31
	fullTurn.Parent = panel
	fullMe.Image = me.Image
	me:GetPropertyChangedSignal("Image"):Connect(function()
		fullMe.Image = me.Image
	end)

	local open = false
	local function fit()
		local screen = full.AbsoluteSize
		local scale = math.min(
			screen.X * FULL_SCREEN / spanX,
			(screen.Y * FULL_SCREEN - 70) / spanZ -- room for the title and the hint
		)
		panel.Size = UDim2.fromOffset(spanX * scale, spanZ * scale)
	end
	local function setOpen(want: boolean)
		if want and player:GetAttribute("InMuseum") ~= true then
			return
		end
		if open ~= want then
			UiSound.play(UiSound.SWITCH, 1.3) -- the user, 2026-11-25: the switch suits the map
		end
		open = want
		full.Enabled = want
		holder.Visible = not want
		if want then
			fit()
			view.Parent = panel
			view.Size = UDim2.fromScale(1, 1)
			round.CornerRadius = UDim.new(0, 12)
			view.ImageRectOffset = Vector2.zero
			view.ImageRectSize = Vector2.new(imgW, imgH)
			local touch = Device.prefersTouch()
			closeCap.Visible = not touch
			closeText.Text = if touch then "TAP TO CLOSE" else "CLOSE"
		else
			view.Parent = holder
			view.Size = UDim2.fromOffset(size, size)
			view.ImageRectSize = Vector2.new(cut, cut)
			round.CornerRadius = UDim.new(0.5, 0)
		end
	end
	full:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if open then
			fit()
		end
	end)
	Input.onPressed("Map", function()
		setOpen(not open)
	end)
	dim.Activated:Connect(function()
		setOpen(false)
	end)
	-- a tap on the corner map opens it
	local tap = Instance.new("TextButton")
	tap.Name = "Open"
	tap.BackgroundTransparency = 1
	tap.Text = ""
	tap.Size = UDim2.fromOffset(size, size + 40)
	tap.ZIndex = 30
	tap.Parent = holder
	tap.Activated:Connect(function()
		setOpen(true)
	end)

	gui.Parent = player:WaitForChild("PlayerGui")
	full.Parent = gui.Parent

	-- the task marks: a small gold "!" each, on both maps
	local cornerMarks: { TextLabel } = {}
	local fullMarks: { TextLabel } = {}
	local function mark(parent: Instance, px: number): TextLabel
		local t = Instance.new("TextLabel")
		t.Name = "TaskMark"
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Size = UDim2.fromOffset(px, px)
		t.BackgroundColor3 = INK_NIGHT
		t.BackgroundTransparency = 0.1
		t.FontFace = UiFont.HEAVY
		t.Text = "!"
		t.TextSize = px - 4
		t.TextColor3 = MUSEUM_GOLD
		t.ZIndex = 19
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = t
		local s = Instance.new("UIStroke")
		s.Color = MUSEUM_GOLD
		s.Thickness = 1
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Parent = t
		t.Parent = parent
		return t
	end
	local function rebuildMarks()
		for _, t in cornerMarks do
			t:Destroy()
		end
		for _, t in fullMarks do
			t:Destroy()
		end
		cornerMarks, fullMarks = {}, {}
		for k in marks do
			cornerMarks[k] = mark(holder, 12)
			fullMarks[k] = mark(panel, 18)
		end
		marksChanged = false
	end

	RunService.RenderStepped:Connect(function()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local inMuseum = player:GetAttribute("InMuseum") == true
		if open and (root == nil or not inMuseum) then
			setOpen(false)
		end
		holder.Visible = root ~= nil and inMuseum and not open
		if root == nil or not inMuseum then
			return
		end
		local p = root.Position
		local look = root.CFrame.LookVector
		local facing = math.deg(math.atan2(look.X, -look.Z))
		if marksChanged then
			rebuildMarks()
		end
		for k, wp in marks do
			fullMarks[k].Position = at(wp.X - Layout.Origin.X, wp.Z - Layout.Origin.Z)
			fullMarks[k].Visible = open
			cornerMarks[k].Visible = false
		end
		if open then
			local spot = at(p.X - Layout.Origin.X, p.Z - Layout.Origin.Z)
			fullMe.Position = spot
			fullTurn.Position = spot
			fullTurn.Rotation = facing
			return
		end
		turn.Rotation = facing
		local x, z = p.X - Layout.Origin.X, p.Z - Layout.Origin.Z
		-- the piece of the picture around you (north, -Z, at the top), kept inside the picture;
		-- your marker sits where you are in that piece
		local px = (x - (cx - spanX / 2)) * pxPerStud
		local pz = (z - (cz - spanZ / 2)) * pxPerStud
		local ox = math.clamp(px - cut / 2, 0, math.max(0, imgW - cut))
		local oz = math.clamp(pz - cut / 2, 0, math.max(0, imgH - cut))
		view.ImageRectOffset = Vector2.new(ox, oz)
		local spot = UDim2.fromOffset((px - ox) / cut * size, (pz - oz) / cut * size)
		me.Position = spot
		turn.Position = spot
		-- task marks inside the round corner map (hidden past its edge)
		for k, wp in marks do
			local mx = ((wp.X - Layout.Origin.X) - (cx - spanX / 2)) * pxPerStud
			local mz = ((wp.Z - Layout.Origin.Z) - (cz - spanZ / 2)) * pxPerStud
			local sx, sz = (mx - ox) / cut * size, (mz - oz) / cut * size
			local off = Vector2.new(sx - size / 2, sz - size / 2)
			cornerMarks[k].Position = UDim2.fromOffset(sx, sz)
			cornerMarks[k].Visible = off.Magnitude < size / 2 - 6
		end
		local here = ""
		for _, a in areas do
			for _, r in a.rects do
				if x >= r.x0 and x <= r.x1 and z >= r.z0 and z <= r.z1 then
					here = a.label
				end
			end
		end
		name.Text = here
	end)
end

return Minimap
