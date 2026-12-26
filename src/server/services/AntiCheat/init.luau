--!strict
-- AntiCheat  (server service)  Skullduggery
--
-- OWNS: the server's check on how everyone moves (2026-12-10, before the play-test: the launch
-- audit's one gap; "Exploiters could fly or teleport... teleport-stab"). Roblox gives each player's
-- own screen the say over where their body is, so an exploit can move it anywhere; this catches
-- the moves no legitimate player can make and writes them down.
--   * TOO FAR, TOO FAST: a body has studs to spend, filling at its speed (PACE over it) up to a
--     burst (BANK s of it, and BURST) for a lagged packet; a ghost at its flying speed
--     (config/Night.Ghost.fly). Spent, not per check, since 2026-12-25: every check used to give
--     the whole burst again, so twice the speed passed, and more by asking for checks (a stab, a
--     coin) many times a second.
--   * THROUGH A WALL (2026-12-25): a guest on a tour, from one check to the next, with the map's own
--     wall between, a body's width either side too (so cutting a doorway's corner is fine). A leap
--     after lag may cross one now and then (LEAP_WALL).
--   * FLYING: off the ground (nothing under the feet within FLOOR studs) for longer than any jump
--     or fall without going down. Ghosts fly: never them.
--   * WHAT HAPPENS: NOTHING TO THEM. Written down (`flag`: the server's log, the analytics' "OddMove",
--     `Suspicion` in their profile) and never moved, slowed or kicked (the user, 2026-12-26: "just
--     returning people, that's a very bad bug... We can just log it"). Till then it put them back.
--     After a leap a stab, a throw and a coin wait a second (LEAP_WAIT): nobody's told, it only
--     takes the point out of teleporting to someone.
--   * A LAGGING PLAYER catches up in one leap when their connection comes back: BANK seconds of
--     running is let through as it is. Only the stab and the coins wait (LEAP_WAIT) after one.
--   * THE GAME'S OWN MOVES are told: AntiCheat.allow(player, seconds) before any server teleport
--     (services/Rounds, services/Night's place(), the ghost's lift); a new body starts clean. The
--     inventory pad's own snap to its middle (controllers/Wardrobe) is let be. A move a PLAYER can
--     ask for (the lobby's SHOP/INVENTORY buttons, services/Lobby) is AntiCheat.moved(player, to):
--     no free window, only the spot it sent them to counts (an allow() there was free noclip
--     every second; the pre-launch check, 2026-12-19).
--   * CHECKED AT ONCE before anything reach-tested (a stab, a coin): AntiCheat.now(player), so a
--     teleport and a stab in the same moment is caught before the stab, not a quarter second
--     after (2026-12-19).
--   * CLIMBING is let off the air time only, and only with something beside them to climb: a client
--     says its own body is climbing, so that was a free pass to fly (2026-12-19, 2026-12-25).
-- Long term: Roblox's Server Authority (Workspace.AuthorityMode) makes the server own movement.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local LobbyLayout = require(ReplicatedStorage.Shared.config.LobbyLayout)
local Maps = require(ReplicatedStorage.Shared.config.Maps)
local NightConfig = require(ReplicatedStorage.Shared.config.Night)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Analytics = require(script.Parent.Analytics)
local Data = require(script.Parent.Data)

local log = Logger.new("AntiCheat")

local AntiCheat = {}

local CHECK = 0.1 -- s between checks
local PACE = 1.25 -- how much faster than their speed a body may go for long
local BANK = 1.5 -- s of their speed it may cover at once (lag catching up)
local LEAP = 0.5 -- s of their speed in one check: a leap, lag or a cheat, nobody can say which
local LEAP_WAIT = 1 -- s after one with no stab and no coin
local LEAP_WALL = 8 -- s between leaps let through a wall
local BURST = 6 -- studs more
local LIFT = 26 -- studs up at once (a jump is 7; a staircase after a lag is 20)
local SETTLE = 1.5 -- s to arrive where the server just put them
local WIDE = 2.5 -- studs either side a wall must also reach
local PRACTICE = 200 -- studs from the middle of the tutorial's room
local FLOOR = 9 -- studs: ground this near under the feet counts
local AIR_MOST = 3 -- s off the ground without falling before it's flying
local NOTE_EVERY = 20 -- s before the same thing is written down again
local PAD_SNAP = 9 -- studs round the inventory pad its snap may move you

type Watch = {
	noted: { [string]: number }, -- when each kind of odd move was last written down
	last: Vector3, -- where they were at the last check
	at: number, -- when (os.clock)
	studs: number, -- how far they may still go across
	lift: number, -- and up
	astray: boolean, -- just moved by the server, and not there yet
	allowUntil: number,
	landTo: Vector3?, -- AntiCheat.moved: where the server just sent them
	landUntil: number,
	airSince: number?,
	airY: number,
	leaptAt: number,
	wallAt: number, -- the last leap let through a wall
}
local watching: { [Player]: Watch } = {}

local function rootOf(player: Player): (BasePart?, Humanoid?)
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	local h = c and c:FindFirstChildOfClass("Humanoid")
	return root, h
end

local function fresh(player: Player)
	local root = rootOf(player)
	local at = if root then root.Position else Vector3.zero
	watching[player] = {
		noted = {},
		last = at,
		at = os.clock(),
		studs = 0,
		lift = 0,
		astray = false,
		allowUntil = os.clock() + 3,
		landTo = nil,
		landUntil = 0,
		airSince = nil,
		airY = 0,
		leaptAt = -99,
		wallAt = -99,
	}
end

-- the server is about to move `player` itself: anything goes for `seconds`
function AntiCheat.allow(player: Player?, seconds: number?)
	if player == nil then
		return
	end
	local w = watching[player]
	if w then
		w.allowUntil = math.max(w.allowUntil, os.clock() + (seconds or 2))
		w.airSince = nil
	end
end

-- the server just moved `player` to `to`: they've a moment to arrive there. Ends an allow(): said after every move, so none leaves free seconds
function AntiCheat.moved(player: Player?, to: Vector3)
	local w = player and watching[player]
	if w then
		w.last, w.at, w.airSince = to, os.clock(), nil
		w.allowUntil = 0
		w.landTo, w.landUntil = to, os.clock() + SETTLE
	end
end

-- NOTED, AND LEFT ALONE: the log, the analytics and their own record (a name with a lot of these is
-- worth watching). The watch starts again from where they now are.
local function flag(player: Player, w: Watch, pos: Vector3, why: string, how: number)
	w.airSince = nil
	w.last = pos
	w.studs = 0
	local now = os.clock()
	if now - (w.noted[why] or -99) < NOTE_EVERY then
		return
	end
	w.noted[why] = now
	local data = Data.get(player)
	local count = 0
	if data then
		local k = data.Suspicion
		k.Count += 1
		k.Last = os.time()
		k.Why[why] = (k.Why[why] or 0) + 1
		count = k.Count
	end
	Analytics.event(player, "OddMove", 1, { why })
	log:warn("odd move, left alone", {
		player = player.Name,
		why = why,
		by = math.floor(how * 10) / 10,
		ever = count,
		at = tostring(Vector3.new(math.floor(pos.X), math.floor(pos.Y), math.floor(pos.Z))),
	})
end

local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Exclude
rays.IgnoreWater = false

local function onGround(player: Player, root: BasePart): boolean
	rays.FilterDescendantsInstances = { player.Character :: Instance }
	local down = Vector3.new(0, -FLOOR, 0)
	-- (as wide as a body: on the edge of a ledge there's nothing straight under them)
	return workspace:Raycast(root.Position, down, rays) ~= nil
		or workspace:Spherecast(root.Position, 1.5, down, rays) ~= nil
end

local function nearPad(p: Vector3): boolean
	local pad = LobbyLayout.DressingPad
	local at = LobbyLayout.Centre + Vector3.new(pad.at[1], 0, -pad.at[2])
	return (Vector3.new(p.X, 0, p.Z) - Vector3.new(at.X, 0, at.Z)).Magnitude < PAD_SNAP
end

-- something to climb beside them (not their own body, not another's)
local near = OverlapParams.new()
near.FilterType = Enum.RaycastFilterType.Exclude
near.RespectCanCollide = true
near.MaxParts = 1
local function canClimb(player: Player, root: BasePart): boolean
	near.FilterDescendantsInstances = { player.Character :: Instance }
	return #workspace:GetPartBoundsInRadius(root.Position, 4, near) > 0
end

-- the tour's map between two points, and a body's width either side of them
local walls = RaycastParams.new()
walls.FilterType = Enum.RaycastFilterType.Include
walls.RespectCanCollide = true
local function throughWall(from: Vector3, to: Vector3): boolean
	local way = to - from
	local across = Vector3.new(way.X, 0, way.Z)
	if across.Magnitude < 0.5 then
		return false
	end
	local map = workspace:FindFirstChild(Maps.current().model)
	if map == nil then
		return false
	end
	walls.FilterDescendantsInstances = { map }
	-- (a floor's edge on the way down off a balcony is no wall)
	local hit = workspace:Raycast(from, way, walls)
	if hit == nil or math.abs(hit.Normal.Y) > 0.6 then
		return false
	end
	local side = Vector3.new(-across.Z, 0, across.X).Unit * WIDE
	return workspace:Raycast(from + side, way, walls) ~= nil
		and workspace:Raycast(from - side, way, walls) ~= nil
end

local function check(player: Player, w: Watch)
	local root, h = rootOf(player)
	if root == nil or h == nil or h.Health <= 0 then
		return
	end
	local now = os.clock()
	local pos = root.Position
	local span = math.max(now - w.at, 0)
	w.at = now
	local ghost = player:GetAttribute("Ghost") == true
	local speed = math.max(h.WalkSpeed, 16)
	if ghost then
		speed = math.max(speed, NightConfig.Ghost.fly)
	end
	w.studs = math.min(w.studs + speed * PACE * span, speed * BANK + BURST)
	w.lift = math.min(w.lift + speed * span, if ghost then speed * BANK + BURST else LIFT)
	w.astray = false
	if now < w.allowUntil or root.Anchored then
		w.last, w.airSince, w.landTo = pos, nil, nil
		return
	end
	-- (in the tutorial, services/Practice: a room of their own, where their own screen stands them)
	local room = player:GetAttribute("Practising")
	if typeof(room) == "Vector3" then
		if (pos - room).Magnitude > PRACTICE then
			flag(player, w, pos, "out of the tutorial", (pos - room).Magnitude - PRACTICE)
		end
		w.last, w.airSince, w.landTo = pos, nil, nil
		return
	end
	-- (sent somewhere by the server: their screen may still say the old spot for a moment)
	local landTo = w.landTo
	if landTo then
		if now < w.landUntil then
			local since = SETTLE - (w.landUntil - now)
			if (pos - landTo).Magnitude < BURST * 2 + speed * since then
				w.last = pos
			else
				w.astray = true
			end
			return
		end
		w.landTo = nil
	end
	local step = pos - w.last
	-- TOO FAR, TOO FAST (across the ground; falling is free, rising a jump's worth)
	if not nearPad(pos) then
		local flat = Vector3.new(step.X, 0, step.Z).Magnitude
		if flat > w.studs then
			w.leaptAt = now
			flag(player, w, pos, "too far", flat - w.studs)
			return
		end
		w.studs -= flat
		if flat > speed * LEAP + BURST then
			w.leaptAt = now
		end
	end
	if step.Y > w.lift then
		w.leaptAt = now
		w.lift = 0
		flag(player, w, pos, "too high", step.Y - w.lift)
		return
	end
	w.lift -= math.max(step.Y, 0)
	if not ghost and player:GetAttribute("InRound") == true and throughWall(w.last, pos) then
		if w.leaptAt ~= now or now - w.wallAt < LEAP_WALL then
			flag(player, w, pos, "through a wall", step.Magnitude)
			return
		end
		w.wallAt = now
	end
	-- FLYING
	if not ghost then
		local climbing = h:GetState() == Enum.HumanoidStateType.Climbing and canClimb(player, root)
		if climbing or onGround(player, root) then
			w.airSince = nil
		elseif w.airSince == nil then
			w.airSince, w.airY = now, pos.Y
		elseif now - (w.airSince :: number) > AIR_MOST and pos.Y > w.airY - 4 then
			flag(player, w, pos, "flying", now - (w.airSince :: number))
			return
		end
	end
	w.last = pos
end

-- check `player` this moment (before a reach test), so a leap counts at once (AntiCheat.leapt)
function AntiCheat.now(player: Player?)
	local w = player and watching[player]
	if player and w then
		local ok, why = pcall(check, player, w)
		if not ok then
			log:warn("check failed", { why = tostring(why) })
		end
	end
end

-- just leapt, or not yet where the server put them (no stab, no coin)
function AntiCheat.leapt(player: Player?): boolean
	if player == nil then
		return false
	end
	local w = watching[player]
	return w ~= nil and (w.astray or os.clock() - w.leaptAt < LEAP_WAIT)
end

function AntiCheat.init()
	local function watch(player: Player)
		player.CharacterAdded:Connect(function()
			fresh(player)
		end)
		if player.Character then
			fresh(player)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		watching[p] = nil
	end)
end

function AntiCheat.start()
	local since = 0
	RunService.Heartbeat:Connect(function(dt)
		since += dt
		if since < CHECK then
			return
		end
		since = 0
		for player, w in watching do
			local ok, why = pcall(check, player, w)
			if not ok then
				log:warn("check failed", { why = tostring(why) })
			end
		end
	end)
	log:info("watching movement")
end

return AntiCheat
