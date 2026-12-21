--!strict
-- TorchShaft  (client controller)  Skullduggery
--
-- OWNS: what a torch's light looks like, for every torch that is out and switched on (yours
--   and everyone else's), each frame.
--
-- THE LIGHT is the torch's own spotlights, nothing painted on: a wide main beam ("Shadow") and a
--   narrow bright core inside it ("Core"), both from services/Torch. A real light only brightens
--   what it lands on, rounds softly over every curve and edge, and stops at the first thing in
--   its way (it casts shadows). A painted spot used to go with it (see-through discs laid on the
--   faces the cone met): up close it covered what you lit with a white blob, it was cut square
--   at the edges of the blocks it lay on, and it could land behind a sign (the user,
--   2026-11-25: "the circles completely obstruct whatever I'm looking at... sharp squares and
--   rectangles... it should always look like the first screenshot"). With the real light made
--   brighter and the disc gone, the Long Gallery lit down its length looked like that screenshot
--   (checked in Play).
--
-- THE SHAFT. services/Torch draws it as flat Beams fanned around the beam's axis (Roblox has no
--   light in the air). Each plane is cut where its own edges first meet something: rays go down
--   both its edges and halfway out, the plane is shortened to the nearest, and it fades out
--   over its last SOFT_END studs. Cut all together to the middle ray only, the planes off the
--   middle ran on into the door, wall or column beside them, and their flat sides showed there
--   as hard lines and wedges. The far width shrinks to match the cone and the fade is cut, not
--   squeezed, so a short plane looks like the same shaft meeting a wall. A short shaft is
--   fainter overall (seen end-on it lies right over the lit spot).
--
-- YOUR OWN TORCH. A copy of the torch's lights on a part of this screen's own shines from the
--   lens down the shaft, turned to what the middle of your screen looks at (far off the turn is
--   too small to see), and the torch's own lights are turned down to nothing here: inside the
--   character its shadowed light lit nothing up close, even at 40 bright. Your own body casts no
--   shadow on this screen either (your hand and sleeve shadowed it). Light and shaft leave the
--   same point the same way, so whatever the shaft meets first is what gets lit ("I thought we
--   said that it should hit the first surface", the user, 2026-11-25, of a sign: the light used
--   to shine from in front of your eye at the middle of the screen, over a sign the shaft from
--   your hand went into). When what you look at is nearer than the lens (a wall right in
--   front of you), the shaft is hidden and the light shines from just in front of your eye.
--
-- OTHERS' TORCHES shine straight out of the lens. Their centre ray starts at the holder's head,
--   so with something nearer than the lens the lights (moved onto a LightFrom attachment on this
--   screen) are pulled back to just before it and the shaft is hidden.
--
-- SIGNS. A sign's card and words are a SurfaceGui on an invisible part, nothing solid behind
--   them, and Roblox's lights hardly brighten a SurfaceGui: with the painted spot gone, a sign
--   in the beam stayed dark (the Triceratops card, 2026-11-25). So each sign the beam reaches
--   (facing the torch, inside its cone and range, nothing in between) is lit by hand: its
--   LightInfluence eased toward 0, which shows it in its own full colours, as much as the cone
--   and the distance give, and back as the beam leaves it. Everyone's torches light them.
--
-- The rays stop on anything queryable except the torch's own holder, and anything solid even if
--   unseen (the greybox walls) or marked StopsLight (a modelled room's lightStops and signs),
--   except parts marked LightPasses: the stairs' invisible ramp, so the shaft reaches the steps
--   you see. Only see-through parts you can walk through let it pass.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local HeldView = require(script.Parent.Parent.ui.HeldView)

local TorchShaft = {}

local MIN_CHANGE = 0.15 -- studs: smaller changes in a plane's cut aren't redrawn
-- studs over which a cut plane fades out before what it meets: cut where it is still bright,
-- its flat sides showed as a hard star in the air (checked in Play, 2026-11-24)
local SOFT_END = 2
-- a short shaft is fainter the shorter it is, down to FAINTEST of its strength at no length,
-- full strength from CLOSE_FULL studs
local CLOSE_FULL = 12
local FAINTEST = 0.2
local SEE_THROUGH = 0.5 -- a part you walk through and this transparent doesn't stop it
local PULL = 0.4 -- studs the lights stand back from something nearer than the lens
local BACK_MOST = 4 -- studs behind the lens the centre ray may start (the head)
local AIM_REACH = 60 -- studs your view is looked down for what the light turns to
local AIM_MOST = math.rad(50) -- the most it turns away from straight out of the lens
local AIM_EASE = 20 -- per second: how fast the aim follows (no jump at a sign's edge)
local EYE_AHEAD = 1.5 -- studs in front of your eye your own torch's light shines from
-- CLOSE TO A SURFACE a real torch focuses: a small, much brighter patch (the user, 2026-11-25:
-- "if I get close to a surface, it would like kind of focus there... a more concentrated
-- light... if you do have to bring the circle, maybe just bring it back for when it's close to
-- the wall"). Roblox's lights can't: pressed up to a wall a spotlight's spot is a speck, on the
-- Long Gallery's walls a spotlight a few studs off lit nothing at all, and a point light by the
-- wall lit it evenly, never a patch (all tried side by side in Play). So your own torch draws
-- the focus: a soft warm glow of stacked see-through rings (the museum's lamp halos are made
-- the same way) lying flat on the one surface the beam's middle lands on, from FOCUS_FROM studs
-- away, fading in as you come closer. It is faint (FOCUS_RINGS at FOCUS_RING_SEE_THROUGH: about
-- a third opaque in the middle at most) and drawn at full colour, so it reads as light and
-- what is under it still shows; the painted spot it replaces was two thirds opaque and hid what
-- you lit. It is never cut square at an edge: rays to its rim check it lies on that surface,
-- and it fades by the share that runs off (a column's side, a frame's edge). The spotlights also
-- never stand nearer than FOCUS_BACK to what they shine on.
local FOCUS_BACK = 2.5
local FOCUS_FROM = 6
local FOCUS_RINGS = 14
local FOCUS_RING_SEE_THROUGH = 0.97
local FOCUS_COLOUR = Color3.fromRGB(255, 236, 200) -- the shaft's warm white
local FOCUS_LIFT = 0.06 -- studs off the surface (no flicker)
local FOCUS_RIM = 8 -- rays round its rim
-- of a plane's half-width, each side: where rays go down it ({ 1, 0.5 } cast ~100 rays a frame
-- for your own beam; with the camera out the game ran ~10 fps slower, all of it CPU: measured in
-- Play, 2026-11-29, the user: "the FPS drops like crazy... when I move")
local EDGE_SHARES = { 1 }
local OWN_EVERY = 2 -- frames between re-cutting your own shaft's planes (sooner on a sharp turn)
local OWN_TURN = math.cos(math.rad(4)) -- a turn this sharp since the last cut cuts again at once
local SIGNS_EVERY = 3 -- frames between relighting the signs the beams fall on
local OTHERS_EVERY = 3 -- frames between re-cutting someone else's shaft planes

type Plane = {
	beam: Beam,
	start: Attachment,
	startFull: CFrame, -- the start attachment as built
	finish: Attachment,
	full: CFrame, -- the end attachment as built
	width: number, -- Width1 as built
	fade: NumberSequence, -- Transparency as built
	-- in the lens's space: the way its width runs (a flat Beam's runs along its attachments'
	-- Y; checked in Play)
	side: Vector3,
	spread: number, -- half its width per stud of length
	cut: number, -- its length now
	want: number, -- its length this frame
}
type Shaft = {
	lens: BasePart,
	planes: { Plane },
	length: number,
	range: number, -- how far the main light reaches
	strength: number, -- the shaft's strength now (fainter short)
	hidden: boolean, -- the shaft hidden (something nearer than the lens)
	from: Attachment, -- where the lights shine from (pulled back close up)
	pulled: number, -- how far back along the lens's Z it is now
	aim: CFrame, -- the shaft's turn in the lens's space (your own torch, toward its aim)
	aimDistance: number, -- eased: how far down your view the light aims
	mirror: Part?, -- your own torch: where its copied lights shine from
	copies: { [SpotLight]: SpotLight }, -- the torch's lights -> their copies
	focus: Part?, -- your own torch: the close-up glow (FOCUS_FROM says why)
	lensInView: Vector3?, -- your own torch: where its lens sits in the view (see aimOwn)
	viewLook: Vector3?, -- the view's direction last frame
	focusRings: { Frame },
	focusShown: number, -- its strength now
	frame: number,
	-- your own held camera's beam: its planes' attachments moved onto this part of this screen's
	-- own, set each frame where the held copy's lens is (ui/HeldView)
	host: Part?,
	outer: number, -- the main light's half-angle, radians
	inner: number, -- the core's half-angle: full strength inside it
}

local shafts: { [BasePart]: Shaft } = {}

local SIGN_MOST = 0.85 -- the most of a sign's LightInfluence the beam takes away
local SIGN_EASE = 10 -- per second: how fast a sign brightens and dims
local SIGN_NEAR = 0.4 -- studs: a ray reaching this close to a sign reaches it (its light stop)
type Sign = { gui: SurfaceGui, part: BasePart, base: number, lit: number }
local signs: { Sign } = {}
-- a light this frame, for the signs
type Lamp = { shaft: Shaft, o: Vector3, d: Vector3 }

-- the fade as built, kept from 0 to `share` of the length and stretched over the whole beam,
-- then faded out over the last `soft` of it, all of it at `strength` of its opacity
local function cutFade(
	fade: NumberSequence,
	share: number,
	soft: number,
	strength: number
): NumberSequence
	local kps = fade.Keypoints
	local function at(t: number): number
		for i = 1, #kps - 1 do
			local a, b = kps[i], kps[i + 1]
			if t <= b.Time then
				local f = (t - a.Time) / math.max(b.Time - a.Time, 1e-6)
				return a.Value + (b.Value - a.Value) * f
			end
		end
		return kps[#kps].Value
	end
	local fadeFrom = 1 - soft -- of the cut plane
	local out = { NumberSequenceKeypoint.new(0, kps[1].Value) }
	for i = 2, #kps do
		local t = kps[i].Time / share
		if t < fadeFrom then
			table.insert(out, NumberSequenceKeypoint.new(t, kps[i].Value))
		end
	end
	table.insert(out, NumberSequenceKeypoint.new(fadeFrom, at(share * fadeFrom)))
	table.insert(out, NumberSequenceKeypoint.new(1, 1))
	for i, k in out do
		out[i] = NumberSequenceKeypoint.new(k.Time, 1 - (1 - k.Value) * strength)
	end
	return NumberSequence.new(out)
end

local function adopt(lens: BasePart)
	if shafts[lens] then
		return
	end
	local planes: { Plane } = {}
	local length = 0
	for _, b in lens:GetChildren() do
		if b:IsA("Beam") and b.Name == "Shaft" and b.Attachment1 then
			local finish = b.Attachment1 :: Attachment
			local start = b.Attachment0 :: Attachment
			local long = finish.Position.Z - start.Position.Z
			length = math.max(length, finish.Position.Z)
			table.insert(planes, {
				beam = b,
				start = start,
				startFull = start.CFrame,
				finish = finish,
				full = finish.CFrame,
				width = b.Width1,
				fade = b.Transparency,
				side = start.CFrame.YVector,
				spread = b.Width1 / 2 / math.max(long, 1e-3),
				cut = -1, -- drawn on the first frame
				want = finish.Position.Z,
			})
		end
	end
	local main = lens:FindFirstChildOfClass("SpotLight")
	local core: SpotLight? = nil
	for _, l in lens:GetChildren() do
		if l:IsA("SpotLight") and l.Name == "Shadow" then
			main = l -- the torch's main beam (services/Torch)
		elseif l:IsA("SpotLight") and l.Name == "Core" then
			core = l
		end
	end
	if #planes == 0 or length <= 0 or main == nil then
		return
	end
	-- the lights on an attachment of this screen's own, so they can be pulled back close up
	-- (the server still switches the same lights on and off)
	local from = Instance.new("Attachment")
	from.Name = "LightFrom"
	from.Parent = lens
	for _, l in lens:GetChildren() do
		if l:IsA("SpotLight") then
			l.Parent = from
		end
	end
	shafts[lens] = {
		lens = lens,
		planes = planes,
		length = length,
		range = main.Range,
		strength = -1,
		hidden = false,
		from = from,
		pulled = 0,
		aim = CFrame.identity,
		aimDistance = AIM_REACH,
		mirror = nil,
		copies = {},
		focus = nil,
		lensInView = nil,
		viewLook = nil,
		focusRings = {},
		focusShown = -1,
		host = nil,
		frame = 0,
		outer = math.rad(main.Angle / 2),
		inner = math.rad((if core then core.Angle else main.Angle * 0.45) / 2),
	}
	lens.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			local s = shafts[lens]
			shafts[lens] = nil
			if s and s.mirror then
				s.mirror:Destroy()
			end
			if s and s.focus then
				s.focus:Destroy()
			end
			if s and s.host then
				s.host:Destroy()
			end
		end
	end)
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

type Hit = { distance: number, at: Vector3, normal: Vector3 }

-- where a ray from `from` lands within `reach`, or nil
local function cast(s: Shaft, dir: Vector3, from: Vector3, reach: number): Hit?
	local lens = s.lens
	local holder = lens:FindFirstAncestorOfClass("Model") or lens
	local skip: { Instance } = { holder }
	local left = reach
	for _ = 1, 6 do
		params.FilterDescendantsInstances = skip
		local hit = workspace:Raycast(from, dir * left, params)
		if hit == nil then
			return nil
		end
		local part = hit.Instance
		local stops = (
			part.CanCollide
			or part.Transparency < SEE_THROUGH
			or part:GetAttribute("StopsLight") == true
		) and part:GetAttribute("LightPasses") ~= true
		if stops then
			return { distance = reach - left + hit.Distance, at = hit.Position, normal = hit.Normal }
		end
		table.insert(skip, part)
		left -= hit.Distance
		from = hit.Position
	end
	return nil
end

-- the museum's signs (SurfaceGuis that take light), as they stream in
local function watchSigns()
	local museum = workspace:WaitForChild("Museum", 120)
	if museum == nil then
		return
	end
	local function add(d: Instance)
		local part = d.Parent
		if d:IsA("SurfaceGui") and d.LightInfluence > 0 and part and part:IsA("BasePart") then
			table.insert(signs, { gui = d, part = part, base = d.LightInfluence, lit = 0 })
		end
	end
	for _, d in museum:GetDescendants() do
		add(d)
	end
	museum.DescendantAdded:Connect(add)
end

-- each sign as lit as the brightest beam on it gives (see the header)
local function lightSigns(lamps: { Lamp }, dt: number)
	local ease = 1 - math.exp(-dt * SIGN_EASE)
	for i = #signs, 1, -1 do
		local sign = signs[i]
		local gui, part = sign.gui, sign.part
		if gui.Parent ~= part or part.Parent == nil then
			table.remove(signs, i)
			continue
		end
		local want = 0
		if #lamps > 0 then
			local at = part.Position
			local n = part.CFrame:VectorToWorldSpace(Vector3.FromNormalId(gui.Face))
			local radius = part.Size.Magnitude / 2
			for _, lamp in lamps do
				local s = lamp.shaft
				local to = at - lamp.o
				local dist = to.Magnitude
				if dist > 0.05 and dist < s.range and to:Dot(n) < 0 then
					local off = math.acos(math.clamp(to.Unit:Dot(lamp.d), -1, 1))
						- math.atan(radius / dist)
					local cone = 1 - math.clamp((off - s.inner) / (s.outer - s.inner), 0, 1)
					local reach = math.clamp(1.6 * (1 - dist / s.range), 0, 1)
					if cone * reach > want then
						local hit = cast(s, to.Unit, lamp.o, dist)
						if hit == nil or hit.distance >= dist - SIGN_NEAR - radius then
							want = cone * reach
						end
					end
				end
			end
		end
		if math.abs(want - sign.lit) > 0.002 then
			sign.lit += (want - sign.lit) * ease
			gui.LightInfluence = sign.base * (1 - SIGN_MOST * sign.lit)
		end
	end
end

-- each plane's length: no further than `most`, and short of where its edges (rays down them
-- from `origin`, turned by `frame`) first meet something
local function cutPlanes(s: Shaft, origin: Vector3, frame: CFrame, most: number)
	local axis = frame.ZVector
	for _, p in s.planes do
		local c = most
		for _, sign in { 1, -1 } do
			for _, k in EDGE_SHARES do
				local dir =
					frame:VectorToWorldSpace(Vector3.zAxis + p.side * (p.spread * k * sign)).Unit
				local along = dir:Dot(axis)
				local hit = cast(s, dir, origin, c / along + 0.5)
				if hit then
					c = math.min(c, hit.distance * along)
				end
			end
		end
		p.want = math.max(c, 0.3)
	end
end

-- the planes drawn to their lengths (only those that changed, unless `all`)
local function apply(s: Shaft, strength: number, hidden: boolean, all: boolean)
	s.strength = strength
	s.hidden = hidden
	local shown = if hidden then 0 else strength
	for _, p in s.planes do
		if all or math.abs(p.want - p.cut) >= MIN_CHANGE then
			local cut = p.want
			p.cut = cut
			local share = math.min(cut / s.length, 1)
			-- the same turn about the axis, shortened along it, all turned to the aim
			p.start.CFrame = s.aim * p.startFull
			p.finish.CFrame = s.aim * CFrame.new(0, 0, cut) * p.full.Rotation
			p.beam.Width1 = p.beam.Width0 + (p.width - p.beam.Width0) * share
			p.beam.Transparency = cutFade(p.fade, share, math.min(SOFT_END / cut, 0.5), shown)
		end
	end
end

-- WHERE YOUR OWN LENS SHOWS: in your hands (the held view), or, with the camera up to your eye
-- (the viewfinder, the "Aiming" attribute: controllers/Night/photos), at your eye: a little under
-- the middle of the view, pointing where you look (the user's screenshot, 2026-11-29: through the
-- viewfinder the beam still came from the hidden camera low on the right). The light faces +Z.
local EYE_LENS = CFrame.new(0, -0.6, -0.5) * CFrame.Angles(0, math.pi, 0)
local function lensPlace(lens: BasePart): CFrame
	if Players.LocalPlayer:GetAttribute("Aiming") == true then
		return workspace.CurrentCamera.CFrame * EYE_LENS
	end
	return HeldView.place(lens)
end

-- your own camera drawn in your hands, or up to your eye
local function heldOrRaised(lens: BasePart): boolean
	return HeldView.holds(lens) or Players.LocalPlayer:GetAttribute("Aiming") == true
end

-- YOUR OWN BEAM ON THE HELD CAMERA (the user, 2026-11-27: "when I do a quick turn, why isn't it
-- moving with my camera"). Hung on the real (hidden) lens and moved across each frame, the beam
-- still trailed: the real arm is also moved after this step. So while the held view draws your
-- camera, the beam's planes hang on an anchored part of this screen's own, put each frame exactly
-- where the copy's lens is; nothing else moves it. Back on the real lens when the copy goes.
local function holdBeam(s: Shaft, held: boolean)
	local first = s.planes[1]
	if held then
		local host = s.host
		if host == nil then
			local h = Instance.new("Part")
			h.Name = "HeldBeam"
			h.Anchored = true
			h.CanCollide = false
			h.CanQuery = false
			h.CanTouch = false
			h.CastShadow = false
			h.Transparency = 1
			h.Size = Vector3.new(0.05, 0.05, 0.05)
			h.Parent = workspace.CurrentCamera
			s.host = h
			host = h
		end
		local part = host :: Part
		part.CFrame = lensPlace(s.lens)
		if first.start.Parent ~= part then
			for _, p in s.planes do
				p.start.Parent = part
				p.finish.Parent = part
			end
		end
	elseif s.host and first.start.Parent == s.host then
		for _, p in s.planes do
			p.start.Parent = s.lens
			p.finish.Parent = s.lens
		end
	end
end

local function lightsOff(s: Shaft)
	for _, copy in s.copies do
		copy.Enabled = false
	end
	local focus = s.focus
	if focus then
		(focus:FindFirstChildOfClass("SurfaceGui") :: SurfaceGui).Enabled = false
	end
end

-- your own torch's lights, copied onto a part of this screen's own (see the header); the torch's
-- own are turned down to nothing here, and the server still switches them on and off
local function mirrorOf(s: Shaft): Part
	local mirror = s.mirror
	if mirror then
		return mirror
	end
	local part = Instance.new("Part")
	part.Name = "TorchLight"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(0.1, 0.1, 0.1)
	for _, l in s.from:GetChildren() do
		if l:IsA("SpotLight") then
			local copy = l:Clone()
			copy.Parent = part
			s.copies[l] = copy
			l.Brightness = 0
		end
	end
	part.Parent = workspace
	s.mirror = part
	-- the close-up glow (FOCUS_FROM says why): its Front face, where the rings are, faces out
	local spot = Instance.new("Part")
	spot.Name = "TorchFocus"
	spot.Anchored = true
	spot.CanCollide = false
	spot.CanQuery = false
	spot.CanTouch = false
	spot.CastShadow = false
	spot.Transparency = 1
	spot.Size = Vector3.new(1, 1, 0.05)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0
	gui.Brightness = 1.3
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(200, 200)
	gui.Enabled = false
	for k = 1, FOCUS_RINGS do
		local ring = Instance.new("Frame")
		local share = 1 - (k - 1) / FOCUS_RINGS * 0.85
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Position = UDim2.fromScale(0.5, 0.5)
		ring.Size = UDim2.fromScale(share, share)
		ring.BackgroundColor3 = FOCUS_COLOUR
		ring.BackgroundTransparency = 1
		ring.BorderSizePixel = 0
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = ring
		ring.Parent = gui
		table.insert(s.focusRings, ring)
	end
	gui.Parent = spot
	spot.Parent = workspace.CurrentCamera -- this screen's own
	s.focus = spot
	-- your own body casts no shadow here (see the header), now and as clothes are put on
	local character = Players.LocalPlayer.Character
	if character then
		local function unshadow(d: Instance)
			if d:IsA("BasePart") then
				d.CastShadow = false
			end
		end
		for _, d in character:GetDescendants() do
			unshadow(d)
		end
		character.DescendantAdded:Connect(unshadow)
	end
	return part
end

-- the close-up glow where the beam's middle lands (FOCUS_FROM says why); nil: none
local function drawFocus(s: Shaft, lands: Hit?, at: Vector3, dir: Vector3)
	local spot = s.focus
	if spot == nil then
		return
	end
	local gui = spot:FindFirstChildOfClass("SurfaceGui") :: SurfaceGui
	if lands == nil or lands.normal:Dot(-dir) < 0.3 then
		gui.Enabled = false
		return
	end
	local n = lands.normal
	local near = lands.distance
	local radius = 0.45 + near * 0.15
	-- on that surface all round its rim, or fading by the share that runs off it
	local u = n:Cross(if math.abs(n.Y) < 0.9 then Vector3.yAxis else Vector3.xAxis).Unit
	local v = n:Cross(u)
	local landed = 0
	for k = 0, FOCUS_RIM - 1 do
		local a = k / FOCUS_RIM * math.pi * 2
		local rim = lands.at + (u * math.cos(a) + v * math.sin(a)) * radius * 0.8
		local to = rim - at
		local hit = cast(s, to.Unit, at, to.Magnitude + 0.5)
		if hit and math.abs((hit.at - lands.at):Dot(n)) < 0.15 then
			landed += 1
		end
	end
	local strength = (1 - near / FOCUS_FROM) * landed / FOCUS_RIM
	if strength < 0.03 then
		gui.Enabled = false
		return
	end
	local out = lands.at + n * FOCUS_LIFT
	spot.Size = Vector3.new(radius * 2, radius * 2, 0.05)
	spot.CFrame = CFrame.lookAt(out, out + n) -- Front (-Z, the rings) faces out of the surface
	if math.abs(strength - s.focusShown) >= 0.02 then
		s.focusShown = strength
		for _, ring in s.focusRings do
			ring.BackgroundTransparency = 1 - (1 - FOCUS_RING_SEE_THROUGH) * strength
		end
	end
	gui.Enabled = true
end

-- your own torch this frame: its light aimed, and the shaft's turn and centre length (nil:
-- nothing in reach; 0: the aimed point is nearer than the lens)
local function aimOwn(s: Shaft, dt: number): (CFrame, number?, Vector3, Vector3)
	-- HELD IN THE VIEW (controllers/FirstPerson's held view): the light goes straight out of the
	-- camera you see, this frame, like a real camera's light (the user, 2026-11-27: turned toward
	-- the middle of the view it was "too angled" and drifted left; read a frame late it trailed
	-- every swing)
	if heldOrRaised(s.lens) then
		local cf = lensPlace(s.lens)
		local dir = cf.ZVector -- the light faces +Z
		local at = cf.Position
		local hit = cast(s, dir, at, s.range)
		local lands = cast(s, dir, at, FOCUS_FROM)
		local near = if lands then lands.distance else FOCUS_FROM
		local from = at - dir * math.max(FOCUS_BACK - near, 0)
		mirrorOf(s).CFrame = CFrame.lookAt(from, from - dir)
		local on = false
		for l, copy in s.copies do
			copy.Enabled = l.Enabled
			on = on or l.Enabled
		end
		drawFocus(s, if on then lands else nil, at, dir)
		s.viewLook = nil
		return CFrame.identity, if hit then hit.distance else nil, from, dir
	end
	local lensCf = s.lens.CFrame
	local view = workspace.CurrentCamera.CFrame
	local look = view.LookVector
	-- the light leaves where the lens is in the view THIS frame: the arm is held fixed in the
	-- view (controllers/FirstPerson holds the arm to it), but a pose set on a joint only moves the torch on Roblox's
	-- next update, so the torch's own position trailed a turning view by a frame or more (5 to
	-- 17 degrees, sweeping up at 60 a second) and the lit patch with it ("I definitely notice
	-- some lag between when I move the torch and the lighting surface", the user, 2026-11-25).
	-- Where the lens sits in the view is taken again whenever the view holds still.
	local was = s.viewLook
	if s.lensInView == nil or (was and was:Dot(look) > 0.99995) then
		s.lensInView = view:PointToObjectSpace(lensCf.Position)
	end
	s.viewLook = look
	local lensAt = view:PointToWorldSpace(s.lensInView :: Vector3)
	local seen = cast(s, look, view.Position, AIM_REACH)
	local want = if seen then seen.distance else AIM_REACH
	local ease = 1 - math.exp(-dt * AIM_EASE)
	s.aimDistance += (want - s.aimDistance) * ease
	local target = view.Position + look * math.min(s.aimDistance, want)
	-- close up: from just in front of your eye, at what you look at
	local at = view.Position + look * math.clamp(want - PULL, 0.3, EYE_AHEAD)
	local dir = look
	local aim = CFrame.identity
	local t: number? = 0
	if want - (lensAt - view.Position):Dot(look) > PULL then
		local to = target - lensCf.Position
		local towards = lensCf:VectorToObjectSpace(to.Unit)
		local axis = Vector3.zAxis:Cross(towards)
		if axis.Magnitude > 1e-4 then
			local turn = math.min(math.acos(math.clamp(towards.Z, -1, 1)), AIM_MOST)
			aim = CFrame.fromAxisAngle(axis.Unit, turn)
		end
		local along = lensCf:VectorToWorldSpace(aim.ZVector)
		local shaftHit = cast(s, along, lensCf.Position, s.range)
		t = if shaftHit then shaftHit.distance else nil
		-- from the lens, at the aimed point
		at = lensAt
		dir = (target - lensAt).Unit
	end
	-- focused close to a surface (FOCUS_BACK says why)
	local lands = cast(s, dir, at, FOCUS_FROM)
	local near = if lands then lands.distance else FOCUS_FROM
	local from = at - dir * math.max(FOCUS_BACK - near, 0)
	-- not eased: the light turns with the torch the same frame (eased, it trailed the torch
	-- turning up to the ceiling; the user, 2026-11-25)
	mirrorOf(s).CFrame = CFrame.lookAt(from, from - dir) -- +Z (the lights' face) down `dir`
	local on = false
	for l, copy in s.copies do
		copy.Enabled = l.Enabled
		on = on or l.Enabled
	end
	drawFocus(s, if on then lands else nil, at, dir)
	return aim, t, from, dir
end

-- someone else's torch this frame: the lights pulled back before anything nearer than the lens;
-- the shaft's centre length from the lens (nil: nothing in reach; < 0.3: hidden)
local function aimOther(s: Shaft): number?
	local lens = s.lens
	local dir = lens.CFrame.ZVector -- the light faces +Z
	local holder = lens:FindFirstAncestorOfClass("Model")
	local head = holder and holder:FindFirstChild("Head")
	local back = if head and head:IsA("BasePart")
		then math.clamp((lens.Position - head.Position):Dot(dir), 0, BACK_MOST)
		else 0
	local hit = cast(s, dir, lens.Position - dir * back, s.range + back)
	local t = if hit then hit.distance - back else nil -- from the lens (< 0: behind it)
	local pulled = if t then math.clamp(t - PULL, -back, 0) else 0
	if math.abs(pulled - s.pulled) >= 0.02 then
		s.pulled = pulled
		s.from.CFrame = CFrame.new(0, 0, pulled)
	end
	return t
end

function TorchShaft.init() end

function TorchShaft.start()
	-- a torch is only out in someone's hand: look through the characters for shafts twice a
	-- second; each frame only touches those already found
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				local character = player.Character
				if character then
					for _, d in character:GetDescendants() do
						if
							d:IsA("Beam")
							and d.Name == "Shaft"
							and d.Parent
							and d.Parent:IsA("BasePart")
						then
							adopt(d.Parent :: BasePart)
						end
					end
				end
			end
			task.wait(0.5)
		end
	end)
	task.spawn(watchSigns)
	-- right after controllers/FirstPerson poses the torch arm (Camera + 3), so the light and the
	-- shaft leave the lens where it is this frame, not where it was the frame before
	local signsDt, signsFrame = 0, 0
	RunService:BindToRenderStep("TorchShaft", Enum.RenderPriority.Camera.Value + 4, function(dt)
		local lamps: { Lamp } = {}
		for _, s in shafts do
			-- out in a hand (not put away in the backpack) and switched on
			if not (s.planes[1].beam.Enabled and s.lens:IsDescendantOf(workspace)) then
				lightsOff(s)
				continue
			end
			s.frame += 1
			local holder = s.lens:FindFirstAncestorOfClass("Model")
			local own = holder ~= nil and holder == Players.LocalPlayer.Character
			local aim: CFrame, t: number?
			local held = own and heldOrRaised(s.lens)
			holdBeam(s, held)
			if own then
				local at, dir
				aim, t, at, dir = aimOwn(s, dt)
				table.insert(lamps, { shaft = s, o = at, d = dir })
			else
				aim, t = CFrame.identity, aimOther(s)
				local dir = s.lens.CFrame.ZVector
				table.insert(lamps, { shaft = s, o = s.lens.Position + dir * s.pulled, d = dir })
			end
			local turned = aim.ZVector:Dot(s.aim.ZVector) < 0.99999
			s.aim = aim
			local hidden = t ~= nil and t < 0.3
			local centre = math.max(if t then math.min(t, s.length) else s.length, 0.3)
			local from = if held then lensPlace(s.lens) else s.lens.CFrame * aim
			local lastCut = (s :: any).cutLook :: Vector3?
			local due = if own
				then s.frame % OWN_EVERY == 0
					or lastCut == nil
					or from.LookVector:Dot(lastCut) < OWN_TURN
				else turned or s.frame % OTHERS_EVERY == 0
			if not hidden and due then
				(s :: any).cutLook = from.LookVector
				cutPlanes(s, from.Position, from, centre)
			end
			local strength = FAINTEST + (1 - FAINTEST) * math.min(centre / CLOSE_FULL, 1)
			-- your own every frame: its planes hang off the real (hidden) lens and are moved to the
			-- held copy each frame, so none may be left where it was
			local all = own
				or turned
				or hidden ~= s.hidden
				or math.abs(strength - s.strength) >= 0.03
			apply(s, if all then strength else s.strength, hidden, all)
		end
		signsDt += dt
		signsFrame += 1
		if signsFrame % SIGNS_EVERY == 0 then
			lightSigns(lamps, signsDt)
			signsDt = 0
		end
	end)
end

return TorchShaft
