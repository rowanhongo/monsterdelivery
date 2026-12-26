--!strict
-- Night/eyes  (client)  Skullduggery
--
-- THE MURDERER'S EYES IN THE DARK (the user, 2026-12-26: "only the eyes of the killer glow in the dark...
-- so you have to watch for the killer's eyes"): two red eyes, seen by the guests only, only from in front,
-- never through a wall, and shut a moment before the lights come on (or whoever followed them would know
-- whose they are). DRAWN ON THE SCREEN, not in the world: the dark is a tint over the whole picture, and it
-- blacks out anything glowing in it. Hit by a bullet they roll, yellow, while the stun lasts.
-- Not for ghosts: they mustn't be told who it is.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.config.Night)
local S = require(script.Parent.state)

local Eyes = {}

local player = Players.LocalPlayer
local E = Config.Eyes
local RED, HOT = Color3.fromHex("#FF2A2A"), Color3.fromHex("#FFD0A0")
local DIZZY = Color3.fromHex("#FFD23F")

-- whose eyes are on this screen now (the aim helps toward them: Night/fight)
local shown: Model? = nil
function Eyes.seen(): Model?
	return shown
end

-- the tutorial's own (controllers/Practice): this model's, whatever the round's doing
local practising: Model? = nil
function Eyes.practice(model: Model?)
	practising = model
end

-- the murderer, in the dark: the one with a knife out (every guest has a revolver in hand)
local function theirs(): Model?
	for _, p in Players:GetPlayers() do
		local c = p.Character
		if
			p ~= player
			and c
			and c:GetAttribute("Holding") == "Knife"
			and p:GetAttribute("InRound") == true
		then
			return c
		end
	end
	local bots = workspace:FindFirstChild("NightBots")
	for _, b in (bots and bots:GetChildren() or {}) :: { Instance } do
		if b:IsA("Model") and b:GetAttribute("Holding") == "Knife" then
			return b
		end
	end
	return nil
end

local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Exclude
rays.RespectCanCollide = true

function Eyes.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "KillerEyes"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	-- (the camera's own frame, inside a phone's notch: at the very edge of the glass the eyes were
	-- drawn a notch to the left of the head)
	gui.DisplayOrder = 2
	gui.Parent = player:WaitForChild("PlayerGui")
	local pairs2 = {}
	for i = 1, 2 do
		local function ball(name: string, z: number, colour: Color3, see: number): Frame
			local f = Instance.new("Frame")
			f.Name = name
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.BackgroundColor3 = colour
			f.BackgroundTransparency = see
			f.BorderSizePixel = 0
			f.ZIndex = z
			f.Visible = false
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(1, 0)
			c.Parent = f
			f.Parent = gui
			return f
		end
		pairs2[i] = {
			wide = ball("Haze", 1, RED, 0.9),
			halo = ball("Halo", 2, RED, 0.7),
			eye = ball("Eye", 3, RED, 0),
			hot = ball("Heart", 4, HOT, 0),
		}
	end
	local level = 0
	local function hide()
		shown = nil
		level = 0
		for _, e in pairs2 do
			for _, f in e do
				f.Visible = false
			end
		end
	end
	RunService.RenderStepped:Connect(function(dt)
		local m = practising
		if m == nil then
			local ends = workspace:GetAttribute("NightStageEndsAt")
			if
				S.role == "Innocent"
				and not S.out
				and workspace:GetAttribute("Blackout") == true
				and workspace:GetAttribute("NightStage") == "blackout"
				and type(ends) == "number"
				and ends - workspace:GetServerTimeNow() > E.shut
			then
				m = theirs()
			end
		end
		local head = m and m:FindFirstChild("Head") :: BasePart?
		local glow = m and m:FindFirstChild("EyeGlow") :: BasePart?
		if m == nil or head == nil or glow == nil then
			if shown or level > 0 then
				hide()
			end
			return
		end
		local cam = workspace.CurrentCamera
		local at = glow.Position
		local to = cam.CFrame.Position - at
		local far = to.Magnitude
		local front = head.CFrame.LookVector:Dot(to.Unit)
		local see = far < E.range and front > E.cone
		if see then
			local skip: { Instance } = { m :: Instance }
			for _, p in Players:GetPlayers() do
				if p.Character then
					table.insert(skip, p.Character)
				end
			end
			local bots = workspace:FindFirstChild("NightBots")
			if bots then
				table.insert(skip, bots)
			end
			rays.FilterDescendantsInstances = skip
			see = workspace:Raycast(at, to * 0.98, rays) == nil
		end
		level = math.clamp(level + dt * (if see then 9 else -9), 0, 1)
		if level <= 0 then
			hide()
			return
		end
		shown = if see then m else nil
		local stunnedTill = m:GetAttribute("Stunned")
		local dizzy = type(stunnedTill) == "number" and stunnedTill > workspace:GetServerTimeNow()
		local half = (glow.Size.X - glow.Size.Y) / 2
		local tall = cam.ViewportSize.Y
		local focal = tall / 2 / math.tan(math.rad(cam.FieldOfView / 2))
		-- (never too small to see across a hall, nor a pair of headlamps up close)
		local size = math.clamp(focal * 0.36 / math.max(far, 1), tall * 0.016, tall * 0.07)
		local spin = os.clock() * 13
		for i, e in pairs2 do
			local side = if i == 1 then -1 else 1
			local v, on =
				cam:WorldToViewportPoint((glow.CFrame * CFrame.new(side * half, 0, 0)).Position)
			local mid, onMid = cam:WorldToViewportPoint(at)
			-- (kept a pair however far off: their gap at least one and a half eyes)
			local gap = math.max(math.abs(v.X - mid.X), size * 0.85)
				* (if v.X < mid.X then -1 else 1)
			local x, y = mid.X + gap, v.Y
			if dizzy then
				x += math.cos(spin * side) * size * 0.45
				y += math.sin(spin * side) * size * 0.45
			end
			local vis = on and onMid and v.Z > 0
			for name, f in e do
				f.Visible = vis
				f.Position = UDim2.fromOffset(x, y)
				local k = if name == "wide"
					then 4.6
					elseif name == "halo" then 2.2
					elseif name == "eye" then 1
					else 0.42
				-- (narrowed, not round: they're hunting)
				local squash = if name == "eye" and not dizzy then 0.72 else 1
				f.Size = UDim2.fromOffset(size * k, size * k * squash)
				if name ~= "hot" then
					f.BackgroundColor3 = if dizzy then DIZZY else RED
				end
				local clear = if name == "wide" then 0.84 elseif name == "halo" then 0.62 else 0
				f.BackgroundTransparency = 1 - (1 - clear) * level
			end
		end
	end)
end

return Eyes
