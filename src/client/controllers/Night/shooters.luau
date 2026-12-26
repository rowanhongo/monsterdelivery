--!strict
-- Night/shooters  (client)  Skullduggery
--
-- WHO SHOT THE MURDERER (the user, 2026-12-25: "the people who correctly shoot and guess the
-- murderer... show the guns they were using, just like how we show the murderer, very quickly
-- flashes and shows all of them, but in like a very aesthetic looking way"). When the guests win by
-- the vote, everyone whose revolver was on the murderer: their skull in their own colour (and hat),
-- their own revolver, their name, nothing else:
--   1. CUTS, one each, on a gunshot: the same picture every time, the screen in their colour, so
--      only who and which gun change from one to the next
--   2. THE TEAM PHOTO: all of them side by side, a stripe of their colour each. Night/finale's
--      banner comes back over it.
-- WHEN THE MURDERER WINS, the same for them and their knife (the user, the same day: "looks cool...
-- we should also do something like that for them for the knife"): one cut, the knife thrown forward
-- on the stab's sound, and they keep the wall while the banner comes back.
-- (For an afternoon it was the shop's cards on a dark band: "How you're showing the winner's guns is
-- like so bad"; then whole skeletons, arms out: "a cool idea, but maybe just the name and the gun,
-- or the face, the skeleton and the gun".) One ViewportFrame, up a few seconds a round; services/
-- Night says who and with what.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Bones = require(ReplicatedStorage.Shared.util.Bones)
local Cosmetics = require(ReplicatedStorage.Shared.config.Cosmetics)
local NightConfig = require(ReplicatedStorage.Shared.config.Night)
local Weapons = require(ReplicatedStorage.Shared.util.Weapons)
local Chunky = require(script.Parent.chunky)
local Paper = require(script.Parent.paper)
local S = require(script.Parent.state)

local Shooters = {}

export type Shooter = {
	name: string,
	colour: string,
	gun: string?,
	knife: string?, -- (the murderer: their knife, not a revolver)
	userId: number?,
}

local make = Paper.make
local player = Players.LocalPlayer

local BEAT, ALL = 0.62, 3.4 -- seconds each has the screen; at most this for all of them
local PHOTO = 2.4 -- the team photo
local ALONE, KEPT = 0.95, 1.5 -- the two, when there's only one of them
local AWAY = 0.22 -- and it going

-- studs, on the set: the camera looks along -Z, right is +X
local SKULL, GUN, KNIFE = 2, 3.6, 4.2 -- a skull's height, a revolver's length, a knife's
local FOV = 24 -- degrees: a long lens, flat like a poster
local EDGE = Color3.fromHex("#FFF4DC") -- the skulls' edge, like a paper cut-out's
local GOLD = Color3.fromHex("#F2C14E")

local function beat(n: number): number
	return if n == 1 then ALONE else math.min(BEAT, ALL / n)
end

local function photoTime(n: number): number
	return if n == 1 then KEPT else PHOTO
end

-- how long `n` of them take, all told
function Shooters.time(n: number): number
	return if n == 0 then 0 else n * beat(n) + photoTime(n) + AWAY
end

local function hexOf(colour: string): Color3
	for _, c in NightConfig.BoneColours do
		if c.name == colour then
			return Color3.fromHex(c.hex)
		end
	end
	return Paper.WHITE
end

local function deg(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

---------------------------------------------------------------------------- a skull and a gun

type Piece = { part: BasePart, at: CFrame, jaw: boolean? }
type Pair = {
	skull: (CFrame, number) -> (), -- where its middle goes (facing -Z), the jaw dropped this far
	gun: (CFrame) -> (), -- (or the knife) where its middle goes, the muzzle or the point to +X
	muzzle: (() -> Vector3)?, -- (a knife has none)
}

-- the live body of one of them (for its hat), if it's still about
local function liveOf(s: Shooter): Model?
	local who = if s.userId then Players:GetPlayerByUserId(s.userId) else nil
	if who then
		return who.Character
	end
	local bots = workspace:FindFirstChild("NightBots")
	local m = bots and bots:FindFirstChild(s.name)
	return if m and m:IsA("Model") then m else nil
end

local SKULL_PARTS = {
	Head = true,
	HeadOutline = true,
	SocketsDark = true,
	EyeGlow = true,
	Teeth = true,
	Jaw = true,
	JawOutline = true,
	JawTeeth = true,
}

local function keep(pieces: { Piece }, part: BasePart, at: CFrame, into: Instance)
	for _, d in part:GetDescendants() do
		if not (d:IsA("DataModelMesh") or d:IsA("Decal") or d:IsA("SurfaceAppearance")) then
			d:Destroy()
		end
	end
	part.Anchored = true
	part.Parent = into
	table.insert(pieces, { part = part, at = at, jaw = string.find(part.Name, "Jaw") ~= nil })
end

local function buildSkull(s: Shooter, into: Instance): { Piece }
	local pieces: { Piece } = {}
	local folder = ReplicatedStorage:FindFirstChild("Characters")
	local template = folder and folder:FindFirstChild("Skeleton")
	if template == nil or not template:IsA("Model") then
		return pieces
	end
	local model = template:Clone()
	Bones.paint(model, hexOf(s.colour))
	local function measure(): (CFrame, number)
		local head = model:FindFirstChild("Head") :: BasePart
		local jaw = model:FindFirstChild("Jaw") :: BasePart
		local top = head.Size.Y / 2
		local foot = head.CFrame:PointToObjectSpace(jaw.Position).Y - jaw.Size.Y / 2
		return head.CFrame * CFrame.new(0, (top + foot) / 2, 0), top - foot
	end
	local _, tall = measure()
	model:ScaleTo(model:GetScale() * SKULL / tall)
	local mid = measure()
	local head = model:FindFirstChild("Head") :: BasePart
	local headAt = mid:ToObjectSpace(head.CFrame)
	-- their hat, as it sits on them, grown with the skull
	local live = liveOf(s)
	local worn = live and live:FindFirstChild("WornHat")
	local theirs = live and live:FindFirstChild("Head") :: BasePart?
	if worn and worn:IsA("Model") and theirs then
		local k = head.Size.X / theirs.Size.X
		local hat = worn:Clone()
		local copies = hat:GetDescendants()
		local offsets: { [BasePart]: CFrame } = {}
		for i, d in worn:GetDescendants() do
			local c = copies[i]
			if d:IsA("BasePart") and c and c:IsA("BasePart") then
				local o = theirs.CFrame:ToObjectSpace(d.CFrame)
				offsets[c] = CFrame.new(o.Position * k) * o.Rotation
			end
		end
		hat:ScaleTo(hat:GetScale() * k)
		for part, o in offsets do
			keep(pieces, part, headAt * o, into)
		end
		hat:Destroy()
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and SKULL_PARTS[d.Name] then
			if string.find(d.Name, "Outline", 1, true) then
				d.Color = EDGE
			end
			keep(pieces, d, mid:ToObjectSpace(d.CFrame), into)
		end
	end
	model:Destroy()
	return pieces
end

local function buildGun(s: Shooter, into: Instance): ({ Piece }, BasePart?)
	local pieces: { Piece } = {}
	local item = Cosmetics.find("Revolver", tostring(s.gun or ""))
	local gun = Weapons.revolver(1, item and item.model)
	local body = gun:FindFirstChild("Body", true) :: BasePart?
	local barrel = gun:FindFirstChild("Barrel", true) :: BasePart?
	if body == nil or barrel == nil then
		return pieces, nil
	end
	gun:ScaleTo(gun:GetScale() * GUN / math.max(body.Size.X, body.Size.Y, body.Size.Z))
	-- (the muzzle is at the barrel's -X; the bore runs above the gun's middle, so that way's up)
	local way = -barrel.CFrame.RightVector
	local off = barrel.Position - body.Position
	local up = (off - way * off:Dot(way)).Unit
	local mid = CFrame.fromMatrix(body.Position, way, up)
	for _, p in gun:GetDescendants() do
		if p:IsA("BasePart") then
			keep(pieces, p, mid:ToObjectSpace(p.CFrame), into)
		end
	end
	return pieces, barrel
end

local function buildKnife(s: Shooter, into: Instance): { Piece }
	local pieces: { Piece } = {}
	local item = Cosmetics.find("Knife", tostring(s.knife or ""))
	local knife = Weapons.knife(1, item and item.model)
	local grip = knife:FindFirstChild("Root") :: BasePart?
	if grip == nil then
		return pieces
	end
	-- (a knife's point is down its Root's -Y, its top along -Z: util/Weapons)
	local held = CFrame.fromMatrix(grip.Position, -grip.CFrame.UpVector, grip.CFrame.LookVector)
	local function measure(): (Vector3, Vector3)
		local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
		for _, p in knife:GetDescendants() do
			if p:IsA("BasePart") and p ~= grip and p.Transparency < 1 then
				local at = held:ToObjectSpace(p.CFrame)
				local h = p.Size / 2
				local r, u, l = at.RightVector, at.UpVector, at.LookVector
				local reach = Vector3.new(
					math.abs(r.X) * h.X + math.abs(u.X) * h.Y + math.abs(l.X) * h.Z,
					math.abs(r.Y) * h.X + math.abs(u.Y) * h.Y + math.abs(l.Y) * h.Z,
					math.abs(r.Z) * h.X + math.abs(u.Z) * h.Y + math.abs(l.Z) * h.Z
				)
				lo, hi = lo:Min(at.Position - reach), hi:Max(at.Position + reach)
			end
		end
		return lo, hi
	end
	local lo, hi = measure()
	knife:ScaleTo(knife:GetScale() * math.min(KNIFE / (hi.X - lo.X), 2.4 / (hi.Y - lo.Y)))
	held = CFrame.fromMatrix(grip.Position, -grip.CFrame.UpVector, grip.CFrame.LookVector)
	lo, hi = measure()
	local mid = held * CFrame.new((lo + hi) / 2)
	for _, p in knife:GetDescendants() do
		if p:IsA("BasePart") then
			keep(pieces, p, mid:ToObjectSpace(p.CFrame), into)
		end
	end
	return pieces
end

local function build(s: Shooter, into: Instance): Pair
	local bones = buildSkull(s, into)
	local metal: { Piece }, barrel: BasePart? = {}, nil
	if s.knife then
		metal = buildKnife(s, into)
	else
		metal, barrel = buildGun(s, into)
	end
	return {
		skull = function(at: CFrame, open: number)
			for _, p in bones do
				p.part.CFrame = (if p.jaw then at * CFrame.new(0, -open, 0) else at) * p.at
			end
		end,
		gun = function(at: CFrame)
			for _, p in metal do
				p.part.CFrame = at * p.at
			end
		end,
		muzzle = if barrel
			then function(): Vector3
				return (barrel.CFrame * CFrame.new(-barrel.Size.X / 2, 0, 0)).Position
			end
			else nil,
	}
end

-- the pictures' layouts, round `mid`: a cut's, the skull behind the gun looking down it; and the
-- photo's, the skull over the gun like a pirate flag's
local FACING = deg(0, 180, 0) -- (a skull faces -Z: to the camera)
local CUT_SKULL = CFrame.new(-2.05, 0.35, 0) * FACING * deg(0, -38, 0)
local CUT_GUN = CFrame.new(1.5, 0.3, 0.6)
local PHOTO_SKULL = CFrame.new(0, 0.75, -0.6) * FACING * deg(0, -14, 0)
local PHOTO_GUN = CFrame.new(0, -0.78, 0.5)

---------------------------------------------------------------------------- the show

-- plays them, on a screen of their own just under Night/finale's banner, `after` seconds from now (called early: the skulls are
-- built and the guns' pictures loaded meanwhile, or the first cuts come up late and white).
-- `going()` false stops it; `start` is called at the first cut, `bang` at each, `photo` as the team
-- photo comes up (the banner's cues).
function Shooters.play(
	list: { Shooter },
	after: number,
	start: () -> (),
	bang: () -> (),
	photo: () -> (),
	going: () -> boolean
)
	local n = #list
	local screen = workspace.CurrentCamera.ViewportSize
	local aspect = screen.X / screen.Y
	local size = S.scale()
	local each = beat(n)

	local gui = make("ScreenGui", {
		Name = "TourShooters",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 69,
	}, player:WaitForChild("PlayerGui"))
	local stage = make("Frame", {
		Name = "Stage",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Paper.INK,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, gui)
	-- the cuts' wall: their colour, lit from the middle, streaks rushing by the way the gun points
	local wall = make("Frame", {
		Name = "Wall",
		Size = UDim2.fromScale(1, 1),
		BorderSizePixel = 0,
		Visible = false,
	}, stage)
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHex("#6A6A6A")),
			ColorSequenceKeypoint.new(0.45, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(1, Color3.fromHex("#3A3A3A")),
		}),
	}, wall)
	local rng = Random.new()
	local streaks = {}
	for i = 1, 14 do
		local f = make("Frame", {
			Size = UDim2.new(rng:NextNumber(0.25, 0.7), 0, 0, rng:NextNumber(2, 9) * size),
			Position = UDim2.fromScale(0, (i - 0.5) / 14),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = rng:NextNumber(0.6, 0.85),
			BorderSizePixel = 0,
		}, wall)
		make("UIGradient", { Transparency = NumberSequence.new(1, 0) }, f)
		table.insert(streaks, { f = f, x = rng:NextNumber(-0.6, 1), v = rng:NextNumber(1.6, 3.4) })
	end
	-- a set for the cuts and one for the photo, each drawn, unseen, till its moment: skulls moved
	-- or a camera thrown across the set came up empty for a frame
	local function set(name: string): (ViewportFrame, Camera)
		local view = make("ViewportFrame", {
			Name = name,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ImageTransparency = 0.99,
			Ambient = Color3.fromHex("#A79C93"),
			LightColor = Color3.fromHex("#FFF6E4"),
			LightDirection = Vector3.new(0.5, -0.7, -0.9),
			ZIndex = 3,
		}, stage)
		local cam = make("Camera", { FieldOfView = FOV }, view)
		view.CurrentCamera = cam
		return view, cam
	end
	local view, cam = set("Cuts")
	local photoView, photoCam = set("Photo")
	local lens = math.tan(math.rad(FOV / 2))
	-- the camera on `at`, `tall` studs of it top to bottom
	local function frame(c: Camera, at: Vector3, tall: number)
		c.CFrame = CFrame.new(at + Vector3.new(0, 0, tall / 2 / lens))
	end
	-- (a camera in a ViewportFrame has no WorldToViewportPoint of its own)
	local function onScreen(at: Vector3): UDim2
		local p = cam.CFrame:PointToObjectSpace(at)
		local d = -p.Z * lens
		return UDim2.fromScale(0.5 + p.X / (d * aspect) / 2, 0.5 - p.Y / d / 2)
	end

	local function fat(parent: Instance, props: { [string]: any }, px: number): TextLabel
		local t = make("TextLabel", {
			BackgroundTransparency = 1,
			FontFace = Chunky.FONT,
			TextScaled = true,
			TextColor3 = Color3.new(1, 1, 1),
			ZIndex = 5,
		}, parent)
		for k, v in props do
			t[k] = v
		end
		make("UITextSizeConstraint", { MaxTextSize = math.floor(px) }, t)
		make("UIStroke", { Color = Paper.INK, Thickness = math.max(2, px * 0.09) }, t)
		return t
	end
	local function label(t: TextLabel, s: Shooter)
		local mine = s.userId == player.UserId
		t.Text = if mine then "YOU" else string.upper(s.name)
		t.TextColor3 = if mine then GOLD else Color3.new(1, 1, 1)
	end
	-- whose shot it is, fat across the foot: one label each (one label's words changed a frame
	-- after the picture did)
	local who = {}
	for i, s in list do
		who[i] = fat(stage, {
			Name = "Who",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0.95),
			Size = UDim2.new(0.86, 0, 0, 92 * size),
			TextTransparency = 1,
		}, 92 * size)
		label(who[i], s)
	end
	local function naming(i: number)
		for k, t in who do
			t.TextTransparency = if k == i then 0 else 1
			(t:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = k == i
		end
	end
	naming(0)
	-- the shot itself: a star at the muzzle
	local flash = Paper.flash(stage, size, 4)

	-- the photo: someone on their own keeps the cut's picture (a pirate flag alone is lost on the
	-- wall), the rest stand one to a stripe
	local alone = n == 1
	local photoTall = if alone
		then math.max(5.8, 7.6 / aspect)
		else math.max(7, n * GUN * 1.12 / aspect)
	local photoMid = if alone then 0.75 else photoTall * 0.035
	local function pose(i: number)
		local p = build(list[i], photoView)
		-- (nearer the lens means further out on screen: each stands on its stripe's middle for its
		-- own distance)
		local across = (i - (n + 1) / 2) * photoTall * aspect / n
		local function stand(layout: CFrame): CFrame
			return CFrame.new(across * (1 - layout.Z * 2 * lens / photoTall), 0, 0) * layout
		end
		p.skull(stand(if alone then CUT_SKULL else PHOTO_SKULL), 0)
		p.gun(stand(if alone then CUT_GUN else PHOTO_GUN))
	end

	-- all of them on the set from the start, far apart: a cut only moves the camera (one put into
	-- the view at its cut showed a beat late, in the last one's place)
	local pairsOf: { [number]: Pair } = {}
	local function spot(i: number): Vector3
		return Vector3.new(i * 60, 0, 0)
	end
	local function prepare()
		frame(photoCam, Vector3.new(0, photoMid, 0), photoTall)
		for i, s in list do
			local p = build(s, view)
			p.skull(CFrame.new(spot(i)) * CUT_SKULL, 0)
			p.gun(CFrame.new(spot(i)) * CUT_GUN)
			pairsOf[i] = p
			frame(cam, spot(i), 8)
			pose(i)
			task.wait()
		end
		ContentProvider:PreloadAsync({ view })
	end

	local function shoot(i: number)
		local s = list[i]
		local p = pairsOf[i]
		wall.BackgroundColor3 = hexOf(s.colour)
		naming(i)
		bang()
		local began = os.clock()
		local at = spot(i)
		local tall = math.max(5.2, 7.6 / aspect) -- (a top hat and all)
		local kicking = true
		while os.clock() - began < each and going() do
			local t = os.clock() - began
			-- (the revolver jumps back and up and comes down; the jaw drops with the bang)
			if p and kicking and s.knife then
				-- (the knife's drawn back, thrown forward, and settles)
				local lunge = if t < 0.14
					then -1.5 * (1 - (t / 0.14) ^ 2) + 0.5 * (t / 0.14) ^ 2
					else 0.5 * math.max(0, 1 - (t - 0.14) / 0.3) ^ 2
				p.gun(CFrame.new(at) * CFrame.new(lunge, 0, 0) * CUT_GUN)
				p.skull(CFrame.new(at) * CUT_SKULL, 0.28 * math.max(0, 1 - t / 0.44) ^ 2)
				kicking = t < 0.44
			elseif p and kicking then
				local kick = math.max(0, 1 - t / 0.28) ^ 2
				p.gun(
					CFrame.new(at)
						* CFrame.new(-0.45 * kick, 0.1 * kick, 0)
						* CUT_GUN
						* CFrame.new(-1.3, -0.4, 0)
						* deg(0, 0, 20 * kick)
						* CFrame.new(1.3, 0.4, 0)
				)
				p.skull(CFrame.new(at) * CUT_SKULL, 0.28 * kick)
				kicking = t < 0.28
			end
			local push = 1 - 0.07 * (1 - (1 - math.min(t / each, 1)) ^ 2)
			frame(cam, at + Vector3.new(0, 0.14, 0), tall * push)
			if p and p.muzzle then
				flash.Visible = t < 0.09
				flash.Position = onScreen(p.muzzle())
			end
			RunService.RenderStepped:Wait()
		end
		flash.Visible = false
	end

	-- everyone together, one to a stripe
	local function together()
		view.Visible = false
		photoView.ImageTransparency = 0
		wall.Visible = false
		naming(0)
		local stripes: { Frame } = {}
		for i, s in list do
			local stripe = make("Frame", {
				Name = "Stripe",
				Position = UDim2.fromScale((i - 1) / n, if i % 2 == 0 then 1 else -1),
				Size = UDim2.new(1 / n, 1, 1, 0),
				BackgroundColor3 = hexOf(s.colour),
				BorderSizePixel = 0,
				ZIndex = 2,
			}, stage)
			make("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new(Color3.fromHex("#F4F4F4"), Color3.fromHex("#4A4A4A")),
			}, stripe)
			TweenService:Create(
				stripe,
				TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
				{ Position = UDim2.fromScale((i - 1) / n, 0) }
			):Play()
			table.insert(stripes, stripe)
			label(
				fat(stage, {
					Name = "Name",
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.fromScale((i - 0.5) / n, 0.95),
					Size = UDim2.new(0.88 / n, 0, 0, 52 * size),
				}, 52 * size),
				s
			)
		end
		photo()
		local began = os.clock()
		while os.clock() - began < photoTime(n) and going() do
			-- (they drop in on a bounce of the lens, then it creeps closer)
			local t = os.clock() - began
			local settle = math.max(0, 1 - t / 0.3) ^ 3
			frame(photoCam, Vector3.new(0, photoMid + settle * 2.5, 0), photoTall * (1 - 0.012 * t))
			RunService.RenderStepped:Wait()
		end
		stage.BackgroundTransparency = 1
		for i, f in stripes do
			TweenService:Create(
				f,
				TweenInfo.new(AWAY, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Position = UDim2.fromScale((i - 1) / n, if i % 2 == 0 then 1 else -1) }
			):Play()
		end
		for _, o in stage:GetChildren() do
			if o:IsA("TextLabel") then
				o.Visible = false
			end
		end
		TweenService:Create(photoView, TweenInfo.new(AWAY * 0.7), { ImageTransparency = 1 }):Play()
		task.wait(AWAY)
	end

	task.spawn(function()
		local asked = os.clock()
		task.spawn(prepare)
		task.wait(after - (os.clock() - asked))
		if going() then
			start()
			stage.BackgroundTransparency = 0
			view.ImageTransparency = 0
			wall.Visible = true
		end
		local rush = RunService.RenderStepped:Connect(function(dt)
			for _, k in streaks do
				k.x += k.v * dt
				if k.x > 1.05 then
					k.x = -k.f.Size.X.Scale
				end
				k.f.Position = UDim2.fromScale(k.x, k.f.Position.Y.Scale)
			end
		end)
		for i in list do
			if going() then
				shoot(i)
			end
		end
		rush:Disconnect()
		if going() then
			together()
		end
		gui:Destroy()
	end)
end

return Shooters
