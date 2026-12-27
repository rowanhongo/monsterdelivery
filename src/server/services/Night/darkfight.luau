--!strict
-- Night/darkfight  (server)  Skullduggery
--
-- LIGHTS OUT IS A FIGHT (the user, 2026-12-26: "when now it's lights off, they switch off all the lamps,
-- and then you get your gun, so you can shoot... only the eyes of the killer glow in the dark... every
-- time you shoot, it like does a spark, and then you can see a bit"):
--   * THE THROW: the murderer's knife flies straight ahead, one a second, into the first guest in its
--     way; walls stop it.
--   * THE REVOLVERS: every guest's is in hand in the dark, 3 BULLETS FOR THE WHOLE ROUND ("Everyone only
--     has 3 bullets. So you have to use them wisely"). A hit STUNS the murderer, never kills: the vote
--     still decides. A guest in the way isn't hurt.
-- The screens draw it (controllers/Night/fight); this decides. services/Night hands over what it alone
-- knows (`Hooks`).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.config.Night)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)
local Own = require(ReplicatedStorage.Shared.util.Own)
local Hands = require(script.Parent.hands)
local Safes = require(script.Parent.safes)
local State = require(script.Parent.state)

local log = Logger.new("DarkFight")

type Participant = State.Participant
export type Hooks = {
	armed: (Participant) -> boolean, -- may they use what's in their hand just now
	kill: (Participant, Participant) -> (),
	reach: (Vector3, Vector3, number) -> number, -- how far that way before a wall
	swung: (Participant) -> boolean, -- just stabbed
}

local Fight = {}

local G, T = Config.Guns, Config.Throw
local hooks: Hooks
local bullets: { [string]: number } = {}
local last: { [string]: number } = {}
local immune: { [string]: number } = {}
local stunned: { [string]: { humanoid: Humanoid, walk: number, jump: number, model: Model } } = {}
local botTry: { [string]: number } = {}
local rng = Random.new()
local open = false -- the weapons are out: nothing in the air lands once they're put away

local function setBullets(p: Participant, n: number)
	bullets[p.id] = n
	if p.player then
		Own.set(p.player, "Bullets", n)
	end
end

-- WHERE EVERYONE WAS a moment ago, kept while the weapons are out
type Spot = { t: number, at: Vector3 }
local past: { [string]: { Spot } } = {}
RunService.Heartbeat:Connect(function()
	if not open then
		if next(past) then
			table.clear(past)
		end
		return
	end
	local now = workspace:GetServerTimeNow()
	for _, q in State.living() do
		local r = State.root(q)
		if r then
			local list = past[q.id] or {}
			past[q.id] = list
			table.insert(list, { t = now, at = r.Position })
			while list[1] and list[1].t < now - 0.8 do
				table.remove(list, 1)
			end
		end
	end
end)

-- how long ago what a player had on their screen as they fired (at `sent`, their clock) was: up, down,
-- and the smoothing between
local function lag(p: Participant, sent: any, cap: number): number
	if p.player == nil or type(sent) ~= "number" or sent ~= sent then
		return 0
	end
	local up = math.clamp(workspace:GetServerTimeNow() - sent, 0, cap)
	return math.min(up * 2 + 0.1, cap)
end

local function was(q: Participant, ago: number): Vector3?
	local r = State.root(q)
	if r == nil then
		return nil
	end
	local best, gap = r.Position, ago
	local t = workspace:GetServerTimeNow() - ago
	for _, s in past[q.id] or {} do
		if math.abs(s.t - t) < gap then
			best, gap = s.at, math.abs(s.t - t)
		end
	end
	return best
end

-- where a shot or a throw starts: over their head, where they look from (controllers/Night/aimcam)
local function eye(root: BasePart): Vector3
	local up = hooks.reach(root.Position, Vector3.yAxis, G.eye)
	return root.Position + Vector3.new(0, if up < G.eye then math.max(up - 0.3, 1) else up, 0)
end

-- the round begins: every guest's three
function Fight.begin(h: Hooks)
	hooks = h
	for _, t in { bullets, last, immune, stunned, botTry } :: { any } do
		table.clear(t)
	end
	for _, p in State.participants do
		setBullets(p, if p.role == "Murderer" then 0 else G.bullets)
	end
end

-- how far off the line from `from` along `dir` a body was, `ago` seconds back, and how far along (nil:
-- not in the way, or the far side of a wall from it)
local function off(
	p: Participant,
	from: Vector3,
	dir: Vector3,
	long: number,
	ago: number
): (number?, number)
	local middle = was(p, ago)
	if middle == nil then
		return nil, 0
	end
	local best, at, side = nil, 0, Vector3.zero
	for _, up in { -2.2, 0, 2.4 } do
		local to = middle + Vector3.new(0, up, 0) - from
		local along = math.clamp(to:Dot(dir), 0, long)
		local d = (to - dir * along).Magnitude
		if best == nil or d < best then
			best, at, side = d, along, to - dir * along
		end
	end
	if best and best > 0.3 and best < 4 then
		if hooks.reach(from + dir * at, side.Unit, best) < best - 0.1 then
			return nil, 0
		end
	end
	return best, at
end

local function way(from: Vector3, at: any, facing: Vector3): Vector3
	if typeof(at) == "Vector3" and at == at then
		local to = at - from
		if to.Magnitude > 0.5 and to.Magnitude < 5000 then
			return to.Unit
		end
	end
	return facing
end

------------------------------------------------------------------------------- the stun

function Fight.stunned(p: Participant): boolean
	return stunned[p.id] ~= nil
end

local function free(id: string)
	local s = stunned[id]
	if s == nil then
		return
	end
	stunned[id] = nil
	s.model:SetAttribute("Stunned", nil)
	if s.humanoid.Parent then
		s.humanoid.WalkSpeed = s.walk
		s.humanoid.JumpHeight = s.jump
	end
end

-- (all let go: the lights are coming on, and a murderer frozen in them would be named by it)
function Fight.lightsOn()
	open = false
	for id in table.clone(stunned) do
		free(id)
	end
end

local function stun(p: Participant): boolean
	local m = p.model
	local h = m and m:FindFirstChildOfClass("Humanoid")
	local now = os.clock()
	if m == nil or h == nil or stunned[p.id] or now < (immune[p.id] or 0) then
		return false
	end
	immune[p.id] = now + G.stun + G.immune
	stunned[p.id] = { humanoid = h, walk = h.WalkSpeed, jump = h.JumpHeight, model = m }
	h.WalkSpeed = 0
	h.JumpHeight = 0
	m:SetAttribute("Stunned", workspace:GetServerTimeNow() + G.stun)
	local mine = stunned[p.id]
	task.delay(G.stun, function()
		if stunned[p.id] == mine then
			free(p.id)
		end
	end)
	return true
end

------------------------------------------------------------------------------- the revolver

function Fight.shoot(p: Participant, at: any, sent: any)
	if p.role == "Murderer" or (bullets[p.id] or 0) <= 0 or not hooks.armed(p) then
		return
	end
	local now = os.clock()
	if now - (last[p.id] or 0) < G.cooldown * 0.7 then
		return
	end
	local root = State.root(p)
	if root == nil or p.model == nil then
		return
	end
	last[p.id] = now
	local from = eye(root)
	local dir = way(from, at, root.CFrame.LookVector)
	local long = hooks.reach(from, dir, G.range)
	setBullets(p, bullets[p.id] - 1)
	Hands.shoot(p.model, dir)
	local hit = false
	for _, q in State.living() do
		if q.role == "Murderer" and q ~= p and not Safes.holds(q) then
			-- (the nearest it came, a tenth of a second either way: nobody's clock is exact)
			local back = lag(p, sent, G.rewind)
			local d, along = nil, 0
			for _, ago in if back > 0 then { back - 0.1, back - 0.05, back, back + 0.05 } else { 0 } do
				local o, a = off(q, from, dir, long, math.max(ago, 0))
				if o and (d == nil or o < d) then
					d, along = o, a
				end
			end
			if d and d <= G.radius then
				hit = true
				long = math.max(along, 1)
				local fresh = stun(q)
				State.tell(p, "NightEvent", "shotHit", { fresh = fresh })
				if fresh then
					State.tell(q, "NightEvent", "stunned", { seconds = G.stun })
				end
			end
		end
	end
	log:info("shot in the dark", { by = p.id, left = bullets[p.id], hit = hit })
	Net.fireAllClients("NightEvent", "darkShot", {
		from = Hands.muzzle(p.model) or from,
		to = from + dir * long,
		by = if p.player then p.player.UserId else 0,
	})
end

------------------------------------------------------------------------------- the throw

function Fight.throw(p: Participant, at: any, sent: any)
	if p.role ~= "Murderer" or hooks.swung(p) or not hooks.armed(p) then
		return
	end
	local now = os.clock()
	if now - (last[p.id] or 0) < T.cooldown * (if p.player then 0.75 else 1) then
		return
	end
	local root = State.root(p)
	if root == nil or p.model == nil then
		return
	end
	last[p.id] = now
	local from = eye(root)
	local back = lag(p, sent, T.rewind)
	local dir = way(from, at, root.CFrame.LookVector)
	local long = hooks.reach(from, dir, T.range)
	log:info("throw", { by = p.id, reach = math.floor(long) })
	Hands.throw(p.model)
	-- (seen to leave their hand)
	local hand = root.Position + Vector3.new(0, 1, 0)
	local seen = from + dir * long - hand
	Net.fireAllClients("NightEvent", "knife", {
		from = hand,
		dir = seen.Unit,
		long = seen.Magnitude,
		by = if p.player then p.player.UserId else 0,
	})
	task.spawn(function()
		local gone = 0
		while gone < long do
			local step = math.min(T.speed * RunService.Heartbeat:Wait(), long - gone)
			if not open or State.stage ~= "blackout" or State.phase ~= "Night" then
				return
			end
			local victim: Participant?, first = nil, math.huge
			for _, q in State.living() do
				if q ~= p and not Safes.holds(q) then
					local d, along = off(q, from + dir * gone, dir, step, back)
					if d and d <= T.radius and along < first then
						victim, first = q, along
					end
				end
			end
			if victim then
				hooks.kill(p, victim)
				return
			end
			gone += step
		end
	end)
end

-- (a stab and a throw share the one hand)
function Fight.busy(p: Participant): boolean
	return p.role == "Murderer" and os.clock() - (last[p.id] or 0) < Config.StabCooldown * 0.6
end

------------------------------------------------------------------------------- the bots' shots

-- a bot fires at eyes it can see, now and then, and mostly misses: at most one shot each a blackout
-- (a murderer stunned over and over by bots would never catch anyone)
function Fight.bots()
	open = true
	local from = os.clock()
	for _, p in State.participants do
		botTry[p.id] = if p.bot and rng:NextNumber() < G.bots.will
			then from + rng:NextNumber(2, 8)
			else math.huge
	end
	while State.stage == "blackout" and State.phase == "Night" do
		task.wait(0.2)
		local killer: Participant? = nil
		for _, q in State.living() do
			if q.role == "Murderer" then
				killer = q
			end
		end
		local kr = State.root(killer)
		if killer == nil or kr == nil or Fight.stunned(killer) then
			continue
		end
		for _, p in State.living() do
			local r = State.root(p)
			if p.bot and r and p ~= killer and os.clock() >= (botTry[p.id] or math.huge) then
				local to = kr.Position - r.Position
				if
					to.Magnitude < G.bots.sees
					and to.Magnitude > 4
					and kr.CFrame.LookVector:Dot(-to.Unit) > 0.35
					and hooks.reach(r.Position, to.Unit, to.Magnitude) >= to.Magnitude - 0.5
				then
					botTry[p.id] = math.huge
					local wide = G.bots.miss
					Fight.shoot(
						p,
						kr.Position
							+ Vector3.new(
								rng:NextNumber(-wide, wide),
								rng:NextNumber(-1, 1),
								rng:NextNumber(-wide, wide)
							)
					)
				end
			end
		end
	end
end

return Fight
