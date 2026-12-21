--!strict
-- Cctv  (client controller)  Skullduggery
--
-- OWNS: what you see at the Storeroom's security desk (the user, 2026-11-25: "when you come the
--   screens can be yellow, and then when you press E they turn green, and each screen shows you
--   the room and the number of people in it"). The monitors glow yellow while nobody watches
--   (they are part of the room's lamp-glow mesh). Press E at the desk (services/Cctv's prompt)
--   and, on your screen only, each monitor turns green and scan-lined with its camera's name, a
--   blinking REC dot and the head count: EMPTY, 1 SKELETON, 3 SKELETONS. Words only, no picture
--   of the room (the user, 2026-11-25: "too much information"). The 12th says NO SIGNAL.
-- WHILE YOU WATCH: the camera stands back from the desk, where the whole bank fits square on
--   (the lens widens on a narrow screen), and you look around freely from there (the user,
--   2026-11-25: "look up and down and sideways", some screens were cut off). It starts facing
--   the bank. Your skeleton is hidden from your own view (it stands between the camera and the
--   screens), and you can't walk. A STOP WATCHING bar at the top of the screen (E, the
--   controller's X, or a tap) stops; the desk's own prompt is hidden meanwhile, since it stops
--   answering E once the camera turns away from it. Walking out of reach or dying also stops
--   it (the server ends the feed).
-- HOW: each monitor is a see-through part just in front of the modelled screen with a
--   SurfaceGui on it (lit by itself, not the room). The camera's place is set after Roblox's
--   camera every frame (it would put the camera back behind you); its turning is left to the
--   camera, so the mouse (right-drag, or shift lock) or a thumb still turns it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UiFont = require(ReplicatedStorage.Shared.util.UiFont)
local Areas = require(ReplicatedStorage.Shared.util.MuseumAreas)
local Device = require(ReplicatedStorage.Shared.util.Device)
local Input = require(script.Parent.Input) :: any
local Layout = require(ReplicatedStorage.Shared.config.MuseumLayout)
local Net = require(ReplicatedStorage.Shared.net)

local GREEN = Color3.fromRGB(140, 255, 170)
local DIM_GREEN = Color3.fromRGB(70, 140, 95)
local SCREEN_BG = Color3.fromRGB(8, 26, 18)
local REC_RED = Color3.fromRGB(230, 60, 50)
-- Skullduggery's UI palette (docs/skeleton/draft-v2.md decisions block), for the stop bar
local INK_NIGHT = Color3.fromHex("#1E1A33")
local BONE_IVORY = Color3.fromHex("#F4EBD9")
local MUSEUM_GOLD = Color3.fromHex("#FFC94A")
local PPS = 100 -- SurfaceGui pixels per stud
local BLINK = 0.6 -- seconds

local Cctv = {}

local player = Players.LocalPlayer
local cfg = Layout.Cctv

type Screen = { part: Part, area: string?, count: TextLabel?, rec: Frame? }
local screens: { Screen } = {}
local built = false
local watching = false
local savedFov = 70
local aimed = false -- the first frame of a watch turns the camera to the bank
local stopBar: ScreenGui? = nil

local CODE = Font.fromEnum(Enum.Font.Code).Family
local function code(bold: boolean): Font
	return Font.new(CODE, if bold then Enum.FontWeight.Bold else Enum.FontWeight.Regular)
end

local function text(parent: Instance, s: string, size: number, bold: boolean): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.FontFace = code(bold)
	t.Text = s
	t.TextSize = size
	t.TextColor3 = GREEN
	t.TextStrokeColor3 = Color3.new(0, 0, 0)
	t.TextStrokeTransparency = 0.4
	t.Parent = parent
	return t
end

local function bar(parent: Instance, h: number, bottom: boolean): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3 = Color3.new(0, 0, 0)
	f.BackgroundTransparency = 0.35
	f.BorderSizePixel = 0
	f.AnchorPoint = Vector2.new(0, if bottom then 1 else 0)
	f.Position = UDim2.fromScale(0, if bottom then 1 else 0)
	f.Size = UDim2.new(1, 0, 0, h)
	f.ZIndex = 3
	f.Parent = parent
	return f
end

local function build()
	built = true
	local centre = Areas.centre(cfg.room)
	if centre == nil then
		return
	end
	local H = cfg.size[2] * PPS
	for i, s in cfg.screens do
		local pos = centre + Areas.offset({ cfg.face, s.at[1], s.at[2] })
		local part = Instance.new("Part")
		part.Name = "CctvScreen" .. i
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Transparency = 1
		part.Size = Vector3.new(cfg.size[1], cfg.size[2], 0.02)
		part.CFrame = CFrame.lookAt(pos, pos + Vector3.new(-1, 0, 0))
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = PPS
		gui.LightInfluence = 0
		gui.Brightness = 1.4
		gui.ClipsDescendants = true
		gui.Parent = part
		local bg = Instance.new("Frame")
		bg.BackgroundColor3 = SCREEN_BG
		bg.BorderSizePixel = 0
		bg.Size = UDim2.fromScale(1, 1)
		bg.Parent = gui
		local entry: Screen = { part = part, area = s.area }
		if s.area then
			-- the camera's name along the top, REC at its right
			local label = "?"
			for _, a in Areas.list() do
				if a.name == s.area then
					label = a.label
				end
			end
			local top = bar(bg, 30, false)
			local name = text(top, string.format("CAM %02d  %s", i, label), 18, true)
			name.TextXAlignment = Enum.TextXAlignment.Left
			name.Position = UDim2.fromOffset(8, 0)
			name.Size = UDim2.new(1, -60, 1, 0)
			name.TextTruncate = Enum.TextTruncate.AtEnd
			name.ZIndex = 4
			local rec = Instance.new("Frame")
			rec.BackgroundColor3 = REC_RED
			rec.BorderSizePixel = 0
			rec.AnchorPoint = Vector2.new(1, 0.5)
			rec.Position = UDim2.new(1, -40, 0.5, 0)
			rec.Size = UDim2.fromOffset(11, 11)
			rec.ZIndex = 4
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(0.5, 0)
			round.Parent = rec
			rec.Parent = top
			local recText = text(top, "REC", 14, true)
			recText.TextColor3 = REC_RED
			recText.AnchorPoint = Vector2.new(1, 0.5)
			recText.Position = UDim2.new(1, -6, 0.5, 0)
			recText.Size = UDim2.fromOffset(30, 20)
			recText.ZIndex = 4
			entry.rec = rec
			-- the head count, big, filling the screen under the name
			local count = text(bg, "", 44, true)
			count.Position = UDim2.fromOffset(0, 30)
			count.Size = UDim2.new(1, 0, 1, -30)
			count.TextWrapped = true
			count.ZIndex = 4
			entry.count = count
		else
			local dead = text(bg, "NO SIGNAL", 30, true)
			dead.TextColor3 = DIM_GREEN
			dead.Size = UDim2.fromScale(1, 1)
			dead.ZIndex = 4
		end
		-- scan lines over everything
		for k = 0, math.floor(H / 4) do
			local line = Instance.new("Frame")
			line.BackgroundColor3 = Color3.new(0, 0, 0)
			line.BackgroundTransparency = 0.8
			line.BorderSizePixel = 0
			line.Position = UDim2.fromOffset(0, k * 4)
			line.Size = UDim2.new(1, 0, 0, 1)
			line.ZIndex = 6
			line.Parent = bg
		end
		table.insert(screens, entry)
	end
end

local function show(counts: { [string]: number })
	for _, s in screens do
		if s.count and s.area then
			local n = counts[s.area] or 0
			s.count.Text = if n == 0
				then "EMPTY"
				elseif n == 1 then "1 SKELETON"
				else n .. " SKELETONS"
			s.count.TextColor3 = if n == 0 then DIM_GREEN else GREEN
		end
	end
end

local function deskPrompt(on: boolean)
	local museum = workspace:FindFirstChild("Museum")
	local room = museum and museum:FindFirstChild(cfg.room)
	local desk = room and room:FindFirstChild("CctvDesk")
	local prompt = desk and desk:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt.Enabled = on -- this screen only
	end
end

-- the STOP WATCHING bar: a key cap (not on a phone) and the words, in the museum's colours
local function makeStopBar(): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = "CctvStop"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 50
	gui.Enabled = false
	local button = Instance.new("TextButton")
	button.Name = "Stop"
	button.AutoButtonColor = false
	button.Text = ""
	button.AnchorPoint = Vector2.new(0.5, 0)
	button.Position = UDim2.new(0.5, 0, 0, 12)
	button.Size = UDim2.fromOffset(0, 36)
	button.AutomaticSize = Enum.AutomaticSize.X
	button.BackgroundColor3 = INK_NIGHT
	button.BackgroundTransparency = 0.1
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 8)
	round.Parent = button
	local edge = Instance.new("UIStroke")
	edge.Color = MUSEUM_GOLD
	edge.Thickness = 1.5
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Parent = button
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 14)
	pad.Parent = button
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, 8)
	list.Parent = button
	local cap = Instance.new("TextLabel")
	cap.Name = "Key"
	cap.Size = UDim2.fromOffset(20, 20)
	cap.BackgroundColor3 = INK_NIGHT
	cap.FontFace = UiFont.HEAVY
	cap.Text = "E"
	cap.TextSize = 12
	cap.TextColor3 = MUSEUM_GOLD
	local capRound = Instance.new("UICorner")
	capRound.CornerRadius = UDim.new(0, 4)
	capRound.Parent = cap
	local capEdge = Instance.new("UIStroke")
	capEdge.Color = MUSEUM_GOLD
	capEdge.Thickness = 1
	capEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	capEdge.Parent = cap
	cap.Parent = button
	local words = Instance.new("TextLabel")
	words.BackgroundTransparency = 1
	words.AutomaticSize = Enum.AutomaticSize.X
	words.Size = UDim2.fromOffset(0, 20)
	words.FontFace = UiFont.BOLD
	words.Text = "STOP WATCHING"
	words.TextSize = 14
	words.TextColor3 = BONE_IVORY
	words.Parent = button
	local function showKey()
		cap.Visible = not Device.prefersTouch()
	end
	showKey()
	Device.onPreferredInputChanged(showKey)
	button.Parent = gui
	button.Activated:Connect(function()
		if watching then
			Net.fire("CctvStop")
		end
	end)
	gui.Parent = player:WaitForChild("PlayerGui")
	return gui
end

-- standing still while you watch: this place has no PlayerModule to switch the controls off,
-- so your own humanoid's walk and jump go to nothing on this screen (your character moves by
-- this screen's physics) and come back as they were
local held: { hum: Humanoid, walk: number, jump: number, height: number }? = nil
local function hold(on: boolean)
	if on then
		local character = player.Character
		local hum = character and character:FindFirstChildOfClass("Humanoid")
		if hum and held == nil then
			held =
				{ hum = hum, walk = hum.WalkSpeed, jump = hum.JumpPower, height = hum.JumpHeight }
			hum.WalkSpeed = 0
			hum.JumpPower = 0
			hum.JumpHeight = 0
		end
	elseif held then
		held.hum.WalkSpeed = held.walk
		held.hum.JumpPower = held.jump
		held.hum.JumpHeight = held.height
		held = nil
	end
end

local function frame()
	local cam = workspace.CurrentCamera
	local centre = Areas.centre(cfg.room)
	if cam == nil or centre == nil then
		return
	end
	local eye = centre + Areas.offset(cfg.eye)
	local look = centre + Areas.offset(cfg.look)
	-- stand back at the eye; face the bank on the first frame, then keep the camera's own turn
	if aimed then
		cam.CFrame = CFrame.new(eye) * cam.CFrame.Rotation
	else
		aimed = true
		cam.CFrame = CFrame.lookAt(eye, look)
	end
	-- fit the whole bank: up and down, and across on a narrow screen
	local d = (look - eye).Magnitude
	local size = cam.ViewportSize
	local aspect = if size.Y > 0 then size.X / size.Y else 16 / 9
	local t = math.max(cfg.bank[2] / 2 / d, cfg.bank[1] / 2 / (d * aspect))
	cam.FieldOfView = math.clamp(2 * math.deg(math.atan(t)), 20, 100)
	local character = player.Character
	if character then
		for _, p in character:GetDescendants() do
			if p:IsA("BasePart") then
				p.LocalTransparencyModifier = 1
			end
		end
	end
end

local function stop()
	if not watching then
		return
	end
	watching = false
	RunService:UnbindFromRenderStep("CctvView")
	local cam = workspace.CurrentCamera
	if cam then
		cam.FieldOfView = savedFov
	end
	hold(false)
	for _, s in screens do
		s.part.Parent = nil
	end
	if stopBar then
		stopBar.Enabled = false
	end
	deskPrompt(true)
end

local function begin()
	watching = true
	if not built then
		build()
	end
	local cam = workspace.CurrentCamera
	savedFov = cam.FieldOfView
	aimed = false
	for _, s in screens do
		s.part.Parent = cam
	end
	hold(true)
	RunService:BindToRenderStep("CctvView", Enum.RenderPriority.Last.Value + 5, frame)
	if stopBar then
		stopBar.Enabled = true
	end
	deskPrompt(false)
	task.spawn(function()
		local on = true
		while watching do
			on = not on
			for _, s in screens do
				if s.rec then
					s.rec.Visible = on
				end
			end
			task.wait(BLINK)
		end
	end)
end

function Cctv.init() end

function Cctv.start()
	stopBar = makeStopBar()
	Input.onPressed("Interact", function()
		if watching then
			Net.fire("CctvStop")
		end
	end)
	Net.on("CctvFeed", function(counts: { [string]: number }?)
		if counts == nil then
			stop()
			return
		end
		if not watching then
			begin()
		end
		show(counts)
	end)
	player.CharacterRemoving:Connect(stop)
end

return Cctv
