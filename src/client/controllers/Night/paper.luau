--!strict
-- Night/paper  (client)  Skullduggery
--
-- THE TOUR'S LOOK: A CASE FILE (2026-12-06, the user: "I don't know why I'm not liking it... ideally
-- I want it like the screenshots but with Skullduggery"). Their three references: a western
-- detective game (cream parchment dialogue under a dark name tab, cream menu cards with thin ink
-- borders, ink-drawn portraits), a "MURDER MYSTERY" title in ransom-note letters cut from
-- newspapers, and flat black-and-white icons. The DevForum thread they sent ("Unique or good
-- looking ui") says the good-looking Roblox UIs are drawn to fit their game's genre and colours;
-- Creator Docs (UI and UX design) ask for one consistent set of shapes, colours and fonts, read
-- first and pretty second. So every part of the tour's screen is built from these few pieces, out
-- of plain frames (no uploaded images: the user uploads assets themselves):
--   * Paper.sheet   a cream card with an ink outline and a thin printed inner border
--   * Paper.board   the same in dark ink, for the clock and anything urgent
--   * Paper.tab     a dark name tab sitting on a card's top edge ("THE CURATOR")
--   * Paper.ransom  big words in RANSOM-NOTE LETTERS: every letter its own scrap of paper, its own
--                   typeface, tilted. The same word always comes out the same (seeded by the word).
--   * Paper.storkHead  the Curator's face, live, in a round ink frame (as Monster Delivery's boss
--                   speaks in its tutorial), so everyone knows who's talking
-- Words: Oswald for labels (condensed capitals, like the reference's tabs), Merriweather for what
-- people read (a sturdy serif, like the reference's dialogue).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local StorkRig = require(ReplicatedStorage.Shared.util.StorkRig)
local Focus = require(script.Parent.Parent.Parent.ui.Focus)
local Keys = require(script.Parent.Parent.Parent.ui.Keys)

local Paper = {}

-- the colours (the references': parchment, newsprint, ink, a dried-blood red)
Paper.PAPER = Color3.fromHex("#EFE4CB")
Paper.NEWS = Color3.fromHex("#C9C2B2")
Paper.WHITE = Color3.fromHex("#FBF7EE")
Paper.INK = Color3.fromHex("#1C1713")
Paper.BLOOD = Color3.fromHex("#B3242F")
Paper.MUSTARD = Color3.fromHex("#D9A93A")
Paper.FADED = Color3.fromHex("#6B5E4E") -- ink's light words on paper
Paper.KRAFT = Color3.fromHex("#C99A5B") -- a manila case folder
Paper.KRAFT_DARK = Color3.fromHex("#9C7240")
Paper.CORK = Color3.fromHex("#B5875A") -- the suspect board
Paper.TYPE = Font.fromEnum(Enum.Font.SpecialElite) -- typewriter, for labels typed on a card
Paper.HAND = Font.fromEnum(Enum.Font.PermanentMarker) -- a detective's marker

local function bold(e: Enum.Font): Font
	return Font.new(Font.fromEnum(e).Family, Enum.FontWeight.Bold)
end
Paper.LABEL = bold(Enum.Font.Oswald)
Paper.BODY = bold(Enum.Font.Merriweather)

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	for k, v in props do
		(o :: any)[k] = v
	end
	if parent then
		o.Parent = parent
	end
	return o
end
Paper.make = make

-- (`plain`: no inner border. The border is a child frame, so a card that lays out or pads its
-- children has none: a layout would place it, a padding would shrink it)
local function card(
	fill: Color3,
	line: Color3,
	parent: Instance,
	props: { [string]: any },
	plain: boolean?
): Frame
	local f = make("Frame", {
		BackgroundColor3 = fill,
		BorderSizePixel = 0,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 3) }, f)
	make("UIStroke", {
		Name = "Edge",
		Color = Paper.INK,
		Thickness = 2.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, f)
	-- the printed inner border
	if plain then
		for k, v in props do
			(f :: any)[k] = v
		end
		return f
	end
	local inner = make("Frame", {
		Name = "Inner",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -8, 1, -8),
		BackgroundTransparency = 1,
		ZIndex = 0,
	}, f)
	make("UIStroke", {
		Color = line,
		Thickness = 1,
		Transparency = 0.45,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, inner)
	for k, v in props do
		(f :: any)[k] = v
	end
	return f
end

-- a cream card
function Paper.sheet(parent: Instance, props: { [string]: any }, plain: boolean?): Frame
	return card(Paper.PAPER, Paper.INK, parent, props, plain)
end

-- a dark ink card
function Paper.board(parent: Instance, props: { [string]: any }, plain: boolean?): Frame
	return card(Paper.INK, Paper.PAPER, parent, props, plain)
end

-- a manila case folder
function Paper.folder(parent: Instance, props: { [string]: any }): Frame
	return card(Paper.KRAFT, Paper.KRAFT_DARK, parent, props)
end

-- words on a card
function Paper.words(parent: Instance, props: { [string]: any }): TextLabel
	local l = make("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = Paper.BODY,
		TextColor3 = Paper.INK,
		TextSize = 18,
		RichText = true,
	}, parent)
	for k, v in props do
		(l :: any)[k] = v
	end
	return l
end

-- a dark name tab on the top edge of `parent`
function Paper.tab(parent: Instance, text: string): (Frame, TextLabel)
	local t = make("Frame", {
		Name = "Tab",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 22),
		BackgroundColor3 = Paper.INK,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 2) }, t)
	make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, t)
	local l = Paper.words(t, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		FontFace = Paper.LABEL,
		TextSize = 14,
		TextColor3 = Paper.PAPER,
		Text = text,
		ZIndex = 3,
	})
	return t, l
end

------------------------------------------------------------------------------------ ransom letters

-- the typefaces a ransom note's letters are cut from (all Roblox fonts). Only ones whose every
-- capital reads at a glance: the blackletter (GrenzeGotisch) and the calligraphic (Fondamento)
-- went (2026-12-06, the user: "especially the E. You can't tell what letter it is")
local CUTS = {
	bold(Enum.Font.Bodoni),
	bold(Enum.Font.Garamond),
	bold(Enum.Font.Antique),
	bold(Enum.Font.SpecialElite),
	bold(Enum.Font.Oswald),
	bold(Enum.Font.Merriweather),
	bold(Enum.Font.SourceSans),
}

-- the scraps: paper colour, then the letter's colour on it
local PLAIN = {
	{ Paper.PAPER, Paper.INK },
	{ Paper.WHITE, Paper.INK },
	{ Paper.NEWS, Paper.INK },
	{ Paper.INK, Paper.PAPER },
	{ Paper.PAPER, Paper.BLOOD },
	{ Paper.BLOOD, Paper.WHITE },
}
-- a murderous word: more red and black
local BLOODY = {
	{ Paper.BLOOD, Paper.WHITE },
	{ Paper.INK, Paper.BLOOD },
	{ Paper.INK, Paper.PAPER },
	{ Paper.PAPER, Paper.BLOOD },
	{ Paper.WHITE, Paper.INK },
}
-- the murderer's win, all red (the fifteenth pass, 2026-12-07; the user: "maybe the murderer wins
-- can also be fully red"): every scrap a red, its letter white, cream or ink
Paper.RED_DEEP = Color3.fromHex("#6E141B")
Paper.RED_HI = Color3.fromHex("#E0323F")
local RED = {
	{ Paper.BLOOD, Paper.WHITE },
	{ Paper.RED_DEEP, Paper.PAPER },
	{ Paper.RED_HI, Paper.WHITE },
	{ Paper.BLOOD, Paper.INK },
	{ Paper.RED_DEEP, Paper.RED_HI },
}

-- a window's name, bright (the user, 2026-12-08, of the shop's SHOP in cream and grey scraps: "the
-- colour of the text feels a bit bland"): scraps in the shop's own tab colours, so the title
-- matches the tabs under it, with a paper or ink scrap between
local BRIGHT = {
	{ Paper.BLOOD, Paper.WHITE },
	{ Color3.fromHex("#E8B52E"), Paper.INK },
	{ Color3.fromHex("#3C8A4C"), Paper.WHITE },
	{ Color3.fromHex("#2F6DB0"), Paper.WHITE },
	{ Color3.fromHex("#7A4BB3"), Paper.WHITE },
	{ Color3.fromHex("#C8691E"), Paper.WHITE },
	{ Paper.INK, Paper.PAPER },
	{ Paper.WHITE, Paper.BLOOD },
}

local function seedOf(text: string): number
	local h = 7
	for i = 1, #text do
		h = (h * 31 + string.byte(text, i)) % 2147483647
	end
	return h
end

export type Ransom = { frame: Frame, set: (text: string, bloody: (boolean | string)?) -> () }

-- RANSOM-NOTE WORDS, `height` px tall at scale 1, centred in `parent` (`props` set the holder's
-- place). `set` cuts new letters: plain, `bloody` (more red and black), "red" (all red) or
-- "bright" (a window's name, in the tabs' colours). Two scraps side by side are never alike.
function Paper.ransom(parent: Instance, height: number, props: { [string]: any }): Ransom
	local holder = make("Frame", {
		Name = "Ransom",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, height),
		BackgroundTransparency = 1,
	}, parent)
	for k, v in props do
		(holder :: any)[k] = v
	end
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, math.max(1, height * 0.04)),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, holder)
	local current = ""
	local function set(text: string, bloody: (boolean | string)?)
		local key = text
			.. (
				if bloody == "red"
					then "!!"
					elseif bloody == "bright" then "*"
					elseif bloody then "!"
					else ""
			)
		if key == current then
			return
		end
		current = key
		for _, c in holder:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local rng = Random.new(seedOf(key))
		local scraps = if bloody == "red"
			then RED
			elseif bloody == "bright" then BRIGHT
			elseif bloody then BLOODY
			else PLAIN
		local n = 0
		local last = 0
		for _, code in utf8.codes(string.upper(text)) do
			n += 1
			local ch = utf8.char(code)
			if ch == " " then
				make("Frame", {
					LayoutOrder = n,
					Size = UDim2.fromOffset(height * 0.3, height),
					BackgroundTransparency = 1,
				}, holder)
				continue
			end
			local pick = rng:NextInteger(1, if last > 0 then #scraps - 1 else #scraps)
			if last > 0 and pick >= last then
				pick += 1
			end
			last = pick
			local scrap = scraps[pick]
			-- (each scrap a little shorter or taller, but the letter always fills most of it: a
			-- letter shrunk to 60% of a short scrap was too small to read)
			local tall = height * rng:NextNumber(0.84, 1)
			local piece = make("Frame", {
				LayoutOrder = n,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, tall),
				BackgroundColor3 = scrap[1],
				BorderSizePixel = 0,
				-- (never tilted, as it was until 2026-12-07: Roblox draws a tilted word without
				-- smoothing, fuzzy; the cut-out look is the uneven heights, papers and faces)
			}, holder)
			make("UIStroke", {
				Color = Paper.INK,
				Thickness = 1,
				Transparency = 0.35,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}, piece)
			make("UIPadding", {
				PaddingLeft = UDim.new(0, tall * rng:NextNumber(0.08, 0.16)),
				PaddingRight = UDim.new(0, tall * rng:NextNumber(0.08, 0.16)),
			}, piece)
			make("TextLabel", {
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromScale(0, 1),
				BackgroundTransparency = 1,
				FontFace = CUTS[rng:NextInteger(1, #CUTS)],
				TextSize = tall * rng:NextNumber(0.88, 0.95),
				TextColor3 = scrap[2],
				Text = ch,
			}, piece)
		end
	end
	return { frame = holder, set = set }
end

-- A RUBBER STAMP: red letters in a double red box, the ink a little uneven (square: a tilted
-- stamp's words were fuzzy)
function Paper.stamp(parent: Instance, text: string, props: { [string]: any }, ink: Color3?): Frame
	local colour = ink or Paper.BLOOD
	local f = make("Frame", {
		Name = "Stamp",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 40),
		BackgroundTransparency = 1,
	}, parent)
	for k, v in props do
		(f :: any)[k] = v
	end
	make("UIStroke", {
		Color = colour,
		Thickness = 3,
		Transparency = 0.1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, f)
	make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, f)
	local inner = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 18, 1, -8),
		BackgroundTransparency = 1,
	}, f)
	make("UIStroke", {
		Color = colour,
		Thickness = 1.5,
		Transparency = 0.25,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, inner)
	local words = Paper.words(f, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		FontFace = bold(Enum.Font.Oswald),
		TextSize = f.Size.Y.Offset * 0.72,
		TextColor3 = colour,
		TextTransparency = 0.1,
		Text = text,
	})
	-- (uneven ink: a gradient that thins it in patches)
	make("UIGradient", {
		Rotation = 70,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.35, 0.25),
			NumberSequenceKeypoint.new(0.55, 0),
			NumberSequenceKeypoint.new(0.8, 0.3),
			NumberSequenceKeypoint.new(1, 0.05),
		}),
	}, words)
	return f
end

Paper.THUD = "rbxassetid://134410911353980" -- a rubber stamp coming down

function Paper.thud(speed: number?, volume: number?)
	local s = Instance.new("Sound")
	s.SoundId = Paper.THUD
	s.Volume = volume or 1.3
	s.PlaybackSpeed = speed or 1
	s.Parent = game:GetService("SoundService")
	s:Play()
	game:GetService("Debris"):AddItem(s, 2)
end

-- STAMPED: `f` (a Paper.stamp) comes down hard from big and faint, lands with a thud and a little
-- squash, the way a rubber stamp hits paper (the user, 2026-12-10: "like a stamp... Don't just
-- glow"). `size` is its resting scale.
function Paper.slam(f: GuiObject, size: number?, quiet: boolean?)
	local rest = size or 1
	local u = f:FindFirstChild("Slam") :: UIScale?
	if u == nil then
		u = make("UIScale", { Name = "Slam" }, f)
	end
	local scale = u :: UIScale
	scale.Scale = rest * 2.6
	local down = TweenService:Create(
		scale,
		TweenInfo.new(0.17, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ Scale = rest * 0.92 }
	)
	down.Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed then
			TweenService:Create(
				scale,
				TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Scale = rest }
			):Play()
		end
	end)
	down:Play()
	if not quiet then
		task.delay(0.15, Paper.thud, 1, 1.3)
	end
end

-- THE GAME'S OWN SKULL, live in 3D: the skeleton everyone plays (ReplicatedStorage.Characters.
-- Skeleton), its head framed, turning slowly to and fro
function Paper.skullView(parent: GuiObject, background: Color3?): ViewportFrame
	local vp = make("ViewportFrame", {
		Name = "Skull",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = if background then 0 else 1,
		BackgroundColor3 = background or Paper.INK,
		Ambient = Color3.fromRGB(150, 140, 130),
		LightColor = Color3.fromRGB(255, 244, 225),
		LightDirection = Vector3.new(-0.5, -0.6, -1),
	}, parent)
	local cam = make("Camera", { FieldOfView = 24 }, vp)
	vp.CurrentCamera = cam
	local folder = ReplicatedStorage:FindFirstChild("Characters")
	local skeleton = folder and folder:FindFirstChild("Skeleton")
	if skeleton == nil then
		return vp
	end
	local model = skeleton:Clone() :: Model
	for _, d in model:GetDescendants() do
		if d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			-- (no arms: the idle's raised hand would cover the jaw)
			local n = string.lower(d.Name)
			if string.find(n, "arm") or string.find(n, "hand") or string.find(n, "finger") then
				d.Transparency = 1
			end
		end
	end
	model:PivotTo(CFrame.new())
	model.Parent = vp
	local head = model:FindFirstChild("Head") :: BasePart?
	if head == nil then
		return vp
	end
	local at = head.Position
	local turning = RunService.RenderStepped:Connect(function()
		if not vp.Visible or not parent.Visible or vp.Parent == nil then
			return
		end
		local turn = math.sin(os.clock() * 0.7) * 0.45
		local front = head.CFrame.LookVector
		local look = (CFrame.Angles(0, turn, 0) * CFrame.new(Vector3.zero, front)).LookVector
		cam.CFrame = CFrame.lookAt(at + look * 5.2 + Vector3.new(0, 0.25, 0), at)
	end)
	vp.Destroying:Connect(function()
		turning:Disconnect()
	end)
	return vp
end

-- A GUEST'S FACE: their own skull in their bone colour, not their Roblox avatar (the user,
-- 2026-12-07: "you showing the people's user avatars. I don't know who those are. I'm playing with
-- skeletons"). A still copy of the skull's pieces in a ViewportFrame filling `parent`, nothing that
-- runs; seen from the front, a little to one side; faded when not `lit`. (The ghosts' lineup.)
local SKULL = {
	Head = true,
	HeadOutline = true,
	Jaw = true,
	JawOutline = true,
	JawTeeth = true,
	Teeth = true,
	SocketsDark = true,
	EyeGlow = true,
}
function Paper.portrait(parent: GuiObject, m: Model, lit: boolean?): ViewportFrame?
	local head = m:FindFirstChild("Head") :: BasePart?
	if head == nil then
		return nil
	end
	local vp = make("ViewportFrame", {
		Name = "Portrait",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ImageTransparency = if lit == false then 0.5 else 0,
		Ambient = Color3.fromHex("#9A8F80"),
		LightColor = Color3.fromHex("#FFF1D6"),
		LightDirection = Vector3.new(-0.4, -0.6, -1),
		ZIndex = 2,
	}, parent)
	local box = Instance.new("Model")
	local base = head.CFrame
	for _, part in m:GetChildren() do
		if part:IsA("BasePart") and SKULL[part.Name] then
			local was = part.Archivable
			part.Archivable = true
			local copy = part:Clone()
			part.Archivable = was
			for _, d in copy:GetChildren() do
				d:Destroy()
			end
			copy.Anchored = true
			copy.LocalTransparencyModifier = 0
			copy.CFrame = base:ToObjectSpace(part.CFrame)
			copy.Parent = box
		end
	end
	box.Parent = vp
	local cam = make("Camera", { FieldOfView = 30 }, vp)
	vp.CurrentCamera = cam
	local cf, size = box:GetBoundingBox()
	local away = size.Magnitude / (2 * math.tan(math.rad(15))) * 0.95
	-- (a model faces -Z)
	cam.CFrame = CFrame.lookAt(cf.Position + Vector3.new(0.35, 0.12, -1).Unit * away, cf.Position)
	return vp
end

------------------------------------------------------------------------------- the Curator's face

-- the boss stork's head, live and idling, filling `parent` in a round ink frame
function Paper.storkHead(parent: GuiObject): ViewportFrame?
	local vp = make("ViewportFrame", {
		Name = "Stork",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Paper.NEWS,
		Ambient = Color3.fromRGB(200, 200, 200),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(-0.4, -1, -0.6),
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, vp)
	make("UIStroke", {
		Color = Paper.INK,
		Thickness = 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, vp)
	local world = make("WorldModel", {}, vp)
	local cam = make("Camera", { FieldOfView = 30 }, vp)
	vp.CurrentCamera = cam
	local ok, rig = pcall(StorkRig.new, "StorkBoss")
	if not ok then
		return vp
	end
	rig.Model.Parent = world
	rig:moveTo(CFrame.new())
	pcall(function()
		rig:play("Idle")
	end)
	local head = rig.Model:FindFirstChild("Head", true) :: any
	RunService.RenderStepped:Connect(function()
		if not vp.Visible or head == nil or not parent.Visible then
			return
		end
		local at = (if head:IsA("Bone") then head.WorldPosition else head.Position)
			+ Vector3.new(0, 0.3, 0)
		cam.CFrame = CFrame.lookAt(at + Vector3.new(0.8, 0.4, -6.2), at)
	end)
	return vp
end

-- A SHOT'S STAR, put at a muzzle for a blink (the winners' cuts, and your own gun in the dark)
function Paper.flash(parent: Instance, size: number, z: number): Frame
	local flash = make("Frame", {
		Name = "Flash",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(1, 1),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = z,
	}, parent)
	for i = 0, 7 do
		local long = (if i % 2 == 0 then 380 else 240) * size
		local ray = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(long, 26 * size),
			Rotation = i * 22.5,
			BackgroundColor3 = Color3.fromHex("#FFE27A"),
			BorderSizePixel = 0,
			ZIndex = z,
		}, flash)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, ray)
		make("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.5, 0),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}, ray)
	end
	make(
		"UICorner",
		{ CornerRadius = UDim.new(1, 0) },
		make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(100 * size, 100 * size),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			ZIndex = z + 1,
		}, flash)
	)
	return flash
end

------------------------------------------------------------------------------ windows of paper

-- A TORN FOOT under `parent`: teeth of `colour` hanging off its bottom edge (squares turned on their
-- corners: no words on them, so turning them blurs nothing), enough for `width` px. The result
-- slip's foot (Night/hud), for any sheet.
function Paper.torn(parent: GuiObject, colour: Color3, width: number, tooth: number?): Frame
	local t = tooth or 14
	local teeth = make("Frame", {
		Name = "Torn",
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, t * 0.72),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	}, parent)
	for k = 0, math.ceil(width / t) do
		make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(k * t + t / 2, 0),
			Size = UDim2.fromOffset(t, t),
			Rotation = 45,
			BackgroundColor3 = colour,
			BorderSizePixel = 0,
		}, teeth)
	end
	return teeth
end

-- the window's paper, a shade darker at its foot (lit from above)
Paper.PAPER_LOW = Color3.fromHex("#E6D6B4")

-- A WINDOW OF PAPER (the fifteenth pass, 2026-12-07; the user: "can you make it look like the
-- paper, like the one that tells you at the end of the game? I really like that one, and I think
-- we should do it for all the rest of these as well"): the result slip as big as a window. Cream
-- paper with no outline, a hard shadow under it, a printed hairline inside its edge and a jagged
-- torn foot; its name in ransom letters across its top edge (put there by whoever builds it).
-- `width` is its width in px (for the teeth). Returns the holder (place and size it) and the sheet
-- (put things in it). Nothing clips: what pokes out over its edges shows.
function Paper.window(parent: Instance, props: { [string]: any }, width: number): (Frame, Frame)
	local holder = make("Frame", { BackgroundTransparency = 1 }, parent)
	for k, v in props do
		(holder :: any)[k] = v
	end
	make("Frame", {
		Name = "Shadow",
		Position = UDim2.fromOffset(8, 10),
		Size = UDim2.new(1, 0, 1, 7),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		ZIndex = 0,
	}, holder)
	local sheet = make("Frame", {
		Name = "Panel",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 1,
	}, holder)
	make(
		"UIGradient",
		{ Rotation = 90, Color = ColorSequence.new(Paper.PAPER, Paper.PAPER_LOW) },
		sheet
	)
	local hairline = make("Frame", {
		Name = "Hairline",
		Position = UDim2.fromOffset(9, 9),
		Size = UDim2.new(1, -18, 1, -18),
		BackgroundTransparency = 1,
		ZIndex = 0,
	}, sheet)
	make("UIStroke", { Color = Paper.INK, Thickness = 1, Transparency = 0.72 }, hairline)
	Paper.torn(sheet, Paper.PAPER_LOW, width)
	return holder, sheet
end

-- a close button on paper: an ink square with a cream X
-- ONE X, EVERY WINDOW (2026-12-17; the user: "same X button everywhere: same position, same size...
-- muscle memory", the invite's looked bigger): each window shrinks to fit the screen by its own
-- amount (Gallery.fit, a UIScale), so the same 44 px came out bigger on a small window. The X is
-- sized and placed in the SCREEN's terms instead: CLOSE px square and CLOSE_IN px in from its
-- window's top-left corner, at the size the shop window is drawn on this screen, whatever the
-- window's own shrink.
Paper.CLOSE = 44
Paper.CLOSE_IN = 18
local CLOSE_REF = Vector2.new(880, 720) -- the shop window as Gallery.fit fits it (Shop: 840 x 620)

-- every UIScale from `o` up, multiplied
local function shrinkOf(o: Instance): number
	local s, a = 1, o :: Instance?
	while a do
		local u = a:FindFirstChildOfClass("UIScale")
		if u then
			s *= u.Scale
		end
		a = a.Parent
	end
	return s
end

-- (`corner`: where its own top-left corner sits instead, in the window's units, to line up with
-- what's under it)
function Paper.close(
	parent: Instance,
	props: { [string]: any },
	onClose: () -> (),
	corner: Vector2?
): TextButton
	local b = make("TextButton", {
		Name = "Close",
		Size = UDim2.fromOffset(Paper.CLOSE, Paper.CLOSE),
		-- (red, every window's: the user, 2026-12-17, "the X buttons on all of these should be red,
		-- not black, because that's not intuitive")
		BackgroundColor3 = Paper.BLOOD,
		BorderSizePixel = 0,
		AutoButtonColor = true,
		FontFace = Paper.LABEL,
		TextSize = 24,
		TextColor3 = Paper.PAPER,
		Text = "X",
	}, parent)
	for k, v in props do
		(b :: any)[k] = v
	end
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
	b.Activated:Connect(onClose)
	-- (a controller: this window's buttons are picked by themselves, and B is the X)
	Focus.add({ parent }, { back = onClose })
	Keys.glyph(b, Enum.KeyCode.ButtonB, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromScale(0.7, 0.7),
		ZIndex = (b.ZIndex :: number) + 1,
	})
	-- (in the screen's terms: see Paper.CLOSE)
	local function place()
		local cam = workspace.CurrentCamera
		if cam == nil then
			return
		end
		local v = cam.ViewportSize
		local ref =
			math.clamp(math.min((v.Y - 60) / CLOSE_REF.Y, (v.X - 40) / CLOSE_REF.X), 0.45, 1)
		-- (a thumb's size on a phone, not the 20 px its windows' shrink would make it)
		local phone = v.Y < 500
		if phone then
			ref = 0.72
		end
		local k = ref / math.max(shrinkOf(parent), 0.01)
		b.AnchorPoint = Vector2.zero
		b.Size = UDim2.fromOffset(Paper.CLOSE * k, Paper.CLOSE * k)
		local into = (if phone then 11 else Paper.CLOSE_IN) * k
		b.Position = if corner
			then UDim2.fromOffset(corner.X, corner.Y)
			else UDim2.fromOffset(into, into)
		b.TextSize = math.floor(24 * k + 0.5)
	end
	place()
	-- (again once the windows have fitted themselves to a new screen size, or it's moved)
	local conn = workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		task.defer(place)
	end)
	b.AncestryChanged:Connect(function(_, p)
		if p == nil then
			conn:Disconnect()
		else
			task.defer(place)
		end
	end)
	task.defer(place)
	return b
end

----------------------------------------------------------------------------- the doubloons' bar

Paper.COIN = "rbxassetid://75613452081989" -- the doubloon (config/LobbyLayout.DoubloonIcon)
Paper.GREEN = Color3.fromHex("#2E9E4E")
Paper.GREEN_HI = Color3.fromHex("#45BF66")
local GOLD_TOP = Color3.fromHex("#FCE6A6")
local GOLD = Color3.fromHex("#E3AE3A")
local GOLD_LOW = Color3.fromHex("#A06A16")

-- a shine across the top of a face: white, fading out downward
local function gloss(face: GuiObject, radius: number, strength: number)
	local g = make("Frame", {
		Name = "Gloss",
		Position = UDim2.fromOffset(3, 3),
		Size = UDim2.new(1, -6, 0.42, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, face)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, g)
	make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(strength, 0.95) }, g)
	return g
end
Paper.gloss = gloss

-- YOUR DOUBLOONS, WITH A SHINE (the user, 2026-12-07, of Murder Mystery 2's gold bar: "just look
-- how like way more nicer theirs is than ours... give our currency like a bit of a shine"): a gold
-- bar lit from above, with a hard ink edge; the doubloon big over its left end; the count in chunky
-- white with an ink outline; a green + beside it (`onPlus`: the shop's DOUBLOONS). Every few
-- seconds a glint runs along the bar and a star winks on the coin. Drawn 46 px tall. Returns the
-- holder (place and size it) and its number.
function Paper.purse(
	parent: Instance,
	props: { [string]: any },
	onPlus: (() -> ())?,
	-- another money's (the event's canes): its bar's three colours, and its picture on the end
	look: { top: Color3, mid: Color3, low: Color3, draw: (Frame) -> () }?
): (Frame, TextLabel)
	local holder = make("Frame", {
		Name = "Purse",
		Size = UDim2.fromOffset(210, 46),
		BackgroundTransparency = 1,
	}, parent)
	for k, v in props do
		(holder :: any)[k] = v
	end
	local plusW = if onPlus then 44 else 0
	local bar = make("Frame", {
		Name = "Bar",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 20, 0.5, 0),
		Size = UDim2.new(1, -20 - plusW, 0, 36),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 1,
	}, holder)
	make("UICorner", { CornerRadius = UDim.new(0, 7) }, bar)
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, if look then look.top else GOLD_TOP),
			ColorSequenceKeypoint.new(0.45, if look then look.mid else GOLD),
			ColorSequenceKeypoint.new(1, if look then look.low else GOLD_LOW),
		}),
	}, bar)
	make("UIStroke", {
		Color = Paper.INK,
		Thickness = 2.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, bar)
	gloss(bar, 5, 0.4)
	-- the glint: a slanted streak of light (a gradient's band: nothing rotated), run along now and then
	local glint = make("Frame", {
		Name = "Glint",
		Position = UDim2.fromOffset(-70, 0),
		Size = UDim2.new(0, 60, 1, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, bar)
	make("UIGradient", {
		Rotation = 25,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.38, 1),
			NumberSequenceKeypoint.new(0.5, 0.2),
			NumberSequenceKeypoint.new(0.62, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, glint)
	local count = make("TextLabel", {
		Name = "Count",
		Position = UDim2.fromOffset(30, 0),
		Size = UDim2.new(1, -40, 1, 0),
		BackgroundTransparency = 1,
		FontFace = Paper.LABEL,
		TextSize = 25,
		TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "0",
		ZIndex = 3,
	}, bar)
	make("UIStroke", { Color = Paper.INK, Thickness = 2 }, count)
	local coin = make("ImageLabel", {
		Name = "Coin",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 22, 0.5, 0),
		-- (big over the bar's end, as MM2's: the picture has a wide empty margin round the coin)
		Size = UDim2.fromOffset(80, 80),
		BackgroundTransparency = 1,
		Image = if look then "" else Paper.COIN,
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 2,
	}, holder)
	if look then
		look.draw(coin)
	end
	-- the star that winks on the coin's rim
	local star = make("Frame", {
		Name = "Star",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.74, 0.24),
		Size = UDim2.fromOffset(18, 18),
		BackgroundTransparency = 1,
	}, coin)
	local wink = make("UIScale", { Scale = 0 }, star)
	for _, s in { { 3, 18 }, { 18, 3 } } do
		local ray = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(s[1], s[2]),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
		}, star)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, ray)
	end
	if onPlus then
		local plus = make("TextButton", {
			Name = "Plus",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(1, 0.5),
			Size = UDim2.fromOffset(38, 38),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			AutoButtonColor = true,
			Text = "",
			ZIndex = 1,
		}, holder)
		make("UICorner", { CornerRadius = UDim.new(0, 7) }, plus)
		make(
			"UIGradient",
			{ Rotation = 90, Color = ColorSequence.new(Paper.GREEN_HI, Paper.GREEN) },
			plus
		)
		make("UIStroke", {
			Color = Paper.INK,
			Thickness = 2.5,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, plus)
		gloss(plus, 5, 0.55)
		for _, s in { { 20, 6 }, { 6, 20 } } do
			local arm = make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(s[1], s[2]),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
			}, plus)
			make("UICorner", { CornerRadius = UDim.new(0, 2) }, arm)
			make("UIStroke", { Color = Paper.INK, Thickness = 1, Transparency = 0.5 }, arm)
		end
		plus.Activated:Connect(onPlus)
	end
	-- the shine, every few seconds while it's on screen
	task.spawn(function()
		local rng = Random.new()
		task.wait(rng:NextNumber(0.5, 2))
		while holder.Parent do
			if holder.AbsoluteSize.X > 0 then
				glint.Position = UDim2.fromOffset(-70, 0)
				TweenService:Create(
					glint,
					TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
					{ Position = UDim2.new(1, 10, 0, 0) }
				):Play()
				task.delay(0.15, function()
					TweenService
						:Create(wink, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 })
						:Play()
					task.delay(0.32, function()
						TweenService:Create(wink, TweenInfo.new(0.25), { Scale = 0 }):Play()
					end)
				end)
			end
			task.wait(3.6)
		end
	end)
	return holder, count
end

-- A BUTTON THAT ASKS TO BE PRESSED (the user, 2026-12-19, of the Skull Club's strip: "it's not
-- attractive at all... I couldn't tell it was something that was supposed to be clickable"; and of
-- the private server's link: "has to also glow to entice people"): the purse's gold bar lit from
-- above with a hard ink edge and its glint running along now and then, a soft gold glow round it,
-- and a ring of light pulsing out from its edge every second and a half; bigger under the pointer.
-- `coin`: the doubloon big over its left end, as on the purse. Returns the button (place and size
-- it) and its words.
function Paper.shiny(
	parent: Instance,
	props: { [string]: any },
	text: string,
	coin: boolean?
): (TextButton, TextLabel)
	local b = make("TextButton", {
		Name = "Shiny",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		AutoButtonColor = true,
		Text = "",
	}, parent)
	for k, v in props do
		(b :: any)[k] = v
	end
	local grow = make("UIScale", {}, b)
	make("UICorner", { CornerRadius = UDim.new(0, 7) }, b)
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, GOLD_TOP),
			ColorSequenceKeypoint.new(0.45, GOLD),
			ColorSequenceKeypoint.new(1, GOLD_LOW),
		}),
	}, b)
	make("UIStroke", {
		Color = Paper.INK,
		Thickness = 2.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, b)
	-- the glow round it, and the ring that pulses out (frames behind it, its size)
	local function halo(thickness: number, transparency: number): UIStroke
		local f = make("Frame", {
			Name = "Glow",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, 6, 1, 6),
			BackgroundTransparency = 1,
			ZIndex = 0,
		}, b)
		make("UICorner", { CornerRadius = UDim.new(0, 10) }, f)
		return make("UIStroke", {
			Color = Color3.fromHex("#FFD66B"),
			Thickness = thickness,
			Transparency = transparency,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, f)
	end
	halo(4, 0.45)
	local ring = halo(0, 1)
	-- (the face clipped round, for the glint: the button itself can't clip, its glow is outside it)
	local face = make("Frame", {
		Name = "Face",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 2,
	}, b)
	make("UICorner", { CornerRadius = UDim.new(0, 7) }, face)
	gloss(face, 5, 0.4)
	local glint = make("Frame", {
		Name = "Glint",
		Position = UDim2.fromOffset(-70, 0),
		Size = UDim2.new(0, 60, 1, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 2,
	}, face)
	make("UIGradient", {
		Rotation = 25,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.38, 1),
			NumberSequenceKeypoint.new(0.5, 0.2),
			NumberSequenceKeypoint.new(0.62, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, glint)
	local left = if coin then 46 else 8
	local words = make("TextLabel", {
		Name = "Words",
		Position = UDim2.fromOffset(left, 0),
		Size = UDim2.new(1, -left - 8, 1, 0),
		BackgroundTransparency = 1,
		FontFace = Paper.LABEL,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		Text = text,
		ZIndex = 3,
	}, b)
	make("UITextSizeConstraint", { MaxTextSize = 26 }, words)
	make("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, words)
	make("UIStroke", { Color = Paper.INK, Thickness = 2 }, words)
	if coin then
		make("ImageLabel", {
			Name = "Coin",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, 20, 0.5, 0),
			-- (the purse's size for its height: the picture has a wide empty margin)
			Size = UDim2.fromOffset(92, 92),
			BackgroundTransparency = 1,
			Image = Paper.COIN,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 4,
		}, b)
	end
	local POP = TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	b.MouseEnter:Connect(function()
		TweenService:Create(grow, POP, { Scale = 1.06 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(grow, POP, { Scale = 1 }):Play()
	end)
	-- the pulse and the glint, while it's on screen
	task.spawn(function()
		local beat = 0
		while b.Parent do
			if b.AbsoluteSize.X > 0 and b.Visible then
				ring.Thickness, ring.Transparency = 2, 0.15
				TweenService:Create(
					ring,
					TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ Thickness = 12, Transparency = 1 }
				):Play()
				beat += 1
				if beat % 2 == 1 then
					glint.Position = UDim2.fromOffset(-70, 0)
					TweenService:Create(
						glint,
						TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
						{ Position = UDim2.new(1, 10, 0, 0) }
					):Play()
				end
			end
			task.wait(1.5)
		end
	end)
	return b, words
end

return Paper
