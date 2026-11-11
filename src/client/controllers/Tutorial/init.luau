--!strict
-- Tutorial  (client controller)  GREYBOX (D75)
--
-- OWNS: The first-time walkthrough, told by the Boss's floating head (a small portrait at the
--   left edge with a speech bubble, clear of the middle of the screen) and shown by a trail
--   of arrows on the ground from the player's feet to where they should go:
--     1. Home: from the spawn to your pod's Baby Workshop bench.
--     2. Build your first monster baby (the bench's "Build a baby").
--     3. The storks bring it: walk up to it and press DELIVER IT!
--     4. Pick a house on the Route Board.  5. Shout at the Drop hatch.
--     6. Run to the house and deliver at the door.
--     7. "Now explore the Aviary!" and the tutorial ends.
--   Arrows aim at the nearest ProximityPrompt for each step (found by its ActionText), so they
--   follow the real places. Not saved yet: it runs on every join until the Data service lands.
--   SKIP closes it.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local StorkRig = require(ReplicatedStorage.Shared.util.StorkRig)
local StorkDrop = require(script.Parent.StorkDrop) :: any
local Workshop = require(script.Parent.Workshop) :: any

local C = Palette.Core
local player = Players.LocalPlayer

local MAX_ARROWS = 60
local GAP = 6 -- studs between arrows
local FIRST = 5 -- studs from the player to the first arrow
local HEAD = 112 -- portrait size, px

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
	-- left edge, above the ID card, clear of the middle of the screen
	local box = Instance.new("Frame")
	box.BackgroundTransparency = 1
	box.AnchorPoint = Vector2.new(0, 0.5)
	box.Position = UDim2.new(0, 16, 0.42, 0)
	box.Size = UDim2.fromOffset(HEAD + 300, HEAD + 20)
	box.Parent = gui
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		local sc = Instance.new("UIScale")
		sc.Scale = 0.72
		sc.Parent = box
	end
	local headFrame = Instance.new("Frame")
	headFrame.BackgroundTransparency = 1
	headFrame.Size = UDim2.fromOffset(HEAD, HEAD)
	headFrame.Parent = box
	bossHead(headFrame)
	-- gentle float
	local t0 = os.clock()
	RunService.RenderStepped:Connect(function()
		if gui.Enabled then
			headFrame.Position = UDim2.fromOffset(0, 6 + math.sin((os.clock() - t0) * 2) * 6)
		end
	end)
	local name = Instance.new("TextLabel")
	name.BackgroundColor3 = C.InkPlum
	name.Position = UDim2.fromOffset(HEAD * 0.15, HEAD - 6)
	name.Size = UDim2.fromOffset(HEAD * 0.7, 22)
	name.Font = Enum.Font.FredokaOne
	name.TextSize = 16
	name.Text = "THE BOSS"
	name.TextColor3 = C.Butter
	Instance.new("UICorner", name).CornerRadius = UDim.new(0, 8)
	name.Parent = headFrame
	-- speech bubble
	local bubble = Instance.new("Frame")
	bubble.BackgroundColor3 = C.CreamPaper
	bubble.Position = UDim2.fromOffset(HEAD + 12, 8)
	bubble.Size = UDim2.fromOffset(288, 0)
	bubble.AutomaticSize = Enum.AutomaticSize.Y
	Instance.new("UICorner", bubble).CornerRadius = UDim.new(0, 14)
	local bs = Instance.new("UIStroke", bubble)
	bs.Color, bs.Thickness = C.InkPlum, 3
	local pad = Instance.new("UIPadding", bubble)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 10), UDim.new(0, 34)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
	bubble.Parent = box
	bubbleText = Instance.new("TextLabel")
	bubbleText.BackgroundTransparency = 1
	bubbleText.Size = UDim2.new(1, 0, 0, 0)
	bubbleText.AutomaticSize = Enum.AutomaticSize.Y
	bubbleText.Font = Enum.Font.FredokaOne
	bubbleText.TextSize = 21
	bubbleText.TextWrapped = true
	bubbleText.TextXAlignment = Enum.TextXAlignment.Left
	bubbleText.TextColor3 = C.InkPlum
	bubbleText.Parent = bubble
	local skip = Instance.new("TextButton")
	skip.AnchorPoint = Vector2.new(1, 1)
	skip.Position = UDim2.new(1, 6, 1, 28)
	skip.Size = UDim2.fromOffset(64, 24)
	skip.BackgroundColor3 = C.MutedPlum
	skip.Font = Enum.Font.FredokaOne
	skip.TextSize = 15
	skip.Text = "SKIP"
	skip.TextColor3 = C.CreamPaper
	Instance.new("UICorner", skip).CornerRadius = UDim.new(0, 8)
	skip.Parent = bubble
	skip.Activated:Connect(function()
		Tutorial.finish()
	end)
end

local function say(text: string)
	lastLine = text
	gui.Enabled = true
	task.spawn(function()
		bubbleText.Text = ""
		for i = 1, #text do
			if bubbleText.Text ~= string.sub(text, 1, i - 1) then
				return -- a newer line took over
			end
			bubbleText.Text = string.sub(text, 1, i)
			task.wait(0.018)
		end
	end)
end

-- the arrow trail -------------------------------------------------------------------------------
-- Laid once along the whole way (D76), fixed to the ground: they never slide with the player.
-- Arrows you've walked past disappear; a soft shine runs along the rest toward the goal.
-- The trail is laid again only when the goal moves or you wander off it.

local SHINE = Color3.fromRGB(255, 244, 196)

type Arrow = { Model: Model, Bars: { BasePart }, At: Vector3 }

local function arrow(): Arrow
	local m = Instance.new("Model")
	m.Name = "GuideArrow"
	local bars = {}
	local function bar(name: string, size: Vector3, cf: CFrame, col: Color3): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Color = col
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.CastShadow = false
		p.Parent = m
		return p
	end
	-- a chevron pointing along -Z: two arms meeting at the tip, a diamond filling the joint,
	-- and a plum rim under all of it so it reads on any floor
	local tip = Vector3.new(0, 0, -1)
	for _, side in { -1, 1 } do
		local back = Vector3.new(side * math.sin(math.rad(45)), 0, math.cos(math.rad(45)))
		local mid = tip + back * 1.15
		local cf = CFrame.lookAt(mid, tip)
		bar("Rim", Vector3.new(0.95, 0.16, 2.65), cf * CFrame.new(0, -0.05, 0), C.InkPlum)
		table.insert(bars, bar("Bar", Vector3.new(0.6, 0.2, 2.3), cf, C.Butter))
	end
	local joint = CFrame.new(tip + Vector3.new(0, 0, 0.3)) * CFrame.Angles(0, math.rad(45), 0)
	bar("RimJoint", Vector3.new(0.95, 0.16, 0.95), joint * CFrame.new(0, -0.05, 0), C.InkPlum)
	table.insert(bars, bar("Joint", Vector3.new(0.6, 0.2, 0.6), joint, C.Butter))
	local root = bar("Root", Vector3.new(0.1, 0.1, 0.1), CFrame.new(), C.Butter)
	root.Transparency = 1
	m.PrimaryPart = root
	m.Parent = workspace
	return { Model = m, Bars = bars, At = Vector3.zero }
end

local trail: { Arrow } = {}
local trailGoal: Vector3? = nil

local function clearTrail()
	for _, a in trail do
		a.Model:Destroy()
	end
	trail = {}
	trailGoal = nil
end

local castParams = RaycastParams.new()
castParams.FilterType = Enum.RaycastFilterType.Exclude

local function ground(p: Vector3): Vector3
	local list: { Instance } = {}
	for _, name in { "DroppedBabies" } do
		local f = workspace:FindFirstChild(name)
		if f then
			table.insert(list, f)
		end
	end
	if player.Character then
		table.insert(list, player.Character)
	end
	for _, a in trail do
		table.insert(list, a.Model)
	end
	castParams.FilterDescendantsInstances = list
	local hit = workspace:Raycast(p + Vector3.new(0, 6, 0), Vector3.new(0, -14, 0), castParams)
	return if hit then hit.Position else p - Vector3.new(0, 3, 0)
end

local function rootPos(): Vector3?
	local root = player.Character
		and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root and root.Position
end

-- lays the arrows from the player's feet along the waypoints to the goal
local function layTrail(points: { Vector3 })
	clearTrail()
	local from = rootPos()
	if from == nil then
		return
	end
	local path = { from }
	for _, p in points do
		table.insert(path, p)
	end
	local along = FIRST
	for leg = 1, #path - 1 do
		local a, b = path[leg], path[leg + 1]
		local seg = (b - a) * Vector3.new(1, 0, 1)
		local len = seg.Magnitude
		local dir = if len > 0.01 then seg.Unit else Vector3.new(0, 0, -1)
		while along <= len and #trail < MAX_ARROWS do
			local at = a
				+ dir * along
				+ Vector3.new(0, (b.Y - a.Y) * along / math.max(len, 0.01), 0)
			local g = ground(at) + Vector3.new(0, 0.18, 0)
			local ar = arrow()
			ar.At = g
			ar.Model:PivotTo(CFrame.lookAt(g, g + dir))
			table.insert(trail, ar)
			along += GAP
		end
		along -= len
	end
	trailGoal = points[#points]
end

-- each frame: hide arrows already passed, run the shine; true if the player left the trail
local function updateTrail(): boolean
	local me = rootPos()
	if me == nil or #trail == 0 then
		return false
	end
	local nearest, nearD = 0, math.huge
	for i, a in trail do
		local d = ((a.At - me) * Vector3.new(1, 0, 1)).Magnitude
		if d < nearD then
			nearest, nearD = i, d
		end
	end
	local t = os.clock() * 6
	for i, a in trail do
		local passed = i < nearest or (i == nearest and nearD < 2.5)
		for _, bar in a.Bars do
			bar.Transparency = if passed then 1 else 0
			local w = math.max(0, math.cos((i - nearest) * 0.55 - t)) ^ 6
			bar.Color = C.Butter:Lerp(SHINE, w)
		end
		for _, rim in a.Model:GetChildren() do
			if rim.Name == "Rim" or rim.Name == "RimJoint" then
				(rim :: BasePart).Transparency = if passed then 1 else 0
			end
		end
	end
	return nearD > 20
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
	return pod and pod:FindFirstChild("Bench") :: BasePart?
end

-- out of the HQ along the pod's own bridge, then to the bench
local function homePath(): { Vector3 }?
	local bench = myBench()
	local root = player.Character
		and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local model = HqLayout.findModel()
	if bench == nil or root == nil or model == nil then
		return nil
	end
	local pod = bench.Parent :: Instance
	local board = pod:FindFirstChild("StationBoard") :: BasePart?
	local centre = model:GetPivot().Position
	local goal = bench.Position
	local entrance = if board then board.Position else goal
	local out = (entrance - centre) * Vector3.new(1, 0, 1)
	local rFlat = ((root.Position - centre) * Vector3.new(1, 0, 1)).Magnitude
	local pts = {}
	-- the pod is behind the tube: swing round it first, the short way
	local me = (root.Position - centre) * Vector3.new(1, 0, 1)
	if rFlat > 1 and me.Unit:Dot(out.Unit) < 0.2 then
		local a1 = math.atan2(me.Z, me.X)
		local a2 = math.atan2(out.Z, out.X)
		local d = (a2 - a1 + math.pi) % (2 * math.pi) - math.pi
		local mid = a1 + d / 2
		local r = math.max(rFlat, 30)
		table.insert(
			pts,
			Vector3.new(centre.X + math.cos(mid) * r, root.Position.Y, centre.Z + math.sin(mid) * r)
		)
	end
	if rFlat < out.Magnitude - 4 then
		local edge = centre + out.Unit * math.max(rFlat, 60)
		table.insert(pts, Vector3.new(edge.X, root.Position.Y, edge.Z))
	end
	table.insert(pts, Vector3.new(entrance.X, root.Position.Y, entrance.Z))
	table.insert(pts, goal)
	return pts
end

local function toPrompt(match: (ProximityPrompt) -> boolean): () -> { Vector3 }?
	return function()
		local p = nearestPrompt(match)
		return if p then { p.Position } else nil
	end
end

local function nearGoal(range: number): boolean
	local pts = target and target()
	local root = player.Character
		and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if pts == nil or root == nil then
		return false
	end
	local g = pts[#pts]
	return ((g - root.Position) * Vector3.new(1, 0, 1)).Magnitude <= range
end

-- steps -----------------------------------------------------------------------------------------

local go: (n: number) -> ()

function go(n: number)
	step = n
	clearTrail()
	target = nil
	if n == 1 then
		say("Welcome to Monster Delivery! I'm the Boss. Follow the arrows to your very own pod!")
		target = homePath
	elseif n == 2 then
		say(
			'This is your Baby Workshop! Use "Build a baby" and make your first monster baby. Match what the family asks for!'
		)
	elseif n == 3 then
		say("Great job! Here come the storks with your baby. Walk up to it and press DELIVER IT!")
		target = function()
			local at = StorkDrop.landed()
			return if at then { at } else nil
		end
	elseif n == 4 then
		say("This is the Route Board. Pick a house on one of the yellow pads!")
		target = toPrompt(function(p)
			return string.sub(p.ActionText, 1, 5) == "Pick "
		end)
	elseif n == 5 then
		say("Now stand on the red hatch and shout where you're going!")
		target = toPrompt(function(p)
			return string.sub(p.ActionText, 1, 6) == "Shout:"
		end)
	elseif n == 6 then
		say("Run to the house and deliver at the front door. Watch out for cars!")
		target = toPrompt(function(p)
			return p.ActionText == "Deliver"
		end)
	elseif n == 7 then
		say(
			"You did it, your first delivery! Now go explore the Aviary, there's lots more to find!"
		)
		task.delay(9, function()
			if step == 7 then
				Tutorial.finish()
			end
		end)
	end
end

-- A one-off line from the Boss (e.g. the first tap on the Server Delivery ticket), shown for
-- `seconds`; the tutorial's own line comes back afterwards.
function Tutorial.tip(text: string, seconds: number)
	local resume = lastLine
	tipUntil = os.clock() + seconds
	say(text)
	task.delay(seconds, function()
		if os.clock() >= tipUntil - 0.05 and running and lastLine == text then
			say(resume)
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
		if running and step <= 2 and type(r) == "table" and not r.Event then
			go(3)
		end
	end)
	ProximityPromptService.PromptTriggered:Connect(function(p)
		if not running then
			return
		end
		if step == 1 and p.ActionText == "Build a baby" then
			go(2)
		elseif step == 4 and string.sub(p.ActionText, 1, 5) == "Pick " then
			go(5)
		elseif step == 5 and string.sub(p.ActionText, 1, 6) == "Shout:" then
			go(6)
		end
	end)
	StorkDrop.onLanded(function(at)
		if running and step == 3 and at == nil then
			go(4) -- picked up: off to the Route Board
		end
	end)
	player:GetAttributeChangedSignal("Tips"):Connect(function()
		if running and step == 6 then
			go(7)
		end
	end)
end

function Tutorial.start()
	if player.Character == nil then
		player.CharacterAdded:Wait()
	end
	task.wait(3) -- let the spawn and the HQ stream in
	running = true
	go(1)
	local lastLook, laidStep = 0, -1
	RunService.Heartbeat:Connect(function()
		-- the boss steps aside while the workshop room is up
		local inRoom = Workshop.isOpen()
		gui.Enabled = (running or os.clock() < tipUntil) and not inRoom
		if not running then
			return
		end
		if inRoom then
			if #trail > 0 then
				clearTrail()
			end
			return
		end
		if step == 1 and nearGoal(9) then
			go(2)
			return
		end
		local wandered = updateTrail()
		-- finding the goal walks the workspace, so only twice a second
		if laidStep ~= step or os.clock() - lastLook > 0.5 then
			lastLook = os.clock()
			local pts = target and target()
			if pts == nil or #pts == 0 then
				clearTrail()
			else
				local goal = pts[#pts]
				if
					laidStep ~= step
					or wandered
					or trailGoal == nil
					or (goal - (trailGoal :: Vector3)).Magnitude > 6
				then
					layTrail(pts)
				end
			end
			laidStep = step
		end
	end)
end

return Tutorial
