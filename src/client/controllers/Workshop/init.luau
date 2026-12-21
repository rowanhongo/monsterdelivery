--!strict
-- Workshop  (client controller)  GREYBOX (D74)
--
-- OWNS: The Baby Workshop screen (Purble Place "Comfy Cakes" style) and the Server Request
--   event screens. Phone first: everything is big tap targets, pictures over words.
--   * Builder (WorkshopOpen): a Workshop room pops up over your bench (Comfy Cakes style): the
--     belt starts EMPTY; pick a body and the press stamps it out, then the baby rides under
--     the other machines (EYES & NOSE stamp, COLOUR paint vat pours, PATTERN pops on, OUTFIT
--     and ACCESSORY drop in from above). The bottom tray has a tab per machine (any order
--     once there's a body) and that machine's parts. Locked parts are padlock tiles with their level; a
--     part unlocked at your level wears NEW until you try it. Request chips turn green as the
--     build matches. DONE (once body, eyes, colour and accessory are picked) sends the look
--     (WorkshopBuild); the baby rolls to the middle for the reveal, spins, and the stars (and a
--     rare SPARKLE BABY) show before the room closes. While the room is up every other
--     screen is hidden (only the order card and X stay), and each pick is sent as
--     WorkshopPreview so the bubble over your pod shows what you're making (BuildBubble).
--   * Result (WorkshopResult): the stars pop up; the storks then bring the baby (StorkDrop, D75).
--   * Server Request (ServerRequest): JOIN banner, the timed build, a vote strip of everyone's
--     babies (tap a heart; not your own), the race banner and the winner card.
--   * Notice: short toasts from the server.
--   The server decides everything; this only draws and asks.

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")
local VRService = game:GetService("VRService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local ContextActionService = game:GetService("ContextActionService")

local BabyLook = require(ReplicatedStorage.Shared.util.BabyLook)
local Config = require(ReplicatedStorage.Shared.config.Workshop)
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local StorkRig = require(ReplicatedStorage.Shared.util.StorkRig)
local Sounds = require(script.Parent.Parent.ui.Sounds)

local player = Players.LocalPlayer
local C = Palette.Core
local GOOD = Palette.Feedback.Good

local Workshop = {}

local gui: ScreenGui
local builder: Frame
local requestTitle: TextLabel
local requestBody: Frame
local timerLabel: TextLabel
local closeButton: TextButton
local resultPanel: Frame
local resultStars: TextLabel
local resultMarks: Frame? = nil -- the catch game's ticks and Xs on the result
local resultText: TextLabel
local banner: Frame
local bannerText: TextLabel
local bannerButton: TextButton
local votePanel: Frame
local voteStrip: ScrollingFrame
local toast: TextLabel

local look: any = Config.default()
local request: any = nil
local eventEnds: number? = nil
local phase = "Idle"
local phaseEnds = 0
local joinedEvent = false
local optionButtons: { [string]: { [string]: GuiObject } } = {}
local chips: { [string]: Frame } = {}

-- little helpers ---------------------------------------------------------------------------

local function dress(p: GuiObject, r: number, thick: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = p
	local s = Instance.new("UIStroke")
	s.Color = C.InkPlum
	s.Thickness = thick or 3
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
end

local function label(parent: Instance, cls: string, t: string, colour: Color3): any
	local l = Instance.new(cls) :: any
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = t
	l.TextColor3 = colour
	if cls == "TextButton" then
		l.AutoButtonColor = true
	end
	l.Parent = parent
	return l
end

local function button(parent: Instance, t: string, bg: Color3): TextButton
	local b = label(parent, "TextButton", t, C.CreamPaper)
	b.BackgroundTransparency = 0
	b.BackgroundColor3 = bg
	b.TextStrokeColor3 = C.InkPlum
	b.TextStrokeTransparency = 0
	dress(b, 12)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
	pad.Parent = b
	return b
end

-- a ViewportFrame showing one baby; returns a function that redraws it with a new look
local function babyView(parent: Instance, distance: number): (ViewportFrame, (any) -> ())
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.Ambient = Color3.fromRGB(200, 190, 200)
	vp.LightColor = Color3.fromRGB(255, 250, 240)
	vp.LightDirection = Vector3.new(-1, -1, 1)
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 1.2, -distance), Vector3.new(0, 0.3, 0))
	cam.Parent = vp
	vp.CurrentCamera = cam
	vp.Parent = parent
	local model: Model? = nil
	return vp,
		function(l: any)
			if model then
				model:Destroy()
			end
			model = BabyLook.build(l);
			(model :: Model).Parent = vp
		end
end

local function fmt(secs: number): string
	secs = math.max(0, math.floor(secs))
	return string.format("%d:%02d", secs // 60, secs % 60)
end

local function showToast(text: any)
	if type(text) ~= "string" then
		return
	end
	toast.Text = text
	toast.Visible = true
	local mine = text
	task.delay(3, function()
		if toast.Text == mine then
			toast.Visible = false
		end
	end)
end

-- builder: the Workshop room ---------------------------------------------------------------
-- A little room pops up over your bench (client only): a back wall, a conveyor belt and four
-- machines (BODY, EYES & NOSE, COLOUR, ACCESSORY). The baby rides the belt from machine to
-- machine with the arrows; the bottom panel shows that machine's options, and picking one
-- stamps the machine's press down onto the baby. The last arrow is DONE.

-- the room is built this far above the bench: clear of every base's roof and star (at 80 the
-- star poked through the floor where a phone's wider view could see it)
local ROOM_UP = 1500
local GAP = 17 -- between machines: a clear gap between neighbours
-- CATCH: the catch minigame runs instead of the machines builder. Its room has no belt or
-- machines; the machine models are parked in ServerStorage.WorkshopMachines. To bring the
-- builder back: set false and move that folder back to ReplicatedStorage.
local CATCH = true
local BABY_SCALE = 2.2
-- the machines are Blender models (ReplicatedStorage.WorkshopMachines, from
-- Roblox Assets\monster-delivery\machines). They were modelled 1 unit = MS studs with the
-- plinth's foot at the room floor and the belt top 1.8 units up
local MS = 2
local FLOOR = -3.5 -- the room floor's top, from the belt line
local MACHINE_OF = {
	Body = "Machine_Body",
	Face = "Machine_Face",
	Colour = "Machine_Colour",
	Pattern = "Machine_Pattern",
	Outfit = "Machine_Outfit",
	Extra = "Machine_Accessory",
}
local BELT = 5 * GAP + 14 -- belt length: just past the end machines
-- the FBX import drops materials, so the machines are coloured here by part name
local STEEL = Palette.Medal.Silver
local ACCENT = {
	Body = C.PostboxTeal,
	Face = Palette.Rarity.Rare,
	Colour = Palette.Rarity.Mythic,
	Pattern = Palette.Rarity.Epic,
	Outfit = C.StampRed,
	Extra = Palette.Feedback.Warn,
}
local PART_COLOUR: { [string]: Color3 } = {
	Plinth = C.InkPlum,
	Sign = C.InkPlum,
	Rivet = C.InkPlum,
	LampBase = C.InkPlum,
	HeadRing = C.InkPlum,
	TurretRing = C.InkPlum,
	ShelfRing = C.InkPlum,
	Winch = C.InkPlum,
	Pulley = C.InkPlum,
	Cable = C.InkPlum,
	Frame = C.InkPlum,
	Nozzle = C.InkPlum,
	Bump = C.InkPlum,
	Hole = C.InkPlum,
	Tip = C.InkPlum,
	Stand = C.InkPlum,
	Tower = C.CreamPaper,
	SignFace = C.CreamPaper,
	Label = C.CreamPaper,
	Band = C.CreamPaper,
	Lamp = C.Butter,
	TopStar = C.Butter,
	WinchKnob = C.Butter,
	RailRing = C.Butter,
	Sheet = C.CreamPaper,
	Piston = STEEL,
	Can = STEEL,
	Rim = STEEL,
	Neck = STEEL,
	Upper = STEEL,
	Lower = STEEL,
	HookCurl = STEEL,
	Hanger = STEEL,
	Block = C.Walnut,
	HookBlock = C.StampRed,
	Drip = C.StampRed,
	DripEnd = C.StampRed,
	LabelDot = C.StampRed,
	Paint = C.StampRed,
	Roof = C.StampRed,
	Crown = C.StampRed,
	Bell = Palette.Rarity.Common,
	BellTop = Palette.Rarity.Common,
}
local PRIZES = { C.Butter, C.PostboxTeal, Palette.Rarity.Epic, C.StampRed }

local function rowIds(): { string }
	local t = {}
	for _, row in Config.Rows do
		table.insert(t, row.Id)
	end
	return t
end

-- a machine's piece by name (the importer adds .001-style suffixes to repeated names)
local function piece(m: Instance, name: string): any
	for _, d in m:GetDescendants() do
		if d.Name == name or string.match(d.Name, "^" .. name .. "%.%d+$") then
			return d
		end
	end
	error("no " .. name .. " in " .. m.Name)
end

-- the machine's name on its sign plate, facing the camera (+Z in the room)
local function signWord(mc: Model, text: string)
	local face = piece(mc, "SignFace") :: BasePart
	local g = Instance.new("SurfaceGui")
	g.Face = if face.CFrame.LookVector.Z > 0 then Enum.NormalId.Front else Enum.NormalId.Back
	g.CanvasSize = Vector2.new(280, 140)
	g.LightInfluence = 0
	local l = label(g, "TextLabel", text, C.InkPlum)
	l.Font = Enum.Font.LuckiestGuy
	l.Size = UDim2.fromScale(1, 1)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 18), UDim.new(0, 18)
	pad.Parent = l
	g.Parent = face
end

local function paintMachine(mc: Model, rowId: string)
	local accent = ACCENT[rowId]
	local scallop, prize = 0, 0
	for _, q in mc:GetDescendants() do
		if not q:IsA("BasePart") then
			continue
		end
		local name = string.gsub(q.Name, "%.%d+$", "")
		local inClaw = q.Parent and q.Parent.Name == "Claw"
		q.Material = Enum.Material.SmoothPlastic
		if name == "Cap" and inClaw then
			q.Color = C.Butter
		elseif
			table.find({
				"Hub",
				"Cap",
				"Stripe",
				"Overhang",
				"Head",
				"Shelf",
				"ShelfArm",
				"Turret",
				"Boom",
			}, name)
		then
			q.Color = accent
		elseif name == "Rubber" then
			q.Color = if rowId == "Body" then C.StampRed else Palette.Feedback.Warn
		elseif name == "Can" and q.Parent and q.Parent.Name == "SprayCan" then
			q.Color = C.StampRed
		elseif name == "Icon" then -- the sign says the machine's name instead
			q.Transparency = 1
		elseif name == "Panel" then
			local n = tonumber(string.match(q.Name, "%.(%d+)$")) or 0
			q.Color = if n % 2 == 0 then C.StampRed else C.CreamPaper
		elseif name == "Scallop" then
			scallop += 1
			q.Color = if scallop % 2 == 0 then C.CreamPaper else C.Butter
		elseif name == "Prize" then
			prize += 1
			q.Color = PRIZES[(prize - 1) % #PRIZES + 1]
		elseif PART_COLOUR[name] then
			q.Color = PART_COLOUR[name]
		end
		if name == "Bell" or name == "BellTop" then
			q.Material = Enum.Material.Glass
			q.Transparency = 0.6
		end
	end
end
local SLATS = 22
local MACHINE_COLOURS = {
	C.PostboxTeal,
	C.Butter,
	Palette.Rarity.Epic,
	Palette.Rarity.Rare,
	C.ParcelKraft,
	C.StampRed,
}
-- rows you must pick before DONE (Pattern and Outfit start Plain / None)
local NEEDED = { Body = "a body", Face = "eyes", Colour = "a colour", Extra = "an accessory" }
-- screens left up while building (everything else is hidden, then put back)
local KEEP = { Workshop = true, Tutorial = true }

local room: Model? = nil
local origin = CFrame.new()
local babyModel: Model? = nil
local station = 1
local beltAt = 1 -- the station the belt last moved to (its sound plays on each move)
local babyX = 0
local camX = 0
local machines: { Model } = {}
local strips: { ScrollingFrame } = {}
local tabs: { TextButton } = {}
local newBadges: { [string]: GuiObject } = {}
local tried: { [string]: boolean } = {} -- NEW parts you've picked this session
local doneButton: TextButton
local saved: any = nil
local hidden: { ScreenGui } = {}
local stamping = false
-- what the belt's baby shows: a pick only reaches it when its machine runs, so a pick made
-- mid-move (a new colour while the crane is still swinging back) waits its turn
local shown: { [string]: string } = {}
local queued: { I: number, Row: string }? = nil
local revealing = false
local slats: { { X: number, Part: BasePart } } = {}
local lastBabyX = 0
-- where the machines carry the baby off the belt (the crane), on top of its belt spot
local babyLift = Vector3.zero
local drawPicture: (any) -> () = function(_: any) end
local trayPanel: Frame
-- the builder's UI scales with the screen's height so phones and handhelds fit it; every
-- panel carries one of these UIScales (fitUi keeps them equal)
local uiScale = { Scale = 1 }
local scales: { UIScale } = {}
local topInset = 0 -- below Roblox's own top-left buttons
local function scaled(g: GuiObject)
	local u = Instance.new("UIScale")
	u.Parent = g
	table.insert(scales, u)
end
local function fitUi()
	local view = workspace.CurrentCamera.ViewportSize
	-- grows on big screens (tablets, TVs) more gently than the screen does; never below thumb
	-- size on phones
	uiScale.Scale = math.clamp((view.Y / 720) ^ 0.6, 0.65, 1.3)
	topInset = game:GetService("GuiService").TopbarInset.Height
	for _, u in scales do
		u.Scale = uiScale.Scale
	end
end
local orderCard: Frame
local marker: BasePart? = nil -- the glowing plate on the belt under the machine you're at
local markX = 0
local machineTop = 30 -- the tallest machine's top, room space (set in buildRoom)
local pictureAny: TextLabel
-- keyboard browsing: the highlighted part in the open tab (arrow keys move it, Enter picks)
local cursor = 0
local babyHolder: Folder? = nil -- the baby lives outside the room (the room's pop-up scale
-- would otherwise blow up a baby added while it grows)

local function stationX(i: number): number
	return (i - (#Config.Rows + 1) / 2) * GAP
end

local function myLevel(): number
	return (player:GetAttribute("Level") or 1) :: number
end

local function sendPreview(l: any)
	Net.fire("WorkshopPreview", l)
end

local dimmed: { Beam } = {}
local function wisps(on: boolean)
	-- the orders chute's sky beam crosses the room too: switch every beam off while it's up
	if on then
		for _, b in dimmed do
			b.Enabled = true
		end
		dimmed = {}
	else
		for _, b in workspace:GetDescendants() do
			if b:IsA("Beam") and b.Enabled then
				b.Enabled = false
				table.insert(dimmed, b)
			end
		end
	end
	local f = workspace:FindFirstChild("WindWisps")
	if f then
		for _, d in f:GetDescendants() do
			if d:IsA("Trail") or d:IsA("ParticleEmitter") then
				d.Enabled = on
			elseif d:IsA("BasePart") then
				d.LocalTransparencyModifier = if on then 0 else 1
			end
		end
	end
end

-- hide every other screen (and Roblox's backpack/player list) while the room is up
local function hideOthers()
	-- opened twice (walking in and pressing E at once): keep the first list, or the second
	-- one (empty, everything already hidden) would replace it and nothing would come back
	if #hidden > 0 then
		return
	end
	for _, g in player:WaitForChild("PlayerGui"):GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled and not KEEP[g.Name] then
			g.Enabled = false
			table.insert(hidden, g)
		end
	end
	wisps(false) -- the sky's wind wisps would streak through the room
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.PlayerList, false)
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Backpack, false)
end

local function showOthers()
	for _, g in hidden do
		g.Enabled = true
	end
	hidden = {}
	wisps(true)
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.PlayerList, true)
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Backpack, true)
end

local function rp(
	m: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	col: Color3,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = origin * cf
	p.Color = col
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Parent = m
	return p
end

-- The judge: a stork on the right of the room holding a clipboard, the one who scores your baby.
local JUDGE_AT = Vector3.new(58, FLOOR, 14) -- room-local, in the open floor right of the belt
local JUDGE_SCALE = 3 -- a stork is 8.6 studs; big enough to read across the room
local judge: any = nil

local judgeBoard: Model? = nil -- the clipboard, carried between the wing tips each frame
local judgeTips: { Bone } = {}
local judgeHead: Bone? = nil -- the EXIT button floats above it
local rays: Model? = nil -- the reveal's turning sunburst

local function buildJudge(m: Model)
	local ok, rig = pcall(StorkRig.new, "StorkBase")
	if not ok then
		return
	end
	judge = rig
	-- room-local, like rp(); side-on, watching the belt and turned a touch away from the
	-- camera, so the clipboard reads as held out in front of it
	local feet = CFrame.new(JUDGE_AT) * CFrame.Angles(0, math.rad(80), 0)
	rig:moveTo(origin * feet)
	rig:still() -- no clip: one sampled after holdBoard dropped the wings (and flickered on phones)
	local judgeModel = Instance.new("Model")
	judgeModel.Name = "Judge"
	rig.Model.Parent = judgeModel
	-- the clipboard, its face to the camera so you can see the ticks
	local boardModel = Instance.new("Model")
	boardModel.Name = "Board"
	local board = CFrame.new((feet * CFrame.new(0, 4.6, 0)).Position)
	rp(boardModel, "Clipboard", Vector3.new(2.2, 2.8, 0.15), board, C.Walnut)
	rp(
		boardModel,
		"ClipPaper",
		Vector3.new(1.9, 2.3, 0.05),
		board * CFrame.new(0, -0.15, 0.1),
		C.CreamPaper
	)
	rp(
		boardModel,
		"Clip",
		Vector3.new(0.9, 0.35, 0.2),
		board * CFrame.new(0, 1.35, 0.12),
		Palette.Medal.Silver
	)
	for k = 1, 3 do
		rp(
			boardModel,
			"Tick",
			Vector3.new(1.3, 0.12, 0.06),
			board * CFrame.new(0, 0.7 - k * 0.55, 0.13),
			C.InkPlum
		)
	end
	boardModel.WorldPivot = origin * board
	boardModel.Parent = judgeModel
	judgeModel.WorldPivot = origin * feet
	judgeModel:ScaleTo(JUDGE_SCALE)
	judgeModel.Parent = m
	judgeBoard = boardModel
	judgeTips = {}
	for _, b in rig.Model:GetDescendants() do
		if b:IsA("Bone") and string.match(b.Name, "^WingTip") then
			table.insert(judgeTips, b)
		elseif b:IsA("Bone") and b.Name == "Head" then
			judgeHead = b
		end
	end
end

-- swing an arm bone so its chain (shoulder to tip) points along `dir`, on top of the animation
local function aimArm(bone: Bone, tip: Bone, dir: Vector3)
	local pc = bone.TransformedWorldCFrame
	local cur = (tip.TransformedWorldCFrame.Position - pc.Position).Unit
	local axis = cur:Cross(dir)
	if axis.Magnitude < 1e-4 then
		return
	end
	local turn = CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(cur:Dot(dir), -1, 1)))
	bone.Transform *= pc:ToObjectSpace(CFrame.new(pc.Position) * turn * pc.Rotation)
end

-- Both wings reach forward and down, the board between their tips, paper toward the stork's
-- eyes, held level. Runs after the Idle animation each frame.
local function holdBoard()
	if judgeBoard == nil or #judgeTips == 0 or judgeHead == nil then
		return
	end
	local beak = judgeHead:FindFirstChild("Beak") :: Bone?
	local facing = if beak
		then beak.TransformedWorldCFrame.Position - judgeHead.TransformedWorldCFrame.Position
		else -origin.RightVector
	local face = Vector3.new(facing.X, 0, facing.Z).Unit
	for _, tip in judgeTips do
		local shoulder = tip.Parent and tip.Parent.Parent
		if shoulder and shoulder:IsA("Bone") then
			-- start from rest every frame: aiming on top of last frame's aim fed back and wobbled
			shoulder.Transform = CFrame.identity
			-- a little inward too, so the tips meet the board's edges (measured from the
			-- shoulder, which the aim doesn't move, so the target can't chase the tip)
			local side = (
				shoulder.TransformedWorldCFrame.Position - judgeHead.TransformedWorldCFrame.Position
			)
			local inward = -(side - face * side:Dot(face) - Vector3.yAxis * side.Y).Unit
			aimArm(shoulder, tip, (face * 0.9 - Vector3.yAxis * 0.2 + inward * 0.12).Unit)
		end
	end
	local sum = Vector3.zero
	for _, b in judgeTips do
		sum += b.TransformedWorldCFrame.Position
	end
	local at = sum / #judgeTips + face * 1.0 * JUDGE_SCALE
	judgeBoard:PivotTo(CFrame.lookAt(at, at + face)) -- held level, upright
end

-- indoors the sky doesn't reach, so Lighting.Ambient fills the shade: warm while the room is up
local savedAmbient: Color3? = nil
local function warmAmbient(on: boolean)
	local Lighting = game:GetService("Lighting")
	if on and savedAmbient == nil then
		savedAmbient = Lighting.Ambient
		Lighting.Ambient = Color3.fromRGB(150, 118, 96)
	elseif not on and savedAmbient then
		Lighting.Ambient = savedAmbient
		savedAmbient = nil
	end
end

local roomLights: Model? = nil
local function buildRoom(at: Vector3)
	origin = CFrame.new(at + Vector3.new(0, ROOM_UP, 0))
	local m = Instance.new("Model")
	m.Name = "WorkshopRoom"
	-- A closed, warm room (it was open to the sky: outdoor sun and cold shadows). Wood floor,
	-- walnut panelling under a striped peach wallpaper, a beamed ceiling, warm lamps.
	-- Big enough that a phone's far-back camera never sees past the floor or walls.
	local W, D, H = 170, 300, 70
	-- the lights live outside the room model: it pops up from 5% scale, and scaling a model
	-- scales its lights' range, so the room used to fade its light in after you arrived
	local lit = Instance.new("Model")
	lit.Name = "WorkshopLights"
	local function lamp(pos: Vector3, brightness: number, shadows: boolean)
		local a = rp(lit, "Lamp", Vector3.one, CFrame.new(pos), C.CreamPaper)
		a.Transparency = 1
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = Palette.Workshop.Light, 60, brightness, shadows
		l.Parent = a
	end
	local function wood(p: BasePart)
		p.Material = Enum.Material.WoodPlanks
	end
	wood(rp(m, "Floor", Vector3.new(W, 1, D), CFrame.new(0, -4, 134), C.ParcelKraft))
	rp(m, "Ceiling", Vector3.new(W, 1, D), CFrame.new(0, H - 3.5, 134), C.PaperShade)
	for z = -6, D - 20, 24 do
		wood(rp(m, "Beam", Vector3.new(W, 2, 2), CFrame.new(0, H - 5, z), C.Walnut))
	end
	rp(m, "Wall", Vector3.new(W, H, 1), CFrame.new(0, H / 2 - 4, -14), Palette.Workshop.Wall)
	rp(
		m,
		"FrontWall",
		Vector3.new(W, H, 1),
		CFrame.new(0, H / 2 - 4, D - 16),
		Palette.Workshop.Wall
	)
	for _, x in { -W / 2, W / 2 } do
		rp(m, "Side", Vector3.new(1, H, D), CFrame.new(x, H / 2 - 4, 134), Palette.Workshop.Wall)
	end
	-- wallpaper stripes (raised off the wall, so no flicker)
	for x = -W / 2 + 4, W / 2 - 4, 8 do
		rp(
			m,
			"Paper",
			Vector3.new(3, H - 14, 0.2),
			CFrame.new(x, H / 2 + 3, -13.4),
			Palette.Workshop.WallStripe
		)
	end
	-- walnut panelling to the dado rail, with a butter rail on top
	wood(rp(m, "Panelling", Vector3.new(W, 10, 0.6), CFrame.new(0, 1, -13.2), C.Walnut))
	rp(m, "Rail", Vector3.new(W, 0.8, 1), CFrame.new(0, 6.3, -13), C.Butter)
	-- warm lamps: hanging shades along the room with a glowing bulb and a soft light each
	for _, x in { -60, -30, 0, 30, 60 } do
		rp(m, "Cord", Vector3.new(0.2, 18, 0.2), CFrame.new(x, H - 13, 2), C.InkPlum)
		local shadeAt = CFrame.new(x, H - 23, 2) * CFrame.Angles(0, 0, math.pi / 2) -- upright
		rp(m, "Shade", Vector3.new(3, 4, 4), shadeAt, C.StampRed, Enum.PartType.Cylinder)
		local bulb = rp(
			m,
			"Bulb",
			Vector3.new(1.6, 1.6, 1.6),
			CFrame.new(x, H - 25, 2),
			Palette.Workshop.Light,
			Enum.PartType.Ball
		)
		bulb.Material = Enum.Material.Neon
		lamp(Vector3.new(x, H - 25, 2), 0.55, true)
	end
	-- light from the front too, so faces aren't lit only from above
	for _, x in { -50, 0, 50 } do
		lamp(Vector3.new(x, 22, 50), 0.9, false)
	end
	-- a round rug under the judge
	rp(
		m,
		"Rug",
		Vector3.new(0.2, 26, 26),
		CFrame.new(JUDGE_AT.X, -3.4, JUDGE_AT.Z) * CFrame.Angles(0, 0, math.pi / 2),
		Palette.Workshop.Blanket,
		Enum.PartType.Cylinder
	)
	if not CATCH then
		-- the conveyor: walnut frame, dark belt, rollers at each end, little legs
		rp(m, "BeltFrame", Vector3.new(BELT + 2, 2.4, 7), CFrame.new(0, -1.4, 0), C.Walnut)
		rp(
			m,
			"Belt",
			Vector3.new(BELT, 0.3, 6),
			CFrame.new(0, -0.05, 0),
			Color3.fromRGB(96, 88, 108)
		)
		-- a glowing plate on the belt's front under the machine you're at (it slides between them)
		marker =
			rp(m, "Marker", Vector3.new(GAP - 4, 1.4, 0.3), CFrame.new(0, -1.4, 3.6), C.StampRed);
		(marker :: Part).Material = Enum.Material.Neon
		-- slats on the belt slide along with the baby, so the belt is seen to move
		slats = {}
		for k = 0, SLATS - 1 do
			local x = -BELT / 2 + k * BELT / SLATS
			table.insert(slats, {
				X = x,
				Part = rp(
					m,
					"Slat",
					Vector3.new(0.35, 0.12, 6),
					CFrame.new(x, 0.12, 0),
					Color3.fromRGB(70, 62, 84)
				),
			})
		end
		for _, x in { -BELT / 2, BELT / 2 } do
			rp(
				m,
				"Roller",
				Vector3.new(6.4, 2.2, 2.2),
				CFrame.new(x, -0.9, 0) * CFrame.Angles(0, math.pi / 2, 0),
				C.MutedPlum,
				Enum.PartType.Cylinder
			)
		end
		-- the machines, one per row, standing behind the belt with their arms over it
		machines = {}
		machineTop = 0
		for i, row in Config.Rows do
			local mc = (ReplicatedStorage:WaitForChild("WorkshopMachines")
				:WaitForChild(MACHINE_OF[row.Id]) :: Model):Clone()
			for _, q in mc:GetDescendants() do
				if q:IsA("BasePart") then
					q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch = true, false, false, false
				end
			end
			paintMachine(mc, row.Id)
			if row.Id == "Colour" then -- paint level with the rim, so it shows from the camera
				local paint, rim = piece(mc, "Paint") :: BasePart, piece(mc, "Rim") :: BasePart
				paint.Position += Vector3.new(0, rim.Position.Y - paint.Position.Y, 0)
			end
			local plinth = piece(mc, "Plinth")
			mc:ScaleTo(mc:GetScale() * 0.9 * MS / plinth.Size.Y)
			-- modelled facing -Y, which imports facing away from the camera: turn it round
			local pv = mc:GetPivot()
			mc:PivotTo(CFrame.new(pv.Position) * CFrame.Angles(0, math.pi, 0) * pv.Rotation)
			local want = (origin * CFrame.new(stationX(i), FLOOR + 0.45 * MS, -4.2 * MS)).Position
			mc:TranslateBy(want - plinth.Position)
			signWord(mc, row.Label) -- after the turn, so it faces the camera
			mc.Parent = m
			machines[i] = mc
			local bc, bs = mc:GetBoundingBox()
			machineTop = math.max(machineTop, origin:PointToObjectSpace(bc.Position).Y + bs.Y / 2)
		end
	end
	buildJudge(m)
	lit.Parent = workspace
	roomLights = lit
	m.WorldPivot = origin
	m.Parent = workspace
	room = m
end

local function placeBaby()
	if babyModel then
		babyModel:PivotTo(
			origin
				* CFrame.new(Vector3.new(babyX, 0.1 + 1.5 * BABY_SCALE, 0) + babyLift)
				* CFrame.Angles(0, math.pi, 0)
		)
	end
end

local function redrawBaby(): (Model?, { [string]: number })
	-- returns the new model and the part names the old one had (to animate what's new)
	local before: { [string]: number } = {}
	if babyModel then
		for _, p in babyModel:GetChildren() do
			before[p.Name] = (before[p.Name] or 0) + 1
		end
		babyModel:Destroy()
		babyModel = nil
	end
	if shown.Body == nil then -- empty belt
		return nil, before
	end
	local b = BabyLook.build(shown)
	b:ScaleTo(BABY_SCALE)
	b.Parent = babyHolder
	babyModel = b
	placeBaby()
	return b, before
end

-- the parts of `m` the old baby didn't have
local function newParts(m: Model, before: { [string]: number }): { BasePart }
	local seen: { [string]: number } = {}
	local out = {}
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			seen[p.Name] = (seen[p.Name] or 0) + 1
			if seen[p.Name] > (before[p.Name] or 0) then
				table.insert(out, p)
			end
		end
	end
	return out
end

local function puff(at: Vector3, colour: Color3?)
	for k = 1, 8 do
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.one * 2
		p.Color = colour or Palette.Rarity.Common
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow =
			true, false, false, false, false
		p.Position = at
		p.Parent = room
		local a = k / 8 * math.pi * 2
		TweenService:Create(p, TweenInfo.new(0.45), {
			Position = at + Vector3.new(math.cos(a) * 5, 2, math.sin(a) * 3),
			Size = Vector3.one * 4.5,
			Transparency = 1,
		}):Play()
		task.delay(0.5, function()
			p:Destroy()
		end)
	end
end

-- what each machine does when you pick a part. Every move starts and ends on the model's
-- rest pose, and nothing passes through anything:
--   BODY, EYES & NOSE  the stamp drops on its piston until the rubber meets the baby's top,
--                      the change happens, it springs back up
--   COLOUR             the hook drops onto the baby, lifts it clear of the tin's rim, the jib
--                      swings half a turn out over the tin, dips it, lifts it out dripping,
--                      swings back and sets it on the belt
--   PATTERN            the stencil drops in front of the baby on its hangers, the can comes
--                      down and sweeps side to side spraying, the stencil lifts on the result
--   OUTFIT             the curtain slides round its ring until it's closed, the booth
--                      wobbles, the curtain slides back
--   ACCESSORY          the claw winds up through the shelf into the bell, grabs the piece,
--                      lowers it onto the baby, lets go and winds back up

-- runs fn(t) every frame for `secs`, t eased 0..1
local function animate(secs: number, style: Enum.EasingStyle, fn: (number) -> ())
	local t = 0
	while t < secs do
		t += RunService.RenderStepped:Wait()
		fn(TweenService:GetValue(math.min(1, t / secs), style, Enum.EasingDirection.InOut))
	end
	fn(1)
end

local function prop(parent: Instance, size: Vector3, col: Color3, shape: Enum.PartType?): Part
	local q = Instance.new("Part")
	q.Shape = shape or Enum.PartType.Block
	q.Size = size
	q.Color = col
	q.Material = Enum.Material.SmoothPlastic
	q.TopSurface, q.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch = true, false, false, false
	q.CastShadow = false
	q.Parent = parent
	return q
end

-- every part under `m` with where it stands now
local function rest(m: Instance): { [BasePart]: CFrame }
	local t = {}
	for _, q in m:GetDescendants() do
		if q:IsA("BasePart") then
			t[q] = q.CFrame
		end
	end
	return t
end

local function restore(t: { [BasePart]: CFrame })
	for q, cf in t do
		q.CFrame = cf
	end
end

-- a vertical rod (cable, piston, hanger) stretched between two heights
local function rod(q: BasePart, at: Vector3, top: number, bottom: number)
	local len = math.max(0.05, top - bottom)
	q.Size = Vector3.new(q.Size.X, len, q.Size.Z)
	q.CFrame = CFrame.new(at.X, (top + bottom) / 2, at.Z)
end

local function topOf(q: BasePart): number
	return q.Position.Y + q.Size.Y / 2
end

local function bottomOf(q: BasePart): number
	return q.Position.Y - q.Size.Y / 2
end

local function babyBox(): (number, number) -- world top and bottom of the baby
	if babyModel == nil then
		return origin.Position.Y, origin.Position.Y
	end
	local cf, size = babyModel:GetBoundingBox()
	return cf.Position.Y + size.Y / 2, cf.Position.Y - size.Y / 2
end

-- the top of the baby after this pick (the old baby or the new one, whichever is taller)
local function topAfter(): number
	local top = babyBox()
	if look.Body then
		local m = BabyLook.build(look)
		local cf, size = m:GetBoundingBox()
		local centre = origin.Position.Y + 0.1 + 1.5 * BABY_SCALE
		top = math.max(
			top,
			centre + (cf.Position.Y + size.Y / 2 - m:GetPivot().Position.Y) * BABY_SCALE
		)
		m:Destroy()
	end
	return top
end

-- hang the baby so its top is at `at` (the crane carries it by the head)
local function hangBaby(at: Vector3)
	if babyModel == nil then
		return
	end
	local top = babyBox()
	local pivot = babyModel:GetPivot().Position
	local home = (origin * CFrame.new(babyX, 0.1 + 1.5 * BABY_SCALE, 0)).Position
	babyLift = Vector3.new(at.X, at.Y - (top - pivot.Y), at.Z) - home
	placeBaby()
end

-- BODY, EYES & NOSE
local function stamp(i: number)
	local press = piece(machines[i], "Press")
	local piston = piece(press, "Piston") :: BasePart
	local r = rest(press)
	local size = piston.Size
	local at, pTop, pBottom = piston.Position, topOf(piston), bottomOf(piston)
	local low = math.huge
	for q in r do
		if q ~= piston then
			low = math.min(low, bottomOf(q))
		end
	end
	local drop = math.max(0, low - topAfter() - 0.05)
	local function set(d: number)
		for q, cf in r do
			if q ~= piston then
				q.CFrame = cf - Vector3.new(0, d, 0)
			end
		end
		rod(piston, at, pTop, pBottom - d)
	end
	animate(0.18, Enum.EasingStyle.Quad, function(t)
		set(drop * t)
	end)
	redrawBaby()
	puff(Vector3.new(at.X, low - drop, at.Z))
	task.wait(0.05)
	animate(0.35, Enum.EasingStyle.Back, function(t)
		set(math.min(drop, drop * (1 - t))) -- the bounce overshoots up, never down into the baby
	end)
	restore(r)
	piston.Size = size
end

-- COLOUR
local function craneDip(i: number)
	local m = machines[i]
	local colour = (Config.Colours :: any)[look.Colour] or C.CreamPaper
	local jib, hook = piece(m, "Jib"), piece(m, "Hook")
	local axis = (piece(jib, "Turret") :: BasePart).Position
	local pulley = piece(jib, "Pulley") :: BasePart
	local cable, block, curl =
		piece(hook, "Cable") :: BasePart,
		piece(hook, "HookBlock") :: BasePart,
		piece(hook, "HookCurl") :: BasePart
	local paint = piece(m, "Paint") :: BasePart
	local rimTop = topOf(piece(m, "Rim"))
	paint.Color = colour
	local r = rest(jib)
	local cableSize = cable.Size
	local pulleyLow = bottomOf(pulley)
	local hookLow = bottomOf(curl) -- the hook's bottom at rest
	local blockGap = topOf(block) - hookLow
	-- the hook may not come up into its pulley
	local highest = pulleyLow - 0.4 - blockGap
	-- swing `theta` round the turret with the hook's bottom at height `y`; returns the hook's bottom
	local function set(theta: number, y: number): Vector3
		y = math.min(y, highest)
		local spin = CFrame.new(axis) * CFrame.Angles(0, theta, 0) * CFrame.new(-axis)
		for q, cf in r do
			if q:IsDescendantOf(hook) then
				if q ~= cable then
					q.CFrame = (spin * cf) + Vector3.new(0, y - hookLow, 0)
				end
			else
				q.CFrame = spin * cf
			end
		end
		local p = pulley.Position
		rod(cable, p, pulleyLow, topOf(block))
		return Vector3.new(p.X, bottomOf(curl), p.Z)
	end
	local top0, bottom0 = babyBox()
	local tall = top0 - bottom0
	local carry = math.max(top0, rimTop + 0.8 + tall) -- the baby's top, clear of the rim
	local dip = paint.Position.Y - 2.5 + tall -- the baby's top, sunk into the paint
	-- down to the baby's head, then up with it
	animate(0.4, Enum.EasingStyle.Quad, function(t)
		set(0, hookLow + (top0 - hookLow) * t)
	end)
	animate(0.4, Enum.EasingStyle.Quad, function(t)
		hangBaby(set(0, top0 + (carry - top0) * t))
	end)
	-- swing out over the tin
	animate(0.8, Enum.EasingStyle.Quad, function(t)
		hangBaby(set(math.pi * t, carry))
	end)
	-- dip
	animate(0.35, Enum.EasingStyle.Quad, function(t)
		hangBaby(set(math.pi, carry + (dip - carry) * t))
	end)
	redrawBaby()
	hangBaby(set(math.pi, dip))
	puff(Vector3.new(paint.Position.X, paint.Position.Y + 0.5, paint.Position.Z), colour)
	task.wait(0.2)
	animate(0.45, Enum.EasingStyle.Quad, function(t)
		hangBaby(set(math.pi, dip + (carry - dip) * t))
	end)
	-- drips fall back into the tin
	local _, low = babyBox()
	for k = 1, 5 do
		local d = prop(room :: Model, Vector3.one * 0.6, colour, Enum.PartType.Ball)
		local from =
			Vector3.new(paint.Position.X + (k - 3) * 0.8, low, paint.Position.Z + ((k % 2) - 0.5))
		d.Position = from
		TweenService
			:Create(
				d,
				TweenInfo.new(0.3 + k * 0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{
					Position = Vector3.new(from.X, paint.Position.Y, from.Z),
				}
			)
			:Play()
		task.delay(0.7, function()
			d:Destroy()
		end)
	end
	task.wait(0.35)
	-- back over the belt, down onto it, let go
	animate(0.8, Enum.EasingStyle.Quad, function(t)
		hangBaby(set(math.pi * (1 - t), carry))
	end)
	animate(0.4, Enum.EasingStyle.Quad, function(t)
		hangBaby(set(0, carry + (top0 - carry) * t))
	end)
	babyLift = Vector3.zero
	placeBaby()
	animate(0.35, Enum.EasingStyle.Quad, function(t)
		set(0, top0 + (hookLow - top0) * t)
	end)
	restore(r)
	cable.Size = cableSize
end

-- PATTERN
local SPRAY = { Palette.Rarity.Mythic, Palette.Rarity.Rare, Palette.Feedback.Good, C.Butter }
local function spray(i: number)
	local m = machines[i]
	local can, stencil = piece(m, "SprayCan"), piece(m, "Stencil")
	local nozzle = piece(can, "Nozzle") :: BasePart
	local sheet, frame = piece(stencil, "Sheet") :: BasePart, piece(stencil, "Frame") :: BasePart
	local rc, rs = rest(can), rest(stencil)
	local hangers = {}
	for q in rs do
		if string.match(q.Name, "^Hanger") then
			table.insert(hangers, { Part = q, Size = q.Size, At = q.Position, Top = topOf(q) })
		end
	end
	local frameTop = topOf(frame)
	local drop = sheet.Position.Y - (origin.Position.Y + 0.1 + 1.5 * BABY_SCALE)
	local function setStencil(d: number)
		for q, cf in rs do
			if not string.match(q.Name, "^Hanger") then
				q.CFrame = cf - Vector3.new(0, d, 0)
			end
		end
		for _, h in hangers do
			rod(h.Part, h.At, h.Top, frameTop - d)
		end
	end
	local function setCan(down: number, side: number, shake: number)
		for q, cf in rc do
			q.CFrame = (cf + Vector3.new(side, -down, 0)) * CFrame.Angles(0, 0, shake)
		end
	end
	animate(0.4, Enum.EasingStyle.Quad, function(t)
		setStencil(drop * t)
	end)
	animate(0.2, Enum.EasingStyle.Quad, function(t)
		setCan(t * 1.5, 0, 0)
	end)
	-- the new marks fade in as the paint lands
	local fresh: { { Part: BasePart, T: number } } = {}
	local done = false
	local secs, t = 1.4, 0
	local nextPuff = 0
	while t < secs do
		t += RunService.RenderStepped:Wait()
		local side = math.sin(t / secs * math.pi * 3) * 2.6
		setCan(1.5, side, math.sin(t * 60) * 0.05)
		if t >= nextPuff then
			nextPuff = t + 0.025
			local tip = nozzle.Position - Vector3.new(0, nozzle.Size.Y / 2, 0)
			local d = prop(
				room :: Model,
				Vector3.one * 0.7,
				SPRAY[math.random(#SPRAY)],
				Enum.PartType.Ball
			)
			d.Material = Enum.Material.Neon
			d.Position = tip
			TweenService:Create(d, TweenInfo.new(0.5), {
				Position = tip
					+ Vector3.new((math.random() - 0.5) * 3, -4.5, (math.random() - 0.5) * 2.5),
				Size = Vector3.one * 2.2,
				Transparency = 0.9,
			}):Play()
			task.delay(0.5, function()
				d:Destroy()
			end)
		end
		if not done and t > secs * 0.3 then
			done = true
			local b, before = redrawBaby()
			if b then
				for _, q in newParts(b, before) do
					table.insert(fresh, { Part = q, T = q.Transparency })
					q.Transparency = 1
				end
			end
		end
		local k = math.clamp((t - secs * 0.3) / (secs * 0.6), 0, 1)
		for _, f in fresh do
			f.Part.Transparency = f.T + (1 - f.T) * (1 - k)
		end
	end
	for _, f in fresh do
		f.Part.Transparency = f.T
	end
	animate(0.2, Enum.EasingStyle.Quad, function(k)
		setCan(1.5 * (1 - k), 0, 0)
	end)
	animate(0.45, Enum.EasingStyle.Quad, function(k)
		setStencil(drop * (1 - k))
	end)
	restore(rc)
	restore(rs)
	for _, h in hangers do
		h.Part.Size = h.Size
	end
end

-- OUTFIT
local function curtain(i: number)
	local m = machines[i]
	local centre = (piece(m, "RailRing") :: BasePart).Position
	local panels = {}
	for q, cf in rest(piece(m, "Curtain")) do
		local d = q.Position - centre
		table.insert(panels, { Part = q, CF = cf, A = math.atan2(d.Z, d.X) })
	end
	table.sort(panels, function(a, b)
		return a.A < b.A
	end)
	-- closed: spread evenly round the ring, centred on the bunch
	local mid = (panels[1].A + panels[#panels].A) / 2
	for k, pn in panels do
		pn.Shut = mid + (k - (#panels + 1) / 2) * 2 * math.pi / #panels
	end
	local function set(f: number, wobble: number)
		for k, pn in panels do
			local a = pn.A + (pn.Shut - pn.A) * f + math.sin(os.clock() * 25 + k) * wobble
			pn.Part.CFrame = CFrame.new(centre)
				* CFrame.Angles(0, pn.A - a, 0)
				* CFrame.new(-centre)
				* pn.CF
		end
	end
	animate(0.55, Enum.EasingStyle.Quad, function(t)
		set(t, 0)
	end)
	local bulbs = {}
	for _, q in m:GetDescendants() do
		if q:IsA("BasePart") and string.match(q.Name, "^Scallop") then
			table.insert(bulbs, { Part = q, Colour = q.Color })
		end
	end
	local t, changed = 0, false
	while t < 0.9 do
		t += RunService.RenderStepped:Wait()
		set(1, 0.04)
		for k, b in bulbs do -- the bulbs chase round the crown
			local lit = math.floor(t * 12 + k) % 2 == 0
			b.Part.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
			b.Part.Color = if lit then C.Butter else b.Colour
		end
		if not changed and t > 0.45 then
			changed = true
			redrawBaby()
		end
	end
	for _, b in bulbs do
		b.Part.Material = Enum.Material.SmoothPlastic
		b.Part.Color = b.Colour
	end
	animate(0.5, Enum.EasingStyle.Quad, function(k)
		set(1 - k, 0)
	end)
	for _, pn in panels do
		pn.Part.CFrame = pn.CF
	end
	puff(centre - Vector3.new(0, centre.Y - origin.Position.Y - 5, 0), C.Butter)
end

-- ACCESSORY
local function claw(i: number)
	local m = machines[i]
	local cl = piece(m, "Claw")
	local hub, cable = piece(cl, "Hub") :: BasePart, piece(cl, "Cable") :: BasePart
	local winchLow = bottomOf(piece(m, "Winch"))
	local up = (piece(m, "Bell") :: BasePart).Position.Y - hub.Position.Y
	local r = rest(cl)
	local cableSize = cable.Size
	local hub0 = hub.Position
	local prongs = {}
	for k = 1, 3 do
		local pr = piece(cl, "Prong" .. k)
		local cf = pr:GetBoundingBox()
		local out = Vector3.new(cf.Position.X - hub0.X, 0, cf.Position.Z - hub0.Z).Unit
		table.insert(prongs, {
			R = rest(pr),
			Hinge = hub0 - Vector3.new(0, hub.Size.Y * 0.35, 0) + out * hub.Size.X * 0.4,
			Axis = out:Cross(Vector3.yAxis),
		})
	end
	local inProng: { [BasePart]: boolean } = {}
	for _, pr in prongs do
		for q in pr.R do
			inProng[q] = true
		end
	end
	local function set(rise: number, open: number)
		local lift = Vector3.new(0, rise, 0)
		for q, cf in r do
			if q ~= cable and not inProng[q] then
				q.CFrame = cf + lift
			end
		end
		for _, pr in prongs do
			local h = pr.Hinge + lift
			local turn = CFrame.new(h) * CFrame.fromAxisAngle(pr.Axis, open) * CFrame.new(-h)
			for q, cf in pr.R do
				q.CFrame = turn * (cf + lift)
			end
		end
		rod(cable, hub.Position, winchLow, topOf(hub))
	end
	-- the new piece: made now, hidden until the claw has it
	local b, before = redrawBaby()
	local pieces: { { Part: BasePart, CF: CFrame } } = {}
	local pieceTop = -math.huge
	if b then
		for _, q in newParts(b, before) do
			table.insert(pieces, { Part = q, CF = q.CFrame })
			q.LocalTransparencyModifier = 1
			pieceTop = math.max(pieceTop, topOf(q))
		end
	end
	-- where the hub is when the piece sits on the baby: just above it
	local land = if #pieces > 0
		then pieceTop + hub.Size.Y * 0.6 - hub0.Y
		else topAfter() + 1 - hub0.Y
	local function carry(rise: number)
		for _, pc in pieces do
			pc.Part.CFrame = pc.CF + Vector3.new(0, rise - land, 0)
		end
	end
	animate(0.6, Enum.EasingStyle.Quad, function(t)
		set(up * t, 0.5 * t)
	end)
	animate(0.15, Enum.EasingStyle.Quad, function(t)
		set(up, 0.5 - 0.6 * t)
	end)
	carry(up)
	for _, pc in pieces do
		pc.Part.LocalTransparencyModifier = 0
	end
	task.wait(0.15)
	animate(0.8, Enum.EasingStyle.Quad, function(t)
		local y = up + (land - up) * t
		set(y, -0.1)
		carry(y)
	end)
	animate(0.15, Enum.EasingStyle.Quad, function(t)
		set(land, -0.1 + 0.6 * t)
	end)
	carry(land)
	animate(0.5, Enum.EasingStyle.Quad, function(t)
		set(land * (1 - t), 0.5 * (1 - t))
	end)
	restore(r)
	cable.Size = cableSize
end

-- the lamp on top lights up while its machine works (the outfit booth's bulbs do instead).
-- Teal, not butter: the room is warm orange and a yellow lamp vanished into it; teal is the
-- warm room's opposite on the colour wheel, so a working machine reads from across the room.
local function glow(i: number, on: boolean)
	local m = machines[i]
	if m == nil then
		return
	end
	for _, q in m:GetDescendants() do
		if q:IsA("BasePart") and string.match(q.Name, "^Lamp%.?%d*$") then
			q.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
			if q:GetAttribute("OffColour") == nil then
				q:SetAttribute("OffColour", q.Color)
			end
			q.Color = if on then C.PostboxTeal else q:GetAttribute("OffColour") :: Color3
			local light = q:FindFirstChildOfClass("PointLight")
			if on and light == nil then
				light = Instance.new("PointLight")
				light.Color = C.PostboxTeal
				light.Range = 9 -- a soft teal pool round the lamp: noticed, not blinding
				light.Brightness = 1.6
				light.Shadows = false
				light.Parent = q
			elseif not on and light then
				-- faded rather than cut, so the lighting never keeps a stale glow on the wall
				local l = light
				TweenService:Create(l, TweenInfo.new(0.3), { Brightness = 0 }):Play()
				task.delay(0.35, function()
					l:Destroy()
				end)
			end
		end
	end
end

local function machine(i: number, rowId: string)
	if stamping then
		queued = { I = i, Row = rowId }
		return
	end
	shown[rowId] = look[rowId]
	if room == nil or babyModel == nil and rowId ~= "Body" then
		redrawBaby()
		return
	end
	stamping = true
	Sounds.play(rowId)
	if rowId ~= "Outfit" then
		glow(i, true)
	end
	if rowId == "Body" or rowId == "Face" then
		stamp(i)
	elseif rowId == "Colour" then
		craneDip(i)
	elseif rowId == "Pattern" then
		spray(i)
	elseif rowId == "Outfit" then
		curtain(i)
	else
		claw(i)
	end
	Sounds.play("Ready") -- done: you can hear it's time for the next machine
	task.wait(0.5) -- the lamp stays lit a moment after the move, so you catch it
	glow(i, false)
	stamping = false
	local q = queued
	queued = nil
	if q then
		machine(q.I, q.Row)
	end
end

local function refresh()
	local cur = Config.Rows[station]
	local curOpt = if cursor > 0 then cur.Options[cursor] else nil
	for rowId, opts in optionButtons do
		for opt, b in opts do
			local stroke = b:FindFirstChildOfClass("UIStroke") :: UIStroke
			local on = look[rowId] == opt
			local hover = rowId == cur.Id and opt == curOpt
			stroke.Color = if hover then C.StampRed elseif on then C.Butter else C.InkPlum
			stroke.Thickness = if hover or on then 5 else 2
		end
	end
	for rowId, chip in chips do
		local want = request and request.Want[rowId]
		-- "Your choice" rows go green as soon as you pick anything
		local ok = if want then look[rowId] == want else look[rowId] ~= nil
		chip.BackgroundColor3 = if ok then GOOD else C.PaperShade
	end
	for i, st in strips do
		st.Visible = i == station
	end
	for i, t in tabs do
		local on = i == station
		local open = look.Body ~= nil or Config.Rows[i].Id == "Body"
		t.BackgroundColor3 = if on then MACHINE_COLOURS[i] else C.PaperShade
		t.TextColor3 = if on then C.CreamPaper elseif open then C.InkPlum else C.MutedPlum
		t.TextStrokeTransparency = if on then 0 else 1
	end
	local ready = true
	for id in NEEDED do
		if look[id] == nil then
			ready = false
		end
	end
	doneButton.BackgroundColor3 = if ready then C.StampRed else C.MutedPlum
	-- the colour machine's tin holds the colour you picked (cream paint until you pick)
	local tin = not stamping
		and Config.Rows
		and room
		and machines[table.find(rowIds(), "Colour") or 0]
	if tin then
		local c = (Config.Colours :: any)[look.Colour] or C.CreamPaper
		for _, q in tin:GetDescendants() do
			if
				q:IsA("BasePart") and string.match(q.Name, "^Paint")
				or string.match(q.Name, "^Drip")
			then
				(q :: BasePart).Color = c
			end
		end
	end
	local lv = myLevel()
	for opt, badge in newBadges do
		badge.Visible = ((Config.Unlock :: any)[opt] or 1) == lv and lv > 1 and not tried[opt]
	end
end

local function dropRoom()
	if judge then
		judge:destroy()
		judge = nil
	end
	if roomLights then
		roomLights:Destroy()
		roomLights = nil
	end
	rays = nil
	if room then
		room:Destroy()
		room = nil
	end
end

-- Roblox only lights the space near the camera, and a phone takes a moment to light a room
-- the camera has just arrived in: a cream curtain hides that, then lifts once it's lit.
-- Lighting fills in over drawn frames, not seconds, so a slow PC needs longer: the curtain
-- waits for the room's meshes to load and for LIT_FRAMES frames, at least 2.2 s, at most 6 s.
local LIT_FRAMES = 45
local cover: Frame
local coverText: TextLabel
local coverToken = 0
local function coverWhileLit()
	coverToken += 1
	local my = coverToken
	cover.BackgroundTransparency = 0
	coverText.TextTransparency = 0
	cover.Visible = true
	task.spawn(function()
		local n = 0
		while coverToken == my and cover.Visible do
			coverText.Text = "Workshop" .. string.rep(".", n % 4)
			n += 1
			task.wait(0.3)
		end
	end)
	task.spawn(function()
		local t0 = os.clock()
		local frames = 0
		local count = RunService.RenderStepped:Connect(function()
			frames += 1
		end)
		local loaded = room == nil
		if room then
			task.spawn(function()
				pcall(ContentProvider.PreloadAsync, ContentProvider, { room :: Instance })
				loaded = true
			end)
		end
		while
			coverToken == my
			and os.clock() - t0 < 6
			and (os.clock() - t0 < 2.2 or frames < LIT_FRAMES or not loaded)
		do
			task.wait()
		end
		count:Disconnect()
		if coverToken ~= my then
			return
		end
		TweenService:Create(coverText, TweenInfo.new(0.35), { TextTransparency = 1 }):Play()
		local tw = TweenService:Create(cover, TweenInfo.new(0.35), { BackgroundTransparency = 1 })
		tw.Completed:Once(function()
			if coverToken == my then
				cover.Visible = false
			end
		end)
		tw:Play()
	end)
end

local catchGui: Frame? = nil -- the catch minigame's layer (catchGame, below)
local function closeBuilder()
	if catchGui then
		catchGui:Destroy()
		catchGui = nil
	end
	if builder.Visible then
		sendPreview(nil)
		showOthers()
	end
	builder.Visible = false
	Players.LocalPlayer:SetAttribute("InWorkshop", nil)
	game:GetService("GuiService").TouchControlsEnabled = true
	judgeBoard, judgeTips, judgeHead = nil, {}, nil
	warmAmbient(false)
	dropRoom()
	if babyHolder then
		babyHolder:Destroy()
		babyHolder = nil
	end
	babyModel = nil
	revealing = false
	local cam = workspace.CurrentCamera
	if saved then
		cam.CameraType = saved.Type
		cam.FieldOfView = saved.Fov
		saved = nil
	end
end

-- DONE: send the baby and roll it to the middle for the reveal (the result plays it out,
-- showResult); the time running out sends whatever you have
local function finish(force: boolean?)
	if revealing then
		return
	end
	local missing = {}
	for _, row in Config.Rows do
		if NEEDED[row.Id] and look[row.Id] == nil then
			table.insert(missing, NEEDED[row.Id])
		end
	end
	if #missing > 0 and not force then
		showToast("Pick " .. table.concat(missing, ", ") .. " first!")
		return
	end
	-- a machine still working on the baby: send once it (and any queued pick) has finished
	if stamping or queued then
		if not force then
			showToast("Wait for the machine!")
			return
		end
		while stamping or queued do
			task.wait()
		end
		if revealing then
			return
		end
	end
	local sent = Config.default() :: any
	for k, v in look do
		sent[k] = v
	end
	look = sent
	shown = table.clone(sent)
	Sounds.play("Done")
	Net.fire("WorkshopBuild", look)
	eventEnds = nil
	revealing = true
	for _, c in builder:GetChildren() do
		if c:IsA("GuiObject") and c ~= requestTitle then
			c.Visible = false
		end
	end
	if babyModel == nil then
		redrawBaby()
	end
	-- no answer (the server turned it down): close anyway
	task.delay(5, function()
		if revealing then
			closeBuilder()
		end
	end)
end

-- the reveal: the baby spins in the middle, confetti, a SPARKLE BABY now and then
-- The reveal's backdrop: a teal wall with butter and cream rays turning slowly behind the
-- baby, and a round butter stage under it, like a prize shown off.
local function revealStage(m: Model)
	rp(m, "RevealBack", Vector3.new(170, 160, 1), CFrame.new(0, 40, -12), C.PostboxTeal)
	local burst = Instance.new("Model")
	burst.Name = "Rays"
	local n = 14
	for k = 1, n do
		local a = (k - 0.5) / n * 2 * math.pi
		local ray = rp(
			burst,
			"Ray",
			Vector3.new(7, 90, 0.4),
			CFrame.new(0, 9, -11) * CFrame.Angles(0, 0, a) * CFrame.new(0, 45, 0),
			if k % 2 == 0 then C.Butter else C.CreamPaper
		)
		ray.Transparency = 0.15
	end
	burst.WorldPivot = origin * CFrame.new(0, 9, -11)
	burst.Parent = m
	rays = burst
	rp(
		m,
		"Stage",
		Vector3.new(2, 16, 16),
		CFrame.new(0, -3.4, 0) * CFrame.Angles(0, 0, math.rad(90)),
		C.Butter,
		Enum.PartType.Cylinder
	)
	rp(
		m,
		"StageRim",
		Vector3.new(1.6, 17, 17),
		CFrame.new(0, -3.9, 0) * CFrame.Angles(0, 0, math.rad(90)),
		C.Walnut,
		Enum.PartType.Cylinder
	)
end

local function reveal(r: any)
	local m = babyModel
	if m == nil or room == nil then
		closeBuilder()
		return
	end
	-- just the baby: the machines and belt go
	local keep = {
		Floor = true,
		Wall = true,
		Skirting = true,
		Stripe = true,
		Side = true,
	}
	for _, part in room:GetChildren() do
		if part:IsA("BasePart") and not keep[part.Name] then
			part.Transparency = 1
			for _, g in part:GetChildren() do
				if g:IsA("SurfaceGui") then
					g.Enabled = false
				end
			end
		end
	end
	for _, mc in machines do
		mc.Parent = nil
	end
	revealStage(room)
	local at = origin.Position + Vector3.new(0, 1.5 * BABY_SCALE, 0)
	local colours = { C.Butter, C.StampRed, C.PostboxTeal, Palette.Rarity.Epic }
	for k = 1, 4 do
		puff(at + Vector3.new(0, k * 0.8, 0), colours[k])
	end
	if r.Sparkle then
		look.Sparkle = true
		local sp = Instance.new("Sparkles")
		sp.SparkleColor = C.Butter
		sp.Parent = m.PrimaryPart
		showToast("SPARKLE BABY! +" .. tostring(Config.SparkleGems) .. " gems!")
	end
	task.delay(2.8, closeBuilder)
end

local function fillRequest(req: any)
	for _, c in requestBody:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	chips = {}
	requestTitle.Text = "The " .. req.Family .. " want:"
	-- the picture: the parts they asked for (a missing body shows a round one with a "?")
	local pic: any = table.clone(req.Want)
	pictureAny.Visible = pic.Body == nil
	pic.Body = pic.Body or "Round"
	drawPicture(pic)
	for k, row in Config.Rows :: any do
		if row.Ask == false then
			continue
		end
		if CATCH and row.Id == "Body" then
			continue -- the body is already on
		end
		local want = req.Want[row.Id]
		local chip = Instance.new("Frame")
		chip.LayoutOrder = k
		chip.BackgroundColor3 = C.PaperShade
		dress(chip, 6, 2)
		chip.Parent = requestBody
		-- "EYES" -> "Eyes: Big Eyes"
		local name = row.Label:lower():gsub("(%a)(%a*)", function(a, b)
			return a:upper() .. b
		end)
		local text = name .. ": " .. ((Config.Names :: any)[want] or want or "?")
		-- (not grey: grey read as locked to kids; it goes green once you've picked one)
		local l = label(chip, "TextLabel", text, C.InkPlum)
		l.Position = UDim2.fromOffset(6, 3)
		l.Size = UDim2.new(1, if want and row.Id == "Colour" then -30 else -12, 1, -6)
		l.TextXAlignment = Enum.TextXAlignment.Left
		if want and row.Id == "Colour" then
			local sw = Instance.new("Frame")
			sw.AnchorPoint = Vector2.new(1, 0.5)
			sw.Position = UDim2.new(1, -4, 0.5, 0)
			sw.Size = UDim2.fromOffset(14, 14)
			sw.BackgroundColor3 = (Config.Colours :: any)[want]
			dress(sw, 7, 2)
			sw.Parent = chip
		end
		chips[row.Id] = chip
	end
	requestBody.Visible = true
end

-- a drawn mark filling `f`: a big green tick (right part) or a soft yellow X (missed, not red:
-- it shouldn't punish, 2026-11-22). Bars, not a font glyph, so it's the same everywhere.
local function drawMark(f: GuiObject, good: boolean)
	for _, c in f:GetChildren() do
		if c.Name == "Bar" then
			c:Destroy()
		end
	end
	local col = if good then Palette.Feedback.Good else Palette.Feedback.Warn
	local bars = if good
		then { { 0.3, 0.62, 0.42, 45 }, { 0.6, 0.48, 0.78, -55 } }
		else { { 0.5, 0.5, 0.86, 45 }, { 0.5, 0.5, 0.86, -45 } }
	for _, b in bars do
		local bar = Instance.new("Frame")
		bar.Name = "Bar"
		bar.BackgroundColor3 = col
		bar.BorderSizePixel = 0
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromScale(b[1], b[2])
		bar.Size = UDim2.fromScale(b[3], 0.2)
		bar.Rotation = b[4]
		bar.ZIndex = f.ZIndex + 1
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = bar
		local st = Instance.new("UIStroke")
		st.Color = C.InkPlum
		st.Thickness = 2.5
		st.Parent = bar
		bar.Parent = f
	end
end

-- CATCH MODE (the default build). The body is already on: four rounds, EYES, NOSE, COLOUR,
-- ACCESSORY. A row of parts sits still on the bar across the top; one is the wanted part and
-- glows green. A selector box sweeps back and forth over the row (2026-11-22: it was a moving
-- belt, and the part you picked rode away). Pull the LEVER (drag it, tap it, Space or an arrow
-- key) while the box is on the green part and it flies down onto the baby; pull on another and
-- that one goes on. Right = sparkles, squash, a big green tick; wrong = a soft yellow X and a
-- wobble. The result shows a tick per right part, an X per miss; never a fail.
local CATCH_ROWS = { "Face", "Nose", "Colour", "Extra" }
local CATCH_SPEED = { 1, 1.2, 1.25, 1.3 } -- per round: gentle, for under-10s
local CATCH_SOUND = { Face = "Face", Nose = "Face", Colour = "Body", Extra = "Body" }
local CATCH_TITLE = {
	[0] = "SILLY MONSTER!",
	"CUTE MONSTER!",
	"GOOD MONSTER!",
	"GREAT MONSTER!",
	"PERFECT MONSTER!",
}
local STORK_LINES = {
	"Interesting choice...",
	"Okay, Picasso!",
	"I wonder what the parents will say...",
	"Well... that's a nose!",
}
local CARD = 104 -- a part card's size, px
local catchPerfect: number? = nil -- right parts this build (the result shows ticks and Xs)

local function catchGame(req: any)
	-- the belt's pace: 1.6x from the first baby (2026-11-22: the tutorial's 1x was too slow to
	-- be fun), then 1.75x
	local done = (player:GetAttribute("Deliveries") :: number?) or 0
	local beltPace = if done < 5 then 1.6 else 1.75
	local sg = builder:FindFirstAncestorOfClass("ScreenGui")
	if sg == nil then
		return
	end
	-- the order card and EXIT stay; the machines' tray and buttons go
	for _, c in builder:GetChildren() do
		if c:IsA("GuiObject") and c ~= orderCard and c ~= closeButton then
			c.Visible = false
		end
	end
	local body = req.Want.Body or "Round"
	look.Body, shown.Body = body, body
	redrawBaby()
	catchPerfect = 0
	local layer = Instance.new("Frame")
	layer.Name = "Catch"
	layer.BackgroundTransparency = 1
	layer.Size = UDim2.fromScale(1, 1)
	layer.ZIndex = 40
	layer.Parent = sg
	catchGui = layer
	-- the stage's backdrop runs to the screen's real edges; the layout keeps the controls in
	-- the safe area itself
	local clipWas = sg.ClipToDeviceSafeArea
	sg.ClipToDeviceSafeArea = false
	layer.Destroying:Once(function()
		sg.ClipToDeviceSafeArea = clipWas
	end)

	-- THE STAGE (2026-11-21 rebuild): the catch game is flat 2D over the room, laid out every
	-- frame from the screen itself, so it fits phones, laptops, tablets and TVs alike:
	--   top strip:  Roblox's buttons (left) and EXIT (right)
	--   the lane:   the parts wheel, full width, under that strip
	--   the stage:  the order card (left), the lever beside it, the baby, the stork (right)
	-- Sizes come from the stage's height, capped by its width; a console adds a TV-safe margin.
	-- (The 3D room stays behind it: the reveal after the last round still plays in there.)
	local W0 = Palette.Workshop
	local function box(parent: Instance, colour: Color3, z: number, t: number?): Frame
		local f = Instance.new("Frame")
		f.BackgroundColor3 = colour
		f.BackgroundTransparency = t or 0
		f.BorderSizePixel = 0
		f.ZIndex = z
		f.Parent = parent
		return f
	end
	local function oval(f: GuiObject)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = f
	end
	-- the room, flat: warm wallpaper fading down to the floor, kraft floorboards, a walnut skirting
	local backdrop = box(builder, W0.Wall, 0)
	backdrop.Name = "CatchBackdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	local wg = Instance.new("UIGradient")
	wg.Rotation = 90
	wg.Color = ColorSequence.new(W0.Wall, C.PaperShade)
	wg.Parent = backdrop
	local stripes: { Frame } = {}
	for k = 1, 90 do -- placed by the layout, every STRIPE px across the whole backdrop
		local st = box(backdrop, W0.WallStripe, 0, 0.4)
		stripes[k] = st
	end
	local floor = box(backdrop, C.ParcelKraft, 0)
	local skirting = box(backdrop, C.Walnut, 0)
	layer.Destroying:Once(function()
		backdrop:Destroy()
	end)
	-- the belt the parts ride: walnut with plum edges and rollers that turn with it
	local belt = box(layer, C.Walnut, 40)
	local bst = Instance.new("UIStroke")
	bst.Color, bst.Thickness = C.InkPlum, 4
	bst.Parent = belt
	belt.ClipsDescendants = true
	local rollers: { Frame } = {}
	for k = 1, 90 do
		local r = box(belt, C.InkPlum, 40, 0.75) -- a slat: they slide with the parts
		r.AnchorPoint = Vector2.new(0.5, 0.5)
		rollers[k] = r
	end
	local beltShift = 0
	-- the baby's spot: a butter glow behind it (a pedestal read as a health bar: gone)
	local spot = box(layer, C.Butter, 40, 0.7)
	spot.AnchorPoint = Vector2.new(0.5, 0.5)
	oval(spot)
	local storkShadow = box(layer, C.InkPlum, 40, 0.75)
	storkShadow.AnchorPoint = Vector2.new(0.5, 0.5)
	oval(storkShadow)
	-- the order card's size is ours while this runs (fitUi would grow it off a phone's screen)
	local cardScale = orderCard:FindFirstChildOfClass("UIScale")
	if cardScale then
		table.remove(scales, table.find(scales, cardScale) or 0)
		layer.Destroying:Once(function()
			table.insert(scales, cardScale)
		end)
	end

	-- the order card dressed as a clipboard, like the stork's: walnut board, butter clip
	local cardWas = orderCard.BackgroundColor3
	local titleWas = requestTitle.TextColor3
	orderCard.BackgroundColor3 = C.Walnut
	requestTitle.TextColor3 = C.CreamPaper
	local orderClip = box(orderCard, C.Butter, 20)
	orderClip.AnchorPoint = Vector2.new(0.5, 0.5)
	orderClip.Position = UDim2.fromScale(0.5, 0)
	orderClip.Size = UDim2.fromOffset(84, 26)
	dress(orderClip, 6, 3)
	-- on it, no reading needed: the part to catch now, big (it slides away when caught and
	-- the next slides in), and under it the four steps as little pictures:
	--   to come: pale and still | now: butter, a pulse and an arrow over it |
	--   right: green with a big tick | caught something else: kraft, showing what you caught,
	--   with a soft yellow X (not red: it shouldn't punish)
	local cardKids = {}
	for _, c in orderCard:GetChildren() do
		if c:IsA("GuiObject") and c ~= orderClip and c.Visible then
			c.Visible = false
			table.insert(cardKids, c)
		end
	end
	local function partLook(rowId: string, opt: string?): any
		local l: any = { Body = look.Body or "Round", Colour = "Cream" }
		if opt then
			l[rowId] = opt
		end
		if rowId == "Colour" or opt == nil then
			l.Face = l.Face or "TwoEyes"
		end
		return l
	end
	-- top: the whole baby they ordered (what to compare yours to); under it the four parts
	-- in a 2x2 grid, big enough to see; at the bottom a tag saying which part is now
	local target = box(orderCard, C.CreamPaper, 5)
	target.AnchorPoint = Vector2.new(0.5, 0)
	target.Position = UDim2.new(0.5, 0, 0, 22)
	target.Size = UDim2.new(0.46, 0, 0.46, 0) -- smaller: the parts grid gets the room
	dress(target, 14, 4)
	local tAspect = Instance.new("UIAspectRatioConstraint")
	tAspect.Parent = target
	local tvp, tdraw = babyView(target, 9)
	tvp.Size = UDim2.fromScale(1, 1)
	tvp.ZIndex = 6
	local wanted: any = table.clone(req.Want)
	wanted.Body = wanted.Body or "Round"
	tdraw(wanted)
	-- the tag: "NOW" small, the part's name big, on a butter tag at the card's foot
	local tag = box(orderCard, C.Butter, 6)
	tag.AnchorPoint = Vector2.new(0.5, 1)
	tag.Position = UDim2.new(0.5, 0, 1, -10)
	tag.Size = UDim2.new(0.9, 0, 0, 40)
	dress(tag, 12, 3)
	local tword = label(tag, "TextLabel", "", C.InkPlum)
	tword.Font = Enum.Font.LuckiestGuy
	tword.Position = UDim2.fromScale(0.05, 0.08)
	tword.Size = UDim2.fromScale(0.9, 0.84)
	tword.ZIndex = 7
	local stepRow = box(orderCard, C.Walnut, 5, 1)
	stepRow.AnchorPoint = Vector2.new(0.5, 0)
	stepRow.Size = UDim2.new(0.9, 0, 0.9, 0)
	local stepAspect = Instance.new("UIAspectRatioConstraint")
	stepAspect.Parent = stepRow
	local stepList = Instance.new("UIGridLayout")
	stepList.CellSize = UDim2.fromScale(0.46, 0.46)
	stepList.CellPadding = UDim2.fromScale(0.06, 0.06)
	stepList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	stepList.SortOrder = Enum.SortOrder.LayoutOrder
	stepList.Parent = stepRow
	-- the grid sits between the picture and the tag, as big as the gap allows
	local function placeGrid()
		local h = orderCard.AbsoluteSize.Y
		local w = orderCard.AbsoluteSize.X
		local cs1 = orderCard:FindFirstChildOfClass("UIScale")
		local k1 = if cs1 then cs1.Scale else 1
		if h <= 0 then
			return
		end
		local top = target.AbsolutePosition.Y
			- orderCard.AbsolutePosition.Y
			+ target.AbsoluteSize.Y
			+ 12 * k1
		local room = h - top - 62 * k1
		local side = math.max(40, math.min(room, w * 0.9))
		stepRow.Position = UDim2.new(0.5, 0, 0, top / k1)
		stepRow.Size = UDim2.fromOffset(side / k1, side / k1)
	end
	type Step = {
		f: Frame,
		draw: (any) -> (),
		vp: ViewportFrame,
		sc: UIScale,
		badge: Frame,
		st: UIStroke?,
	}
	local steps: { Step } = {}
	for k, rowId in CATCH_ROWS do
		local f = box(stepRow, C.PaperShade, 6)
		f.LayoutOrder = k
		local a = Instance.new("UIAspectRatioConstraint")
		a.Parent = f
		dress(f, 10, 3)
		local vp, draw = babyView(f, 9)
		vp.Size = UDim2.fromScale(1, 1)
		vp.ZIndex = 7
		draw(partLook(rowId, req.Want[rowId]))
		local sc = Instance.new("UIScale")
		sc.Parent = f
		local badge = Instance.new("Frame") -- the tick or X on the step (drawMark)
		badge.BackgroundTransparency = 1
		badge.AnchorPoint = Vector2.new(1, 0)
		badge.Position = UDim2.new(1, 6, 0, -8)
		badge.Size = UDim2.fromScale(0.6, 0.6)
		badge.ZIndex = 9
		badge.Parent = f
		badge.Visible = false
		steps[k] = {
			f = f,
			draw = draw,
			vp = vp,
			sc = sc,
			badge = badge,
			st = f:FindFirstChildOfClass("UIStroke"),
		}
	end
	local stepArrow = label(orderCard, "TextLabel", "▼", C.Butter)
	stepArrow.AnchorPoint = Vector2.new(0.5, 1)
	stepArrow.Size = UDim2.fromOffset(26, 22)
	stepArrow.TextStrokeColor3 = C.InkPlum
	stepArrow.TextStrokeTransparency = 0
	stepArrow.ZIndex = 9
	local function paintStep(k: number, kind: string)
		local st = steps[k]
		st.f.BackgroundColor3 = if kind == "now"
			then C.Butter
			elseif kind == "right" then Palette.Feedback.Good
			elseif kind == "other" then C.ParcelKraft
			else C.PaperShade
		if st.st then
			st.st.Color = if kind == "todo" then C.MutedPlum else C.InkPlum
		end
		st.vp.ImageTransparency = if kind == "todo" then 0.45 else 0
		st.badge.Visible = kind == "right" or kind == "other"
		if st.badge.Visible then
			drawMark(st.badge, kind == "right")
		end
	end
	for k in steps do
		paintStep(k, "todo")
	end
	local function showStep(n: number) -- the big picture slides in from the right
		local rowId = CATCH_ROWS[n]
		local want = req.Want[rowId]
		local name = ""
		for _, r in Config.Rows :: any do
			if r.Id == rowId then
				name = r.Label
			end
		end
		tword.Text = name
		local ts = Instance.new("UIScale") -- the tag pops as it changes
		ts.Scale = 0.6
		ts.Parent = tag
		TweenService:Create(ts, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		task.delay(0.35, function()
			ts:Destroy()
		end)
		paintStep(n, "now")
	end
	local function stepDone(n: number, rowId: string, got: string, good: boolean)
		local st = steps[n]
		st.draw(partLook(rowId, got)) -- what you caught, right or not
		paintStep(n, if good then "right" else "other")
		st.sc.Scale = 1
		if good then
			TweenService:Create(st.sc, TweenInfo.new(0.12), { Scale = 1.3 }):Play()
			task.delay(0.12, function()
				TweenService:Create(st.sc, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 })
					:Play()
			end)
		else
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < 0.35 and st.f.Parent do
					st.f.Rotation = math.sin((os.clock() - t0) * 40)
						* 8
						* (1 - (os.clock() - t0) / 0.35)
					RunService.RenderStepped:Wait()
				end
				st.f.Rotation = 0
			end)
		end
	end
	-- the old rows can be shown again while the card is up (a refresh of the request): only
	-- the new card shows, every frame, until it goes (2026-11-22: both were on the clipboard)
	local mine =
		{ [orderClip] = true, [target] = true, [tag] = true, [stepRow] = true, [stepArrow] = true }
	local guard = RunService.Heartbeat:Connect(function()
		for _, c in orderCard:GetChildren() do
			if c:IsA("GuiObject") and c.Visible and not mine[c] then
				c.Visible = false
				if not table.find(cardKids, c) then
					table.insert(cardKids, c)
				end
			end
		end
	end)
	layer.Destroying:Once(function()
		guard:Disconnect()
		orderCard.BackgroundColor3 = cardWas
		requestTitle.TextColor3 = titleWas
		orderClip:Destroy()
		for _, c in { target, tag, stepRow, stepArrow } do
			c:Destroy()
		end
		for _, c in cardKids do
			c.Visible = true
		end
	end)

	-- the baby, big: a picture of the 3D baby (squash, stretch and wobble move the frame)
	local babyFrame = Instance.new("Frame")
	babyFrame.AnchorPoint = Vector2.new(0.5, 1)
	babyFrame.BackgroundTransparency = 1
	babyFrame.ZIndex = 44
	babyFrame.Parent = layer
	local babySquash = Instance.new("UIScale")
	babySquash.Parent = babyFrame
	local bigVp, drawBig = babyView(babyFrame, 7.5)
	bigVp.Size = UDim2.fromScale(1, 1)
	bigVp.ZIndex = 44
	bigVp.Ambient = C.PaperShade
	bigVp.LightColor = C.CreamPaper
	bigVp.LightDirection = Vector3.new(-0.6, -1, -0.4)
	drawBig(look)

	-- the stork judge: the real rig, three-quarter on, facing the baby, lit warm from the upper
	-- left like the baby, with a clipboard held at its chest
	local STORK_YAW = 135 -- degrees: beak toward the baby (screen left), turned a little to us
	local storkVp = Instance.new("ViewportFrame")
	storkVp.AnchorPoint = Vector2.new(0.5, 1)
	storkVp.BackgroundTransparency = 1
	storkVp.Ambient = C.PaperShade
	storkVp.LightColor = C.CreamPaper
	storkVp.LightDirection = Vector3.new(-0.6, -1, -0.4)
	storkVp.ZIndex = 44
	storkVp.Parent = layer
	do
		local ok, rig = pcall(StorkRig.new, "StorkBase")
		if ok and rig then
			local wm = Instance.new("WorldModel")
			wm.Parent = storkVp
			rig.Model.Parent = wm
			rig.Model:PivotTo(CFrame.Angles(0, math.rad(STORK_YAW), 0))
			local cf, size = rig.Model:GetBoundingBox()
			local cam = Instance.new("Camera")
			cam.FieldOfView = 30
			-- the whole bird with a tenth of headroom, seen from a little above
			local dist = size.Y * 1.1 / 2 / math.tan(math.rad(15))
			local at = cf.Position + Vector3.new(0, size.Y * 0.03, 0)
			cam.CFrame = CFrame.lookAt(at + Vector3.new(0, size.Y * 0.12, dist), at)
			cam.Parent = storkVp
			storkVp.CurrentCamera = cam
			-- the clipboard, held out in both wings, its paper toward the stork's eyes (the room
			-- judge's holdBoard, once, in the picture's own little world)
			local tips, head = {}, nil
			for _, b in rig.Model:GetDescendants() do
				if b:IsA("Bone") and string.match(b.Name, "^WingTip") then
					table.insert(tips, b)
				elseif b:IsA("Bone") and b.Name == "Head" then
					head = b
				end
			end
			local function part(size: Vector3, col: Color3): Part
				local q = Instance.new("Part")
				q.Size, q.Color, q.Anchored = size, col, true
				q.Material = Enum.Material.SmoothPlastic
				q.Parent = wm
				return q
			end
			local board = part(Vector3.new(2.2, 2.8, 0.15), C.Walnut)
			local paper = part(Vector3.new(1.9, 2.3, 0.05), C.CreamPaper)
			local clasp = part(Vector3.new(0.9, 0.35, 0.2), Palette.Medal.Silver)
			local ticks = {}
			for k = 1, 3 do
				ticks[k] = part(Vector3.new(1.3, 0.12, 0.06), C.InkPlum)
			end
			if head and #tips > 0 then
				task.defer(function()
					local beak = head:FindFirstChild("Beak") :: Bone?
					local facing = if beak
						then beak.TransformedWorldCFrame.Position - head.TransformedWorldCFrame.Position
						else -Vector3.xAxis
					local face = Vector3.new(facing.X, 0, facing.Z).Unit
					for _, tip in tips do
						local shoulder = tip.Parent and tip.Parent.Parent
						if shoulder and shoulder:IsA("Bone") then
							local side = shoulder.TransformedWorldCFrame.Position
								- head.TransformedWorldCFrame.Position
							local inward = -(
									side
									- face * side:Dot(face)
									- Vector3.yAxis * side.Y
								).Unit
							aimArm(
								shoulder,
								tip,
								(face * 0.9 - Vector3.yAxis * 0.2 + inward * 0.12).Unit
							)
						end
					end
					local sum = Vector3.zero
					for _, t in tips do
						sum += t.TransformedWorldCFrame.Position
					end
					-- between the wing tips, so the wings hold its edges (bones posed in a picture
					-- don't always move, so the board goes to the wings, not the other way)
					local at = sum / #tips + face * 0.2 + Vector3.yAxis * 0.6
					-- the paper faces the stork, so the board's back faces away: turn it so the
					-- paper side is the stork's
					local cf0 = CFrame.lookAt(at, at - face)
					board.CFrame = cf0
					paper.CFrame = cf0 * CFrame.new(0, -0.15, -0.1)
					clasp.CFrame = cf0 * CFrame.new(0, 1.35, -0.12)
					for k, t in ticks do
						t.CFrame = cf0 * CFrame.new(0, 0.7 - k * 0.55, -0.13)
					end
				end)
			end
		end
	end

	-- the layout, worked out every frame (L is read by the wheel, the drop and the bubble)
	local L = {
		speed = 0, -- px/s the belt (and the parts on it) move
		card = CARD,
		laneY = 100,
		babyX = 0,
		babyTop = 0,
		babySize = 200,
		storkTop = Vector2.zero,
	}
	-- the column: top of the screen down to the baby's head
	local column = Instance.new("Frame")
	column.AnchorPoint = Vector2.new(0.5, 0)
	column.BackgroundColor3 = Palette.Catch.Idle
	column.BackgroundTransparency = 0.55
	column.BorderSizePixel = 0
	column.ZIndex = 43 -- a window over the card in the slot
	local cg = Instance.new("UIGradient") -- softer at the top, strongest over the baby
	cg.Rotation = 90
	cg.Transparency = NumberSequence.new(0.35, 0)
	cg.Parent = column
	local ccorner = Instance.new("UICorner")
	ccorner.CornerRadius = UDim.new(0, 18)
	ccorner.Parent = column
	local cstroke = Instance.new("UIStroke")
	cstroke.Color, cstroke.Thickness, cstroke.Transparency = Palette.Catch.Idle, 6, 0
	cstroke.Parent = column
	column.Parent = layer

	-- the LEVER, bottom middle, between the baby and the stork: grab the red knob and pull it down. Past PULL_AT
	-- of the way it fires and springs back up. A tap on it, Space or an arrow key pulls it
	-- all the way by itself, so every input shows the same pull.
	local SLOT = 150 -- px the knob travels (before the layout's scale)
	local PULL_AT = 0.7
	local base = Instance.new("Frame")
	base.AnchorPoint = Vector2.new(0.5, 1)
	base.Size = UDim2.fromOffset(84, SLOT + 90)
	base.BackgroundColor3 = C.Walnut
	base.ZIndex = 44
	dress(base, 22, 4)
	base.Parent = layer
	local leverScale = Instance.new("UIScale")
	leverScale.Parent = base
	local slot = Instance.new("Frame")
	slot.AnchorPoint = Vector2.new(0.5, 0)
	slot.Position = UDim2.new(0.5, 0, 0, 36)
	slot.Size = UDim2.fromOffset(16, SLOT + 10)
	slot.BackgroundColor3 = C.InkPlum
	slot.ZIndex = 45
	local sc0 = Instance.new("UICorner")
	sc0.CornerRadius = UDim.new(0.5, 0)
	sc0.Parent = slot
	slot.Parent = base
	local word = label(base, "TextLabel", "PULL!", C.Butter)
	word.AnchorPoint = Vector2.new(0.5, 1)
	word.Position = UDim2.new(0.5, 0, 1, -6)
	word.Size = UDim2.new(1, -8, 0, 30)
	word.TextStrokeColor3 = C.InkPlum
	word.TextStrokeTransparency = 0
	word.ZIndex = 46
	-- the key to press, as a keycap chip: SPACE on a keyboard, A on a controller, none on touch
	local key = label(base, "TextLabel", "SPACE", C.InkPlum)
	key.AnchorPoint = Vector2.new(0.5, 1)
	key.Position = UDim2.new(0.5, 0, 0, -8)
	key.Size = UDim2.fromOffset(96, 34)
	key.BackgroundTransparency = 0
	key.BackgroundColor3 = C.CreamPaper
	key.ZIndex = 46
	dress(key, 8, 3)
	local function keyFor()
		local t = UserInputService:GetLastInputType()
		if t.Name:match("^Gamepad") or GuiService:IsTenFootInterface() then
			key.Text, key.Visible = "Ⓐ", true
		elseif t == Enum.UserInputType.Touch then
			key.Visible = false
		else
			key.Text, key.Visible = "SPACE", UserInputService.KeyboardEnabled
		end
	end
	keyFor()
	local knob = Instance.new("TextButton")
	knob.Text = ""
	knob.AutoButtonColor = false
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Size = UDim2.fromOffset(74, 74)
	knob.BackgroundColor3 = C.StampRed
	knob.ZIndex = 47
	dress(knob, 37, 4)
	knob.Parent = base
	local shine = box(knob, C.CreamPaper, 48, 0.25) -- a glint, top left
	shine.Position = UDim2.fromScale(0.2, 0.16)
	shine.Size = UDim2.fromScale(0.26, 0.2)
	oval(shine)
	local function setKnob(u: number) -- 0 up, 1 pulled all the way down
		knob.Position = UDim2.new(0.5, 0, 0, 36 + u * SLOT)
	end
	setKnob(0)

	local bubble = label(layer, "TextLabel", "", C.InkPlum) -- the stork's line
	bubble.BackgroundTransparency = 0
	bubble.BackgroundColor3 = C.CreamPaper
	bubble.AnchorPoint = Vector2.new(0.5, 1)
	bubble.Size = UDim2.fromOffset(230, 54)
	bubble.TextWrapped = true
	bubble.ZIndex = 46
	bubble.Visible = false
	dress(bubble, 14, 3)
	local bpad = Instance.new("UIPadding")
	bpad.PaddingLeft, bpad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
	bpad.PaddingTop, bpad.PaddingBottom = UDim.new(0, 5), UDim.new(0, 5)
	bpad.Parent = bubble

	local function layout(dt: number?)
		-- laid out in the layer's own box: the gui keeps clear of a phone's notch and rounded
		-- corners, so that box is the safe area. The backdrop bleeds BLEED px past it on every
		-- side, to the screen's real edges.
		local view = layer.AbsoluteSize
		local W, H = view.X, view.Y
		local tv = GuiService:IsTenFootInterface()
		-- the order card and the backdrop live in builder: they are placed relative to it
		local bo = builder.AbsolutePosition - layer.AbsolutePosition
		local BLEED = 600
		backdrop.Position = UDim2.fromOffset(-bo.X - BLEED, -bo.Y - BLEED)
		backdrop.Size = UDim2.fromOffset(W + BLEED * 2, H + BLEED * 2)
		for k, st in stripes do
			st.Position = UDim2.fromOffset((k - 1) * 48, 0)
			st.Size = UDim2.new(0, 24, 1, 0)
		end
		local m = if tv then 0.05 * math.min(W, H) else math.max(12, 0.02 * math.min(W, H))
		local top = math.max(GuiService:GetGuiInset().Y, 58) + (if tv then m else 0)
		-- the belt, full width under Roblox's buttons and EXIT
		-- on a TV the player sits a couch away: bigger parts and a thicker box
		L.card = if tv then math.clamp(H * 0.2, 96, 190) else math.clamp(H * 0.14, 64, 130)
		cstroke.Thickness = if tv then 12 else 6
		local beltH = L.card + 22
		belt.Position = UDim2.fromOffset(-BLEED, top + 4)
		belt.Size = UDim2.new(1, BLEED * 2, 0, beltH)
		L.laneY = top + 4 + beltH / 2
		beltShift = (beltShift + (dt or 0) * L.speed) % 40 -- the parts ride it: same speed
		for k, r in rollers do
			r.Size = UDim2.fromOffset(5, beltH - 10)
			r.Position = UDim2.fromOffset(BLEED - 80 + (k - 1) * 40 + beltShift, beltH / 2)
		end
		-- one floor line everything stands on
		local stageTop = top + 4 + beltH + 14
		local B = H - m - 4
		local stageH = B - stageTop
		local floorY = B - stageH * 0.3
		skirting.Position = UDim2.fromOffset(0, BLEED + floorY - 10)
		skirting.Size = UDim2.new(1, 0, 0, 10)
		floor.Position = UDim2.fromOffset(0, BLEED + floorY)
		floor.Size = UDim2.new(1, 0, 1, -(BLEED + floorY))
		-- left: the order card, as big as fits (never past the floor line or a fifth of the width)
		local cs = if cardScale then cardScale.Scale else 1
		local base0 = orderCard.AbsoluteSize / math.max(cs, 0.01)
		local want = math.min(
			uiScale.Scale * 1.1,
			stageH / math.max(base0.Y, 1),
			W * 0.21 / math.max(base0.X, 1)
		)
		if cardScale then
			cardScale.Scale = want
		end
		orderCard.Position = UDim2.fromOffset(m - bo.X, stageTop - bo.Y)
		local cardRight = m + base0.X * want
		-- right: the lever in the thumb's corner, its foot on the floor line
		local ls = math.clamp(stageH * 0.7 / (SLOT + 90), 0.55, 1.3)
		leverScale.Scale = ls
		local leverW = 84 * ls
		base.AnchorPoint = Vector2.new(1, 1)
		base.Position = UDim2.fromOffset(W - m, B)
		keyFor()
		-- middle: the baby, dead centre on the floor line, the hero of the screen
		-- a little right of centre, so a part is on screen longer before it reaches the window
		local bx = W * 0.56
		local leftRoom = bx - cardRight - 20
		local storkH = stageH * 0.92
		local storkW = storkH * 0.55
		local rightRoom = (W - bx) - (leverW + m + 16) - storkW
		L.babySize = math.max(90, math.min(stageH * 0.72, leftRoom * 2 * 0.8, rightRoom * 2))
		L.babyX = bx
		local pedH = L.babySize * 0.08
		local babyBottom = B - pedH * 0.45 + L.babySize * 0.05 -- the picture's own margin
		L.babyTop = babyBottom - L.babySize
		babyFrame.Size = UDim2.fromOffset(L.babySize, L.babySize)
		babyFrame.Position = UDim2.fromOffset(L.babyX, babyBottom)
		spot.Size = UDim2.fromOffset(L.babySize * 1.2, L.babySize * 1.2)
		spot.Position = UDim2.fromOffset(L.babyX, babyBottom - L.babySize * 0.5)
		-- the stork, between the baby and the lever, on the same floor
		local sx = (L.babyX + L.babySize * 0.5 + (W - m - leverW)) / 2
		storkH = math.min(storkH, (W - m - leverW - (L.babyX + L.babySize * 0.6)) / 0.55)
		storkW = storkH * 0.55
		storkVp.Size = UDim2.fromOffset(storkW, storkH)
		storkVp.Position = UDim2.fromOffset(sx, B + storkH * 0.06) -- the picture's margin under its feet
		storkShadow.Size = UDim2.fromOffset(storkW * 0.6, storkH * 0.05)
		storkShadow.Position = UDim2.fromOffset(sx, B - storkH * 0.035)
		L.storkTop = Vector2.new(sx, B - storkH * 0.95)
		bubble.Size =
			UDim2.fromOffset(math.clamp(storkH * 0.75, 170, 300), math.clamp(storkH * 0.17, 48, 80))
		placeGrid()
	end
	layout()
	local function headScreen(): Vector2 -- the top of the baby's head, where parts land
		return Vector2.new(L.babyX, L.babyTop + L.babySize * 0.2)
	end
	local bigMark = Instance.new("Frame")
	bigMark.BackgroundTransparency = 1
	bigMark.AnchorPoint = Vector2.new(0.5, 0.5)
	bigMark.Size = UDim2.fromOffset(120, 120)
	bigMark.ZIndex = 46
	bigMark.Visible = false
	bigMark.Parent = layer
	local markScale = Instance.new("UIScale")
	markScale.Parent = bigMark
	local function mark(good: boolean) -- the big tick / X over the baby's head
		local h = headScreen()
		drawMark(bigMark, good)
		bigMark.Position = UDim2.fromOffset(h.X, h.Y - 40)
		bigMark.Visible = true
		markScale.Scale = 0.3
		TweenService:Create(markScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 })
			:Play()
		task.delay(0.9, function()
			bigMark.Visible = false
		end)
	end
	local function say(text: string)
		local v = workspace.CurrentCamera.ViewportSize
		local at = L.storkTop
		bubble.Text = text
		local half = bubble.AbsoluteSize.X / 2
		bubble.Position = UDim2.fromOffset(math.clamp(at.X, half + 8, v.X - half - 8), at.Y)
		bubble.Visible = true
		task.delay(2, function()
			if bubble.Parent and bubble.Text == text then
				bubble.Visible = false
			end
		end)
	end
	-- the baby: squash and stretch (right), a little wobble (wrong)
	local function bounce(right: boolean)
		local t0 = os.clock()
		while os.clock() - t0 < 0.45 and babyFrame.Parent do
			local u = (os.clock() - t0) / 0.45
			if right then
				babySquash.Scale = 1 + math.sin(u * math.pi * 2) * 0.12 * (1 - u)
			else
				babyFrame.Rotation = math.sin(u * math.pi * 4) * 7 * (1 - u)
			end
			RunService.RenderStepped:Wait()
		end
		babySquash.Scale, babyFrame.Rotation = 1, 0
	end
	local function sparkle() -- stars burst out of the baby
		for k = 1, 10 do
			local st =
				label(layer, "TextLabel", "✦", if k % 2 == 0 then C.Butter else C.CreamPaper)
			st.AnchorPoint = Vector2.new(0.5, 0.5)
			st.Size = UDim2.fromOffset(34, 34)
			st.TextStrokeColor3 = C.InkPlum
			st.TextStrokeTransparency = 0
			st.ZIndex = 47
			local c = Vector2.new(L.babyX, L.babyTop + L.babySize * 0.5)
			local a = k / 10 * math.pi * 2
			local r = L.babySize * 0.6
			st.Position = UDim2.fromOffset(c.X, c.Y)
			TweenService:Create(st, TweenInfo.new(0.6, Enum.EasingStyle.Quad), {
				Position = UDim2.fromOffset(c.X + math.cos(a) * r, c.Y + math.sin(a) * r),
				TextTransparency = 1,
				TextStrokeTransparency = 1,
			}):Play()
			task.delay(0.65, function()
				st:Destroy()
			end)
		end
	end

	-- a card on the wheel: a little baby wearing that part (no reading needed)
	local function card(rowId: string, opt: string): Frame
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Size = UDim2.fromOffset(CARD, CARD)
		f.BackgroundColor3 = C.CreamPaper
		f.ZIndex = 42
		dress(f, 18, 4)
		local vp, draw = babyView(f, 9)
		vp.Size = UDim2.fromScale(1, 1)
		vp.ZIndex = 43
		local l: any = { Body = "Round", Colour = "Cream" }
		l[rowId] = opt
		if rowId == "Colour" then
			l.Face = "TwoEyes"
		end
		draw(l)
		local sc = Instance.new("UIScale")
		sc.Parent = f
		f.Parent = layer
		-- a still picture can stay blank until something about it changes: nudge it as it shows
		for _, t in { 0.05, 0.3 } do
			task.delay(t, function()
				vp.ImageTransparency = if vp.ImageTransparency == 0 then 0.001 else 0
			end)
		end
		return f
	end

	local pressed = false
	-- where the box was the moment you pressed: the pick is made from there, not from where
	-- it has moved to by the time the next frame reads the press (2026-11-22: fast sweeps
	-- picked the part next door)
	local boxNow: number? = nil
	local pressX: number? = nil
	local leverU = 0 -- where the knob is
	local dragging: InputObject? = nil
	local dragFrom = 0
	local auto = false
	local function release()
		-- spring back up
		local from = leverU
		task.spawn(function()
			animate(0.25, Enum.EasingStyle.Back, function(t)
				if dragging == nil then
					leverU = from * (1 - t)
					setKnob(leverU)
				end
			end)
		end)
	end
	local function fire()
		pressed = true
		pressX = boxNow
		Sounds.play("Tap", 1.2) -- the lever's clunk
	end
	local function pull() -- taps and keys: a quick pull all the way down and back
		-- a mouse drag that ended off the window (its InputEnded never came) left `dragging`
		-- set, and every Space after that did nothing until the mouse was clicked again
		if
			dragging
			and dragging.UserInputType == Enum.UserInputType.MouseButton1
			and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
		then
			dragging = nil
		end
		if dragging then
			return
		end
		-- the press counts NOW, on this client (it only picks a look: the server checks what
		-- matters); the lever's pull is just the picture of it. A press while the last pull is
		-- still springing back counts too.
		fire()
		if auto then
			return
		end
		auto = true
		task.spawn(function()
			animate(0.1, Enum.EasingStyle.Quad, function(t)
				leverU = t
				setKnob(leverU)
			end)
			release()
			task.wait(0.26)
			auto = false
		end)
	end
	local KEYS = {
		[Enum.KeyCode.Space] = true,
		[Enum.KeyCode.Up] = true,
		[Enum.KeyCode.Down] = true,
		[Enum.KeyCode.Left] = true,
		[Enum.KeyCode.Right] = true,
		[Enum.KeyCode.ButtonA] = true,
	}
	local fired = false
	local conns = {
		RunService.RenderStepped:Connect(layout),
		UserInputService.LastInputTypeChanged:Connect(keyFor),
		knob.InputBegan:Connect(function(io)
			if
				(
					io.UserInputType == Enum.UserInputType.MouseButton1
					or io.UserInputType == Enum.UserInputType.Touch
				) and not auto
			then
				dragging, dragFrom, fired = io, io.Position.Y, false
			end
		end),
		-- the drag is read from UserInputService, so it keeps going when the finger slides off
		-- the knob (a GuiButton drops a drag past its own bounds)
		UserInputService.InputChanged:Connect(function(io)
			if
				dragging
				and (
					io == dragging
					or (
						dragging.UserInputType == Enum.UserInputType.MouseButton1
						and io.UserInputType == Enum.UserInputType.MouseMovement
					)
				)
			then
				local scale = base.AbsoluteSize.Y / (SLOT + 90)
				leverU = math.clamp((io.Position.Y - dragFrom) / (SLOT * scale), 0, 1)
				setKnob(leverU)
				if leverU >= PULL_AT and not fired then
					fired = true
					fire()
				end
			end
		end),
		UserInputService.InputEnded:Connect(function(io)
			if dragging and (io == dragging or io.UserInputType == dragging.UserInputType) then
				local moved = leverU
				dragging = nil
				if not fired and moved < 0.08 then
					pull() -- just a tap on the knob: pull it for them
				else
					release()
				end
			end
		end),
	}
	local keyList = {}
	for k in KEYS do
		table.insert(keyList, k)
	end
	-- a name of its own each time: the last game's clean-up unbinding "WorkshopPull" after this
	-- game had bound it left Space dead on the next visit
	local actionName = "WorkshopPull" .. tostring(os.clock())
	ContextActionService:BindActionAtPriority(actionName, function(_, state)
		if state == Enum.UserInputState.Begin then
			pull()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value, table.unpack(keyList))
	layer.Destroying:Once(function()
		ContextActionService:UnbindAction(actionName)
	end)
	layer.Destroying:Once(function()
		for _, c in conns do
			c:Disconnect()
		end
	end)

	task.spawn(function()
		while cover.Visible and catchGui == layer do -- wait for the room to be drawn
			task.wait(0.1)
		end
		-- first, what you're making: the baby big in the middle, "MATCH THIS BABY!", then it
		-- shrinks into the order card and the belt starts (it used to start at once, 2026-11-21)
		do
			local whole: any = table.clone(req.Want)
			whole.Body = whole.Body or "Round"
			whole.Colour = whole.Colour or "Cream"
			whole.Face = whole.Face or "TwoEyes"
			local show = box(layer, C.CreamPaper, 60)
			show.AnchorPoint = Vector2.new(0.5, 0.5)
			show.Position = UDim2.fromScale(0.5, 0.48)
			show.Size = UDim2.fromScale(0.36, 0.36)
			local sa = Instance.new("UIAspectRatioConstraint")
			sa.Parent = show
			dress(show, 18, 5)
			local svp, sdraw = babyView(show, 8)
			svp.Size = UDim2.fromScale(1, 1)
			svp.ZIndex = 61
			sdraw(whole)
			local words = Instance.new("TextLabel")
			words.BackgroundTransparency = 1
			words.AnchorPoint = Vector2.new(0.5, 1)
			words.Position = UDim2.new(0.5, 0, 0, -12)
			words.Size = UDim2.new(1.6, 0, 0.22, 0)
			words.Font = Enum.Font.LuckiestGuy
			words.TextScaled = true
			words.Text = "MAKE THIS BABY!"
			words.TextColor3 = C.Butter
			words.TextStrokeColor3 = C.InkPlum
			words.TextStrokeTransparency = 0
			words.ZIndex = 62
			words.Parent = show
			local hint = words:Clone()
			hint.AnchorPoint = Vector2.new(0.5, 0)
			hint.Position = UDim2.new(0.5, 0, 1, 12)
			hint.Size = UDim2.new(1.6, 0, 0.14, 0)
			hint.Text = "PULL THE LEVER WHEN THE BOX IS ON GREEN!"
			-- cream on a thick plum outline: green on the room's light walls couldn't be read
			hint.TextColor3 = C.CreamPaper
			local hs = Instance.new("UIStroke")
			hs.Color, hs.Thickness = C.InkPlum, 3
			hs.Parent = hint
			hint.Parent = show
			local sc = Instance.new("UIScale")
			sc.Scale = 0.3
			sc.Parent = show
			TweenService:Create(
				sc,
				TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 }
			):Play()
			task.wait(2.6)
			-- glide into the order card's square, fading out as it lands on the card's own baby
			-- (it used to snap away at full size, 2026-11-21)
			words.Visible, hint.Visible = false, false
			local to = orderCard.AbsolutePosition
				+ orderCard.AbsoluteSize / 2
				- layer.AbsolutePosition
			local k = math.min(orderCard.AbsoluteSize.X, orderCard.AbsoluteSize.Y)
				/ math.max(show.AbsoluteSize.X, 1)
			local ti = TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			TweenService:Create(show, ti, { Position = UDim2.fromOffset(to.X, to.Y) }):Play()
			TweenService:Create(sc, ti, { Scale = k }):Play()
			task.wait(0.35)
			local fade = TweenInfo.new(0.25)
			TweenService:Create(show, fade, { BackgroundTransparency = 1 }):Play()
			TweenService:Create(svp, fade, { ImageTransparency = 1 }):Play()
			for _, st in show:GetChildren() do
				if st:IsA("UIStroke") then
					TweenService:Create(st, fade, { Transparency = 1 }):Play()
				end
			end
			task.wait(0.25)
			show:Destroy()
			task.wait(0.3)
		end
		for n, rowId in CATCH_ROWS do
			if catchGui ~= layer then
				return
			end
			local row
			for _, r in Config.Rows :: any do
				if r.Id == rowId then
					row = r
				end
			end
			local want = req.Want[rowId]
			showStep(n)
			local function right(opt: string): boolean
				if want then
					return opt == want
				end
				return not (Config.Jokes :: any)[opt] -- your choice: anything but a joke
			end
			-- the wanted part (or the real ones), and the rest as decoys: jokes twice as often
			local good, bad = {}, {}
			for _, o in row.Options do
				if right(o) then
					table.insert(good, o)
				else
					table.insert(bad, o)
					if (Config.Jokes :: any)[o] then
						table.insert(bad, o)
					end
				end
			end
			-- the parts sit still in a row on the bar and a selector box sweeps back and forth over
			-- them (2026-11-22: on a moving belt the part you picked rode away); the right one is
			-- green, and you pull while the box is on it
			local view = layer.AbsoluteSize
			local count = math.clamp(math.floor(view.X * 0.8 / (L.card * 1.45)), 4, 7)
			local goodAt = math.random(1, count)
			local wheel: { { f: Frame, opt: string, x: number } } = {}
			local lastBad: string? = nil
			for k = 1, count do
				local opt
				if k == goodAt or #bad == 0 then
					opt = good[math.random(1, #good)]
				else
					repeat
						opt = bad[math.random(1, #bad)]
					until opt ~= lastBad or #bad < 2
					lastBad = opt
				end
				table.insert(wheel, { f = card(rowId, opt), opt = opt, x = 0 })
			end
			-- slots a second the box crosses: faster each round and after the first babies
			local perSec = 8.1 * CATCH_SPEED[n] * beltPace / 1.6
			-- the box's place in px; it runs the bar's whole width, bouncing off the screen's edges
			local boxX, dir = layer.AbsoluteSize.X / 2, 1
			pressed = false
			local caught: { f: Frame, opt: string, x: number }? = nil
			local lastT = os.clock()
			-- only a press just before the box reaches the right part waits for it
			local EARLY = 0.12
			local pressAt = -math.huge
			while caught == nil and catchGui == layer do
				local now = os.clock()
				local dt = math.min(now - lastT, 0.1)
				lastT = now
				view = layer.AbsoluteSize
				local topY = L.laneY
				local spacing = math.min(L.card * 1.45, view.X * 0.9 / count)
				local x0 = view.X / 2 - spacing * (count - 1) / 2
				local half = L.card * 0.625 + 8
				boxX += dir * dt * perSec * spacing
				if boxX >= view.X - half then
					boxX, dir = view.X - half, -1
				elseif boxX <= half then
					boxX, dir = half, 1
				end
				boxNow = boxX
				local inCol = nil
				local nearD = spacing * 0.5
				for k, it in wheel do
					it.x = x0 + (k - 1) * spacing
					it.f.Position = UDim2.fromOffset(it.x, topY)
					local sc = it.f:FindFirstChildOfClass("UIScale") :: UIScale
					sc.Scale = L.card / CARD
					it.f.BackgroundColor3 = if right(it.opt)
						then Palette.Feedback.Good
						else C.CreamPaper
					-- the right part counts a little past its own edges
					local d = math.abs(it.x - boxX)
					if right(it.opt) and d < spacing * 0.6 then
						inCol, nearD = it, -1
					elseif d < nearD then
						inCol, nearD = it, d
					end
				end
				local winH = L.card * 1.4
				column.Position = UDim2.fromOffset(boxX, topY - winH / 2)
				column.Size = UDim2.fromOffset(L.card * 1.25, winH)
				-- this step on the card breathes, with its arrow bobbing over it
				local cur = steps[n]
				cur.sc.Scale = 1 + (0.5 + 0.5 * math.sin(now * 5)) * 0.08
				local ap = cur.f.AbsolutePosition - orderCard.AbsolutePosition
				local cs0 = orderCard:FindFirstChildOfClass("UIScale")
				local k0 = if cs0 then cs0.Scale else 1
				stepArrow.Position = UDim2.fromOffset(
					(ap.X + cur.f.AbsoluteSize.X / 2) / k0,
					(ap.Y - 6) / k0 + math.sin(now * 6) * 3
				)
				local good1 = inCol ~= nil and right(inCol.opt)
				-- the box goes green on the right part, grey elsewhere
				local colour = if good1 then Palette.Feedback.Good else Palette.Catch.Idle
				column.BackgroundColor3, cstroke.Color = colour, colour
				column.BackgroundTransparency = 0.85
				if pressed then
					pressed = false
					local at = pressX or boxX
					local hit, best = nil, spacing * 0.5
					for _, it in wheel do
						local d = math.abs(it.x - at)
						if right(it.opt) and d < spacing * 0.7 then
							hit = it
							break
						elseif d < best then
							hit, best = it, d
						end
					end
					if hit then
						caught = hit
					else
						pressAt = now
					end
				end
				if caught == nil and good1 and now - pressAt <= EARLY then
					caught = inCol
					pressAt = -math.huge
				elseif caught == nil and pressAt ~= -math.huge and now - pressAt > EARLY then
					pressAt = -math.huge
					Sounds.play("Tap", 0.7)
				end
				RunService.RenderStepped:Wait()
			end
			L.speed = 0 -- the belt stops while the part drops
			for _, it in wheel do
				if it ~= caught then
					it.f:Destroy()
				end
			end
			if catchGui ~= layer or caught == nil then
				return
			end
			-- the caught one drops straight down the column onto the baby, dead centre
			local got = caught.opt
			local good1 = right(got)
			local cur0 = steps[n]
			local head = headScreen()
			local f = caught.f
			local fromX, fromY = f.Position.X.Offset, f.Position.Y.Offset
			animate(0.25, Enum.EasingStyle.Quad, function(u)
				f.Position =
					UDim2.fromOffset(fromX + (head.X - fromX) * u, fromY + (head.Y - fromY) * u)
			end)
			f:Destroy()
			column.BackgroundColor3 = if good1 then Palette.Feedback.Good else Palette.Catch.Idle
			cur0.sc.Scale = 1
			stepDone(n, rowId, got, good1)
			look[rowId], shown[rowId] = got, got
			redrawBaby() -- the room's baby too: the reveal shows it
			drawBig(look)
			sendPreview(look)
			Sounds.play(CATCH_SOUND[rowId])
			if good1 then
				catchPerfect = (catchPerfect :: number) + 1
				Sounds.play("Ready")
				sparkle()
				mark(true)
				task.spawn(bounce, true)
			else
				Sounds.play("Tap", 0.55) -- a soft boop
				mark(false)
				say(STORK_LINES[math.random(1, #STORK_LINES)])
				task.spawn(bounce, false)
			end
			task.wait(1.1) -- a breath to see the new part before the belt runs again
		end
		if catchGui == layer then
			layer:Destroy()
			catchGui = nil
			finish(true)
		end
	end)
end

local function benchNear(): Vector3
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local best, bestD = nil, math.huge
	local pods = workspace:FindFirstChild("Pods")
	if pods and root then
		for _, b in pods:GetDescendants() do
			if b.Name == "Bench" and b:IsA("BasePart") then
				local d = (b.Position - root.Position).Magnitude
				if d < bestD then
					best, bestD = b, d
				end
			end
		end
	end
	return if best then best.Position elseif root then root.Position else Vector3.zero
end

local function openBuilder(req: any, opts: any)
	if type(req) ~= "table" or type(req.Want) ~= "table" then
		return
	end
	if room then
		closeBuilder()
	end
	request = req
	eventEnds = if type(opts) == "table" and opts.Event then opts.Ends else nil
	look = {} -- the belt starts empty: pick a body first
	shown, queued = {}, nil
	station = 1
	cursor = 0
	revealing = false
	for _, c in builder:GetChildren() do
		if c:IsA("GuiObject") then
			c.Visible = true
		end
	end
	fillRequest(req)
	closeButton.Visible = eventEnds == nil
	timerLabel.Visible = eventEnds ~= nil
	resultPanel.Visible = false
	buildRoom(benchNear())
	warmAmbient(true)
	coverWhileLit()
	babyHolder = Instance.new("Folder")
	babyHolder.Name = "WorkshopBaby"
	babyHolder.Parent = workspace
	babyX = if CATCH then 0 else stationX(1)
	lastBabyX = babyX
	babyLift = Vector3.zero
	camX = babyX
	local cam = workspace.CurrentCamera
	saved = { Type = cam.CameraType, Fov = cam.FieldOfView }
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 45
	hideOthers()
	builder.Visible = true
	beltAt = 1
	Sounds.play("Menu")
	Players.LocalPlayer:SetAttribute("InWorkshop", true) -- the Music controller plays the workshop song
	-- no stick or jump in here: nothing to walk
	game:GetService("GuiService").TouchControlsEnabled = false
	refresh()
	if CATCH then
		catchGame(req)
	end
end

-- choose part `opt` on machine `i`
local function pick(i: number, rowId: string, opt: string)
	if look[rowId] == opt then
		return
	end
	if look.Body == nil and rowId ~= "Body" then
		return
	end
	look[rowId] = opt
	tried[opt] = true
	refresh()
	sendPreview(look)
	task.spawn(machine, i, rowId)
end

-- arrow keys: left/right walk the highlight through the parts (scrolling them into view),
-- up/down change machine, Enter or Space picks
-- left/right ride the belt between machines and up/down walk through the parts, so the
-- keys move things the way they lie on screen (the code below is written the other way round)
local TURN = {
	[Enum.KeyCode.Left] = Enum.KeyCode.Up,
	[Enum.KeyCode.Right] = Enum.KeyCode.Down,
	[Enum.KeyCode.Up] = Enum.KeyCode.Left,
	[Enum.KeyCode.Down] = Enum.KeyCode.Right,
}
local pageParts: (number) -> () = function(_: number) end -- the tray's < > arrows (buildBuilder)
local function onKey(key: Enum.KeyCode)
	if CATCH then -- the machines builder's keys: the catch game has its own
		return
	end
	key = TURN[key] or key
	if key == Enum.KeyCode.PageUp or key == Enum.KeyCode.PageDown then
		pageParts(if key == Enum.KeyCode.PageUp then -1 else 1)
		return
	end
	local row = Config.Rows[station]
	local n = #row.Options
	if key == Enum.KeyCode.Left or key == Enum.KeyCode.Right then
		local cur = if cursor == 0
			then (table.find(row.Options, look[row.Id] or "") or 1)
			else cursor
		cursor = if key == Enum.KeyCode.Right then cur % n + 1 else (cur - 2) % n + 1
		local b = optionButtons[row.Id][row.Options[cursor]]
		local strip = strips[station]
		local x = b.AbsolutePosition.X - strip.AbsolutePosition.X + strip.CanvasPosition.X
		local w = strip.AbsoluteWindowSize.X
		if x < strip.CanvasPosition.X then
			strip.CanvasPosition = Vector2.new(x - 8, 0)
		elseif x + b.AbsoluteSize.X > strip.CanvasPosition.X + w then
			strip.CanvasPosition = Vector2.new(x + b.AbsoluteSize.X - w + 8, 0)
		end
		refresh()
	elseif key == Enum.KeyCode.Up or key == Enum.KeyCode.Down then
		if look.Body == nil then
			showToast("Pick a body first!")
			return
		end
		if stamping then -- the belt waits until the machine has finished
			return
		end
		local d = if key == Enum.KeyCode.Down then 1 else -1
		station = (station - 1 + d) % #Config.Rows + 1
		cursor = 0
		refresh()
	elseif key == Enum.KeyCode.Return or key == Enum.KeyCode.Space then
		if cursor > 0 then
			pick(station, row.Id, row.Options[cursor])
		end
	end
end

-- a gamepad drives the same: d-pad (or the left stick) browses, bumpers change machine, A
-- picks, Y is DONE, B closes
local PAD = {
	[Enum.KeyCode.DPadLeft] = Enum.KeyCode.Left,
	[Enum.KeyCode.DPadRight] = Enum.KeyCode.Right,
	[Enum.KeyCode.DPadUp] = Enum.KeyCode.Up,
	[Enum.KeyCode.DPadDown] = Enum.KeyCode.Down,
	[Enum.KeyCode.ButtonL1] = Enum.KeyCode.Up,
	[Enum.KeyCode.ButtonR1] = Enum.KeyCode.Down,
	[Enum.KeyCode.ButtonA] = Enum.KeyCode.Return,
	[Enum.KeyCode.ButtonL2] = Enum.KeyCode.PageUp, -- the < arrow
	[Enum.KeyCode.ButtonR2] = Enum.KeyCode.PageDown, -- the > arrow
}

-- The building camera looks down on the belt (a cake-factory angle, so the lamps on the
-- machines' tops show). Solved each frame: the machines' tops sit just under the order card,
-- the belt's front just over the tray, and the whole belt fits across.
local PITCH = math.rad(24)
local function workCamera(view: Vector2, fov: number): CFrame
	local tanV = math.tan(math.rad(fov / 2))
	local aspect = view.X / math.max(1, view.Y)
	local top = 0.03
	-- the belt fits between the order card on the left and the same gap on the right
	local side = 0.5 - (orderCard.AbsolutePosition.X + orderCard.AbsoluteSize.X) / view.X - 0.015
	local bottom = trayPanel.AbsolutePosition.Y / math.max(1, view.Y) - 0.02
	local T = Vector3.new(0, machineTop, 1) -- the tops' front edge sits highest on screen
	local B = Vector3.new(0, -2.6, 3.6)
	local E = Vector3.new(BELT / 2 + 1, -2.6, 3.6)
	local d, fy = 60, machineTop / 2
	local cf = CFrame.new()
	for _ = 1, 40 do
		cf = CFrame.new(0, fy, 0) * CFrame.Angles(-PITCH, 0, 0) * CFrame.new(0, 0, d)
		local function frac(p: Vector3): (number, number)
			local q = cf:PointToObjectSpace(p)
			return 0.5 + q.X / -q.Z / (2 * tanV * aspect), 0.5 - q.Y / -q.Z / (2 * tanV)
		end
		local _, ft = frac(T)
		local _, fb = frac(B)
		local fx = frac(E)
		d *= math.max((fb - ft) / (bottom - top), (fx - 0.5) / side)
		fy -= ((ft + fb) - (top + bottom)) / 2 * 2 * d * tanV
	end
	return CFrame.new(camX, 0, 0) * cf
end

local function buildBuilder()
	-- a clear full-screen layer: request card top left, timer, X, and the machine panel below
	builder = Instance.new("Frame")
	builder.Name = "Builder"
	builder.BackgroundTransparency = 1
	builder.Size = UDim2.fromScale(1, 1)
	builder.Visible = false
	builder.Parent = gui
	cover = Instance.new("Frame")
	cover.Name = "Cover"
	cover.BackgroundColor3 = C.CreamPaper
	cover.BorderSizePixel = 0
	cover.Size = UDim2.new(1, 0, 1, 200) -- past any inset
	cover.Position = UDim2.fromOffset(0, -100)
	cover.ZIndex = 50
	cover.Visible = false
	cover.Parent = gui
	coverText = label(cover, "TextLabel", "Workshop", C.InkPlum)
	coverText.AnchorPoint = Vector2.new(0, 0.5)
	coverText.Position = UDim2.new(0.5, -110, 0.5, 0) -- left-anchored so the dots don't shift it
	coverText.Size = UDim2.fromOffset(260, 56)
	coverText.TextXAlignment = Enum.TextXAlignment.Left
	coverText.ZIndex = 51

	-- the order: a picture of the baby they want (like a drawing handed to a kid), top centre
	-- above the machines; chips beside it name each part and go green as you match them
	local card = Instance.new("Frame")
	card.Name = "OrderCard"
	-- on the left, in the space beside the tilted room: the picture over a list of the parts
	card.AnchorPoint = Vector2.new(0, 0)
	card.Position = UDim2.fromOffset(12, 60)
	scaled(card)
	card.Size = UDim2.fromOffset(220, 330)
	card.BackgroundColor3 = C.Butter
	dress(card, 14)
	card.Parent = builder
	orderCard = card
	local frame = Instance.new("Frame")
	frame.Position = UDim2.fromOffset(8, 8)
	frame.Size = UDim2.new(1, -16, 0, 150)
	frame.BackgroundColor3 = C.CreamPaper
	dress(frame, 12, 2)
	frame.Parent = card
	local pv, drawWanted = babyView(frame, 11)
	pv.Size = UDim2.fromScale(1, 1)
	drawPicture = drawWanted
	pictureAny = label(frame, "TextLabel", "?", C.MutedPlum)
	pictureAny.Font = Enum.Font.LuckiestGuy
	pictureAny.AnchorPoint = Vector2.new(1, 0)
	pictureAny.Position = UDim2.new(1, -2, 0, 2)
	pictureAny.Size = UDim2.fromOffset(24, 24)
	pictureAny.ZIndex = 3
	requestTitle = label(card, "TextLabel", "", C.InkPlum)
	requestTitle.TextXAlignment = Enum.TextXAlignment.Left
	requestTitle.Position = UDim2.fromOffset(10, 164)
	requestTitle.Size = UDim2.new(1, -20, 0, 24)
	requestBody = Instance.new("Frame")
	requestBody.BackgroundTransparency = 1
	requestBody.Position = UDim2.fromOffset(8, 192)
	requestBody.Size = UDim2.new(1, -16, 1, -198)
	requestBody.Parent = card
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(1, 0, 0, 28)
	grid.CellPadding = UDim2.fromOffset(6, 4)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = requestBody

	-- the tray: a tab per machine along the top (tap any, any order), that machine's parts
	-- below (scroll sideways), DONE on the right
	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 1)
	panel.Position = UDim2.new(0.5, 0, 1, -8)
	panel.Size = UDim2.new(1, -24, 0.26, 0)
	panel.BackgroundColor3 = C.CreamPaper
	dress(panel, 16)
	local pcap = Instance.new("UISizeConstraint")
	-- tall enough that the parts read as pictures, not specks (about 90 studs-of-UI each)
	pcap.MaxSize = Vector2.new(1100, 170)
	pcap.MinSize = Vector2.new(0, 150)
	pcap.Parent = panel
	scaled(panel)
	panel.Parent = builder
	trayPanel = panel
	doneButton = button(panel, "DONE!", C.StampRed)
	doneButton.AnchorPoint = Vector2.new(1, 0.5)
	doneButton.Position = UDim2.new(1, -10, 0.5, 0)
	doneButton.Size = UDim2.new(0, 118, 0.72, 0)
	doneButton.Activated:Connect(function()
		finish()
	end)
	local tabRow = Instance.new("Frame")
	tabRow.BackgroundTransparency = 1
	tabRow.Position = UDim2.fromOffset(10, 8)
	tabRow.Size = UDim2.new(1, -148, 0, 30)
	tabRow.Parent = panel
	local tl = Instance.new("UIListLayout")
	tl.FillDirection = Enum.FillDirection.Horizontal
	tl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	tl.Padding = UDim.new(0, 6)
	tl.SortOrder = Enum.SortOrder.LayoutOrder
	tl.Parent = tabRow
	tabs = {}
	for i, row in Config.Rows do
		local t = label(tabRow, "TextButton", row.Label, C.InkPlum)
		t.LayoutOrder = i
		t.BackgroundTransparency = 0
		t.BackgroundColor3 = C.PaperShade
		t.TextStrokeColor3 = C.InkPlum
		t.Size = UDim2.new(1 / #Config.Rows, -6, 1, 0)
		dress(t, 10, 2)
		local tp = Instance.new("UIPadding")
		tp.PaddingTop, tp.PaddingBottom = UDim.new(0, 5), UDim.new(0, 5)
		tp.Parent = t
		t.Activated:Connect(function()
			if look.Body == nil and row.Id ~= "Body" then
				showToast("Pick a body first!")
				return
			end
			if stamping then
				return
			end
			station = i
			cursor = 0
			refresh()
		end)
		tabs[i] = t
	end
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Position = UDim2.fromOffset(46, 44)
	holder.Size = UDim2.new(1, -220, 1, -52)
	-- page arrows either side of the parts (a thin scrollbar was too fiddly on touch); a gamepad
	-- pages with the d-pad, which already walks the parts
	local function page(dir: number)
		local strip = strips[station]
		if strip == nil then
			return
		end
		Sounds.play("Ui")
		local maxX = math.max(0, strip.AbsoluteCanvasSize.X - strip.AbsoluteWindowSize.X)
		local to =
			math.clamp(strip.CanvasPosition.X + dir * strip.AbsoluteWindowSize.X * 0.8, 0, maxX)
		TweenService:Create(strip, TweenInfo.new(0.2, Enum.EasingStyle.Quad), {
			CanvasPosition = Vector2.new(to, 0),
		}):Play()
	end
	pageParts = page
	for _, side in { -1, 1 } do
		local a = button(panel, if side < 0 then "<" else ">", C.PostboxTeal)
		a.Name = if side < 0 then "PageLeft" else "PageRight"
		a.AnchorPoint = Vector2.new(if side < 0 then 0 else 1, 0.5)
		a.Position = if side < 0 then UDim2.new(0, 8, 0.5, 20) else UDim2.new(1, -136, 0.5, 20)
		a.Size = UDim2.new(0, 32, 0.5, 0)
		a.Activated:Connect(function()
			page(side)
		end)
	end
	holder.Parent = panel
	strips = {}
	newBadges = {}
	for i, row in Config.Rows do
		local strip = Instance.new("ScrollingFrame")
		strip.BackgroundTransparency = 1
		strip.BorderSizePixel = 0
		strip.Size = UDim2.fromScale(1, 1)
		strip.CanvasSize = UDim2.new()
		strip.ScrollingDirection = Enum.ScrollingDirection.X
		strip.ScrollBarThickness = 0
		strip.ScrollBarImageColor3 = C.InkPlum
		strip.Visible = false
		strip.Parent = holder
		strips[i] = strip
		local h = Instance.new("UIListLayout")
		h.FillDirection = Enum.FillDirection.Horizontal
		h.Padding = UDim.new(0, 8)
		h.SortOrder = Enum.SortOrder.LayoutOrder
		h.Parent = strip
		local sp = Instance.new("UIPadding")
		sp.PaddingTop, sp.PaddingBottom = UDim.new(0, 2), UDim.new(0, 4)
		sp.PaddingRight = UDim.new(0, 4)
		sp.Parent = strip
		-- sized by hand: a centred list never grows the canvas (it spills off both ends and
		-- can't scroll). Short rows are centred with the left padding instead.
		local function fit()
			-- Absolute sizes are on-screen pixels, but these offsets get the tray's UIScale on
			-- top: divide it out, or on phones (scale < 1) the canvas ends before the last part
			local s = uiScale.Scale
			local w = h.AbsoluteContentSize.X / s
			local left = math.max(4, (strip.AbsoluteSize.X / s - w) / 2)
			sp.PaddingLeft = UDim.new(0, left)
			strip.CanvasSize = UDim2.fromOffset(w + left + 8, 0)
		end
		h:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
		strip:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		optionButtons[row.Id] = {}
		for j, opt in row.Options do
			local b = Instance.new("TextButton")
			b.LayoutOrder = j
			b.Text = ""
			b.AutoButtonColor = true
			b.Size = UDim2.fromScale(1, 1)
			b.SizeConstraint = Enum.SizeConstraint.RelativeYY
			b.BackgroundColor3 = C.PaperShade
			dress(b, 12, 2)
			b.Parent = strip
			if row.Id == "Colour" then
				b.BackgroundColor3 = (Config.Colours :: any)[opt]
			else
				local sample = Config.default() :: any
				sample[row.Id] = opt
				if row.Id == "Body" then
					sample.Face = nil -- a body is just the shape: eyes come at the next machine
				end
				local v, draw = babyView(b, if row.Id == "Body" or row.Id == "Outfit" then 9 else 6)
				v.Size = UDim2.fromScale(1, 1)
				draw(sample)
			end
			local badge = label(b, "TextLabel", "NEW", C.CreamPaper)
			badge.BackgroundTransparency = 0
			badge.BackgroundColor3 = C.StampRed
			badge.AnchorPoint = Vector2.new(1, 0)
			badge.Position = UDim2.new(1, 4, 0, -4)
			badge.Size = UDim2.fromScale(0.55, 0.22)
			badge.ZIndex = 4
			badge.Visible = false
			dress(badge, 6, 2)
			newBadges[opt] = badge
			b.Activated:Connect(function()
				cursor = j
				pick(i, row.Id, opt)
			end)
			optionButtons[row.Id][opt] = b
		end
	end

	timerLabel = label(builder, "TextLabel", "", C.StampRed)
	timerLabel.AnchorPoint = Vector2.new(0.5, 0)
	timerLabel.Position = UDim2.new(0.5, 0, 0, 62)
	timerLabel.Size = UDim2.fromOffset(140, 44)
	timerLabel.TextStrokeColor3 = C.CreamPaper
	timerLabel.TextStrokeTransparency = 0
	-- spelled out: a bare X read as decoration. It floats over the judge's head each frame
	-- a label, not a TextButton, so the mouse stays an arrow over it (Roblox swaps in a hand
	-- for buttons); it grows a touch on hover and dips on press, like Jungle Juice's buttons
	closeButton = label(builder, "TextLabel", "EXIT", C.CreamPaper)
	closeButton.BackgroundTransparency = 0
	closeButton.BackgroundColor3 = C.StampRed
	closeButton.TextStrokeColor3 = C.InkPlum
	closeButton.TextStrokeTransparency = 0
	closeButton.Active = true
	dress(closeButton, 12)
	local cpad = Instance.new("UIPadding")
	cpad.PaddingTop, cpad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	cpad.Parent = closeButton
	closeButton.AnchorPoint = Vector2.new(0.5, 1)
	closeButton.Position = UDim2.new(1, -40, 0, 60)
	scaled(closeButton)
	closeButton.Size = UDim2.fromOffset(96, 44)
	-- its UIScale belongs to fitUi, so the hover grows the size instead
	local soft = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local function grow(s: number)
		TweenService:Create(closeButton, soft, {
			Size = UDim2.fromOffset(96 * s, 44 * s),
			BackgroundColor3 = if s > 1 then C.StampRed:Lerp(C.Butter, 0.15) else C.StampRed,
		}):Play()
	end
	closeButton.MouseEnter:Connect(function()
		grow(1.08)
	end)
	closeButton.MouseLeave:Connect(function()
		grow(1)
	end)
	closeButton.InputBegan:Connect(function(io)
		if
			io.UserInputType == Enum.UserInputType.MouseButton1
			or io.UserInputType == Enum.UserInputType.Touch
		then
			Sounds.play("Ui")
			closeBuilder()
		end
	end)
	UserInputService.InputBegan:Connect(function(io, used)
		if not builder.Visible or revealing then
			return
		end
		local pad = PAD[io.KeyCode]
		if pad then -- the gamepad's GUI navigation would swallow these: take them anyway
			onKey(pad)
		elseif io.KeyCode == Enum.KeyCode.ButtonY then
			finish()
		elseif io.KeyCode == Enum.KeyCode.ButtonB and eventEnds == nil then
			closeBuilder()
		elseif not used then
			onKey(io.KeyCode)
		end
	end)
	-- the left stick browses too (one step per push)
	local stickArmed = true
	UserInputService.InputChanged:Connect(function(io)
		if not builder.Visible or revealing then
			return
		end
		if io.KeyCode == Enum.KeyCode.Thumbstick1 then
			local sx = io.Position.X
			if math.abs(sx) < 0.3 then
				stickArmed = true
			elseif stickArmed and math.abs(sx) > 0.7 then
				stickArmed = false
				onKey(if sx > 0 then Enum.KeyCode.Right else Enum.KeyCode.Left)
			end
		elseif io.UserInputType == Enum.UserInputType.MouseWheel then
			-- the wheel scrolls the open machine's parts when the mouse is over the tray (the
			-- part buttons eat the wheel, so a strip never hears it itself)
			local mouse = UserInputService:GetMouseLocation()
			if mouse.Y >= trayPanel.AbsolutePosition.Y then
				local strip = strips[station]
				local maxX = math.max(0, strip.AbsoluteCanvasSize.X - strip.AbsoluteWindowSize.X)
				strip.CanvasPosition = Vector2.new(
					math.clamp(strip.CanvasPosition.X - io.Position.Z * 120, 0, maxX),
					0
				)
			end
		end
	end)

	-- after Roblox's own camera scripts, so on every device (VR's camera included) ours wins
	RunService:BindToRenderStep("WorkshopRoom", Enum.RenderPriority.Camera.Value + 1, function(dt)
		if not builder.Visible or room == nil then
			return
		end
		-- the baby rides the belt to the current machine; the camera follows a little behind
		local target = if revealing or catchGui then 0 else stationX(station)
		babyX += (target - babyX) * math.min(1, dt * 6)
		local dx = babyX - lastBabyX
		lastBabyX = babyX
		for _, s in slats do
			s.X = (s.X + dx + BELT / 2) % BELT - BELT / 2
			s.Part.CFrame = origin * CFrame.new(s.X, 0.12, 0)
		end
		camX += ((if revealing or catchGui then babyX else 0) - camX) * math.min(1, dt * 4)
		if station ~= beltAt then
			beltAt = station
			Sounds.play("Belt")
		end
		markX += (stationX(station) - markX) * math.min(1, dt * 10)
		if marker then
			marker.CFrame = origin * CFrame.new(markX, -1.4, 3.6)
		end
		placeBaby()
		if revealing and babyModel then -- the reveal: a happy spin in the middle
			babyModel:PivotTo(
				babyModel:GetPivot() * CFrame.Angles(0, dt * math.pi, 0) -- a full turn every 2 s
			)
		end
		holdBoard()
		if rays and revealing then
			rays:PivotTo(rays:GetPivot() * CFrame.Angles(0, 0, dt * 0.4))
		end
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Scriptable
		-- pulled back so the baby, its machine and the neighbours all show above the tray; the
		-- reveal comes in close
		-- a low target keeps the baby above the tray with its machine over it
		-- as close as fits: the machines (belt to lamp, about 30 studs) between the order card
		-- and the tray, and the whole belt across the screen
		local view = cam.ViewportSize
		fitUi()
		-- a margin that grows with the screen, so the card breathes on tablets and TVs
		if not catchGui then -- the catch game lays the card out itself
			orderCard.Position = UDim2.fromOffset(12, topInset + math.max(8, view.Y * 0.05))
		end
		if revealing then
			-- aimed above the baby, so it sits low in the shot under the arched title
			cam.CFrame = origin * CFrame.lookAt(Vector3.new(camX, 10, 28), Vector3.new(camX, 9, 0))
		else
			cam.CFrame = origin * workCamera(view, cam.FieldOfView)
		end
		if VRService.VREnabled then
			-- in a headset the view must stay level (a tilted world makes people sick) and the
			-- headset adds its own look on top: stand the player in front of the belt instead
			cam.HeadLocked = true
			cam.CFrame = origin * CFrame.new(camX, 6, if revealing then 18 else 34)
		end
		-- the tray spans the belt
		if not revealing then
			local l = cam:WorldToViewportPoint((origin * CFrame.new(-BELT / 2, 0, 3)).Position)
			local r = cam:WorldToViewportPoint((origin * CFrame.new(BELT / 2, 0, 3)).Position)
			local s = uiScale.Scale
			trayPanel.Size = UDim2.new(0, math.max(560, (r.X - l.X) / s), trayPanel.Size.Y.Scale, 0)
			if catchGui then -- alone in the top-right corner, above the parts lane
				closeButton.Position =
					UDim2.fromOffset(view.X - 64 * uiScale.Scale, 52 * uiScale.Scale + 6)
			elseif judgeHead then
				-- over the head by a fixed gap in screen pixels, so it clears the crest on every
				-- screen (a gap in studs shrank to nothing on phones)
				local head = cam:WorldToViewportPoint(judgeHead.TransformedWorldCFrame.Position)
				local gap = 70 * uiScale.Scale
				-- kept on screen by its own height only: the topbar inset is for the left corner, and
				-- on phones it pushed the button back down onto the head
				closeButton.Position =
					UDim2.fromOffset(head.X, math.max(head.Y - gap, 52 * uiScale.Scale + 6))
			end
		end
		if eventEnds then
			local left = eventEnds - workspace:GetServerTimeNow()
			timerLabel.Text = fmt(left)
			if left <= 0 then -- time's up: send what you have
				finish(true)
			end
		end
	end)
end

-- result ---------------------------------------------------------------------------------

local WORDS = { "Not bad!", "Great job!", "PERFECT MATCH!" }

local resultArc: Frame
local resultPop: UIScale

-- the win title: big letters on an arch across the top of the screen, like a game's
-- YOU WIN, with the stars and the next step under it (never over the baby)
local function buildResult()
	resultPanel = Instance.new("Frame")
	resultPanel.AnchorPoint = Vector2.new(0.5, 0)
	resultPanel.Position = UDim2.new(0.5, 0, 0, 56)
	resultPanel.Size = UDim2.fromOffset(640, 190)
	resultPanel.BackgroundTransparency = 1
	resultPanel.Visible = false
	resultPanel.Parent = gui
	resultPop = Instance.new("UIScale")
	resultPop.Parent = resultPanel
	resultArc = Instance.new("Frame")
	resultArc.BackgroundTransparency = 1
	resultArc.Size = UDim2.new(1, 0, 0, 110)
	resultArc.Parent = resultPanel
	resultStars = label(resultPanel, "TextLabel", "", C.Butter)
	resultStars.Position = UDim2.fromOffset(0, 104)
	resultStars.Size = UDim2.new(1, 0, 0, 46)
	resultStars.TextStrokeColor3 = C.InkPlum
	resultStars.TextStrokeTransparency = 0
	resultText = label(resultPanel, "TextLabel", "", C.CreamPaper)
	resultText.Position = UDim2.fromOffset(0, 152)
	resultText.Size = UDim2.new(1, 0, 0, 30)
	resultText.TextStrokeColor3 = C.InkPlum
	resultText.TextStrokeTransparency = 0
end

-- lay `word` out letter by letter along an arch (highest in the middle)
local function arcWord(word: string)
	resultArc:ClearAllChildren()
	local n = utf8.len(word) or #word
	local size = math.clamp(math.floor(560 / math.max(n, 1)), 34, 64)
	local step = size * 0.78 -- letter spacing along the arch
	local radius = 520
	local k = 0
	for _, code in utf8.codes(word) do
		local ch = utf8.char(code)
		local a = (k - (n - 1) / 2) * step / radius -- angle from the top of the circle
		k += 1
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.LuckiestGuy
		l.TextScaled = true
		l.Text = ch
		l.TextColor3 = C.Butter
		l.TextStrokeColor3 = C.InkPlum
		l.TextStrokeTransparency = 0
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Size = UDim2.fromOffset(size, size)
		l.Position =
			UDim2.new(0.5, math.sin(a) * radius, 0, size / 2 + 8 + radius * (1 - math.cos(a)))
		l.Rotation = math.deg(a)
		local s = Instance.new("UIStroke")
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		s.Color, s.Thickness = C.InkPlum, 3
		s.Parent = l
		l.Parent = resultArc
	end
end

local function popResult(hold: number)
	resultPanel.Visible = true
	resultPop.Scale = 0.4
	TweenService:Create(resultPop, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(hold, function()
		resultPanel.Visible = false
	end)
end

local function showResult(r: any)
	if type(r) ~= "table" or type(r.Stars) ~= "number" then
		return
	end
	-- only the stars you earned, never blanks (D78)
	if revealing then
		reveal(r)
	end
	-- every finished baby gets the feel-good sound, however it scored
	Sounds.play("Win")
	Sounds.play("Celebrate")
	if resultMarks then
		resultMarks:Destroy()
		resultMarks = nil
	end
	if CATCH and catchPerfect then -- the catch game: a tick per right part, an X per miss
		resultStars.Text = ""
		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
		row.Position = resultStars.Position
		row.Size = resultStars.Size
		row.ZIndex = resultStars.ZIndex
		local l = Instance.new("UIListLayout")
		l.FillDirection = Enum.FillDirection.Horizontal
		l.HorizontalAlignment = Enum.HorizontalAlignment.Center
		l.Padding = UDim.new(0, 8)
		l.Parent = row
		for i = 1, #CATCH_ROWS do
			local m = Instance.new("Frame")
			m.BackgroundTransparency = 1
			m.Size = UDim2.fromOffset(44, 44)
			m.LayoutOrder = i
			m.ZIndex = row.ZIndex
			m.Parent = row
			drawMark(m, i <= catchPerfect)
		end
		row.Parent = resultStars.Parent
		resultMarks = row
		arcWord(CATCH_TITLE[catchPerfect])
		catchPerfect = nil
	else
		local n = if type(r.Reward) == "number" then r.Reward else math.clamp(r.Stars, 1, 3)
		resultStars.Text = string.rep("★", n)
		-- the words follow how well it matched (an order's reward can be 4 stars: no 4th word)
		arcWord(WORDS[math.clamp(r.Stars, 1, 3)])
	end
	if r.Event then
		resultText.Text = "Now wait for the vote!"
		popResult(2.5)
		return
	end
	-- stars first; the storks then bring the baby (StorkDrop) and DELIVER IT waits by it
	resultText.Text = "The storks are bringing your baby!"
	popResult(3.2)
end

-- Server Request ---------------------------------------------------------------------------

local function buildEvent()
	banner = Instance.new("Frame")
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, 64)
	banner.Size = UDim2.new(0.9, 0, 0, 58)
	banner.BackgroundColor3 = C.Butter
	banner.Visible = false
	dress(banner, 14)
	local cap = Instance.new("UISizeConstraint")
	cap.MaxSize = Vector2.new(640, 58)
	cap.Parent = banner
	banner.Parent = gui
	bannerText = label(banner, "TextLabel", "", C.InkPlum)
	bannerText.Position = UDim2.fromOffset(12, 6)
	bannerText.Size = UDim2.new(1, -150, 1, -12)
	bannerText.TextXAlignment = Enum.TextXAlignment.Left
	bannerText.TextWrapped = true
	bannerButton = button(banner, "JOIN", C.PostboxTeal)
	bannerButton.AnchorPoint = Vector2.new(1, 0.5)
	bannerButton.Position = UDim2.new(1, -8, 0.5, 0)
	bannerButton.Size = UDim2.fromOffset(124, 44)
	bannerButton.Activated:Connect(function()
		if phase == "Join" then
			Net.fire("RequestJoin")
			joinedEvent = true
		elseif phase == "Race" then
			Net.fire("GoDeploy")
		end
	end)

	votePanel = Instance.new("Frame")
	votePanel.AnchorPoint = Vector2.new(0.5, 1)
	votePanel.Position = UDim2.new(0.5, 0, 1, -12)
	votePanel.Size = UDim2.new(0.96, 0, 0, 170)
	votePanel.BackgroundColor3 = C.CreamPaper
	votePanel.Visible = false
	dress(votePanel, 16)
	votePanel.Parent = gui
	local t = label(votePanel, "TextLabel", "Tap a heart for your favourite!", C.InkPlum)
	t.Position = UDim2.fromOffset(12, 4)
	t.Size = UDim2.new(1, -24, 0, 24)
	voteStrip = Instance.new("ScrollingFrame")
	voteStrip.BackgroundTransparency = 1
	voteStrip.Position = UDim2.fromOffset(8, 30)
	voteStrip.Size = UDim2.new(1, -16, 1, -36)
	voteStrip.ScrollingDirection = Enum.ScrollingDirection.X
	voteStrip.AutomaticCanvasSize = Enum.AutomaticSize.X
	voteStrip.CanvasSize = UDim2.new()
	voteStrip.ScrollBarThickness = 4
	voteStrip.Parent = votePanel
	local h = Instance.new("UIListLayout")
	h.FillDirection = Enum.FillDirection.Horizontal
	h.Padding = UDim.new(0, 8)
	h.Parent = voteStrip
end

local function fillVotes(list: any)
	for _, c in voteStrip:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local hearts: { TextButton } = {}
	for _, e in list do
		local card = Instance.new("Frame")
		card.Size = UDim2.fromOffset(110, 126)
		card.BackgroundColor3 = C.PaperShade
		dress(card, 12, 2)
		card.Parent = voteStrip
		local v, draw = babyView(card, 11)
		v.Size = UDim2.new(1, 0, 0, 78)
		draw(e.Look)
		local n = label(card, "TextLabel", tostring(e.Name), C.InkPlum)
		n.Position = UDim2.fromOffset(4, 78)
		n.Size = UDim2.new(1, -8, 0, 16)
		local mine = e.Id == player.UserId
		local heart =
			button(card, if mine then "YOU" else "♥", if mine then C.MutedPlum else C.StampRed)
		heart.Position = UDim2.new(0, 8, 1, -30)
		heart.Size = UDim2.new(1, -16, 0, 26)
		if not mine then
			table.insert(hearts, heart)
			heart.Activated:Connect(function()
				Net.fire("RequestVote", e.Id)
				for _, hb in hearts do
					hb.BackgroundColor3 = C.StampRed
				end
				heart.BackgroundColor3 = GOOD
			end)
		end
	end
	votePanel.Visible = true
end

local function onPhase(p: any, data: any)
	if type(p) ~= "string" then
		return
	end
	phase = p
	data = if type(data) == "table" then data else {}
	phaseEnds = if type(data.Ends) == "number" then data.Ends else 0
	votePanel.Visible = p == "Vote" and joinedEvent
	bannerButton.Visible = p == "Join" or (p == "Race" and joinedEvent)
	banner.Visible = p ~= "Idle"
	if p == "Join" then
		joinedEvent = false
		bannerButton.Text = "JOIN"
		local req = data.Request
		bannerText.Text = "SERVER DELIVERY! The " .. tostring(req and req.Family) .. " want a baby"
	elseif p == "Build" then
		bannerText.Text = if joinedEvent then "Build your baby!" else "Server Delivery: building..."
	elseif p == "Vote" then
		bannerText.Text = "Vote for the best baby!"
		if joinedEvent and type(data.Entries) == "table" then
			fillVotes(data.Entries)
		end
	elseif p == "Race" then
		bannerButton.Text = "DELIVER"
		bannerText.Text = if joinedEvent
			then "Race! Everyone to the " .. tostring(data.House) .. "!"
			else "Server Delivery race to the " .. tostring(data.House) .. "!"
		if data.Winner then
			showToast("Best baby: " .. tostring(data.Winner) .. "! (crowned)")
		end
	elseif p == "Results" then
		bannerText.Text = "Star Builder: " .. tostring(data.Winner or "nobody")
		bannerButton.Visible = false
	elseif p == "Idle" then
		if data.Message then
			showToast(data.Message)
		end
		joinedEvent = false
	end
end

-- true while the workshop room is up (the tutorial's boss steps aside, D76)
function Workshop.isOpen(): boolean
	return builder ~= nil and builder.Visible
end

-- for the top bar ticket
function Workshop.phase(): (string, number)
	return phase, phaseEnds
end

function Workshop.join()
	if phase == "Join" then
		Net.fire("RequestJoin")
		joinedEvent = true
	end
end

function Workshop.init()
	gui = Instance.new("ScreenGui")
	gui.Name = "Workshop"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 15
	gui.Parent = player:WaitForChild("PlayerGui")
	buildBuilder()
	buildResult()
	buildEvent()
	toast = label(gui, "TextLabel", "", C.CreamPaper)
	toast.AnchorPoint = Vector2.new(0.5, 0.5)
	toast.Position = UDim2.fromScale(0.5, 0.3)
	toast.Size = UDim2.new(0.8, 0, 0, 40)
	toast.TextStrokeColor3 = C.InkPlum
	toast.TextStrokeTransparency = 0
	toast.Visible = false

	Net.on("WorkshopOpen", openBuilder)
	Net.on("WorkshopResult", showResult)
	Net.on("Notice", showToast)
	Net.on("ServerRequest", onPhase)
	RunService.Heartbeat:Connect(function()
		if banner.Visible and phaseEnds > 0 then
			local base = string.match(bannerText.Text, "^(.-)  %d+:%d%d$") or bannerText.Text
			bannerText.Text = base .. "  " .. fmt(phaseEnds - workspace:GetServerTimeNow())
		end
	end)
end

function Workshop.start() end

return Workshop
