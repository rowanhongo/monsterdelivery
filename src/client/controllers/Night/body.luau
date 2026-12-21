--!strict
-- Night/body  (client)  Skullduggery
--
-- THE BODY (the user, 2026-12-06: "when lights are back have the camera show who is dead and say
-- their name is dead"). The lights come back after a kill and services/Night sends "body": every
-- camera looks straight down on the bones from above, sinking slowly toward them, with "<NAME> IS
-- DEAD" over it, the name in their bone colour. Among Us's "Dead body reported" and the werewolf
-- narrator's morning news do the same job: everyone hears who died before anyone talks.
-- WHO STOOD NEAR IS IN THE SHOT (the user, 2026-12-07: "it should show who is next to them... have
-- the camera show where everyone is standing so that it can incriminate someone. Like yes, the
-- camera focuses on them, but if someone is near it, they should be caught in it"): the bones in
-- the middle, and everyone within REACH studs of them in the frame, living and frozen where they
-- stood. (From 2026-12-06 to 12-07 every living skeleton was hidden in it instead, because the
-- first version pulled back over the room and framed the murderer in the middle: "it kind of tells
-- you who it is". Now the shot stays centred on the bones; the 3 s getaway decides who's near.)
-- After the shot your own view comes back for the rest of the stage, everyone still frozen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Areas = require(ReplicatedStorage.Shared.util.MuseumAreas)
local Config = require(ReplicatedStorage.Shared.config.Night)
local Paper = require(script.Parent.paper)
local S = require(script.Parent.state)

local Body = {}

local player = Players.LocalPlayer

-- the shot: straight down on the bones, sinking from HIGH to LOW studs above them and turning a
-- little, for SHOT seconds (the rest of the body stage is your own view). The lens is widened
-- (never under the usual 70 degrees) so a ring REACH studs round the bones is always in frame, under
-- a low ceiling too.
local HIGH, LOW = 28, 23
local REACH = 15
local TURN = math.rad(20)
local SHOT = 2.6

local function colourOf(name: any): Color3
	for _, c in Config.BoneColours do
		if c.name == name then
			return Color3.fromHex(c.hex)
		end
	end
	return S.BONE
end

local function easeOut(t: number): number
	t = math.clamp(t, 0, 1)
	return 1 - (1 - t) ^ 3
end

function Body.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "TourBody"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 11
	gui.Parent = player:WaitForChild("PlayerGui")
	-- "<NAME> IS DEAD" in ransom letters (Night/paper): the name cut from plain scraps, IS DEAD
	-- from the bloody ones, a dot of their bone colour first
	local title = Instance.new("Frame")
	title.Name = "IsDead"
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.fromScale(0.5, 0.74)
	title.AutomaticSize = Enum.AutomaticSize.X
	title.Size = UDim2.fromOffset(0, 64)
	title.BackgroundTransparency = 1
	title.Visible = false
	title.Parent = gui
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	row.Padding = UDim.new(0, 14)
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Parent = title
	local dot = Paper.make("Frame", { LayoutOrder = 1, Size = UDim2.fromOffset(34, 34) }, title)
	Paper.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, dot)
	Paper.make("UIStroke", { Color = Paper.INK, Thickness = 3 }, dot)
	local who = Paper.ransom(title, 54, { LayoutOrder = 2 })
	local dead = Paper.ransom(title, 54, { LayoutOrder = 3 })
	dead.set("IS DEAD", true)
	local pop = S.fit(title)
	local base = pop.Scale

	local stamp = 0
	local camParams = RaycastParams.new()
	camParams.FilterType = Enum.RaycastFilterType.Exclude
	camParams.RespectCanCollide = true

	local function show(data: any)
		stamp += 1
		local mine = stamp
		local seconds = tonumber(data.seconds) or Config.Stage.body
		-- the words
		who.set(string.upper(tostring(data.name or "SOMEONE")))
		dot.BackgroundColor3 = colourOf(data.colour)
		title.Visible = true
		base = pop.Scale
		pop.Scale = base * 1.5
		TweenService:Create(pop, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = base })
			:Play()
		task.delay(seconds - 0.3, function()
			if mine == stamp then
				title.Visible = false
			end
		end)
		-- the camera
		local at = data.at
		if typeof(at) ~= "Vector3" then
			task.delay(seconds, function()
				if mine == stamp then
					title.Visible = false
				end
			end)
			return
		end
		-- the top of the shot points at the room's middle (the room reads the right way up)
		local mid = Areas.centre(tostring(data.room or "")) or at
		local out = (mid - at) * Vector3.new(1, 0, 1)
		out = if out.Magnitude > 0.1 then out.Unit else Vector3.new(0, 0, 1)
		local focus = at + Vector3.new(0, 0.3, 0)
		local ignore: { Instance } = {}
		for _, p in Players:GetPlayers() do
			if p.Character then
				table.insert(ignore, p.Character)
			end
		end
		for _, name in { "NightBodies", "NightBots", "Curator" } do
			local f = workspace:FindFirstChild(name)
			if f then
				table.insert(ignore, f)
			end
		end
		camParams.FilterDescendantsInstances = ignore
		-- never above the ceiling: kept a stud under it
		local roof = workspace:Raycast(focus, Vector3.new(0, HIGH, 0), camParams)
		local top = if roof then math.max(roof.Distance - 1, 4) else HIGH
		local high, low = math.min(HIGH, top), math.min(LOW, top)
		local t0 = os.clock()
		local shot = math.min(SHOT, seconds)
		-- where your own camera was, to hand it back the same way (else it carries on from the
		-- shot, looking steeply down from 13 studs up)
		local before = workspace.CurrentCamera.CFrame
		local function rootAt(): Vector3?
			local c = Players.LocalPlayer.Character
			local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
			return r and r.Position
		end
		local startRoot = rootAt()
		local fovBefore = workspace.CurrentCamera.FieldOfView
		-- (the vertical angle that holds REACH studs either side from the lowest point)
		local fov = math.clamp(math.deg(2 * math.atan(REACH / math.max(low, 1))), fovBefore, 110)
		RunService:BindToRenderStep("TourBody", Enum.RenderPriority.Camera.Value + 2, function()
			local cam = workspace.CurrentCamera
			local t = os.clock() - t0
			if mine ~= stamp or t >= shot then
				RunService:UnbindFromRenderStep("TourBody")
				local nowRoot = rootAt()
				cam.CFrame = if startRoot and nowRoot
					then before + (nowRoot - startRoot)
					else before
				cam.CameraType = Enum.CameraType.Custom
				cam.FieldOfView = fovBefore
				return
			end
			cam.FieldOfView = fov
			cam.CameraType = Enum.CameraType.Scriptable
			local f = easeOut(t / shot)
			local up = CFrame.fromAxisAngle(Vector3.yAxis, TURN * f):VectorToWorldSpace(out)
			local from = focus + Vector3.new(0, high + (low - high) * f, 0) - up * 0.05
			cam.CFrame = CFrame.lookAt(from, focus, up)
		end)
		task.delay(seconds, function()
			if mine == stamp then
				title.Visible = false
			end
		end)
	end

	S.changed:Connect(function(what: string, kind: any, data: any)
		if what == "event" and kind == "body" and type(data) == "table" and S.role ~= nil then
			show(data)
		elseif what == "reset" then
			stamp += 1
			title.Visible = false
		end
	end)
end

return Body
