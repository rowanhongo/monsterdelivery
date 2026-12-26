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
--   * BETS: before each blackout a ghost may call who dies next (`NightBet`). Right calls pay doubloons
--     at the end (config/Night.Pay). Each ghost hears at once how its call went ("betRight",
--     "betWrong"), and every ghost sees how many ghosts called each guest ("betCrowd"), so calling the
--     next victim is a game the ghosts play together. They aren't told who the murderer is
--     (for a day they were; the user, 2026-12-24: "it shouldn't just blatantly write on the
--     screen that this person is the murderer"): they see in the dark, and may see it done.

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

-- the bets: ghost id -> who they think dies in the next blackout
local victimBets: { [string]: string } = {}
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
-- drifts it in a slow ring round one guest, at a ghost's height, facing them. (One guest each since
-- 2026-12-24: with everyone free to roam, the guests' middle was nowhere near any of them.) Its own
-- folder (workspace.NightGhosts), so nothing that lists the bots (NightBots: the living ones) ever
-- takes it for a guest.
-- 2026-12-22, the user: they all "just hovering there... it's very obvious [they're] bots. They
-- should move around a bit. Some go farther away, but still watching. Some higher, some lower...
-- not too fast". So each has its own ways: how far from the guests it likes to be (a near one or a
-- far one), how high, how fast, how restless. Every few seconds it drifts somewhere new round the
-- group (now and then only a little: lingering), always turned to the guests, or to one of them
-- it has picked to watch.
local JUMP = 18 -- studs off the meeting's ring (a room away, at least): a ghost is put over it
local FAR = 90 -- studs off its guest: a bot's ghost is put there, not flown
local RING = 7 -- studs round the guests' middle: where a player's ghost is put when they move rooms
type BotGhost = {
	model: Model,
	root: BasePart,
	align: AlignPosition,
	turn: AlignOrientation,
	far: number, -- the distance it keeps from the guests' middle, studs
	high: number, -- its height over a guest's middle, studs
	restless: number, -- seconds it stays, about
	pace: number, -- studs a second, drifting
	offset: Vector3, -- where it is going, from the guests' middle
	nextMove: number,
	watch: Participant?,
	host: Participant?, -- the guest it floats round
	hostUntil: number, -- and when it goes to another
	-- where the guests were when it last chose a spot: it floats round THAT, not the guests' live
	-- middle, or every ghost slid the same way at once whenever the group moved (the user,
	-- 2026-12-22: "all of them are drifting... in the same direction together")
	home: Vector3?,
	catching: boolean, -- the guests have moved off: it'll follow, in its own time
}
type Participant = State.Participant
local botGhosts: { BotGhost } = {}
local wander = Random.new()

local function newSpot(g: BotGhost, small: boolean, mid: Vector3)
	if not small or g.home == nil or g.catching then
		g.home = mid
		g.catching = false
		small = false
	end
	if small then
		-- lingering: a few studs off where it is
		local a = wander:NextNumber(0, math.pi * 2)
		local d = wander:NextNumber(2, 4)
		g.offset += Vector3.new(math.cos(a) * d, wander:NextNumber(-1, 1), math.sin(a) * d)
	else
		local a = wander:NextNumber(0, math.pi * 2)
		local d = g.far * wander:NextNumber(0.75, 1.25)
		g.offset =
			Vector3.new(math.cos(a) * d, g.high + wander:NextNumber(-1.5, 1.5), math.sin(a) * d)
	end
	-- never into the floor, never past a ghost's ceiling
	g.offset = Vector3.new(g.offset.X, math.clamp(g.offset.Y, 1.5, 12), g.offset.Z)
	g.nextMove = os.clock() + g.restless * wander:NextNumber(0.7, 1.6)
	-- mostly it watches its own guest, now and then someone else
	local living = State.living()
	g.watch = if #living > 0 and wander:NextNumber() < 0.25
		then living[wander:NextInteger(1, #living)]
		else nil
end
local drifting = false
local ghostFolder: Folder? = nil

local function drift()
	if drifting then
		return
	end
	drifting = true
	task.spawn(function()
		while #botGhosts > 0 do
			local living = State.living()
			if #living > 0 then
				local t = os.clock()
				for i = #botGhosts, 1, -1 do
					local g = botGhosts[i]
					if g.model.Parent == nil then
						table.remove(botGhosts, i)
						continue
					end
					local host = g.host
					if host == nil or not host.alive or t > g.hostUntil then
						host = living[wander:NextInteger(1, #living)]
						g.host = host
						g.hostUntil = t + wander:NextNumber(18, 40)
					end
					local hostRoot = State.root(host)
					if hostRoot == nil then
						continue
					end
					local mid = hostRoot.Position
					local away = if g.home then (mid - g.home).Magnitude else 0
					-- (off after a runner it hurries; else each its own unhurried pace)
					g.align.MaxVelocity = if away > 14 then 24 else g.pace
					if away > 14 and not g.catching then
						-- they've wandered off: it follows, each ghost after its own pause
						g.catching = true
						g.nextMove = math.min(g.nextMove, t + wander:NextNumber(0.2, 1.5))
					end
					if t >= g.nextMove then
						newSpot(g, wander:NextNumber() < 0.35, mid)
					end
					local bob = math.sin(t * 1.1 + g.far) * Config.Ghost.bob
					-- (the guests' roots stand about 3 studs off the floor: `high` is over that)
					local spot = (g.home or mid) + g.offset + Vector3.new(0, bob, 0)
					if (g.root.Position - spot).Magnitude > FAR then
						g.model:PivotTo(CFrame.lookAt(spot, Vector3.new(mid.X, spot.Y, mid.Z)))
						g.root.AssemblyLinearVelocity = Vector3.zero
					end
					g.align.Position = spot
					local w = g.watch
					local wr = if w and w.alive then State.root(w) else nil
					local target = if wr then wr.Position else mid
					local flat = Vector3.new(target.X, spot.Y, target.Z)
					if (flat - spot).Magnitude > 0.5 then
						g.turn.CFrame = CFrame.lookAt(spot, flat)
					end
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
	pcall(root.SetNetworkOwner, root, nil)
	local at = Instance.new("Attachment")
	at.Name = "GhostFloat"
	at.Parent = root
	local align = Instance.new("AlignPosition")
	align.Mode = Enum.PositionAlignmentMode.OneAttachment
	align.Attachment0 = at
	align.MaxForce = 1e6
	-- drifting, not flying: each its own unhurried pace
	local pace = wander:NextNumber(3.5, 7)
	align.MaxVelocity = pace
	align.Responsiveness = 3
	align.Position = root.Position + Vector3.new(0, 4, 0)
	align.Parent = root
	local turn = Instance.new("AlignOrientation")
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.Attachment0 = at
	turn.MaxTorque = 1e6
	turn.Responsiveness = 6
	turn.CFrame = root.CFrame
	turn.Parent = root
	-- about two in five keep their distance, watching from the edge of the room
	local farOne = wander:NextNumber() < 0.4
	local g: BotGhost = {
		model = m,
		root = root,
		align = align,
		turn = turn,
		-- (18 at most: the yacht's smaller rooms are 59 across, and a ghost in the wall looks wrong)
		far = if farOne then wander:NextNumber(12, 18) else wander:NextNumber(5, 10),
		high = Config.Ghost.hover - 3 + wander:NextNumber(-3, 4),
		restless = wander:NextNumber(3, 7),
		pace = pace,
		offset = Vector3.zero,
		nextMove = 0,
		home = nil,
		catching = false,
		watch = nil,
		host = nil,
		hostUntil = 0,
	}
	newSpot(g, false, root.Position) -- (where it fell: among the guests)
	table.insert(botGhosts, g)
	drift()
end

function Ghosts.clear()
	table.clear(botGhosts)
	if ghostFolder then
		ghostFolder:Destroy()
		ghostFolder = nil
	end
	table.clear(victimBets)
	lastVictim = nil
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

-- EVERY GHOST COMES TO EVERY MEETING, the bots' too (2026-12-24, the user: "why during the meetings
-- some people just not appearing. Even some ghosts": the bots' drifted on rooms away) (2026-12-21, the playtest: a ghost shot in the Foyer
-- floated on alone in the Foyer while the tour went on, so its screen never streamed the next
-- room in: the body shot was black and the vote an empty corner). After the guests are moved
-- (services/Night meeting), every ghost more than JUMP studs from them is put in a ring
-- over them; from there it flies free again.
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
	for _, g in botGhosts do
		if g.model.Parent and (g.root.Position - mid).Magnitude > JUMP then
			k += 1
			local a = k * 2.4
			local out = wander:NextNumber(RING, RING + 4)
			g.home, g.catching = mid, false
			g.offset = Vector3.new(math.cos(a) * out, math.clamp(g.high, 3, 9), math.sin(a) * out)
			g.nextMove = os.clock() + g.restless
			local spot = mid + g.offset
			g.model:PivotTo(CFrame.lookAt(spot, Vector3.new(mid.X, spot.Y, mid.Z)))
			g.root.AssemblyLinearVelocity = Vector3.zero
			g.align.Position = spot
		end
	end
end

-- who died in this blackout: there may be several, and calling any one of them is right
local lastVictim: string? = nil

-- the lights are on again: the bets placed now are for the next blackout (the ones still standing
-- after a blackout with a murder in it missed)
function Ghosts.newRoom()
	if lastVictim then
		for ghost in victimBets do
			State.tell(State.get(ghost), "NightEvent", "betWrong", { name = lastVictim })
		end
	end
	lastVictim = nil
	table.clear(victimBets)
	crowd()
end

-- someone died in the blackout: who called it
function Ghosts.died(victim: State.Participant)
	lastVictim = victim.name
	victimBets[victim.id] = nil
	for ghost, who in table.clone(victimBets) do
		if who == victim.id then
			victimBets[ghost] = nil
			Ghosts.rightVictims[ghost] = (Ghosts.rightVictims[ghost] or 0) + 1
			State.tell(State.get(ghost), "NightEvent", "betRight", { name = victim.name })
		end
	end
	crowd()
end

-- `p`'s ghost goes back to the lobby (Night's leave): their body's about to be a fresh one
function Ghosts.left(p: State.Participant)
	victimBets[p.id] = nil
	local pl = p.player
	if pl then
		pl.DevCameraOcclusionMode = StarterPlayer.DevCameraOcclusionMode
		pl:SetAttribute("Ghost", nil)
	end
	crowd()
end

local function onBet(player: Player, who: any)
	local me = State.ofPlayer(player)
	if me == nil or me.alive or State.phase ~= "Night" or typeof(who) ~= "Instance" then
		return
	end
	local target = State.ofModel(who)
	-- (the murderer may be picked like anyone: refusing would tell the ghost who it is)
	if target == nil or not target.alive then
		return
	end
	-- only before the lights go out (a change only: each one is told to every ghost)
	if victimBets[me.id] == target.id or (State.stage ~= "roam" and State.stage ~= "flicker") then
		return
	end
	victimBets[me.id] = target.id
	State.tell(me, "NightEvent", "bet", { model = target.model })
	Analytics.event(player, "Predict", 1, { "victim" })
	crowd()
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
