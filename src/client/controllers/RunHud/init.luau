--!strict
-- RunHud  (client controller)  GREYBOX (D28)
--
-- OWNS: Everything the runner sees during a delivery: the island traffic (every car is
--   driven here from its attributes and the shared server clock, so all clients agree), the
--   run timer against T, the tutorial's lesson words, CLOSE! +10 on a near miss (not in the tutorial)
--   and -5s under the clock on a bump. (Deliveries are now runs on a course: client/runner.)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local Device = require(ReplicatedStorage.Shared.util.Device)
local TweenService = game:GetService("TweenService")
local Runner = require(script.Parent.Parent.runner.Runner) :: any
local Sfx = require(script.Parent.Parent.runner.Sfx) :: any

-- the tutorial run's obstacles carry a Lesson attribute: the next one ahead shows its key
local LESSON_TEXT = {
	-- short: you read it while running
	Left = { keys = "PRESS ← !", touch = "SWIPE LEFT!" },
	Right = { keys = "PRESS → !", touch = "SWIPE RIGHT!" },
	Jump = { keys = "JUMP! (SPACE)", touch = "SWIPE UP!" },
	Slide = { keys = "PRESS ↓", touch = "SWIPE DOWN" },
	Box = { keys = "GRAB THE SPECIAL BOX!", touch = "GRAB THE SPECIAL BOX!" },
}
-- studs ahead the prompt shows (from, until): steering needs early warning; jump and slide
-- show late so pressing at once clears it (they came too early or late, 2026-11-21)
local LESSON_WINDOW =
	{ Left = { 60, 6 }, Right = { 60, 6 }, Jump = { 30, 3 }, Slide = { 32, 3 }, Box = { 60, 0 } }

local RunHud = {}

local cars: { BasePart } = {}
local running = false
local startedAt = 0
local target = 0
local timer: TextLabel? = nil

local sweepers: { BasePart } = {}

local function collectCars()
	table.clear(cars)
	table.clear(sweepers)
	for _, isl in workspace:GetChildren() do
		if isl.Name:sub(1, 7) == "Island_" then
			for _, d in isl:GetDescendants() do
				if d:IsA("BasePart") and d.Parent and d.Parent.Name == "Cars" then
					if d.Name == "Car" or d.Name == "Log" then
						table.insert(cars, d)
					elseif d.Name == "Sweeper" then
						table.insert(sweepers, d)
					end
				end
			end
		end
	end
end

-- During a run only your own route exists for you: the others vanish (look and collision).
local hidden: { [BasePart]: boolean } = {}
local logWas: { [BasePart]: Vector3 } = {}
local lastLaunch = 0
local function showOnly(house: number?)
	for p in hidden do
		p.LocalTransparencyModifier = 0
		p.CanCollide = p:GetAttribute("WasCollide") == true
	end
	table.clear(hidden)
	if house == nil then
		return
	end
	for _, isl in workspace:GetChildren() do
		if isl.Name:sub(1, 7) == "Island_" then
			for _, rf in isl:GetChildren() do
				if rf.Name:sub(1, 6) == "Route_" and rf.Name ~= "Route_" .. house then
					for _, d in rf:GetDescendants() do
						if d:IsA("BasePart") then
							d:SetAttribute("WasCollide", d.CanCollide)
							d.LocalTransparencyModifier = 1
							d.CanCollide = false
							hidden[d] = true
						end
					end
				end
			end
		end
	end
end

local function drive()
	local now = workspace:GetServerTimeNow()
	for _, car in cars do
		local span = car:GetAttribute("Span") :: number
		local speed = car:GetAttribute("Speed") :: number
		local dir = car:GetAttribute("Dir") :: number
		local phase = car:GetAttribute("Phase") :: number
		local cx = car:GetAttribute("CentreX") :: number
		local t = ((now * speed / span) + phase) % 1
		local x = cx + dir * (t - 0.5) * span
		local p = car.Position
		car.CFrame = CFrame.lookAt(Vector3.new(x, p.Y, p.Z), Vector3.new(x + dir, p.Y, p.Z))
	end
	-- a log you stand on carries you with it
	local root = Players.LocalPlayer.Character
		and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root and not root.Anchored then
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { Players.LocalPlayer.Character :: Model }
		local hit = workspace:Raycast(root.Position, Vector3.new(0, -4, 0), params)
		local under = hit and hit.Instance
		if under and under.Name == "Log" then
			local before = logWas[under]
			if before then
				root.CFrame += under.Position - before
			end
		elseif under and under:GetAttribute("Launch") and os.clock() - lastLaunch > 0.6 then
			lastLaunch = os.clock()
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(
				v.X,
				under:GetAttribute("Launch") :: number,
				v.Z
			) + root.CFrame.LookVector * 14
		end
	end
	for _, car in cars do
		if car.Name == "Log" then
			logWas[car] = car.Position
		end
	end
	for _, bar in sweepers do
		local a = now * (bar:GetAttribute("Speed") :: number) * (bar:GetAttribute("Dir") :: number)
		bar.CFrame = CFrame.new(bar.Position) * CFrame.Angles(0, a % (math.pi * 2), 0)
	end
end

function RunHud.init()
	Net.on("RunStarted", function(T, house)
		running, startedAt, target = true, os.clock(), tonumber(T) or 0
		showOnly(if type(house) == "number" then house else nil)
		-- (the clock is in the top bar now: TopBar's DELIVERY TIME)
	end)
	Net.on("RunFinished", function()
		running = false
		showOnly(nil)
		if timer then
			timer.Parent.Visible = false
		end
	end)
end

function RunHud.start()
	local sg = Instance.new("ScreenGui")
	sg.Name = "RunHud"
	sg.IgnoreGuiInset = true
	sg.ResetOnSpawn = false
	local pill = Instance.new("Frame")
	pill.AnchorPoint = Vector2.new(0.5, 0)
	pill.Position = UDim2.new(0.5, 0, 0, 130)
	pill.Size = UDim2.fromOffset(220, 44)
	pill.BackgroundColor3 = Palette.Core.CreamPaper
	pill.Visible = false
	Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)
	local stroke = Instance.new("UIStroke", pill)
	stroke.Color, stroke.Thickness = Palette.Core.InkPlum, 3
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextSize = 24
	t.TextColor3 = Palette.Core.InkPlum
	t.Parent = pill
	pill.Parent = sg
	sg.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	timer = t
	-- a word that pops up and floats away: CLOSE! +10, -2s
	local function float(text: string, colour: Color3, at: UDim2, size: number, sparkle: boolean)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = at
		l.Size = UDim2.fromOffset(420, size)
		l.Font = Enum.Font.LuckiestGuy
		l.TextScaled = true
		l.Text = text
		l.TextColor3 = colour
		l.TextStrokeColor3 = Palette.Core.InkPlum
		l.TextStrokeTransparency = 0
		l.Parent = sg
		local sc = Instance.new("UIScale")
		sc.Scale = 0.3
		sc.Parent = l
		TweenService:Create(
			sc,
			TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = 1 }
		):Play()
		if sparkle then -- a ring of little stars bursting out
			for k = 1, 10 do
				local st = Instance.new("TextLabel")
				st.BackgroundTransparency = 1
				st.AnchorPoint = Vector2.new(0.5, 0.5)
				st.Position = at
				st.Size = UDim2.fromOffset(26, 26)
				st.Font = Enum.Font.LuckiestGuy
				st.TextScaled = true
				st.Text = "✦"
				st.TextColor3 = if k % 2 == 0 then Palette.Core.Butter else Palette.Core.CreamPaper
				st.Parent = sg
				local a = k / 10 * math.pi * 2
				TweenService:Create(st, TweenInfo.new(0.5, Enum.EasingStyle.Quad), {
					Position = at + UDim2.fromOffset(math.cos(a) * 150, math.sin(a) * 70),
					TextTransparency = 1,
				}):Play()
				task.delay(0.55, function()
					st:Destroy()
				end)
			end
		end
		task.delay(0.6, function()
			TweenService:Create(l, TweenInfo.new(0.35), {
				Position = at - UDim2.fromOffset(0, 40),
				TextTransparency = 1,
				TextStrokeTransparency = 1,
			}):Play()
			task.wait(0.4)
			l:Destroy()
		end)
	end
	Runner.onNearMiss.Event:Connect(function(gems)
		Sfx.play("Near")
		if Players.LocalPlayer:GetAttribute("RunTutorial") then
			return -- the first race's lessons have the screen to themselves (2026-11-22)
		end
		Sfx.play("Box")
		float(("CLOSE! +%d"):format(gems), Palette.Core.Butter, UDim2.fromScale(0.5, 0.4), 44, true)
	end)
	Runner.onBump.Event:Connect(function(secs)
		-- under the clock in the top bar: the baby wakes sooner
		float(("-%ds"):format(secs), Palette.Core.StampRed, UDim2.new(0.5, 0, 0, 128), 34, false)
	end)
	-- the lesson banner (tutorial run only): big, middle-top, the key to press
	local lesson = Instance.new("TextLabel")
	lesson.AnchorPoint = Vector2.new(0.5, 0)
	lesson.Position = UDim2.fromScale(0.5, 0.2)
	lesson.Size = UDim2.fromScale(0.8, 0.08)
	lesson.BackgroundTransparency = 1
	lesson.Font = Enum.Font.LuckiestGuy
	lesson.TextScaled = true
	lesson.TextColor3 = Palette.Core.Butter
	lesson.TextStrokeColor3 = Palette.Core.InkPlum
	lesson.TextStrokeTransparency = 0
	lesson.Visible = false
	lesson.Parent = sg
	local lessonParts: { BasePart } = {}
	task.spawn(function()
		while true do
			table.clear(lessonParts)
			local path = if running then workspace:FindFirstChild("Path") else nil
			if path then
				for _, d in path:GetDescendants() do
					if d:IsA("BasePart") and d:GetAttribute("Lesson") then
						table.insert(lessonParts, d)
					end
				end
			end
			task.wait(0.5)
		end
	end)
	-- streaming brings island parts in and out, so the car list is refreshed every second
	task.spawn(function()
		while true do
			collectCars()
			task.wait(1)
		end
	end)
	RunService.RenderStepped:Connect(function()
		drive()
		local char = Players.LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local show: string? = nil
		if running and root then
			local best = math.huge
			local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
			look = if look.Magnitude > 0.01 then look.Unit else Vector3.zAxis
			for _, p in lessonParts do
				local rel = (p.Position - root.Position) * Vector3.new(1, 0, 1)
				local ahead = rel:Dot(look)
				local kind = p:GetAttribute("Lesson") :: string
				local w = LESSON_WINDOW[kind] or { 60, 0 }
				-- straight ahead on your street only: never while you're still turning a corner
				local sideways = (rel - look * ahead).Magnitude
				if
					p.Parent
					and ahead < w[1]
					and ahead > w[2]
					and sideways < 22
					and ahead < best
				then
					best, show = ahead, kind
				end
			end
		end
		local words = show and LESSON_TEXT[show]
		lesson.Visible = words ~= nil
		if words then
			lesson.Text = if Device.prefersTouch() then words.touch else words.keys
		end
		if running then
			t.Text = ("%.1f s  (S under %.0f)"):format(os.clock() - startedAt, target * 1.1)
		end
	end)
end

return RunHud
