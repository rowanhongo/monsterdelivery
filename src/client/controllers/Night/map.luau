--!strict
-- Night/map  (client)  Skullduggery
--
-- THE MINIMAP (the user, 2026-12-24: "they will have a mini map of where they currently are... and
-- they can expand them. On the minimap, obviously, you're only seeing yourself. You're not seeing
-- others. But the murderer can be able to see others"). The whole map's picture on a small paper
-- card in the top right corner; M, or a tap on it, opens it big, with the rooms' names.
--   ON IT   you: your skull on your bone colour in a white ring, a point the way you face, YOU under
--           it (the user, the same day, of a gold dot: "the indicator icon for the person has to be
--           better"); the tasks still to do (yellow, !); the safes, as shields: grey with a padlock
--           while locked, green once they're open, gone when someone is in. The big one says what each
--           mark is.
--   ONLY FOR THE MURDERER, light or dark: everyone, in their bone colour, but for whoever is shut in
--           a safe (nobody may know who's inside). Ghosts see everyone too, the murderer in red.
-- A LONG MAP (the yacht, over four times as long as it's wide) would be a thin strip in the corner:
--   there it's zoomed in and slides along with you, what's off its ends pinned at the edge.
-- UNDER IT, EMERGENCY MEETING and how many are left, 2 / 2 (the user: "something everyone just has on
-- the screen... Maybe under the minimap"): press it (N), lights on, once each a round.
-- Up while the round is on (lights on, the flicker, the dark), away for the opening and meetings.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.config.Night)
local Device = require(ReplicatedStorage.Shared.util.Device)
local Maps = require(ReplicatedStorage.Shared.config.Maps)
local Net = require(ReplicatedStorage.Shared.net)
local UiFont = require(ReplicatedStorage.Shared.util.UiFont)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)
local Input = require(script.Parent.Parent.Input)
local Focus = require(script.Parent.Parent.Parent.ui.Focus)
local Keys = require(script.Parent.Parent.Parent.ui.Keys)
local Paper = require(script.Parent.paper)
local S = require(script.Parent.state)

local MapView = {}

local player = Players.LocalPlayer
local make = Paper.make

local LONGEST = 2 -- the corner map's width by its height at most; a longer map slides along in it
local BIG = 0.76 -- the most of the screen the big one takes
local TASK = Color3.fromHex("#FFD92E")
local SHUT = Color3.fromHex("#A79E92")
local SAFE = Color3.fromHex("#22B35E")
local STAGES = { roam = true, flicker = true, blackout = true }

local function colourOf(name: any): Color3
	for _, c in Config.BoneColours do
		if c.name == name then
			return Color3.fromHex(c.hex)
		end
	end
	return S.BONE
end

local function round(o: GuiObject)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, o)
end

local function edge(o: GuiObject, thick: number)
	make("UIStroke", {
		Color = Paper.INK,
		Thickness = thick,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, o)
end

-- THE MARKS, `px` across
local function dotMark(parent: GuiObject, px: number, z: number): Frame
	local f = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(px, px),
		BorderSizePixel = 0,
		ZIndex = z,
	}, parent)
	round(f)
	edge(f, math.max(1, px / 9))
	return f
end

local function taskMark(parent: GuiObject, px: number): Frame
	local f = dotMark(parent, px, 12)
	f.BackgroundColor3 = TASK
	make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		FontFace = UiFont.TITLE,
		TextSize = px * 0.95,
		TextColor3 = Paper.INK,
		Text = "!",
		ZIndex = 13,
	}, f)
	return f
end

-- A SHIELD: a safe. Grey with a padlock ("locked"), or green with a tick
export type Shield = { mark: Frame, set: (state: string) -> () }
local function shieldMark(parent: GuiObject, px: number): Shield
	local tall = px * 1.16
	local f = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(px, tall),
		BackgroundTransparency = 1,
		ZIndex = 11,
	}, parent)
	-- (square shoulders, a round foot; white, with ink round it)
	local function body(inset: number, colour: Color3, z: number): Frame
		local b = make("Frame", {
			Position = UDim2.fromOffset(inset, inset),
			Size = UDim2.new(1, -inset * 2, 1, -inset * 2),
			BackgroundColor3 = colour,
			BorderSizePixel = 0,
			ZIndex = z,
		}, f)
		make("UICorner", {
			TopLeftRadius = UDim.new(0.14, 0),
			TopRightRadius = UDim.new(0.14, 0),
			BottomLeftRadius = UDim.new(0.5, 0),
			BottomRightRadius = UDim.new(0.5, 0),
		}, b)
		return b
	end
	edge(body(0, Paper.WHITE, 11), 1.5)
	local fill = body(math.max(1.5, px / 12), SHUT, 12)
	local function bar(
		x: number,
		y: number,
		w: number,
		h: number,
		turn: number,
		colour: Color3,
		z: number,
		into: Frame
	)
		return make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x * px, y * tall),
			Size = UDim2.fromOffset(w * px, h * px),
			Rotation = turn,
			BackgroundColor3 = colour,
			BorderSizePixel = 0,
			ZIndex = z,
		}, into)
	end
	local tick =
		make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 14 }, f)
	bar(0.37, 0.51, 0.26, 0.13, 45, Paper.WHITE, 14, tick)
	bar(0.57, 0.43, 0.5, 0.13, -48, Paper.WHITE, 14, tick)
	local lock =
		make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 14 }, f)
	bar(0.5, 0.52, 0.42, 0.32, 0, Paper.INK, 14, lock)
	bar(0.38, 0.32, 0.08, 0.2, 0, Paper.INK, 14, lock)
	bar(0.62, 0.32, 0.08, 0.2, 0, Paper.INK, 14, lock)
	bar(0.5, 0.25, 0.32, 0.08, 0, Paper.INK, 14, lock)
	local last = ""
	return {
		mark = f,
		set = function(state: string)
			if state == last then
				return
			end
			last = state
			local locked = state == "locked"
			tick.Visible = not locked
			lock.Visible = locked
			fill.BackgroundColor3 = if locked then SHUT else SAFE
		end,
	}
end
MapView.shield = shieldMark

type View = {
	frame: GuiObject,
	icon: number,
	tasks: { [Instance]: Frame },
	safes: { [Instance]: Shield & { size: UIScale } },
	people: { [Model]: Frame },
	me: Frame,
	turn: Frame,
	tag: TextLabel,
}

-- YOU: a white ring with a point the way you face, your skull on your bone colour in it, YOU under it
local function youMark(parent: GuiObject, px: number): (Frame, Frame, TextLabel)
	local me = make("Frame", {
		Name = "You",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(px, px),
		BackgroundTransparency = 1,
		ZIndex = 20,
	}, parent)
	-- the point: a square's corner showing past the ring, turned with you
	local turn = make("Frame", {
		Name = "Facing",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 20,
	}, me)
	for k, spec in { { 0.66, Paper.INK }, { 0.52, Paper.WHITE } } :: { any } do
		make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, -0.02),
			Size = UDim2.fromScale(spec[1], spec[1]),
			Rotation = 45,
			BackgroundColor3 = spec[2],
			BorderSizePixel = 0,
			ZIndex = 20 + k,
		}, turn)
	end
	local ring = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Paper.WHITE,
		BorderSizePixel = 0,
		ZIndex = 23,
	}, me)
	round(ring)
	edge(ring, 1.5)
	local face = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.8, 0.8),
		BackgroundColor3 = colourOf(S.colour):Lerp(Paper.INK, 0.45),
		BorderSizePixel = 0,
		ZIndex = 24,
	}, ring)
	round(face)
	local c = player.Character
	local skull = if c then Paper.portrait(face, c, true) else nil
	if skull then
		skull.ZIndex = 25
	end
	local tag = make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, 2),
		Size = UDim2.fromOffset(px * 1.15, px * 0.52),
		BackgroundColor3 = Paper.INK,
		BorderSizePixel = 0,
		FontFace = Paper.LABEL,
		TextSize = px * 0.5,
		TextColor3 = Paper.WHITE,
		Text = "YOU",
		ZIndex = 26,
	}, me)
	make("UICorner", { CornerRadius = UDim.new(0, 3) }, tag)
	return me, turn, tag
end

local function newView(frame: GuiObject, icon: number): View
	local me, turn, tag = youMark(frame, icon * 1.4)
	return {
		frame = frame,
		icon = icon,
		tasks = {},
		safes = {},
		people = {},
		me = me,
		turn = turn,
		tag = tag,
	}
end

function MapView.start()
	local gui = make("ScreenGui", {
		Name = "TourMap",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 6,
		Enabled = false,
	}, player:WaitForChild("PlayerGui"))
	local card = Paper.sheet(gui, {
		Name = "Corner",
		AnchorPoint = Vector2.new(1, 0),
	})
	S.fit(card)
	local corner = make("ImageButton", {
		Name = "Picture",
		Position = UDim2.fromOffset(6, 6),
		Size = UDim2.new(1, -12, 1, -12),
		BackgroundColor3 = Color3.fromHex("#0F0B09"),
		BorderSizePixel = 0,
		AutoButtonColor = false,
		ClipsDescendants = true,
	}, card)
	-- the whole map, as wide as the window or wider (LONGEST)
	local sheet = make("ImageLabel", {
		Name = "Sheet",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, corner)
	-- the key that opens it
	local key = make("TextLabel", {
		Name = "Key",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -4, 1, -4),
		Size = UDim2.fromOffset(24, 24),
		BackgroundColor3 = Paper.INK,
		BorderSizePixel = 0,
		FontFace = Paper.LABEL,
		TextSize = 17,
		TextColor3 = Paper.PAPER,
		Text = "M",
		ZIndex = 30,
	}, corner)
	make("UICorner", { CornerRadius = UDim.new(0, 3) }, key)
	Keys.cap(key, "M", Enum.KeyCode.DPadUp)

	local bigGui = make("ScreenGui", {
		Name = "TourBigMap",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		DisplayOrder = 62, -- over the Curator's words too
		Enabled = false,
	}, player:WaitForChild("PlayerGui"))
	local dim = make("TextButton", {
		Name = "Dim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
	}, bigGui)
	local bigCard = Paper.sheet(bigGui, {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	})
	local bigPic = make("ImageLabel", {
		Name = "Picture",
		BackgroundColor3 = Color3.fromHex("#0F0B09"),
		BorderSizePixel = 0,
	}, bigCard)
	local names = make("Folder", { Name = "Names" }, bigPic)
	local legend = make("Frame", {
		Name = "Legend",
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = 1,
	}, bigCard)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 22),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, legend)

	local small: View? = nil
	local big: View? = nil
	local frameOf = { 0, 0, 1, 1 }
	local origin = Vector3.zero
	local built = "" -- the map the pictures are of

	local long = 1 -- the corner's map by its window's width
	local from = 0 -- how much of it is off the window's left, of its whole length
	local function across(p: Vector3): number
		return 0.5 + (p.X - origin.X - frameOf[1]) / frameOf[3]
	end
	-- where `p` is on a map; `window`: kept inside the corner's window, `in_` off its edge
	local function at(p: Vector3, window: boolean?): UDim2
		local lo, hi = 0.02, 0.98
		if window and long > 1 then
			local in_ = 0.05 / long
			lo, hi = from + in_, from + 1 / long - in_
		end
		return UDim2.fromScale(
			math.clamp(across(p), lo, hi),
			math.clamp(0.5 + (p.Z - origin.Z - frameOf[2]) / frameOf[4], 0.02, 0.98)
		)
	end

	local function place()
		-- (a phone: right up in the corner, there's nothing of Roblox's on that side)
		local top = if S.phone() then 6 else GuiService.TopbarInset.Max.Y + 8
		card.Position = UDim2.new(1, -12, 0, top)
	end

	local function legendItem(order: number, icon: (Frame) -> GuiObject, words: string)
		local size = 20 * S.scale()
		local item = make("Frame", {
			LayoutOrder = order,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.new(0, 0, 1, 0),
			BackgroundTransparency = 1,
		}, legend)
		local slot = make("Frame", {
			Size = UDim2.new(0, size, 1, 0),
			BackgroundTransparency = 1,
		}, item)
		icon(slot).Position = UDim2.fromScale(0.5, 0.5)
		Paper.words(item, {
			Position = UDim2.fromOffset(size + 8, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromScale(0, 1),
			FontFace = Paper.LABEL,
			TextSize = 17 * S.scale(),
			Text = words,
		})
	end

	-- the big map, laid out for this screen and this player
	local function buildBig()
		if big then
			local old = big :: View
			for _, list in { old.tasks, old.people } :: { any } do
				for _, f in list do
					f:Destroy()
				end
			end
			for _, c in old.safes do
				c.mark:Destroy()
			end
			old.me:Destroy()
		end
		names:ClearAllChildren()
		for _, c in bigPic:GetChildren() do
			if c.Name == "Button" then
				c:Destroy()
			end
		end
		for _, c in legend:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local map = Maps.current()
		local screen = bigGui.AbsoluteSize
		local scale = S.scale()
		local foot = 50 * scale
		local fit =
			math.min(screen.X * BIG / frameOf[3], (screen.Y * 0.94 - foot - 24) / frameOf[4])
		local w, h = frameOf[3] * fit, frameOf[4] * fit
		bigPic.Position = UDim2.fromOffset(12, 12)
		bigPic.Size = UDim2.fromOffset(w, h)
		bigCard.Size = UDim2.fromOffset(w + 24, h + 24 + foot)
		legend.Position = UDim2.new(0.5, 0, 1, -8)
		legend.Size = UDim2.new(1, -20, 0, foot)
		local L = map.layout
		for _, r in L.Rooms do
			if r.label then
				local b = r.box
				local mid = L.Origin
					+ Vector3.new((b[1] + b[3] / 2) * L.Scale, 0, (b[2] + b[4] / 2) * L.Scale)
				local t = make("TextLabel", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = at(mid),
					Size = UDim2.fromOffset(b[3] * L.Scale * fit, 44 * scale),
					BackgroundTransparency = 1,
					FontFace = Paper.LABEL,
					TextSize = 19 * scale,
					TextWrapped = true,
					TextColor3 = Paper.WHITE,
					Text = string.upper(r.label),
					ZIndex = 5,
				}, names)
				make("UIStroke", { Color = Paper.INK, Thickness = 2.5 }, t)
			end
		end
		legendItem(1, function(p)
			local d, _, tag = youMark(p, 20 * scale)
			tag:Destroy()
			return d
		end, "YOU")
		legendItem(2, function(p)
			return taskMark(p, 18 * scale)
		end, "TASK")
		legendItem(3, function(p)
			local s = shieldMark(p, 22 * scale)
			s.set("locked")
			return s.mark
		end, "LOCKED SAFE")
		legendItem(4, function(p)
			local s = shieldMark(p, 22 * scale)
			s.set("open")
			return s.mark
		end, "SAFE FROM THE MURDERER")
		if S.role == "Murderer" and not S.out then
			legendItem(5, function(p)
				local d = dotMark(p, 14 * scale, 11)
				d.BackgroundColor3 = Paper.WHITE
				return d
			end, "GUESTS (ONLY YOU SEE THEM)")
		end
		big = newView(bigPic, 22 * scale)
	end

	local function setup()
		local map = Maps.current()
		if built == map.name then
			return
		end
		built = map.name
		local cx, cz, w, d = Maps.frame(map)
		frameOf = { cx, cz, w, d }
		origin = map.layout.Origin
		sheet.Image = map.image or ""
		bigPic.Image = map.image or ""
		local wide = S.mapWide()
		long = math.max(1, w / d / LONGEST)
		sheet.Size = UDim2.fromScale(long, 1)
		card.Size = UDim2.fromOffset(wide, (wide - 12) * d / w * long + 12)
	end

	local function draw(v: View)
		local c = player.Character
		local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		v.me.Visible = root ~= nil
		local corner = v.frame == sheet
		if corner and root then
			-- (you in the middle, but never past the map's ends)
			from = math.clamp(across(root.Position) - 0.5 / long, 0, 1 - 1 / long)
			sheet.Position = UDim2.fromScale(-from * long, 0)
		end
		if root then
			v.me.Position = at(root.Position, corner)
			-- (YOU goes over the mark near the map's foot, where it would be cut off)
			local low = v.me.Position.Y.Scale > 0.8
			v.tag.AnchorPoint = Vector2.new(0.5, if low then 1 else 0)
			v.tag.Position = UDim2.new(0.5, 0, if low then -0.3 else 1, if low then 0 else 2)
			local look = root.CFrame.LookVector
			v.turn.Rotation = math.deg(math.atan2(look.X, -look.Z))
		end
		local beat = 0.5 + 0.5 * math.sin(os.clock() * 6)
		-- the tasks still to do
		local folder = workspace:FindFirstChild("NightTasks")
		local seen: { [Instance]: boolean } = {}
		for _, m in (if folder then folder:GetChildren() else {}) :: { Instance } do
			if m:IsA("Model") and m:GetAttribute("Broken") == true then
				seen[m] = true
				local f = v.tasks[m]
				if f == nil then
					f = taskMark(v.frame, v.icon)
					v.tasks[m] = f
				end
				f.Position = at(m:GetPivot().Position, corner)
			end
		end
		for m, f in v.tasks do
			if not seen[m] then
				f:Destroy()
				v.tasks[m] = nil
			end
		end
		-- the safes
		folder = workspace:FindFirstChild("NightSafes")
		table.clear(seen)
		for _, m in (if folder then folder:GetChildren() else {}) :: { Instance } do
			local state = m:GetAttribute("State")
			if m:IsA("Model") and state ~= "over" then
				seen[m] = true
				local e = v.safes[m]
				if e == nil then
					local s = shieldMark(v.frame, v.icon * 1.25)
					e = { mark = s.mark, set = s.set, size = make("UIScale", {}, s.mark) }
					v.safes[m] = e
				end
				e.mark.Position = at(m:GetPivot().Position, corner)
				e.set(tostring(state))
				-- (open: it beats, run!)
				e.size.Scale = if state == "open" then 1 + 0.35 * beat else 1
				e.mark.Visible = state ~= "taken"
			end
		end
		for m, e in v.safes do
			if not seen[m] then
				e.mark:Destroy()
				v.safes[m] = nil
			end
		end
		-- everyone, for the murderer and the ghosts
		table.clear(seen)
		if S.role == "Murderer" or S.out then
			local function person(m: Model?)
				local r = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
				if
					m == nil
					or r == nil
					or m == player.Character
					or m:GetAttribute("Ghost") == true
					or m:GetAttribute("InSafe") == true
				then
					return
				end
				seen[m] = true
				local f = v.people[m]
				if f == nil then
					f = dotMark(v.frame, v.icon * 0.72, 16)
					v.people[m] = f
				end
				f.BackgroundColor3 = colourOf(m:GetAttribute("BoneColour"))
				f.Position = at(r.Position, corner)
			end
			for _, p in Players:GetPlayers() do
				if p:GetAttribute("InRound") == true then
					person(p.Character)
				end
			end
			local bots = workspace:FindFirstChild("NightBots")
			for _, b in (if bots then bots:GetChildren() else {}) :: { Instance } do
				if b:IsA("Model") then
					person(b)
				end
			end
		end
		for m, f in v.people do
			if not seen[m] then
				f:Destroy()
				v.people[m] = nil
			end
		end
	end

	local showMeeting: () -> ()
	local function up(): boolean
		return workspace:GetAttribute("NightPhase") == "Night"
			and S.role ~= nil
			and STAGES[workspace:GetAttribute("NightStage") :: any] == true
	end
	local function toggle()
		if bigGui.Enabled then
			bigGui.Enabled = false
		elseif up() then
			setup()
			buildBig()
			bigGui.Enabled = true
		else
			return
		end
		UiSound.play(UiSound.SWITCH, 0.8)
	end
	corner.Activated:Connect(toggle)
	dim.Activated:Connect(toggle)
	Input.onPressed("Map", toggle)
	Focus.add({ bigGui }, { back = toggle })
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(place)
	place()
	S.changed:Connect(function(what: string)
		if what == "layout" then
			place()
			built = "" -- (its size again: setup)
			if bigGui.Enabled then
				setup()
				buildBig()
			end
		elseif what == "role" or what == "reset" then
			-- (a new round, maybe a new bone colour: a new face)
			if small then
				(small :: View).me:Destroy()
				for _, list in { (small :: View).tasks, (small :: View).people } :: { any } do
					for _, f in list do
						f:Destroy()
					end
				end
				for _, e in (small :: View).safes do
					e.mark:Destroy()
				end
			end
			small = nil
		end
	end)

	-- EMERGENCY MEETING, under the map
	local meet = make("TextButton", {
		Name = "Meeting",
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.new(0, 0, 1, 10),
		Size = UDim2.new(1, 0, 0, 50),
		BackgroundColor3 = Paper.BLOOD,
		BorderSizePixel = 0,
		AutoButtonColor = true,
		Text = "",
	}, card)
	make("UICorner", { CornerRadius = UDim.new(0, 4) }, meet)
	make("UIStroke", {
		Color = Paper.INK,
		Thickness = 2.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, meet)
	local meetWords = Paper.words(meet, {
		Position = UDim2.fromOffset(10, 6),
		Size = UDim2.new(1, -76, 0, 22),
		FontFace = Paper.LABEL,
		TextSize = 18,
		TextColor3 = Paper.WHITE,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "EMERGENCY MEETING",
	})
	local meetNote = Paper.words(meet, {
		Position = UDim2.fromOffset(10, 27),
		Size = UDim2.new(1, -76, 0, 16),
		FontFace = Paper.LABEL,
		TextSize = 14,
		TextColor3 = Paper.PAPER,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local count = make("TextLabel", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -7, 0.5, 0),
		Size = UDim2.fromOffset(54, 36),
		BackgroundColor3 = Paper.INK,
		BorderSizePixel = 0,
		FontFace = Paper.LABEL,
		TextSize = 22,
		TextColor3 = Paper.WHITE,
	}, meet)
	make("UICorner", { CornerRadius = UDim.new(0, 4) }, count)
	local mayMeet = false
	function showMeeting()
		local left = tonumber(workspace:GetAttribute("NightMeetings")) or 0
		local used = player:GetAttribute("MeetingUsed") == true
		local lit = workspace:GetAttribute("NightStage") == "roam"
		meet.Visible = not S.out
		mayMeet = not S.out and lit and left > 0 and not used
		count.Text = string.format("%d / %d", left, Config.Meetings.total)
		-- (a phone's is taller, to tap, and its words bigger: S.phone)
		local phone = S.phone()
		meet.Size = UDim2.new(1, 0, 0, if phone then 60 else 50)
		meetWords.TextSize = if phone then 20 else 18
		meetNote.TextSize = if phone then 17 else 14
		meetNote.Position = UDim2.fromOffset(10, if phone then 32 else 27)
		meetNote.Text = if left <= 0
			then "none left"
			elseif used then "you've called yours"
			elseif not lit then "when the lights are on"
			elseif Device.mode() == "Touch" then "tap to call everyone"
			else string.format(
				"press %s to call everyone",
				Keys.name("N", Enum.KeyCode.ButtonL1)
			)
		meet.BackgroundColor3 = if mayMeet then Paper.BLOOD else Color3.fromHex("#6B635A")
		meetWords.TextTransparency = if mayMeet then 0 else 0.25
	end
	local function call()
		if mayMeet and not S.busy then
			Net.fire("NightMeeting")
		end
	end
	meet.Activated:Connect(call)
	Input.onPressed("Meeting", call)

	local nextDraw = 0
	RunService.RenderStepped:Connect(function()
		local on = up()
		gui.Enabled = on
		if not on then
			bigGui.Enabled = false
			return
		end
		-- (20 times a second is plenty for a map)
		if os.clock() < nextDraw then
			return
		end
		nextDraw = os.clock() + 0.05
		setup()
		-- (what sits under it, top right, starts here)
		showMeeting()
		if small == nil then
			small = newView(sheet, 15)
		end
		draw(small :: View)
		if bigGui.Enabled and big then
			draw(big :: View)
		end
	end)
end

return MapView
