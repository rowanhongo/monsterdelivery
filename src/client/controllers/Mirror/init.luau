--!strict
-- Mirror  (client controller)  Skullduggery
--
-- OWNS: what you see in the Foyer mirror, on this screen (the user, 2026-11-24: in first
--   person you see your hands and legs; in the mirror you see your whole body).
-- HOW: the mirror is a glass window in the Foyer's south wall (services/Museum). Behind it,
--   this builds a mirror-image copy of the Foyer once, and keeps a mirror image of each
--   skeleton near the mirror. Nothing here exists on the server.
--   The room: each part is reflected through the wall's plane. A reflection flips
--   handedness, which a CFrame can't hold, so a part is drawn as the reflected rotation
--   times a flip of its own X axis; boxes are symmetric, so this is exact.
--   The skeletons: a FULL CLONE of the character, joints, Humanoid and clothes, standing
--   behind the glass (how Roblox mirror games do it, DevForum 2026-11). It has to be a real
--   character: Roblox only wraps 3D clothing round a real character's cages (a copy of loose
--   parts, or a ViewportFrame, shows it unwrapped or not at all). Each frame its root is the
--   real root reflected, and every joint copies the real body's pose from the OTHER side
--   (the left shoulder's move on the right shoulder), turned mirror-wise. A symmetric body
--   posed that way is its mirror image. Only a few asymmetric mesh details (a jacket
--   pocket) don't flip, which no Roblox mirror can do.
--   The clone ignores the real body's LocalTransparencyModifier, so first person never
--   hides your head in the mirror.
--   The modelled room: meshes can't be reflected by a CFrame (no mirror-handed CFrames), so
--   museum_rooms.py exports a reflected copy of the room (MuseumLayout.MirrorRoom), placed
--   here exactly as services/Museum places the room, plus a reflected copy of its lamps.
--   The room's lettering is copied onto the reflection too, readable, except the founders'
--   three plaques: HEAR, SPEAK, SEE in the room read RUN, RUN, RUN in the mirror (the user,
--   2026-11-24).
--   THE SCARES (MuseumLayout.MirrorSkull): look into the mirror and one of two things happens
--   in the reflection only: the Founder's marble head turns on its bust, stopping to face you
--   with red eyes and following you; or the three founders' portraits' eyes glow red. (The
--   top-hat peeker and the spinning Skull of the Month went, 2026-11-29: "the top hat skull and
--   the hand are part of the haunts... the mirror should only keep the founder and the
--   portraits": the peeker's bones are the haunts now, controllers/Night/haunts.) One roll per look: the first look always gets one, later looks
--   half the time ("if it's done it once, let it be a 50% chance"), and a look only ends once
--   you have looked away for a moment, so stepping back and forth doesn't set it off again and
--   again. The real room never moves.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Logger = require(ReplicatedStorage.Shared.util.Logger)
local OutlineLod = require(script.Parent.OutlineLod) :: any
local Layout = require(ReplicatedStorage.Shared.config.MuseumLayout)
local Areas = require(ReplicatedStorage.Shared.util.MuseumAreas)

local log = Logger.new("Mirror")

local NEAR = 70 -- studs in front of the mirror a skeleton must be to show in it
local KEEP: { [string]: boolean } =
	{ SpecialMesh = true, SurfaceAppearance = true, Decal = true, Texture = true }
-- removed from a skeleton's clone: it is posed by this script, never by its own
local STRIP: { [string]: boolean } =
	{ Script = true, LocalScript = true, ModuleScript = true, Sound = true }
local SKIP_STATIC = { "^Label_", "^MuseumSpawn$", "^MirrorGlass$", "^MirrorKeepBack$" }
-- signs that say something else in the mirror, and the ink they say it in
local MIRROR_WORDS: { [string]: string } =
	{ Sign_FounderHear = "RUN", Sign_FounderSpeak = "RUN", Sign_FounderSee = "RUN" }
local MIRROR_INK = Color3.fromHex("#8E1B1B") -- old dried red, on the brass

local Mirror = {}

type Joint = { src: Motor6D, img: Motor6D }
type Lamp = { src: Light | Beam, img: Light | Beam } -- switched together
type Body = { model: Model, root: BasePart, src: BasePart, joints: { Joint }, lamps: { Lamp } }

local z0 = 0 -- world Z of the mirror plane
local region = { x0 = 0, x1 = 0, z0 = 0, z1 = 0 } -- the Foyer, world studs
local world: Folder? = nil
-- what has been copied, by name and place: a part that streams out and back in (players go to
-- the lobby and back every round) comes back as a NEW instance, and mustn't be copied twice
local done: { [string]: boolean } = {}

local function key(part: BasePart): string
	local p = part.Position
	return string.format(
		"%s@%d,%d,%d",
		part.Name,
		math.round(p.X * 10),
		math.round(p.Y * 10),
		math.round(p.Z * 10)
	)
end
local images: { [Model]: Body? } = {}
local glassPos = Vector3.zero

-- how near, and how straight at it, you must look for the mirror's scares
local LOOK_DISTANCE = 45 -- studs from the glass
local LOOK_CONE = 28 -- degrees

-- the scares: a head that spins round to face you (the case skull, the Founder's bust), or the
-- portraits' eyes
local SKULL = Layout.MirrorSkull
type Spinner = {
	eyes: BasePart,
	glow: PointLight,
	pivot: Vector3,
	rest: { [BasePart]: CFrame }, -- each part relative to the pivot, unturned
	facing: Vector3, -- which way it looks at rest (flat)
}
type Eye = { part: BasePart, glow: PointLight }
local spinners: { [string]: Spinner } = {} -- "bust"
local portraitEyes: { Eye } = {}
local scare: string? = nil -- the one running this look: "bust" or "portraits"
local scareAt = 0 -- os.clock() it began
local spinAngle = 0 -- radians the spinning head is turned now
local lookFor = 0 -- seconds of this look at the mirror
local awayFor = 0 -- seconds since you last looked
local rolledThisLook = false
local scaredOnce = false

local function m(v: Vector3): Vector3
	return Vector3.new(v.X, v.Y, -v.Z)
end

local function reflect(cf: CFrame): CFrame
	local p = cf.Position
	return CFrame.fromMatrix(
		Vector3.new(p.X, p.Y, 2 * z0 - p.Z),
		m(-cf.XVector),
		m(cf.YVector),
		m(cf.ZVector)
	)
end

local function bare(part: BasePart): BasePart
	local c = part:Clone()
	for _, d in c:GetDescendants() do
		if not KEEP[d.ClassName] then
			d:Destroy()
		end
	end
	c.Anchored = true
	c.CanCollide = false
	c.CanQuery = false
	c.CanTouch = false
	return c
end

local function inRegion(p: Vector3): boolean
	return p.X >= region.x0 and p.X <= region.x1 and p.Z >= region.z0 and p.Z <= region.z1
end

-- the room ---------------------------------------------------------------------------------

local function addStatic(part: Instance)
	if not part:IsA("BasePart") or done[key(part)] or world == nil then
		return
	end
	if
		part.Transparency >= 1
		or not inRegion(part.Position)
		or math.abs(part.Position.Z - z0) < 0.7
	then
		return
	end
	for _, pattern in SKIP_STATIC do
		if string.match(part.Name, pattern) then
			return
		end
	end
	done[key(part)] = true
	local c = bare(part)
	c.CFrame = reflect(part.CFrame)
	c.Parent = world
end

-- the modelled room, reflected ---------------------------------------------------------------

-- a room's centre at floor level (where services/Museum puts its anchor)
local function roomCentre(roomName: string): Vector3
	for _, room in Layout.Rooms do
		if room.name == roomName then
			local b = room.box
			local S = Layout.Scale
			return Layout.Origin + Vector3.new((b[1] + b[3] / 2) * S, 0, (b[2] + b[4] / 2) * S)
		end
	end
	return Layout.Origin
end

-- the same placement services/Museum gives the room itself: its anchor on the room's centre at
-- floor level, turned 180 degrees (the Blender export arrives turned)
local function placeLikeRoom(copy: Model, roomName: string, anchorName: string): boolean
	local anchor = copy:FindFirstChild(anchorName, true)
	if anchor == nil or not anchor:IsA("BasePart") then
		return false
	end
	for _, room in Layout.Rooms do
		if room.name == roomName then
			local b = room.box
			local S = Layout.Scale
			local centre = Layout.Origin
				+ Vector3.new((b[1] + b[3] / 2) * S, 0, (b[2] + b[4] / 2) * S)
			local turn = CFrame.new(centre)
				* CFrame.Angles(0, math.pi, 0)
				* CFrame.new(-anchor.Position)
			copy:PivotTo(turn * copy:GetPivot())
			anchor:Destroy()
			return true
		end
	end
	return false
end

local function addMirrorRoom(museum: Instance)
	local cfg = Layout.MirrorRoom
	local store = ReplicatedStorage:FindFirstChild("Skullduggery")
	local rooms = store and store:FindFirstChild("Rooms")
	local src = rooms and rooms:FindFirstChild(cfg.model)
	if src == nil or not src:IsA("Model") or world == nil then
		log:warn("no reflected room for the mirror", { model = cfg.model })
		return
	end
	local copy = src:Clone()
	if not placeLikeRoom(copy, cfg.room, cfg.model .. "_Anchor") then
		log:warn("reflected room has no anchor", { model = cfg.model })
		return
	end
	for _, d in copy:GetDescendants() do
		if d:IsA("MeshPart") then
			d.TextureID = Layout.PaletteTexture
		end
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
		end
	end
	local spec = Layout.Modelled[cfg.room]
	for _, n in spec and spec.glow or {} do
		local g = copy:FindFirstChild(cfg.model .. "_" .. n)
		if g and g:IsA("MeshPart") then
			g.TextureID = ""
			g.Material = Enum.Material.Neon
			g.Color = Layout.ShadeColor
		end
	end
	local glassNames = spec and spec.glass or {}
	for _, n in glassNames do
		local g = copy:FindFirstChild(cfg.model .. "_" .. n)
		if g and g:IsA("BasePart") then
			g.Transparency = 0.75
		end
	end
	copy.Parent = world
	-- the heads that turn, which only the mirror's copy has as meshes of their own
	local function spinner(key: string, headName: string, eyesName: string, axis: Vector3?)
		local head = copy:FindFirstChild(cfg.model .. "_" .. headName)
		local eyes = copy:FindFirstChild(cfg.model .. "_" .. eyesName)
		if not (head and eyes and head:IsA("BasePart") and eyes:IsA("BasePart")) then
			log:warn("the reflected room is missing a head that turns", { head = headName })
			return
		end
		eyes.TextureID = ""
		eyes.Material = Enum.Material.Neon
		eyes.Color = SKULL.eyeColor
		eyes.Transparency = 1
		local glow = Instance.new("PointLight")
		glow.Color = SKULL.eyeColor
		glow.Range = SKULL.eyeRange
		glow.Brightness = 0
		glow.Shadows = false
		glow.Parent = eyes
		-- it turns about its own middle, or about the given upright (the bust's neck)
		local pivot = if axis then Vector3.new(axis.X, head.Position.Y, axis.Z) else head.Position
		local f = eyes.Position - pivot
		spinners[key] = {
			eyes = eyes,
			glow = glow,
			pivot = pivot,
			rest = {
				[head] = CFrame.new(pivot):ToObjectSpace(head.CFrame),
				[eyes] = CFrame.new(pivot):ToObjectSpace(eyes.CFrame),
			},
			facing = Vector3.new(f.X, 0, f.Z).Unit,
		}
	end
	-- the Skull of the Month no longer turns: its eye dots stay hidden
	local caseEyes = copy:FindFirstChild(cfg.model .. "_CaseEyes")
	if caseEyes and caseEyes:IsA("BasePart") then
		caseEyes.Transparency = 1
	end
	-- the bust's neck, as placed in the reflected room: Blender (x, y) -> world centre + (x, -y)
	local room = roomCentre(cfg.room)
	local neck = SKULL.bustNeck
	spinner("bust", "BustHead", "BustEyes", room + Vector3.new(neck[1], 0, -neck[2]))
	-- the founders' portraits' eyes: a red dot over each one's eye socket, at the reflected place
	for _, at in SKULL.portraitEyes do
		local real = room + Vector3.new(at[1], at[3], -at[2])
		local dot = Instance.new("Part")
		dot.Name = "PortraitEye"
		dot.Shape = Enum.PartType.Ball
		dot.Size = Vector3.one * SKULL.portraitEyeSize
		dot.Anchored = true
		dot.CanCollide = false
		dot.CanQuery = false
		dot.CanTouch = false
		dot.CastShadow = false
		dot.Material = Enum.Material.Neon
		dot.Color = SKULL.eyeColor
		dot.Transparency = 1
		dot.CFrame = reflect(CFrame.new(real))
		local glow = Instance.new("PointLight")
		glow.Color = SKULL.eyeColor
		glow.Range = SKULL.eyeRange
		glow.Brightness = 0
		glow.Shadows = false
		glow.Parent = dot
		dot.Parent = world
		table.insert(portraitEyes, { part = dot, glow = glow })
	end
	-- the room's lamps, reflected (lights are round, so a reflected position is all they need)
	task.spawn(function()
		local real = museum:WaitForChild(cfg.room, 600)
		if real == nil or world == nil then
			return
		end
		local function copy(d: Instance)
			if not d:IsA("BasePart") or done[key(d)] then
				return
			end
			if string.match(d.Name, "^Sign_") or string.match(d.Name, "^Light_") then
				done[key(d)] = true
			end
			-- the lettering: the panel goes to its reflected place, still facing out of its sign,
			-- but turned the readable way (a reflected word would read backwards)
			if d:IsA("BasePart") and string.match(d.Name, "^Sign_") then
				local c = d:Clone()
				local p = reflect(d.CFrame).Position
				c.CFrame = CFrame.lookAt(p, p + m(d.CFrame.LookVector), m(d.CFrame.UpVector))
				local words = MIRROR_WORDS[d.Name]
				if words then
					for _, t in c:GetDescendants() do
						if t:IsA("TextLabel") then
							t.Text = words
							t.TextColor3 = MIRROR_INK
						end
					end
				end
				c.Parent = world
			end
			if d:IsA("BasePart") and string.match(d.Name, "^Light_") then
				local c = d:Clone()
				c.CFrame = reflect(d.CFrame)
				for _, l in c:GetChildren() do
					if l:IsA("Light") then
						l.Shadows = false -- a reflection: its shadows aren't worth the frames
					end
				end
				c.Parent = world
			end
		end
		for _, d in real:GetChildren() do
			copy(d)
		end
		real.ChildAdded:Connect(copy) -- the rest as they stream in
	end)
end

-- the scares ------------------------------------------------------------------------------

local function turnHead(c: Spinner, angle: number)
	local at = CFrame.new(c.pivot) * CFrame.Angles(0, angle, 0)
	for part, rel in c.rest do
		part.CFrame = at * rel
	end
end

local function setEyes(eyes: BasePart, glow: PointLight, lit: number)
	eyes.Transparency = 1 - lit
	glow.Brightness = SKULL.eyeLight * lit
end

-- the turn (radians, about up) that faces it from its rest look toward `to`
local function angleToward(c: Spinner, to: Vector3): number
	local d = to - c.pivot
	d = Vector3.new(d.X, 0, d.Z)
	if d.Magnitude < 1e-3 then
		return 0
	end
	d = d.Unit
	return math.atan2(c.facing:Cross(d).Y, c.facing:Dot(d))
end

-- everything back as it was (nobody is looking)
local function endScare()
	for _, c in spinners do
		turnHead(c, 0)
		setEyes(c.eyes, c.glow, 0)
	end
	for _, e in portraitEyes do
		setEyes(e.part, e.glow, 0)
	end
	scare = nil
	spinAngle = 0
end

local function startScare()
	local choices = {}
	for key in spinners do
		table.insert(choices, key)
	end
	if #portraitEyes > 0 then
		table.insert(choices, "portraits")
	end
	if #choices == 0 then
		return
	end
	scare = choices[math.random(1, #choices)]
	scareAt = os.clock()
	spinAngle = 0
end

local function updateScares(dt: number, looking: boolean)
	if not looking then
		awayFor += dt
		if awayFor >= SKULL.lookAwaySeconds then
			-- this look is over: put it back, and the next look gets a new roll
			if scare then
				endScare()
			end
			lookFor = 0
			rolledThisLook = false
		end
		return -- a glance away holds it where it is
	end
	awayFor = 0
	lookFor += dt
	if not rolledThisLook and lookFor >= SKULL.lookSeconds then
		rolledThisLook = true
		if not scaredOnce or math.random() < SKULL.chance then
			scaredOnce = true
			startScare()
		end
	end
	if scare == nil then
		return
	end
	local t = (os.clock() - scareAt) / SKULL.spinSeconds
	local fade = SKULL.eyeFade / SKULL.spinSeconds
	if scare == "portraits" then
		local lit = math.clamp(t / fade, 0, 1)
		for _, e in portraitEyes do
			setEyes(e.part, e.glow, lit)
		end
		return
	end
	local c = spinners[scare]
	local cam = workspace.CurrentCamera
	if c == nil or cam == nil then
		return
	end
	local want = angleToward(c, cam.CFrame.Position)
	if t < 1 then
		-- whirling round, slowing to a stop on you
		local eased = 1 - (1 - t) ^ 3
		spinAngle = (want + 2 * math.pi * SKULL.turns) * eased
		setEyes(c.eyes, c.glow, math.clamp((t - (1 - fade)) / fade, 0, 1))
	else
		-- stopped: it keeps its eyes on you as you move
		local target = want + 2 * math.pi * SKULL.turns
		spinAngle += (target - spinAngle) * math.min(1, SKULL.followRate * dt)
		setEyes(c.eyes, c.glow, 1)
	end
	turnHead(c, spinAngle)
end

-- is this screen looking straight into the mirror, close enough to see it?
local function lookingAtMirror(): boolean
	local cam = workspace.CurrentCamera
	if cam == nil then
		return false
	end
	local eye = cam.CFrame.Position
	local to = glassPos - eye
	if not inRegion(eye) or eye.Z >= z0 or to.Magnitude > LOOK_DISTANCE then
		return false
	end
	return cam.CFrame.LookVector:Dot(to.Unit) > math.cos(math.rad(LOOK_CONE))
end

-- the skeletons ---------------------------------------------------------------------------

local function other(name: string): string
	if string.sub(name, 1, 4) == "Left" then
		return "Right" .. string.sub(name, 5)
	elseif string.sub(name, 1, 5) == "Right" then
		return "Left" .. string.sub(name, 6)
	end
	return name
end

-- a joint's pose turned mirror-wise across the body's own left-right axis (flip local X)
local function mirrorPose(t: CFrame): CFrame
	local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = t:GetComponents()
	return CFrame.new(-x, y, z, r00, -r01, -r02, -r10, r11, r12, -r20, r21, r22)
end

local function build(character: Model): Body?
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root == nil then
		return nil
	end
	local was = character.Archivable
	character.Archivable = true
	local model = character:Clone()
	character.Archivable = was
	if model == nil then
		return nil
	end
	model.Name = "" -- no name tag
	for _, d in model:GetDescendants() do
		if STRIP[d.ClassName] then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.LocalTransparencyModifier = 0
			-- an outline shell starts at its true thickness: the copy may have been taken while
			-- OutlineLod had it grown for a far camera (at spawn), and would keep that forever
			-- (the user, 2026-11-24: "the outline on my skull is so thick")
			local base = d:GetAttribute("OutlineBase")
			if typeof(base) == "Vector3" then
				d.Size = base
			end
		end
	end
	for _, h in model:GetDescendants() do
		if h:IsA("Highlight") and h.Name == "OutlineLodFar" then
			h:Destroy() -- the copy gets its own
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.EvaluateStateMachine = false -- a puppet: no standing up, falling or walking
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if animator then
			animator:Destroy()
		end
	end
	local imgRoot = model:FindFirstChild("HumanoidRootPart") :: BasePart
	imgRoot.Anchored = true
	-- every light the real body carries (the torch), paired with the copy's, so the
	-- reflection's torch switches on and off with yours
	local lamps: { Lamp } = {}
	for _, d in character:GetDescendants() do
		if d:IsA("Light") then
			local path = {}
			local at: Instance? = d
			while at and at ~= character do
				table.insert(path, 1, at.Name)
				at = at.Parent
			end
			local found: Instance? = model
			for _, name in path do
				found = found and found:FindFirstChild(name)
			end
			if found and found:IsA("Light") then
				table.insert(lamps, { src = d, img = found })
			end
		end
	end
	-- the torch's visible shaft (Beams, all with the same name): paired in order, which a
	-- clone keeps
	local srcBeams, imgBeams = {}, {}
	for _, d in character:GetDescendants() do
		if d:IsA("Beam") then
			table.insert(srcBeams, d)
		end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("Beam") then
			table.insert(imgBeams, d)
		end
	end
	if #srcBeams == #imgBeams then
		for k, b in srcBeams do
			table.insert(lamps, { src = b, img = imgBeams[k] })
		end
	end
	-- a held tool (the torch) goes in the OTHER hand, as in a real mirror: its grip weld
	-- moves to the twin hand, turned mirror-wise like the joints. The tool becomes a plain
	-- model so the copy's Humanoid never re-grips it to the right hand.
	for _, tool in model:GetChildren() do
		if tool:IsA("Tool") then
			local handle = tool:FindFirstChild("Handle")
			for _, hand in { "RightHand", "LeftHand" } do
				local part = model:FindFirstChild(hand)
				local grip = part and part:FindFirstChild(string.gsub(hand, "Hand", "Grip"))
				local twin = model:FindFirstChild(other(hand))
				if
					grip
					and grip:IsA("Weld")
					and grip.Part1 == handle
					and twin
					and twin:IsA("BasePart")
				then
					local w = Instance.new("Weld")
					w.Name = "MirrorGrip"
					w.Part0 = twin
					w.Part1 = handle :: BasePart
					w.C0 = mirrorPose(grip.C0)
					w.C1 = mirrorPose(grip.C1)
					grip:Destroy()
					w.Parent = handle
				end
			end
			local held = Instance.new("Model")
			held.Name = tool.Name
			for _, c in tool:GetChildren() do
				c.Parent = held
			end
			held.Parent = model
			tool:Destroy()
		end
	end
	-- the knife and revolver live outside the body (services/Night/hands: the "Arms" ObjectValue),
	-- so the copy gets its own, welded to the twin part and turned mirror-wise like the torch
	local ref = character:FindFirstChild("Arms")
	local arms = if ref and ref:IsA("ObjectValue") then ref.Value else nil
	local mine = model:FindFirstChild("Arms")
	if mine then
		mine:Destroy()
	end
	if arms then
		local was2 = arms.Archivable
		arms.Archivable = true
		local copy = arms:Clone()
		arms.Archivable = was2
		if copy then
			copy.Name = "Hands"
			for _, w in copy:GetDescendants() do
				if w:IsA("Weld") and w.Name == "Hold" and w.Part0 then
					local twin = model:FindFirstChild(other(w.Part0.Name))
					if twin and twin:IsA("BasePart") then
						w.Part0 = twin
						w.C0 = mirrorPose(w.C0)
					end
				end
			end
			copy.Parent = model
		end
	end
	-- pair each real joint with the clone's joint on the other side of the body
	local joints: { Joint } = {}
	for _, d in character:GetDescendants() do
		if d:IsA("Motor6D") and d.Part1 then
			local twinPart = model:FindFirstChild(other(d.Part1.Name), true)
			local twin = twinPart and twinPart:FindFirstChild(other(d.Name))
			if twin and twin:IsA("Motor6D") then
				table.insert(joints, { src = d, img = twin })
			end
		end
	end
	model.Parent = world
	OutlineLod.track(model) -- kept at the right pixel width for how far away it looks
	return { model = model, root = imgRoot, src = root, joints = joints, lamps = lamps }
end

local function drop(character: Model)
	local body = images[character]
	if body then
		body.model:Destroy()
	end
	images[character] = nil
end

local function track(character: Model)
	-- becoming a ghost (services/Night/ghosts recolours the bones): copied again, so the mirror
	-- shows the ghost (2026-12-06: "in the mirror, I don't look like the ghost")
	character:GetAttributeChangedSignal("Ghost"):Connect(function()
		drop(character)
	end)
	character.DescendantAdded:Connect(function(d)
		-- re-cloned next frame when the body or its clothes change (a hat put on, a bone
		-- swapped), not for sounds and effects coming and going
		if
			d:IsA("BasePart")
			or d:IsA("Accessory")
			or d:IsA("JointInstance")
			or d:IsA("WrapTarget")
		then
			drop(character)
		end
	end)
	character.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			drop(character)
		end
	end)
	-- and when something goes: the torch put away must leave the reflection too (the user,
	-- 2026-11-24: "even when the torch is not equipped, it's shining" in the mirror)
	character.DescendantRemoving:Connect(function(d)
		if d:IsA("BasePart") or d:IsA("Accessory") or d:IsA("Tool") then
			drop(character)
		end
	end)
end

local function watch(p: Player)
	if p.Character then
		track(p.Character)
	end
	p.CharacterAdded:Connect(track)
end

local function update(dt: number)
	updateScares(dt, lookingAtMirror())
	for _, p in Players:GetPlayers() do
		local character = p.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if character and root then
			-- in the Foyer itself, in front of the glass: the region's 2-stud margin reached into
			-- the Roman Baths next door, so a killer crawling there met their own reflection
			-- (2026-11-26). An invisible killer has no reflection either.
			local pos = root.Position
			local near = inRegion(pos)
				and Areas.at(pos) == "Foyer"
				and pos.Z < z0
				and z0 - pos.Z < NEAR
				and character:GetAttribute("Invisible") ~= true
				-- a ghost is seen only by ghosts, in the mirror too
				and (
					character:GetAttribute("Ghost") ~= true
					or Players.LocalPlayer:GetAttribute("Ghost") == true
				)
			if near then
				local body = images[character]
				if body == nil then
					body = build(character)
					images[character] = body
				end
				if body then
					body.root.CFrame = reflect(body.src.CFrame)
					for _, j in body.joints do
						-- the whole joint, not only the animation: scripts aim joints by C0
						-- too (the torch raises its arm toward where you look)
						j.img.C0 = mirrorPose(j.src.C0)
						j.img.C1 = mirrorPose(j.src.C1)
						j.img.Transform = mirrorPose(j.src.Transform)
					end
					for _, l in body.lamps do
						(l.img :: any).Enabled = (l.src :: any).Enabled
					end
				end
			elseif images[character] then
				drop(character)
			end
		end
	end
end

function Mirror.init() end

function Mirror.start()
	local mirrorCfg = Layout.Mirror
	if mirrorCfg == nil then
		return
	end
	-- players start in the lobby, far off, so the museum's glass only streams in once they are
	-- taken there: wait for it however long that is (a 60 s wait gave up and left no mirror)
	local museum = workspace:WaitForChild("Museum", 600)
	if museum == nil then
		log:warn("no museum")
		return
	end
	local glass = museum:FindFirstChild("MirrorGlass") :: BasePart?
	while glass == nil do -- looked for, not waited on: ChildAdded:Wait() misses one of a batch
		task.wait(0.5)
		glass = museum:FindFirstChild("MirrorGlass") :: BasePart?
	end
	z0 = glass.Position.Z
	glassPos = glass.Position
	for _, room in Layout.Rooms do
		if room.name == "Foyer" then
			local b = room.box
			local S, o = Layout.Scale, Layout.Origin
			region = {
				x0 = o.X + b[1] * S - 2,
				x1 = o.X + (b[1] + b[3]) * S + 2,
				z0 = o.Z + b[2] * S - 2,
				z1 = o.Z + (b[2] + b[4]) * S + 2,
			}
		end
	end
	local f = Instance.new("Folder")
	f.Name = "MirrorWorld" -- this screen only
	f.Parent = workspace
	world = f
	for _, d in museum:GetChildren() do
		addStatic(d)
	end
	museum.ChildAdded:Connect(addStatic) -- parts streaming in later
	addMirrorRoom(museum)

	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	RunService:BindToRenderStep("MirrorImages", Enum.RenderPriority.Camera.Value + 2, update)
	log:info("mirror ready", { plane = z0 })
end

return Mirror
