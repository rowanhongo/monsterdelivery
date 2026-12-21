--!strict
-- FirstPerson  (client controller)  Skullduggery
--
-- FIRST PERSON FOR EVERYONE, the killer too (the user, 2026-11-26, back from a day of third
-- person: "let's have the game return to first person... but when they use abilities, maybe it
-- zooms them out into third person"). THE CAMERA COMES OUT behind you while you crawl on the
-- walls or are invisible (the user picked those two), so you can see your body on the wall
-- or your ghost; it goes back into your skull when the ability ends. Out there the mouse stays
-- locked and turns the view as in first person, so nothing about the controls changes.
-- Night/abilities says when (the player's "CameraOut" attribute, on this screen only); the
-- invisible killer's body says so too (its "Invisible" attribute, from the server).
--
-- OWNS: playing in first person while still seeing your own body (the user, 2026-11-24:
--   "like when a human looks down": hands, ribs, hips and legs). Only this screen changes:
--   everyone else sees you as usual, and the Foyer mirror shows your whole body
--   (controllers/Mirror draws its own copy, which this never hides).
-- HOW: CameraMode LockFirstPerson. Roblox's camera hides your whole character when the
--   camera is inside it (LocalTransparencyModifier = 1, every frame). Right after the camera
--   updates, this puts every part back except the head: the skull, jaw, teeth, eyes, their
--   outline shells and anything worn on the head, which would fill the view from inside.
--   The eye point is moved to the front of the skull with Humanoid.CameraOffset.
-- THE LOCKED MOUSE (the user, 2026-11-24: Roblox's top-bar buttons were out of reach, and the
--   cursor sat in the middle of the screen doing nothing):
--   * HOLD LEFT ALT and the mouse comes free, to click Roblox's top bar (menu, chat, mic);
--     let go and it locks again. Roblox's mechanism for this is GuiButton.Modal: while a Modal
--     button is on screen the mouse isn't locked (Creator Docs), so a zero-size Modal button
--     shows only while Alt is held. Nothing is drawn: no on-screen menu or hint (the user:
--     those break immersion). Roblox's own keys keep working: Esc menu, / chat, Tab players.
--   * THE CURSOR is hidden unless the mouse is free (Alt held, or Roblox's menu open).
--     UserInputService.MouseBehavior can't tell us: it keeps reading LockCenter while a
--     Modal button has freed the mouse.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Input = require(script.Parent.Input) :: any
local Feel = require(script.feel)
local Cursor = require(script.Parent.Parent.ui.Cursor)
local HeldView = require(script.Parent.Parent.ui.HeldView)
local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("FirstPerson")

-- the eye point, in the body's own space from where Roblox puts the camera. Measured in Play
-- (2026-11-24): with no offset the camera sat 0.42 below the skull's centre (at the jaw) and
-- first person's 0.5-stud zoom put it 0.5 behind. This lifts it to the eye sockets and well
-- forward: from the skull's centre, looking down shows only collarbones; this far forward
-- you see your ribs, an arm and your feet, like a person looking down (checked in Play).
local EYE_OFFSET = Vector3.new(0, 0.5, -1.4)
-- that puts the eye up to ~1 stud in front of the skull, so it is pulled back whenever a
-- wall is between the skull and the eye: never look through a wall you're facing
local WALL_GAP = 0.3
-- ARM SWING on your own screen (the user, 2026-11-24: "make the arm motion feel good without
-- being annoying"). The run animation swings the arms through a view whose eye is forward of
-- the body, so on this screen only the arm joints keep this share of the animation's swing
-- (others, and the mirror, see the full swing). Accessibility guidance (Xbox Accessibility
-- Guideline 117) treats repetitive side-to-side or bobbing motion in view as a
-- motion-sickness risk: no camera bob is added, and the swing that is left is small and
-- smoothed, so a hand comes into view now and then instead of flapping across it.
-- (the user, 2026-11-24, after 0.4 / 0.6: "hand still coming to view often", and what came
-- into view was jacket sleeve, not bone)
local ARM_SWING = { Shoulder = 0.15, Elbow = 0.3, Wrist = 1 }
-- THE BODY'S LEAN AND TWIST when running, on this screen only: the camera rides the body's root,
-- not the torso, so the run's forward lean and side-to-side twist (measured: up to 12 and 17
-- degrees) dropped the torch hand and swung it about in view (the user, 2026-11-26: "when I run
-- ... it's almost lowered"). Kept at this share; others, and the mirror, see the full run.
local BODY_SWING = { Root = 0.2, Waist = 0.2 }
local BODY_JOINT_PART = { Root = "LowerTorso", Waist = "UpperTorso" }
local ARM_SMOOTH = 12 -- how quickly the damped swing follows the animation (per second)
local REST = CFrame.new()
local HOLD_FORWARD = CFrame.Angles(math.rad(90), 0, 0) -- a hanging arm raised straight ahead
-- THE CAMERA IN BOTH HANDS, out in front (the user, 2026-11-26: "held with two hands out in front
-- of you"): the right arm turns in by this much, bringing the camera toward the middle of the
-- view, and the left hand reaches the camera's left side (holdLeft). Its tool's Grip turns the
-- camera back so the lens still faces where you look (ServerStorage.Skullduggery.Camera).
-- (and up a little: low in view, just over the slot at the bottom of the screen. Raised 22
-- degrees it filled the middle of the screen; 6 hid it behind the slot)
local HOLD_IN = CFrame.Angles(math.rad(13), math.rad(20), 0)
-- THE BODY HOLDS IT AT THE CHEST, elbows bent (the user, 2026-11-29: held on straight arms the
-- camera was about 3 studs out in front, "I'm still somehow walking into the mirror", and it looked
-- like it was floating off the body). Both hands REACH for a place fixed to the view, so others and
-- the mirror see the camera held close in, joined to the arms. Your own screen draws its copy of
-- the arms and camera instead (the held view, below). The right wrist goes here, studs in the view
-- (right, up, forward is -), the eye being a stud in front of the face:
local WRIST_AT = Vector3.new(0.45, -1.7, -0.9)
-- (THE REAL ARMS WERE TRIED, 2026-12-01, the user: "why can't we have my character's hands show
-- up?": shown instead of the copy, the real camera sits at the chest, much closer to the eye than
-- the copy's place, and filled the bottom of the view as a dark shape over its own screen; it
-- also trailed a turn by a frame (0.63 studs at 180 degrees a second). The copy stays.)
-- the arm part each joint sits in
local ARM_PART = { Shoulder = "UpperArm", Elbow = "LowerArm", Wrist = "Hand" }
-- out of your skull (an ability on): this far behind you, fixed
local OUT_ZOOM = 10
-- ON A WALL OR CEILING the camera centres this far off the surface, out in the room: centred
-- on your body it went behind you INTO the ceiling, and Roblox pulled it in until your own
-- skeleton filled the screen (seen in Play, 2026-11-26). Night/abilities tells which way the
-- surface faces (the player's "CrawlNormal" attribute, on this screen only).
local OFF_SURFACE = 3.5

-- the skull and everything fixed to it
local HEAD_PARTS: { [string]: boolean } = {
	Head = true,
	HeadOutline = true,
	Jaw = true,
	JawOutline = true,
	JawTeeth = true,
	Teeth = true,
	EyeGlow = true,
	SocketsDark = true,
}
-- worn on the head: an accessory whose handle has one of these attachments
local HEAD_ATTACHMENTS: { [string]: boolean } = {
	HatAttachment = true,
	HairAttachment = true,
	FaceFrontAttachment = true,
	FaceCenterAttachment = true,
}

local FirstPerson = {}

local player = Players.LocalPlayer
local parts: { [BasePart]: number } = {} -- part -> the LocalTransparencyModifier it keeps
local smoothed: { [Motor6D]: CFrame } = {}
-- the torch arm's turn relative to the camera, taken on the first frame it is held
local holdFromCamera: CFrame? = nil
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local isOut = false -- the camera is out behind you

local function wantOut(): boolean
	local c = player.Character
	return player:GetAttribute("CameraOut") == true or (c ~= nil and c:GetAttribute("Invisible") == true)
end

-- into your skull, or out behind you
local function setOut(out: boolean)
	isOut = out
	local c = player.Character
	local humanoid = c and c:FindFirstChildOfClass("Humanoid")
	if out then
		player.CameraMode = Enum.CameraMode.Classic
		player.CameraMaxZoomDistance = OUT_ZOOM
		player.CameraMinZoomDistance = OUT_ZOOM
		if humanoid then
			humanoid.CameraOffset = Vector3.zero
		end
		-- your whole body is seen from out here (Roblox's camera fades it once it's clear)
		for part in parts do
			part.LocalTransparencyModifier = 0
		end
	else
		player.CameraMinZoomDistance = 0.5
		player.CameraMaxZoomDistance = 0.5
		player.CameraMode = Enum.CameraMode.LockFirstPerson
		if humanoid then
			humanoid.CameraOffset = EYE_OFFSET
		end
	end
end

local function onHead(part: BasePart): boolean
	if HEAD_PARTS[part.Name] then
		return true
	end
	local accessory = part:FindFirstAncestorOfClass("Accessory")
	if accessory then
		for _, d in accessory:GetDescendants() do
			-- Outfit renames the hooks it hangs player items on ("OutfitItem_HatAttachment")
			if d:IsA("Attachment") and HEAD_ATTACHMENTS[(string.gsub(d.Name, "^Outfit%a+_", ""))] then
				return true
			end
		end
	end
	return false
end

-- CLOTHING ON THE ARMS (people are their own avatars: the user, 2026-11-28): a layered jacket or
-- shirt (a WrapLayer) and anything worn on an arm bends with the real arms, which are hidden while
-- the held view draws them, and filled the screen as sleeves round your eye (seen in Play,
-- 2026-11-29). Hidden too while the camera is in your hands.
local armWear: { [BasePart]: boolean } = {}
local function onArm(part: BasePart): boolean
	if part:FindFirstChildOfClass("WrapLayer") then
		return true
	end
	for _, a in part:GetChildren() do
		if
			a:IsA("Attachment")
			and (a.Name:find("Shoulder") or a.Name:find("Grip") or a.Name:find("Elbow") or a.Name:find("Wrist"))
		then
			return part.Parent ~= nil and part.Parent:IsA("Accessory")
		end
	end
	return false
end

local function collect(character: Model)
	table.clear(parts)
	table.clear(armWear)
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			parts[d] = if onHead(d) then 1 else 0
			if onArm(d) then
				armWear[d] = true
			end
		end
	end
end

local function setup(character: Model)
	collect(character)
	character.DescendantAdded:Connect(function()
		collect(character)
	end)
	character.DescendantRemoving:Connect(function(d)
		if d:IsA("BasePart") then
			parts[d] = nil
		end
	end)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if humanoid then
		-- a body put in by the server where you stand (the monster's skeleton, back to your avatar:
		-- services/Bodies) doesn't move Roblox's camera onto itself: the view stayed on the old one
		local view = workspace.CurrentCamera
		view.CameraSubject = humanoid
		humanoid.CameraOffset = if isOut then Vector3.zero else EYE_OFFSET
	end
end

function FirstPerson.init() end

-- the zero-size Modal button that frees the mouse while Left Alt is held
-- the torch arm, turned so the torch points where you look (see FirstPersonArms). Run twice
-- a frame: on the render step, and again just after the animations have played. The
-- Animator writes every joint's Transform after the render step, so a turn set only there
-- was thrown away: the arm took the walk/hold pose plus the Turn script's aim instead,
-- which is only right when the torch is taken out looking level (the user, 2026-11-24:
-- turned on looking up or down, the light never showed; measured: the arm pointed 60
-- degrees from the view)
-- the upper torso where it would be with no animation playing: the root part, then the Root and
-- Waist joints at rest
local function restTorso(character: Model, torso: BasePart): CFrame
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local lower = character:FindFirstChild("LowerTorso")
	local rootJoint = lower and lower:FindFirstChild("Root")
	local waist = torso:FindFirstChild("Waist")
	if
		root == nil
		or lower == nil
		or not (rootJoint and rootJoint:IsA("Motor6D"))
		or not (waist and waist:IsA("Motor6D"))
	then
		return torso.CFrame
	end
	return root.CFrame * rootJoint.C0 * rootJoint.C1:Inverse() * waist.C0 * waist.C1:Inverse()
end

local reachTo: (Motor6D, Motor6D, Motor6D, Vector3, number, CFrame) -> ()

local function holdTorch(character: Model)
	local arm = character:FindFirstChild("RightUpperArm")
	local lower = character:FindFirstChild("RightLowerArm")
	local hand = character:FindFirstChild("RightHand")
	local shoulder = arm and arm:FindFirstChild("RightShoulder")
	local elbow = lower and lower:FindFirstChild("RightElbow")
	local wrist = hand and hand:FindFirstChild("RightWrist")
	local torso = shoulder and shoulder.Part0
	if shoulder and shoulder:IsA("Motor6D") and torso then
		local cam = workspace.CurrentCamera.CFrame.Rotation
		local armSide = shoulder.C1.Rotation
		if holdFromCamera == nil then
			-- taken as if you were looking level, whatever way you look as you take
			-- the torch out: taken looking up, the torch was locked pointing at your
			-- feet and lit nothing you could see (the user, 2026-11-24: "when I turn
			-- on the torch and I'm looking up, it doesn't show up", and looking down)
			local look = cam.LookVector
			local flat = Vector3.new(look.X, 0, look.Z)
			if flat.Magnitude < 1e-3 then
				flat = torso.CFrame.LookVector * Vector3.new(1, 0, 1)
			end
			local level = CFrame.lookAt(Vector3.zero, flat.Unit)
			-- the socket as the torch's Turn script would set it for that level look:
			-- the live shoulder C0 is already tilted toward where you look, and taking
			-- that tilt as "level" counted it twice (looking up, the arm pointed away
			-- from the view and the light never showed; the user, 2026-11-24)
			-- the torso as it stands, without the animation's lean: taken out while running,
			-- the run's lean was counted in and the torch stayed low and back for good (the
			-- user, 2026-11-26; measured: the hand 0.7 lower than taken out standing still)
			local upright = restTorso(character, torso)
			local side = upright:VectorToObjectSpace(flat.Unit).X
			local levelSocket = upright.Rotation * CFrame.Angles(0, -math.asin(math.clamp(side, -1, 1)), 0)
			holdFromCamera = level:Inverse() * levelSocket * HOLD_FORWARD * armSide:Inverse()
		end
		-- the hand faces as a straight arm raised that way would (the lens where you look), and
		-- the wrist is put at WRIST_AT: shoulder and elbow reach it, the elbow down and out
		local handWant = cam * HOLD_IN * (holdFromCamera :: CFrame)
		local elbowOk = elbow and elbow:IsA("Motor6D")
		local wristOk = wrist and wrist:IsA("Motor6D")
		if elbowOk and wristOk then
			reachTo(shoulder, elbow :: Motor6D, wrist :: Motor6D, WRIST_AT, 1, handWant)
		end
	end
end

-- a turn taking local direction `a` (and, as near as it can, `b`) onto `aTo` (and `bTo`)
local function axes(d: Vector3, p: Vector3): CFrame
	d = d.Unit
	p -= d * p:Dot(d)
	if p.Magnitude < 1e-3 then
		p = if math.abs(d.X) < 0.9 then Vector3.xAxis else Vector3.yAxis
		p -= d * p:Dot(d)
	end
	p = p.Unit
	return CFrame.fromMatrix(Vector3.zero, d:Cross(p), d, p)
end
local function turnTo(a: Vector3, b: Vector3, aTo: Vector3, bTo: Vector3): CFrame
	return axes(aTo, bTo) * axes(a, b):Inverse()
end

-- TWO-BONE REACH: shoulder and elbow turned so the wrist joint lands on `at` (studs in the view),
-- the elbow bent down and out to `side` (1 right, -1 left: rotating toward the pole bends it there); then the wrist turns the hand to `hand`
-- (a world turn). Out of reach, the arm points at it, straight.
function reachTo(shoulder: Motor6D, elbow: Motor6D, wrist: Motor6D, at: Vector3, side: number, hand: CFrame)
	local cam = workspace.CurrentCamera.CFrame
	local socket = (shoulder.Part0 :: BasePart).CFrame * shoulder.C0
	local from = socket.Position
	local upLen = (shoulder.C1.Position - elbow.C0.Position).Magnitude
	local lowLen = (elbow.C1.Position - wrist.C0.Position).Magnitude
	local toward = cam:PointToWorldSpace(at) - from
	local dist = math.clamp(toward.Magnitude, 0.05, upLen + lowLen - 0.01)
	local dir = toward.Unit
	local pole = -cam.UpVector + cam.RightVector * 0.6 * side
	local bend = dir:Cross(pole)
	bend = if bend.Magnitude > 1e-3 then bend.Unit else cam.RightVector
	local cosA = math.clamp((upLen * upLen + dist * dist - lowLen * lowLen) / (2 * upLen * dist), -1, 1)
	local upDir = CFrame.fromAxisAngle(bend, math.acos(cosA)):VectorToWorldSpace(dir)
	local elbowAt = from + upDir * upLen
	local lowDir = (from + dir * dist - elbowAt).Unit
	local back = -cam.LookVector
	local upTurn = turnTo((elbow.C0.Position - shoulder.C1.Position).Unit, Vector3.zAxis, upDir, back)
	local lowTurn = turnTo((wrist.C0.Position - elbow.C1.Position).Unit, Vector3.zAxis, lowDir, back)
	shoulder.Transform = socket.Rotation:Inverse() * upTurn * shoulder.C1.Rotation
	elbow.Transform = (upTurn * elbow.C0.Rotation):Inverse() * lowTurn * elbow.C1.Rotation
	wrist.Transform = (lowTurn * wrist.C0.Rotation):Inverse() * hand.Rotation * wrist.C1.Rotation
end

-- the left hand on the camera's left side: two-bone reach (shoulder, elbow), the elbow down
-- and out to the left, the wrist straight
local function holdLeft(character: Model)
	local tool = character:FindFirstChildOfClass("Tool")
	local handle = tool and tool:FindFirstChild("Handle")
	local upper = character:FindFirstChild("LeftUpperArm")
	local lower = character:FindFirstChild("LeftLowerArm")
	local hand = character:FindFirstChild("LeftHand") :: BasePart?
	local shoulder = upper and upper:FindFirstChild("LeftShoulder")
	local elbow = lower and lower:FindFirstChild("LeftElbow")
	local wrist = hand and hand:FindFirstChild("LeftWrist")
	if
		not (handle and handle:IsA("BasePart"))
		or hand == nil
		or not (shoulder and shoulder:IsA("Motor6D") and shoulder.Part0)
		or not (elbow and elbow:IsA("Motor6D"))
		or not (wrist and wrist:IsA("Motor6D"))
	then
		return
	end
	local cam = workspace.CurrentCamera.CFrame
	local socket = (shoulder.Part0 :: BasePart).CFrame * shoulder.C0
	local from = socket.Position
	local upLen = (shoulder.C1.Position - elbow.C0.Position).Magnitude
	local lowLen = (elbow.C1.Position - wrist.C0.Position).Magnitude + hand.Size.Y * 0.4
	local target = handle.CFrame:PointToWorldSpace(Vector3.new(-handle.Size.X * 0.5, -handle.Size.Y * 0.2, 0))
	local toward = target - from
	local reach = math.clamp(toward.Magnitude, 0.05, upLen + lowLen - 0.01)
	local dir = toward.Unit
	local pole = -cam.UpVector - cam.RightVector * 0.6
	local bend = dir:Cross(pole)
	bend = if bend.Magnitude > 1e-3 then bend.Unit else cam.RightVector
	local cosA = math.clamp((upLen * upLen + reach * reach - lowLen * lowLen) / (2 * upLen * reach), -1, 1)
	local upDir = CFrame.fromAxisAngle(bend, math.acos(cosA)):VectorToWorldSpace(dir)
	local elbowAt = from + upDir * upLen
	local lowDir = (from + dir * reach - elbowAt).Unit
	local back = -cam.LookVector
	local upTurn = turnTo((elbow.C0.Position - shoulder.C1.Position).Unit, Vector3.zAxis, upDir, back)
	local lowTurn = turnTo((wrist.C0.Position - elbow.C1.Position).Unit, Vector3.zAxis, lowDir, back)
	shoulder.Transform = socket.Rotation:Inverse() * upTurn * shoulder.C1.Rotation
	elbow.Transform = (upTurn * elbow.C0.Rotation):Inverse() * lowTurn * elbow.C1.Rotation
	wrist.Transform = REST
end

local function mouseUnlocker(): TextButton
	local sg = Instance.new("ScreenGui")
	sg.Name = "MouseUnlock"
	sg.ResetOnSpawn = false
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(0, 0)
	b.BackgroundTransparency = 1
	b.Text = ""
	b.Visible = false
	b.Parent = sg
	sg.Parent = player:WaitForChild("PlayerGui")
	return b
end

-- THE HELD VIEW (the user, 2026-11-26: running was fixed, "but when I turn... it's such a glitchy
-- mess"). Held by the body, the camera in both hands swung up to 20 degrees off whenever you
-- turned: the body turns a frame or two after the view, and more so at a low frame rate. So on
-- this screen alone the arms and the camera are drawn as a copy locked to the view (as shooters
-- draw a held gun), taken from the real pose once it has settled; the real ones are hidden here.
-- Everyone else, and the mirror, still sees the real arms and camera.
-- (Tried and dropped, 2026-11-29: the real arms holding it on this screen too. An avatar's arms
-- are blocks 1.5 studs across, and held into view they and the jacket's sleeve covered a third
-- of the screen; the user: "I can't see".)
local ARM_PARTS: { [string]: boolean } = {}
for _, side in { "Left", "Right" } do
	for _, piece in { "UpperArm", "LowerArm", "Hand" } do
		ARM_PARTS[side .. piece] = true
		ARM_PARTS[side .. piece .. "Outline"] = true
	end
end
local KEEP_ON_COPY: { [string]: boolean } = {
	SurfaceAppearance = true,
	SpecialMesh = true,
	Decal = true,
	Texture = true,
	SurfaceGui = true,
}
type HeldPart = { real: BasePart, copy: BasePart, rel: CFrame }
-- the camera's unseen parts (the lens its light shines from): not drawn, but where they'd be
type Ghost = { real: BasePart, rel: CFrame }
local held: {
	model: Model,
	parts: { HeldPart },
	ghosts: { Ghost },
	tool: Tool,
	guis: { SurfaceGui },
}? = nil
local heldSince = 0
-- THE SAME HOLD EVERY TIME (the user, 2026-11-27: "if you equip it while pointing up, it just
-- stays stuck up... pointing down, it's lowered... it should be the same for all of them"; and
-- taken out running, "my position is just weird"). The pose is taken once, when you look level,
-- face where you look and the hands have stopped moving, and kept (by part name) for every time
-- after, whatever you're doing as you take the camera out. Until then the real arms show.
local pose: { [string]: CFrame }? = nil
local steadyFrames = 0
local lastHandle: CFrame? = nil
-- Only the hands and the camera show on the copy, and both sit by the view, so any pitch will do
-- as long as the wrist really got to WRIST_AT (looking far down, the arm can't reach it). It had
-- to be level (0.06), and taken out looking down, nothing showed but your own chest until you
-- looked up (seen in Play, 2026-11-29).
local LEVEL = 0.6 -- the most the view may look up or down (its LookVector.Y) for the pose
local REACHED = 0.08 -- studs: the wrist this near WRIST_AT counts as there
local STEADY = 6 -- frames in a row the camera in your hands must hold still for it
-- WHERE THE CAMERA IN YOUR HANDS SITS, in the view (studs: right, up, forward is -): every body
-- holds it here, whatever its arms (people are their own avatars, the user, 2026-11-28; an
-- avatar's thick arms held it out of view, low on the right, its sleeves over the screen). Low
-- in the middle, a little right, like the lowered hold the user picked on the skeleton
-- (2026-11-27: "angle it a bit lower"); moved straight, so the light still goes straight ahead.
-- (closer in, 2026-11-29: only the hands show now, and the item slot moved off the bottom middle;
-- low enough that the bottom of the screen cuts the wrists, so the hands come up from below and
-- don't float: the user, "the hands just floating there is kind of crazy")
local HOLD_AT = Vector3.new(0.45, -1.95, -3.8)
-- the upper arms are left out of the copy (hidden, not drawn): close to the eye, an avatar's
-- sleeves filled the bottom of the screen. The forearms and hands hold the camera.
-- JUST THE HANDS (the user, 2026-11-29: "it looks like arms, but I know my arms should be having my
-- jacket... so it's literally just the hands"): the forearms are left out too
local HIDDEN_ON_COPY = {
	LeftUpperArm = true,
	RightUpperArm = true,
	LeftLowerArm = true,
	RightLowerArm = true,
}
-- and the forearms and hands drawn this much as thick (an avatar's are blocks 1.5 studs across at
-- its size, and filled the bottom of the screen: the user's screenshot, 2026-11-29). Their length
-- is kept, so the hands still meet the camera.
local SLIM_ON_COPY = 0.62
-- THE HANDS lit a little by their own soft light, so your skin reads as yours in the dark (they are
-- your own hands' colour: your BodyColors are on the copy)
-- (the user: "right now it's just black... it doesn't even look like mine")
local ARM_LIGHT = { range = 3.5, brightness = 0.9, color = Color3.fromRGB(255, 236, 214) }

local function dropView()
	local h = held
	if h == nil then
		return
	end
	held = nil
	table.clear(HeldView.rel)
	for _, p in h.parts do
		if p.real.Parent then
			p.real.LocalTransparencyModifier = 0
		end
	end
	for _, name in { "ViewOutline", "ViewFill" } do
		local thing = h.tool:FindFirstChild(name, true)
		if thing and (thing:IsA("Highlight") or thing:IsA("Light")) then
			thing.Enabled = true
		end
	end
	for _, g in h.tool:GetDescendants() do
		if g:IsA("SurfaceGui") then
			g.Enabled = true
		end
	end
	h.model:Destroy()
end

local function buildView(character: Model, tool: Tool, kept: { [string]: CFrame }?)
	local cam = workspace.CurrentCamera.CFrame
	local function relOf(real: BasePart): CFrame
		return if kept and kept[real.Name] then kept[real.Name] else cam:ToObjectSpace(real.CFrame)
	end
	local model = Instance.new("Model")
	model.Name = "HeldView"
	local camModel = Instance.new("Model")
	camModel.Name = "HeldCamera"
	camModel.Parent = model
	local list: { HeldPart } = {}
	local guis: { SurfaceGui } = {}
	-- YOUR SLEEVES ON THE COPY (the user, 2026-11-29: the arms were plain): Roblox draws a shirt
	-- only on the parts of a model with a Humanoid, so the copy gets one (inert: no root, no name
	-- or health shown) and a copy of your shirt and skin colours
	local still = Instance.new("Humanoid")
	still.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	still.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	still.RigType = Enum.HumanoidRigType.R15
	still.Parent = model
	for _, c in character:GetChildren() do
		if c:IsA("Shirt") or c:IsA("BodyColors") then
			c:Clone().Parent = model
		end
	end
	local function add(real: BasePart, into: Instance)
		local copy = real:Clone()
		for _, c in copy:GetChildren() do
			if c.Name == "ViewFillAt" then
				continue -- the camera's own fill light comes along
			elseif not KEEP_ON_COPY[c.ClassName] then
				c:Destroy()
			elseif c:IsA("SurfaceGui") then
				table.insert(guis, c)
			end
		end
		copy.Anchored = true
		copy.CanCollide = false
		copy.CanQuery = false
		copy.CanTouch = false
		copy.CastShadow = false
		copy.LocalTransparencyModifier = 0
		if HIDDEN_ON_COPY[real.Name] then
			copy.Transparency = 1
		elseif into == model and copy:IsA("MeshPart") then
			copy.Size = Vector3.new(copy.Size.X * SLIM_ON_COPY, copy.Size.Y, copy.Size.Z * SLIM_ON_COPY)
		end
		if into == model and real.Name:find("Hand") and not real.Name:find("Outline") then
			local l = Instance.new("PointLight")
			l.Range = ARM_LIGHT.range
			l.Brightness = ARM_LIGHT.brightness
			l.Color = ARM_LIGHT.color
			l.Shadows = false
			l.Parent = copy
		end
		copy.Parent = into
		table.insert(list, { real = real, copy = copy, rel = relOf(real) })
	end
	for _, d in character:GetChildren() do
		if d:IsA("BasePart") and ARM_PARTS[d.Name] then
			add(d, model)
		end
	end
	local ghosts: { Ghost } = {}
	for _, d in tool:GetDescendants() do
		if d:IsA("BasePart") then
			if d.Transparency < 1 then
				add(d, camModel)
			else
				table.insert(ghosts, { real = d, rel = relOf(d) })
			end
		end
	end
	-- the outline and the fill light move to the copy
	local outline = tool:FindFirstChild("ViewOutline")
	if outline and outline:IsA("Highlight") then
		local h = outline:Clone()
		h.Adornee = camModel
		h.Parent = camModel
		outline.Enabled = false
	end
	local fill = tool:FindFirstChild("ViewFill", true)
	if fill and fill:IsA("Light") then
		fill.Enabled = false
	end
	model.Parent = workspace.CurrentCamera
	held = { model = model, parts = list, ghosts = ghosts, tool = tool, guis = guis }
	if kept == nil then
		-- moved so the camera sits at HOLD_AT, and used from now on
		local handle = tool:FindFirstChild("Handle")
		local at: Vector3? = nil
		for _, p in list do
			if p.real == handle then
				at = p.rel.Position
			end
		end
		for _, g in ghosts do
			if g.real == handle then
				at = g.rel.Position
			end
		end
		local drop = if at then CFrame.new(HOLD_AT - at) else CFrame.new()
		local taken: { [string]: CFrame } = {}
		for _, p in list do
			p.rel = drop * p.rel
			taken[p.real.Name] = p.rel
		end
		for _, g in ghosts do
			g.rel = drop * g.rel
			taken[g.real.Name] = g.rel
		end
		pose = taken
	end
end

-- each frame, after the arms are solved: the copy where the view says, the real ones hidden
local function stepView()
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if character == nil or tool == nil or isOut or holdFromCamera == nil then
		heldSince = 0
		steadyFrames = 0
		lastHandle = nil
		dropView()
		return
	end
	if held and held.tool ~= tool then
		dropView()
	end
	if held == nil then
		if pose then
			buildView(character, tool, pose) -- the kept pose, at once
		else
			-- the first time: taken once the hold has settled, looking level, facing where you look
			if heldSince == 0 then
				heldSince = os.clock()
			end
			local cam = workspace.CurrentCamera.CFrame
			local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local handle = tool:FindFirstChild("Handle") :: BasePart?
			local look = cam.LookVector * Vector3.new(1, 0, 1)
			local facing = root ~= nil
				and look.Magnitude > 1e-3
				and (root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit:Dot(look.Unit) > 0.998
			local now = if handle then cam:ToObjectSpace(handle.CFrame) else nil
			local last = lastHandle
			if now and last and (now.Position - last.Position).Magnitude < 0.01 then
				steadyFrames += 1
			else
				steadyFrames = 0
			end
			lastHandle = now
			local hand = character:FindFirstChild("RightHand") :: BasePart?
			local wrist = hand and hand:FindFirstChild("RightWrist")
			local reached = hand ~= nil
				and wrist ~= nil
				and wrist:IsA("Motor6D")
				and ((hand.CFrame * wrist.C1).Position - cam:PointToWorldSpace(WRIST_AT)).Magnitude < REACHED
			if
				os.clock() - heldSince < 0.35
				or not facing
				or not reached
				or math.abs(cam.LookVector.Y) > LEVEL
				or steadyFrames < STEADY
			then
				-- NOT THE REAL ARMS MEANWHILE (the user, 2026-11-29: "sometimes it flickers to my hand,
				-- and then the one for holding in front... it should just be the one for holding in
				-- front"): the arms and the camera stay out of view until the held view takes over
				for _, d in character:GetChildren() do
					if d:IsA("BasePart") and ARM_PARTS[d.Name] then
						d.LocalTransparencyModifier = 1
					end
				end
				for _, d in tool:GetDescendants() do
					if d:IsA("BasePart") then
						d.LocalTransparencyModifier = 1
					end
				end
				return
			end
			buildView(character, tool)
		end
	end
	local h = held :: any
	local cam = workspace.CurrentCamera.CFrame
	-- raised to your eye (controllers/Night/photos): the copy goes too
	local hide = player:GetAttribute("Aiming") == true
	local moved: { BasePart } = {}
	local at: { CFrame } = {}
	for _, p in h.parts do
		p.real.LocalTransparencyModifier = 1
		p.copy.LocalTransparencyModifier = if hide then 1 else 0
		table.insert(moved, p.copy)
		table.insert(at, cam * p.rel)
		HeldView.rel[p.real] = p.rel
	end
	for _, g in h.ghosts do
		HeldView.rel[g.real] = g.rel
	end
	for _, g in h.guis do
		g.Enabled = not hide
	end
	-- the real camera's tape screen still draws where the real (hidden) camera is: off
	for _, g in h.tool:GetDescendants() do
		if g:IsA("SurfaceGui") then
			g.Enabled = false
		end
	end
	workspace:BulkMoveTo(moved, at, Enum.BulkMoveMode.FireCFrameChanged)
end

function FirstPerson.start()
	player.CameraMode = Enum.CameraMode.LockFirstPerson
	local unlocker = mouseUnlocker()
	local function freeMouse(free: boolean)
		unlocker.Visible = free
		unlocker.Modal = free
	end
	Input.onPressed("FreeMouse", function()
		freeMouse(true)
	end)
	Input.onReleased("FreeMouse", function()
		freeMouse(false)
	end)
	-- Alt-Tab away: the release never arrives, so let go of the mouse here
	UserInputService.WindowFocusReleased:Connect(function()
		freeMouse(false)
	end)
	RunService.RenderStepped:Connect(function()
		-- a panel open (the map's pick, a meeting: ui/Cursor) frees the mouse too
		local free = unlocker.Visible or GuiService.MenuIsOpen or Cursor.needed()
		if UserInputService.MouseIconEnabled ~= free then
			UserInputService.MouseIconEnabled = free
		end
	end)
	-- after the mirror has read the real pose (controllers/Mirror runs at Camera + 2)
	RunService:BindToRenderStep("FirstPersonArms", Enum.RenderPriority.Camera.Value + 3, function(dt)
		local character = player.Character
		if character == nil or isOut then
			return
		end
		local a = 1 - math.exp(-ARM_SMOOTH * dt)
		-- the arm holding a tool (the torch) is held STEADY on this screen: raised straight
		-- forward, with no animation on it. The torch's own script turns that arm toward
		-- where you look (its shoulder C0), so the beam goes where you're looking. With the
		-- run animation left on, the beam swung 7-19 degrees down at every stride and the
		-- hand dipped out of view (measured 2026-11-24). Others still see the swing.
		-- LOCKED TO THE VIEW (the user, 2026-11-24: the torch "throbs"): held only relative
		-- to the body, the idle breathing still rocked the torch about a degree each second,
		-- and its visible shaft faded in and out with it (worst beside a wall, where the
		-- torch's tip dipped in and out of the wall). So the arm's turn relative to the camera
		-- is taken on the first frame it holds the torch and kept every frame after: the
		-- shoulder turns whatever undoes the body's movement. Only turning, never moving, so
		-- the arm stays on its shoulder.
		local holding = character:FindFirstChildOfClass("Tool") ~= nil
		if not holding then
			holdFromCamera = nil
		end
		-- with the camera in both hands the body is held at rest too (the user, 2026-11-26:
		-- "when I run, it shakes like crazy"): the run's sway moved both shoulders, and the
		-- camera with them, though the arms were steady
		for joint, share in BODY_SWING do
			local part = character:FindFirstChild(BODY_JOINT_PART[joint])
			local motor = part and part:FindFirstChild(joint)
			if motor and motor:IsA("Motor6D") then
				local target = REST:Lerp(motor.Transform, if holding then 0 else share)
				local last = smoothed[motor] or target
				local now = last:Lerp(target, a)
				smoothed[motor] = now
				motor.Transform = now
			end
		end
		if holding then
			holdTorch(character)
			holdLeft(character)
		end
		for _, side in { "Left", "Right" } do
			if holding then
				continue -- both hands are on the camera
			end
			for joint, share in ARM_SWING do
				local part = character:FindFirstChild(side .. ARM_PART[joint])
				local motor = part and part:FindFirstChild(side .. joint)
				if motor and motor:IsA("Motor6D") then
					local target = REST:Lerp(motor.Transform, share)
					local last = smoothed[motor] or target
					local now = last:Lerp(target, a)
					smoothed[motor] = now
					motor.Transform = now
				end
			end
		end
	end)
	RunService:BindToRenderStep("FirstPersonHeldView", Enum.RenderPriority.Camera.Value + 4, stepView)
	if player.Character then
		task.spawn(setup, player.Character)
	end
	player.CharacterAdded:Connect(setup)
	-- again after the animations (holdTorch says why). The body's rest goes first: set only in
	-- the render step, the run animation wrote over it and the camera in both hands still rose
	-- and fell about 1.3 studs a stride (measured 2026-11-26; the user: "when I run... it's still
	-- bobbing up and down")
	RunService.PreSimulation:Connect(function()
		local character = player.Character
		if character and holdFromCamera and character:FindFirstChildOfClass("Tool") then
			for joint in BODY_SWING do
				local part = character:FindFirstChild(BODY_JOINT_PART[joint])
				local motor = part and part:FindFirstChild(joint)
				if motor and motor:IsA("Motor6D") then
					motor.Transform = smoothed[motor] or REST
				end
			end
			holdTorch(character)
			holdLeft(character)
		end
	end)
	-- OUT BEHIND YOU, NOT BEHIND A WALL (the user, 2026-11-26: crawling from the Foyer into the
	-- Baths, the camera stayed "behind the wall on the side of the Foyer"). Roblox's camera only
	-- pulls in for walls it can see, and the modelled rooms' real walls are invisible stand-ins
	-- (their meshes are drawn but not queryable), so it looked straight through them. Each frame
	-- out here the camera is brought in to this side of whatever collides between it and you.
	local wallParams = RaycastParams.new()
	wallParams.FilterType = Enum.RaycastFilterType.Exclude
	wallParams.RespectCanCollide = true
	RunService:BindToRenderStep("FirstPersonOutWalls", Enum.RenderPriority.Camera.Value + 1, function()
		if not isOut then
			return
		end
		local cam = workspace.CurrentCamera
		local focus = cam.Focus.Position
		local gap = cam.CFrame.Position - focus
		if gap.Magnitude < 0.2 then
			return
		end
		local ignore: { Instance } = {}
		for _, p in Players:GetPlayers() do
			if p.Character then
				table.insert(ignore, p.Character)
			end
		end
		for _, name in { "NightBots", "NightBodies" } do
			local f = workspace:FindFirstChild(name)
			if f then
				table.insert(ignore, f)
			end
		end
		wallParams.FilterDescendantsInstances = ignore
		local hit = workspace:Raycast(focus, gap, wallParams)
		if hit then
			local keep = math.max(0.3, hit.Distance - 0.4)
			cam.CFrame = cam.CFrame.Rotation + (focus + gap.Unit * keep)
		end
	end)
	-- in or out: checked before Roblox's camera moves this frame
	RunService:BindToRenderStep("FirstPersonOut", Enum.RenderPriority.Camera.Value - 1, function()
		local out = wantOut()
		if out ~= isOut then
			setOut(out)
		end
		-- out behind you the mouse stays locked in the middle and turns the view, as in first
		-- person (Roblox's own camera would free it out there); a panel or Alt still frees it
		if isOut and not (unlocker.Visible or GuiService.MenuIsOpen or Cursor.needed()) then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		end
		if isOut then
			local c = player.Character
			local h = c and c:FindFirstChildOfClass("Humanoid")
			local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
			local n = player:GetAttribute("CrawlNormal")
			if h and r then
				-- CameraOffset is in the body's own space
				h.CameraOffset = if typeof(n) == "Vector3"
					then r.CFrame:VectorToObjectSpace(n * OFF_SURFACE)
					else Vector3.zero
			end
		end
	end)
	RunService:BindToRenderStep("FirstPersonBody", Enum.RenderPriority.Camera.Value + 1, function(dt)
		if isOut then
			Feel.rest()
			return
		end
		-- the camera up to your eye (controllers/Night/photos, "Aiming"): the tool in your hands stays
		-- hidden (the user's screenshot, 2026-11-29: it showed in the viewfinder before the held
		-- view's pose was taken)
		local character = player.Character
		local raised = player:GetAttribute("Aiming") == true
		local tool = if raised and character then character:FindFirstChildOfClass("Tool") else nil
		local holding = held ~= nil
		for part, ltm in parts do
			part.LocalTransparencyModifier = if (tool and part:IsDescendantOf(tool))
					or (holding and armWear[part])
				then 1
				else ltm
		end
		local head = character and character:FindFirstChild("Head") :: BasePart?
		local cam = workspace.CurrentCamera
		-- the view's lean into a turn, speed FOV and turn blur (FirstPerson/feel)
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and cam then
			Feel.step(dt, cam, root, raised)
		end
		if character and head and cam then
			local from, to = head.Position, cam.CFrame.Position
			local gap = to - from
			if gap.Magnitude > 0.01 then
				rayParams.FilterDescendantsInstances = { character }
				local hit = workspace:Raycast(from, gap + gap.Unit * WALL_GAP, rayParams)
				if hit then
					cam.CFrame = CFrame.new(hit.Position - gap.Unit * WALL_GAP) * cam.CFrame.Rotation
				end
			end
		end
	end)
	log:info("first person on")
end

return FirstPerson
