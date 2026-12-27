--!strict
-- Night/reveal  (client)  Skullduggery
--
-- THE ROLE CARD (the user, 2026-12-06 night: "the selection for you are an innocent, you're a
-- murderer, that one should be like more... some games I see they do cards. They flip a card").
-- When your role arrives (services/Night's "roles" stage, the Curator quiet meanwhile):
--   1. the screen dims; a shut case file rises into the middle and shivers, faster and faster. It
--      LOOKS LIKE A FILE (the user, 2026-12-10: "it doesn't quite look like a file yet. Just have
--      it look like a file"): a manila folder, its back cover's tab sticking up top left
--      (CONFIDENTIAL), the papers inside peeking out over the front cover's top edge, and on the
--      front a typed label, a photo paper-clipped on and SKULLDUGGERY stamped in red; a shine
--      sweeping across it
--   2. it FLIPS OPEN with a snap: the open folder, its tab, and the page inside: YOU ARE THE
--      MURDERER (red, a deep boom) or YOU ARE A GUEST (gold, a sting), rays of that colour turning
--      behind it. The page shows your own skeleton, your bone colour and one line of what to do
--   3. a fixed time to read it (Werewolf Club's advice: a set window, not one that ends early),
--      then the card shrinks into your role's badge in the top-left corner (Night/hud), so you see
--      where your role lives from then on
-- Sounds: "card_flip" (Freesound, via the Creator Store), Pro Sound Effects "Deep Hits Big
-- Reverberant Booms Rumbling Tail 2", APM "Pocket Ghost - Sting 2". Sources:
-- docs/skeleton/murder-tour.md, "Fourth pass".

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local AudioBus = require(ReplicatedStorage.Shared.util.AudioBus)
local Config = require(ReplicatedStorage.Shared.config.Night)
local Maps = require(ReplicatedStorage.Shared.config.Maps)
local Bones = require(ReplicatedStorage.Shared.util.Bones)
local Keys = require(script.Parent.Parent.Parent.ui.Keys)
local Paper = require(script.Parent.paper)
local UiFont = require(ReplicatedStorage.Shared.util.UiFont)
local S = require(script.Parent.state)
local Shot = require(script.Parent.Parent.Parent.ui.Shot)

local Reveal = {}

local player = Players.LocalPlayer

local CARD_W, CARD_H = 300, 420 -- px at scale 1
local RED = Paper.BLOOD

-- the beats, in seconds from the role's arrival (the "roles" stage is Config.Opening.roles long)
local RISE = 0.55 -- the card rises in
local SHIVER = 1.0 -- it shivers, face down
local READ = 3.4 -- the face, to read
local FLY = 0.5 -- into the badge

local SOUND = {
	flip = { id = "rbxassetid://3456145589", volume = 1.3 }, -- "card_flip"
	boom = { id = "rbxassetid://9125484367", volume = 0.9, cut = 2.6 }, -- the murderer's
	sting = { id = "rbxassetid://9042321568", volume = 0.7, cut = 3.2 }, -- a guest's
}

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

local function colourOf(name: string): Color3
	for _, c in Config.BoneColours do
		if c.name == name then
			return Color3.fromHex(c.hex)
		end
	end
	return Paper.WHITE
end

-- your own skeleton for the card's face: a copy of your character, nothing that runs in it
local function portrait(view: ViewportFrame): Model?
	local c = player.Character
	if c == nil then
		return nil
	end
	local was = c.Archivable
	c.Archivable = true
	local ok, copy = pcall(function()
		return c:Clone()
	end)
	c.Archivable = was
	if not ok or copy == nil then
		return nil
	end
	for _, d in copy:GetDescendants() do
		if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Sound") or d:IsA("Highlight") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.LocalTransparencyModifier = 0
		end
	end
	local h = copy:FindFirstChildOfClass("Humanoid")
	if h then
		h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	copy:PivotTo(CFrame.new())
	local box, size = copy:GetBoundingBox()
	copy.Parent = view
	-- the camera in front (a model faces -Z), on the upper body, a little to one side
	local cam = make("Camera", { FieldOfView = 26 }, view)
	view.CurrentCamera = cam
	local look = box.Position + Vector3.new(0, size.Y * 0.18, 0)
	local away = size.Y * 2.1
	cam.CFrame = CFrame.lookAt(look + Vector3.new(away * 0.28, size.Y * 0.06, -away), look)
	return copy
end

function Reveal.start()
	local gui = make("ScreenGui", {
		Name = "RoleReveal",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		DisplayOrder = 20,
		Enabled = false,
	}, player:WaitForChild("PlayerGui"))

	local sounds: { [string]: Sound } = {}
	for name, spec in SOUND do
		local s =
			make("Sound", { Name = "Reveal_" .. name, SoundId = spec.id, Volume = spec.volume })
		AudioBus.route(s, AudioBus.SFX)
		s.Parent = SoundService
		sounds[name] = s
	end
	local function play(name: string)
		local s = sounds[name]
		local spec = SOUND[name] :: any
		s.Volume = spec.volume
		s.TimePosition = 0
		s:Play()
		if spec.cut then
			task.delay(spec.cut, function()
				TweenService:Create(s, TweenInfo.new(0.4), { Volume = 0 }):Play()
			end)
		end
	end

	local dim = make("Frame", {
		Name = "Dim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
	}, gui)

	-- the rays behind the face: thin beams through the middle, turning
	local rays = make("Frame", {
		Name = "Rays",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		Visible = false,
	}, gui)
	local beams: { Frame } = {}
	for k = 1, 8 do
		local b = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(46, 1500),
			BorderSizePixel = 0,
			BackgroundColor3 = RED,
			BackgroundTransparency = 0,
			Rotation = k * 22.5,
		}, rays)
		make("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.32, 0.92),
				NumberSequenceKeypoint.new(0.5, 0.55),
				NumberSequenceKeypoint.new(0.68, 0.92),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}, b)
		table.insert(beams, b)
	end

	-- THE CARD
	local holder = make("Frame", {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(CARD_W, CARD_H),
		BackgroundTransparency = 1,
	}, gui)
	local holderScale = make("UIScale", {}, holder)
	local flipper = make("Frame", {
		Name = "Flipper",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, holder)

	-- the back (the user, 2026-12-06: the old one "looks a bit AI"): a real manila case folder. A
	-- typed label stuck on top, a photo paper-clipped in the middle, and the name RUBBER-STAMPED in
	-- red across the bottom. The photo is one of tonight's rooms, taken as the intro flew through it
	-- (2026-12-08, the user: "on top of the case picture, instead of a skeleton... put like a room
	-- in the museum"; S.casePhoto); the game's own skull, live 3D, if there's no picture
	local back = make("Frame", {
		Name = "Back",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, flipper)
	-- the back cover's tab, over the top left (made first, so the cover hides its lower edge: this
	-- screen draws by global layer, equal layers in the order they were made)
	local function folderTab(parent: Instance, fill: Color3, text: string)
		local t = make("Frame", {
			Name = "FolderTab",
			Position = UDim2.new(0.07, 0, 0, -30),
			Size = UDim2.new(0.44, 0, 0, 44),
			BackgroundColor3 = fill,
			BorderSizePixel = 0,
		}, parent)
		make("UICorner", { CornerRadius = UDim.new(0, 7) }, t)
		make("UIStroke", {
			Color = Paper.INK,
			Thickness = 2.5,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, t)
		Paper.words(t, {
			Position = UDim2.fromOffset(0, 4),
			Size = UDim2.new(1, 0, 0, 22),
			FontFace = Paper.TYPE,
			TextSize = 16,
			Text = text,
		})
	end
	folderTab(back, Paper.KRAFT_DARK, "CONFIDENTIAL")
	-- the back cover
	local backCover = make("Frame", {
		Name = "BackCover",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Paper.KRAFT_DARK,
		BorderSizePixel = 0,
	}, back)
	make("UICorner", { CornerRadius = UDim.new(0, 3) }, backCover)
	make("UIStroke", {
		Color = Paper.INK,
		Thickness = 2.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, backCover)
	-- the papers inside, peeking out over the front cover
	for k, spec in { { 0.06, -12, 0.86, -1.2 }, { 0.1, -6, 0.84, 0.8 } } do
		local sheet = make("Frame", {
			Name = "Page" .. k,
			Position = UDim2.new(spec[1], 0, 0, spec[2]),
			Size = UDim2.new(spec[3], 0, 0, 80),
			Rotation = spec[4],
			BackgroundColor3 = if k == 1 then Paper.WHITE else Paper.PAPER,
			BorderSizePixel = 0,
		}, back)
		make("UIStroke", { Color = Paper.INK, Thickness = 1.5, Transparency = 0.2 }, sheet)
	end
	-- the front cover, a little shorter than the back (its top edge shows the papers)
	local front = Paper.folder(back, {
		Name = "Front",
		Position = UDim2.fromOffset(0, 18),
		Size = UDim2.new(1, 0, 1, -18),
	})
	local label = Paper.sheet(front, {
		Name = "Label",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.06),
		Size = UDim2.fromScale(0.78, 0.15),
	}, true)
	Paper.words(label, {
		Position = UDim2.fromScale(0.06, 0.1),
		Size = UDim2.fromScale(0.88, 0.42),
		FontFace = Paper.TYPE,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "CASE No. 013",
	})
	Paper.words(label, {
		Position = UDim2.fromScale(0.06, 0.56),
		Size = UDim2.fromScale(0.88, 0.3),
		FontFace = Paper.TYPE,
		TextScaled = true,
		TextColor3 = Paper.FADED,
		TextXAlignment = Enum.TextXAlignment.Left,
		-- (2026-12-07: "just put case number 13, subject, the museum tour")
		Text = "SUBJECT: " .. string.upper(Maps.current().place) .. " TOUR",
	})
	local polaroid = Paper.sheet(front, {
		Name = "Photo",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.62, 0.44),
		BackgroundColor3 = Paper.WHITE,
	}, true)
	local shot = make("Frame", {
		Position = UDim2.fromScale(0.07, 0.06),
		Size = UDim2.fromScale(0.86, 0.72),
		BackgroundColor3 = Paper.INK,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, polaroid)
	local skullView = Paper.skullView(shot)
	-- (the room's picture, once the intro has taken it)
	local function roomPhoto()
		local c = S.casePhoto
		if c then
			if skullView.Parent then
				skullView:Destroy()
			end
			Shot.show(shot, c, Vector2.new(0.5, 0.5))
		end
	end
	Paper.words(polaroid, {
		Position = UDim2.fromScale(0.07, 0.8),
		Size = UDim2.fromScale(0.86, 0.15),
		FontFace = Paper.HAND,
		TextScaled = true,
		TextColor3 = Paper.INK,
		Text = "WHO??",
	})
	-- the paper clip over the photo's top edge
	local clip = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.3, 0.02),
		Size = UDim2.fromScale(0.09, 0.26),
		BackgroundTransparency = 1,
		Rotation = -8,
	}, polaroid)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, clip)
	make("UIStroke", { Color = Color3.fromHex("#8E9096"), Thickness = 3 }, clip)
	local clipIn = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.18),
		Size = UDim2.fromScale(0.5, 0.6),
		BackgroundTransparency = 1,
	}, clip)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, clipIn)
	make("UIStroke", { Color = Color3.fromHex("#8E9096"), Thickness = 2.5 }, clipIn)
	-- (the game's name, 2026-12-19; smaller than SKULLDUGGERY's 44 to fit the card)
	local backStamp = Paper.stamp(front, "LIGHTS OUT AND MURDER", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.86),
		Size = UDim2.fromOffset(0, 32),
	})
	-- its shine: a bright band sweeping across
	local shine = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0,
	}, front)
	make("UICorner", { CornerRadius = UDim.new(0, 3) }, shine)
	local shineGrad = make("UIGradient", {
		Rotation = 25,
		Offset = Vector2.new(-1, 0),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.42, 1),
			NumberSequenceKeypoint.new(0.5, 0.78),
			NumberSequenceKeypoint.new(0.58, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, shine)

	-- the face: THE FILE OPEN, its tab, the inside of the cover round a cream page: YOU ARE, the
	-- role in ransom letters, your photo pinned on, your bone colour on a strip of tape, what to do
	-- typed under it
	local opened = make("Frame", {
		Name = "Face",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Visible = false,
	}, flipper)
	folderTab(opened, Paper.KRAFT, "CASE No. 013")
	Paper.folder(opened, { Name = "Inside", Size = UDim2.fromScale(1, 1) })
	local face = Paper.sheet(opened, {
		Name = "Page",
		Position = UDim2.fromOffset(12, 14),
		Size = UDim2.new(1, -24, 1, -24),
	})
	local faceStroke = face:FindFirstChild("Edge") :: UIStroke
	Paper.words(face, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.05),
		Size = UDim2.new(1, 0, 0, 20),
		FontFace = Paper.LABEL,
		TextSize = 18,
		TextColor3 = Paper.FADED,
		Text = "YOU ARE",
	})
	local title = Paper.ransom(face, 40, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.12),
	})
	-- the photo: white border, a little crooked
	local photo = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.255),
		Size = UDim2.fromScale(0.76, 0.43),
		BackgroundColor3 = Paper.WHITE,
	}, face)
	make("UIStroke", { Color = Paper.INK, Thickness = 1.5 }, photo)
	local frameBg = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.new(1, -16, 1, -16),
		BackgroundColor3 = Paper.BLOOD,
		BorderSizePixel = 0,
	}, photo)
	local frameGrad = make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.45, 0.45, 0.45)),
		Transparency = NumberSequence.new(0.35),
	}, frameBg)
	local view = make("ViewportFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(170, 165, 160),
		LightColor = Color3.fromRGB(255, 244, 226),
		LightDirection = Vector3.new(-0.6, -0.8, 0.5),
	}, frameBg)
	-- the tape with your bone colour
	local chip = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.7),
		Size = UDim2.fromScale(0.66, 0.07),
		BackgroundColor3 = Paper.WHITE,
	}, face)
	make("UIStroke", { Color = Paper.INK, Thickness = 1.5 }, chip)
	local chipText = Paper.words(chip, {
		Size = UDim2.fromScale(1, 1),
		FontFace = Paper.LABEL,
		TextSize = 17,
	})
	-- (what to do, in a plain heavy sans since 2026-12-21: the playtest's new player couldn't read
	-- the serif line in time)
	local line = Paper.words(face, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.79),
		Size = UDim2.fromScale(0.86, 0.17),
		FontFace = UiFont.HEAVY,
		TextScaled = true,
		TextWrapped = true,
	})
	make("UITextSizeConstraint", { MaxTextSize = 19 }, line)

	-- the card's size on this screen: S.scale(), but never more than 70% of the screen's height
	-- (at 80% it touched the top bar on a 16:9 laptop screen)
	local function cardScale(): number
		local cam = workspace.CurrentCamera
		local tall = if cam then cam.ViewportSize.Y else 864
		return math.min(S.scale(), tall * 0.7 / CARD_H)
	end

	-- where the badge is (Night/hud), else where it will be
	local function badgeAt(): Vector2
		local b = S.badge
		if b and b.AbsoluteSize.X > 4 then
			return b.AbsolutePosition + b.AbsoluteSize / 2
		end
		local scale = S.scale()
		return Vector2.new(12 + 70 * scale, GuiService.TopbarInset.Max.Y + 8 + 20 * scale)
	end

	local stamp = 0
	local model: Model? = nil
	local spin: RBXScriptConnection? = nil

	local function finish()
		if spin then
			spin:Disconnect()
			spin = nil
		end
		if model then
			model:Destroy()
			model = nil
		end
		gui.Enabled = false
	end

	local function run()
		finish()
		roomPhoto()
		stamp += 1
		local mine = stamp
		local function still(): boolean
			return mine == stamp and S.role ~= nil
		end
		local murderer = S.role == "Murderer"
		local colour = if murderer then RED else Paper.MUSTARD
		-- the face, ready underneath
		title.set(if murderer then "THE MURDERER" else "A GUEST", murderer)
		title.frame.Visible = false
		faceStroke.Color = if murderer then RED else Paper.INK
		frameBg.BackgroundColor3 = colour
		chip.BackgroundColor3 = colourOf(S.colour)
		chipText.Text = if S.colour ~= "" then string.upper(S.colour) else ""
		line.Text = if murderer
			then Keys.pick(
				"Your tasks are fake! Tap LIGHTS OUT, then STAB or THROW.",
				"Your tasks are fake! Press %s for LIGHTS OUT, then stab or throw.",
				"F",
				Enum.KeyCode.ButtonY
			)
			else "Do tasks to unlock the safes. Lights out? Hide, or shoot the glowing eyes!"
		for _, b in beams do
			b.BackgroundColor3 = colour
		end
		if model then
			model:Destroy()
		end
		model = portrait(view)
		-- (the body itself takes the colour as the card flips, services/Night: the copy has it now)
		if model and S.colour ~= "" then
			Bones.paint(model, colourOf(S.colour))
		end
		frameGrad.Enabled = true
		-- 1. dim, the card rises in face down
		back.Visible, opened.Visible = true, false
		flipper.Size = UDim2.fromScale(1, 1)
		rays.Visible = false
		dim.BackgroundTransparency = 1
		local base = cardScale()
		holderScale.Scale = base
		holder.Rotation = -8
		holder.Position = UDim2.fromScale(0.5, 1.4)
		shineGrad.Offset = Vector2.new(-1, 0)
		gui.Enabled = true
		TweenService:Create(dim, TweenInfo.new(0.35), { BackgroundTransparency = 0.45 }):Play()
		TweenService:Create(
			holder,
			TweenInfo.new(RISE, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Position = UDim2.fromScale(0.5, 0.5), Rotation = 0 }
		):Play()
		sounds.flip.PlaybackSpeed = 0.75
		play("flip")
		task.wait(RISE)
		if not still() then
			return finish()
		end
		-- 2. it shivers, faster and faster, the shine sweeping across
		TweenService:Create(shineGrad, TweenInfo.new(SHIVER * 0.8), { Offset = Vector2.new(1, 0) })
			:Play()
		local t0 = os.clock()
		spin = RunService.RenderStepped:Connect(function()
			local t = os.clock() - t0
			if back.Visible then
				local k = math.clamp(t / SHIVER, 0, 1)
				holder.Rotation = math.sin(t * (8 + 26 * k)) * (0.6 + 3 * k)
			else
				-- the rays turn behind the face; the skeleton turns a little
				rays.Rotation = t * 14
				if model and model.Parent then
					model:PivotTo(CFrame.Angles(0, math.sin(t * 1.3) * 0.35, 0))
				end
			end
		end)
		task.wait(SHIVER)
		if not still() then
			return finish()
		end
		-- 3. THE FLIP: edge on, the face, a pop
		local half = TweenService:Create(
			flipper,
			TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Size = UDim2.fromScale(0, 1) }
		)
		sounds.flip.PlaybackSpeed = 1.1
		play("flip")
		-- (ransom letters are a fixed size: they would stick out of a card turned edge-on)
		backStamp.Visible = false
		half:Play()
		half.Completed:Wait()
		if not still() then
			return finish()
		end
		back.Visible, opened.Visible = false, true
		backStamp.Visible = true
		task.delay(0.22, function()
			if mine == stamp then
				title.frame.Visible = true
			end
		end)
		holder.Rotation = 0
		t0 = os.clock()
		TweenService:Create(
			flipper,
			TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Size = UDim2.fromScale(1, 1) }
		):Play()
		holderScale.Scale = base * 1.12
		TweenService:Create(
			holderScale,
			TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = base }
		):Play()
		play(if murderer then "boom" else "sting")
		rays.Visible = true
		for _, b in beams do
			b.BackgroundTransparency = 1
			TweenService:Create(b, TweenInfo.new(0.4), { BackgroundTransparency = 0 }):Play()
		end
		TweenService:Create(dim, TweenInfo.new(0.3), {
			BackgroundTransparency = if murderer then 0.3 else 0.4,
		}):Play()
		task.wait(READ)
		if not still() then
			return finish()
		end
		-- 4. into the badge
		local to = badgeAt()
		local fly = TweenInfo.new(FLY, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService
			:Create(holder, fly, { Position = UDim2.fromOffset(to.X, to.Y), Rotation = -12 })
			:Play()
		TweenService:Create(holderScale, fly, { Scale = base * 0.1 }):Play()
		TweenService:Create(dim, TweenInfo.new(FLY), { BackgroundTransparency = 1 }):Play()
		for _, b in beams do
			TweenService:Create(b, TweenInfo.new(FLY * 0.6), { BackgroundTransparency = 1 }):Play()
		end
		task.wait(FLY)
		if mine ~= stamp then
			return
		end
		finish()
		S.fire("revealed")
	end

	S.changed:Connect(function(what: string)
		if what == "role" and S.role ~= nil and not S.spectator then
			task.spawn(run)
		elseif what == "reset" then
			stamp += 1
			finish()
		end
	end)
end

return Reveal
