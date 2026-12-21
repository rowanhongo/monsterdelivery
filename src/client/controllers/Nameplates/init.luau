--!strict
-- Nameplates  (client controller)  Skullduggery
--
-- OWNS: everyone's name floating over their skull (the user, 2026-11-26: "how am I supposed to
--   know who killed who, right? Without names... floating above in like a nice way").
--   * Every other player and test bot: their name in the title font, bone on an ink edge, just
--     over the head. It shrinks with distance like the world does (sized in studs), but never
--     below readable, and fades out past FADE_FROM, gone at MAX.
--   * Walls hide it (not drawn on top), so a name never gives away someone behind a wall.
--   * A body left by a kill: its name in red, so a report can say who.
--   * Not your own, and not while the killer is invisible (their model's "Invisible"
--     attribute: services/Night/abilities).
-- Drawn on this screen only (the plates live in PlayerGui, adorned to each head), so the server
-- never copies one into a body. Roblox's own name over the head is turned off.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UiFont = require(ReplicatedStorage.Shared.util.UiFont)

local INK = Color3.fromHex("#1E1A33")
local BONE = Color3.fromHex("#F4EBD9")
local RED = Color3.fromHex("#D94A5A")

local MAX = 48 -- studs: no name past this
local FADE_FROM = 34 -- studs: names fade from here to MAX
local LIFT = 1.6 -- studs over the skull's middle

local me = Players.LocalPlayer

local Nameplates = {}

type Plate = { gui: BillboardGui, text: TextLabel, edge: UIStroke, model: Model, body: boolean }
local plates: { [Model]: Plate } = {}
local folder: Folder

local function makePlate(model: Model, head: BasePart, name: string, body: boolean)
	if plates[model] then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Name_" .. name
	-- studs plus pixels: big close up, still readable far off
	gui.Size = UDim2.new(3, 60, 0.45, 12)
	gui.StudsOffsetWorldSpace = Vector3.new(0, LIFT, 0)
	gui.LightInfluence = 0
	gui.AlwaysOnTop = false
	gui.MaxDistance = MAX
	gui.ResetOnSpawn = false
	gui.Adornee = head
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.FontFace = UiFont.TITLE
	t.TextScaled = true
	t.Text = name
	t.TextColor3 = if body then RED else BONE
	local most = Instance.new("UITextSizeConstraint")
	most.MaxTextSize = 24
	most.MinTextSize = 11
	most.Parent = t
	local edge = Instance.new("UIStroke")
	edge.Color = INK
	edge.Thickness = 2
	edge.Parent = t
	t.Parent = gui
	gui.Parent = folder
	plates[model] = { gui = gui, text = t, edge = edge, model = model, body = body }
end

local function drop(model: Model)
	local p = plates[model]
	if p then
		p.gui:Destroy()
		plates[model] = nil
	end
end

-- a walking skeleton (a player's or a bot's)
local function watchBody(model: Model, name: string)
	task.spawn(function()
		local head = model:WaitForChild("Head", 10)
		local h = model:WaitForChild("Humanoid", 10)
		if h and h:IsA("Humanoid") then
			h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
		if head and head:IsA("BasePart") and model.Parent then
			makePlate(model, head, name, false)
		end
	end)
	model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(workspace) then
			drop(model)
		end
	end)
end

local function watchPlayer(p: Player)
	if p == me then
		p.CharacterAdded:Connect(function(c)
			local h = c:WaitForChild("Humanoid", 10)
			if h and h:IsA("Humanoid") then
				h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			end
		end)
		return
	end
	p.CharacterAdded:Connect(function(c)
		watchBody(c, p.DisplayName)
	end)
	if p.Character then
		watchBody(p.Character, p.DisplayName)
	end
end

-- the folders the night fills: test bots, and the bones a kill leaves
local function watchFolder(f: Instance)
	local bodies = f.Name == "NightBodies"
	local function add(m: Instance)
		if not m:IsA("Model") then
			return
		end
		if bodies then
			task.spawn(function()
				local head = m:WaitForChild("Head", 5)
				local who = m:GetAttribute("Who")
				if head and head:IsA("BasePart") and typeof(who) == "string" then
					makePlate(m, head, who, true)
				end
			end)
			m.AncestryChanged:Connect(function()
				if not m:IsDescendantOf(workspace) then
					drop(m)
				end
			end)
		else
			watchBody(m, m.Name)
		end
	end
	f.ChildAdded:Connect(add)
	for _, m in f:GetChildren() do
		add(m)
	end
end

function Nameplates.init() end

function Nameplates.start()
	folder = Instance.new("Folder")
	folder.Name = "Nameplates"
	folder.Parent = me:WaitForChild("PlayerGui")
	Players.PlayerAdded:Connect(watchPlayer)
	for _, p in Players:GetPlayers() do
		watchPlayer(p)
	end
	workspace.ChildAdded:Connect(function(c)
		if c.Name == "NightBots" or c.Name == "NightBodies" then
			watchFolder(c)
		end
	end)
	for _, name in { "NightBots", "NightBodies" } do
		local f = workspace:FindFirstChild(name)
		if f then
			watchFolder(f)
		end
	end
	-- fade with distance; hide the invisible killer
	RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		if cam == nil then
			return
		end
		local from = cam.Focus.Position
		for model, p in plates do
			local head = p.gui.Adornee :: BasePart?
			if head == nil or head.Parent == nil then
				drop(model)
				continue
			end
			-- (or not seen by this screen: the monster sees only lit people, controllers/Night/vision)
			local hidden = model:GetAttribute("Invisible") == true
				or model:GetAttribute("Unseen") == true
			local d = (head.Position - from).Magnitude
			local fade = math.clamp((d - FADE_FROM) / (MAX - FADE_FROM), 0, 1)
			p.gui.Enabled = not hidden
			p.text.TextTransparency = fade
			p.edge.Transparency = fade
		end
	end)
end

return Nameplates
