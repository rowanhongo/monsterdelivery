--!strict
-- Night  (server service)  Skullduggery
--
-- OWNS: THE MURDER ROUND, once services/Rounds has brought everyone to the map (the agreed design:
--   the end of docs/skeleton/murder-tour.md; every number: config/Night). One murderer is drawn.
--   The first room: the welcome, every role card at once. Then the round, RoundSeconds of it:
--     roam      lights on: everyone free to walk the whole map. Tasks to do (Night/tasks), safes to
--               find (Night/safes), bodies to report. Till the murderer switches the lights off
--               (LIGHTS OUT, `lights`: not sooner than LightsCooldown after the last time)
--     flicker   the lights stutter: the safes open, if the tasks were done
--     blackout  lights out: the murderer may stab as many as they can reach
--   A body reported (E on it) or EMERGENCY MEETING pressed, a MEETING:
--     body / called   whose body (every camera on it), or who pressed the button
--     ring      a blink, and everyone stands in a ring in the first room, facing in
--     talk      15 s: the caller may ACCUSE one person
--     vote      everyone points their revolver (the last 3 s, locked: the close-ups); the most
--               pointed-at is shot (a tie, a coin flip; most of them pointing at nobody, nobody)
--     shot      the firing squad; the bones burst
--     verdict   who they were; then the lights are on again
--   The murderer shot, or the time run out (the meetings stop the clock): the guests win. One guest
--   left: the murderer wins, and that guest is the survivor. The dead float on as ghosts
--   (Night/ghosts), or go back to the lobby (`leave`).
--   Its parts: state, hands (the knife and revolver), safes, tasks, ghosts, bots, coins.
-- PUBLIC STATE on workspace attributes, for every screen: NightPhase ("Night", "Over"),
--   NightStage, NightStageEndsAt (server time; with the lights on, the end of the round),
--   NightLightsAt (when the murderer may switch the lights off), NightStop (the blackout coming, 1
--   and on), NightLiving, NightMeetings (emergency meetings left),
--   NightSafes, NightTasks, NightTasksLeft, Blackout (true while the lights are out), Flicker (true
--   while they stutter).
--   Roles are secret: each player hears only their own (NightRole).
--   Each player's "Watched" (0..1): how near the murderer is in the dark (controllers/Night/
--   watched), never who or where.
-- STUDIO TESTS: player:SetAttribute("DevRole", "Murderer" | "Innocent"); workspace "NightBots".

local CollectionService = game:GetService("CollectionService")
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
local Own = require(ReplicatedStorage.Shared.util.Own)

local State = require(script.state)
local Hands = require(script.hands)
local Ghosts = require(script.ghosts)
local Odds = require(script.odds)
local Crew = require(script.crew)
local Boost = require(script.boost)
local Bots = require(script.bots)
local Stork = require(script.curator)
local Coins = require(script.coins)
local Safes = require(script.safes)
local Tasks = require(script.tasks)
local Parts = require(script.parts)
local Fight = require(script.darkfight)

local Data = require(script.Parent.Data) :: any
local AntiCheat = require(script.Parent.AntiCheat)
local Suspicion = require(script.suspicion)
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

-- how many died in this blackout, when the last one did, and the votes in the vote
local killedNow, killedAt = 0, 0
local votes: { [string]: string } = {} -- voter id -> who they point at
local sure: { [string]: boolean } = {} -- voter ids who pressed LOCK IN
-- the E on a body (`report`, further down)
local onReport: (Participant?, Model) -> boolean
local REPORT_REACH = 30 -- studs from where they fell (the bones roll a little)

local votesHeld = 0 -- this tour's votes so far, the one being pointed too

local lastSwing: { [string]: number } = {}
local knivesOut = false -- the knives are in hand (a beat after the lights go)
-- for the credits at the end (Night.finish): how often each one pointed at the murderer in a vote
local pointedRight: { [string]: number } = {}
-- whose revolver was on the murderer in the vote that shot them, and which revolver it was
-- (controllers/Night/shooters shows them at the end)
local shotThem: { { id: string, name: string, colour: string, gun: string?, userId: number? } } = {}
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
		AntiCheat.moved(p.player, root.Position)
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
	-- (not in the yacht's pool: a meeting stood in it, 2026-12-24)
	if down.Material == Enum.Material.Water then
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

-- how far from `from` along `dir` before a wall, `long` at most: everyone's bones looked through, as
-- they are this moment (`standRays`' list is as old as the last place looked for: a thrown knife
-- stopped in the thrower's own ribs, 2026-12-26)
local function reach(from: Vector3, dir: Vector3, long: number): number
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
	local rays = RaycastParams.new()
	rays.FilterType = Enum.RaycastFilterType.Exclude
	rays.RespectCanCollide = true
	rays.FilterDescendantsInstances = list
	local hit = workspace:Raycast(from, dir * long, rays)
	return if hit then hit.Distance else long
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
	-- MURDERED, not shot: it lies there till somebody presses E on it
	local at = State.root(p)
	local handle = copy:FindFirstChild("UpperTorso") or copy:FindFirstChild("Head")
	if burst == nil and at and handle and handle:IsA("BasePart") then
		copy:SetAttribute("Id", p.id)
		copy:SetAttribute("At", at.Position)
		copy:SetAttribute("Colour", p.colour)
		local q = Parts.prompt(handle, "Body", "REPORT THE BODY", 12)
		q.Triggered:Connect(function(player: Player)
			onReport(State.ofPlayer(player), copy)
		end)
	end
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
		Analytics.acted(player)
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
	Tasks.shut()
	Safes.release()
	publish()
	workspace:SetAttribute("Blackout", nil)
	workspace:SetAttribute("Flicker", nil)
	local k = State.murderer()
	local survivor: Participant? = nil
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
			-- (not the murderer whose leaving ended it: they'd be counted as having finished)
			if p.outWhy ~= "left" then
				Analytics.event(
					pl,
					"TourFinished",
					workspace:GetAttribute("NightStop") or 0,
					{ how, p.role or "-", as }
				)
				Analytics.roundOver(pl, t + 1, { how, as })
				Analytics.tourDone(pl)
			end
			canes[p.id] = EventShop.tour(pl, won, pickedCanes[pl] or 0)
			Analytics.earn(
				pl,
				picked[pl] or 0,
				Enum.AnalyticsEconomyTransactionType.Gameplay.Name,
				"pickups"
			)
		end
		Records.tell(p.player, "Kills")
		Records.tell(p.player, "Tasks")
		if p.outWhy ~= "left" then
			Records.add(p.player, "Tours", 1)
		end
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
	end
	-- THE CREDITS, rolled up after the banner (the user, 2026-12-07: "flash quickly a list, like
	-- the credits that roll up... whoever pointed at the Red murderer... to make those people feel
	-- seen"): only the good calls, each name in its bone colour
	-- (the murderer shot: the ones who shot them get a card each with their revolver instead, and only
	-- the others' good calls roll up: 2026-12-25)
	local credits = {}
	local function credit(p: Participant, text: string)
		table.insert(credits, { name = p.name, colour = p.colour, text = text })
	end
	local kc = if k then string.upper(k.colour) else "THE MURDERER"
	if k and #shotThem == 0 and winner ~= "Murderer" then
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
		local shown = false
		for _, s in shotThem do
			shown = shown or s.id == id
		end
		if p and p ~= k and not shown then
			local did = {}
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
			shooters = shotThem,
			caught = k == nil or not k.alive,
			winner = winner,
			reason = reason,
			murderer = k and k.name or "",
			murdererColour = k and k.colour or "",
			murdererId = k and k.userId or nil,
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
	p.outAt = os.clock()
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

---------------------------------------------------------------------------- nobody falls out

-- NOBODY FALLS OUT OF THE MAP (2026-12-24, the playtest: "it's supposed to be 7 guests left, but only
-- 4 are here in the meeting"): bodies had dropped through the floor and been deleted by Roblox, and
-- they were still counted as alive. Anyone living who drops UNDER studs below the map's own ground is
-- put back on the last floor they stood on; a body that's gone altogether is out, so the count is
-- always the truth.
-- (Below the ground, not below that last floor: it was 20 studs under where they last stood, and the
-- Dino Hall's balcony is 25 up, so whoever jumped off was put back up as they landed, over and over,
-- and out of the meeting's ring too: the user, 2026-12-26.)
local UNDER = 16
local function keepIn()
	local stood: { [Participant]: CFrame } = {}
	while State.phase == "Night" do
		local lost = false
		for _, p in State.living() do
			local r = State.root(p)
			local h = p.model and p.model:FindFirstChildOfClass("Humanoid")
			if r and h then
				local safe = stood[p]
				if safe and r.Position.Y < groundY() - UNDER then
					log:warn("fell out of the map, put back", {
						who = p.id,
						from = tostring(r.Position),
						stage = State.stage,
					})
					place(p, safe)
					if p.bot then
						pcall(r.SetNetworkOwner, r, nil)
					end
				elseif h.FloorMaterial ~= Enum.Material.Air and not r.Anchored then
					stood[p] = CFrame.new(r.Position + Vector3.new(0, 0.5, 0)) * r.CFrame.Rotation
				end
			elseif p.bot then
				log:warn("a body is gone", { who = p.id, stage = State.stage })
				out(p, "left")
				lost = true
			end
		end
		if lost then
			checkWin()
		end
		task.wait(0.25)
	end
end

---------------------------------------------------------------------------- the knife

-- may they use what's in their hand: in the dark only (worn on the back the rest of the time), not shut
-- in a safe (nothing reaches in or out), not stunned, not just teleported
local function armed(p: Participant): boolean
	-- (checked this moment, so a teleport and a stab together don't count)
	AntiCheat.now(p.player)
	return State.phase == "Night"
		and p.alive
		and p.model ~= nil
		and State.stage == "blackout"
		and knivesOut
		and not Safes.holds(p)
		and not AntiCheat.leapt(p.player)
		and not Fight.stunned(p)
end

-- the murderer's knife is in `victim`, stabbed or thrown (not once they've won: the last guest lives)
local function kill(p: Participant, victim: Participant)
	local at = State.root(victim)
	if not victim.alive or at == nil or #State.living() <= 2 then
		return
	end
	killedNow += 1
	killedAt = os.clock()
	kills += 1
	-- (kept quiet till the end: a number on them that goes up is on every screen, and would name them)
	Records.add(p.player, "Kills", 1, true)
	if p.player and Analytics.tours(p.player) == 0 then
		Analytics.onboard(p.player, "First kill")
	end
	-- (for the bots: who was in a safe just then, and who was near enough to catch a glimpse)
	local others = {}
	for _, q in State.living() do
		local r = State.root(q)
		if q ~= p and q ~= victim and r then
			table.insert(others, { id = q.id, at = r.Position, safe = Safes.holds(q) })
		end
	end
	Suspicion.kill(at.Position, p.id, others)
	-- the murderer hears the stab (a swing that misses is only a whoosh: controllers/Night/fight)
	State.tell(p, "NightEvent", "stabHit", {})
	log:info("kill", { murderer = p.id, victim = victim.id, room = Areas.at(at.Position) })
	bones(victim)
	State.tell(victim, "NightEvent", "killed", {})
	Net.fireAllClients("NightEvent", "scream", { at = at.Position })
	out(victim, "killed")
	remove(victim)
	Ghosts.died(victim)
end

local function stab(p: Participant, target: Participant?)
	if p.role ~= "Murderer" or Fight.busy(p) or not armed(p) or p.model == nil then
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
	if #State.living() <= 2 then
		return
	end
	local kr = State.root(p)
	if kr == nil then
		return
	end
	local reach = if p.player then Config.KillRange + Config.KillLeeway else Config.BotKillRange
	-- who this swing reaches now: the one the screen named, else the nearest (nobody through a wall)
	local function caught(): Participant?
		local at = kr.Position
		local function can(q: Participant): number?
			local r = State.root(q)
			if q == p or not q.alive or r == nil or Safes.holds(q) then
				return nil
			end
			local d = (r.Position - at).Magnitude
			return if d <= reach and (d < 4 or clearBetween(at, r.Position)) then d else nil
		end
		if target and can(target) then
			return target
		end
		local found: Participant?, best = nil, math.huge
		for _, q in State.living() do
			local d = can(q)
			if d and d < best then
				found, best = q, d
			end
		end
		return found
	end
	local victim = caught()
	-- (a player's swing is live for a moment: someone running into it, or just ahead of it, is caught)
	while victim == nil and p.player and os.clock() - now < Config.StabLive do
		task.wait()
		if not armed(p) or kr.Parent == nil then
			return
		end
		victim = caught()
	end
	if victim == nil then
		return
	end
	kill(p, victim)
end

---------------------------------------------------------------------------- the vote

-- A BOT'S PICK: from what it has seen this tour (Night/suspicion), and the caller's accusation if
-- it goes along with it; nil holds its fire.
-- NEVER A FIRST-TIMER EARLY ("bots... know not [to pick] a first time player in room one or even
-- room two"): a player on their first tour is left out of the bots' picks at stops 1 and 2.
-- Returns the pick and why, for the bot that says so (botSays).
local function firstTour(p: Participant): boolean
	if p.bot or p.player == nil then
		return false
	end
	local r = Records.of(p.player)
	return r ~= nil and (r.Tours or 0) == 0
end
local function botVote(
	me: Participant,
	stopNo: number,
	by: Participant?,
	accused: Participant?
): (Participant?, string?)
	local list = {}
	for _, p in State.living() do
		if p ~= me and not (stopNo <= 2 and firstTour(p)) then
			table.insert(list, p.id)
		end
	end
	local id, why = Suspicion.pick(
		me.id,
		list,
		if by
				and accused
				and by ~= me
				and accused ~= me
			then { by = by.id, human = by.player ~= nil, who = accused.id }
			else nil
	)
	return if id then State.get(id) else nil, why
end

-- A BOT SAYS WHY (the user, 2026-12-21: "They can say the reasons in the chat... but it should be
-- rare"): at most one bot a meeting, in the talk, `BOT_SAYS` of the time; a bubble over its head and
-- its line in the chat (controllers/Night "botSay")
local BOT_SAYS = 0.6
local SAYINGS = {
	saw = { "%s HAD THE KNIFE! I SAW IT!", "It's %s! I was right there!", "I saw %s do it!" },
	lied = { "%s got the wrong one shot...", "%s keeps blaming innocent people." },
	body = {
		"%s was right by the body!",
		"I saw %s standing over the bones...",
		"%s. Too close to the body.",
	},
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

local function onAim(player: Player, target: any, lockedIn: any)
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
	sure[me.id] = if lockedIn == true then true else nil
end

-- every player still in it has pressed LOCK IN (the bots don't wait to be asked)
local function allSure(): boolean
	local any = false
	for _, p in State.living() do
		if p.player then
			if not sure[p.id] then
				return false
			end
			any = true
		end
	end
	return any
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
	-- MOST HOLD THEIR FIRE: nobody is shot (the user agreed, 2026-12-24)
	local living, pointing = State.living(), 0
	for _, p in living do
		if votes[p.id] then
			pointing += 1
		end
	end
	if top == 0 or pointing * 2 < #living then
		return nil, tally, {}
	end
	table.sort(tied)
	-- A TIE: a coin flip (the user: "a coin is randomly flipped, and whoever it lands on gets shot");
	-- the tied come back too, for the coin every screen tosses (controllers/Night/coinflip)
	return State.get(tied[rng:NextInteger(1, #tied)]), tally, tied
end

---------------------------------------------------------------------------- the round's stages

local function pause(seconds: number, until_: (() -> boolean)?)
	local t0 = os.clock()
	while os.clock() - t0 < seconds do
		if State.phase ~= "Night" or (until_ and until_()) then
			return
		end
		task.wait(0.1)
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
			-- (nothing to watch for, shut in a safe)
			if on and kr and r and not Safes.holds(p) then
				w = math.clamp(1 - (r.Position - kr.Position).Magnitude / Config.WatchRange, 0, 1)
			end
			w = math.floor(w * 20 + 0.5) / 20
			if Own.get(p.player, "Watched") ~= w then
				Own.set(p.player, "Watched", if w > 0 then w else nil)
			end
		end
	end
end

-- the Curator drawing out the verdict
local SUSPENSE_LINES = {
	"And they were... let's see...",
	"The moment of truth, guests...",
	"Were you right? We shall see...",
	"Hmm... drumroll, please...",
}

-- after the volley, this long till every arm comes down (seconds)
local ARMS_DOWN = 0.7

-- everyone's hands: "None" (worn on the belt), "Knife" or "Revolver"
local function holdAll(what: string)
	for _, p in State.living() do
		if p.model then
			Hands.hold(p.model, what)
		end
	end
end

-- THE OPENING in the first room: the welcome, then every role card at once (the user, 2026-12-06;
-- why each part and its length: docs/skeleton/murder-tour.md). Then the round begins.
local function opening(room: string)
	local O = Config.Opening
	greet(room)
	-- the intro: every screen plays it (controllers/Night/intro), the Curator's lines with it
	setStage("welcome", O.welcome)
	local players = 0
	eachPlayer(function()
		players += 1
	end)
	eachPlayer(function(pl, p, t)
		Analytics.roundStarted(pl, t + 1, p.role or "-", players)
	end)
	pause(O.welcome)
	if State.phase ~= "Night" then
		return
	end
	eachPlayer(function(pl, _, t)
		if t == 0 then
			Analytics.onboard(pl, "Intro watched")
		end
	end)
	-- every role card flips at once (controllers/Night/reveal); the Curator is quiet meanwhile (the
	-- user, 2026-12-06 night: "the creator should not be speaking as we get our role assigned")
	setStage("roles", O.roles)
	eachPlayer(function(pl, p, t)
		Analytics.step(pl, "Round", "Role card", { p.role or "-" })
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
	if State.phase == "Night" then
		eachPlayer(function(pl, _, t)
			Analytics.step(pl, "Round", "Lights on")
			if t == 0 then
				Analytics.onboard(pl, "Lights on")
			end
		end)
	end
end

---------------------------------------------------------------------------- lights on

-- A MEETING HAS BEEN CALLED (while the lights are on): by whom, and over whose body (nil: the
-- button)
type Call = { by: Participant, body: Participant?, at: Vector3? }
local called: Call? = nil
local meetingsLeft = 0
local rang: { [string]: boolean } = {} -- who has used their one emergency meeting

-- the E on every body, while a meeting can be called
local function calls(on: boolean)
	if bodies then
		for _, q in bodies:GetDescendants() do
			if q:IsA("ProximityPrompt") then
				q.Enabled = on
			end
		end
	end
end

local function report(p: Participant?, copy: Model): boolean
	if p == nil or not p.alive or State.stage ~= "roam" or called ~= nil then
		return false
	end
	local dead = State.get(copy:GetAttribute("Id") :: any)
	if dead == nil then
		return false
	end
	-- (a player has to be standing at it: a cheat can press any prompt from anywhere)
	if p.player then
		local root, at = State.root(p), copy:GetAttribute("At")
		AntiCheat.now(p.player)
		if
			root == nil
			or typeof(at) ~= "Vector3"
			or AntiCheat.leapt(p.player)
			or (root.Position - at).Magnitude > REPORT_REACH
		then
			return false
		end
	end
	Analytics.acted(p.player)
	called = { by = p, body = dead, at = copy:GetAttribute("At") :: any }
	log:info("reported", { by = p.id, body = dead.id })
	return true
end
onReport = report

local function ring(p: Participant?)
	if p == nil or not p.alive or State.stage ~= "roam" or called ~= nil or meetingsLeft <= 0 then
		return
	end
	if rang[p.id] then
		return -- (one each)
	end
	rang[p.id] = true
	if p.player then
		p.player:SetAttribute("MeetingUsed", true)
	end
	meetingsLeft -= 1
	workspace:SetAttribute("NightMeetings", meetingsLeft)
	Analytics.acted(p.player)
	called = { by = p }
	log:info("emergency meeting", { by = p.id, left = meetingsLeft })
end

-- the bodies lying about: where they are and who, for the bots that walk past one
local function bodiesNow(): { { model: Model, at: Vector3 } }
	local out = {}
	for _, c in (if bodies then bodies:GetChildren() else {}) :: { Instance } do
		local at = c:GetAttribute("At")
		if c:IsA("Model") and typeof(at) == "Vector3" and c:GetAttribute("Id") ~= nil then
			table.insert(out, { model = c, at = at })
		end
	end
	return out
end

-- the Curator's line as the lights come on (short: about 15 characters a second is the children's
-- subtitle rate, the Netflix English style guide)
local function lightsLine(n: number, lost: number, kept: any): (string, string?)
	if lost > 0 then
		return if lost == 1
			then "Someone was murdered!"
			else string.format("%d people were murdered!", lost),
			"wrong"
	elseif Config.safesFor(#State.living()) == 0 then
		return "No safes left to hide in. Find the murderer!", nil
	elseif kept == "ready" then
		return "The safes are still unlocked. Stay close to one!", "caught"
	elseif n == 1 then
		return "Do the tasks to unlock the safes. The murderer decides when it goes dark!", nil
	elseif kept == "locked" then
		return "The safes are still locked. Finish the tasks!", nil
	end
	return "Safes have moved. Do the tasks to unlock them!", nil
end

-- THE ROUND'S CLOCK (server time it ends; a meeting puts it back) and THE MURDERER'S LIGHTS: when
-- they may go off again, and whether the murderer has just switched them off
local roundEnds = 0
-- (only bots left in it: the clock runs out here instead, Night.abandoned; `cut`: how much sooner)
local soon: number? = nil
local cut = 0
local pressed = false
local function lightsReady(at: number)
	workspace:SetAttribute("NightLightsAt", at)
end

-- LIGHTS OUT, pressed by the murderer (NightLights; a bot's: Night/bots)
local function lights(p: Participant?)
	local ready = workspace:GetAttribute("NightLightsAt")
	if
		p == nil
		or not p.alive
		or p.role ~= "Murderer"
		or State.phase ~= "Night"
		or State.stage ~= "roam"
		or called ~= nil
		or pressed
		or type(ready) ~= "number"
		or serverNow() < ready - 0.1
		or serverNow() >= roundEnds
	then
		return
	end
	pressed = true
	Analytics.acted(p.player)
	log:info("lights off", { by = p.id, left = math.floor(roundEnds - serverNow()) })
end

-- LIGHTS ON: everyone free to walk the whole map, till a meeting's called, the murderer switches
-- the lights off, or the time's up. The tasks and safes from before go on where they were left,
-- unless the last dark used the safes: then there are new ones.
local function lightsOn(n: number, lost: number)
	called = nil
	pressed = false
	killedNow = 0
	table.clear(votes)
	State.lit += 1
	Ghosts.newRoom()
	workspace:SetAttribute("NightStop", n)
	local left = #State.living()
	local safes, tasks = Config.safesFor(left), Config.tasksFor(left)
	local kept = workspace:GetAttribute("NightSafes")
	Safes.stow(false)
	local go = safes > 0 and (kept == "locked" or kept == "ready")
	if go then
		Safes.keep(safes)
	else
		Safes.deal(safes)
	end
	Coins.deal(floor)
	setStage("roam", roundEnds - serverNow())
	if go then
		Tasks.resume(tasks)
	else
		Tasks.deal(tasks, function()
			Safes.ready()
			curator("The safes are unlocked! They open when the lights flicker.", "caught")
		end)
	end
	calls(true)
	local line, kind = lightsLine(n, lost, kept)
	curator(line, kind)
	local warned = roundEnds - serverNow() < 35
	pause(roundEnds - serverNow(), function()
		if not warned and roundEnds - serverNow() <= 30 then
			warned = true
			curator("30 seconds left! Last till the end and the guests win.", nil)
		end
		return called ~= nil or pressed or serverNow() >= roundEnds
	end)
	calls(false)
end

---------------------------------------------------------------------------- lights out

-- LIGHTS OUT number `n`: how many were killed
local function lightsOut(n: number): number
	local ready = workspace:GetAttribute("NightSafes") == "ready"
	Tasks.pause()
	Stork.show(false)
	setStage("flicker", ST.flicker)
	workspace:SetAttribute("Flicker", true)
	-- the safes open with the warning: now it's a race
	if ready then
		Safes.open()
		curator("Lights! Get in a safe!", "wrong")
	elseif Config.safesFor(#State.living()) > 0 then
		curator("Tasks not done! The safes stay locked!", "wrong")
	end
	pause(ST.flicker)
	workspace:SetAttribute("Flicker", nil)
	if State.phase ~= "Night" then
		return 0
	end
	-- the lights go, THEN every knife comes out (the same on everyone). Never a moment before the
	-- dark (the user, 2026-12-07: "I hope it doesn't happen even a bit before the lights go off,
	-- because other people would see... it should be smooth"): the dark first, a beat for every
	-- screen to have it, then each skeleton reaches back for its knife
	setStage("blackout", ST.blackout)
	lightsReady(serverNow() + ST.blackout + Config.LightsCooldown)
	eachPlayer(function(pl, _, t)
		if n == 1 then
			Analytics.step(pl, "Round", "First lights out")
		end
		if t == 0 then
			Analytics.onboard(pl, "First lights out")
		end
	end)
	workspace:SetAttribute("Blackout", true)
	knivesOut = false
	task.delay(Config.KnifeDelay, function()
		if State.stage == "blackout" and State.phase == "Night" then
			-- (the murderer's knife, everyone else's revolver: Night/darkfight)
			for _, p in State.living() do
				if p.model then
					local killer = p.role == "Murderer"
					-- (its lamp was only for show: put down, both hands free)
					if killer then
						Hands.lamp(p.model, false)
					end
					Hands.draw(p.model, if killer then "Knife" else "Revolver", not killer)
				end
			end
			knivesOut = true
			task.spawn(Fight.bots) -- (and the weapons are live)
		end
	end)
	pause(ST.blackout, function()
		watchedNow(true)
		-- (one guest left: the murderer's won, once that last one's been seen)
		return killedNow > 0 and #State.living() <= 2 and os.clock() - killedAt >= ST.lastKill
	end)
	watchedNow(false)
	Fight.lightsOn()
	-- the knives go back on the belt while it is still dark, everyone's let out of the safes,
	-- then the lights come on
	knivesOut = false
	holdAll("None")
	-- (and the murderer's lamp in hand again, before there's light to see it missing by)
	for _, p in State.living() do
		if p.model then
			Hands.lamp(p.model, true)
		end
	end
	if ready then
		Safes.release()
	end
	task.wait(Config.KnifeDelay)
	workspace:SetAttribute("Blackout", nil)
	lightsReady(serverNow() + Config.LightsCooldown)
	Stork.show(true)
	-- (for the bots: who stood near the bones as the lights came on)
	local where = {}
	for _, p in State.living() do
		local r = State.root(p)
		if r then
			table.insert(where, { id = p.id, at = r.Position, safe = false })
		end
	end
	Suspicion.lightsOn(where)
	return killedNow
end

---------------------------------------------------------------------------- a meeting

-- who the caller has accused (nil: nobody), and by whom
local accusing: { by: Participant, who: Participant? }? = nil

local function accuse(p: Participant?, target: Participant?)
	local a = accusing
	if
		a == nil
		or p == nil
		or target == nil
		or p ~= a.by
		or a.who ~= nil
		or State.stage ~= "talk"
		or not target.alive
		or target == p
	then
		return
	end
	a.who = target
	log:info("accused", { by = p.id, who = target.id })
	Net.fireAllClients("NightEvent", "accused", {
		by = p.name,
		byColour = p.colour,
		who = target.model,
		name = target.name,
		colour = target.colour,
	})
end

-- THE MEETING: who called it (over a body, every camera on the bones), a blink and everyone's in a
-- ring in the first room, 15 s to talk (the caller may accuse someone), then the revolvers
local function meeting(c: Call, n: number)
	Tasks.pause()
	Safes.stow(true)
	Coins.clear()
	hold(true)
	eachPlayer(function(pl, p, t)
		if t == 0 then
			Analytics.onboard(pl, "First meeting", { if p.alive then "alive" else "ghost" })
		end
		Analytics.step(pl, "Round", "First meeting")
	end)
	local body = c.at
	local shown = if c.body then ST.body else ST.called
	if c.body then
		setStage("body", ST.body)
		curator(string.format("%s found a body!", string.upper(c.by.name)), "body")
		Net.fireAllClients("NightEvent", "body", {
			at = body,
			name = c.body.name,
			colour = c.body.colour,
			seconds = ST.body,
		})
	else
		setStage("called", ST.called)
		curator("Order! Order! Who did this?", "body")
		Net.fireAllClients("NightEvent", "called", { name = c.by.name, colour = c.by.colour })
	end
	-- the ring is worked out meanwhile (it takes up to about 0.4 s in a crowded room)
	local room = State.room
	local t0 = os.clock()
	local layout = ringLayout(room, #State.living())
	if layout == nil then
		log:warn("no ring fits: the vote is where they stand", { room = room })
	end
	pause(math.max(shown - (os.clock() - t0), 0))
	if State.phase ~= "Night" then
		return
	end
	setStage("ring", ST.ring)
	Net.fireAllClients("NightEvent", "blink", { seconds = ST.ring })
	pause(ST.ring * 0.45)
	if layout then
		ringPlace(layout)
	end
	Ghosts.bringAlong()
	-- (every body has been found out about: the floor's clear when the round goes on)
	if bodies then
		bodies:ClearAllChildren()
	end
	pause(ST.ring * 0.55)
	if State.phase ~= "Night" then
		return
	end
	-- TALK
	accusing = { by = c.by, who = nil }
	setStage("talk", ST.talk)
	Net.fireAllClients(
		"NightEvent",
		"talk",
		{ by = c.by.model, name = c.by.name, colour = c.by.colour }
	)
	curator(string.format("Talk it out! %s may accuse someone.", string.upper(c.by.name)), nil)
	-- (a bot that called it makes up its mind as a player would; another may speak up)
	task.delay(rng:NextNumber(3, 6), function()
		if State.phase ~= "Night" or State.stage ~= "talk" then
			return
		end
		local said = {}
		for _, p in State.living() do
			if p.bot then
				local pick, why = botVote(p, n, nil, nil)
				if pick and why then
					if p == c.by then
						accuse(p, pick)
					end
					table.insert(said, { who = p, pick = pick, why = why })
				end
			end
		end
		botSays(said)
	end)
	pause(ST.talk)
	if State.phase ~= "Night" then
		return
	end
	-- VOTE
	local accused = accusing and accusing.who
	accusing = nil
	holdAll("Revolver")
	for _, p in State.living() do
		if p.model then
			Hands.aim(p.model, nil)
		end
	end
	setStage("vote", ST.vote)
	eachPlayer(function(pl, p, t)
		if t == 0 then
			Analytics.onboard(pl, "First vote", { if p.alive then "alive" else "ghost" })
		end
		Analytics.step(pl, "Round", "First vote")
	end)
	curator("Revolvers out! Who did it?", "vote")
	table.clear(votes)
	table.clear(sure)
	local botsVoted = false
	votesHeld += 1
	log:info("vote", { n = votesHeld, stop = n })
	local voteEnds = os.clock() + ST.vote
	while os.clock() < voteEnds and State.phase == "Night" do
		-- the bots make up their minds a second into the vote
		if not botsVoted and voteEnds - os.clock() < ST.vote - 1 then
			botsVoted = true
			for _, p in State.living() do
				if p.bot then
					local pick = botVote(p, n, c.by, accused)
					votes[p.id] = if pick then pick.id else nil :: any
				end
			end
		end
		-- (all locked in: straight to the close-ups)
		if botsVoted and voteEnds - os.clock() > Config.CloseUps + 0.5 and allSure() then
			voteEnds = os.clock() + Config.CloseUps
			workspace:SetAttribute("NightStageEndsAt", serverNow() + Config.CloseUps)
		end
		-- NOBODY POINTS YET: revolvers held down at the side and bots keep still till the reveal
		-- (the user, 2026-12-10). Nor does any screen hear the count before then: the close-ups
		-- go round at random, so they give nothing away (controllers/Night/hands)
		task.wait(0.25)
	end
	if State.phase ~= "Night" then
		return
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
	log:info("votes", {
		n = votesHeld,
		murderer = guilty and guilty.id,
		right = guilty and tally[guilty.id] or 0,
		of = #State.living(),
		shot = if shot then shot.id else "nobody",
	})
	-- (for the credits: who pointed at the murderer)
	local k = State.murderer()
	for voter, who in votes do
		local v = State.get(voter)
		if k and who == k.id and v and v.alive then
			pointedRight[voter] = (pointedRight[voter] or 0) + 1
			-- (the board's MURDERERS CAUGHT: a vote that shot them)
			if shot == k then
				local gun: any = if v.player
					then v.player:GetAttribute("Revolver")
					elseif v.model then v.model:GetAttribute("BotRevolver")
					else nil
				table.insert(shotThem, {
					id = v.id,
					name = v.name,
					colour = v.colour,
					gun = gun,
					userId = if v.player then v.player.UserId else nil,
				})
				Records.add(v.player, "Caught", 1)
			end
		end
	end
	setStage("shot", if shot then ST.shot else 3)
	if shot == nil then
		curator("Too few of you pointed. Nobody is shot!", "quiet")
		pause(3)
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
			return
		end
		local right = shot.role == "Murderer"
		if not right and accused == shot then
			Suspicion.wrong(c.by.id) -- (whoever talked everyone into it)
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

-- (and whether it was a new player's turn: Night/odds)
local function drawMurderer(list: { Participant }): (Participant, boolean)
	for _, p in list do
		if p.player and p.player:GetAttribute("DevRole") == "Murderer" then
			return p, false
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
	local id, new = Odds.draw(ids)
	for _, p in pool do
		if p.id == id then
			return p, new
		end
	end
	return pool[rng:NextInteger(1, #pool)], false
end

function Night.run(players: { Player })
	State.reset()
	table.clear(picked)
	table.clear(pointedRight)
	table.clear(shotThem)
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
	local murderer, new = drawMurderer(list)
	murderer.role = "Murderer"
	-- the test panel's BE THE MURDERER / BE A GUEST is for ONE tour (left on, a tester was never
	-- the murderer while the lobby said 100%: 2026-12-06). RED MURDERER, EVERY TOUR stays on, for
	-- filming take after take (2026-12-23), until either of the other two is pressed.
	for _, p in list do
		if p.player and p.player:GetAttribute("DevColour") == nil then
			p.player:SetAttribute("DevRole", nil)
		end
	end
	local everyone = {}
	for _, p in list do
		table.insert(everyone, p.id)
	end
	-- (a turn or a boost they'd bought, Night/boost: used)
	if murderer.player and not new and murderer.player:GetAttribute("DevRole") ~= "Murderer" then
		Boost.spent(murderer.player)
	end
	Odds.drawn(everyone, murderer.id)
	State.murdererId = murderer.id
	for _, p in list do
		State.participants[p.id] = p
		table.insert(State.order, p.id)
		if p.model then
			Hands.give(p.model)
			Hands.lamp(p.model, true)
		end
	end
	Fight.begin({
		armed = armed,
		kill = kill,
		reach = reach,
		swung = function(p: Participant): boolean
			return os.clock() - (lastSwing[p.id] or 0) < Config.StabCooldown * 0.6
		end,
	})
	local b = Instance.new("Folder")
	b.Name = "NightBodies"
	b.Parent = workspace
	bodies = b
	for _, p in list do
		if p.bot then
			Bots.run(p.bot, p, {
				stab = stab,
				report = report,
				bodies = bodiesNow,
				lights = lights,
				throw = Fight.throw,
				clear = function(a: Vector3, b: Vector3): boolean
					local to = b - a
					return to.Magnitude < 1 or reach(a, to.Unit, to.Magnitude) >= to.Magnitude - 0.1
				end,
			})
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
	votesHeld = 0
	soon, cut = nil, 0
	Suspicion.reset()
	table.clear(rang)
	called, accusing = nil, nil
	meetingsLeft = Config.Meetings.total
	workspace:SetAttribute("NightMeetings", meetingsLeft)
	State.room = Maps.current().first
	Tasks.build()
	for _, pl in Players:GetPlayers() do
		pl:SetAttribute("MeetingUsed", nil)
	end
	State.phase = "Night"
	publish()
	log:info("tour started", { players = #list, murderer = State.murdererId })
	task.spawn(keepIn)
	-- lights on, lights out, until someone wins; a meeting starts the lights-on again
	opening(State.room)
	roundEnds = serverNow() + Config.RoundSeconds
	if soon then
		Night.abandoned() -- (they'd all left before it began)
	end
	lightsReady(serverNow() + Config.LightsCooldown)
	local n = 1
	local lost = 0 -- how many were murdered in the last dark
	while State.phase == "Night" and serverNow() < roundEnds do
		lightsOn(n, lost)
		lost = 0
		if State.phase ~= "Night" then
			break
		end
		if called then
			-- (the clock stands still for a meeting, and the murderer waits again after it)
			local t0 = serverNow()
			meeting(called, n)
			roundEnds += serverNow() - t0
			lightsReady(serverNow() + Config.LightsCooldown)
		elseif pressed then
			lost = lightsOut(n)
			if State.phase ~= "Night" or checkWin() then
				break
			end
			n += 1
		end
	end
	if State.phase == "Night" then
		-- TIME'S UP: the Curator says it first, then the result (the user, 2026-12-06: "the curator
		-- should speak, and then maybe it shows up quickly")
		Tasks.shut()
		curator("Time's up, and you're still standing! Guests, you win!", "caught")
		pause(Config.TimeUpPause)
		finish("Innocents", "The time ran out.")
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
			Own.set(p.player, "Watched", nil)
			Own.set(p.player, "Bullets", nil)
		end
	end
	hold(false)
	workspace:SetAttribute("Blackout", nil)
	workspace:SetAttribute("Flicker", nil)
	workspace:SetAttribute("NightStop", nil)
	workspace:SetAttribute("NightStageEndsAt", nil)
	workspace:SetAttribute("NightLightsAt", nil)
	workspace:SetAttribute("NightMeetings", nil)
	-- (the banner, the credits and the result card: controllers/Night/finale)
	-- (with only bots left in it there's nobody to show it to)
	local seen = false
	for _, p in State.participants do
		if p.player and p.player.Parent and not p.gone then
			seen = true
		end
	end
	task.wait(if seen then Config.EndHold else 1)
	-- (back from their first tour, for the analytics)
	for _, p in list do
		if p.player and not p.spectator and p.player.Parent and not p.gone then
			Analytics.backInLobby(p.player)
		end
	end
	-- the ghosts go back to the lobby with everyone (a fresh body there, armed by services/Bodies);
	-- the survivors keep theirs, weapons back on the belt (worn in the lobby too: the user,
	-- 2026-12-06, "that's what people are flexing")
	for _, p in list do
		if p.gone then
			-- (back in the lobby already)
			continue
		elseif p.player and not p.alive and p.player.Parent then
			p.player:LoadCharacter()
		elseif p.model and p.player then
			Hands.hold(p.model, "None")
			Hands.lamp(p.model, false)
		elseif p.model then
			Hands.drop(p.model)
		end
		if p.bot then
			Bodies.free(p.id)
		end
	end
	-- the ones who watched as ghosts go back too
	for _, p in State.participants do
		if p.spectator and not p.gone and p.player and p.player.Parent then
			p.player:LoadCharacter()
		end
	end
	Ghosts.clear()
	Tasks.clear()
	Safes.clear()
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
	local was = State.ofPlayer(player)
	if State.phase ~= "Night" or (was ~= nil and not was.gone) then
		return false
	end
	local c = player.Character
	if c == nil or c.Parent == nil then
		return false
	end
	-- (a ghost who went back to the lobby floats in again as the one they were: their pay's kept)
	local p: Participant = was
		or {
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
	p.model = c
	p.gone = nil
	-- (someone's in it again: the clock's put back)
	if soon then
		roundEnds += cut
		soon, cut = nil, 0
	end
	if was == nil then
		Analytics.watched(player)
		State.participants[p.id] = p
		table.insert(State.order, p.id)
	end
	local mid = centroid(State.living())
	if mid then
		place(p, CFrame.new(mid + Vector3.new(0, Config.Ghost.hover + 4, 0)))
	end
	player:SetAttribute("InRound", true)
	State.tell(p, "NightRole", { role = "Innocent", colour = "", spectator = true })
	Ghosts.make(p)
	State.tell(p, "NightEvent", "curator", {
		text = if was
			then "Back to haunt us? Guess who dies next!"
			else "Ah, a late guest! Float along as a ghost and guess who dies next. You're in the next round.",
	})
	log:info("spectating", { player = player.Name })
	return true
end

-- NOBODY'S LEFT TO PLAY IT: every player on the tour is back in the lobby or gone, so its clock
-- runs out in 10 to 20 seconds (else they'd wait out the bots' tour). It ends the way any round
-- does, by the time, a kill or a vote, never cut off (the user, 2026-12-26: "make it natural... we
-- shouldn't just have bots like ending and leaving").
-- (services/Rounds asks too, for a round no player was ever in)
function Night.abandoned()
	if State.phase ~= "Night" then
		return
	end
	for _, p in State.participants do
		if p.player and p.player.Parent and not p.gone then
			return
		end
	end
	if soon == nil then
		local at = serverNow() + rng:NextNumber(10, 20)
		soon = at
		log:info("only bots left", { seconds = math.floor(at - serverNow()) })
	end
	if soon and roundEnds > soon then
		cut += roundEnds - soon
		roundEnds = soon
	end
end

-- BACK TO THE LOBBY, a ghost's own button (the user, 2026-12-24: "there should be a button to go back
-- to the lobby so that I'm not just stuck watching... I want to like maybe shop"). What they're
-- owed is paid at the end like everyone's; WATCH brings them back.
local function leave(player: Player)
	local p = State.ofPlayer(player)
	if p == nil or p.alive or p.gone or State.phase ~= "Night" then
		return
	end
	p.gone = true
	p.model = nil
	Ghosts.left(p)
	Own.set(player, "Watched", nil)
	State.tell(p, "NightRole", { gone = true })
	Analytics.backInLobby(player)
	log:info("back to the lobby", { player = player.Name })
	-- (a fresh body, which spawns in the lobby and is out of the round: services/Rounds)
	player:LoadCharacter()
	Night.abandoned()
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
	elseif action == "lightsNow" then
		-- (whoever the murderer is)
		pressed = State.stage == "roam"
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
		player:SetAttribute("DevColour", nil)
		player:SetAttribute("DevRole", if action == "beMurderer" then "Murderer" else "Innocent")
	elseif action == "redMurderer" then
		player:SetAttribute("DevColour", "Red")
		player:SetAttribute("DevRole", "Murderer")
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
	Net.listen("NightThrow", function(player: Player, at: any)
		local p = State.ofPlayer(player)
		if p then
			Fight.throw(p, at)
		end
	end)
	Net.listen("NightShoot", function(player: Player, at: any)
		local p = State.ofPlayer(player)
		if p then
			Fight.shoot(p, at)
		end
	end)
	Net.listen("NightAim", onAim)
	Net.listen("NightMeeting", function(player: Player)
		ring(State.ofPlayer(player))
	end)
	Net.listen("NightLights", function(player: Player)
		lights(State.ofPlayer(player))
	end)
	Net.listen("NightLeave", leave)
	Players.PlayerRemoving:Connect(function()
		task.defer(Night.abandoned)
	end)
	Net.listen("NightAccuse", function(player: Player, target: any)
		accuse(
			State.ofPlayer(player),
			if typeof(target) == "Instance" then State.ofModel(target) else nil
		)
	end)
	Tasks.init()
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
