--!strict
-- Trampoline  (client controller)  (greybox, 2026-11-22)
--
-- OWNS: bouncing on your pod's Sky Trampoline (server Trampoline builds it), and the Auto Stork's
--   bounce. Press E on the bed: you bounce on your own, small bounces. As you come down a ring
--   closes on the dot on the bed; press (Space / click / A / the BOUNCE button) as you land:
--   GOOD bounces you higher, PERFECT higher still and grows your streak; at a streak of 3 you
--   flip at the top. Land without pressing and you drop back to small bounces. Each landing you
--   hit is sent to the server (TrampolineLand), which adds the Wing Power; the small bounces add
--   a little every few seconds. GET OFF (or E again) ends it; the rest of the HUD hides meanwhile, except SHOP. Any model tagged "AutoBounce" (the Auto Stork)
--   bounces on its own here, on every client.

local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local Sounds = require(script.Parent.Parent.ui.Sounds)
local WingPower = require(ReplicatedStorage.Shared.config.WingPower)

local C = Palette.Core
local player = Players.LocalPlayer

local G = 80 -- studs/s² (snappier than Roblox's gravity)
local BASE_H = 4 -- a small bounce, studs
local MAX_H = 42
local UP = { Good = 3, Perfect = 5 } -- studs higher than the last bounce
-- how wide the press window is (2026-11-22: widened, misses felt unfair with any lag; rhythm
-- games give ~±0.1 s for a "good", a Roblox round trip adds more)
local EARLY, LATE = 0.3, 0.2 -- s before / after landing a press counts
local PERFECT = 0.11 -- s either side of the landing for a perfect
local HIP = 3 -- the root's height above the bed when standing

local Trampoline = {}

local active = false
-- the PRESS hint shows until your first good bounce, once per session
local hintSeen = false

-- while you bounce, the rest of the HUD hides except SHOP (sales); this puts it back
local function hideHud(): () -> ()
	local back: { () -> () } = {}
	local pg = player:FindFirstChildOfClass("PlayerGui")
	for _, g in (if pg then pg:GetChildren() else {}) do
		if g:IsA("ScreenGui") and g.Enabled and g.Name ~= "TrampolineGui" then
			if g.Name == "Hud" then
				for _, c in g:GetChildren() do
					if c.Name == "LeftColumn" then
						-- keep your Wing Power in view: watching it climb is the point
						for _, k in c:GetChildren() do
							if
								k:IsA("GuiObject")
								and k.Visible
								and k.Name ~= "WingPower"
								and k.Name ~= "Badge"
							then
								k.Visible = false
								table.insert(back, function()
									k.Visible = true
								end)
							end
						end
					elseif c:IsA("GuiObject") and c.Visible and c.Name ~= "RightButtons" then
						c.Visible = false
						table.insert(back, function()
							c.Visible = true
						end)
					end
				end
				local right = g:FindFirstChild("RightButtons")
				for _, b in (if right then right:GetChildren() else {}) do
					if b:IsA("GuiObject") and b.Visible and b.Name ~= "SHOP" then
						b.Visible = false
						table.insert(back, function()
							b.Visible = true
						end)
					end
				end
			else
				g.Enabled = false
				table.insert(back, function()
					g.Enabled = true
				end)
			end
		end
	end
	return function()
		for _, f in back do
			f()
		end
	end
end

local function circle(parent: Instance, colour: Color3, z: number): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.BackgroundColor3 = colour
	f.BorderSizePixel = 0
	f.ZIndex = z
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	f.Parent = parent
	return f
end

local function text(parent: Instance, colour: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Font = Enum.Font.LuckiestGuy
	t.TextScaled = true
	t.TextColor3 = colour
	t.TextStrokeColor3 = C.InkPlum
	t.TextStrokeTransparency = 0
	t.ZIndex = 5
	t.Parent = parent
	return t
end

local function button(parent: Instance, label: string, colour: Color3): TextButton
	local b = Instance.new("TextButton")
	b.BackgroundColor3 = colour
	b.Font = Enum.Font.LuckiestGuy
	b.TextScaled = true
	b.Text = label
	b.TextColor3 = C.CreamPaper
	b.TextStrokeColor3 = C.InkPlum
	b.TextStrokeTransparency = 0
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.25, 0)
	c.Parent = b
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = C.InkPlum
	s.Thickness = 3
	s.Parent = b
	b.Parent = parent
	return b
end

local function myTrampoline(root: BasePart): Folder?
	local best, bestD = nil, math.huge
	local pods = workspace:FindFirstChild("Pods")
	for _, f in (if pods then pods:GetDescendants() else {}) do
		if f.Name == "Trampoline" and f:IsA("Folder") then
			local bed = f:FindFirstChild("Bed") :: BasePart?
			local d = if bed then (bed.Position - root.Position).Magnitude else math.huge
			if d < bestD then
				best, bestD = f, d
			end
		end
	end
	return best
end

local function start()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if active or root == nil or hum == nil then
		return
	end
	local f = myTrampoline(root)
	local bed = f and f:FindFirstChild("Bed") :: BasePart?
	if bed == nil then
		return
	end
	active = true
	local top = bed.Position + Vector3.new(0, bed.Size.X / 2, 0) -- a cylinder lies along X
	-- face the pod's middle, and the camera looks at you from there, a little to the side
	local podMid = (f :: Folder).Parent
		and ((f :: Folder).Parent :: Instance):FindFirstChild("Deck") :: BasePart?
	local toMid = if podMid
		then Vector3.new(podMid.Position.X - top.X, 0, podMid.Position.Z - top.Z).Unit
		else Vector3.zAxis
	local facing = CFrame.lookAt(Vector3.zero, toMid)
	hum.PlatformStand = true
	local cam = workspace.CurrentCamera
	local camType = cam.CameraType
	cam.CameraType = Enum.CameraType.Scriptable

	local gui = Instance.new("ScreenGui")
	gui.Name = "TrampolineGui"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = player:WaitForChild("PlayerGui")
	local tv = GuiService:IsTenFootInterface()
	local k = if tv then 1.4 else 1
	-- the dot on the bed and the ring closing on it as you come down
	local mark = Instance.new("Frame")
	mark.BackgroundTransparency = 1
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Parent = gui
	local dot = circle(mark, C.Butter, 2)
	dot.Size = UDim2.fromScale(0.3, 0.3)
	local dst = Instance.new("UIStroke")
	dst.Color, dst.Thickness = C.InkPlum, 3
	dst.Parent = dot
	local ring = circle(mark, C.InkPlum, 3)
	ring.BackgroundTransparency = 1
	local rst = Instance.new("UIStroke")
	rst.Thickness = 6 * k
	rst.Parent = ring
	-- top middle: your height, big, with the streak under it; the PRESS hint under those
	-- until you've got the hang of it
	local heightT = text(gui, C.CreamPaper)
	heightT.AnchorPoint = Vector2.new(0.5, 0)
	heightT.Position = UDim2.new(0.5, 0, 0, 70)
	heightT.Size = UDim2.fromOffset(300 * k, 56 * k)
	local streakT = text(gui, C.Butter)
	streakT.AnchorPoint = Vector2.new(0.5, 0)
	streakT.Position = UDim2.new(0.5, 0, 0, 70 + 58 * k)
	streakT.Size = UDim2.fromOffset(240 * k, 34 * k)
	local hint = text(gui, C.Butter)
	hint.AnchorPoint = Vector2.new(0.5, 0)
	hint.Position = UDim2.new(0.5, 0, 0, 70 + 98 * k)
	hint.Size = UDim2.fromOffset(560 * k, 34 * k)
	hint.Visible = not hintSeen
	local function hintText()
		local t = UserInputService:GetLastInputType()
		local key = if t.Name:match("^Gamepad") or tv
			then "Ⓐ"
			elseif t == Enum.UserInputType.Touch then "BOUNCE"
			else "SPACE"
		hint.Text = "PRESS " .. key .. " AS YOU LAND!"
	end
	hintText()
	local bounceB = button(gui, "BOUNCE!", C.PostboxTeal)
	bounceB.AnchorPoint = Vector2.new(1, 1)
	bounceB.Position = UDim2.new(1, -24, 1, -24)
	bounceB.Size = UDim2.fromOffset(160 * k, 160 * k)
	bounceB.Visible = UserInputService.TouchEnabled
	local stopB =
		button(gui, if UserInputService.TouchEnabled then "GET OFF" else "GET OFF (E)", C.StampRed)
	stopB.AnchorPoint = Vector2.new(0, 1)
	stopB.Position = UDim2.new(0, 24, 1, -24)
	stopB.Size = UDim2.fromOffset(170 * k, 46 * k)
	local showHud = hideHud()
	-- the bed's own E would start it again: off while you're on it, so E gets you off
	local prompt = bed:FindFirstChildWhichIsA("ProximityPrompt", true)
	if prompt then
		prompt.Enabled = false
	end

	-- a word that pops over you and floats off
	local function shout(word: string, colour: Color3)
		local t = text(gui, colour)
		t.Position = UDim2.fromScale(0.5, 0.36)
		t.Size = UDim2.fromOffset(420 * k, 64 * k)
		t.Text = word
		local sc = Instance.new("UIScale")
		sc.Scale = 0.5
		sc.Parent = t
		TweenService:Create(sc, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		TweenService:Create(t, TweenInfo.new(0.8, Enum.EasingStyle.Quad), {
			Position = UDim2.fromScale(0.5, 0.3),
			TextTransparency = 1,
			TextStrokeTransparency = 1,
		}):Play()
		task.delay(0.85, function()
			t:Destroy()
		end)
	end

	-- the bounce: a parabola from the bed up to h and back, t0 = when it left the bed
	local h, prevH = BASE_H, BASE_H
	local t0 = os.clock()
	local streak = 0
	local pressAt = -math.huge
	local judged = true -- the last landing has been settled
	local landedAt = -math.huge
	-- every landing adds Wing Power: a "+N" pops up somewhere round you and a tick plays,
	-- higher with the streak (the number going up is the sound, not the bounce)
	local function gained(n: number)
		local char = player.Character
		local head = char and char:FindFirstChild("Head") :: BasePart?
		local v = if head
			then cam:WorldToViewportPoint(head.Position)
			else Vector3.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2, 0)
		local t = text(gui, C.Butter)
		t.Size = UDim2.fromOffset(110 * k, 46 * k)
		local x0 = v.X + math.random(-130, 130)
		local y0 = v.Y + math.random(-90, 30)
		t.Position = UDim2.fromOffset(x0, y0)
		t.Text = "+" .. n
		t.Rotation = math.random(-12, 12)
		local sc = Instance.new("UIScale")
		sc.Scale = 0.4
		sc.Parent = t
		TweenService:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		TweenService:Create(t, TweenInfo.new(0.9, Enum.EasingStyle.Quad), {
			Position = UDim2.fromOffset(x0, y0 - 70),
			TextTransparency = 1,
			TextStrokeTransparency = 1,
		}):Play()
		task.delay(0.95, function()
			t:Destroy()
		end)
		Sounds.play("Tap", 1 + math.min(streak, 10) * 0.05)
	end
	local function period(hh: number): number
		return 2 * math.sqrt(2 * hh / G)
	end
	local function boost(grade: string)
		if not hintSeen then
			hintSeen = true
			hint.Visible = false
		end
		if grade == "Perfect" then
			streak = math.min(streak + 1, WingPower.MaxStreak)
		end
		h = math.min(prevH + UP[grade], MAX_H)
		Net.fire("TrampolineLand", grade, streak)
		local n = (WingPower.Gain :: any)[grade]
			+ (if grade == "Perfect" then streak * WingPower.StreakBonus else 0)
		gained(n)
		shout(
			(if grade == "Perfect" then "PERFECT! +" else "GOOD +") .. n,
			if grade == "Perfect" then Palette.Feedback.Good else C.Butter
		)
		Sounds.play("Body", 0.9 + math.min(h / MAX_H, 1) * 0.5)
	end
	local function press()
		local now = os.clock()
		local land = t0 + period(h)
		if not judged and now - landedAt <= LATE then
			-- just after landing: this bounce is already under way, lift it
			judged = true
			boost(if now - landedAt <= PERFECT then "Perfect" else "Good")
			t0 = now
		elseif land - now <= EARLY and land - now >= 0 then
			pressAt = now -- just before landing: used as you touch down
		end -- too early: nothing, no penalty (and no sound: sounds are for gains)
	end

	local conns: { RBXScriptConnection } = {}
	local function stop()
		if not active then
			return
		end
		active = false
		ContextActionService:UnbindAction("TrampolinePress")
		ContextActionService:UnbindAction("TrampolineOff")
		showHud()
		if prompt and prompt.Parent then
			prompt.Enabled = true
		end
		for _, c in conns do
			c:Disconnect()
		end
		gui:Destroy()
		if hum.Parent then
			hum.PlatformStand = false
			root.CFrame = CFrame.new(top + Vector3.new(0, HIP, 0) + toMid * (bed.Size.Y / 2 + 2))
				* facing
			root.AssemblyLinearVelocity = Vector3.zero
		end
		cam.CameraType = camType
	end
	ContextActionService:BindActionAtPriority(
		"TrampolinePress",
		function(_, state)
			if state == Enum.UserInputState.Begin then
				press()
			end
			return Enum.ContextActionResult.Sink
		end,
		false,
		Enum.ContextActionPriority.High.Value,
		Enum.KeyCode.Space,
		Enum.KeyCode.ButtonA,
		Enum.KeyCode.ButtonR2
	)
	ContextActionService:BindActionAtPriority("TrampolineOff", function(_, state)
		if state == Enum.UserInputState.Begin then
			stop()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.E, Enum.KeyCode.ButtonB)
	table.insert(conns, bounceB.Activated:Connect(press))
	table.insert(conns, stopB.Activated:Connect(stop))
	table.insert(conns, UserInputService.LastInputTypeChanged:Connect(hintText))
	table.insert(
		conns,
		UserInputService.InputBegan:Connect(function(io, processed)
			if not processed and io.UserInputType == Enum.UserInputType.MouseButton1 then
				press()
			end
		end)
	)
	local camY = HIP + 6
	table.insert(
		conns,
		RunService.RenderStepped:Connect(function(dt)
			local now = os.clock()
			if hum.Parent == nil or root.Parent == nil or hum.Health <= 0 then
				stop()
				return
			end
			local T = period(h)
			-- touch down: start the next bounce (higher if you pressed just before)
			if now - t0 >= T then
				landedAt = t0 + T
				t0 = landedAt
				prevH = h
				if landedAt - pressAt <= EARLY then
					local early = landedAt - pressAt
					pressAt = -math.huge
					judged = true
					boost(if early <= PERFECT then "Perfect" else "Good")
				else
					judged = false
					h = math.max(BASE_H, prevH * 0.55) -- falling back unless you press now
					-- an ordinary landing still adds a little (a late press can still lift it)
					Net.fire("TrampolineLand", "Auto", 0)
					gained(WingPower.Gain.Auto)
				end
				T = period(h)
			end
			-- the landing passed with no press: the streak's gone
			if not judged and now - landedAt > LATE then
				judged = true
				if streak > 0 then
					shout("STREAK LOST", C.CreamPaper)
				end
				streak = 0
			end
			local u = (now - t0) / T
			local v0 = math.sqrt(2 * G * h)
			local tt = now - t0
			local y = math.max(0, v0 * tt - G * tt * tt / 2)
			-- a flip over the top once the streak is 3 or more
			local spin = if streak >= 3
				then CFrame.Angles(-u * math.pi * 2, 0, 0)
				else CFrame.identity
			root.CFrame = CFrame.new(top + Vector3.new(0, HIP + y, 0)) * facing * spin
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			-- the camera: from the pod's middle side, rising with you (smoothly)
			camY += (HIP + y * 0.75 + 6 - camY) * math.min(1, dt * 6)
			local side = facing.RightVector
			local camAt = top + toMid * (18 + h * 0.35) + side * 6 + Vector3.new(0, camY, 0)
			cam.CFrame = CFrame.lookAt(camAt, top + Vector3.new(0, HIP + y * 0.85, 0))
			-- the ring: shown while you come down, closing on the dot as you land
			local v, on = cam:WorldToViewportPoint(top)
			local px = 7
				* cam.ViewportSize.Y
				/ (2 * math.max(v.Z, 1) * math.tan(math.rad(cam.FieldOfView / 2)))
			mark.Position = UDim2.fromOffset(v.X, v.Y)
			mark.Size = UDim2.fromOffset(px, px)
			mark.Visible = on
			local left = (t0 + T) - now
			local fall = T / 2
			local r = math.clamp(left / fall, 0, 1)
			ring.Visible = u > 0.5 or not judged
			ring.Size = UDim2.fromScale(0.3 + 2.2 * r, 0.3 + 2.2 * r)
			rst.Color = if left <= EARLY or not judged then Palette.Feedback.Good else C.InkPlum
			streakT.Text = if streak > 0 then ("STREAK x%d"):format(streak) else ""
			heightT.Text = ("HEIGHT %d"):format(math.floor(y + 0.5))
			heightT.TextColor3 = if streak >= 3 then C.Butter else C.CreamPaper
		end)
	)
	Sounds.play("Ui")
end

-- the Auto Stork (and anything else tagged AutoBounce): steady medium bounces, each client
local bouncing: { [Model]: number } = {}
local function track(m: Instance)
	if m:IsA("Model") then
		bouncing[m] = os.clock() + math.random()
	end
end

function Trampoline.init()
	Net.on("TrampolineOpen", start)
end

function Trampoline.start()
	-- while the guide says train, your trampoline glows so you can see where to go
	local glow: Highlight? = nil
	RunService.Heartbeat:Connect(function()
		local want = player:GetAttribute("Guide") == "Train" and not active
		local pods = workspace:FindFirstChild("Pods")
		local pod = pods and pods:FindFirstChild("Pod" .. tostring(player:GetAttribute("Pod")))
		local tf = pod and pod:FindFirstChild("Trampoline", true)
		local t = tf and tf:FindFirstChild("Bed") -- (a Highlight on a Folder draws nothing)
		if want and t then
			if glow == nil or glow.Parent ~= t then
				if glow then
					glow:Destroy()
				end
				glow = Instance.new("Highlight")
				glow.FillColor, glow.OutlineColor = C.Butter, C.Butter
				glow.DepthMode = Enum.HighlightDepthMode.Occluded
				glow.Parent = t
			end
			(glow :: Highlight).FillTransparency = 0.55 + math.sin(os.clock() * 4) * 0.2
		elseif glow then
			glow:Destroy()
			glow = nil
		end
	end)
	CollectionService:GetInstanceAddedSignal("AutoBounce"):Connect(track)
	CollectionService:GetInstanceRemovedSignal("AutoBounce"):Connect(function(m)
		bouncing[m :: Model] = nil
	end)
	for _, m in CollectionService:GetTagged("AutoBounce") do
		track(m)
	end
	local SH = 9
	local ST = 2 * math.sqrt(2 * SH / G)
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for m, phase in bouncing do
			local home = m:GetAttribute("Home") :: CFrame?
			if m.Parent == nil or home == nil then
				bouncing[m] = nil
				continue
			end
			local tt = (now - phase) % ST
			local v0 = math.sqrt(2 * G * SH)
			local y = math.max(0, v0 * tt - G * tt * tt / 2)
			m:PivotTo(home * CFrame.new(0, y, 0))
		end
	end)
end

return Trampoline
