--!strict
-- AntiCheat  (server service)  Skullduggery
--
-- OWNS: the server's check on how everyone moves (2026-12-10, before the play-test: the launch
-- audit's one gap; "Exploiters could fly or teleport... teleport-stab"). Roblox gives each player's
-- own screen the say over where their body is, so an exploit can move it anywhere; this catches
-- the moves no legitimate player can make and puts them back.
--   * TOO FAR, TOO FAST: each check (CHECK s) a body may cover its speed for that time, with room
--     for lag (SLACK) and bursts; a ghost its flying speed (config/Night.Ghost.fly).
--   * FLYING: off the ground (nothing under the feet within FLOOR studs) for longer than any jump
--     or fall without going down. Ghosts fly: never them.
--   * WHAT HAPPENS: put back where they last were, fairly; a strike. Strikes fade (FORGIVE a
--     second); KICK_AT of them at once, and they're removed. A player put back can't stab for a
--     moment ("MovedBackAt", services/Night's stab), so a teleport-stab never lands.
--   * THE GAME'S OWN MOVES are told: AntiCheat.allow(player, seconds) before any server teleport
--     (services/Rounds, services/Night's place(), the ghost's lift); a new body starts clean. The
--     inventory pad's own snap to its middle (controllers/Wardrobe) is let be. A move a PLAYER can
--     ask for (the lobby's SHOP/INVENTORY buttons, services/Lobby) is AntiCheat.moved(player, to):
--     no free window, only the spot it sent them to counts (an allow() there was free noclip
--     every second; the pre-launch check, 2026-12-19).
--   * CHECKED AT ONCE before anything reach-tested (a stab, a coin): AntiCheat.now(player), so a
--     teleport and a stab in the same moment is caught before the stab, not a quarter second
--     after (2026-12-19).
--   * CLIMBING is let off rising and the air time only, never the speed across: a client says its
--     own body is climbing, so that was a free pass to fly (2026-12-19).
-- Long term: Roblox's Server Authority (Workspace.AuthorityMode) makes the server own movement.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local LobbyLayout = require(ReplicatedStorage.Shared.config.LobbyLayout)
local NightConfig = require(ReplicatedStorage.Shared.config.Night)
local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("AntiCheat")

local AntiCheat = {}

local CHECK = 0.25 -- s between checks
local SLACK = 1.5 -- how much faster than their speed a body may seem to go (lag catching up)
local BURST = 6 -- studs more, once, for a lagged packet
local FLOOR = 9 -- studs: ground this near under the feet counts
local AIR_MOST = 3 -- s off the ground without falling before it's flying
local FORGIVE = 0.1 -- strikes forgiven a second
local KICK_AT = 25 -- strikes at once: removed
local PAD_SNAP = 9 -- studs round the inventory pad its snap may move you

type Watch = {
	good: Vector3, -- the last place they were fairly
	at: number, -- when (os.clock)
	allowUntil: number,
	landTo: Vector3?, -- AntiCheat.moved: where the server just sent them
	landUntil: number,
	airSince: number?,
	airY: number,
	strikes: number,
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
	watching[player] = {
		good = if root then root.Position else Vector3.zero,
		at = os.clock(),
		allowUntil = os.clock() + 3,
		landTo = nil,
		landUntil = 0,
		airSince = nil,
		airY = 0,
		strikes = if watching[player] then watching[player].strikes else 0,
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

-- the server just moved `player` to `to`, at their asking: they've a moment to arrive there, and
-- anywhere else they turn up is put back to it
function AntiCheat.moved(player: Player?, to: Vector3)
	local w = player and watching[player]
	if w then
		w.good, w.at, w.airSince = to, os.clock(), nil
		w.landTo, w.landUntil = to, os.clock() + 1
	end
end

-- put back, and a strike
local function back(player: Player, w: Watch, root: BasePart, why: string, how: number)
	local c = player.Character
	if c then
		c:PivotTo(CFrame.new(w.good) * root.CFrame.Rotation)
	end
	root.AssemblyLinearVelocity = Vector3.zero
	w.strikes += 1
	w.airSince = nil
	w.at = os.clock()
	player:SetAttribute("MovedBackAt", workspace:GetServerTimeNow())
	log:warn(
		"put back",
		{ player = player.Name, why = why, by = math.floor(how * 10) / 10, strikes = w.strikes }
	)
	if w.strikes >= KICK_AT then
		log:warn("removed", { player = player.Name })
		player:Kick("Disconnected: unusual movement.")
	end
end

local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Exclude
rays.IgnoreWater = false

local function onGround(player: Player, root: BasePart): boolean
	rays.FilterDescendantsInstances = { player.Character :: Instance }
	return workspace:Raycast(root.Position, Vector3.new(0, -FLOOR, 0), rays) ~= nil
end

local function nearPad(p: Vector3): boolean
	local pad = LobbyLayout.DressingPad
	local at = LobbyLayout.Centre + Vector3.new(pad.at[1], 0, -pad.at[2])
	return (Vector3.new(p.X, 0, p.Z) - Vector3.new(at.X, 0, at.Z)).Magnitude < PAD_SNAP
end

local function check(player: Player, w: Watch, dt: number)
	local root, h = rootOf(player)
	if root == nil or h == nil or h.Health <= 0 then
		return
	end
	local now = os.clock()
	local pos = root.Position
	if now < w.allowUntil or root.Anchored then
		w.good, w.at, w.airSince = pos, now, nil
		return
	end
	-- (sent somewhere by the server: their screen may still say the old spot for a moment)
	local landTo = w.landTo
	if landTo then
		-- (arrived; or out of time, and judged from there: anywhere else is put back to it)
		local arrived = (pos - landTo).Magnitude < BURST * 2
		if not arrived and now < w.landUntil then
			return
		end
		w.landTo = nil
	end
	local climbing = h:GetState() == Enum.HumanoidStateType.Climbing
	local ghost = player:GetAttribute("Ghost") == true
	-- TOO FAR, TOO FAST (across the ground; falling is free, rising a jump's worth)
	local speed = math.max(h.WalkSpeed, 16)
	if ghost then
		speed = math.max(speed, NightConfig.Ghost.fly)
	end
	local span = now - w.at
	local flat = Vector3.new(pos.X - w.good.X, 0, pos.Z - w.good.Z).Magnitude
	local most = speed * span * SLACK + BURST
	local up = pos.Y - w.good.Y
	local upMost = if ghost then NightConfig.Ghost.fly * span * SLACK + BURST else 14 + 20 * span
	if flat > most and not nearPad(pos) then
		back(player, w, root, "too far", flat - most)
		return
	end
	if up > upMost and not climbing then
		back(player, w, root, "too high", up - upMost)
		return
	end
	-- FLYING
	if not ghost then
		if climbing or onGround(player, root) then
			w.airSince = nil
		elseif w.airSince == nil then
			w.airSince, w.airY = now, pos.Y
		elseif now - (w.airSince :: number) > AIR_MOST and pos.Y > w.airY - 4 then
			back(player, w, root, "flying", now - (w.airSince :: number))
			return
		end
	end
	-- fair: the new good place (only where they stand, or a moment into a jump)
	if w.airSince == nil or now - (w.airSince :: number) < 0.6 then
		w.good = pos
	end
	w.at = now
	w.strikes = math.max(0, w.strikes - FORGIVE * dt)
end

-- check `player` this moment (before a reach test): a move no one could make is put back now, and
-- MovedBackAt says so
function AntiCheat.now(player: Player?)
	local w = player and watching[player]
	if player and w then
		local ok, why = pcall(check, player, w, os.clock() - w.at)
		if not ok then
			log:warn("check failed", { why = tostring(why) })
		end
	end
end

-- put back in the last two seconds (no stab, no coin)
function AntiCheat.movedBack(player: Player?): boolean
	return player ~= nil
		and workspace:GetServerTimeNow() - (player:GetAttribute("MovedBackAt") or -99) < 2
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
		local step = since
		since = 0
		for player, w in watching do
			local ok, why = pcall(check, player, w, step)
			if not ok then
				log:warn("check failed", { why = tostring(why) })
			end
		end
	end)
	log:info("watching movement")
end

return AntiCheat
