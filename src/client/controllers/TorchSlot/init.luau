--!strict
-- TorchSlot  (client controller)  Skullduggery
--
-- OWNS: the camera's slot (bottom left on a computer, bottom centre on a phone), in place of Roblox's own hotbar
--   (the user, 2026-11-24: "render the flashlight, maybe its shape, then a bar below it so it
--   drops... where the current flashlight selector thing is, just to make it cooler"). The
--   slot shows the torch itself, drawn in 3D (no battery any more: the simpler flow, 2026-12-05).
--   It lights gold while the
--   torch is out. 1 (or L1, or a tap on the slot) takes the torch out and puts it away.
--   Above the slot the word ON (gold) or OFF says whether the light is shining (the user,
--   2026-11-24: "I need to know when the torch is on and off"): ON only while it is out and
--   switched on (the tool's "On" attribute, kept by services/Torch); it pops when it changes.
--   Roblox's hotbar is hidden, so the torch is never shown twice.
-- INSTANT ON (the user, 2026-11-26, at ~250 ms ping: "sometimes it's coming on, sometimes it's
--   not"): the server switches the light (services/Torch), which used to show a round trip after
--   the key. Now this screen lights its own torch the moment it comes out and shows ON; the
--   server's word arrives after and agrees, or, if it
--   refuses, puts it right. While the killer is invisible the server turns their light
--   off for everyone else; their own screen keeps it lit.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local UiFont = require(ReplicatedStorage.Shared.util.UiFont)
local Device = require(ReplicatedStorage.Shared.util.Device)
local Input = require(script.Parent.Input) :: any

-- Skullduggery's UI palette (docs/skeleton/draft-v2.md decisions block)
local INK_NIGHT = Color3.fromHex("#1E1A33")
local BONE_IVORY = Color3.fromHex("#F4EBD9")
local MUSEUM_GOLD = Color3.fromHex("#FFC94A")

local TORCH = "Camera" -- the tool's name (services/Torch: the camera, in place of the flashlight)
local EDGE = 14 -- px above the bottom of the screen

local TorchSlot = {}

local player = Players.LocalPlayer

local function torchTool(): Tool?
	local character = player.Character
	local held = character and character:FindFirstChild(TORCH)
	if held and held:IsA("Tool") then
		return held
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	local stored = backpack and backpack:FindFirstChild(TORCH)
	return if stored and stored:IsA("Tool") then stored else nil
end

-- this screen's own copy of the light, on or off (each light shines as the server's would: its
-- "Lit" attribute, services/Torch)
local function lightLocally(tool: Tool, on: boolean)
	for _, d in tool:GetDescendants() do
		if d:IsA("Light") and d.Name ~= "ViewFill" then -- the fill stays on (readable)
			d.Enabled = on and d:GetAttribute("Lit") ~= false
		elseif d:IsA("Beam") and d.Name == "Shaft" then
			d.Enabled = on
		end
	end
end

-- the guess made at the key press, until the server's word arrives (or 2 s pass)
local guess: { tool: Tool, on: boolean, untilAt: number }? = nil
local refreshSlot: () -> () = function() end

local function toggleTorch()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local tool = torchTool()
	if humanoid == nil or tool == nil then
		return
	end
	if tool.Parent == character then
		-- the monster's scream keeps it out a few seconds (services/Torch, Torch.forceOut)
		local forcedUntil = player:GetAttribute("ForcedOutUntil")
		if type(forcedUntil) == "number" and forcedUntil > workspace:GetServerTimeNow() then
			return
		end
		humanoid:UnequipTools()
		guess = { tool = tool, on = false, untilAt = os.clock() + 2 }
	else
		humanoid:EquipTool(tool)
		local on = true
		guess = { tool = tool, on = on, untilAt = os.clock() + 2 }
		lightLocally(tool, on)
	end
	refreshSlot()
end

-- Roblox's hotbar off; StarterGui refuses until its CoreScripts are ready, so try a few times
local function hideHotbar()
	for _ = 1, 20 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		end)
		if ok then
			return
		end
		task.wait(0.5)
	end
end

-- the camera drawn in the slot: its body, lens and glass, seen from the front and a little to
-- the side so the lens reads
local SHOWN = { Handle = true, Lens = true, Glass = true }
local function drawTorch(view: ViewportFrame, tool: Tool)
	view:ClearAllChildren()
	local model = Instance.new("Model")
	for _, d in tool:GetDescendants() do
		if d:IsA("BasePart") and SHOWN[d.Name] then
			local c = d:Clone()
			for _, x in c:GetChildren() do
				if not (x:IsA("SpecialMesh") or x:IsA("SurfaceAppearance") or x:IsA("Decal")) then
					x:Destroy()
				end
			end
			c.Anchored = true
			c.Parent = model
		end
	end
	if #model:GetChildren() == 0 then
		return
	end
	local handle = tool:FindFirstChild("Handle")
	local base = if handle and handle:IsA("BasePart") then handle.CFrame else model:GetBoundingBox()
	model.WorldPivot = base
	model.Parent = view
	-- the lens (the body's -Z) toward the viewer, turned 30 degrees and tipped back a little
	model:PivotTo(CFrame.Angles(math.rad(-10), math.rad(180 + 30), 0))
	local cf, size = model:GetBoundingBox()
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	-- filling most of the slot (the user, 2026-11-26: the camera was "not visible enough... a bit
	-- small"; it had half the slot, with room to spare for the old torch's diagonal)
	local reach = math.max(size.X, size.Y) / 2 / math.tan(math.rad(15)) * 1.2
	cam.CFrame = CFrame.lookAt(cf.Position + Vector3.new(0, 0, reach + size.Z), cf.Position)
	cam.Parent = view
	view.CurrentCamera = cam
end

-- THE CAMERA, READABLE IN THE DARK on your own screen (the user, 2026-11-26: grey and then blue
-- looked wrong beside the black lens; "maybe just turn it black, but outline it in a way that I
-- can see the details of it"). It keeps its own black texture; a pale outline draws its shape and
-- a small soft light at your hands shows its buttons and grip. Others see it as it is.
local function readable(tool: Tool)
	if tool.Name ~= "Camera" or tool:FindFirstChild("ViewOutline") then
		return
	end
	local body = tool:FindFirstChild("Handle")
	if not (body and body:IsA("BasePart")) then
		return
	end
	local outline = Instance.new("Highlight")
	outline.Name = "ViewOutline"
	outline.FillTransparency = 1
	outline.OutlineColor = BONE_IVORY
	outline.OutlineTransparency = 0.35
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Adornee = tool
	outline.Parent = tool
	-- the light sits a stud out behind the camera, toward your eye: inside the body it lit nothing
	-- you could see
	local at = Instance.new("Attachment")
	at.Name = "ViewFillAt"
	at.Position = Vector3.new(0, body.Size.Y * 0.6, body.Size.Z / 2 + 1)
	at.Parent = body
	local fill = Instance.new("PointLight")
	fill.Name = "ViewFill"
	fill.Brightness = 1.5
	fill.Range = 3
	fill.Shadows = false
	fill.Color = Color3.fromRGB(230, 225, 240)
	fill.Parent = at
end

function TorchSlot.init() end

function TorchSlot.start()
	task.spawn(hideHotbar)
	local touch = Device.prefersTouch()
	local size = if touch then 68 else 60 -- px

	local gui = Instance.new("ScreenGui")
	gui.Name = "TorchSlot"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5

	local holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.BackgroundTransparency = 1
	-- BOTTOM LEFT on a computer (the user, 2026-11-29: "we can move [it]... where the word innocent
	-- is"): in the middle it sat over the camera held in your hands. On a phone the bottom left is
	-- the stick's, so it stays in the middle there.
	holder.AnchorPoint = if touch then Vector2.new(0.5, 1) else Vector2.new(0, 1)
	holder.Position = if touch then UDim2.new(0.5, 0, 1, -EDGE) else UDim2.new(0, 24, 1, -EDGE)
	holder.Size = UDim2.fromOffset(size, size + 12)
	holder.Visible = false
	holder.Parent = gui

	local slot = Instance.new("TextButton")
	slot.Name = "Slot"
	slot.Text = ""
	slot.AutoButtonColor = false
	slot.Size = UDim2.fromOffset(size, size)
	slot.BackgroundColor3 = INK_NIGHT
	slot.BackgroundTransparency = 0.2
	local sc = Instance.new("UICorner")
	sc.CornerRadius = UDim.new(0, 10)
	sc.Parent = slot
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = 2
	stroke.Color = BONE_IVORY
	stroke.Transparency = 0.6
	stroke.Parent = slot
	slot.Parent = holder

	local view = Instance.new("ViewportFrame")
	view.Name = "Torch"
	view.BackgroundTransparency = 1
	view.Size = UDim2.fromScale(1, 1)
	view.Ambient = Color3.fromRGB(215, 210, 225) -- the camera's body is near black: lit up to read
	view.LightColor = Color3.fromRGB(255, 244, 225)
	view.LightDirection = Vector3.new(-0.4, -0.6, -1)
	view.Parent = slot

	-- which key: as Roblox's hotbar had it (not on phones, where you tap)
	if not touch then
		local key = Instance.new("TextLabel")
		key.Name = "Key"
		key.BackgroundTransparency = 1
		key.Position = UDim2.fromOffset(5, 3)
		key.Size = UDim2.fromOffset(12, 12)
		key.FontFace = UiFont.BOLD
		key.Text = "1"
		key.TextSize = 11
		key.TextColor3 = BONE_IVORY
		key.TextTransparency = 0.3
		key.TextXAlignment = Enum.TextXAlignment.Left
		key.Parent = slot
	end

	-- ON / OFF above the slot
	local state = Instance.new("TextLabel")
	state.Name = "State"
	state.BackgroundTransparency = 1
	state.AnchorPoint = Vector2.new(0.5, 1)
	state.Position = UDim2.new(0.5, 0, 0, -3)
	state.Size = UDim2.fromOffset(size, 18)
	state.FontFace = UiFont.TITLE
	state.TextSize = 16
	state.TextStrokeColor3 = INK_NIGHT
	state.TextStrokeTransparency = 0.2
	state.Text = ""
	local grow = Instance.new("UIScale")
	grow.Parent = state
	state.Parent = holder

	gui.Parent = player:WaitForChild("PlayerGui")

	-- held or not, and the drawing, kept up as the torch moves between backpack and hand
	local drawnFor: Tool? = nil
	local watched: Tool? = nil
	local shown: boolean? = nil
	local function refresh()
		local tool = torchTool()
		holder.Visible = tool ~= nil
		if tool == nil then
			return
		end
		if drawnFor ~= tool then
			drawnFor = tool
			drawTorch(view, tool)
			readable(tool)
		end
		if watched ~= tool then
			watched = tool
			tool:GetAttributeChangedSignal("On"):Connect(refresh)
			-- the lens and glass can arrive after the tool does (the user, 2026-11-26: the slot
			-- sometimes showed the body without its lens): drawn again when they come
			tool.DescendantAdded:Connect(function(d)
				if SHOWN[d.Name] and drawnFor == tool then
					drawTorch(view, tool)
				end
			end)
		end
		local held = tool.Parent == player.Character
		stroke.Color = if held then MUSEUM_GOLD else BONE_IVORY
		stroke.Transparency = if held then 0 else 0.6
		local said = tool:GetAttribute("On") == true
		local g = guess
		if g and (g.tool ~= tool or os.clock() > g.untilAt or g.on == said) then
			guess = nil -- the server has caught up (or never will)
			g = nil
		end
		local lit = held and (if g then g.on else said)
		state.Text = if lit then "ON" else "OFF"
		state.TextColor3 = if lit then MUSEUM_GOLD else BONE_IVORY
		state.TextTransparency = if lit then 0 else 0.25
		if shown ~= nil and shown ~= lit then
			grow.Scale = 1.5
			TweenService:Create(grow, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
		shown = lit
	end
	local function watchContainer(container: Instance)
		container.ChildAdded:Connect(refresh)
		container.ChildRemoved:Connect(refresh)
	end
	local function spawned(character: Model)
		watchContainer(character)
		local backpack = player:WaitForChild("Backpack", 10)
		if backpack then
			watchContainer(backpack)
		end
		refresh()
	end
	player.CharacterAdded:Connect(spawned)
	if player.Character then
		task.spawn(spawned, player.Character)
	end
	refreshSlot = refresh

	-- keep this screen's light as ON says: lit while out and on (also when the server has hidden
	-- it from everyone else), and the guess given up after 2 s if the server never agreed
	local last = 0
	RunService.Heartbeat:Connect(function()
		if os.clock() - last < 0.2 then
			return
		end
		last = os.clock()
		local tool = torchTool()
		if tool == nil or tool.Parent ~= player.Character then
			return
		end
		local g = guess
		local on = if g and g.tool == tool and os.clock() <= g.untilAt then g.on else tool:GetAttribute("On") == true
		if on then
			lightLocally(tool, true)
		end
		if g and os.clock() > g.untilAt then
			refresh()
		end
	end)

	slot.Activated:Connect(toggleTorch)
	Input.onPressed("Torch", toggleTorch)
end

return TorchSlot
