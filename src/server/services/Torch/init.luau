--!strict
-- Torch  (server service)  Skullduggery
--
-- OWNS: every skeleton carrying the flashlight (decided 2026-11-24: every room is dark and
--   players carry a torch to find their way and do their jobs). Each spawn gets a copy of
--   ServerStorage.Skullduggery.Camera (the user's camera, built like their flashlight), in its Backpack: it shows in
--   the torch slot at the bottom centre (controllers/TorchSlot, in place of Roblox's hotbar),
--   and 1 (or a tap) takes it out. Clicking turns the light on and off for everyone (done
--   here, for the battery below); the user's own aim script turns your arm with the camera.
-- Also gives the skeleton's right hand a grip point (RightGripAttachment), which every
--   Roblox tool hangs from and the skeleton was built without. Rotated like a stock R15
--   hand's (-90 degrees about X, so a tool lies along the hand), running through the hand
--   from the wrist with the lamp end out in front. (A grip near the fingertips held the
--   torch out past the fingers by its tail: "super unrealistic", the user, 2026-11-24.)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)
local UiFont = require(ReplicatedStorage.Shared.util.UiFont)

local log = Logger.new("Torch")

-- The flashlight as made is 0.52 studs thick, thicker than the whole bony hand (0.47 deep,
-- 0.15 thin): the hand vanished inside it and it looked like it grew out of the forearm. Each
-- player's copy is 70% size (the original in ServerStorage is untouched): about a fifth of a
-- hand's length across, like a real torch in a real hand.
local TORCH_SCALE = 0.7
-- the camera at 70% filled the middle of the view held in both hands (2026-11-26): smaller
-- sized for an avatar's hands (people are their own avatars, at services/Bodies.AVATAR_SCALE: the
-- user, 2026-11-28); 0.55 suited a skeleton's finger bones and hid inside an avatar's fists
local CAMERA_SCALE = 1.4
-- The skeleton's hand is one rigid piece and can't curl, so the torch runs through the
-- middle of it, starting at the wrist: the thumb bone shows over its tail and the finger
-- bones down its side, which reads as a closed grip (checked close up in Play, 2026-11-24;
-- beside the palm it looked balanced on an open hand)
-- THE BEAM (the user, 2026-11-24: it lit the walls beside you but not the floor ahead, "in a
-- corridor where there's no wall it doesn't light"; "not the whole corridor, just a bit in
-- front of me"). The tool's two spotlights, by name: "Shadow" becomes a brighter, narrower
-- beam that throws about four body lengths ahead; "Light" stays a soft, short, wide glow
-- around you. As made they were 0.6 / 18 studs / 81 degrees and 0.5 / 15 / 72.
-- (Then: "lighting more down than forward, I can't see ahead". Measured: the beam was level
-- standing still but dropped 7-19 degrees while running, from the run animation's arm swing;
-- FirstPerson now holds the torch arm steady. The reach went from 26 to 40 studs so a long
-- corridor shows what's ahead without being flooded.)
-- (2026-11-25: the painted spot of light went, it covered what you lit and cut square at block
-- edges; the real light does it all now, so "Shadow" is brighter, 2.4 to 6, and "Core", a copy
-- of it made here, adds a narrow bright middle. Checked in Play down the Long Gallery and up
-- close on a portrait.)
local BEAM = {
	Shadow = { brightness = 6, range = 40, angle = 40 },
	Core = { brightness = 4, range = 40, angle = 18 },
	Light = { brightness = 0.45, range = 12, angle = 85 },
}

-- THE SHAFT (the user, 2026-11-24: "if it's a real torch and I shine it, you usually see the
-- beam of light, very softly"). Roblox lights only light surfaces, never the air, so the
-- shaft is drawn: flat Beams fanned around the beam's axis like the pages of a half-open
-- book, each nearly see-through, glowing (LightEmission 1 adds light rather than covering
-- what's behind) and fading out along its length. Three widths stacked (wide and faint, to
-- narrow) make the centre denser and the edge soft. It turns on and off with the torch.
-- NO TEXTURE, and TextureSpeed 0: a Beam scrolls its texture along its length by default, and
-- Roblox's gradient.png (which fades along what becomes the beam's length) sent a bright band
-- travelling from the torch to the wall every second ("it should just be a steady one", the
-- user, 2026-11-24).
local SHAFT = {
	length = 22, -- studs
	halfAngle = 17, -- degrees, a little inside the main light's cone
	planes = 8, -- per width
	widths = { 1, 0.66, 0.33 }, -- shares of the full cone width
	colour = Color3.fromRGB(255, 236, 200), -- warm white, like an incandescent bulb
	transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.03, 0.95),
		NumberSequenceKeypoint.new(0.3, 0.97),
		NumberSequenceKeypoint.new(0.7, 0.99),
		NumberSequenceKeypoint.new(1, 1),
	}),
}

-- NO BATTERY (the user approved the simpler flow, 2026-12-05: "the monster only sees you while
-- your light is on" is already the reason to switch off; a battery was a second meter to juggle).
-- The light is on whenever the camera is out.

local GRIP_IN = 0.06 -- studs toward the palm from the hand's centre line
local GRIP_UP = 0.33 -- share of the hand's length toward the wrist

local Torch = {}

local function addGrip(character: Model)
	local hand = character:WaitForChild("RightHand", 10) :: BasePart?
	if hand == nil or hand:FindFirstChild("RightGripAttachment") then
		return
	end
	local a = Instance.new("Attachment")
	a.Name = "RightGripAttachment"
	-- the palm faces the body's midline: the right hand's -X side
	a.CFrame = CFrame.new(-GRIP_IN, hand.Size.Y * GRIP_UP, 0) * CFrame.Angles(math.rad(-90), 0, 0)
	a.Parent = hand
end

-- a tool scaled about its handle: parts, the welds holding them, meshes and its grip
local function scaleTool(tool: Tool, k: number)
	for _, d in tool:GetDescendants() do
		if d:IsA("BasePart") then
			d.Size *= k
		elseif d:IsA("JointInstance") then
			d.C0 = CFrame.new(d.C0.Position * k) * d.C0.Rotation
			d.C1 = CFrame.new(d.C1.Position * k) * d.C1.Rotation
		elseif d:IsA("SpecialMesh") then
			d.Scale *= k
			d.Offset *= k
		end
	end
	tool.Grip = CFrame.new(tool.Grip.Position * k) * tool.Grip.Rotation
end

-- the visible shaft, on the part the main light shines from (its light faces +Z)
local function addShaft(torch: Tool)
	local lens = torch:FindFirstChild("Light")
	local main = lens and lens:FindFirstChild("Shadow")
	if lens == nil or not lens:IsA("BasePart") or main == nil or not main:IsA("SpotLight") then
		log:warn("torch has no Light.Shadow spotlight: no visible shaft")
		return
	end
	local beams: { Beam } = {}
	local reach = 2 * SHAFT.length * math.tan(math.rad(SHAFT.halfAngle))
	for layer, share in SHAFT.widths do
		for k = 0, SHAFT.planes - 1 do
			-- each width's planes sit between the others', so no two overlap exactly
			local turn = CFrame.Angles(0, 0, math.pi * (k + (layer - 1) / #SHAFT.widths) / SHAFT.planes)
			local a0 = Instance.new("Attachment")
			a0.Name = "ShaftStart"
			a0.CFrame = CFrame.new(0, 0, 0.05) * turn
			a0.Parent = lens
			local a1 = Instance.new("Attachment")
			a1.Name = "ShaftEnd"
			a1.CFrame = CFrame.new(0, 0, SHAFT.length) * turn
			a1.Parent = lens
			local b = Instance.new("Beam")
			b.Name = "Shaft"
			b.Attachment0 = a0
			b.Attachment1 = a1
			b.FaceCamera = false
			b.Width0 = 0.2
			b.Width1 = reach * share
			b.Color = ColorSequence.new(SHAFT.colour)
			b.TextureSpeed = 0
			b.Transparency = SHAFT.transparency
			b.LightEmission = 1
			b.LightInfluence = 0
			b.Segments = 12
			b.Enabled = main.Enabled
			b.Parent = lens
			table.insert(beams, b)
		end
	end
	main:GetPropertyChangedSignal("Enabled"):Connect(function()
		for _, b in beams do
			b.Enabled = main.Enabled
		end
	end)
end

-- each torch copy: its lights' "on" state as made (the look the user approved: the soft
-- fill starts off), and whether it is on
type Lamp = { tool: Tool, lights: { [Light]: boolean }, on: boolean }
local lamps: { [Tool]: Lamp } = {}

-- the on/off clicks: 0.5 as made was too quiet (the user, 2026-11-25: "a bit louder")
local CLICK_VOLUME = 3.5 -- the camera's take-out and put-away click (1 was too quiet: the user, 2026-11-27; louder again 2026-12-05)

local function sound(tool: Tool, name: string)
	local lens = tool:FindFirstChild("Light")
	local s = lens and lens:FindFirstChild(name)
	if s and s:IsA("Sound") then
		s:Play()
	end
end

local function setOn(lamp: Lamp, on: boolean)
	lamp.on = on
	lamp.tool:SetAttribute("On", on) -- for the slot's ON/OFF (controllers/TorchSlot)
	for l, asMade in lamp.lights do
		l.Enabled = on and asMade
	end
end

-- OUT MEANS ON (the user, 2026-11-25: "if the torch is out, it should always be on ... that just
-- avoids confusion"): taking it out (1, or its slot) switches it on with its click, putting it
-- away switches it off with the other click; clicking while holding it does nothing.

local function takenOut(lamp: Lamp)
	setOn(lamp, true)
	sound(lamp.tool, "Sound")
end

-- put away: off, and its click from where the player stands (the torch is in the backpack now,
-- where nobody would hear it)
local function putAway(player: Player, lamp: Lamp)
	setOn(lamp, false)
	local lens = lamp.tool:FindFirstChild("Light")
	local click = lens and lens:FindFirstChild("Sound2")
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if click and click:IsA("Sound") and root then
		local s = click:Clone()
		s.Parent = root
		s:Play()
		s.Ended:Once(function()
			s:Destroy()
		end)
	end
end

local function give(player: Player, template: Tool)
	local backpack = player:WaitForChild("Backpack", 10)
	if backpack == nil or backpack:FindFirstChild(template.Name) then
		return
	end
	local torch = template:Clone()
	-- THE CAMERA'S LIGHT FROM ITS MIDDLE (the user, 2026-11-27: "the light doesn't feel like it's
	-- coming from the center of the camera"): the template's light sat in its lens, at one side;
	-- moved across to the middle of the camera's front, at the lens's height and reach
	local front = torch:FindFirstChild("Light")
	local handle = torch:FindFirstChild("Handle")
	local weld = handle and handle:FindFirstChild("Light")
	if
		template.Name == "Camera"
		and front
		and front:IsA("BasePart")
		and handle
		and handle:IsA("BasePart")
		and weld
		and weld:IsA("Weld")
		and weld.Part1 == front
	then
		local rel = handle.CFrame:ToObjectSpace(front.CFrame)
		weld.C0 = (CFrame.new(0, rel.Y, rel.Z) * rel.Rotation) * weld.C1
	end
	-- the old torch's Turn script (it tipped the arm toward the view each frame) fights the
	-- camera's two-handed hold (controllers/FirstPerson), which already aims it: gone
	local turn = torch:FindFirstChild("Turn")
	if template.Name == "Camera" and turn then
		turn:Destroy()
	end
	scaleTool(torch, if template.Name == "Camera" then CAMERA_SCALE else TORCH_SCALE)
	local lens = torch:FindFirstChild("Light")
	local main = lens and lens:FindFirstChild("Shadow")
	if main and main:IsA("SpotLight") then
		local core = main:Clone() -- the beam's bright middle (BEAM.Core)
		core.Name = "Core"
		core.Parent = lens
	end
	for _, l in torch:GetDescendants() do
		-- the light sits inside the torch's body: its own parts mustn't shadow its beam
		if l:IsA("BasePart") then
			l.CastShadow = false
		end
		local b = l:IsA("SpotLight") and BEAM[l.Name]
		if b then
			l.Brightness = b.brightness
			l.Range = b.range
			l.Angle = b.angle
		end
	end
	addShaft(torch)
	-- THE CAMERA'S SCREEN, on its back (the user, 2026-11-26: "the camera screen... cool if it shows
	-- like in VHS or black and white"; held in the dark it was a black shape). A live picture can't
	-- be drawn on a part in Roblox, so it's a lit tape screen: grey, lined, REC. Through the
	-- viewfinder (right click) the real view goes black and white (controllers/Night/photos).
	local body = torch:FindFirstChild("Handle")
	if template.Name == "Camera" and body and body:IsA("BasePart") then
		local screen = Instance.new("SurfaceGui")
		screen.Name = "Screen"
		screen.Face = Enum.NormalId.Back
		-- the canvas stretched over the face, the same size however the camera is scaled (in
		-- studs per pixel it changed size when taken out; the user, 2026-11-27)
		screen.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		screen.CanvasSize = Vector2.new(200, 140)
		screen.LightInfluence = 0
		screen.Brightness = 1.6
		local glass = Instance.new("Frame")
		glass.AnchorPoint = Vector2.new(0.5, 0.5)
		-- inside the body's outline (at 60% by 62% it ran over the edge)
		glass.Position = UDim2.fromScale(0.44, 0.5)
		glass.Size = UDim2.fromScale(0.5, 0.48)
		glass.BackgroundColor3 = Color3.fromRGB(96, 104, 100)
		glass.BorderSizePixel = 0
		glass.Parent = screen
		local lines = Instance.new("Frame")
		lines.BackgroundTransparency = 1
		lines.Size = UDim2.fromScale(1, 1)
		lines.ClipsDescendants = true
		lines.Parent = glass
		local list = Instance.new("UIListLayout")
		list.Padding = UDim.new(0, 3)
		list.Parent = lines
		for _ = 1, 22 do
			local line = Instance.new("Frame")
			line.Size = UDim2.new(1, 0, 0, 1)
			line.BackgroundColor3 = Color3.new(0, 0, 0)
			line.BackgroundTransparency = 0.7
			line.BorderSizePixel = 0
			line.Parent = lines
		end
		local rec = Instance.new("TextLabel")
		rec.BackgroundTransparency = 1
		rec.Position = UDim2.fromOffset(6, 4)
		rec.Size = UDim2.fromOffset(60, 18)
		rec.FontFace = UiFont.BOLD
		rec.TextSize = 14
		rec.TextColor3 = Color3.fromHex("#D94A5A")
		rec.TextXAlignment = Enum.TextXAlignment.Left
		rec.Text = "● REC"
		rec.ZIndex = 2
		rec.Parent = glass
		screen.Parent = body
	end
	for _, name in { "Sound", "Sound2" } do
		local click = lens and lens:FindFirstChild(name)
		if click and click:IsA("Sound") then
			click.Volume = CLICK_VOLUME
		end
	end
	local own = torch:FindFirstChild("On/Off")
	if own and own:IsA("Script") then
		own.Enabled = false -- switched here instead, so a flat battery can refuse
	end
	local lamp: Lamp = { tool = torch, lights = {}, on = false }
	for _, l in torch:GetDescendants() do
		if l:IsA("Light") then
			lamp.lights[l] = l.Enabled
			-- the owner's screen lights it the moment they take it out, before this server hears
			-- (controllers/TorchSlot), and needs to know which lights shine when it's on
			l:SetAttribute("Lit", l.Enabled)
		end
	end
	setOn(lamp, false) -- in the backpack: off until it's taken out
	lamps[torch] = lamp
	torch.Equipped:Connect(function()
		takenOut(lamp)
	end)
	torch.Unequipped:Connect(function()
		putAway(player, lamp)
	end)
	torch.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			lamps[torch] = nil
		end
	end)
	torch.Parent = backpack
end

-- FORCED OUT (the monster's scream: services/Night/abilities): the camera comes out (and so lights:
-- out means on) and is taken out again if put away, till the player's "ForcedOutUntil" (server
-- time; controllers/TorchSlot refuses to put it away till then)
local forced: { [Player]: number } = {}
local function keepOut(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local backpack = player:FindFirstChildOfClass("Backpack")
	if humanoid == nil or backpack == nil or character:GetAttribute("Monster") == true then
		return
	end
	for tool in lamps do
		if tool.Parent == backpack then
			humanoid:EquipTool(tool)
		end
	end
end

function Torch.forceOut(player: Player, seconds: number)
	forced[player] = os.clock() + seconds
	player:SetAttribute("ForcedOutUntil", workspace:GetServerTimeNow() + seconds)
	keepOut(player)
end

function Torch.init() end

function Torch.start()
	local folder = ServerStorage:FindFirstChild("Skullduggery")
	-- THE CAMERA (2026-11-26, the user's camera model in place of the flashlight: "make the
	-- characters hold that instead of the torch... it shines the beam"). ServerStorage.Skullduggery.Camera
	-- is built like the flashlight (Handle, a "Light" part with the same spotlights and clicks, Turn,
	-- On/Off), so everything here works on it unchanged. The flashlight stays beside it, unused.
	local template = folder and folder:FindFirstChild("Camera")
	if template == nil or not template:IsA("Tool") then
		log:warn("no ServerStorage.Skullduggery.Camera tool")
		return
	end
	local function watch(player: Player)
		local function spawned(character: Model)
			-- the monster is a skeleton with no camera (services/Bodies); it gets it back as a person
			if character:GetAttribute("Monster") == true then
				local backpack = player:FindFirstChildOfClass("Backpack")
				local kept = backpack and backpack:FindFirstChild(template.Name)
				if kept then
					kept:Destroy()
				end
				return
			end
			addGrip(character)
			give(player, template)
		end
		player.CharacterAdded:Connect(spawned)
		if player.Character then
			task.spawn(spawned, player.Character)
		end
	end
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	task.spawn(function()
		while true do
			task.wait(0.1)
			for player, untilAt in forced do
				if os.clock() >= untilAt or player.Parent == nil then
					forced[player] = nil
					if player.Parent then
						player:SetAttribute("ForcedOutUntil", nil)
					end
				else
					keepOut(player)
				end
			end
		end
	end)
	log:info("torches ready")
end

return Torch
