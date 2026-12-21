--!strict
-- CameraScreen  (client controller)  Skullduggery
--
-- YOUR HAUNT ON YOUR CAMERA'S BACK SCREEN (the simpler flow, approved by the user 2026-12-05:
-- "everyone gets a picture of a room on their camera. That's the room you have to go to find your
-- haunt... it also makes it more immersive"). A still picture of where your own haunt is (a copy
-- of the room round it with the haunt in it: controllers/Night/haunts, `Haunts.drawScene`), with
-- the room's name, scan-lined with its REC, laid over the screen of the camera drawn in your hands
-- (controllers/FirstPerson's held view). Drawn again only when your haunt changes. A monster near
-- and the picture breaks up and goes, leaving the camera's own grey lined screen: the nearer, the
-- more. (The live view of what's in front of you was cut: screenshots lagged half a second, and a
-- live copy of the room cost too much frame rate, the user 2026-12-05: "keeps crashing the FPS".)

local Players = game:GetService("Players")
local SceneView = require(script.Parent.Parent.ui.SceneView)
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiFont = require(ReplicatedStorage.Shared.util.UiFont)
local Haunts = require(script.Parent.Night.haunts) :: any
local NightState = require(script.Parent.Night.state)

local CameraScreen = {}

local player = Players.LocalPlayer

local STATIC_FROM = 45 -- studs: a monster this near and the picture breaks up
local GONE_AT = 22 -- this near, it's static only
-- the tape glass on the camera's back face, as services/Torch lays it out (share of the face)
local GLASS_CENTRE = Vector2.new(0.44, 0.5)
local GLASS_SIZE = Vector2.new(0.5, 0.48)

local gui: ScreenGui
local frame: Frame
local picture: Frame
local still: Frame -- the haunt's picture goes in here
local roomName: TextLabel
local lines: Frame
local rec: TextLabel
local drawnFor: string? = nil -- the haunt the picture is of

local function monsterDistance(): number
	local me = player.Character
	local root = me and me:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root == nil then
		return math.huge
	end
	local best = math.huge
	local function check(m: Instance)
		if m:IsA("Model") and m ~= me and m:GetAttribute("Monster") == true then
			local r = m:FindFirstChild("HumanoidRootPart") :: BasePart?
			if r then
				best = math.min(best, (r.Position - root.Position).Magnitude)
			end
		end
	end
	for _, p in Players:GetPlayers() do
		if p.Character then
			check(p.Character)
		end
	end
	local bots = workspace:FindFirstChild("NightBots")
	for _, b in (if bots then bots:GetChildren() else {}) :: { Instance } do
		check(b)
	end
	return best
end

-- the held camera's body (it carries the screen), drawn in your hands, or nil
local function body(): BasePart?
	local held = workspace.CurrentCamera:FindFirstChild("HeldView")
	local screen = held and held:FindFirstChild("Screen", true)
	local part = screen and screen.Parent
	return if part and part:IsA("BasePart") then part else nil
end

-- where the glass is on your screen, in pixels (top-left, size), or nil when it's off screen
local function glassRect(part: BasePart): (Vector2?, Vector2?)
	local cam = workspace.CurrentCamera
	local h = part.Size / 2
	-- the back face (+Z): its four corners on your screen
	local lo, hi = Vector2.new(math.huge, math.huge), Vector2.new(-math.huge, -math.huge)
	for _, c in { Vector2.new(-1, -1), Vector2.new(1, -1), Vector2.new(-1, 1), Vector2.new(1, 1) } do
		local w = part.CFrame:PointToWorldSpace(Vector3.new(c.X * h.X, c.Y * h.Y, h.Z))
		-- (partly below the bottom of the screen is fine: the camera is held low, 2026-11-29)
		local v = cam:WorldToViewportPoint(w)
		if v.Z <= 0 then
			return nil, nil
		end
		lo = Vector2.new(math.min(lo.X, v.X), math.min(lo.Y, v.Y))
		hi = Vector2.new(math.max(hi.X, v.X), math.max(hi.Y, v.Y))
	end
	local size = hi - lo
	local centre = lo + size * GLASS_CENTRE
	local glass = size * GLASS_SIZE
	return centre - glass / 2, glass
end

-- the picture of your haunt now, drawn again when it changes; once the front doors are open, the
-- way out instead (the core mode: enough haunts captured, everyone escapes through them)
local function redraw()
	local exit = Haunts.exit()
	local id, room = Haunts.mine()
	local key = if exit then "exit" else id
	if key == drawnFor then
		return
	end
	drawnFor = key
	still:ClearAllChildren()
	if exit then
		roomName.Text = "EXIT: FRONT DOORS"
		local foyer = workspace:FindFirstChild("Museum")
		local doors = foyer and foyer:FindFirstChild("FrontDoors") :: BasePart?
		local back = if doors then doors.CFrame.LookVector else Vector3.zAxis
		local eye = CFrame.lookAt(exit + back * 18 + Vector3.new(0, 4, 0), exit)
		local w = Instance.new("WorldModel")
		SceneView.fill(w, eye, 40, 120)
		SceneView.view(still, w, eye, 55)
		return
	end
	roomName.Text = if room then room else ""
	if id then
		Haunts.drawScene(id, still)
	end
end

local function step()
	local part = body()
	local inNight = NightState.role == "Innocent"
		and not NightState.out
		and workspace:GetAttribute("NightPhase") == "Night"
	local at, size = nil, nil
	if part and inNight and player:GetAttribute("Aiming") ~= true then
		at, size = glassRect(part)
	end
	if at == nil or size == nil then
		frame.Visible = false
		return
	end
	frame.Visible = drawnFor ~= nil
	frame.Position = UDim2.fromOffset(math.round(at.X), math.round(at.Y))
	frame.Size = UDim2.fromOffset(math.round(size.X), math.round(size.Y))
	-- the monster near: the picture breaks up, then goes (the camera's own lined screen shows)
	local d = monsterDistance()
	local on = true
	if d <= GONE_AT then
		on = false
	elseif d <= STATIC_FROM then
		local k = (STATIC_FROM - d) / (STATIC_FROM - GONE_AT)
		on = math.random() >= k * 0.7
		picture.Position = UDim2.fromOffset(math.random(-3, 3) * k, 0)
	else
		picture.Position = UDim2.fromOffset(0, 0)
	end
	picture.Visible = on
	lines.Visible = on
	rec.Visible = on
end

function CameraScreen.init() end

function CameraScreen.start()
	gui = Instance.new("ScreenGui")
	gui.Name = "CameraScreen"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.DisplayOrder = -1 -- under every other screen gui
	gui.Parent = player:WaitForChild("PlayerGui")
	-- see-through: where the picture drops out (the static), the camera's own lined screen shows
	frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.ClipsDescendants = true
	frame.Visible = false
	frame.Parent = gui
	picture = Instance.new("Frame")
	picture.Size = UDim2.fromScale(1, 1)
	picture.BackgroundColor3 = Color3.fromRGB(14, 18, 16)
	picture.BorderSizePixel = 0
	picture.Parent = frame
	still = Instance.new("Frame")
	still.Name = "Haunt"
	still.BackgroundTransparency = 1
	still.Size = UDim2.fromScale(1, 1)
	still.Parent = picture
	-- a camcorder's tint over it
	local tint = Instance.new("Frame")
	tint.Size = UDim2.fromScale(1, 1)
	tint.BackgroundColor3 = Color3.fromRGB(120, 200, 150)
	tint.BackgroundTransparency = 0.88
	tint.BorderSizePixel = 0
	tint.ZIndex = 2
	tint.Parent = picture
	lines = Instance.new("Frame")
	lines.BackgroundTransparency = 1
	lines.Size = UDim2.fromScale(1, 1)
	lines.ZIndex = 3
	lines.Parent = frame
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 3)
	list.Parent = lines
	for _ = 1, 40 do
		local line = Instance.new("Frame")
		line.Size = UDim2.new(1, 0, 0, 1)
		line.BackgroundColor3 = Color3.new(0, 0, 0)
		line.BackgroundTransparency = 0.75
		line.BorderSizePixel = 0
		line.ZIndex = 3
		line.Parent = lines
	end
	rec = Instance.new("TextLabel")
	rec.BackgroundTransparency = 1
	rec.Position = UDim2.fromOffset(4, 2)
	rec.Size = UDim2.fromOffset(50, 14)
	rec.Font = Enum.Font.GothamBold
	rec.TextSize = 11
	rec.TextColor3 = Color3.fromHex("#D94A5A")
	rec.TextXAlignment = Enum.TextXAlignment.Left
	rec.Text = "● REC"
	rec.ZIndex = 4
	rec.Parent = frame
	-- the room's name along the bottom of the screen
	roomName = Instance.new("TextLabel")
	roomName.Name = "Room"
	roomName.BackgroundColor3 = Color3.new(0, 0, 0)
	roomName.BackgroundTransparency = 0.45
	roomName.BorderSizePixel = 0
	roomName.AnchorPoint = Vector2.new(0, 1)
	roomName.Position = UDim2.fromScale(0, 1)
	roomName.Size = UDim2.new(1, 0, 0.26, 0)
	roomName.FontFace = UiFont.TITLE
	roomName.TextScaled = true
	roomName.TextColor3 = Color3.fromHex("#F4EBD9")
	roomName.Text = ""
	roomName.ZIndex = 5
	roomName.Parent = frame
	Haunts.mineChanged:Connect(function()
		task.defer(redraw)
	end)
	redraw()
	RunService:BindToRenderStep("CameraScreen", Enum.RenderPriority.Camera.Value + 5, step)
end

return CameraScreen
