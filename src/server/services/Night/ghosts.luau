--!strict
-- Night/ghosts  (server)  Skullduggery
--
-- THE DEAD STAY ON THE TOUR AS GHOSTS (the user, 2026-12-05: "spectators can be skeleton ghosts
-- floating around and they can vote on stuff like who will be the next victim and who is the
-- murderer, which can only be voted once, to give them something to do").
--   * A dead player's own body becomes their ghost where it fell: pale blue glowing bones, faded
--     clothes, a wisp of mist under it (2026-12-06 night). It floats above the guests' heads
--     (controllers/Night/ghost flies it), passes through everything and drops its knife and
--     revolver. Only other ghosts see it (the player attribute "Ghost"; each screen hides ghosts,
--     and their mist, from the living).
--   * GHOSTS HAVE THEIR OWN CHAT: what a ghost says reaches ghosts only (TextChatService's
--     ShouldDeliverCallback on every channel); the living's chat reaches everyone.
--   * BETS: before each blackout a ghost may call who dies next, and once a tour name the murderer
--     (`NightBet`). Right calls pay doubloons at the end (config/Night.Pay). Each ghost hears at
--     once how its call went ("betRight", "betWrong"), and every ghost sees how many ghosts called
--     each guest ("betCrowd"), so calling the next victim is a game the ghosts play together.

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local TextChatService = game:GetService("TextChatService")

local Config = require(ReplicatedStorage.Shared.config.Night)
local Net = require(ReplicatedStorage.Shared.net)
local State = require(script.Parent.state)
local Hands = require(script.Parent.hands)
local AntiCheat = require(script.Parent.Parent.AntiCheat)
local Analytics = require(script.Parent.Parent.Analytics) :: any

local Ghosts = {}

-- A GHOST TOUCHES NOTHING: its own collision group, collidable with no other. CanCollide = false
-- alone wasn't enough: a Humanoid switches it back on for its root, torso and head every step, so
-- ghosts stood on roofs and the tops of the solid blocks and stuck there (the user, 2026-12-10:
-- "you can get stuck on the roofs and stuff"). The floor under it is the screen's to keep
-- (controllers/Night/ghost).
local GROUP = "Ghosts"
local function ghostGroup()
	if not PhysicsService:IsCollisionGroupRegistered(GROUP) then
		PhysicsService:RegisterCollisionGroup(GROUP)
	end
	for _, g in PhysicsService:GetRegisteredCollisionGroups() do
		PhysicsService:CollisionGroupSetCollidable(GROUP, g.name, false)
	end
end

-- this tour's bets: ghost id -> who they think dies in the next blackout; and who's the murderer
local victimBets: { [string]: string } = {}
local murdererBets: { [string]: string } = {}
local toldMurderer = false -- the ghosts who named the murderer have been told
-- right calls so far: ghost id -> how many victims they called right
Ghosts.rightVictims = {} :: { [string]: number }

local function isGhost(player: Player?): boolean
	return player ~= nil and player:GetAttribute("Ghost") == true
end

-- A BODY TAKES THE GHOST'S LOOK, touches nothing and trails its mist (off: each ghost's screen
-- turns it on, so the living never see it). Returns its root and its mass.
local function dress(m: Model): (BasePart?, number)
	ghostGroup() -- (again each time: a group registered since is shut out too)
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	local mass = 0
	local pale = Color3.fromHex(Config.Ghost.colour)
	local edge = Color3.fromHex(Config.Ghost.edge)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = GROUP
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			mass += d:GetMass()
			-- THE GHOST'S LOOK: glowing pale bones, pale-blue outlines, its clothes faded
			if d:FindFirstAncestorOfClass("Accessory") then
				d.Transparency = math.max(d.Transparency, 0.4)
			elseif string.find(d.Name, "Outline", 1, true) then
				d.Color = edge
			elseif
				d.Name ~= "HumanoidRootPart"
				and d.Name ~= "EyeGlow"
				and d.Name ~= "SocketsDark"
			then
				d.Color = pale
				d.Material = Enum.Material.Neon
			end
		end
	end
	if root then
		local mist = Instance.new("ParticleEmitter")
		mist.Name = "GhostMist"
		mist.Enabled = false
		mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
		mist.Color = ColorSequence.new(pale)
		mist.LightEmission = 0.4
		mist.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.6),
			NumberSequenceKeypoint.new(1, 1),
		})
		mist.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.6),
			NumberSequenceKeypoint.new(1, 0.3),
		})
		mist.Lifetime = NumberRange.new(0.9, 1.4)
		mist.Rate = 12
		mist.Speed = NumberRange.new(1.5, 3)
		mist.SpreadAngle = Vector2.new(18, 18)
		mist.EmissionDirection = Enum.NormalId.Bottom
		mist.Rotation = NumberRange.new(0, 360)
		mist.RotSpeed = NumberRange.new(-30, 30)
		mist.Parent = root
	end
	local h = m:FindFirstChildOfClass("Humanoid")
	if h then
		h.PlatformStand = true
	end
	return root, mass
end

-- `p` (dead) becomes a ghost: their own body, floating where it fell
function Ghosts.make(p: State.Participant)
	local m = p.model
	local pl = p.player
	if m == nil or pl == nil then
		return
	end
	Hands.drop(m)
	pl:SetAttribute("Ghost", true)
	m:SetAttribute("Ghost", true)
	-- the walls fade for a ghost (it floats through them) instead of the camera jumping in close.
	-- (Only the server may set this: a LocalScript setting it errors.)
	pl.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Invisicam
	local root, mass = dress(m)
	if root then
		root.Anchored = false
		-- it floats: gravity cancelled (the ghost's own screen flies it)
		local a = Instance.new("Attachment")
		a.Name = "GhostFloat"
		a.Parent = root
		local f = Instance.new("VectorForce")
		f.Name = "GhostFloat"
		f.Attachment0 = a
		f.RelativeTo = Enum.ActuatorRelativeTo.World
		f.Force = Vector3.new(0, mass * workspace.Gravity, 0)
		f.ApplyAtCenterOfMass = true
		f.Parent = root
		local who = Players:GetPlayerFromCharacter(root.Parent)
		AntiCheat.allow(who, 2)
		root.CFrame = root.CFrame + Vector3.new(0, 2, 0)
	end
end

-- THE BOTS' GHOSTS TOO (the user, 2026-12-20: "I don't see other ghosts. Ghosts should be able to
-- see other ghosts"): a tour is filled up with bots, and a dead bot's body used to be deleted, so a
-- player on their own with bots was the only ghost there ever was. Now a dead bot floats on as a
-- ghost like a player does, seen only by ghosts (controllers/Night/ghost). Nobody steers it: this
-- drifts it in a slow ring over the guests, at a ghost's height, facing them, and jumps it to the
-- next room with them. Its own folder (workspace.NightGhosts), so nothing that lists the bots
-- (NightBots: the living ones) ever takes it for a guest.
local RING = 7 -- studs round the guests' middle
local RING_SPIN = 0.12 -- radians a second
local JUMP = 45 -- studs off its spot: put there (the guests moved rooms), not flown
local botGhosts: { { model: Model, root: BasePart, align: AlignPosition, turn: AlignOrientation, angle: number } } =
	{}
local drifting = false
local ghostFolder: Folder? = nil

local function drift()
	if drifting then
		return
	end
	drifting = true
	task.spawn(function()
		while #botGhosts > 0 do
			local sum, n = Vector3.zero, 0
			for _, q in State.living() do
				local r = State.root(q)
				if r then
					sum += r.Position
					n += 1
				end
			end
			if n > 0 then
				local mid = sum / n
				local t = os.clock()
				for i = #botGhosts, 1, -1 do
					local g = botGhosts[i]
					if g.model.Parent == nil then
						table.remove(botGhosts, i)
						continue
					end
					local a = g.angle + t * RING_SPIN
					local bob = math.sin(t * 1.1 + g.angle * 3) * Config.Ghost.bob
					-- (the guests' roots stand about 3 studs off the floor; a ghost's middle is
					-- Config.Ghost.hover over it)
					local spot = mid
						+ Vector3.new(
							math.cos(a) * RING,
							Config.Ghost.hover - 3 + bob,
							math.sin(a) * RING
						)
					if (g.root.Position - spot).Magnitude > JUMP then
						g.model:PivotTo(CFrame.lookAt(spot, Vector3.new(mid.X, spot.Y, mid.Z)))
						g.root.AssemblyLinearVelocity = Vector3.zero
					end
					g.align.Position = spot
					g.turn.CFrame = CFrame.lookAt(spot, Vector3.new(mid.X, spot.Y, mid.Z))
				end
			end
			task.wait(0.2)
		end
		drifting = false
	end)
end

-- a dead bot (`p`) becomes a ghost
function Ghosts.makeBot(p: State.Participant)
	local m = p.model
	if m == nil or m.Parent == nil then
		return
	end
	Hands.drop(m)
	m:SetAttribute("Ghost", true) -- (its walk cycle stops on this: Night/bots)
	local h = m:FindFirstChildOfClass("Humanoid")
	local animator = h and h:FindFirstChildOfClass("Animator")
	if animator then
		for _, track in animator:GetPlayingAnimationTracks() do
			track:Stop(0)
		end
	end
	local root = dress(m)
	if root == nil then
		m:Destroy()
		return
	end
	if ghostFolder == nil or ghostFolder.Parent == nil then
		local f = Instance.new("Folder")
		f.Name = "NightGhosts"
		f.Parent = workspace
		ghostFolder = f
	end
	m.Parent = ghostFolder
	root.Anchored = false
	local at = Instance.new("Attachment")
	at.Name = "GhostFloat"
	at.Parent = root
	local align = Instance.new("AlignPosition")
	align.Mode = Enum.PositionAlignmentMode.OneAttachment
	align.Attachment0 = at
	align.MaxForce = 1e6
	align.MaxVelocity = Config.Ghost.fly
	align.Responsiveness = 8
	align.Position = root.Position + Vector3.new(0, 4, 0)
	align.Parent = root
	local turn = Instance.new("AlignOrientation")
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.Attachment0 = at
	turn.MaxTorque = 1e6
	turn.Responsiveness = 6
	turn.CFrame = root.CFrame
	turn.Parent = root
	table.insert(botGhosts, {
		model = m,
		root = root,
		align = align,
		turn = turn,
		angle = #botGhosts * 2.4 + math.random() * 0.6,
	})
	drift()
end

function Ghosts.clear()
	table.clear(botGhosts)
	if ghostFolder then
		ghostFolder:Destroy()
		ghostFolder = nil
	end
	toldMurderer = false
	table.clear(victimBets)
	table.clear(murdererBets)
	table.clear(Ghosts.rightVictims)
	for _, pl in Players:GetPlayers() do
		if pl:GetAttribute("Ghost") == true then
			pl.DevCameraOcclusionMode = StarterPlayer.DevCameraOcclusionMode
		end
		pl:SetAttribute("Ghost", nil)
	end
end

-- every ghost: how many ghosts have called each guest as the next victim
local function crowd()
	local n: { [string]: number } = {}
	for _, who in victimBets do
		n[who] = (n[who] or 0) + 1
	end
	local list = {}
	for who, many in n do
		local w = State.get(who)
		if w and w.model then
			table.insert(list, { who = w.model, n = many })
		end
	end
	for _, p in State.participants do
		if not p.alive and p.player then
			State.tell(p, "NightEvent", "betCrowd", { counts = list })
		end
	end
end

-- PLAYER GHOSTS COME ALONG to each new room (2026-12-21, the playtest: a ghost shot in the Foyer
-- floated on alone in the Foyer while the tour went on, so its screen never streamed the next
-- room in: the body shot was black and the vote an empty corner). After the guests are moved
-- (services/Night travel), every player's ghost more than JUMP studs from them is put in a ring
-- over them, as the bots' ghosts are (drift); from there it flies free again.
function Ghosts.bringAlong()
	local sum, n = Vector3.zero, 0
	for _, q in State.living() do
		local r = State.root(q)
		if r then
			sum += r.Position
			n += 1
		end
	end
	if n == 0 then
		return
	end
	local mid = sum / n
	local k = 0
	for _, p in State.participants do
		local m, pl = p.model, p.player
		if not p.alive and pl and m and m.Parent and pl:GetAttribute("Ghost") == true then
			local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and (root.Position - mid).Magnitude > JUMP then
				k += 1
				local a = k * 2.4
				local spot = mid
					+ Vector3.new(math.cos(a) * RING, Config.Ghost.hover - 3, math.sin(a) * RING)
				AntiCheat.allow(pl, 2)
				pcall(pl.RequestStreamAroundAsync, pl, spot, 4)
				m:PivotTo(CFrame.lookAt(spot, Vector3.new(mid.X, spot.Y, mid.Z)))
				root.AssemblyLinearVelocity = Vector3.zero
			end
		end
	end
end

-- a new blackout is coming: the victim bets placed now are for it
function Ghosts.newRoom()
	table.clear(victimBets)
	crowd()
end

-- someone died in the blackout: who called it
function Ghosts.died(victim: State.Participant)
	for ghost, who in victimBets do
		local g = State.get(ghost)
		if who == victim.id then
			Ghosts.rightVictims[ghost] = (Ghosts.rightVictims[ghost] or 0) + 1
			State.tell(g, "NightEvent", "betRight", { kind = "victim", name = victim.name })
		else
			State.tell(g, "NightEvent", "betWrong", { kind = "victim", name = victim.name })
		end
	end
	table.clear(victimBets)
	crowd()
end

-- the murderer is known (shot, or they've won): every ghost who named them hears so, once
-- (controllers/Night/ghost stamps YOU CALLED IT! over the PREDICT button)
function Ghosts.murdererKnown()
	if toldMurderer then
		return
	end
	toldMurderer = true
	local k = State.murderer()
	for ghost, who in murdererBets do
		if k and who == k.id then
			State.tell(
				State.get(ghost),
				"NightEvent",
				"betRight",
				{ kind = "murderer", name = k.name }
			)
		end
	end
end

-- did this ghost name the murderer
function Ghosts.namedMurderer(ghost: string): boolean
	return murdererBets[ghost] ~= nil and murdererBets[ghost] == State.murdererId
end

local function onBet(player: Player, kind: any, who: any)
	local me = State.ofPlayer(player)
	if me == nil or me.alive or State.phase ~= "Night" or typeof(who) ~= "Instance" then
		return
	end
	local target = State.ofModel(who)
	if target == nil or not target.alive then
		return
	end
	if kind == "victim" then
		-- only before the lights go out (a change only: each one is told to every ghost)
		if victimBets[me.id] == target.id then
			return
		end
		if State.stage == "travel" or State.stage == "settle" or State.stage == "flicker" then
			victimBets[me.id] = target.id
			State.tell(me, "NightEvent", "bet", { kind = "victim", model = target.model })
			Analytics.event(player, "Predict", 1, { "victim" })
			crowd()
		end
	elseif kind == "murderer" and murdererBets[me.id] == nil then
		murdererBets[me.id] = target.id
		State.tell(me, "NightEvent", "bet", { kind = "murderer", model = target.model })
		Analytics.event(player, "Predict", 1, { "murderer" })
	end
end

function Ghosts.init()
	Net.listen("NightBet", onBet)
	-- ghosts' words reach only ghosts
	local function guard(channel: Instance)
		if channel:IsA("TextChannel") then
			channel.ShouldDeliverCallback = function(
				message: TextChatMessage,
				target: TextSource
			): boolean
				local from = message.TextSource
					and Players:GetPlayerByUserId(message.TextSource.UserId)
				local to = Players:GetPlayerByUserId(target.UserId)
				if isGhost(from) and not isGhost(to) then
					return false
				end
				return true
			end
		end
	end
	task.spawn(function()
		local channels = TextChatService:WaitForChild("TextChannels", 30)
		if channels then
			for _, c in channels:GetChildren() do
				guard(c)
			end
			channels.ChildAdded:Connect(guard)
		end
	end)
end

return Ghosts
