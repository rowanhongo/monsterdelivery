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

local function collectCars()
	table.clear(cars)
	for _, isl in workspace:GetChildren() do
		local folder = isl.Name:sub(1, 7) == "Island_" and isl:FindFirstChild("Cars")
		if folder then
			for _, c in folder:GetChildren() do
				if c:IsA("BasePart") and c.Name == "Car" then
					table.insert(cars, c)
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
end

local function checkHit()
	local root = Players.LocalPlayer.Character
		and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root == nil or root.Anchored or os.clock() - lastHit < 2.5 then
		return
	end
	local p = root.Position
	for _, car in cars do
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
end

function RunHud.init()
	Net.on("RunStarted", function(T)
		running, startedAt, target = true, os.clock(), tonumber(T) or 0
		if timer then
			timer.Parent.Visible = true
		end
	end)
	Net.on("RunFinished", function()
		running = false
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
