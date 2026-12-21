--!strict
-- Tutorial  (client controller)  GREYBOX (D75)
--
-- OWNS: The first-time walkthrough, told by the Boss's floating head (a small portrait at the
--   top centre as a slim quest banner with his head) and shown by a beam
--   of scrolling arrows from the player's hip to where they should go:
--     1. Home: from the spawn to your pod's Baby Workshop bench.
--     2. Build your first monster baby (the bench's "Build a baby").
--     3. The storks bring it: walk up to it and press DELIVER IT!
--     4. Pick your stop on the Route Board's map.  5. LAUNCH! from the launch tube.
--     6. Run to the house and deliver at the door.
--     7. After day one the Guide attribute leads on: the first box, then the skateboard.
--   Arrows aim at the nearest ProximityPrompt for each step (found by its ActionText), so they
--   follow the real places. Not saved yet: it runs on every join until the Data service lands.
--   SKIP closes it.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Device = require(ReplicatedStorage.Shared.util.Device)
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local RebirthConfig = require(ReplicatedStorage.Shared.config.Rebirths)
local VehicleConfig = require(ReplicatedStorage.Shared.config.Vehicles)
local WingPower = require(ReplicatedStorage.Shared.config.WingPower)
local StorkRig = require(ReplicatedStorage.Shared.util.StorkRig)
local StorkDrop = require(script.Parent.StorkDrop) :: any
local Menu = require(script.Parent.Parent.ui.Menu)
local StorkTalk = require(script.Parent.Parent.ui.StorkTalk)
local Workshop = require(script.Parent.Workshop) :: any

local C = Palette.Core
local player = Players.LocalPlayer

local HEAD = 40 -- portrait size, px (a quest-banner icon)

local Tutorial = {}

local gui: ScreenGui
local bubbleText: TextLabel
local target: (() -> { Vector3 }?)? = nil -- returns the waypoints to walk, last = goal
local step = 0
local running = false
local lastLine = ""
local tipUntil = 0

-- the boss's head ---------------------------------------------------------------------------

local function bossHead(parent: Frame)
	local vp = Instance.new("ViewportFrame")
	vp.Size = UDim2.fromScale(1, 1)
	vp.BackgroundColor3 = C.Butter
	vp.Ambient = Color3.fromRGB(200, 200, 200)
	vp.LightColor = Color3.new(1, 1, 1)
	vp.LightDirection = Vector3.new(-0.4, -1, -0.6)
	Instance.new("UICorner", vp).CornerRadius = UDim.new(1, 0)
	local stroke = Instance.new("UIStroke", vp)
	stroke.Color, stroke.Thickness = C.InkPlum, 4
	vp.Parent = parent
	local world = Instance.new("WorldModel")
	world.Parent = vp
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.Parent = vp
	vp.CurrentCamera = cam
	local ok, rig = pcall(StorkRig.new, "StorkBoss")
	if not ok then
		return
	end
	rig.Model.Parent = world
	rig:moveTo(CFrame.new())
	rig:play("Idle")
	local head = rig.Model:FindFirstChild("Head", true) :: Bone?
	RunService.RenderStepped:Connect(function()
		if not vp.Visible or not head then
			return
		end
		local h = head.WorldPosition + Vector3.new(0, 0.3, 0)
		cam.CFrame = CFrame.lookAt(h + Vector3.new(0.8, 0.4, -6.2), h)
	end)
end

local function buildUi()
	gui = Instance.new("ScreenGui")
	gui.Name = "Tutorial"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 12
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")
	-- a slim quest banner, top centre under HOME / DELIVER (2026-11-22: measured against the
	-- user's reference game, its banner is ~5% of the screen tall; ours was 23%). A small boss
	-- head on the left, one dark pill of text, a tiny skip on the right.
	local box = Instance.new("Frame")
	box.BackgroundColor3 = C.InkPlum
	box.BackgroundTransparency = 0.15
	box.AnchorPoint = Vector2.new(0.5, 0)
	box.Position = UDim2.new(0.5, 0, 0, 72)
	-- just under HOME / DELIVER, wherever the top bar puts them (inset added back, see below)
	RunService.RenderStepped:Connect(function()
		if not gui.Enabled then
			return
		end
		local home = player.PlayerGui:FindFirstChild("HOME", true) :: GuiObject?
		if home and home.AbsoluteSize.Y > 0 then
			local y = home.AbsolutePosition.Y
				+ home.AbsoluteSize.Y
				+ GuiService:GetGuiInset().Y
				+ 10
			box.Position = UDim2.new(0.5, 0, 0, y)
		end
	end)
	box.Size = UDim2.fromOffset(0, 34)
	box.AutomaticSize = Enum.AutomaticSize.X
	Instance.new("UICorner", box).CornerRadius = UDim.new(1, 0)
	local pad = Instance.new("UIPadding", box)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, HEAD + 6), UDim.new(0, 34)
	box.Parent = gui
	if Device.prefersTouch() then
		local sc = Instance.new("UIScale")
		sc.Scale = 0.85
		sc.Parent = box
	end
	-- a menu has the screen to itself: he steps out and comes back after (ui/Menu)
	Menu.changed:Connect(function(open)
		box.Visible = not open
	end)
	local headFrame = Instance.new("Frame")
	headFrame.BackgroundTransparency = 1
	headFrame.AnchorPoint = Vector2.new(0, 0.5)
	headFrame.Position = UDim2.new(0, -HEAD - 2, 0.5, 0)
	headFrame.Size = UDim2.fromOffset(HEAD, HEAD)
	headFrame.Parent = box
	bossHead(headFrame)
	bubbleText = Instance.new("TextLabel")
	bubbleText.BackgroundTransparency = 1
	bubbleText.Size = UDim2.fromScale(0, 1)
	bubbleText.AutomaticSize = Enum.AutomaticSize.X
	bubbleText.Font = Enum.Font.FredokaOne
	bubbleText.TextSize = 17
	bubbleText.TextColor3 = C.CreamPaper
	bubbleText.Parent = box
	local skip = Instance.new("TextButton")
	skip.AnchorPoint = Vector2.new(0, 0.5)
	skip.Position = UDim2.new(1, 6, 0.5, 0)
	skip.Size = UDim2.fromOffset(24, 24)
	skip.BackgroundColor3 = C.MutedPlum
	skip.Text = ""
	-- two drawn chevrons, true centre (a » glyph sat off-centre in the circle)
	for _, dx in { -3.5, 3.5 } do
		for _, r in { 45, -45 } do
			local bar = Instance.new("Frame")
			bar.BackgroundColor3 = C.CreamPaper
			bar.BorderSizePixel = 0
			bar.AnchorPoint = Vector2.new(0.5, 0.5)
			bar.Size = UDim2.fromOffset(7, 2)
			bar.Rotation = r
			bar.Position = UDim2.new(0.5, dx, 0.5, if r > 0 then -2 else 2)
			bar.Parent = skip
		end
	end
	Instance.new("UICorner", skip).CornerRadius = UDim.new(1, 0)
	skip.Parent = box
	skip.Activated:Connect(function()
		Tutorial.finish()
	end)
end

local sayId = 0
local function say(text: string)
	lastLine = text
	gui.Enabled = true
	sayId += 1
	local id = sayId
	-- the whole line is laid out at once and shown letter by letter, so the bubble is its full
	-- size from the start (2026-11-22: growing it while typing sometimes cut the end off)
	bubbleText.Text = text
	bubbleText.MaxVisibleGraphemes = 0
	task.spawn(function()
		local n = utf8.len(text) or #text
		for i = 1, n do
			if sayId ~= id then
				return -- a newer line took over
			end
			bubbleText.MaxVisibleGraphemes = i
			-- his voice: the same talk beep as his speech bubbles, low
			if gui.Enabled and i % 3 == 1 then
				StorkTalk.beep(0.8)
			end
			task.wait(0.025)
		end
		bubbleText.MaxVisibleGraphemes = -1
	end)
end

-- the arrow trail -------------------------------------------------------------------------------
-- The user's arrow (it points down the image) as small billboards that glide from the player's
-- hip along the waypoints still ahead to the goal. They're placed again every frame from where
-- you are, so they follow you smoothly instead of snapping; each one is turned on screen to
-- point along the path, so it always reads the right way whatever the camera does. Straight
-- legs, off the floor, light teal at your end into light butter at the goal. A waypoint drops
-- off once you reach it.

local ARROW_TEX = "rbxassetid://1053551368"
local HIP = Vector3.new(0, -1, 0) -- the trail leaves the player here (root space)
local LIFT = 2 -- studs the waypoints sit above the floor
local REACHED = 7 -- studs: a waypoint counts as reached
local SPACING = 5.5 -- studs between arrows (wide enough not to bunch when looking along them)
local SPEED = 2.6 -- studs a second the arrows glide toward the goal
local MAX_ARROWS = 18
local ARROW_SIZE = 2.4 -- studs

local points: { Attachment } = {} -- waypoints still ahead; the last is the goal
local trailGoal: Vector3? = nil

type Arrow = { At: Attachment, Gui: BillboardGui, Img: ImageLabel }
local arrows: { Arrow } = {}

local function arrowPool(): { Arrow }
	if #arrows > 0 then
		return arrows
	end
	for _ = 1, MAX_ARROWS do
		local at = Instance.new("Attachment")
		at.Name = "GuideArrow"
		at.Parent = workspace.Terrain
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromScale(ARROW_SIZE, ARROW_SIZE)
		bb.LightInfluence = 0
		bb.Adornee = at
		bb.Enabled = false
		bb.Parent = at
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromScale(1, 1)
		img.Image = ARROW_TEX
		img.Parent = bb
		table.insert(arrows, { At = at, Gui = bb, Img = img })
	end
	return arrows
end

local function hideArrows()
	for _, ar in arrows do
		ar.Gui.Enabled = false
	end
end

local function clearTrail()
	for _, a in points do
		a:Destroy()
	end
	points = {}
	trailGoal = nil
	hideArrows()
end

local castParams = RaycastParams.new()
castParams.FilterType = Enum.RaycastFilterType.Exclude

local function ground(p: Vector3): Vector3
	local list: { Instance } = {}
	local dropped = workspace:FindFirstChild("DroppedBabies")
	if dropped then
		table.insert(list, dropped)
	end
	if player.Character then
		table.insert(list, player.Character)
	end
	castParams.FilterDescendantsInstances = list
	local hit = workspace:Raycast(p + Vector3.new(0, 6, 0), Vector3.new(0, -14, 0), castParams)
	return if hit then hit.Position else p - Vector3.new(0, 3, 0)
end

local function rootPart(): BasePart?
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function rootPos(): Vector3?
	local root = rootPart()
	return root and root.Position
end

-- lays the waypoints to the goal (the arrows follow the player by themselves)
local function layTrail(pts: { Vector3 })
	clearTrail()
	for i, p in pts do
		local a = Instance.new("Attachment")
		a.Name = "GuidePoint"
		-- the goal itself (a prompt's part) stays where it is; turns float over the floor
		a.WorldPosition = if i == #pts then p else ground(p) + Vector3.new(0, LIFT, 0)
		a.Parent = workspace.Terrain
		table.insert(points, a)
	end
	trailGoal = pts[#pts]
end

-- each frame: the arrows along hip -> waypoints -> goal, gliding toward the goal
local function drawArrows()
	local root = rootPart()
	local cam = workspace.CurrentCamera
	if root == nil or #points == 0 or cam == nil then
		hideArrows()
		return
	end
	local path = { root.CFrame:PointToWorldSpace(HIP) }
	for _, a in points do
		table.insert(path, a.WorldPosition)
	end
	local total = 0
	for i = 1, #path - 1 do
		total += (path[i + 1] - path[i]).Magnitude
	end
	local pool = arrowPool()
	local along = (os.clock() * SPEED) % SPACING -- the first arrow's distance: grows, so they flow out
	local leg, legStart = 1, 0
	for n, ar in pool do
		local d = along + (n - 1) * SPACING
		while leg < #path and d > legStart + (path[leg + 1] - path[leg]).Magnitude do
			legStart += (path[leg + 1] - path[leg]).Magnitude
			leg += 1
		end
		if leg >= #path or d > total - 1 then
			ar.Gui.Enabled = false
			continue
		end
		local a, b = path[leg], path[leg + 1]
		local dir = (b - a).Unit
		local p = a + dir * (d - legStart)
		ar.At.WorldPosition = p
		-- point the image's arrow (drawn pointing down) along the path as seen on screen
		local s0, on0 = cam:WorldToViewportPoint(p)
		local s1 = cam:WorldToViewportPoint(p + dir)
		ar.Img.Rotation = math.deg(math.atan2(s1.Y - s0.Y, s1.X - s0.X)) - 90
		ar.Img.ImageColor3 = Palette.Guide.From:Lerp(Palette.Guide.To, math.clamp(d / total, 0, 1))
		-- fade in by the player, out at the goal
		ar.Img.ImageTransparency = 1 - math.clamp(math.min((d - 1) / 2, (total - d) / 3), 0, 1)
		ar.Gui.Enabled = on0
	end
end

-- each frame: drop waypoints you've reached
local function updateTrail()
	local me = rootPos()
	if me == nil or #points == 0 then
		return
	end
	while
		#points > 1
		and ((points[1].WorldPosition - me) * Vector3.new(1, 0, 1)).Magnitude < REACHED
	do
		points[1]:Destroy()
		table.remove(points, 1)
	end
end

-- targets -------------------------------------------------------------------------------------

local function nearestPrompt(match: (ProximityPrompt) -> boolean): BasePart?
	local root = player.Character
		and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root == nil then
		return nil
	end
	local best, bestD = nil, math.huge
	for _, d in workspace:GetDescendants() do
		if
			d:IsA("ProximityPrompt")
			and d.Enabled
			and match(d)
			and d.Parent
			and d.Parent:IsA("BasePart")
		then
			local part = d.Parent :: BasePart
			local dist = (part.Position - root.Position).Magnitude
			if dist < bestD then
				best, bestD = part, dist
			end
		end
	end
	return best
end

local function myBench(): BasePart?
	local pods = workspace:FindFirstChild("Pods")
	local pod = pods and pods:FindFirstChild("Pod" .. tostring(player:GetAttribute("Pod")))
	return pod and pod:FindFirstChild("Bench", true) :: BasePart? -- (inside the WorkshopBench model)
end

local function toPrompt(match: (ProximityPrompt) -> boolean): () -> { Vector3 }?
	return function()
		local p = nearestPrompt(match)
		return if p then { p.Position } else nil
	end
end

-- steps -----------------------------------------------------------------------------------------
-- Show, don't tell (2026-11-17): no boss text during the first day, only the arrow trail to
-- where you go next. The server's FirstDay attribute says the step (FirstDay service); after
-- the baby is built the client walks you on: pick it up -> Route Board -> hatch -> the door.

local function myPod(): Instance?
	local pods = workspace:FindFirstChild("Pods")
	return pods and pods:FindFirstChild("Pod" .. tostring(player:GetAttribute("Pod")))
end

local function inMyPod(name: string, match: (ProximityPrompt) -> boolean): () -> { Vector3 }?
	return function()
		local pod = myPod()
		if pod == nil then
			return nil
		end
		local me = rootPos()
		local best, bestD = nil, math.huge
		for _, d in pod:GetDescendants() do
			if
				d:IsA("ProximityPrompt")
				and d.Enabled
				and match(d)
				and d.Parent
				and d.Parent:IsA("BasePart")
			then
				local at = (d.Parent :: BasePart).Position
				local dist = if me then (at - me).Magnitude else 0
				if dist < bestD then
					best, bestD = at, dist
				end
			end
		end
		if best == nil then
			-- not there yet (a letter still falling): head for the named part
			local part = pod:FindFirstChild(name, true) :: BasePart?
			return if part then { part.Position } else nil
		end
		return { best }
	end
end

local go: (n: number) -> ()

-- 3 Unlock  4 Letter  5 Build  6 Baby  7 Route Board  8 hatch  9 door
local STEP_OF = { Unlock = 3, Letter = 4, Build = 5, Baby = 6 }

function go(n: number)
	step = n
	clearTrail()
	target = nil
	if n == 3 then
		target = inMyPod("Padlock", function(p)
			return p.ActionText == "Unlock"
		end)
	elseif n == 4 then
		-- the middle of the red mailbox (its Orders E floats above it)
		target = function()
			local pod = myPod()
			local box = pod and pod:FindFirstChild("Mailbox", true)
			if box and box:IsA("Model") then
				local cf = box:GetBoundingBox()
				return { cf.Position }
			end
			return nil
		end
	elseif n == 5 then
		-- a straight line to your workshop bench
		target = function()
			local bench = myBench()
			return if bench then { bench.Position } else nil
		end
	elseif n == 6 then
		-- no ground trail to the baby: an arrow points at the DELIVER button (TopBar, D79)
		target = function()
			return nil
		end
	elseif n == 7 then
		target = toPrompt(function(p)
			return p.ActionText == "Open map"
		end)
	elseif n == 8 then
		target = toPrompt(function(p)
			return p.ActionText == "LAUNCH!"
		end)
	elseif n == 9 then
		target = function()
			return nil -- the runner takes over; the house is at the end of the course
		end
	end
end

-- A one-off line from the Boss (e.g. the first tap on the Server Delivery ticket), shown for
-- `seconds`; the tutorial's own line comes back afterwards.
function Tutorial.tip(text: string, seconds: number)
	-- not over the results card or a menu: he waits until they're gone
	local pg = player:FindFirstChild("PlayerGui")
	local function busy()
		return pg ~= nil and pg:FindFirstChild("Stamp") ~= nil or Menu.anyOpen()
	end
	if busy() then
		task.spawn(function()
			while busy() do
				task.wait(0.2)
			end
			task.wait(0.5)
			Tutorial.tip(text, seconds)
		end)
		return
	end
	local resume = lastLine
	tipUntil = os.clock() + seconds
	say(text)
	task.delay(seconds, function()
		if os.clock() >= tipUntil - 0.05 and running and lastLine == text then
			say(resume)
		end
	end)
end

-- after day one --------------------------------------------------------------------------------
-- The server's Guide attribute says what's next; the arrows and a line from the Boss lead:
--   Unbox: HOME, then the Unboxer's E (Unboxer service).
--   Train: HOME, then your Sky Trampoline, until you have the Wing Power for the next stop
--     (Trampoline service ends it, and sets Shop).
--   Shop: quiet until you can afford the Blue Bandana for your stork; then arrows to the
--     Stork Shop on Floor 2 (Vehicles service ends the guide).
-- Each line is said once per visit to that part of the walk.

local homeArrow: TextLabel
local said: { [string]: boolean } = {}
-- just bought the bandana: one more walk, to the order board, then the arrows stop
local toOrders = false
local magnetEquipped = false -- the training step waits for this

local function once(key: string, text: string, seconds: number?)
	if not said[key] then
		said[key] = true
		Tutorial.tip(text, seconds or 6)
	end
end

-- which HQ floor you are on (1..4), or nil out on a pod or a bridge
local function hqFloor(): number?
	local model = HqLayout.findModel()
	local me = rootPos()
	if model == nil or me == nil then
		return nil
	end
	local pivot = model:GetPivot()
	local flat = (me - pivot.Position) * Vector3.new(1, 0, 1)
	if flat.Magnitude > 70 then
		return nil
	end
	local best, gap = nil, math.huge
	for i in HqLayout.FLOORS do
		local d = math.abs(me.Y - 3 - HqLayout.onFloor(pivot, i, Vector2.zero).Y)
		if d < gap then
			best, gap = i, d
		end
	end
	return if gap < 8 then best else nil
end

local function tubeOn(floor: number): Vector3?
	local model = HqLayout.findModel()
	local prompts = model and model:FindFirstChild("TubePrompts")
	local part = prompts and prompts:FindFirstChild("Floor" .. floor) :: BasePart?
	return part and part.Position
end

local function nearPod(): boolean
	local pod = myPod()
	local spot = pod and pod:FindFirstChild("Bench", true) :: BasePart?
	local me = rootPos()
	if spot == nil or me == nil then
		return false
	end
	local at = spot.Position
	return ((at - me) * Vector3.new(1, 0, 1)).Magnitude < 70
end

-- the guide's trail for now (or nil) and a key that changes when the target does
local function guide(): ((() -> { Vector3 }?)?, string)
	homeArrow.Visible = false
	local g = player:GetAttribute("Guide")
	if player:GetAttribute("InRun") or player:GetAttribute("State") or Menu.anyOpen() then
		return nil, "none"
	end
	-- an order taken (no letter since 2026-11-22): the arrow walks you to your workshop bench
	-- (the bandana step is quiet until you can afford it, so these walks run under it too)
	local free = g == nil or g == "Shop"
	if free and player:GetAttribute("HasOrder") and not Workshop.isOpen() then
		toOrders = false
		if not nearPod() then
			homeArrow.Visible = true
			return nil, "home"
		end
		return function()
			local b = myBench()
			return if b then { b.Position } else nil
		end,
			"bench"
	end
	-- after the skateboard: just HOME; once you're home the hopping mailbox takes over, no
	-- arrows (2026-11-22: by now you know the loop)
	if free and toOrders then
		if player:GetAttribute("HasOrder") or nearPod() then
			toOrders = false
			return nil, "none"
		end
		homeArrow.Visible = true
		return nil, "home"
	end
	if g == nil then
		return nil, "none"
	end
	if g == "Unbox" then
		if not nearPod() then
			homeArrow.Visible = true
			once("homeU", "You got a special box! Tap HOME.")
			return nil, "home"
		end
		once("unbox", "Open it at the Unboxer!")
		return inMyPod("Unboxer", function(p)
			return p.ActionText == "Open boxes"
		end), "unbox"
	end
	if g == "Shop" then
		-- after the Unboxer: your first ride, the skateboard, at the vehicle stall on Floor 2
		-- (by the Boss). Until you can afford it, just the goal, no arrows.
		local pg = player.PlayerGui
		if
			pg:FindFirstChild("UnboxerScreen")
			or pg:FindFirstChild("UnboxReveal")
			or pg:FindFirstChild("InventoryArrow")
			or pg:FindFirstChild("Stamp")
		then
			return nil, "wait"
		end
		local price = VehicleConfig.List[1].Price
		local gems = (player:GetAttribute("Tips") :: number?) or 0
		-- not while you train, nor before your next delivery's done: it came out of nowhere
		if
			gems < price
			or pg:FindFirstChild("TrampolineGui")
			or toOrders
			or player:GetAttribute("HasOrder")
		then
			return nil, "none"
		end
		once("shop", "You can buy your stork a bandana! The Stork Shop is by my desk.", 7)
		local f = hqFloor()
		if f == 2 or f == nil then
			return function()
				local shop = workspace:FindFirstChild("VehicleShop")
				local pad = shop and shop:FindFirstChild("ShopPad") :: BasePart?
				return if pad then { pad.Position } else nil
			end,
				"vehicleshop"
		end
		return function()
			local t = tubeOn(f)
			return if t then { t } else nil
		end,
			"tube" .. f
	end
	if g == "Train" then
		-- the Gem Magnet first: no training line until it's equipped for your next run (both
		-- lines at once clashed, 2026-11-22)
		local pg = player.PlayerGui
		if
			player:GetAttribute("EquippedItem") ~= nil
			or ((player:GetAttribute("Deliveries") :: number?) or 0) >= 2
		then
			magnetEquipped = true
		end
		if
			not magnetEquipped
			or pg:FindFirstChild("UnboxerScreen")
			or pg:FindFirstChild("UnboxReveal")
			or pg:FindFirstChild("InventoryArrow")
		then
			return nil, "wait"
		end
		if player.PlayerGui:FindFirstChild("TrampolineGui") then
			once("trainOn", "Press as you land to bounce higher! Perfect ones count most.", 7)
			return nil, "none"
		end
		local need = WingPower.Need[2]
		if not nearPod() then
			homeArrow.Visible = true
			once("homeT", "Time to train! Tap HOME and power up your wings.")
			return nil, "home"
		end
		once("train", ("Time to train! Bounce to %d Wing Power and fly further!"):format(need), 7)
		return inMyPod("Trampoline", function(p)
			return p.ActionText == "Bounce"
		end),
			"trampoline"
	end
	return nil, "none"
end

local function buildHomeArrow()
	local sg = Instance.new("ScreenGui")
	sg.Name = "GuideHome"
	sg.IgnoreGuiInset = true
	sg.ResetOnSpawn = false
	sg.DisplayOrder = 13
	sg.Parent = player:WaitForChild("PlayerGui")
	homeArrow = Instance.new("ImageLabel")
	homeArrow.BackgroundTransparency = 1
	homeArrow.AnchorPoint = Vector2.new(1, 0.5)
	homeArrow.Size = UDim2.fromOffset(56, 56)
	-- the guide's own arrow (same picture and colour as the path arrows), turned to point up
	homeArrow.Image = "rbxassetid://1053551368"
	homeArrow.ImageColor3 = Palette.Guide.From
	homeArrow.Rotation = 270 -- points right, at HOME from its left (the banner is under it)
	homeArrow.ScaleType = Enum.ScaleType.Fit
	homeArrow.Visible = false
	homeArrow.Parent = sg
	-- bounces beside the top bar's HOME button, on its left (2026-11-22: under it, it sat on
	-- the Boss's banner)
	RunService.RenderStepped:Connect(function()
		if not homeArrow.Visible then
			return
		end
		local home = player.PlayerGui:FindFirstChild("HOME", true) :: GuiObject?
		-- hidden with HOME (it shows only once your pod is open)
		local shown = home ~= nil
		local o: Instance? = home
		while shown and o and o:IsA("GuiObject") do
			shown = (o :: GuiObject).Visible
			o = o.Parent
		end
		homeArrow.ImageTransparency = if shown then 0 else 1
		if home == nil then
			return
		end
		-- AbsolutePosition is measured from under Roblox's top bar even in a gui that ignores
		-- the inset, so add the inset back (without it the arrow sat 58 px up, over HOME)
		local p, sz = home.AbsolutePosition, home.AbsoluteSize
		local inset = GuiService:GetGuiInset().Y
		homeArrow.Position = UDim2.fromOffset(
			p.X - 6 - math.abs(math.sin(os.clock() * 5)) * 10,
			p.Y + inset + sz.Y / 2
		)
	end)
	-- enough stars for your first rebirth: the Rebirth screen pops up by itself, with its
	-- benefits (once you're out of the workshop and off a run), and the Boss says why
	local toldRebirth = false
	local function rebirthReady()
		local first = RebirthConfig.List[1]
		if
			toldRebirth
			or ((player:GetAttribute("Rebirths") :: number?) or 0) > 0
			or ((player:GetAttribute("Tips") :: number?) or 0) < first.CostGems
			or ((player:GetAttribute("Level") :: number?) or 1) < first.MinLevel
		then
			return
		end
		toldRebirth = true
		task.spawn(function()
			while
				Workshop.isOpen()
				or player:GetAttribute("InRun")
				or player:GetAttribute("State")
			do
				task.wait(0.5)
			end
			task.wait(1.5)
			local Rebirth = require(script.Parent.Rebirth) :: any
			Rebirth.show()
			Tutorial.tip("You can rebirth now! Tap REBIRTH.", 7)
		end)
	end
	player:GetAttributeChangedSignal("Tips"):Connect(rebirthReady)
	player:GetAttributeChangedSignal("Level"):Connect(rebirthReady)
	rebirthReady()
	-- the last step: the skateboard is yours, and what comes next
	local lastGuide = player:GetAttribute("Guide")
	player:GetAttributeChangedSignal("Guide"):Connect(function()
		local g = player:GetAttribute("Guide")
		if lastGuide == "Train" and g ~= "Train" then
			-- strong enough for the next stop (tip waits for any menu to close)
			Tutorial.tip("Enough Wing Power! Make another baby, then unlock the next stop.", 6)
			task.spawn(function()
				task.wait(0.5)
				while Menu.anyOpen() do
					task.wait(0.2)
				end
				task.wait(4.2)
				toOrders = true
				Tutorial.tip("Go home and take your next order from the mailbox!", 6)
			end)
		end
		lastGuide = g
	end)
	-- the moment you have the Wing Power AND gems for your next stop, the Boss says so (once
	-- per stop)
	local toldStop = 0
	local function stopReady()
		local open = (player:GetAttribute("StopsUnlocked") :: number?) or 1
		local nextStop = open + 1
		local need, gems = WingPower.Need[nextStop], WingPower.Gems[nextStop]
		if need == nil or toldStop >= nextStop then
			return
		end
		if
			((player:GetAttribute("WingPower") :: number?) or 0) >= need
			and ((player:GetAttribute("Tips") :: number?) or 0) >= gems
		then
			toldStop = nextStop
			Tutorial.tip(
				("Stop %d is ready to unlock! Open it on the Route Board."):format(nextStop),
				6
			)
		end
	end
	for _, a in { "WingPower", "Tips", "StopsUnlocked" } do
		player:GetAttributeChangedSignal(a):Connect(stopReady)
	end
	-- the updraft's floor menu: say which floor
	Net.on("TubeMenuOpened", function(current)
		if player:GetAttribute("Guide") == "Shop" and current ~= 2 then
			Tutorial.tip("Floor 2: the vehicle shop!", 5)
		end
	end)
end

function Tutorial.finish()
	running = false
	step = 0
	target = nil
	clearTrail()
	gui.Enabled = false
end

function Tutorial.init()
	buildUi()
	Net.on("WorkshopResult", function(r)
		if running and step <= 5 and type(r) == "table" and not r.Event then
			go(6)
		end
	end)
	ProximityPromptService.PromptTriggered:Connect(function(p)
		if not running then
			return
		end
		if step == 8 and p.ActionText == "LAUNCH!" then
			go(9)
		end
	end)
	-- a stop picked on the Route Board's map: off to the launch tube
	player:GetAttributeChangedSignal("Stop"):Connect(function()
		if running and step == 7 and player:GetAttribute("Stop") then
			go(8)
		end
	end)
	StorkDrop.onLanded(function(at)
		-- the storks set your baby down: why the clock runs on a delivery (2026-11-22)
		if at ~= nil then
			if ((player:GetAttribute("Deliveries") :: number?) or 0) < 1 then
				Tutorial.tip("Deliver the baby before it wakes up!", 5)
			else
				Tutorial.tip("Baby on the way! It's at the nest in the middle.", 5)
			end
		end
		if running and step == 6 and at == nil then
			go(7) -- picked up: off to the Route Board
		end
	end)
end

function Tutorial.start()
	if player.Character == nil then
		player.CharacterAdded:Wait()
	end
	task.wait(2) -- let the spawn and the HQ stream in
	local function follow()
		local s = player:GetAttribute("FirstDay")
		local n = STEP_OF[s :: any]
		if n == nil then
			if running then
				Tutorial.finish()
			end
			return
		end
		running = true
		-- the client's own later steps (7..9) stay while the server still says Baby
		if n == 6 and step >= 6 then
			return
		end
		go(n)
	end
	player:GetAttributeChangedSignal("FirstDay"):Connect(follow)
	follow()
	RunService:BindToRenderStep("GuideArrows", Enum.RenderPriority.Camera.Value + 1, drawArrows)
	buildHomeArrow()
	local lastLook, laidKey = 0, ""
	RunService.Heartbeat:Connect(function()
		-- no boss text on the first day; only a one-off tip shows the portrait
		local inRoom = Workshop.isOpen()
		gui.Enabled = os.clock() < tipUntil and not inRoom
		if inRoom then
			if #points > 0 then
				clearTrail()
			end
			return
		end
		updateTrail()
		if os.clock() - lastLook < 0.25 then
			return
		end
		lastLook = os.clock()
		-- the first day's step, else the after-day-one guide
		local fn, key
		if running then
			fn, key = target, "day" .. step
		else
			fn, key = guide()
		end
		local pts = fn and fn()
		if pts == nil or #pts == 0 then
			clearTrail()
		else
			local goal = pts[#pts]
			if
				laidKey ~= key
				or trailGoal == nil
				or (goal - (trailGoal :: Vector3)).Magnitude > 6
			then
				layTrail(pts)
			end
		end
		laidKey = key
	end)
end

return Tutorial
