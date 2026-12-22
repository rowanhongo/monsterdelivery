--!strict
-- Night  (server service)  Skullduggery
--
-- OWNS: THE MURDER TOUR, once services/Rounds has brought everyone to the museum (the agreed
--   design: docs/skeleton/murder-tour.md; every number: config/Night).
--   One murderer is drawn. The tour starts in the Foyer, then follows a random path of rooms. At
--   each stop:
--     (the first stop, the Foyer, opens with: welcome, every role card at once, a mingle)
--     travel    the museum's map on every screen, everyone's icon following the Curator's to the
--               next room; while the screen is black everyone is moved in by its door, the
--               Curator (a stork: Night/curator) in front of them
--     settle    lights on, mingling
--     flicker   the lights stutter: the warning
--     blackout  lights out (20 s at most): the murderer may stab someone up close; the moment they
--               do, the clock drops to 2.5 s. No kill: the stop is skipped (and two quiet stops in a
--               row and the survivors win)
--     body      lights on, everyone frozen, every camera on the bones: "<NAME> IS DEAD"
--     ring      a blink, and everyone stands in a ring, facing in
--     vote      17 s: everyone points their revolver (the last 3, locked: the close-ups); the most pointed-at is shot (a coin flip
--               settles a tie; nobody pointed at, nobody shot)
--     shot      the firing squad: every revolver that pointed fires in turn; the bones burst
--     verdict   who they were
--   The murderer shot: the innocents win. The murderer and one innocent left: the murderer wins,
--   and that innocent is the survivor. The dead float on as ghosts (Night/ghosts).
--   Its parts: state, hands (the knife and revolver), ghosts, bots (Studio test skeletons).
-- PUBLIC STATE on workspace attributes, for every screen: NightPhase ("Night", "Over"),
--   NightStage, NightRoom, NightStageEndsAt (server time), NightStop (the stop's number),
--   NightLiving, Blackout (true while the lights are out), Flicker (true while they stutter).
--   Roles are secret: each player hears only their own (NightRole).
--   Each player's "Watched" (0..1): how near the murderer is in the dark (controllers/Night/
--   watched), never who or where.
-- STUDIO TESTS: player:SetAttribute("DevRole", "Murderer" | "Innocent"); workspace "NightBots".

local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")

local Areas = require(ReplicatedStorage.Shared.util.MuseumAreas)
local Config = require(ReplicatedStorage.Shared.config.Night)
local ClubConfig = require(ReplicatedStorage.Shared.config.Club)
local Maps = require(ReplicatedStorage.Shared.config.Maps)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)

local State = require(script.state)
local Hands = require(script.hands)
local Ghosts = require(script.ghosts)
local Odds = require(script.odds)
local Crew = require(script.crew)
local Boost = require(script.boost)
local Bots = require(script.bots)
local Stork = require(script.curator)
local Coins = require(script.coins)

local Data = require(script.Parent.Data) :: any
local AntiCheat = require(script.Parent.AntiCheat)
local Records = require(script.Parent.Records) :: any
local Bodies = require(script.Parent.Bodies) :: any
local Analytics = require(script.Parent.Analytics) :: any
local EventShop = require(script.Parent.Shop.event)

local log = Logger.new("Night")

local Night = {}

type Participant = State.Participant

local ST = Config.Stage
local bodies: Folder? = nil
local rng = Random.new()

-- this stop's kill (nil until there is one), and the votes in the vote
local killedThisStop: Participant? = nil
local votes: { [string]: string } = {} -- voter id -> who they point at
-- THIS ROOM'S DARK (config/Night.Clue): where the murderer and everyone stood the moment its
-- lights went out; the clue wheel's clues are worked out from it, and the bots reason from them
type Dark = { at: Vector3, room: string, seen: { [string]: Vector3 } }
local dark: Dark? = nil
-- what a clue told, for the bots (botVote): its kind, and what it said
type BotClue = {
	kind: string,
	at: Vector3?,
	seen: { [string]: Vector3 },
	moved: { [string]: boolean },
	near: { [string]: boolean },
}
local votesHeld = 0 -- this tour's votes so far (config/Night.BotRead)

local lastSwing: { [string]: number } = {}
local knivesOut = false -- the knives are in hand (a beat after the lights go)
-- for the credits at the end (Night.finish): how often each one pointed at the murderer in a vote
local pointedRight: { [string]: number } = {}
local kills = 0
local floor: { Vector3 } = {}

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

local function curator(text: string, kind: string?)
	Net.fireAllClients("NightEvent", "curator", { text = text, kind = kind })
end

local function publish()
	workspace:SetAttribute("NightPhase", State.phase)
	workspace:SetAttribute("NightStage", if State.phase == "Night" then State.stage else nil)
	workspace:SetAttribute("NightRoom", if State.phase == "Night" then State.room else nil)
	workspace:SetAttribute("NightLiving", #State.living())
end

local function setStage(stage: string, seconds: number)
	State.stage = stage
	workspace:SetAttribute("NightStageEndsAt", serverNow() + seconds)
	publish()
end

-- FOR THE ANALYTICS (services/Analytics): `fn` for each player taking part (not the bots, not a
-- late guest watching), with how many tours they had finished before this one
local function eachPlayer(fn: (Player, Participant, number) -> ())
	for _, p in State.participants do
		if p.player and not p.spectator then
			fn(p.player, p, Analytics.tours(p.player))
		end
	end
end

-- how many are on the tour, the bots too (State.participants is keyed by id)
local function tourSize(): number
	local n = 0
	for _ in State.participants do
		n += 1
	end
	return n
end

-- (whichever map it is on: config/Maps)
local function roomLabel(name: string): string
	return Maps.label(name)
end

-- tonight's map's ground floor
local function groundY(): number
	return Maps.current().layout.Origin.Y
end

---------------------------------------------------------------------------- the room

local function inRoom(at: Vector3, room: string): boolean
	local b = Areas.bounds(room)
	return b ~= nil and at.X >= b.x0 and at.X <= b.x1 and at.Z >= b.z0 and at.Z <= b.z1
end

local function spotsIn(room: string): { Vector3 }
	local out = {}
	for _, s in floor do
		if inRoom(s, room) then
			table.insert(out, s)
		end
	end
	return out
end

local function place(p: Participant, cf: CFrame)
	local m = p.model
	if m == nil or m.Parent == nil then
		return
	end
	if p.player then
		AntiCheat.allow(p.player, 2)
		pcall(p.player.RequestStreamAroundAsync, p.player, cf.Position, 4)
	end
	m:PivotTo(cf)
	local root = State.root(p)
	if root then
		root.AssemblyLinearVelocity = Vector3.zero
	end
end

-- standing still for the vote (they can still turn to aim)
local function hold(still: boolean)
	for _, p in State.living() do
		local m = p.model
		local h = m and m:FindFirstChildOfClass("Humanoid")
		if h then
			if still then
				if h:GetAttribute("WalkWas") == nil then
					h:SetAttribute("WalkWas", h.WalkSpeed)
				end
				h.WalkSpeed = 0
				h.JumpHeight = 0
			else
				local was = h:GetAttribute("WalkWas")
				if type(was) == "number" then
					h.WalkSpeed = was
				end
				h:SetAttribute("WalkWas", nil)
				h.JumpHeight = 7.2
			end
		end
	end
end

local function flat(v: Vector3): Vector3
	return v * Vector3.new(1, 0, 1)
end

local function centroid(list: { Participant }): Vector3?
	local sum, n = Vector3.zero, 0
	for _, p in list do
		local r = State.root(p)
		if r then
			sum += r.Position
			n += 1
		end
	end
	return if n > 0 then sum / n else nil
end

-- THE CURATOR GREETS: it stands `standOff` studs in front of the guests (toward the room's
-- middle), facing them
local function greet(room: string)
	local crowd = centroid(State.living()) or Areas.centre(room)
	if crowd == nil then
		return
	end
	local mid = Areas.centre(room) or crowd
	local away = flat(mid - crowd)
	away = if away.Magnitude > 2 then away.Unit else Vector3.new(0, 0, 1)
	local want = crowd + away * Config.Curator.standOff
	local best, bestD = nil, math.huge
	for _, s in spotsIn(room) do
		local d = flat(s - want).Magnitude
		if d < bestD then
			best, bestD = s, d
		end
	end
	if best then
		local look = flat(crowd - best)
		Stork.stand(best, if look.Magnitude > 0.5 then look.Unit else Vector3.new(0, 0, -1))
	end
end

---------------------------------------------------------------------------- places to stand

-- the checks look through every skeleton, ghost and set of bones
local standRays = RaycastParams.new()
standRays.FilterType = Enum.RaycastFilterType.Exclude
standRays.RespectCanCollide = true
local standBox = OverlapParams.new()
standBox.FilterType = Enum.RaycastFilterType.Exclude
standBox.RespectCanCollide = true
-- a guest-sized box, moved about to test a place against the real shapes round it (a part's
-- bounding box would not do: one room-wide decor mesh fills every box in the Foyer)
local probe = Instance.new("Part")
probe.Name = "NightStandProbe"
probe.Anchored = true
probe.CanCollide = false
probe.CanQuery = false
probe.CanTouch = false
probe.Transparency = 1
probe.Size = Vector3.new(2.6, 4.8, 2.6)

-- ready the checks (and put the probe in the world while they run; `done` takes it out)
local function lookThrough(): () -> ()
	local list: { Instance } = {}
	for _, p in State.participants do
		if p.model then
			table.insert(list, p.model)
		end
	end
	for _, name in { "NightBodies", "NightBots" } do
		local f = workspace:FindFirstChild(name)
		if f then
			table.insert(list, f)
		end
	end
	standRays.FilterDescendantsInstances = list
	standBox.FilterDescendantsInstances = list
	probe.Parent = workspace
	return function()
		probe.Parent = nil
	end
end

-- where a guest can stand at `p` (the rooms' floor under it, nothing solid where they'd be), or nil.
-- `level`: the floor's height looked for (the museum's ground floor unless given: the Viking Hall's
-- longhouse floor is 6 up)
local function standable(p: Vector3, level: number?): Vector3?
	local floorY = level or groundY()
	local from = Vector3.new(p.X, floorY + 4, p.Z)
	local down = workspace:Raycast(from, Vector3.new(0, -8, 0), standRays)
	if down == nil or down.Normal.Y < 0.8 or math.abs(down.Position.Y - floorY) > 2.5 then
		return nil
	end
	probe.CFrame = CFrame.new(down.Position + Vector3.new(0, 3.3, 0))
	if #workspace:GetPartsInPart(probe, standBox) > 0 then
		return nil
	end
	return down.Position
end

-- nothing in the way between two places, at head height
local function clearBetween(a: Vector3, b: Vector3): boolean
	local up = Vector3.new(0, 4.5, 0)
	return workspace:Raycast(a + up, b - a, standRays) == nil
end

local function angleRound(c: Vector3, p: Vector3): number
	return math.atan2(p.Z - c.Z, p.X - c.X)
end

-- THE RING (config/Night.Ring): a middle on the open floor as near the room's middle as will do,
-- and `n` places round it at even angles, each as near the ring's radius as the exhibits allow,
-- each in sight of the middle. Even angles are what matter for the aim (neighbours are 180/n
-- degrees apart from anywhere on the ring); a perfect circle fits in few of the museum's rooms
-- (tested in Play, third pass: 6 guests fit a perfect circle in 4 rooms of 9; this fits all 9, and
-- 12 guests in 8). Worked out while the body shot plays (up to about 0.4 s), placed in the blink.
type RingLayout = { centre: Vector3, places: { Vector3 }, curator: Vector3?, look: Vector3? }
local RING_ANGLES = 36
local function ringLayout(room: string, n: number): RingLayout?
	local b = Areas.bounds(room)
	local mid = Areas.centre(room)
	if n < 2 or b == nil or mid == nil then
		return nil
	end
	local bounds = b
	local function inside(p: Vector3): boolean
		return p.X >= bounds.x0 + 1
			and p.X <= bounds.x1 - 1
			and p.Z >= bounds.z0 + 1
			and p.Z <= bounds.z1 - 1
	end
	local done = lookThrough()
	local R = Config.Ring
	local best: RingLayout? = nil
	-- THE FLOORS TRIED: the ground floor first, then any other floor the room is mostly made of
	-- (the user, 2026-12-07, thirteenth pass: "in the Viking area, when it's time to vote, we're
	-- in a line, so it's hard to shoot anyone": its longhouse floor, 6 up, filled the room, so no
	-- ring fitted on the ground floor and the vote was where they stood, in a line down its aisle)
	local ground = groundY()
	local levels = { ground }
	do
		local seen: { [number]: number } = {}
		for x = bounds.x0 + 6, bounds.x1 - 6, 8 do
			for z = bounds.z0 + 6, bounds.z1 - 6, 8 do
				local hit = workspace:Raycast(
					Vector3.new(x, ground + 14, z),
					Vector3.new(0, -20, 0),
					standRays
				)
				if hit and hit.Normal.Y > 0.8 then
					local y = math.floor(hit.Position.Y * 2 + 0.5) / 2
					if math.abs(y - ground) > 2.5 then
						seen[y] = (seen[y] or 0) + 1
					end
				end
			end
		end
		local others = {}
		for y, k in seen do
			if k >= 6 then
				table.insert(others, { y = y, k = k })
			end
		end
		table.sort(others, function(a, b)
			return a.k > b.k
		end)
		for _, o in others do
			table.insert(levels, o.y)
		end
	end
	for _, level in levels do
		if best then
			break
		end
		for _, spacing in { R.spacing, R.tight } do
			local target = math.max(R.least, n * spacing / (2 * math.pi))
			local radii = { target }
			for k = 1, 6 do
				table.insert(radii, target + 1.5 * k)
				if target - 1.5 * k >= 5 then
					table.insert(radii, target - 1.5 * k)
				end
			end
			-- the middles tried: a grid over the floor, nearest the room's middle first
			local middles = {}
			for x = bounds.x0 + 6, bounds.x1 - 6, 4 do
				for z = bounds.z0 + 6, bounds.z1 - 6, 4 do
					table.insert(middles, Vector3.new(x, mid.Y, z))
				end
			end
			table.sort(middles, function(p, q)
				return flat(p - mid).Magnitude < flat(q - mid).Magnitude
			end)
			local per = RING_ANGLES / n
			local bestScore = -math.huge
			local tried = 0
			for _, m in middles do
				if tried >= 30 then
					break
				end
				local c = standable(m, level)
				if c then
					tried += 1
					-- (a frame between middles: the server never stalls on it)
					task.wait()
					-- each direction's clear place nearest the radius
					local spot: { [number]: Vector3 } = {}
					local count = 0
					for i = 0, RING_ANGLES - 1 do
						local a = i / RING_ANGLES * 2 * math.pi
						local dir = Vector3.new(math.cos(a), 0, math.sin(a))
						for _, r in radii do
							local want = c + dir * r
							if inside(want) then
								local at = standable(want, level)
								if at and clearBetween(c, at) then
									spot[i] = at
									count += 1
									break
								end
							end
						end
					end
					if count >= n then
						-- n directions as evenly spread as the free ones allow
						local pick: { number }? = nil
						local gap = -1
						for o = 0, math.ceil(per) - 1 do
							local used, chosen = {}, {}
							for k = 0, n - 1 do
								local want = (o + k * per) % RING_ANGLES
								local got: number? = nil
								for d = 0, math.floor(per / 2) do
									for _, side in { 1, -1 } do
										local i = math.floor(want + 0.5 + side * d) % RING_ANGLES
										if got == nil and spot[i] and not used[i] then
											got = i
										end
									end
								end
								if got == nil then
									break
								end
								used[got] = true
								table.insert(chosen, got)
							end
							if #chosen == n then
								table.sort(chosen)
								local least = math.huge
								for k = 1, n do
									local nxt = if k == n
										then chosen[1] + RING_ANGLES
										else chosen[k + 1]
									least = math.min(least, nxt - chosen[k])
								end
								if least > gap then
									gap, pick = least, chosen
								end
							end
						end
						-- no closer than half the even spacing
						if pick and gap >= per * 0.5 then
							local score = gap / per - 0.01 * flat(c - mid).Magnitude
							if score > bestScore then
								bestScore = score
								local places = {}
								for _, i in pick do
									table.insert(places, spot[i])
								end
								best = { centre = c, places = places }
							end
							if gap >= per * 0.9 then
								break
							end
						end
					end
				end
			end
			if best then
				break
			end
		end
	end
	if best then
		-- the Curator just outside, in the widest gap between two guests, facing in
		local c = best.centre
		local angles = {}
		local far = 0
		for _, p in best.places do
			table.insert(angles, angleRound(c, p))
			far = math.max(far, flat(p - c).Magnitude)
		end
		table.sort(angles)
		local wide, at = -1, 0
		for k = 1, #angles do
			local nxt = if k == #angles then angles[1] + 2 * math.pi else angles[k + 1]
			if nxt - angles[k] > wide then
				wide, at = nxt - angles[k], (angles[k] + nxt) / 2
			end
		end
		local dir = Vector3.new(math.cos(at), 0, math.sin(at))
		local spot = standable(c + dir * (far + R.curatorOut), c.Y)
		if spot and inside(spot) then
			best.curator, best.look = spot, -dir
		end
	end
	done()
	return best
end

-- everyone living to the ring's places: in order round the middle, matched turned whichever way
-- moves them least (so nobody swaps sides), facing in; the Curator outside it
local function ringPlace(l: RingLayout)
	local c = l.centre
	local living = State.living()
	local n = math.min(#living, #l.places)
	local angle: { [Participant]: number } = {}
	for _, p in living do
		local r = State.root(p)
		angle[p] = if r then angleRound(c, r.Position) else 0
	end
	local order = table.clone(living)
	table.sort(order, function(a, b)
		return angle[a] < angle[b]
	end)
	local bestShift, bestCost = 0, math.huge
	for shift = 0, n - 1 do
		local cost = 0
		for i = 1, n do
			local d = angleRound(c, l.places[(i + shift - 1) % n + 1]) - angle[order[i]]
			d = (d + math.pi) % (2 * math.pi) - math.pi
			cost += math.abs(d)
		end
		if cost < bestCost then
			bestShift, bestCost = shift, cost
		end
	end
	local up = Vector3.new(0, 4, 0)
	for i = 1, n do
		local at = l.places[(i + bestShift - 1) % n + 1]
		place(order[i], CFrame.lookAt(at + up, Vector3.new(c.X, at.Y, c.Z) + up))
	end
	if l.curator and l.look then
		Stork.stand(l.curator, l.look)
	else
		Stork.show(false)
	end
	log:info("ring", { room = State.room, guests = n })
end

-- the guests' places on arrival: a loose group just inside the door they come in through (`entry`),
-- a few studs apart, and the middle of the group
local function arrivalPlaces(room: string, entry: Vector3, n: number): ({ Vector3 }, Vector3)
	local done = lookThrough()
	local mid = Areas.centre(room) or entry
	local inward = flat(mid - entry)
	inward = if inward.Magnitude > 1 then inward.Unit else Vector3.new(0, 0, 1)
	local gatherAt = entry + inward * 9
	local tries: { Vector3 } = {}
	for dx = -15, 15, 3 do
		for dz = -15, 15, 3 do
			table.insert(tries, gatherAt + Vector3.new(dx, 0, dz))
		end
	end
	table.sort(tries, function(a, b)
		return flat(a - gatherAt).Magnitude < flat(b - gatherAt).Magnitude
	end)
	local out: { Vector3 } = {}
	for _, t in tries do
		if #out >= n then
			break
		end
		local at = if inRoom(t, room) and flat(t - entry).Magnitude >= 4 then standable(t) else nil
		if at and clearBetween(gatherAt, at) then
			local apart = true
			for _, o in out do
				if flat(o - at).Magnitude < 3.2 then
					apart = false
					break
				end
			end
			if apart then
				table.insert(out, at)
			end
		end
	end
	done()
	-- a cramped doorway: the rest on the room's open floor
	local spare = spotsIn(room)
	while #out < n and #spare > 0 do
		table.insert(out, table.remove(spare, rng:NextInteger(1, #spare)) :: Vector3)
	end
	local sum = Vector3.zero
	for _, o in out do
		sum += o
	end
	return out, if #out > 0 then sum / #out else gatherAt
end

---------------------------------------------------------------------------- bodies

-- a copy of `p`'s bones, the joints broken; `burst` throws them apart (the shot), else they slump
local function bones(p: Participant, burst: Vector3?)
	local m = p.model
	if m == nil or bodies == nil then
		return
	end
	m.Archivable = true
	local copy = m:Clone()
	m.Archivable = false
	for _, d in copy:GetDescendants() do
		if
			d:IsA("Script")
			or d:IsA("LocalScript")
			or d:IsA("Sound")
			or d:IsA("Highlight")
			or d:IsA("Folder") and d.Name == "Hands"
			or d:IsA("ObjectValue") and (d.Name == "Arms" or d.Name == "AimAt")
		then
			d:Destroy()
		end
	end
	-- (a body shot mid-aim isn't still aiming: the copy took the guest's tags too, and stayed on
	-- every screen's list of raised arms)
	for _, tag in CollectionService:GetTags(copy) do
		CollectionService:RemoveTag(copy, tag)
	end
	copy:SetAttribute("Holding", nil)
	for _, name in { "Humanoid", "HumanoidRootPart" } do
		local x = copy:FindFirstChild(name)
		if x then
			x:Destroy()
		end
	end
	local parts: { BasePart } = {}
	for _, d in copy:GetDescendants() do
		if d:IsA("Motor6D") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = d.Transparency < 1
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = false
			table.insert(parts, d)
		end
	end
	copy.Name = "Bones"
	copy:SetAttribute("Who", p.name)
	copy.Parent = bodies
	if burst then
		-- SLAPSTICK (the user: "getting shot is slapstick"): every bone flies, the skull highest
		for _, b in parts do
			local out = (b.Position - burst)
			out = if out.Magnitude > 0.01 then out.Unit else Vector3.yAxis
			local up = if b.Name == "Head" then 55 else rng:NextNumber(18, 38)
			b.AssemblyLinearVelocity = out * rng:NextNumber(14, 30) + Vector3.new(0, up, 0)
			b.AssemblyAngularVelocity = Vector3.new(
				rng:NextNumber(-12, 12),
				rng:NextNumber(-12, 12),
				rng:NextNumber(-12, 12)
			)
		end
	end
	-- the bones settle, then stay put
	task.delay(4, function()
		for _, b in parts do
			if b.Parent then
				b.Anchored = true
				b.CanCollide = false
			end
		end
	end)
end

-- `p`'s own body goes from the living: it becomes their ghost (a bot's too: Night/ghosts)
local function remove(p: Participant)
	local m = p.model
	if m == nil then
		return
	end
	if p.player then
		Ghosts.make(p)
	else
		Ghosts.makeBot(p)
	end
end

---------------------------------------------------------------------------- ending

-- the doubloons each player picked up on this tour (the result's overview), cleared at its end
local picked: { [Player]: number } = {}
local pickedCanes: { [Player]: number } = {} -- and the event's candy canes (Shop/event)

local function pay(player: Player?, amount: number, why: string)
	if player == nil or amount <= 0 then
		return
	end
	if why == "cane" then
		pickedCanes[player] = (pickedCanes[player] or 0) + amount
		EventShop.add(player, amount)
		return
	end
	if why == "coin" then
		picked[player] = (picked[player] or 0) + amount
		Records.add(player, "Picked", amount)
	end
	local d = Data.get(player)
	if d then
		d.Doubloons += amount
		player:SetAttribute("Doubloons", d.Doubloons)
		Data.push(player)
	end
	Records.add(player, "Earned", amount)
	if why ~= "coin" then
		log:info("paid", { player = player.Name, amount = amount, why = why })
		-- (the pickups are told once, at the end: finish)
		Analytics.earn(player, amount, Enum.AnalyticsEconomyTransactionType.Gameplay.Name, why)
	end
end

local function finish(winner: string, reason: string)
	if State.phase == "Over" then
		return
	end
	State.winner = winner
	State.reason = reason
	State.phase = "Over"
	Coins.clear()
	publish()
	workspace:SetAttribute("Blackout", nil)
	workspace:SetAttribute("Flicker", nil)
	local k = State.murderer()
	local survivor: Participant? = nil
	Ghosts.murdererKnown()
	if winner == "Murderer" then
		for _, p in State.living() do
			if p ~= k then
				survivor = p
			end
		end
	end
	-- doubloons for everyone in it
	local P = Config.Pay
	local earned: { [string]: number } = {}
	-- (and where it came from, for the rows of their result card: Night/result; a word or two each)
	local overview: { [string]: { { any } } } = {}
	local canes: { [string]: EventShop.Paid } = {} -- the event's candy canes, on the card too
	for _, p in State.participants do
		local lines = {}
		local function line(what: string, n: number)
			if n > 0 then
				table.insert(lines, { what, n })
			end
		end
		if p.player and (picked[p.player] or 0) > 0 then
			line("Found", picked[p.player] :: number)
		end
		local n = if p.spectator then 0 else P.played
		line("Played", n)
		if p.spectator then
			n = 0 -- (only their bets, below)
		elseif p.role == "Murderer" and winner == "Murderer" then
			n += P.murdererWins
			line("Win", P.murdererWins)
		elseif p.role == "Innocent" and winner == "Innocents" then
			n += P.innocentsWin
			line("Win", P.innocentsWin)
		end
		if p == survivor then
			n += P.survivor
			line("Last guest", P.survivor)
		end
		local calls = Ghosts.rightVictims[p.id] or 0
		n += calls * P.betVictim
		line(
			if calls == 1 then "Right guess" else string.format("%d right guesses", calls),
			calls * P.betVictim
		)
		if Ghosts.namedMurderer(p.id) then
			n += P.betMurderer
			line("Caught them", P.betMurderer)
		end
		-- the Crew bonus (Night/crew): a friend brought, the tour's pay doubled
		local boost = Crew.boost(p.player, "doubloons")
		if boost > 1 and n > 0 and not p.spectator then
			line(string.format("Crew x%d", boost), n * (boost - 1))
			n *= boost
		end
		-- THE DOUBLERS (config/Night.Double), each one more lot of the tour's pay ON TOP of the
		-- others: the SKULL CLUB's members (services/Club), the 2X DOUBLOONS pass (services/Shop/pass)
		-- and Roblox Premium x1.5 (the user, 2026-12-21), all stacking to x3.5 (config/Night.Double).
		if p.player and n > 0 and not p.spectator then
			local base = n
			if p.player:GetAttribute("Club") == true then
				line(string.format("Skull Club x%d", ClubConfig.pay), base * (ClubConfig.pay - 1))
				n += base * (ClubConfig.pay - 1)
			end
			if p.player:GetAttribute("DoublePass") == true then
				line("2x pass", base)
				n += base
			end
			if p.player.MembershipType == Enum.MembershipType.Premium then
				local add = math.min(
					math.floor(base * Config.Double.premium + 0.5),
					base * Config.Double.most - n
				)
				if add > 0 then
					line(string.format("Premium x%g", 1 + Config.Double.premium), add)
					n += add
				end
			end
		end
		if p.player and not p.spectator then
			Crew.spent(p.player)
		end
		earned[p.id] = n
		overview[p.id] = lines
		pay(p.player, n, "tour")
		if p.spectator then
			continue
		end
		-- (for the analytics: how it ended for them, before the tour's counted in their records)
		if p.player then
			local pl = p.player
			local t = Analytics.tours(pl)
			local won = (p.role == "Murderer" and winner == "Murderer")
				or (p.role == "Innocent" and winner == "Innocents")
			local how = if won then "won" else "lost"
			local as = if p.alive then "alive" else "ghost"
			Analytics.event(
				pl,
				"TourFinished",
				workspace:GetAttribute("NightStop") or 0,
				{ how, p.role or "-", as }
			)
			local name = ({ "First tour finished", "Second tour finished", "Third tour finished" })[t + 1]
			if name then
				Analytics.onboard(pl, name, { how, as })
			end
			Analytics.tourDone(pl)
			canes[p.id] = EventShop.tour(pl, won, pickedCanes[pl] or 0)
			Analytics.earn(
				pl,
				picked[pl] or 0,
				Enum.AnalyticsEconomyTransactionType.Gameplay.Name,
				"pickups"
			)
		end
		Records.add(p.player, "Tours", 1)
		if
			(p.role == "Murderer" and winner == "Murderer")
			or (p.role == "Innocent" and winner == "Innocents")
		then
			Records.add(p.player, "Wins", 1)
		end
		-- (the missions' other records: config/Rewards)
		if p.role == "Murderer" and winner == "Murderer" then
			Records.add(p.player, "MurderWins", 1)
		end
		if p.role == "Innocent" and p.alive then
			Records.add(p.player, "Survived", 1)
		end
		if p == survivor then
			Records.add(p.player, "LastGuest", 1)
		end
		Records.add(p.player, "Calls", calls)
		if Ghosts.namedMurderer(p.id) then
			Records.add(p.player, "Named", 1)
		end
	end
	-- THE CREDITS, rolled up after the banner (the user, 2026-12-07: "flash quickly a list, like
	-- the credits that roll up... whoever pointed at the Red murderer... to make those people feel
	-- seen"): only the good calls, each name in its bone colour
	local credits = {}
	local function credit(p: Participant, text: string)
		table.insert(credits, { name = p.name, colour = p.colour, text = text })
	end
	local kc = if k then string.upper(k.colour) else "THE MURDERER"
	if k then
		credit(
			k,
			if kills == 1
				then "was the murderer, with 1 murder"
				else string.format("was the murderer, with %d murders", kills)
		)
	end
	-- (one line a person, everything they did on it: "pointed at RED, the murderer and made it
	-- out alive", not a line for each)
	for _, id in State.order do
		local p = State.get(id)
		if p and p ~= k then
			local did = {}
			if Ghosts.namedMurderer(p.id) then
				table.insert(did, string.format("named %s from beyond the grave", kc))
			end
			local n = pointedRight[p.id] or 0
			if n > 0 then
				table.insert(
					did,
					if n == 1
						then string.format("pointed at %s, the murderer", kc)
						else string.format("pointed at %s, the murderer, %d times", kc, n)
				)
			end
			local v = Ghosts.rightVictims[p.id] or 0
			if v > 0 then
				table.insert(
					did,
					if v == 1
						then "called the next victim"
						else string.format("called %d victims", v)
				)
			end
			if p == survivor then
				table.insert(did, "survived to the end")
			elseif winner == "Innocents" and p.alive then
				table.insert(did, "made it out alive")
			end
			if #did > 0 then
				credit(p, table.concat(did, " and "))
			end
		end
	end
	-- (the knife they did it with, for everyone's result card)
	local knife: any = nil
	if k and k.player then
		knife = k.player:GetAttribute("Knife")
	elseif k and k.model then
		knife = k.model:GetAttribute("BotKnife")
	end
	for _, p in State.participants do
		State.tell(p, "NightEvent", "result", {
			credits = credits,
			caught = k == nil or not k.alive,
			winner = winner,
			reason = reason,
			murderer = k and k.name or "",
			murdererColour = k and k.colour or "",
			knife = knife,
			survivor = survivor and survivor.name or nil,
			youSurvived = p == survivor,
			you = p.role,
			-- (a late guest only watched: nobody's winner or loser)
			spectator = p.spectator == true,
			-- (all this tour paid you: the pickups too)
			doubloons = (earned[p.id] or 0) + (if p.player then picked[p.player] or 0 else 0),
			lines = overview[p.id],
			canes = canes[p.id], -- (nil when there's no event on)
		})
	end
	table.clear(picked)
	table.clear(pickedCanes)
	log:info("tour over", { winner = winner, reason = reason })
end

-- the murderer and one innocent left: the murderer wins
local function checkWin(): boolean
	if State.phase == "Over" then
		return true
	end
	local k = State.murderer()
	if k == nil or not k.alive then
		finish("Innocents", "The murderer is gone!")
		return true
	end
	local innocents = 0
	for _, p in State.living() do
		if p ~= k then
			innocents += 1
		end
	end
	if innocents <= 1 then
		finish(
			"Murderer",
			if innocents == 1 then "Only one guest is left..." else "Nobody is left."
		)
		return true
	end
	return false
end

-- someone is out of the tour: killed, shot or gone
local function out(p: Participant, why: string)
	if not p.alive then
		return
	end
	p.alive = false
	p.outWhy = why
	if p.player and not p.spectator then
		Analytics.event(
			p.player,
			"Died",
			workspace:GetAttribute("NightStop") or 0,
			{ why, p.role or "-" }
		)
	end
	Coins.drop(p)
	if p.bot then
		Bots.stop(p.bot)
	end
	votes[p.id] = nil
	publish()
end

---------------------------------------------------------------------------- the knife

local function stab(p: Participant, target: Participant?)
	-- (checked this moment, so a teleport and a stab together is put back first)
	AntiCheat.now(p.player)
	-- the knives are out only in the dark (worn on the belt the rest of the time)
	if
		State.phase ~= "Night"
		or not p.alive
		or p.model == nil
		or State.stage ~= "blackout"
		or not knivesOut
		-- (just put back by services/AntiCheat: no teleport-stab)
		or AntiCheat.movedBack(p.player)
	then
		return
	end
	local now = os.clock()
	-- (a little under the screen's own cooldown: lag can bunch two swings sent 0.6 s apart, and the
	-- second was dropped, a kill that "didn't register": the user, 2026-12-21)
	if now - (lastSwing[p.id] or 0) < Config.StabCooldown * 0.6 then
		return
	end
	lastSwing[p.id] = now
	Hands.stab(p.model)
	-- only the murderer's knife kills, only in the dark, once a stop
	if p.role ~= "Murderer" or State.stage ~= "blackout" or killedThisStop then
		return
	end
	local kr = State.root(p)
	if kr == nil then
		return
	end
	local reach = Config.KillRange + (if p.player then Config.KillLeeway else 0)
	local victim: Participant? = nil
	if target and target ~= p and target.alive then
		local r = State.root(target)
		if r and (r.Position - kr.Position).Magnitude <= reach then
			victim = target
		end
	end
	if victim == nil then
		local best = reach
		for _, q in State.living() do
			local r = State.root(q)
			if q ~= p and r then
				local d = (r.Position - kr.Position).Magnitude
				if d <= best then
					victim, best = q, d
				end
			end
		end
	end
	if victim == nil then
		return
	end
	killedThisStop = victim
	kills += 1
	Records.add(p.player, "Kills", 1)
	-- the murderer hears the stab (a swing that misses is only a whoosh: controllers/Night/hands)
	State.tell(p, "NightEvent", "stabHit", {})
	-- THE CLOCK DROPS TO ST.afterKill (3 s) on every screen (the user, 2026-12-06: "if timer was
	-- at 12 seconds then they kill there it should move to 3 secs", later 2.5, then 3 again); the
	-- dark ends then
	local soon = serverNow() + ST.afterKill
	local ends = workspace:GetAttribute("NightStageEndsAt")
	if type(ends) ~= "number" or soon < ends then
		workspace:SetAttribute("NightStageEndsAt", soon)
	end
	log:info("kill", { murderer = p.id, victim = victim.id, room = State.room })
	bones(victim)
	State.tell(victim, "NightEvent", "killed", {})
	Net.fireAllClients("NightEvent", "scream", { at = (State.root(victim) :: BasePart).Position })
	out(victim, "killed")
	remove(victim)
	Ghosts.died(victim)
end

---------------------------------------------------------------------------- the vote

-- A BOT'S PICK, EACH ITS OWN (the user, 2026-12-21: "the bots voting not as one group"; till then
-- one roll a vote made every bot see through the murderer, or none, so they voted like one person
-- with nine votes: seven on one guest in the playtest). Each bot rolls config/Night.BotRead for
-- itself (unless it sees through the murderer, it leaves them out), then picks at random weighted
-- by where everyone stood when the lights came on (`seen`): the nearest the bones by far the
-- likeliest ("the highest weight being next to the body"), the next two less, anyone a little
-- (some variety), and whoever the clue wheel's clue points at more (`clue`).
-- NEVER A FIRST-TIMER EARLY ("bots... know not [to pick] a first time player in room one or even
-- room two"): a player on their first tour is left out of the bots' picks at stops 1 and 2.
-- Returns the pick and why ("body"; the clue's kind, "stood", "moved" or "near"; "hunch"), for the odd bot that says so (botSays).
local BODY_WEIGHTS = { 8, 4, 2 } -- the nearest the bones, the next, the next
local CLUE_WEIGHT = 5
local function firstTour(p: Participant): boolean
	if p.bot or p.player == nil then
		return false
	end
	local r = Records.of(p.player)
	return r ~= nil and (r.Tours or 0) == 0
end
local function botVote(
	me: Participant,
	near: Vector3?,
	seen: { [string]: Vector3 },
	stopNo: number,
	clue: BotClue?
): (Participant?, string?)
	local see = rng:NextNumber() < Config.BotRead[math.min(votesHeld, #Config.BotRead)]
	local list = {}
	for _, p in State.living() do
		if p ~= me and (see or p.id ~= State.murdererId) and not (stopNo <= 2 and firstTour(p)) then
			table.insert(list, p)
		end
	end
	if #list == 0 then
		return nil, nil
	end
	local weight: { [Participant]: number } = {}
	local why: { [Participant]: string } = {}
	for _, p in list do
		weight[p], why[p] = 1, "hunch"
	end
	local function ranked(to: Vector3, at: { [string]: Vector3 }): { Participant }
		local order = table.clone(list)
		table.sort(order, function(a, b)
			local pa, pb = at[a.id], at[b.id]
			local da = if pa then (pa - to).Magnitude else math.huge
			local db = if pb then (pb - to).Magnitude else math.huge
			return da < db
		end)
		return order
	end
	if near then
		for k, p in ranked(near, seen) do
			if BODY_WEIGHTS[k] and seen[p.id] then
				weight[p] += BODY_WEIGHTS[k]
				why[p] = "body"
			end
		end
	end
	-- the clue, if the wheel gave one
	if clue and clue.kind == "stood" and clue.at then
		local p = ranked(clue.at, clue.seen)[1]
		if p and clue.seen[p.id] then
			weight[p] += CLUE_WEIGHT
			why[p] = "stood"
		end
	elseif clue and clue.kind == "moved" then
		for _, p in list do
			if clue.moved[p.id] then
				weight[p] += CLUE_WEIGHT / 2
				why[p] = "moved"
			end
		end
	elseif clue and clue.kind == "near" and me.role ~= "Murderer" then
		-- its own hint: near me, the ones who stood near me then are likelier; not near, less
		local mine = clue.seen[me.id]
		for _, p in list do
			local at = clue.seen[p.id]
			local close = mine ~= nil and at ~= nil and (at - mine).Magnitude <= Config.Clue.near
			if clue.near[me.id] and close then
				weight[p] += CLUE_WEIGHT / 2
				why[p] = "near"
			elseif not clue.near[me.id] and close then
				weight[p] *= 0.3
			end
		end
	end
	local total = 0
	for _, w in weight do
		total += w
	end
	local roll = rng:NextNumber() * total
	for _, p in list do
		roll -= weight[p]
		if roll <= 0 then
			return p, why[p]
		end
	end
	return list[#list], why[list[#list]]
end

-- NOW AND THEN A BOT SAYS WHY (the user, 2026-12-21: "They can say the reasons in the chat... but
-- it should be rare. It doesn't have to happen all the time"): at most one bot a vote, `BOT_SAYS`
-- of votes; a bubble over its head and its line in the chat (controllers/Night "botSay")
local BOT_SAYS = 0.25
local SAYINGS = {
	body = {
		"%s was right by the body!",
		"I saw %s standing over the bones...",
		"%s. Too close to the body.",
	},
	-- (one set a clue: what a bot says matches the clue it read)
	stood = { "%s was right where the clue said!", "The clue points at %s!" },
	moved = { "%s was creeping about in the dark!", "Why was %s moving in the dark?" },
	near = { "%s was right next to me in the dark...", "My hint says it's %s!" },
	hunch = { "Something's off about %s...", "I don't trust %s.", "%s is acting weird." },
}
local function botSays(said: { { who: Participant, pick: Participant, why: string } })
	if #said == 0 or rng:NextNumber() >= BOT_SAYS then
		return
	end
	local s = said[rng:NextInteger(1, #said)]
	local lines = SAYINGS[s.why] or SAYINGS.hunch
	local text = string.format(lines[rng:NextInteger(1, #lines)], string.upper(s.pick.colour))
	if s.who.model then
		Net.fireAllClients(
			"NightEvent",
			"botSay",
			{ model = s.who.model, name = s.who.name, text = text }
		)
	end
end

-- THE CLUE WHEEL (config/Night.Clue): spun at the start of every vote, on every screen
-- (controllers/Night/clue). CLUE or NO CLUE; on CLUE a random one of the clues this room can give,
-- out once the wheel stops. Returns what it told, for the bots (nil: nothing).
local CLUE_LINES = {
	stood = "Before the lights went out, the murderer stood... right there!",
	moved = "These guests moved in the dark...",
	near = "Psst! Each of you gets your own little hint...",
}
-- someone on their first tour (no tour finished yet: services/Analytics' count of Records.Tours)
local function firstTimerHere(): boolean
	-- (Studio: the workspace attribute DevFirstTimer pretends there is one, to try it)
	if RunService:IsStudio() and workspace:GetAttribute("DevFirstTimer") == true then
		return true
	end
	for _, p in State.participants do
		if p.player and p.player.Parent and not p.spectator and Analytics.tours(p.player) == 0 then
			return true
		end
	end
	return false
end

local function spinWheel(room: string, lit: { [string]: Vector3 }): BotClue?
	local C = Config.Clue
	local d = dark
	local k = State.murderer()
	local options: { string } = {}
	local moved: { [string]: boolean } = {}
	local near: { [string]: boolean } = {}
	if d and k and k.alive then
		table.insert(options, "stood")
		table.insert(options, "near")
		local count = 0
		for _, p in State.living() do
			local a, b = d.seen[p.id], lit[p.id]
			if a and b and ((a - b) * Vector3.new(1, 0, 1)).Magnitude >= C.moved then
				moved[p.id] = true
				count += 1
			end
			local at = d.seen[p.id]
			near[p.id] = if p == k
				then rng:NextNumber() < 0.5 -- (the murderer's own is made up)
				else at ~= nil and ((at - d.at) * Vector3.new(1, 0, 1)).Magnitude <= C.near
		end
		if count >= C.minMoved then
			table.insert(options, "moved")
		end
	end
	-- a first-timer's first vote always gets one, and not the one that gives the most
	local newcomer = votesHeld == 0 and firstTimerHere()
	local land = #options > 0 and (newcomer or rng:NextNumber() < C.chance)
	local kind: string? = nil
	if land then
		local pool = options
		if newcomer then
			pool = {}
			for _, o in options do
				if o ~= "stood" then
					table.insert(pool, o)
				end
			end
		end
		kind = pool[rng:NextInteger(1, #pool)]
	end
	log:info("clue wheel", { land = land, kind = kind, newcomer = newcomer })
	Net.fireAllClients("NightEvent", "clueWheel", {
		land = land,
		spin = C.spin,
		startAt = serverNow(),
	})
	if kind == nil or d == nil then
		return nil
	end
	local told: BotClue = { kind = kind, at = d.at, seen = d.seen, moved = moved, near = near }
	-- (the card a beat after it lands, still in the standoff; the Curator says it as the vote opens)
	task.delay(C.spin + C.reveal, function()
		if State.phase ~= "Night" or (State.stage ~= "ring" and State.stage ~= "vote") then
			return
		end
		if kind == "stood" then
			Net.fireAllClients("NightEvent", "clue", {
				kind = "stood",
				at = d.at,
				radius = C.radius,
				room = roomLabel(room),
				name = room, -- (the map's crop: config/Maps)
			})
		elseif kind == "moved" then
			local who = {}
			for _, p in State.living() do
				if moved[p.id] then
					table.insert(who, { name = p.name, colour = p.colour })
				end
			end
			-- (shuffled: the order gives nothing away)
			for i = #who, 2, -1 do
				local j = rng:NextInteger(1, i)
				who[i], who[j] = who[j], who[i]
			end
			Net.fireAllClients("NightEvent", "clue", { kind = "moved", who = who })
		else
			for _, p in State.participants do
				if p.player then
					State.tell(p, "NightEvent", "clue", {
						kind = "near",
						near = if p.alive then near[p.id] == true else nil,
						ghost = not p.alive,
					})
				end
			end
		end
	end)
	return told
end

local function onAim(player: Player, target: any)
	local me = State.ofPlayer(player)
	if me == nil or not me.alive or State.stage ~= "vote" then
		return
	end
	-- (locked for the close-ups, the vote's last seconds: config/Night.CloseUps; a little
	-- leeway for the trip here)
	local ends = workspace:GetAttribute("NightStageEndsAt")
	if type(ends) == "number" and serverNow() > ends - (Config.CloseUps - 0.3) then
		return
	end
	local who = if typeof(target) == "Instance" then State.ofModel(target) else nil
	if who and who.alive and who ~= me then
		votes[me.id] = who.id
	else
		votes[me.id] = nil
	end
end

-- the vote's count: who is shot (nil: nobody pointed at anyone), and the counts
local function count(): (Participant?, { [string]: number }, { string })
	local tally: { [string]: number } = {}
	for voter, who in votes do
		local v, w = State.get(voter), State.get(who)
		if v and v.alive and w and w.alive then
			tally[who] = (tally[who] or 0) + 1
		end
	end
	local top, tied = 0, {}
	for who, n in tally do
		if n > top then
			top, tied = n, { who }
		elseif n == top then
			table.insert(tied, who)
		end
	end
	if top == 0 then
		return nil, tally, {}
	end
	table.sort(tied)
	-- A TIE: a coin flip (the user: "a coin is randomly flipped, and whoever it lands on gets shot");
	-- the tied come back too, for the coin every screen tosses (controllers/Night/coinflip)
	return State.get(tied[rng:NextInteger(1, #tied)]), tally, tied
end

---------------------------------------------------------------------------- one stop

local function pause(seconds: number, until_: (() -> boolean)?)
	local t0 = os.clock()
	while os.clock() - t0 < seconds do
		if State.phase ~= "Night" or (until_ and until_()) then
			return
		end
		task.wait(0.1)
	end
end

-- keep everyone in the room (whoever leaves it is put back)
local function keepIn()
	local room = State.room
	local list = spotsIn(room)
	if #list == 0 then
		return
	end
	for _, p in State.living() do
		local r = State.root(p)
		if r and not inRoom(r.Position, room) then
			place(p, CFrame.new(list[rng:NextInteger(1, #list)] + Vector3.new(0, 4, 0)))
		end
	end
end

-- how near the murderer is to each innocent in the dark (0..1), on their player
local function watchedNow(on: boolean)
	local k = State.murderer()
	local kr = State.root(k)
	for _, p in State.living() do
		if p.player and p ~= k then
			local w = 0
			local r = State.root(p)
			if on and kr and r then
				w = math.clamp(1 - (r.Position - kr.Position).Magnitude / Config.WatchRange, 0, 1)
			end
			w = math.floor(w * 20 + 0.5) / 20
			if p.player:GetAttribute("Watched") ~= w then
				p.player:SetAttribute("Watched", if w > 0 then w else nil)
			end
		end
	end
end

-- the Curator's lines (short: about 15 characters a second is the children's subtitle rate, the
-- Netflix English style guide; docs/skeleton/murder-tour.md)
local SETTLE_LINES = {
	"Do mingle. Nothing to worry about.",
	"Stay close, guests. The wiring here is... old.",
	"Admire the exhibits. And each other.",
	"Lovely room, isn't it? Mind the dark.",
}

-- the Curator drawing out the verdict
local SUSPENSE_LINES = {
	"And they were... let's see...",
	"The moment of truth, guests...",
	"Were you right? We shall see...",
	"Hmm... drumroll, please...",
}

-- everyone's hands: "None" (worn on the belt), "Knife" or "Revolver"
-- after the volley, this long till every arm comes down (seconds)
local ARMS_DOWN = 0.7

local function holdAll(what: string)
	for _, p in State.living() do
		if p.model then
			Hands.hold(p.model, what)
		end
	end
end
-- the same, with the arm reaching for it first (Night/hands)
local function drawAll(what: string)
	for _, p in State.living() do
		if p.model then
			Hands.draw(p.model, what)
		end
	end
end

-- THE OPENING in the Foyer: the welcome, every role card at once, then a mingle before the first
-- blackout (the user, 2026-12-06; why each part and its length: docs/skeleton/murder-tour.md)
local function opening(room: string)
	local O = Config.Opening
	greet(room)
	-- the intro: every screen plays it (controllers/Night/intro), the Curator's lines with it
	setStage("welcome", O.welcome)
	eachPlayer(function(pl, _, t)
		Analytics.step(
			pl,
			"Tour",
			"Started",
			{ if t == 0 then "first" else "again", tourSize() .. " in it" }
		)
		if t == 0 then
			Analytics.onboard(
				pl,
				"First tour started",
				{ if Analytics.hasWatched(pl) then "watched first" else "straight in" }
			)
			Analytics.onboard(pl, "Intro")
		elseif t == 1 then
			Analytics.onboard(pl, "Second tour started")
		elseif t == 2 then
			Analytics.onboard(pl, "Third tour started")
		end
	end)
	pause(O.welcome)
	if State.phase ~= "Night" then
		return
	end
	-- every role card flips at once (controllers/Night/reveal); the Curator is quiet meanwhile (the
	-- user, 2026-12-06 night: "the creator should not be speaking as we get our role assigned")
	setStage("roles", O.roles)
	eachPlayer(function(pl, p, t)
		Analytics.step(pl, "Tour", "Role card", { p.role or "-" })
		if t == 0 then
			Analytics.onboard(pl, "Role card", { p.role or "-" })
		end
	end)
	for _, p in State.participants do
		-- (not a late guest who's watching: they were told at the door, and were dealt a GUEST
		-- card here until 2026-12-07)
		if not p.spectator then
			State.tell(p, "NightRole", { role = p.role, colour = p.colour })
		end
	end
	-- everyone takes their colour as the cards turn face up (services/Bodies)
	task.delay(O.flipAt, function()
		if State.phase ~= "Night" then
			return
		end
		for _, p in State.participants do
			if p.spectator or p.colour == "" or p.model == nil or p.model.Parent == nil then
				continue
			end
			Bodies.paint(p.model, p.colour)
			local pl = Players:GetPlayerByUserId(p.userId)
			if pl then
				pl:SetAttribute("Painted", true)
			end
		end
	end)
	pause(O.roles)
	if State.phase ~= "Night" then
		return
	end
	setStage("mingle", O.mingle)
	eachPlayer(function(pl, _, t)
		Analytics.step(pl, "Tour", "Mingle")
		if t == 0 then
			Analytics.onboard(pl, "Mingle")
		end
	end)
	Coins.deal(spotsIn(room))
	curator("Please, mingle! Remember who stands where.")
	pause(O.mingle)
end

-- THE WAY ON THE MAP FOLLOWS THE FLOOR (2026-12-06: "the dots that show us moving are going
-- through the space instead of following an actual route of the map"): a straight line from door
-- to door cut across a corridor's corner (the Long Gallery). Each leg, door to door inside one room,
-- is walked by Roblox's pathfinding, starting and ending a few studs inside the room (the doorways
-- themselves are shut by the tour's stops); a leg it can't walk stays straight. Remembered per leg.
local legs: { [string]: { Vector3 } } = {}
local function walkway(points: { Vector3 }): { Vector3 }
	local line = { points[1] }
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local d = b - a
		if d.Magnitude < 8 then
			table.insert(line, b)
			continue
		end
		local u = d.Unit
		-- (the first point is where the guests stand, the last where they'll stand: the rest are
		-- doorways, stepped into the room from)
		local from = if i > 2 then a + u * 4 else a
		local to = if i < #points then b - u * 4 else b
		local key = string.format("%d,%d>%d,%d", a.X // 2, a.Z // 2, b.X // 2, b.Z // 2)
		local leg = legs[key]
		if leg == nil then
			leg = {}
			local path = PathfindingService:CreatePath({
				AgentRadius = 1.5,
				AgentHeight = 6,
				AgentCanJump = true,
				WaypointSpacing = 4,
			})
			local up = Vector3.new(0, 2, 0)
			local ok = pcall(function()
				path:ComputeAsync(from + up, to + up)
			end)
			if ok and path.Status == Enum.PathStatus.Success then
				for _, wp in path:GetWaypoints() do
					table.insert(leg, wp.Position)
				end
			end
			legs[key] = leg
		end
		-- the leg's bends only (a waypoint in a straight run adds nothing to the line)
		for k = 2, #leg - 1 do
			local p0 = line[#line]
			local v1 = leg[k] - p0
			local v2 = leg[k + 1] - leg[k]
			if v1.Magnitude > 0.5 and v2.Magnitude > 0.5 and v1.Unit:Dot(v2.Unit) < 0.985 then
				table.insert(line, leg[k])
			end
		end
		table.insert(line, b)
	end
	return line
end

-- TO THE NEXT ROOM, BY MAP (the user, 2026-12-06: "show the minimap and people's icons moving,
-- then you're in the next room"): every screen shows the museum's map, the way through the
-- doorways, and everyone's icon following the Curator's (controllers/Night/travel). While the
-- screens are black, the guests are moved in just inside the door they'd come through, the ghosts
-- with them, and the Curator in front of them.
local function travel(from: string, to: string)
	local T = Config.Travel
	local living = State.living()
	local here = centroid(living) or Areas.centre(from) or Vector3.zero
	local doors = Stork.route(from, to, groundY())
	local entry = if #doors > 0 then doors[#doors] else (Areas.centre(to) or here)
	local places, group = arrivalPlaces(to, entry, #living)
	local points = { here }
	for _, d in doors do
		table.insert(points, d)
	end
	table.insert(points, group)
	points = walkway(points)
	local guests = {}
	for _, p in living do
		table.insert(guests, { who = p.model, user = p.userId, colour = p.colour, name = p.name })
	end
	Coins.clear()
	local lead = 0.15
	setStage("travel", lead + T.open + T.move + T.arrive + T.fadeOut + T.black + T.fadeIn)
	-- (no "the": the rooms' short names read as places, "Next stop: SPACE!"; the user, 2026-12-21,
	-- of "Next stop: the EGYPT")
	curator(string.format("Next stop: %s! Stay together, guests.", roomLabel(to)), "walk")
	Net.fireAllClients("NightEvent", "travel", {
		to = to,
		label = roomLabel(to),
		points = points,
		guests = guests,
		startAt = serverNow() + lead,
	})
	pause(lead + T.open + T.move + T.arrive + T.fadeOut + 0.05)
	if State.phase ~= "Night" then
		return
	end
	local mid = Areas.centre(to) or group
	for i, p in living do
		local at = places[i]
		if at then
			local up = Vector3.new(0, 4, 0)
			place(p, CFrame.lookAt(at + up, Vector3.new(mid.X, at.Y, mid.Z) + up))
		end
	end
	-- the ghosts with them, floating at their height over the guests (controllers/Night/ghost)
	for _, p in State.participants do
		if not p.alive and p.player and p.model and p.model.Parent then
			place(p, CFrame.new(group + Vector3.new(0, Config.Ghost.hover, 0)))
		end
	end
	greet(to)
	Stork.show(true)
	pause(T.black + T.fadeIn - 0.05)
end

-- one stop of the tour in `room` (`prev`: the room before); returns whether someone was killed

local function stop(room: string, n: number, first: boolean, prev: string?): boolean
	State.room = room
	killedThisStop = nil
	table.clear(votes)
	Ghosts.newRoom()
	workspace:SetAttribute("NightStop", n)
	dark = nil
	if first then
		opening(room)
	else
		travel(prev or Maps.current().first, room)
		if State.phase ~= "Night" then
			return false
		end
		Ghosts.bringAlong()
		-- SETTLE: this room's coins, one lot each
		Coins.deal(spotsIn(room))
		setStage("settle", ST.settle)
		curator(SETTLE_LINES[rng:NextInteger(1, #SETTLE_LINES)])
		pause(ST.settle)
	end
	if State.phase ~= "Night" then
		return false
	end
	-- the lights stutter, and the Curator flaps up into the rafters (controllers/Night/curator; the
	-- user, 2026-12-06: "he just flew up... then he flies back down after a death")
	Stork.show(false)
	setStage("flicker", ST.flicker)
	workspace:SetAttribute("Flicker", true)
	pause(ST.flicker)
	workspace:SetAttribute("Flicker", nil)
	-- BLACKOUT: the lights go, THEN every knife comes out (the same on everyone). Never a moment
	-- before the dark (the user, 2026-12-07: "I hope it doesn't happen even a bit before the lights
	-- go off, because other people would see... it should be smooth"): the dark first, a beat for
	-- every screen to have it, then each skeleton reaches back for its knife
	setStage("blackout", ST.blackout)
	eachPlayer(function(pl, _, t)
		Analytics.tourStop(pl, n)
		if t == 0 then
			Analytics.onboard(pl, "First lights out")
		end
	end)
	workspace:SetAttribute("Blackout", true)
	-- THIS ROOM'S DARK (config/Night.Clue): where everyone stood as the lights went out
	do
		local m = State.root(State.murderer())
		if m then
			local seenNow: { [string]: Vector3 } = {}
			for _, p in State.living() do
				local r = State.root(p)
				if r then
					seenNow[p.id] = r.Position
				end
			end
			dark = { at = m.Position, room = room, seen = seenNow }
		end
	end
	knivesOut = false
	task.delay(Config.KnifeDelay, function()
		if State.stage == "blackout" and State.phase == "Night" then
			drawAll("Knife")
			knivesOut = true
		end
	end)
	local killAt: number? = nil
	pause(ST.blackout, function()
		if killedThisStop and killAt == nil then
			killAt = os.clock()
		end
		watchedNow(true)
		keepIn()
		return killAt ~= nil and os.clock() - killAt >= ST.afterKill
	end)
	watchedNow(false)
	-- the knives go back on the belt while it is still dark, then the lights come on
	knivesOut = false
	holdAll("None")
	task.wait(Config.KnifeDelay)
	workspace:SetAttribute("Blackout", nil)
	Stork.show(true)
	if State.phase ~= "Night" then
		return false
	end
	local victim = killedThisStop
	if victim == nil then
		curator("Lights on... everyone's still here? How dull. Moving on!", "quiet")
		pause(3)
		return false
	end
	if checkWin() then
		return true
	end
	-- THE BODY: everyone frozen where they stand (who stood by the bones is the clue), every camera
	-- on the bones and pulling back over the room, "<NAME> IS DEAD" (the user, 2026-12-06: "when
	-- lights are back have the camera show who is dead and say their name is dead")
	setStage("body", ST.body)
	hold(true)
	local body: Vector3? = nil
	if bodies then
		for _, c in bodies:GetChildren() do
			if c:GetAttribute("Who") == victim.name and c:IsA("Model") then
				body = c:GetPivot().Position
			end
		end
	end
	local seen: { [string]: Vector3 } = {}
	for _, p in State.living() do
		local r = State.root(p)
		if r then
			seen[p.id] = r.Position
		end
	end
	curator("Oh dear. Who did this?! Remember who stood where...", "body")
	Net.fireAllClients("NightEvent", "body", {
		at = body,
		name = victim.name,
		colour = victim.colour,
		room = room,
		seconds = ST.body,
	})
	-- the ring is worked out meanwhile (it takes up to about 0.4 s in a crowded room)
	local t0 = os.clock()
	local layout = ringLayout(room, #State.living())
	if layout == nil then
		log:warn("no ring fits: the vote is where they stand", { room = room })
	end
	pause(math.max(ST.body - (os.clock() - t0), 0))
	if State.phase ~= "Night" then
		return true
	end
	-- THE RING: a blink, and everyone stands in a ring facing in, revolvers out; then THE CLUE
	-- CYLINDER spins, so the vote opens with CLUE or NO CLUE already known (the user, 2026-12-21:
	-- "the no clue or clue should be there before now voting opens. So people start voting with a
	-- clue or without it")
	local CC = Config.Clue
	setStage("ring", ST.ring + CC.spin + CC.show)
	Net.fireAllClients("NightEvent", "blink", { seconds = ST.ring })
	pause(ST.ring * 0.45)
	if layout then
		ringPlace(layout)
	end
	holdAll("Revolver")
	for _, p in State.living() do
		if p.model then
			Hands.aim(p.model, nil)
		end
	end
	pause(ST.ring * 0.55)
	local clue = spinWheel(room, seen)
	pause(CC.spin + CC.show)
	if State.phase ~= "Night" then
		return true
	end
	-- VOTE
	setStage("vote", ST.vote)
	eachPlayer(function(pl, p, t)
		if t == 0 then
			Analytics.onboard(pl, "First vote", { if p.alive then "alive" else "ghost" })
		end
	end)
	curator(
		if clue
			then CLUE_LINES[clue.kind] .. " Revolvers out!"
			else "Revolvers out! Point at the murderer!",
		"vote"
	)
	table.clear(votes)
	local botsVoted = false
	votesHeld += 1
	log:info("vote", { n = votesHeld, stop = n })
	local voteEnds = os.clock() + ST.vote
	while os.clock() < voteEnds and State.phase == "Night" do
		-- the bots make up their minds a second into the vote (the clue's known by then)
		if not botsVoted and voteEnds - os.clock() < ST.vote - 1 then
			botsVoted = true
			local said = {}
			for _, p in State.living() do
				if p.bot then
					local pick, why = botVote(p, body, seen, n, clue)
					if pick and why then
						votes[p.id] = pick.id
						table.insert(said, { who = p, pick = pick, why = why })
					end
				end
			end
			botSays(said)
		end
		-- NOBODY POINTS YET: revolvers held down at the side and bots keep still till the reveal
		-- (the user, 2026-12-10). Nor does any screen hear the count before then: the close-ups
		-- go round at random, so they give nothing away (controllers/Night/hands)
		task.wait(0.25)
	end
	if State.phase ~= "Night" then
		return true
	end
	-- SHOT: THE FIRING SQUAD. Every revolver that pointed at them fires in turn, a bullet each
	-- (the user, 2026-12-06: "you should see all the bullets of the people who pointed to him go
	-- off"); the bones burst at the first
	-- (each player's vote, for the analytics: at the murderer, at someone else, or nobody)
	local guilty = State.murderer()
	eachPlayer(function(pl, p, t)
		if p.alive and p ~= guilty then
			local pick = votes[p.id]
			Analytics.event(pl, "Vote", n, {
				if pick == nil
					then "no pick"
					elseif guilty and pick == guilty.id then "murderer"
					else "wrong",
				if t == 0 then "first tour" else "again",
			})
		end
	end)
	local shot, tally = count()
	-- (for the credits: who pointed at the murderer)
	local k = State.murderer()
	for voter, who in votes do
		local v = State.get(voter)
		if k and who == k.id and v and v.alive then
			pointedRight[voter] = (pointedRight[voter] or 0) + 1
			-- (the board's MURDERERS CAUGHT: a vote that shot them)
			if shot == k then
				Records.add(v.player, "Caught", 1)
			end
		end
	end
	setStage("shot", ST.shot)
	if shot == nil then
		curator("Nobody pointed at anybody? Cowards! On we go...", "quiet")
		pause(ST.shot)
	else
		local shooters = {}
		for voter, who in votes do
			if who == shot.id then
				local v = State.get(voter)
				if v and v.model then
					table.insert(shooters, v.model)
				end
			end
		end
		local wait = Config.Squad.aim
		-- THE REVEAL: every arm comes up on its vote at once (a bot turns to face it), with the
		-- counts over the skulls (controllers/Night/hud); the volley after Squad.aim
		local function chestOf(p: Participant): BasePart?
			local who = State.get(votes[p.id])
			return who
				and who.model
				and (
					who.model:FindFirstChild("UpperTorso") or who.model:FindFirstChild("Head")
				) :: BasePart?
		end
		for _, p in State.living() do
			local chest = chestOf(p)
			local r = State.root(p)
			if p.bot and chest and r then
				r.CFrame = CFrame.lookAt(
					r.Position,
					Vector3.new(chest.Position.X, r.Position.Y, chest.Position.Z)
				)
			end
		end
		-- EVERY ARM ON ITS PICK (the user, 2026-12-10: "if a skeleton is pointing at yellow, their
		-- hand should also be in that direction"): the arm is posed in its own body's space, so it
		-- is posed again and again till the volley, as each one turns to face its pick (a player
		-- turns on their own screen, a moment before the server sees it)
		-- EVERY GUN UP, picked or not (the user, 2026-12-16: "all the hands should point... Sometimes
		-- it's not all of them"): one who never settled on anyone still raises it, at whoever's
		-- most in front of them (for the look only: no sight, not counted).
		local idle: { [Participant]: BasePart } = {}
		for _, p in State.living() do
			local r = State.root(p)
			if chestOf(p) == nil and r then
				local best, bestDot = nil, -2
				for _, q in State.living() do
					local c = q ~= p
						and q.model
						and q.model:FindFirstChild("UpperTorso") :: BasePart?
					if c then
						local to = (c.Position - r.Position) * Vector3.new(1, 0, 1)
						local dot = if to.Magnitude > 0.1
							then to.Unit:Dot(r.CFrame.LookVector)
							else -2
						if dot > bestDot then
							best, bestDot = c, dot
						end
					end
				end
				if best then
					idle[p] = best
				end
			end
		end
		local function aimAll()
			for _, p in State.living() do
				if p.model then
					Hands.aim(p.model, chestOf(p) or idle[p])
				end
			end
		end
		-- the final count, by body, out only now (no live counts in the vote: controllers/Night/hud)
		local counted = {}
		for id, many in tally do
			local w = State.get(id)
			if w and w.model then
				table.insert(counted, { who = w.model, n = many })
			end
		end
		-- who points at whom, for the sights (controllers/Night/laser)
		local aims = {}
		for _, p in State.living() do
			local w = State.get(votes[p.id])
			if p.model and w and w.model and chestOf(p) then
				table.insert(aims, { from = p.model, to = w.model })
			end
		end
		Net.fireAllClients("NightEvent", "shot", {
			who = shot.model,
			aims = aims,
			counts = counted,
			name = shot.name,
			votes = tally[shot.id] or 0,
			shooters = shooters,
			fireAt = serverNow() + wait,
		})
		-- (a tie needs no words: the counts show it, the doomed one's red. The Curator said the coin
		-- from 2026-12-07 till the counts came out at the reveal, 2026-12-10: "you don't need to
		-- now have the curator be speaking. People will tell")
		local aimFrom = os.clock()
		while os.clock() - aimFrom < wait and State.phase == "Night" do
			aimAll()
			task.wait(0.05)
		end
		aimAll()
		local r = State.root(shot)
		bones(shot, if r then r.Position - Vector3.new(0, 1, 0) else nil)
		out(shot, "shot")
		remove(shot)
		-- EVERY ARM DOWN TOGETHER a beat after the volley (the user, 2026-12-16: "for the real
		-- player, after the shooting... the hand stays up for the [others] it drops. That's not
		-- right... everyone they drop or everyone they stay up"): the one they aimed at is gone,
		-- so all of them lower the revolver to the side at once, through the verdict.
		local beat = math.clamp(ST.shot - wait, 0, ARMS_DOWN)
		pause(beat)
		for _, p in State.living() do
			if p.model then
				Hands.aim(p.model, nil)
			end
		end
		pause(ST.shot - wait - beat)
		-- VERDICT, with a beat of suspense first (the user, 2026-12-07: "it should light up red or
		-- green to let people know if they killed the right person... a bit of suspense. Maybe the
		-- curator says something"): the Curator draws it out, every screen holds its breath
		-- (controllers/Night/verdict), then the stamp: green, the murderer; red, an innocent
		setStage("verdict", ST.suspense + ST.verdict)
		curator(SUSPENSE_LINES[rng:NextInteger(1, #SUSPENSE_LINES)], "coin")
		Net.fireAllClients("NightEvent", "suspense", {
			name = shot.name,
			colour = shot.colour,
			seconds = ST.suspense,
		})
		pause(ST.suspense)
		if State.phase ~= "Night" then
			return true
		end
		local right = shot.role == "Murderer"
		if right then
			Ghosts.murdererKnown()
		end
		curator(
			if right
				then string.format(
					"%s WAS THE MURDERER! Well done, guests!",
					string.upper(shot.name)
				)
				else string.format(
					"%s was innocent... The murderer is still among you.",
					string.upper(shot.name)
				),
			if right then "caught" else "wrong"
		)
		Net.fireAllClients(
			"NightEvent",
			"verdict",
			{ name = shot.name, colour = shot.colour, murderer = right }
		)
		pause(ST.verdict)
	end
	hold(false)
	holdAll("None")
	checkWin()
	return true
end

-- THE TOUR GOES ROUND (the user, 2026-12-07: "we somehow went into the same rooms like twice in a
-- row. Don't reuse the same rooms... should we be going round instead of the curator taking us to
-- random rooms?"). From each room the Curator takes the guests to one of the two nearest rooms
-- (by the walk through the doorways) they haven't seen tonight: short walks, no doubling back, a
-- different loop every night. Only once every room has been seen does it start a new lap, and
-- never back into the room it just left.
local function walkLength(from: string, to: string): number
	local a, b = Areas.centre(from), Areas.centre(to)
	if a == nil or b == nil then
		return math.huge
	end
	local doors = Stork.route(from, to, a.Y)
	local length, at = 0, a
	for _, d in doors do
		length += (d - at).Magnitude
		at = d
	end
	return length + (b - at).Magnitude
end

local function nextRoom(from: string, seen: { [string]: boolean }): string
	local left = {}
	local stops = Maps.current().rooms
	for _, r in stops do
		if not seen[r] and r ~= from then
			table.insert(left, r)
		end
	end
	if #left == 0 then
		-- a new lap: every room but this one (marked seen, or the lap could come back to it)
		table.clear(seen)
		seen[from] = true
		for _, r in stops do
			if r ~= from then
				table.insert(left, r)
			end
		end
	end
	table.sort(left, function(x, y)
		return walkLength(from, x) < walkLength(from, y)
	end)
	return left[rng:NextInteger(1, math.min(2, #left))]
end

---------------------------------------------------------------------------- the tour

-- the bots that were on this tour (they walk the lobby again after it)
local tourBotNames: { string } = {}

-- how many may walk the lobby: never so many that bots and players together pass a full tour
local function lobbyCap(): number
	return math.max(0, Config.Bots.fill - #Players:GetPlayers())
end

-- how many walk the lobby now: somewhere in config/Night.Bots.lobby (it changes as they come and go)
local function lobbyWant(): number
	return math.min(rng:NextInteger(Config.Bots.lobby[1], Config.Bots.lobby[2]), lobbyCap())
end

local function lobbyWalkers(names: { string }?)
	Bots.lobby(lobbyWant(), Bodies.skeleton, names)
end

local function participantsFrom(players: { Player }): { Participant }
	local list: { Participant } = {}
	for _, pl in players do
		if pl.Character and pl.Character.Parent then
			local colour = pl:GetAttribute("BoneColour")
			table.insert(list, {
				id = "p" .. pl.UserId,
				name = pl.DisplayName,
				userId = pl.UserId,
				player = pl,
				model = pl.Character,
				alive = true,
				role = "Innocent",
				colour = if type(colour) == "string" then colour else "",
			})
		end
	end
	return list
end

local function drawMurderer(list: { Participant }): Participant
	for _, p in list do
		if p.player and p.player:GetAttribute("DevRole") == "Murderer" then
			return p
		end
	end
	-- the weighted draw (Night/odds): the longer since you were the murderer, the likelier
	local pool = {}
	for _, p in list do
		if not (p.player and p.player:GetAttribute("DevRole") == "Innocent") then
			table.insert(pool, p)
		end
	end
	if #pool == 0 then
		pool = list
	end
	local ids = {}
	for _, p in pool do
		table.insert(ids, p.id)
	end
	local id = Odds.draw(ids)
	for _, p in pool do
		if p.id == id then
			return p
		end
	end
	return pool[rng:NextInteger(1, #pool)]
end

function Night.run(players: { Player })
	State.reset()
	table.clear(picked)
	table.clear(pointedRight)
	kills = 0
	State.on = true
	local Doubloons = require(script.Parent.Doubloons) :: any
	floor = Doubloons.floorSpots()
	-- everyone's colour for this tour (white in the lobby: services/Bodies)
	Bodies.deal(players)
	local list = participantsFrom(players)
	-- THE LOBBY'S WALKERS GO ON THE TOUR (2026-12-18; the user, sitting one out: "every other
	-- skeleton in the lobby should disappear if I'm staying, but they stay with me, which doesn't
	-- make sense"): they leave the lobby as it starts, and are the first of the bots that fill it
	-- (Night/bots), under their own names; they come back with everyone (Night.backToLobby)
	local walking = Bots.lobbyClear()
	local fill = if RunService:IsStudio()
		then (function()
			local n = workspace:GetAttribute("NightBots")
			return if type(n) == "number" then n else Config.BotsInStudio
		end)()
		else math.max(0, Config.Bots.fill - #list)
	do
		local foyer = spotsIn(Maps.current().first)
		local bots = Bots.spawn(fill, floor, Bodies.skeleton, foyer, Bots.names(fill, walking))
		tourBotNames = {}
		for k, b in bots do
			table.insert(tourBotNames, b.model.Name)
			local id = "b" .. k
			local colour = Bodies.take(id) or ""
			table.insert(list, {
				id = id,
				name = b.model.Name,
				userId = 0,
				model = b.model,
				alive = true,
				role = "Innocent",
				colour = colour,
				bot = b,
			})
		end
	end
	if #list < 2 then
		State.on = false
		lobbyWalkers(walking) -- (no tour after all: they walk on)
		return
	end
	local murderer = drawMurderer(list)
	murderer.role = "Murderer"
	-- the test panel's BE THE MURDERER / BE A GUEST is for ONE tour (left on, a tester was never
	-- the murderer while the lobby said 100%: 2026-12-06)
	for _, p in list do
		if p.player then
			p.player:SetAttribute("DevRole", nil)
		end
	end
	local everyone = {}
	for _, p in list do
		table.insert(everyone, p.id)
	end
	Odds.drawn(everyone, murderer.id)
	-- (drawn with a murderer boost, Night/boost: used)
	if murderer.player and murderer.player:GetAttribute("DevRole") ~= "Murderer" then
		local boosts = murderer.player:GetAttribute("MurdererBoost")
		if type(boosts) == "number" and boosts > 0 then
			Boost.spent(murderer.player)
		end
	end
	State.murdererId = murderer.id
	for _, p in list do
		State.participants[p.id] = p
		table.insert(State.order, p.id)
		if p.model then
			Hands.give(p.model)
		end
	end
	local b = Instance.new("Folder")
	b.Name = "NightBodies"
	b.Parent = workspace
	bodies = b
	for _, p in list do
		if p.bot then
			Bots.run(p.bot, p, stab)
		end
	end
	-- anyone whose body goes some other way, or who leaves, is out
	local watches: { RBXScriptConnection } = {}
	for _, p in list do
		local m = p.model
		if m then
			table.insert(
				watches,
				m.AncestryChanged:Connect(function(_, parent)
					if parent == nil and p.alive and p.model == m then
						out(p, "left")
						checkWin()
					end
				end)
			)
		end
	end
	table.insert(
		watches,
		Players.PlayerRemoving:Connect(function(pl)
			local p = State.ofPlayer(pl)
			if p and p.alive then
				out(p, "left")
				checkWin()
			end
		end)
	)
	dark = nil
	votesHeld = 0
	State.phase = "Night"
	publish()
	log:info("tour started", { players = #list, murderer = State.murdererId })
	-- the stops, until someone wins
	local quiet = 0
	local prev: string? = nil
	local seen: { [string]: boolean } = {}
	local room = Maps.current().first
	for n = 1, 99 do
		if State.phase ~= "Night" then
			break
		end
		if n > 1 then
			room = nextRoom(prev :: string, seen)
		end
		seen[room] = true
		local killed = stop(room, n, n == 1, prev)
		prev = room
		if State.phase ~= "Night" then
			break
		end
		quiet = if killed then 0 else quiet + 1
		if quiet >= Config.QuietRoomsToLose then
			-- the Curator says it first, then the result (the user, 2026-12-06: "the curator should
			-- speak, and then maybe it shows up quickly")
			curator(
				"Two rooms and nobody murdered? The murderer lost their nerve! Guests, you win!",
				"caught"
			)
			pause(Config.QuietWinPause)
			finish("Innocents", "Two rooms passed without a murder.")
			break
		end
	end
	if State.phase == "Night" then
		finish("Innocents", "The tour is over.")
	end
	-- tidy up
	for _, c in watches do
		c:Disconnect()
	end
	for _, p in list do
		if p.bot then
			Bots.stop(p.bot)
		end
		if p.player then
			p.player:SetAttribute("Watched", nil)
		end
	end
	hold(false)
	workspace:SetAttribute("Blackout", nil)
	workspace:SetAttribute("Flicker", nil)
	workspace:SetAttribute("NightStop", nil)
	workspace:SetAttribute("NightStageEndsAt", nil)
	-- (the banner, the credits and the result card: controllers/Night/finale)
	task.wait(Config.EndHold)
	-- (back from their first tour, for the analytics)
	for _, p in list do
		if p.player and not p.spectator and p.player.Parent and Analytics.tours(p.player) == 1 then
			Analytics.onboard(p.player, "Back in the lobby")
		end
	end
	-- the ghosts go back to the lobby with everyone (a fresh body there, armed by services/Bodies);
	-- the survivors keep theirs, weapons back on the belt (worn in the lobby too: the user,
	-- 2026-12-06, "that's what people are flexing")
	for _, p in list do
		if p.player and not p.alive and p.player.Parent then
			p.player:LoadCharacter()
		elseif p.model and p.player then
			Hands.hold(p.model, "None")
		elseif p.model then
			Hands.drop(p.model)
		end
		if p.bot then
			Bodies.free(p.id)
		end
	end
	-- the ones who watched as ghosts go back too
	for _, p in State.participants do
		if p.spectator and p.player and p.player.Parent then
			p.player:LoadCharacter()
		end
	end
	Ghosts.clear()
	-- (the tour's bots stay with the players till they're all moved: Night.backToLobby)
	Stork.clear()
	if bodies then
		bodies:Destroy()
		bodies = nil
	end
	State.on = false
end

-- BACK TO THE LOBBY (services/Rounds' endRound, as it moves the players to `at`): the tour's bots
-- go with them, the way the players do (Night/bots lobbyReturn), never all at once before them
function Night.backToLobby(at: Vector3)
	Bots.clear()
	-- (no more than a couple over the lobby's cap with the ones already walking: the rest just
	-- don't come back, unseen in the move; 14 crowded it, 2026-12-16)
	local room = lobbyCap() + 2 - #Bots.lobbyNames()
	local back = {}
	for k, name in tourBotNames do
		if k <= room then
			table.insert(back, name)
		end
	end
	tourBotNames = {}
	Bots.lobbyReturn(back, at, Bodies.skeleton)
end

-- JOINED WHILE A TOUR IS ON (the user, 2026-12-07: "when I join in a server and a game is going on,
-- I really like what Society of Suspects does, which just makes it you're spectating like as a
-- ghost or something until the next round... so you're not bored waiting in the lobby"): `player`
-- becomes a ghost over the guests at once (every ghost's sight, flight, chat and bets), and comes
-- back to the lobby with everyone. services/Rounds calls it for a new arrival, and for anyone in
-- the lobby who presses WATCH. False if there's no tour to watch.
function Night.spectate(player: Player): boolean
	if State.phase ~= "Night" or State.ofPlayer(player) ~= nil then
		return false
	end
	local c = player.Character
	if c == nil or c.Parent == nil then
		return false
	end
	local p: Participant = {
		id = "p" .. player.UserId,
		name = player.DisplayName,
		userId = player.UserId,
		player = player,
		model = c,
		alive = false,
		role = "Innocent",
		colour = "",
		outWhy = "spectating",
		spectator = true,
	}
	Analytics.watched(player)
	State.participants[p.id] = p
	table.insert(State.order, p.id)
	local mid = centroid(State.living())
	if mid then
		place(p, CFrame.new(mid + Vector3.new(0, Config.Ghost.hover + 4, 0)))
	end
	player:SetAttribute("InRound", true)
	State.tell(p, "NightRole", { role = "Innocent", colour = "", spectator = true })
	Ghosts.make(p)
	State.tell(p, "NightEvent", "curator", {
		text = "Ah, a late guest! Float along as a ghost and guess who the murderer is. You're in the next tour.",
	})
	log:info("spectating", { player = player.Name })
	return true
end

---------------------------------------------------------------------------- the Studio test panel

local function onAdmin(player: Player, action: any, _arg: any)
	if not RunService:IsStudio() or not Net.isString(action, 32) then
		return
	end
	if action == "endMurderer" then
		finish("Murderer", "Ended from the test panel.")
	elseif action == "endInnocents" then
		finish("Innocents", "Ended from the test panel.")
	elseif action == "startNow" then
		workspace:SetAttribute("DevStartNow", true)
	elseif action == "dieNow" then
		-- become a ghost on the spot (to try the ghost side)
		local p = State.ofPlayer(player)
		if p and p.alive and State.phase == "Night" then
			out(p, "test")
			remove(p)
			Ghosts.died(p)
			checkWin()
		end
	elseif action == "ringHere" then
		-- the vote's ring for the room you stand in, for `_arg` guests (default 8): its places
		-- marked for 20 s (to try a room's ring without waiting for a tour to stop there)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local room = root and Areas.at((root :: BasePart).Position)
		local n = if type(_arg) == "number" then math.clamp(math.floor(_arg), 2, 16) else 8
		local l = room and ringLayout(room, n)
		log:info("ring test", { room = room, guests = n, fits = l ~= nil })
		if l then
			for _, at in l.places do
				local m = Instance.new("Part")
				m.Name = "RingTestMark"
				m.Anchored, m.CanCollide, m.CanQuery = true, false, false
				m.Material = Enum.Material.Neon
				m.Color = Color3.fromRGB(80, 255, 120)
				m.Size = Vector3.new(1.5, 6, 1.5)
				m.CFrame = CFrame.new(at + Vector3.new(0, 3, 0))
				m.Parent = workspace
				Debris:AddItem(m, 20)
			end
		end
	elseif action == "beMurderer" or action == "beInnocent" then
		player:SetAttribute("DevRole", if action == "beMurderer" then "Murderer" else "Innocent")
	end
	local me = State.ofPlayer(player)
	Net.fireClient(
		"NightEvent",
		player,
		"admin",
		{ role = me and me.role or nil, dev = player:GetAttribute("DevRole") }
	)
end

function Night.init()
	if RunService:IsStudio() then
		Net.listen("NightAdmin", onAdmin)
	end
	Ghosts.init()
	Stork.init()
	Coins.init(pay)
	Net.listen("NightStab", function(player: Player, target: any)
		local p = State.ofPlayer(player)
		if p then
			stab(p, if typeof(target) == "Instance" then State.ofModel(target) else nil)
		end
	end)
	Net.listen("NightAim", onAim)
end

function Night.start()
	workspace:SetAttribute("NightPhase", "Idle")
	Odds.start()
	Crew.start()
	-- a few others about the lobby from the start, fewer as players come (Night/bots)
	task.defer(lobbyWalkers, nil)
	Bots.lobbyDrift(lobbyWant)
	Players.PlayerAdded:Connect(function()
		Bots.lobbyTrim(lobbyCap())
	end)
end

return Night
