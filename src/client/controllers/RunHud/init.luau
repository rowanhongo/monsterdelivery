--!strict
-- RunHud  (client controller)  GREYBOX (D28)
--
-- OWNS: Everything the runner sees during a delivery: the island traffic (every car is
--   driven here from its attributes and the shared server clock, so all clients agree), the
--   car-hit check (tells the server RouteHit; the server makes you dizzy and resets you to
--   the last safe lane), and the run timer against T.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)

local RunHud = {}

local cars: { BasePart } = {}
local running = false
local startedAt = 0
local target = 0
local lastHit = 0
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

local function checkHit()
	local root = Players.LocalPlayer.Character
		and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root == nil or root.Anchored or os.clock() - lastHit < 2.5 then
		return
	end
	local p = root.Position
	for _, car in cars do
		if car.Name ~= "Car" then
			continue
		end
		local d = car.CFrame:PointToObjectSpace(p)
		if
			math.abs(d.X) < car.Size.X / 2 + 1
			and math.abs(d.Z) < car.Size.Z / 2 + 1
			and math.abs(d.Y) < 4
		then
			lastHit = os.clock()
			Net.fire("RouteHit")
			return
		end
	end
	for _, bar in sweepers do
		local d = bar.CFrame:PointToObjectSpace(p)
		if
			math.abs(d.X) < bar.Size.X / 2 + 0.5
			and math.abs(d.Z) < 1.6
			and d.Y < 2.4
			and d.Y > -1
		then
			lastHit = os.clock()
			Net.fire("RouteHit")
			return
		end
	end
end

function RunHud.init()
	Net.on("RunStarted", function(T, house)
		running, startedAt, target = true, os.clock(), tonumber(T) or 0
		showOnly(if type(house) == "number" then house else nil)
		if timer then
			timer.Parent.Visible = true
		end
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
	-- streaming brings island parts in and out, so the car list is refreshed every second
	task.spawn(function()
		while true do
			collectCars()
			task.wait(1)
		end
	end)
	RunService.RenderStepped:Connect(function()
		drive()
		if running then
			checkHit()
			t.Text = ("%.1f s  (S under %.0f)"):format(os.clock() - startedAt, target * 1.1)
		end
	end)
end

return RunHud
