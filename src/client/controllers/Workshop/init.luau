--!strict
-- Workshop  (client controller)  GREYBOX (D74)
--
-- OWNS: The Baby Workshop screen (Purble Place "Comfy Cakes" style) and the Server Request
--   event screens. Phone first: everything is big tap targets, pictures over words.
--   * Builder (WorkshopOpen): a Workshop room pops up over your bench (Comfy Cakes style): the
--     baby rides a conveyor under four machines (BODY, EYES & NOSE, COLOUR, ACCESSORY); the
--     bottom panel shows the current machine's options and picking one stamps the press down.
--     Request chips turn green as the build matches. DONE sends the look (WorkshopBuild).
--   * Result (WorkshopResult): the stars pop up; the storks then bring the baby (StorkDrop, D75).
--   * Server Request (ServerRequest): JOIN banner, the timed build, a vote strip of everyone's
--     babies (tap a heart; not your own), the race banner and the winner card.
--   * Notice: short toasts from the server.
--   The server decides everything; this only draws and asks.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BabyLook = require(ReplicatedStorage.Shared.util.BabyLook)
local Config = require(ReplicatedStorage.Shared.config.Workshop)
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)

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

local ROOM_UP = 80 -- the room is built this far above the bench, out of everyone's way
local GAP = 10 -- between machines
local BABY_SCALE = 1.8
local MACHINE_COLOURS = { C.PostboxTeal, C.Butter, Palette.Rarity.Epic, C.ParcelKraft }

local room: Model? = nil
local origin = CFrame.new()
local babyModel: Model? = nil
local station = 1
local babyX = 0
local camX = 0
local presses: { BasePart } = {}
local strips: { Frame } = {}
local stationLabel: TextLabel
local leftArrow: TextButton
local rightArrow: TextButton
local saved: any = nil
local stamping = false

local function stationX(i: number): number
	return (i - 2.5) * GAP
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

local function faceText(part: BasePart, text: string)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Back -- the camera looks at the room's +Z side
	g.CanvasSize = Vector2.new(part.Size.X * 40, part.Size.Y * 40)
	g.LightInfluence = 0
	local l = label(g, "TextLabel", text, C.CreamPaper)
	l.Size = UDim2.fromScale(1, 1)
	l.TextStrokeColor3 = C.InkPlum
	l.TextStrokeTransparency = 0
	g.Parent = part
end

local function buildRoom(at: Vector3)
	origin = CFrame.new(at + Vector3.new(0, ROOM_UP, 0))
	local m = Instance.new("Model")
	m.Name = "WorkshopRoom"
	-- floor, back wall with a kraft skirting and a butter stripe, side walls
	rp(m, "Floor", Vector3.new(60, 1, 30), CFrame.new(0, -4, 4), C.PaperShade)
	rp(m, "Wall", Vector3.new(60, 30, 1), CFrame.new(0, 10.5, -8), C.CreamPaper)
	rp(m, "Skirting", Vector3.new(60, 3, 0.4), CFrame.new(0, -2, -7.4), C.ParcelKraft)
	rp(m, "Stripe", Vector3.new(60, 1, 0.4), CFrame.new(0, 17, -7.4), C.Butter)
	for _, x in { -30, 30 } do
		rp(m, "Side", Vector3.new(1, 30, 30), CFrame.new(x, 10.5, 4), C.CreamPaper)
	end
	-- the conveyor: walnut frame, dark belt, rollers at each end, little legs
	rp(m, "BeltFrame", Vector3.new(46, 2.4, 7), CFrame.new(0, -1.4, 0), C.Walnut)
	rp(m, "Belt", Vector3.new(44, 0.3, 6), CFrame.new(0, -0.05, 0), Color3.fromRGB(96, 88, 108))
	for _, x in { -22, 22 } do
		rp(
			m,
			"Roller",
			Vector3.new(6.4, 2.2, 2.2),
			CFrame.new(x, -0.9, 0) * CFrame.Angles(0, math.pi / 2, 0),
			C.MutedPlum,
			Enum.PartType.Cylinder
		)
	end
	-- the four machines: a coloured housing with its name, a cream press that stamps down
	presses = {}
	for i, row in Config.Rows do
		local x = stationX(i)
		local housing = rp(
			m,
			"Machine" .. i,
			Vector3.new(7.5, 5, 5),
			CFrame.new(x, 12.5, 0),
			MACHINE_COLOURS[i]
		)
		faceText(housing, row.Label)
		rp(m, "Arm" .. i, Vector3.new(1, 3, 1), CFrame.new(x, 8.8, 0), C.MutedPlum)
		presses[i] =
			rp(m, "Press" .. i, Vector3.new(4.5, 1.6, 4.5), CFrame.new(x, 7.2, 0), C.CreamPaper)
		rp(
			m,
			"Lamp" .. i,
			Vector3.one * 1.2,
			CFrame.new(x + 2.6, 14.4, 2.6),
			C.InkPlum,
			Enum.PartType.Ball
		)
	end
	m.WorldPivot = origin
	m.Parent = workspace
	room = m
	-- pop up: grow from small with a little overshoot
	m:ScaleTo(0.05)
	task.spawn(function()
		local t = 0
		while t < 0.4 and room == m do
			t += RunService.RenderStepped:Wait()
			local s = TweenService:GetValue(
				math.min(1, t / 0.4),
				Enum.EasingStyle.Back,
				Enum.EasingDirection.Out
			)
			m:ScaleTo(math.max(0.05, s))
		end
		if room == m then
			m:ScaleTo(1)
		end
	end)
end

local function placeBaby()
	if babyModel then
		babyModel:PivotTo(
			origin * CFrame.new(babyX, 0.1 + 1.5 * BABY_SCALE, 0) * CFrame.Angles(0, math.pi, 0)
		)
	end
end

local function redrawBaby()
	if babyModel then
		babyModel:Destroy()
	end
	local b = BabyLook.build(look)
	b:ScaleTo(BABY_SCALE)
	b.Parent = room
	babyModel = b
	placeBaby()
end

local function puff(at: Vector3)
	for k = 1, 6 do
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.one * 1.2
		p.Color = C.CreamPaper
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow =
			true, false, false, false, false
		p.Position = at
		p.Parent = room
		local a = k / 6 * math.pi * 2
		TweenService:Create(p, TweenInfo.new(0.45), {
			Position = at + Vector3.new(math.cos(a) * 4, 1.5, math.sin(a) * 2.5),
			Size = Vector3.one * 2.4,
			Transparency = 1,
		}):Play()
		task.delay(0.5, function()
			p:Destroy()
		end)
	end
end

-- the press comes down on the baby, the change happens under it, then it lifts
local function stamp(i: number)
	local press = presses[i]
	if press == nil or stamping then
		redrawBaby()
		return
	end
	stamping = true
	local up = press.CFrame
	local down = origin * CFrame.new(stationX(i), 0.6 + 3 * BABY_SCALE, 0)
	local tw = TweenService:Create(
		press,
		TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ CFrame = down }
	)
	tw:Play()
	tw.Completed:Wait()
	redrawBaby()
	puff(down.Position)
	TweenService:Create(press, TweenInfo.new(0.25, Enum.EasingStyle.Back), { CFrame = up }):Play()
	task.wait(0.1)
	stamping = false
end

local function refresh()
	for rowId, opts in optionButtons do
		for opt, b in opts do
			local stroke = b:FindFirstChildOfClass("UIStroke") :: UIStroke
			local on = look[rowId] == opt
			stroke.Color = if on then C.Butter else C.InkPlum
			stroke.Thickness = if on then 5 else 2
		end
	end
	for rowId, chip in chips do
		local want = request and request.Want[rowId]
		local ok = if want then look[rowId] == want else false
		chip.BackgroundColor3 = if ok then GOOD else C.PaperShade
	end
	for i, s in strips do
		s.Visible = i == station
	end
	stationLabel.Text = Config.Rows[station].Label
	leftArrow.Visible = station > 1
	rightArrow.Text = if station < #Config.Rows then "â–¶" else "DONE!"
	rightArrow.BackgroundColor3 = if station < #Config.Rows then C.PostboxTeal else C.StampRed
end

local function closeBuilder()
	builder.Visible = false
	if room then
		room:Destroy()
		room = nil
	end
	babyModel = nil
	local cam = workspace.CurrentCamera
	if saved then
		cam.CameraType = saved.Type
		cam.FieldOfView = saved.Fov
		saved = nil
	end
end

local function finish()
	Net.fire("WorkshopBuild", look)
	eventEnds = nil
	closeBuilder()
end

local function fillRequest(req: any)
	for _, c in requestBody:GetChildren() do
		if not c:IsA("UIListLayout") then
			c:Destroy()
		end
	end
	chips = {}
	requestTitle.Text = "The " .. req.Family .. " want:"
	if req.Kind == "Theme" then
		local t = label(requestBody, "TextLabel", '"' .. tostring(req.Theme) .. '"', C.InkPlum)
		t.Size = UDim2.new(1, 0, 0, 40)
		t.TextWrapped = true
		local any = label(requestBody, "TextLabel", "Anything goes! Make it fit.", C.MutedPlum)
		any.Size = UDim2.new(1, 0, 0, 18)
		return
	end
	for _, row in Config.Rows do
		local want = req.Want[row.Id]
		local chip = Instance.new("Frame")
		chip.Size = UDim2.new(1, 0, 0, 20)
		chip.BackgroundColor3 = C.PaperShade
		dress(chip, 6, 2)
		chip.Parent = requestBody
		local text = if want then ((Config.Names :: any)[want] or want) else "your choice!"
		local l = label(
			chip,
			"TextLabel",
			row.Label .. ": " .. text,
			if want then C.InkPlum else C.MutedPlum
		)
		l.Size = UDim2.new(1, -30, 1, -4)
		l.Position = UDim2.fromOffset(6, 2)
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
		if want then
			chips[row.Id] = chip
		end
	end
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
	look = Config.default()
	station = 1
	fillRequest(req)
	closeButton.Visible = eventEnds == nil
	timerLabel.Visible = eventEnds ~= nil
	resultPanel.Visible = false
	buildRoom(benchNear())
	babyX = stationX(1)
	camX = babyX
	redrawBaby()
	local cam = workspace.CurrentCamera
	saved = { Type = cam.CameraType, Fov = cam.FieldOfView }
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 50
	builder.Visible = true
	refresh()
end

local function buildBuilder()
	-- a clear full-screen layer: request card top left, timer, X, and the machine panel below
	builder = Instance.new("Frame")
	builder.Name = "Builder"
	builder.BackgroundTransparency = 1
	builder.Size = UDim2.fromScale(1, 1)
	builder.Visible = false
	builder.Parent = gui

	local card = Instance.new("Frame")
	card.Position = UDim2.new(0, 12, 0, 62)
	card.Size = UDim2.new(0.28, 0, 0, 128)
	card.BackgroundColor3 = C.Butter
	dress(card, 12)
	local cap = Instance.new("UISizeConstraint")
	cap.MaxSize = Vector2.new(300, 128)
	cap.MinSize = Vector2.new(190, 0)
	cap.Parent = card
	card.Parent = builder
	requestTitle = label(card, "TextLabel", "", C.InkPlum)
	requestTitle.Position = UDim2.fromOffset(8, 4)
	requestTitle.Size = UDim2.new(1, -16, 0, 20)
	requestTitle.TextXAlignment = Enum.TextXAlignment.Left
	requestBody = Instance.new("Frame")
	requestBody.BackgroundTransparency = 1
	requestBody.Position = UDim2.fromOffset(8, 26)
	requestBody.Size = UDim2.new(1, -16, 1, -30)
	requestBody.Parent = card
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 3)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = requestBody

	-- the machine panel (Comfy Cakes' button counter): â—€  [label + options]  â–¶ / DONE
	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 1)
	panel.Position = UDim2.new(0.5, 0, 1, -8)
	panel.Size = UDim2.new(1, -24, 0.3, 0)
	panel.BackgroundColor3 = C.CreamPaper
	dress(panel, 16)
	local pcap = Instance.new("UISizeConstraint")
	pcap.MaxSize = Vector2.new(900, 150)
	pcap.MinSize = Vector2.new(0, 104)
	pcap.Parent = panel
	panel.Parent = builder
	leftArrow = button(panel, "â—€", C.Feedback and Palette.Feedback.Good or GOOD)
	leftArrow.AnchorPoint = Vector2.new(0, 0.5)
	leftArrow.Position = UDim2.new(0, 8, 0.5, 0)
	leftArrow.Size = UDim2.new(0, 64, 0.7, 0)
	leftArrow.Activated:Connect(function()
		station = math.max(1, station - 1)
		refresh()
	end)
	rightArrow = button(panel, "â–¶", C.PostboxTeal)
	rightArrow.AnchorPoint = Vector2.new(1, 0.5)
	rightArrow.Position = UDim2.new(1, -8, 0.5, 0)
	rightArrow.Size = UDim2.new(0, 110, 0.7, 0)
	rightArrow.Activated:Connect(function()
		if station < #Config.Rows then
			station += 1
			refresh()
		else
			finish()
		end
	end)
	stationLabel = label(panel, "TextLabel", "", C.MutedPlum)
	stationLabel.Position = UDim2.new(0, 84, 0, 4)
	stationLabel.Size = UDim2.new(1, -212, 0, 18)
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Position = UDim2.new(0, 84, 0, 26)
	holder.Size = UDim2.new(1, -212, 1, -34)
	holder.Parent = panel
	strips = {}
	for i, row in Config.Rows do
		local strip = Instance.new("Frame")
		strip.BackgroundTransparency = 1
		strip.Size = UDim2.fromScale(1, 1)
		strip.Visible = false
		strip.Parent = holder
		strips[i] = strip
		local h = Instance.new("UIListLayout")
		h.FillDirection = Enum.FillDirection.Horizontal
		h.HorizontalAlignment = Enum.HorizontalAlignment.Center
		h.Padding = UDim.new(0, 8)
		h.SortOrder = Enum.SortOrder.LayoutOrder
		h.Parent = strip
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
				local v, draw = babyView(b, if row.Id == "Body" then 12 else 8)
				v.Size = UDim2.fromScale(1, 1)
				draw(sample)
			end
			b.Activated:Connect(function()
				if look[row.Id] == opt then
					return
				end
				look[row.Id] = opt
				refresh()
				task.spawn(stamp, i)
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
	closeButton = button(builder, "X", C.StampRed)
	closeButton.AnchorPoint = Vector2.new(1, 0)
	closeButton.Position = UDim2.new(1, -12, 0, 62)
	closeButton.Size = UDim2.fromOffset(44, 44)
	closeButton.Activated:Connect(closeBuilder)

	RunService.RenderStepped:Connect(function(dt)
		if not builder.Visible or room == nil then
			return
		end
		-- the baby rides the belt to the current machine; the camera follows a little behind
		local target = stationX(station)
		babyX += (target - babyX) * math.min(1, dt * 6)
		camX += (babyX * 0.7 - camX) * math.min(1, dt * 4)
		placeBaby()
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = origin * CFrame.lookAt(Vector3.new(camX, 9, 30), Vector3.new(camX, 3.5, 0))
		if eventEnds then
			local left = eventEnds - workspace:GetServerTimeNow()
			timerLabel.Text = fmt(left)
			if left <= 0 then -- time's up: send what you have
				finish()
			end
		end
	end)
end

-- result ---------------------------------------------------------------------------------

local WORDS = { "Nice try!", "Great job!", "PERFECT MATCH!" }

local function buildResult()
	resultPanel = Instance.new("Frame")
	resultPanel.AnchorPoint = Vector2.new(0.5, 0.5)
	resultPanel.Position = UDim2.fromScale(0.5, 0.5)
	resultPanel.Size = UDim2.fromOffset(320, 140)
	resultPanel.BackgroundColor3 = C.CreamPaper
	resultPanel.Visible = false
	dress(resultPanel, 18)
	resultPanel.Parent = gui
	resultStars = label(resultPanel, "TextLabel", "", C.Butter)
	resultStars.Position = UDim2.fromOffset(10, 8)
	resultStars.Size = UDim2.new(1, -20, 0, 60)
	resultStars.TextStrokeColor3 = C.InkPlum
	resultStars.TextStrokeTransparency = 0
	resultText = label(resultPanel, "TextLabel", "", C.InkPlum)
	resultText.Position = UDim2.fromOffset(10, 70)
	resultText.Size = UDim2.new(1, -20, 0, 56)
	resultText.TextWrapped = true
end

local function showResult(r: any)
	if type(r) ~= "table" or type(r.Stars) ~= "number" then
		return
	end
	local n = math.clamp(r.Stars, 1, 3)
	resultStars.Text = string.rep("★", n) .. string.rep("☆", 3 - n)
	if r.Event then
		resultText.Text = WORDS[n] .. "\nNow wait for the vote!"
		resultPanel.Visible = true
		task.delay(2.5, function()
			resultPanel.Visible = false
		end)
		return
	end
	-- stars first; the storks then bring the baby (StorkDrop) and DELIVER IT waits by it
	resultText.Text = WORDS[n] .. "\nThe storks are bringing your baby!"
	resultPanel.Visible = true
	resultPanel.Size = UDim2.fromOffset(240, 105)
	TweenService:Create(
		resultPanel,
		TweenInfo.new(0.35, Enum.EasingStyle.Back),
		{ Size = UDim2.fromOffset(320, 140) }
	):Play()
	task.delay(3.2, function()
		resultPanel.Visible = false
	end)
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
