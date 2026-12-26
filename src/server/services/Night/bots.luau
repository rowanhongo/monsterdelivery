--!strict
-- Night/bots  (server)  Skullduggery
--
-- THE OTHER GUESTS when a server's short of people (live since 2026-12-10, the user: "an empty
-- lobby, people will just leave again. So there should be at least like 3 or 4 other ones just
-- walking around doing stuff... they don't look like bots"; till then Studio only). Each is a copy
-- of the players' skeleton that walks with PathfindingService (ComputeAsync, waypoint by waypoint,
-- a per-waypoint timeout), with a player's kind of name.
--   * IN THE LOBBY (Bots.lobby): a few wander between the places players go (the shop, the mirror,
--     the leaderboards, the tree), stop and look a while, now and then hop. They go on the tour
--     as it starts, gone from the lobby as players are (the user, 2026-12-18; they stayed till
--     then), and come back with everyone after it.
--   * ON THE TOUR: they roam the whole map as players do, do tasks, make for the safes, report the
--     bodies they come on, and a bot murderer hunts the nearest guest in the dark. What they say and
--     how they vote in a meeting is services/Night's. Doors open for them ("DoorOpener"), and
--     pathfinding passes door leaves.
--   They're set down standing (not dropped from above, which knocked them flat a moment as you
--   arrived: the user, 2026-12-10, "they're lying on the floor and then they jump up").

local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Areas = require(ReplicatedStorage.Shared.util.MuseumAreas)
local Config = require(ReplicatedStorage.Shared.config.Night)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local State = require(script.Parent.state)
local Safes = require(script.Parent.safes)
local Tasks = require(script.Parent.tasks)

local log = Logger.new("NightBots")

local Bots = {}

local rng = Random.new()

-- Roblox's own R15 animations, the set every player's skeleton plays (Roblox's Animate): idle,
-- walk, run, jump, fall, climb. (Till 2026-12-10 a bot had only a walk and an idle, and walked at
-- 16 where players run at 25.6: the user, "the bots still move somewhat sus".) The run at
-- controllers/RunPace's pace, as players' is.
local ANIMS = {
	idle = "rbxassetid://507766388",
	walk = "rbxassetid://913402848",
	run = "rbxassetid://913376220",
	jump = "rbxassetid://507765000",
	fall = "rbxassetid://507767968",
	climb = "rbxassetid://507765644",
}
local RUN_PACE = 1.12

local LobbyLayout = require(ReplicatedStorage.Shared.config.LobbyLayout)
local Cosmetics = require(ReplicatedStorage.Shared.config.Cosmetics)
local Wardrobe = require(script.Parent.Parent.Wardrobe) :: any
local Hands = require(script.Parent.hands)

-- DRESSED LIKE PLAYERS (the user, 2026-12-10: "one or two maybe wearing... starter hats, one or
-- two maybe having a pet... it should be completely random"): each bot a hat now and then, the
-- cheap things far likelier than the rare (as players' are). (No pets since 2026-12-18.)
-- ARMED LIKE PLAYERS (the user, 2026-12-16: "the bots should also have the knife and revolver
-- visible, just like they would hats and pets... Because then it's pretty obvious they're just
-- bots"): the knife and revolver on the back, in the lobby as on the tour (services/Night/hands),
-- now and then a skin of them, the "BotKnife"/"BotRevolver" attributes, which services/Wardrobe
-- answers for a body with no player; without one, the basic pair a new player carries.
-- ONE LOOK PER NAME: a bot keeps its hat and weapons from the tour to the lobby and back
-- (re-rolled each time it was set down, a guest's knife changed skin on the way home).
-- KNIVES SHOWN OFF (2026-12-17; the user: "give the bots some of the knives. I haven't seen some
-- of them"): most bots carry a knife skin, any of the eleven past the basic STEEL, the rare ones
-- far likelier than among the hats, so a tour shows the set (a Godly still a treat)
local DRESS = { hat = 0.4, knife = 0.7, revolver = 0.35 }
local LIKELY = { Common = 6, Uncommon = 4, Rare = 2, Legendary = 1, Godly = 0.4 }
local KNIFE_LIKELY = { Common = 4, Uncommon = 4, Rare = 3.5, Legendary = 2.5, Godly = 1.2 }

local function anyOf(list: { any }, likely: { [string]: number }?): string?
	local odds = likely or LIKELY
	local function weight(item: any): number
		-- (never the new ones: seen on somebody, they're a player's)
		if item.new then
			return 0
		end
		-- (the daily rewards' things too: players have those as much as what's sold; the free
		-- one only among the hats, a knife's free one is what a bot without one carries)
		if item.rarity then
			return odds[item.rarity] or 1
		end
		return if likely then 0 else 8
	end
	local total = 0
	for _, item in list do
		total += weight(item)
	end
	local roll = rng:NextNumber() * total
	for _, item in list do
		roll -= weight(item)
		if roll <= 0 then
			return item.id
		end
	end
	return nil
end

type Look = { hat: string?, knife: string?, revolver: string? }
local looks: { [string]: Look } = {}
local lookCount = 0

local function lookOf(name: string): Look
	local look = looks[name]
	if look then
		return look
	end
	look = {
		hat = if rng:NextNumber() < DRESS.hat then anyOf(Cosmetics.Hats) else nil,
		knife = if rng:NextNumber() < DRESS.knife
			then anyOf(Cosmetics.Knife, KNIFE_LIKELY)
			else nil,
		revolver = if rng:NextNumber() < DRESS.revolver then anyOf(Cosmetics.Revolver) else nil,
	}
	-- (names come and go all day: forget them all now and then)
	lookCount += 1
	if lookCount > 300 then
		table.clear(looks)
		lookCount = 1
	end
	looks[name] = look :: Look
	return look :: Look
end

local function dressUp(m: Model)
	CollectionService:AddTag(m, "BotGuest")
	local look = lookOf(m.Name)
	if look.hat then
		pcall(Wardrobe.wearHat, m, look.hat)
	end
	m:SetAttribute("BotKnife", look.knife)
	m:SetAttribute("BotRevolver", look.revolver)
end

-- PLAYERS' KINDS OF NAMES (the user, 2026-12-10/11: "the names sound fake... study Roblox usernames
-- and then make it look like those ones"). Never real accounts (a real one would show a stranger in
-- games they never joined), but the shapes real ones take: a first name and three to five digits
-- (ava516), letters swapped for x (jxsh, mxrcus), a last letter doubled (emmaa), a made-up gamer
-- word (Zyrex, Kaizo), itz/its/lil/not in front, YT/plays/TTV behind, two words run together
-- (NuggetSlime). By Roblox's rules: 3 to 20 letters, digits and at most one underscore, never first
-- or last. Not a name and a thing with a two-digit number, not "ilike...", not a lone plain name
-- (the user: "They didn't put it to 19. No one is doing that").
local FIRST = {
	"liam",
	"noah",
	"aiden",
	"jayden",
	"kayden",
	"brayden",
	"mason",
	"ethan",
	"logan",
	"lucas",
	"kai",
	"ezra",
	"jaxon",
	"carter",
	"caleb",
	"owen",
	"leo",
	"eli",
	"josh",
	"marcus",
	"tyler",
	"jake",
	"ryan",
	"isaac",
	"zane",
	"ty",
	"cj",
	"aj",
	"dom",
	"nico",
	"mateo",
	"elijah",
	"asher",
	"ava",
	"mia",
	"emma",
	"lily",
	"aria",
	"sophie",
	"chloe",
	"zoe",
	"layla",
	"nova",
	"luna",
	"ella",
	"bella",
	"maya",
	"kylie",
	"emily",
	"abby",
	"lexi",
	"ruby",
	"sadie",
	"harper",
	"everly",
	"aubrey",
	"skye",
	"millie",
	"evie",
	"ivy",
	"kenzie",
	"jade",
	"riley",
	"alexa",
	"addy",
}
local WORDS = {
	"nugget",
	"slime",
	"bacon",
	"noodle",
	"pickle",
	"taco",
	"waffle",
	"potato",
	"cookie",
	"boba",
	"frost",
	"storm",
	"shadow",
	"ghost",
	"blaze",
	"pixel",
	"turbo",
	"ninja",
	"panda",
	"fox",
	"wolf",
	"dino",
	"bunny",
	"kitty",
	"mochi",
	"cloud",
	"moon",
	"star",
	"lava",
	"toast",
	"glitch",
	"void",
	"chaos",
	"comet",
	"crypt",
	"venom",
	"rogue",
	"hex",
	"neon",
	"blox",
}
local START = {
	"Zy",
	"Ky",
	"Vy",
	"Ry",
	"Xa",
	"Ze",
	"Ka",
	"Lu",
	"Nyx",
	"Va",
	"Je",
	"Ko",
	"Ri",
	"Sy",
	"Dra",
	"Vel",
}
local MID = { "r", "x", "v", "z", "n", "k" }
local END = { "ex", "ox", "ix", "yn", "ia", "o", "a", "us", "en", "yx", "ra", "ie", "on", "ay" }

local function any(list: { string }): string
	return list[rng:NextInteger(1, #list)]
end
local function cap(s: string): string
	return string.upper(string.sub(s, 1, 1)) .. string.sub(s, 2)
end
local function digits(lo: number, hi: number): string
	local s = tostring(rng:NextInteger(1, 9))
	for _ = 2, rng:NextInteger(lo, hi) do
		s ..= tostring(rng:NextInteger(0, 9))
	end
	return s
end
local function chance(p: number): boolean
	return rng:NextNumber() < p
end
-- a name worn the way players wear theirs: lowercase or capitalised, an x for a vowel, a doubled end
local function styled(n: string): string
	local roll = rng:NextNumber()
	if roll < 0.35 then
		-- the first vowel after the first letter an x: josh -> jxsh, marcus -> mxrcus
		local i = string.find(n, "[aeiou]", 2)
		if i and #n >= 3 then
			n = string.sub(n, 1, i - 1) .. "x" .. string.sub(n, i + 1)
		end
	elseif roll < 0.6 then
		n = n .. string.sub(n, -1) -- emma -> emmaa
		if chance(0.3) then
			n ..= string.sub(n, -1)
		end
	end
	return if chance(0.45) then cap(n) else n
end
-- a made-up gamer word: Zyrex, Kyvox, Luzia
local function coined(): string
	local w = any(START) .. any(MID) .. any(END)
	if chance(0.2) then
		w ..= string.sub(w, -1)
	end
	return if chance(0.75) then w else string.lower(w)
end

local MAKERS: { { number | () -> string } } = {
	{
		20,
		function() -- ava516, Kayden44817
			local n = any(FIRST)
			return (if chance(0.6) then n else cap(n)) .. digits(3, 5)
		end,
	},
	{
		6,
		function() -- lily_2013, Noah_8812
			local n = any(FIRST)
			return (if chance(0.5) then n else cap(n))
				.. "_"
				.. (if chance(0.4) then tostring(rng:NextInteger(2010, 2016)) else digits(3, 4))
		end,
	},
	{
		14,
		function() -- jxsh, emmaa, Mxrcus (never the bare name: digits then)
			local plain = any(FIRST)
			local n = styled(plain)
			local bare = string.lower(n) == plain
			return if bare or chance(0.3) then n .. digits(3, 4) else n
		end,
	},
	{
		12,
		function() -- Zyrex, kaizo, Vyxen_YT
			local w = coined()
			local roll = rng:NextNumber()
			return if roll < 0.15 then w .. "_YT" elseif roll < 0.3 then w .. digits(2, 4) else w
		end,
	},
	{
		10,
		function() -- itzkai, ItsJustMia, lilnoah, notjxsh
			local pre = any({ "itz", "its", "Itz", "lil", "not", "ItsJust", "its_", "xo" })
			local n = any(FIRST)
			local s = pre
				.. (
					if string.sub(pre, 1, 1) == string.upper(string.sub(pre, 1, 1))
						then cap(n)
						else n
				)
			return if chance(0.3) then s .. digits(2, 3) else s
		end,
	},
	{
		6,
		function() -- kaiplays, MiaYT, ezraTTV, kenziexd
			local n = styled(any(FIRST))
			return n .. any({ "plays", "YT", "TTV", "xd", "Gaming", "_gg", "RBX" })
		end,
	},
	{
		12,
		function() -- NuggetSlime, frostbunny, PixelGhost7
			local a, b = any(WORDS), any(WORDS)
			if a == b then
				b = any(WORDS)
			end
			local w = if chance(0.5) then cap(a) .. cap(b) else a .. b
			return if chance(0.35) then w .. digits(1, 4) else w
		end,
	},
	{
		2,
		function() -- xXZyrexXx
			return "xX" .. coined() .. "Xx"
		end,
	},
}

-- Roblox's rules: letters, digits, one underscore at most, never first or last; 3 to 20
local function legal(n: string): boolean
	local _, under = string.gsub(n, "_", "")
	return #n >= 3
		and #n <= 20
		and string.match(n, "^[%w_]+$") ~= nil
		and under <= 1
		and string.sub(n, 1, 1) ~= "_"
		and string.sub(n, -1) ~= "_"
end

local function makeName(): string
	local total = 0
	for _, m in MAKERS do
		total += m[1] :: number
	end
	for _ = 1, 20 do
		local roll = rng:NextNumber() * total
		for _, m in MAKERS do
			roll -= m[1] :: number
			if roll <= 0 then
				local n = (m[2] :: () -> string)()
				if legal(n) then
					return n
				end
				break
			end
		end
	end
	return any(FIRST) .. digits(3, 5)
end

-- names for `count` bots: `keep` first, then new ones, none of `avoid`
function Bots.names(count: number, keep: { string }?, avoid: { string }?): { string }
	local out = {}
	local used = {}
	for _, n in avoid or {} do
		used[string.lower(n)] = true
	end
	for _, p in game:GetService("Players"):GetPlayers() do
		used[string.lower(p.DisplayName)] = true
		used[string.lower(p.Name)] = true
	end
	for _, n in keep or {} do
		if #out < count and not used[string.lower(n)] then
			table.insert(out, n)
			used[string.lower(n)] = true
		end
	end
	local tries = 0
	while #out < count and tries < count * 20 do
		tries += 1
		local n = makeName()
		if not used[string.lower(n)] then
			table.insert(out, n)
			used[string.lower(n)] = true
		end
	end
	return out
end

export type Bot = {
	model: Model,
	humanoid: Humanoid,
	running: boolean,
	tracks: { [string]: AnimationTrack }?,
	darkStop: number?, -- the stop its last blackout choice was for
	darkStill: boolean?, -- and whether it stands still through that blackout
	roamStamp: number?, -- the lights-on its plans below are for
	darkAt: number?, -- when the murderer means to switch the lights off (server time)
	mayKill: number?, -- how many it's after in this dark
	killStop: number?, -- and which dark that's for
	taskAt: number?, -- when it goes to do a task (never: math.huge)
	hides: boolean?, -- whether it makes for a safe
	tries: number?, -- the walks to a task that failed, this lights-on
	lookFrom: number?, -- when it starts seeing bodies (the players get the first look)
	passed: { [Model]: boolean }?, -- bodies it has walked past (the murderer)
}

-- IN THE DARK SOME RUN, SOME STAND STILL (rolled per bot, per blackout; the ones not after a safe)
local DARK_WANDER = 0.7

local spots: { Vector3 } = {}
local folder: Folder? = nil
local doorsReady = false

-- the swing doors' leaves don't block a path (they open as a bot arrives)
local function passDoors()
	if doorsReady then
		return
	end
	doorsReady = true
	for _, door in CollectionService:GetTagged("SwingDoor") do
		for _, d in door:GetDescendants() do
			if d:IsA("BasePart") and d:FindFirstChildOfClass("PathfindingModifier") == nil then
				local m = Instance.new("PathfindingModifier")
				m.PassThrough = true
				m.Parent = d
			end
		end
	end
end

local function playAnims(b: Bot)
	local animator = b.humanoid:FindFirstChildOfClass("Animator")
	if animator == nil then
		animator = Instance.new("Animator")
		animator.Parent = b.humanoid
	end
	local tracks: { [string]: AnimationTrack } = {}
	for name, id in ANIMS do
		local a = Instance.new("Animation")
		a.AnimationId = id
		local ok, t = pcall((animator :: Animator).LoadAnimation, animator :: Animator, a)
		if ok then
			t.Looped = name ~= "jump"
			t.Priority = if name == "idle"
				then Enum.AnimationPriority.Idle
				else Enum.AnimationPriority.Movement
			tracks[name] = t
		end
	end
	b.tracks = tracks
	local current: string? = nil
	local function only(name: string?, speed: number?)
		for k, t in tracks do
			if
				k ~= name
				and (k == "idle" or k == "walk" or k == "run" or k == "fall" or k == "climb")
				and t.IsPlaying
			then
				t:Stop(0.15)
			end
		end
		local t = name and tracks[name]
		if t then
			if not t.IsPlaying then
				t:Play(0.15)
			end
			t:AdjustSpeed(speed or 1)
		end
		current = name
	end
	only("idle")
	-- WHICH ONE, from how the body really moves (checked ten times a second), never from Roblox's
	-- Running event: a bot stopped by a wall, a held vote or a MoveTo that gave up got no last
	-- "speed 0", and ran on the spot (the user, 2026-12-10: "running in place... frozen in that
	-- running animation", the murderer still running through the vote)
	task.spawn(function()
		local root = b.model:FindFirstChild("HumanoidRootPart") :: BasePart?
		while root and b.model.Parent and b.model:GetAttribute("Ghost") ~= true do
			local st = b.humanoid:GetState()
			local v = root.AssemblyLinearVelocity
			local flat = Vector3.new(v.X, 0, v.Z).Magnitude
			if st == Enum.HumanoidStateType.Jumping then
				if current ~= "jump" then
					only(nil)
					if tracks.jump then
						tracks.jump:Play(0.1)
					end
					current = "jump"
				end
			elseif st == Enum.HumanoidStateType.Freefall then
				only("fall")
			elseif flat > 12 then
				only("run", RUN_PACE * math.clamp(flat / 25.6, 0.6, 1.2))
			elseif flat > 1 then
				only("walk", flat / 8)
			else
				only("idle")
			end
			task.wait(0.1)
		end
	end)
end

-- a skeleton set down standing at `floor` (a point on the floor), never knocked flat
local function stand(m: Model, h: Humanoid, floor: Vector3, parent: Instance)
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart
	h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	h:SetStateEnabled(Enum.HumanoidStateType.PlatformStanding, false)
	-- never up and over someone (the user, 2026-12-10: "when they move past you, they always climb
	-- above you"; characters pass through each other now too: services/Bodies' "Guests")
	h:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	-- KEPT UPRIGHT, as a player is (2026-12-10: two of nine still tipped flat, measured, set
	-- down in the Foyer among the ropes and each other): a soft hold on the root's up only, so it
	-- still turns and jumps freely
	if root:FindFirstChild("KeepUp") == nil then
		local a = Instance.new("Attachment")
		a.Name = "KeepUpAt"
		a.Axis = Vector3.yAxis
		a.SecondaryAxis = Vector3.zAxis
		a.Parent = root
		local keep = Instance.new("AlignOrientation")
		keep.Name = "KeepUp"
		keep.Mode = Enum.OrientationAlignmentMode.OneAttachment
		keep.AlignType = Enum.AlignType.PrimaryAxisParallel
		keep.PrimaryAxis = Vector3.yAxis
		keep.Attachment0 = a
		keep.MaxTorque = 1e6
		keep.Responsiveness = 60
		keep.Parent = root
	end
	local up = h.HipHeight + root.Size.Y / 2
	local face = rng:NextNumber(0, math.pi * 2)
	m:PivotTo(CFrame.new(floor + Vector3.new(0, up + 0.05, 0)) * CFrame.Angles(0, face, 0))
	dressUp(m)
	-- (streamed in whole, as a player's character is: part by part, a screen could catch it in
	-- pieces; the user, 2026-12-16: "when it starts, they're on their backs and then they stand up")
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	m.Parent = parent
	Hands.give(m)
	pcall(root.SetNetworkOwner, root, nil)
	h:ChangeState(Enum.HumanoidStateType.Running)
end

-- `count` bots on the given floor spots, each a skeleton from `body()`, called `names`
function Bots.spawn(
	count: number,
	floorSpots: { Vector3 },
	body: () -> Model?,
	at: { Vector3 }?,
	names: { string }?
): { Bot }
	spots = floorSpots
	if #spots == 0 then
		log:warn("no floor spots: no bots")
		return {}
	end
	passDoors()
	local f = Instance.new("Folder")
	f.Name = "NightBots"
	f.Parent = workspace
	folder = f
	local out = {}
	local called = names or Bots.names(count)
	for k = 1, count do
		local m = body()
		if m == nil then
			break
		end
		m.Name = called[k] or makeName()
		local h = m:FindFirstChildOfClass("Humanoid") :: Humanoid
		h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		-- (the players' own speed: the skeleton's, 25.6)
		CollectionService:AddTag(m, "DoorOpener")
		local where = if at and at[k] then at[k] else spots[rng:NextInteger(1, #spots)]
		stand(m, h, where, f)
		local b: Bot = { model = m, humanoid = h, running = true }
		playAnims(b)
		table.insert(out, b)
	end
	return out
end

-- walk to a point along a path; gives up on a stuck or failed path. `stop` is checked between
-- waypoints.
local function walkTo(b: Bot, goal: Vector3, stop: (() -> boolean)?): boolean
	local root = b.model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root == nil then
		return false
	end
	local path = PathfindingService:CreatePath({
		AgentRadius = 2,
		AgentHeight = 6,
		AgentCanJump = true,
		WaypointSpacing = 6,
		Costs = { Pool = math.huge }, -- (the yacht's)
	})
	local ok = pcall(function()
		path:ComputeAsync(root.Position, goal)
	end)
	if not ok or path.Status ~= Enum.PathStatus.Success then
		return false
	end
	for k, wp in path:GetWaypoints() do
		if k == 1 then
			continue
		end
		if not b.running or (stop and stop()) then
			return false
		end
		if wp.Action == Enum.PathWaypointAction.Jump then
			b.humanoid.Jump = true
		end
		b.humanoid:MoveTo(wp.Position)
		local t0 = os.clock()
		while
			(root.Position * Vector3.new(1, 0, 1) - wp.Position * Vector3.new(1, 0, 1)).Magnitude
			> 2.5
		do
			if os.clock() - t0 > 3 or not b.running then
				return false
			end
			task.wait(0.1)
		end
	end
	return true
end

-- a floor spot in `room`
local function spotIn(room: string): Vector3?
	local list = {}
	for _, s in spots do
		if Areas.at(s + Vector3.new(0, 1, 0)) == room then
			table.insert(list, s)
		end
	end
	return if #list > 0 then list[rng:NextInteger(1, #list)] else nil
end

-- the nearest living other person a bot murderer can get at (not in a safe), or nil
local function prey(me: State.Participant): State.Participant?
	local root = State.root(me)
	if root == nil then
		return nil
	end
	local best, bestD = nil, math.huge
	for _, p in State.living() do
		local r = State.root(p)
		if p ~= me and r and not Safes.holds(p) then
			local d = (r.Position - root.Position).Magnitude
			if d < bestD then
				best, bestD = p, d
			end
		end
	end
	return best
end

local function stillInDark(b: Bot): boolean
	local stop = workspace:GetAttribute("NightStop")
	local n = if type(stop) == "number" then stop else 0
	if b.darkStop ~= n then
		b.darkStop = n
		b.darkStill = rng:NextNumber() >= DARK_WANDER
	end
	return b.darkStill == true
end

-- what the round gives the bots (services/Night)
export type Hooks = {
	stab: (me: State.Participant, target: State.Participant?) -> (),
	report: (me: State.Participant, body: Model) -> boolean,
	bodies: () -> { { model: Model, at: Vector3 } },
	lights: (me: State.Participant) -> (),
	throw: (State.Participant, any) -> (),
	clear: (Vector3, Vector3) -> boolean,
}

-- an open floor spot anywhere from `near` to `far` studs off
local function spotAbout(from: Vector3, near: number, far: number): Vector3?
	for _ = 1, 40 do
		local s = spots[rng:NextInteger(1, #spots)]
		local d = (s - from).Magnitude
		if s.Y - from.Y < 6 and d >= near and d <= far then
			return s
		end
	end
	return nil
end

-- in front of a safe or a station
local function before(base: CFrame, out: number): Vector3
	return (base * CFrame.new(rng:NextNumber(-1.2, 1.2), 0, out)).Position
end

-- LIGHTS ON: about the whole map as players are. Some go and do a task, some keep by an unlocked
-- safe once the lights can go, whoever comes on a body reports it, and the murderer closes in on
-- someone and switches the lights off, in its own time.
-- (Half do a task, one each a lights-on, never two at the same one while another is free: on their
-- own they mostly fall one or two short, so the players' own are what opens the safes.)
local TASK_CHANCE, HIDE_CHANCE = 0.5, 0.65
local claims: { [any]: number } = {} -- station -> the lights-on a bot took it in
local function roam(b: Bot, me: State.Participant, hooks: Hooks)
	local root = State.root(me)
	local lightsAt = workspace:GetAttribute("NightLightsAt")
	if root == nil or type(lightsAt) ~= "number" then
		task.wait(0.3)
		return
	end
	local lit = State.lit
	if b.roamStamp ~= lit then
		b.roamStamp = lit
		b.darkAt = lightsAt + rng:NextNumber(1, 9)
		b.taskAt = if rng:NextNumber() < TASK_CHANCE
			then os.clock() + rng:NextNumber(1, 9)
			else math.huge
		b.tries = 0
		b.lookFrom = os.clock() + rng:NextNumber(4, 7)
		b.hides = me.role ~= "Murderer" and rng:NextNumber() < HIDE_CHANCE
	end
	local passed = b.passed or {}
	b.passed = passed
	local function found(): Model?
		if os.clock() < (b.lookFrom or 0) then
			return nil
		end
		for _, x in hooks.bodies() do
			if not passed[x.model] and (x.at - root.Position).Magnitude < 20 then
				if Areas.at(x.at) == Areas.at(root.Position) then
					return x.model
				end
			end
		end
		return nil
	end
	local function stop(): boolean
		return State.stage ~= "roam" or found() ~= nil
	end
	local body = found()
	if body then
		-- (the murderer seldom reports their own work, now and then to look innocent)
		if me.role == "Murderer" and rng:NextNumber() < 0.8 then
			passed[body] = true
			return
		end
		b.humanoid:MoveTo(root.Position)
		task.wait(rng:NextNumber(0.6, 1.8))
		hooks.report(me, body)
		return
	end
	local now = workspace:GetServerTimeNow()
	local soon = now > lightsAt - 3 -- the lights may go any moment
	local waiting = Tasks.waiting()
	if os.clock() >= (b.taskAt or math.huge) and #waiting > 0 then
		b.taskAt = math.huge
		local free = {}
		for _, w in waiting do
			if claims[w.model] ~= lit then
				table.insert(free, w)
			end
		end
		local from = if #free > 0 then free else waiting
		local s = from[rng:NextInteger(1, #from)]
		claims[s.model] = lit
		if walkTo(b, before(s.base, 4.6), stop) then
			local to = s.base.Position
			root.CFrame = CFrame.lookAt(root.Position, Vector3.new(to.X, root.Position.Y, to.Z))
			local t0, needs = os.clock(), rng:NextNumber(5, 8)
			while State.stage == "roam" and s.broken and os.clock() - t0 < needs do
				task.wait(0.25)
			end
			if os.clock() - t0 >= needs then
				Tasks.finish(me, s)
			end
		elseif State.stage == "roam" and (b.tries or 0) < 2 then
			-- (stuck on the way, or stopped by a body: have another go)
			b.tries = (b.tries or 0) + 1
			b.taskAt = os.clock() + 0.5
			claims[s.model] = nil
		end
		return
	end
	if soon and b.hides and workspace:GetAttribute("NightSafes") == "ready" then
		local best, bestD = nil, 130
		for _, c in Safes.all() do
			local d = (c.base.Position - root.Position).Magnitude
			if d < bestD then
				best, bestD = c, d
			end
		end
		if best and bestD > 12 then
			walkTo(b, before(best.base, rng:NextNumber(5, 10)), stop)
			return
		end
		task.wait(0.4)
		return
	elseif soon and me.role == "Murderer" then
		local target = prey(me)
		local tr = State.root(target)
		local at = b.darkAt or lightsAt
		local near = tr ~= nil and (tr.Position - root.Position).Magnitude < 26
		if now >= at and (near or now >= at + 8) then
			hooks.lights(me)
			task.wait(0.3)
			return
		end
		if tr and (tr.Position - root.Position).Magnitude > 14 then
			local goal = tr.Position
			walkTo(b, goal, function()
				return stop() or (tr.Position - root.Position).Magnitude < 12
			end)
		end
		task.wait(0.4)
		return
	end
	local goal = spotAbout(root.Position, 15, 110)
	if goal then
		walkTo(b, goal, function()
			return stop() or os.clock() >= (b.taskAt or math.huge)
		end)
	end
	if State.stage == "roam" and os.clock() < (b.taskAt or math.huge) then
		if rng:NextNumber() < 0.15 then
			b.humanoid.Jump = true
		end
		task.wait(rng:NextNumber(0.2, 1.6))
	end
end

-- THE FLICKER AND THE DARK, for a guest: into the nearest open safe, else run about or freeze
local function hide(b: Bot, me: State.Participant)
	local root = State.root(me)
	if root == nil or Safes.holds(me) then
		task.wait(0.3)
		return
	end
	local stamp = State.stage
	if b.hides then
		local best, bestD = nil, 110
		for _, c in Safes.all() do
			local d = (c.base.Position - root.Position).Magnitude
			if c.inside == nil and c.model:GetAttribute("State") == "open" and d < bestD then
				best, bestD = c, d
			end
		end
		if best then
			local c = best
			local there = walkTo(b, before(c.base, 4.4), function()
				return c.inside ~= nil or c.model:GetAttribute("State") ~= "open"
			end)
			if there then
				task.wait(rng:NextNumber(0.1, 0.5))
				Safes.enter(me, c)
			end
			task.wait(0.1)
			return
		end
	end
	if stamp == "blackout" and stillInDark(b) then
		b.humanoid:MoveTo(root.Position)
		task.wait(0.4)
		return
	end
	local goal = spotAbout(root.Position, 15, 60)
	if goal then
		walkTo(b, goal, function()
			return State.stage ~= stamp
		end)
	end
	task.wait(rng:NextNumber(0.1, 0.8))
end

-- the murderer in the dark: after the nearest guest who isn't in a safe
-- (one or two a time, seldom three: players may kill as many as they can, but a bot that never
-- misses would clear a room)
local function hunt(b: Bot, me: State.Participant, hooks: Hooks)
	local n = tonumber(workspace:GetAttribute("NightStop")) or 0
	if b.killStop ~= n then
		b.killStop = n
		local r = rng:NextNumber()
		b.mayKill = if r < 0.55 then 1 elseif r < 0.9 then 2 else 3
	end
	if (b.mayKill or 0) <= 0 then
		hide(b, me)
		return
	end
	local target = prey(me)
	local tr, mr = State.root(target), State.root(me)
	if target == nil or tr == nil or mr == nil then
		task.wait(0.4)
		return
	end
	if me.model and me.model:GetAttribute("Stunned") ~= nil then
		task.wait(0.2)
		return
	end
	local d = (tr.Position - mr.Position).Magnitude
	-- (now and then a throw, not quite where they are)
	if d > 11 and d < 34 and rng:NextNumber() < 0.12 and hooks.clear(mr.Position, tr.Position) then
		mr.CFrame =
			CFrame.lookAt(mr.Position, Vector3.new(tr.Position.X, mr.Position.Y, tr.Position.Z))
		hooks.throw(
			me,
			tr.Position + Vector3.new(rng:NextNumber(-3.5, 3.5), 0, rng:NextNumber(-3.5, 3.5))
		)
		task.wait(0.7)
		if not target.alive then
			b.mayKill = (b.mayKill or 1) - 1
		end
		return
	end
	if d <= Config.BotKillRange then
		hooks.stab(me, target)
		if not target.alive then
			b.mayKill = (b.mayKill or 1) - 1
		end
		task.wait(1)
	elseif d < 12 then
		b.humanoid:MoveTo(tr.Position)
		task.wait(0.15)
	else
		local goal = tr.Position
		local went = walkTo(b, goal, function()
			return State.stage ~= "blackout"
				or (tr.Position - goal).Magnitude > 12
				or (tr.Position - mr.Position).Magnitude < 11
		end)
		if not went then
			task.wait(0.1)
		end
	end
end

-- the bot's mind for the round
function Bots.run(b: Bot, me: State.Participant, hooks: Hooks)
	task.spawn(function()
		while b.running and b.model.Parent and me.alive do
			local stage = State.stage
			if State.phase ~= "Night" then
				task.wait(0.5)
			elseif stage == "roam" then
				roam(b, me, hooks)
				task.wait()
			elseif stage == "blackout" and me.role == "Murderer" then
				hunt(b, me, hooks)
			elseif stage == "flicker" or stage == "blackout" then
				hide(b, me)
			elseif stage == "welcome" then
				-- the first room's open: about it the way players walk, now and then a hop
				local goal = spotIn(State.room)
				if goal then
					walkTo(b, goal, function()
						return State.stage ~= "welcome"
					end)
				end
				if rng:NextNumber() < 0.15 then
					b.humanoid.Jump = true
				end
				task.wait(rng:NextNumber(0.3, 3))
			else
				local r = State.root(me)
				if r then
					b.humanoid:MoveTo(r.Position)
				end
				task.wait(0.3)
			end
		end
	end)
end

------------------------------------------------------------------------------- the lobby's walkers
-- Each lives in the lobby the way a player does, never on a loop (the user, 2026-12-10: "one goes
-- to inventory, stays a while... Others can be standing together as if they're talking... one
-- walking, running around"; then: "you can tell, it's not truly random... way more options and
-- abilities and chances so that they don't just keep repeating"):
--   * A LOT TO DO: the shop's stall, the mirror, a leaderboard, the tree (or a lap of it), a
--     wander, a run, a few hops, going AFK a while, walking up to a player and waving, pairing
--     up with another to talk (turned to each other, a laugh, a wave), a dance or a cheer.
--   * EACH ITS OWN WAY: a personality weights what it picks (a shopper, a talker, a runner, a
--     browser, a quiet one), and drifts to another now and then; never the same thing twice
--     running; its own walking speed and pace; many places to stand at each spot.
--   * Roblox's own R15 emotes (wave, point, laugh, cheer, dance), the ones players use.
--   * AND MOVING LIKE PLAYERS (the user, 2026-12-10: "on the lobby... movement still too similar"):
--     a long walk bends (through a point off the straight line), now and then stops halfway for a
--     look about and goes elsewhere; each hops on the way as much as its own jumpiness; and the
--     fidgets players do: spinning the camera round, jumping on the spot, a circle at a run,
--     strafing side to side, following someone about, pacing.
--   * COMING AND GOING (the user: "sometimes 3 sometimes 6"): Bots.lobbyDrift now and then picks a
--     new number for the lobby (config/Night.Bots.lobby) and someone comes in at the spawn, or
--     someone leaves.

local lobbyFolder: Folder? = nil
local lobbyBots: { Bot } = {}

local EMOTES = {
	wave = "rbxassetid://507770239",
	point = "rbxassetid://507770453",
	cheer = "rbxassetid://507770677",
	laugh = "rbxassetid://507770818",
	dance = "rbxassetid://507771019",
}

type Place = { spots: { Vector3 }, look: Vector3 }
type Places = {
	shop: Place?,
	mirror: Place?,
	boards: { Place },
	tree: Place?,
	treeRing: { Vector3 },
	open: { Vector3 },
	spawn: Vector3?,
	-- things to try to jump onto: the walls, the stall, the gate, the tree (stand at a spot, face
	-- `look`, the thing's face)
	climbs: { Place },
	centre: Vector3, -- the courtyard's middle (to look into, back to a wall)
}

local function rays(): RaycastParams
	local r = RaycastParams.new()
	r.FilterType = Enum.RaycastFilterType.Exclude
	local skip: { Instance } = {}
	if lobbyFolder then
		table.insert(skip, lobbyFolder)
	end
	for _, p in game:GetService("Players"):GetPlayers() do
		if p.Character then
			table.insert(skip, p.Character)
		end
	end
	r.FilterDescendantsInstances = skip
	return r
end

-- the floor under a lobby point (Blender x, y), or nil
local function floorAt(x: number, y: number, r: RaycastParams): Vector3?
	local top = LobbyLayout.Centre + Vector3.new(x, 40, -y)
	local hit = workspace:Raycast(top, Vector3.new(0, -80, 0), r)
	return if hit and hit.Normal.Y > 0.7 then hit.Position else nil
end

local function lobbyPlaces(): Places
	local r = rays()
	local C = LobbyLayout.Centre
	local function world(x: number, y: number): Vector3
		return C + Vector3.new(x, 0, -y)
	end
	-- a place: several floor spots round (x, y), within `spread`, looking at (lx, ly)
	local function place(x: number, y: number, spread: number, lx: number, ly: number): Place?
		local found = {}
		for _ = 1, 6 do
			local at =
				floorAt(x + rng:NextNumber(-spread, spread), y + rng:NextNumber(-spread, spread), r)
			if at then
				table.insert(found, at)
			end
		end
		return if #found > 0 then { spots = found, look = world(lx, ly) } else nil
	end
	local shop, dress = LobbyLayout.ShopPad, LobbyLayout.DressingPad
	local out: Places = {
		-- along the shop's stall (it opens west: the stall's east of the pad)
		-- (both beside their pads, never on them or in front: the player there looks out over
		-- that ground; the user, 2026-12-10, "that skeleton there is kind of blocking it")
		shop = place(
			shop.at[1] - 2,
			shop.at[2] + (if rng:NextNumber() < 0.5 then 11 else -11),
			2,
			shop.at[1] + 12,
			shop.at[2]
		),
		mirror = place(
			dress.at[1] + 3,
			dress.at[2] + (if rng:NextNumber() < 0.5 then 9 else -9),
			1.5,
			dress.mirror[1],
			dress.mirror[2]
		),
		boards = {},
		tree = place(0, -8, 5, 0, 0),
		treeRing = {},
		open = {},
		spawn = floorAt(LobbyLayout.Spawn[1], LobbyLayout.Spawn[2], r),
		climbs = {},
		centre = world(0, 0),
	}
	-- WHAT THERE IS TO JUMP ON (the user, 2026-12-16: "someone is trying to jump on the building,
	-- someone's trying to jump on the tree... jumping on the wall for no reason"): looked for out
	-- from the tree's ring at knee height, the first solid thing each way; and the tree itself,
	-- from its ring inward
	local mid = floorAt(0, 0, r)
	local knee = (if mid then mid.Y else C.Y) + 3
	for k = 0, 15 do
		local a = k / 16 * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local from = Vector3.new(C.X, knee, C.Z) + dir * 14
		local hit = workspace:Raycast(from, dir * 90, r)
		if hit and hit.Instance.CanCollide and math.abs(hit.Normal.Y) < 0.3 then
			local foot = hit.Position + hit.Normal * 2.8
			local off = foot - C
			local at = floorAt(off.X, -off.Z, r)
			if at then
				table.insert(out.climbs, { spots = { at }, look = hit.Position })
			end
		end
	end
	for _, ringAt in out.treeRing do
		local from = ringAt + Vector3.new(0, 3, 0)
		local inward = (Vector3.new(C.X, from.Y, C.Z) - from)
		local hit = workspace:Raycast(from, inward, r)
		if hit and hit.Instance.CanCollide then
			table.insert(out.climbs, { spots = { ringAt }, look = hit.Position })
		end
	end
	for _, b in LobbyLayout.Boards do
		local p = place(b.at[1] + b.normal[1] * 6, b.at[2] + b.normal[2] * 6, 3, b.at[1], b.at[2])
		if p then
			table.insert(out.boards, p)
		end
	end
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		local at = floorAt(math.cos(a) * 12, math.sin(a) * 12, r)
		if at then
			table.insert(out.treeRing, at)
		end
	end
	for _ = 1, 24 do
		local x, y = rng:NextNumber(-34, 34), rng:NextNumber(-34, 20)
		local at = floorAt(x, y, r)
		-- (nowhere on a pad or the ground before it)
		local function clear(pad: any): boolean
			local dx, dy = x - pad.at[1], y - pad.at[2]
			local ahead = dx * pad.open[1] + dy * pad.open[2]
			local aside = math.abs(dx * pad.open[2] - dy * pad.open[1])
			return not (ahead > -2 and ahead < pad.radius + 14 and aside < pad.radius + 3)
		end
		if at and clear(shop) and clear(dress) then
			table.insert(out.open, at)
		end
	end
	return out
end

local function pick<T>(list: { T }): T?
	return if #list > 0 then list[rng:NextInteger(1, #list)] else nil
end

-- A STOP: somewhere players go, with something there to look at (the shop, the mirror, a board,
-- the tree). Every walk ends at one (the user, 2026-12-16: "they just sometimes run and stand in
-- random locations... it should ideally be like points of interest")
local function stop(places: Places): Place?
	local all: { Place } = {}
	for _, p in { places.shop, places.mirror, places.tree } :: { Place? } do
		if p then
			table.insert(all, p)
		end
	end
	for _, p in places.boards do
		table.insert(all, p)
	end
	return pick(all)
end

local function near(p: Vector3, spread: number): Vector3
	return p + Vector3.new(rng:NextNumber(-spread, spread), 0, rng:NextNumber(-spread, spread))
end

local function rootOf(b: Bot): BasePart?
	return b.model:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- an emote, once (the tracks are loaded once per bot)
local emoteTracks: { [Bot]: { [string]: AnimationTrack } } = {}
local function emote(b: Bot, name: string)
	local tracks = emoteTracks[b]
	if tracks == nil then
		tracks = {}
		emoteTracks[b] = tracks
		local animator = b.humanoid:FindFirstChildOfClass("Animator")
		if animator then
			for k, id in EMOTES do
				local a = Instance.new("Animation")
				a.AnimationId = id
				local ok, t = pcall(animator.LoadAnimation, animator, a)
				if ok then
					t.Priority = Enum.AnimationPriority.Action
					tracks[k] = t
				end
			end
		end
	end
	local t = (tracks :: any)[name] :: AnimationTrack?
	if t then
		t.Looped = name == "dance"
		t:Play(0.2)
		if name == "dance" then
			task.delay(rng:NextNumber(4, 9), function()
				t:Stop(0.3)
			end)
		end
	end
end

-- turned to face `point`, over a moment (not snapped)
local function face(b: Bot, point: Vector3)
	local root = rootOf(b)
	if root == nil then
		return
	end
	local flat = Vector3.new(point.X, root.Position.Y, point.Z)
	if (flat - root.Position).Magnitude < 0.2 then
		return
	end
	local from = root.CFrame
	local to = CFrame.lookAt(root.Position, flat)
	local steps = rng:NextInteger(6, 11)
	for k = 1, steps do
		if not b.running or root.Parent == nil then
			return
		end
		root.CFrame = from:Lerp(to, k / steps)
		task.wait(0.03)
	end
end

-- stood about `seconds`, facing `look`: now and then a glance aside, a step, an emote
local function linger(b: Bot, seconds: number, look: Vector3?, emotes: { string }?)
	if look then
		face(b, look)
	end
	local untilAt = os.clock() + seconds
	while b.running and os.clock() < untilAt do
		task.wait(rng:NextNumber(1.8, 6.5))
		if not b.running or os.clock() >= untilAt then
			break
		end
		local root = rootOf(b)
		if root then
			local roll = rng:NextNumber()
			if roll < 0.25 then
				local side = root.CFrame.RightVector * rng:NextNumber(-6, 6)
				face(b, root.Position + root.CFrame.LookVector * 4 + side)
				task.wait(rng:NextNumber(0.6, 2.4))
				if look then
					face(b, look)
				end
			elseif roll < 0.37 then
				b.humanoid:MoveTo(
					root.Position + root.CFrame.RightVector * rng:NextNumber(-2.5, 2.5)
				)
				task.wait(rng:NextNumber(0.6, 1.2))
				if look then
					face(b, look)
				end
			elseif roll < 0.47 and emotes and #emotes > 0 then
				emote(b, emotes[rng:NextInteger(1, #emotes)])
			elseif roll < 0.5 then
				b.humanoid.Jump = true
			end
		end
	end
end

-- a real player standing in the lobby, near enough to walk up to
local function playerNear(b: Bot): Model?
	local root = rootOf(b)
	local best, bestD = nil, 70
	for _, p in game:GetService("Players"):GetPlayers() do
		local c = p.Character
		local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and r and p:GetAttribute("InRound") ~= true then
			local d = (r.Position - root.Position).Magnitude
			if d < bestD then
				best, bestD = c, d
			end
		end
	end
	return best
end

-- how much each hops about as it goes (0: never; players differ a lot)
local jumpiness: { [Bot]: number } = {}

-- to `goal` the way a player goes: a long way bends, sometimes they change their mind halfway
local function stroll(b: Bot, goal: Vector3): boolean
	local root = rootOf(b)
	if root == nil then
		return false
	end
	local hop = jumpiness[b] or 0
	local going = true
	task.spawn(function()
		while going and b.running do
			task.wait(rng:NextNumber(0.35, 1.3))
			if going and rng:NextNumber() < hop then
				b.humanoid.Jump = true
			end
		end
	end)
	local from = root.Position
	local flat = Vector3.new(goal.X - from.X, 0, goal.Z - from.Z)
	if flat.Magnitude > 16 and rng:NextNumber() < 0.65 then
		local perp = Vector3.new(-flat.Z, 0, flat.X).Unit
		local mid = from
			+ flat * rng:NextNumber(0.3, 0.7)
			+ perp * rng:NextNumber(-0.35, 0.35) * flat.Magnitude
		walkTo(b, mid)
		if rng:NextNumber() < 0.14 then
			-- a change of mind: a look about, and off somewhere else
			going = false
			face(b, mid + perp * (if rng:NextNumber() < 0.5 then 6 else -6))
			task.wait(rng:NextNumber(0.4, 2.2))
			return false
		end
	end
	local ok = walkTo(b, goal)
	going = false
	return ok
end

-- PAIRING UP: one waits to talk; the next to want to talk joins it
local waitingToTalk: { bot: Bot, spot: Vector3?, partner: Bot?, untilAt: number }? = nil

local ACTIVITIES: { [string]: (Bot, Places, number) -> () } = {
	shop = function(b, places, pace)
		local p = places.shop
		if p then
			stroll(b, near(pick(p.spots) :: Vector3, 1))
			linger(b, rng:NextNumber(12, 45) * pace, p.look, { "point" })
		end
	end,
	mirror = function(b, places, pace)
		local p = places.mirror
		if p then
			stroll(b, near(pick(p.spots) :: Vector3, 0.8))
			linger(b, rng:NextNumber(8, 28) * pace, p.look, { "dance", "point" })
		end
	end,
	board = function(b, places, pace)
		local p = pick(places.boards)
		if p then
			stroll(b, near(pick(p.spots) :: Vector3, 1))
			linger(b, rng:NextNumber(6, 20) * pace, p.look, { "point" })
		end
	end,
	tree = function(b, places, pace)
		local p = places.tree
		if p then
			stroll(b, near(pick(p.spots) :: Vector3, 1.5))
			linger(b, rng:NextNumber(6, 22) * pace, p.look, nil)
		end
	end,
	lap = function(b, places)
		local ring = places.treeRing
		if #ring > 2 then
			local start = rng:NextInteger(1, #ring)
			local way = if rng:NextNumber() < 0.5 then 1 else -1
			for k = 0, rng:NextInteger(3, #ring) do
				stroll(b, ring[(start + k * way - 1) % #ring + 1])
				if not b.running then
					return
				end
			end
		end
	end,
	wander = function(b, places)
		-- from stop to stop, a look at each
		for _ = 1, rng:NextInteger(1, 2) do
			local p = stop(places)
			if p then
				stroll(b, near(pick(p.spots) :: Vector3, 1.5))
				face(b, p.look)
				task.wait(rng:NextNumber(1.5, 5))
			end
			if not b.running then
				return
			end
		end
	end,
	run = function(b, places)
		-- dashing about, from one thing to the next, hopping
		local last: Place? = nil
		for _ = 1, rng:NextInteger(2, 4) do
			local p = stop(places)
			if p then
				last = p
				walkTo(b, near(pick(p.spots) :: Vector3, 2))
			end
			if rng:NextNumber() < 0.55 then
				b.humanoid.Jump = true
			end
			task.wait(rng:NextNumber(0, 0.8))
		end
		if last then
			face(b, last.look)
		end
	end,
	climb = function(b, places)
		-- at a wall, the stall, the gate or the tree, jumping at it as if to get up there
		local p = pick(places.climbs)
		if p == nil then
			return
		end
		stroll(b, p.spots[1])
		if not b.running then
			return
		end
		face(b, p.look)
		for _ = 1, rng:NextInteger(3, 9) do
			if not b.running then
				return
			end
			b.humanoid:MoveTo(p.look)
			b.humanoid.Jump = true
			task.wait(rng:NextNumber(0.55, 1.0))
		end
		local root = rootOf(b)
		if root then
			b.humanoid:MoveTo(root.Position)
		end
		if rng:NextNumber() < 0.35 then
			emote(b, pick({ "laugh", "point" }) :: string)
		end
		task.wait(rng:NextNumber(0.5, 2))
	end,
	hop = function(b)
		for _ = 1, rng:NextInteger(1, 4) do
			b.humanoid.Jump = true
			task.wait(rng:NextNumber(0.5, 1.1))
		end
		if rng:NextNumber() < 0.4 then
			local root = rootOf(b)
			if root then
				face(b, root.Position - root.CFrame.LookVector * 5)
			end
		end
	end,
	afk = function(b, places, pace)
		-- stood still, like someone gone to get a drink: but somewhere first, facing something
		-- (by the tree, at a board, back to a wall looking into the courtyard, or near a player)
		local roll = rng:NextNumber()
		local board = pick(places.boards)
		local wall = pick(places.climbs)
		local who = playerNear(b)
		local them = who and who:FindFirstChild("HumanoidRootPart") :: BasePart?
		if roll < 0.3 and places.tree then
			stroll(b, near(pick(places.tree.spots) :: Vector3, 1.5))
			face(b, places.tree.look)
		elseif roll < 0.55 and board then
			stroll(b, near(pick(board.spots) :: Vector3, 1))
			face(b, board.look)
		elseif roll < 0.85 and wall then
			stroll(b, wall.spots[1])
			face(b, places.centre)
		elseif them then
			local me = rootOf(b)
			if me then
				local off = (me.Position - them.Position) * Vector3.new(1, 0, 1)
				off = if off.Magnitude > 0.1 then off.Unit else Vector3.xAxis
				stroll(b, them.Position + off * rng:NextNumber(6, 10))
				face(b, them.Position)
			end
		end
		task.wait(rng:NextNumber(20, 70) * pace)
	end,
	show = function(b)
		emote(b, pick({ "dance", "cheer", "wave", "laugh" }) :: string)
		task.wait(rng:NextNumber(3, 8))
	end,
	greet = function(b, _, pace)
		local who = playerNear(b)
		local r = who and who:FindFirstChild("HumanoidRootPart") :: BasePart?
		local me = rootOf(b)
		if r and me then
			local off = (me.Position - r.Position) * Vector3.new(1, 0, 1)
			off = if off.Magnitude > 0.1 then off.Unit else Vector3.xAxis
			stroll(b, r.Position + off * rng:NextNumber(4, 7))
			face(b, r.Position)
			emote(b, "wave")
			linger(b, rng:NextNumber(4, 12) * pace, r.Position, { "laugh", "point" })
		end
	end,
	spin = function(b)
		-- the camera swung round (a player's body turns with it)
		local root = rootOf(b)
		if root then
			local way = if rng:NextNumber() < 0.5 then 1 else -1
			for _ = 1, rng:NextInteger(8, 30) do
				root.CFrame = root.CFrame
					* CFrame.Angles(0, way * math.rad(rng:NextNumber(10, 35)), 0)
				task.wait(0.03)
			end
		end
		task.wait(rng:NextNumber(0.3, 2))
	end,
	bounce = function(b)
		-- jumping on the spot, turning now and then
		for _ = 1, rng:NextInteger(3, 9) do
			b.humanoid.Jump = true
			task.wait(rng:NextNumber(0.55, 0.95))
			if rng:NextNumber() < 0.3 then
				local root = rootOf(b)
				if root then
					root.CFrame = root.CFrame * CFrame.Angles(0, rng:NextNumber(-1.5, 1.5), 0)
				end
			end
		end
	end,
	circle = function(b)
		local root = rootOf(b)
		if root == nil then
			return
		end
		local c = root.Position
		local r = rng:NextNumber(4, 9)
		local a0 = rng:NextNumber(0, math.pi * 2)
		local way = if rng:NextNumber() < 0.5 then 1 else -1
		for k = 1, rng:NextInteger(6, 16) do
			local a = a0 + way * k * math.pi / 4
			b.humanoid:MoveTo(c + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r))
			task.wait(r * 0.75 / 25.6 + 0.05)
		end
	end,
	strafe = function(b)
		local root = rootOf(b)
		if root == nil then
			return
		end
		local c = root.Position
		local side = root.CFrame.RightVector
		for k = 1, rng:NextInteger(3, 8) do
			b.humanoid:MoveTo(c + side * (if k % 2 == 0 then 1 else -1) * rng:NextNumber(2, 5))
			task.wait(rng:NextNumber(0.2, 0.45))
		end
	end,
	follow = function(b, _, pace)
		-- tagging after someone a while: a player now and then, or another walker
		local target: Model? = if rng:NextNumber() < 0.5 then playerNear(b) else nil
		if target == nil then
			local other = pick(lobbyBots)
			target = if other and other ~= b then other.model else nil
		end
		local untilAt = os.clock() + rng:NextNumber(5, 16) * pace
		local behind = rng:NextNumber(3, 7)
		while target and target.Parent and b.running and os.clock() < untilAt do
			local r = target:FindFirstChild("HumanoidRootPart") :: BasePart?
			if r == nil then
				break
			end
			b.humanoid:MoveTo(r.Position - r.CFrame.LookVector * behind)
			if rng:NextNumber() < (jumpiness[b] or 0) * 0.5 then
				b.humanoid.Jump = true
			end
			task.wait(0.35)
		end
	end,
	pace = function(b, places)
		-- back and forth between two stops, a look at each
		local one, two = stop(places), stop(places)
		if one and two then
			for k = 1, rng:NextInteger(2, 4) do
				local p = if k % 2 == 1 then one else two
				walkTo(b, near(pick(p.spots) :: Vector3, 1.5))
				face(b, p.look)
				task.wait(rng:NextNumber(0.4, 1.8))
			end
		end
	end,
	talk = function(b, places, pace)
		local w = waitingToTalk
		if w and w.bot ~= b and w.partner == nil and w.bot.running and os.clock() < w.untilAt then
			-- join the one waiting
			w.partner = b
			while w.spot == nil and b.running and os.clock() < w.untilAt do
				task.wait(0.2)
			end
			local spot = w.spot
			local them = rootOf(w.bot)
			if spot and them then
				local across = (spot - them.Position) * Vector3.new(1, 0, 1)
				stroll(
					b,
					spot + (if across.Magnitude > 0.1 then across.Unit else Vector3.xAxis) * 0.2
				)
				emote(b, "wave")
				linger(b, math.max(4, w.untilAt - os.clock()), them.Position, { "laugh", "point" })
			end
			return
		end
		-- wait a while for someone to want to talk too
		local spot = pick(places.open)
		if spot == nil then
			return
		end
		local me =
			{ bot = b, spot = nil :: Vector3?, partner = nil :: Bot?, untilAt = os.clock() + 8 }
		waitingToTalk = me
		stroll(b, spot)
		local from = os.clock()
		while me.partner == nil and os.clock() - from < 8 and b.running do
			task.wait(0.3)
		end
		if waitingToTalk == me then
			waitingToTalk = nil
		end
		local friend = me.partner
		local mine = rootOf(b)
		if friend and mine then
			-- where they stand: a step off, and how long it goes on
			local side = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1))
			side = if side.Magnitude > 0.1 then side.Unit else Vector3.zAxis
			me.untilAt = os.clock() + rng:NextNumber(15, 50) * pace
			me.spot = mine.Position + side * rng:NextNumber(3, 4.5)
			local theirs = rootOf(friend)
			task.wait(1.5)
			if theirs then
				linger(
					b,
					math.max(4, me.untilAt - os.clock()),
					theirs.Position,
					{ "laugh", "wave", "point" }
				)
			end
		end
	end,
}

-- what each personality likes doing (weights)
local WAYS: { { [string]: number } } = {
	{
		shop = 6,
		mirror = 4,
		board = 2,
		talk = 2,
		wander = 2,
		greet = 1,
		afk = 1,
		show = 1,
		spin = 1,
		pace = 1,
		climb = 1,
	}, -- shopper
	{
		talk = 7,
		greet = 3,
		follow = 3,
		wander = 2,
		show = 2,
		shop = 1,
		tree = 1,
		bounce = 1,
		spin = 1,
		climb = 1,
	}, -- talker
	{
		run = 6,
		bounce = 3,
		circle = 3,
		lap = 2,
		strafe = 2,
		follow = 2,
		wander = 1,
		greet = 1,
		spin = 2,
		climb = 5,
	}, -- runner
	{
		board = 5,
		tree = 3,
		lap = 1,
		wander = 2,
		mirror = 1,
		talk = 2,
		afk = 2,
		pace = 2,
		spin = 1,
		climb = 1,
	}, -- browser
	{ afk = 5, tree = 2, talk = 2, wander = 1, board = 1, spin = 2, strafe = 1 }, -- a quiet one
	{
		follow = 4,
		bounce = 3,
		show = 3,
		greet = 3,
		circle = 2,
		run = 2,
		strafe = 2,
		spin = 2,
		shop = 1,
		climb = 4,
	}, -- a hyper one
}

local function choose(weights: { [string]: number }, last: string?): string
	local total = 0
	for k, w in weights do
		if k ~= last then
			total += w
		end
	end
	local roll = rng:NextNumber() * total
	for k, w in weights do
		if k ~= last then
			roll -= w
			if roll <= 0 then
				return k
			end
		end
	end
	return "wander"
end

-- a bot's life in the lobby
local function live(b: Bot, places: Places, way: number)
	local pace = rng:NextNumber(0.6, 1.5)
	jumpiness[b] = if rng:NextNumber() < 0.35 then 0 else rng:NextNumber(0.05, 0.55)
	local last: string? = nil
	local changeAt = os.clock() + rng:NextNumber(90, 240)
	while b.running and b.model.Parent do
		if os.clock() > changeAt then
			-- moods change
			way = rng:NextInteger(1, #WAYS)
			changeAt = os.clock() + rng:NextNumber(90, 240)
		end
		local what = choose(WAYS[way], last)
		last = what
		local ok, err = pcall(ACTIVITIES[what], b, places, pace)
		if not ok then
			log:warn("lobby bot " .. what .. ": " .. tostring(err))
			task.wait(2)
		end
		task.wait(rng:NextNumber(0.2, 2.5))
	end
	emoteTracks[b] = nil
	jumpiness[b] = nil
end

local lobbyBody: (() -> Model?)? = nil
local lobbyAt: Places? = nil

-- one more walker, called `name`, at `at` (or anywhere in the courtyard)
local function addWalker(name: string, at: Vector3?): Bot?
	local body, places, f = lobbyBody, lobbyAt, lobbyFolder
	if body == nil or places == nil or f == nil then
		return nil
	end
	local m = body()
	if m == nil then
		return nil
	end
	m.Name = name
	local h = m:FindFirstChildOfClass("Humanoid") :: Humanoid
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	CollectionService:AddTag(m, "DoorOpener")
	stand(m, h, at or near(places.open[rng:NextInteger(1, #places.open)], 2), f)
	local b: Bot = { model = m, humanoid = h, running = true }
	playAnims(b)
	table.insert(lobbyBots, b)
	task.delay(rng:NextNumber(0.3, 3), live, b, places, rng:NextInteger(1, #WAYS))
	return b
end

-- `count` walkers in the lobby, called `names` (or new names)
function Bots.lobby(count: number, body: () -> Model?, names: { string }?)
	Bots.lobbyClear()
	if count <= 0 then
		return
	end
	passDoors()
	local f = Instance.new("Folder")
	f.Name = "LobbyBots"
	f.Parent = workspace
	lobbyFolder = f
	lobbyBody = body
	local places = lobbyPlaces()
	if #places.open == 0 then
		log:warn("no lobby floor: no walkers")
		return
	end
	lobbyAt = places
	for _, name in Bots.names(count, names) do
		addWalker(name)
	end
end

-- COMING AND GOING: now and then a new number for the lobby (`want()`), and one comes in at the
-- spawn (like a player joining) or one goes
function Bots.lobbyDrift(want: () -> number)
	task.spawn(function()
		local target = #lobbyBots
		while true do
			-- (back from a tour with more than wanted: they drift off sooner, one at a time)
			task.wait(
				if #lobbyBots > target + 2 then rng:NextNumber(6, 15) else rng:NextNumber(20, 75)
			)
			if lobbyFolder then
				if rng:NextNumber() < 0.6 then
					target = want()
				end
				if #lobbyBots < target then
					local name = Bots.names(1, nil, Bots.lobbyNames())[1]
					local spawn = lobbyAt and lobbyAt.spawn
					addWalker(name, if spawn then near(spawn, 3) else nil)
				elseif #lobbyBots > target and #lobbyBots > 0 then
					local b = table.remove(lobbyBots, rng:NextInteger(1, #lobbyBots)) :: Bot
					b.running = false
					b.model:Destroy()
				end
			end
		end
	end)
end

-- BACK FROM THE TOUR WITH EVERYONE (the user, 2026-12-16: "once it's over, they teleport way too
-- fast, and then I'm left alone, which can make me suspect I was playing with bots... don't have
-- them teleport so fast in the lobby"): the tour's bots, called `names`, come into the lobby the
-- moment the players do (services/Rounds' endRound), round `at` where the players land, a few at a
-- time as screens catch up; the ones already walking stay. Too many: lobbyDrift sends them off one
-- by one.
function Bots.lobbyReturn(names: { string }, at: Vector3, body: () -> Model?)
	if lobbyFolder == nil then
		passDoors()
		local f = Instance.new("Folder")
		f.Name = "LobbyBots"
		f.Parent = workspace
		lobbyFolder = f
	end
	lobbyBody = lobbyBody or body
	if lobbyAt == nil then
		local places = lobbyPlaces()
		if #places.open == 0 then
			return
		end
		lobbyAt = places
	end
	local r = rays()
	for k, name in names do
		task.delay((k - 1) * rng:NextNumber(0.05, 0.25), function()
			local a = rng:NextNumber(0, math.pi * 2)
			local d = rng:NextNumber(3, 9)
			local top = at + Vector3.new(math.cos(a) * d, 20, math.sin(a) * d)
			local hit = workspace:Raycast(top, Vector3.new(0, -60, 0), r)
			addWalker(name, if hit and hit.Normal.Y > 0.7 then hit.Position else nil)
		end)
	end
end

-- the walkers' names
function Bots.lobbyNames(): { string }
	local names = {}
	for _, b in lobbyBots do
		table.insert(names, b.model.Name)
	end
	return names
end

-- the walkers gone: their names
function Bots.lobbyClear(): { string }
	local names = {}
	for _, b in lobbyBots do
		b.running = false
		table.insert(names, b.model.Name)
	end
	table.clear(lobbyBots)
	if lobbyFolder then
		lobbyFolder:Destroy()
		lobbyFolder = nil
	end
	return names
end

-- down to `count` walkers (a player came in: one of them wanders off)
function Bots.lobbyTrim(count: number)
	while #lobbyBots > math.max(count, 0) do
		local b = table.remove(lobbyBots) :: Bot
		b.running = false
		b.model:Destroy()
	end
end

function Bots.stop(b: Bot)
	b.running = false
end

function Bots.clear()
	if folder then
		folder:Destroy()
		folder = nil
	end
end

return Bots
