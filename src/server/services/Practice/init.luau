--!strict
-- Practice  (server service)  Skullduggery
--
-- THE TUTORIAL'S PLACE (the user, 2026-12-24: "for very new players... They're not put into a game
-- immediately. There should be a pop-up like... do you want to play a tutorial? Yes or no"). What
-- happens in it is all on the player's own screen (controllers/Practice); this gives them somewhere
-- to play it: a private copy of the museum's Foyer, far from the real one, with its real clock to
-- mend and a real safe, streamed to them alone. "Practising" on the player is the middle of its
-- floor; while it's set, services/Rounds puts them in no tour. Done, skipped, or eight minutes
-- gone: back to the lobby, and the room is destroyed.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LobbyLayout = require(ReplicatedStorage.Shared.config.LobbyLayout)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Maps = require(ReplicatedStorage.Shared.config.Maps)
local Layout = require(ReplicatedStorage.Shared.config.MuseumLayout)
local Net = require(ReplicatedStorage.Shared.net)
local TourPlaces = require(ReplicatedStorage.Shared.config.TourPlaces)

local Analytics = require(script.Parent.Analytics) :: any
local AntiCheat = require(script.Parent.AntiCheat)
local Data = require(script.Parent.Data) :: any
local Hands = require(script.Parent.Night.hands)
local Parts = require(script.Parent.Night.parts)
local Props = require(script.Parent.Night.taskProps)
local Safes = require(script.Parent.Night.safes)

local log = Logger.new("Practice")

local Practice = {}

local FIRST = Vector3.new(-1500, 0, 0) -- the first copy, from the real Foyer
local APART = Vector3.new(-400, 0, 0) -- and each next one
local MOST = 480 -- seconds
local STEPS = {
	["Lights put out"] = true,
	["First kill"] = true,
	["At the task"] = true,
	["Dark, run to the safe"] = true,
	["Murderer picked"] = true,
	["Murderer part done"] = true,
	["Task done"] = true,
	["In the safe"] = true,
	["Body reported"] = true,
}
-- where you start, from the middle of the floor (controllers/Practice stands you there too)
local START = Vector3.new(8, 0, -8)

type Room = {
	slot: number,
	model: Model,
	since: number,
	steps: { [string]: boolean },
	last: string, -- the last step they finished (for the analytics)
}
local rooms: { [Player]: Room } = {}
local starting: { [Player]: boolean } = {}
local lastStab: { [Player]: number } = {}

local function museum(): Maps.Map?
	for _, m in Maps.open() do
		if m.name == "Museum" then
			return m
		end
	end
	return nil
end

-- the Foyer's box: the middle of its floor, and its size (studs)
local function foyer(): (Vector3, Vector2)
	for _, r in Layout.Rooms do
		if r.name == "Foyer" then
			local b, S, o = r.box, Layout.Scale, Layout.Origin
			return Vector3.new(o.X + (b[1] + b[3] / 2) * S, o.Y, o.Z + (b[2] + b[4] / 2) * S),
				Vector2.new(b[3] * S, b[4] * S)
		end
	end
	error("no Foyer")
end

-- a pair of shut doors in an opening `wide` across, `cf` on the floor facing into the room
local function doors(parent: Instance, cf: CFrame, wide: number)
	local kit = Parts.kit(cf)
	local wood = Enum.Material.Wood
	kit.box(parent, "Doors", { wide, 24, 0.8 }, Vector3.new(0, 12, 0), "#3B2417", wood).CanCollide =
		true
	for _, s in { 1, -1 } do
		for _, y in { 6.2, 16.8 } do
			kit.box(
				parent,
				"Panel",
				{ wide / 2 - 2, 8.6, 0.2 },
				Vector3.new(s * wide / 4, y, 0.42),
				"#54341F",
				wood
			)
		end
		kit.ball(
			parent,
			"Knob",
			0.6,
			Vector3.new(s * 0.75, 10.4, 0.8),
			"#C9983A",
			Enum.Material.Metal
		)
	end
	kit.box(parent, "Split", { 0.12, 24, 0.1 }, Vector3.new(0, 12, 0.42), "#1C100A", wood)
end

-- the room, made once from the museum's own (its walls, floor and ceiling, and the Foyer's model),
-- its doorways shut and a curtain where the mirror is (a mirror shows the real Foyer)
local template: Model? = nil
local function room(): Model?
	if template then
		return template
	end
	local map = museum()
	local real = map and workspace:FindFirstChild(map.model)
	local inside = real and real:FindFirstChild("Foyer")
	if real == nil or inside == nil then
		return nil
	end
	local mid, size = foyer()
	local m = Instance.new("Model")
	m.Name = "Room"
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { real }
	params.MaxParts = 500
	for _, p in
		workspace:GetPartBoundsInBox(
			CFrame.new(mid + Vector3.new(0, 14, 0)),
			Vector3.new(size.X + 4, 34, size.Y + 4),
			params
		)
	do
		if
			p.Parent == real
			and (string.match(p.Name, "^Wall") or string.match(p.Name, "^%a+_Foyer$"))
		then
			p:Clone().Parent = m
		end
	end
	inside:Clone().Parent = m
	-- (the doorways: Baths west, Viking east, the Long Gallery north)
	local x = size.X / 2
	doors(m, CFrame.new(mid + Vector3.new(-x, 0, -4)) * CFrame.Angles(0, math.rad(90), 0), 12.4)
	doors(m, CFrame.new(mid + Vector3.new(x, 0, -1)) * CFrame.Angles(0, math.rad(-90), 0), 12.4)
	doors(m, CFrame.new(mid + Vector3.new(24, 0, -size.Y / 2)), 20.4)
	local kit = Parts.kit(CFrame.new(mid + Vector3.new(-40, 0, size.Y / 2)))
	for k = 0, 9 do
		kit.rod(
			m,
			"Curtain",
			15.6,
			2.1,
			Vector3.new(-7.6 + k * 1.69, 7.8, if k % 2 == 0 then 0 else -0.35),
			if k % 2 == 0 then "#7A2430" else "#681C28",
			Enum.Material.Fabric
		)
	end
	kit.solid(m, { 17, 16, 1 }, Vector3.new(0, 8, 0))
	m.WorldPivot = CFrame.new(mid)
	template = m
	return m
end

local function freeSlot(): number
	local slot = 0
	local taken = {}
	for _, r in rooms do
		taken[r.slot] = true
	end
	while taken[slot] do
		slot += 1
	end
	return slot
end

local function move(player: Player, to: CFrame)
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if c == nil or root == nil or h == nil then
		return
	end
	AntiCheat.allow(player, 10)
	pcall(player.RequestStreamAroundAsync, player, to.Position, 8)
	if c.Parent == nil or root.Parent == nil then
		return
	end
	root.AssemblyLinearVelocity = Vector3.zero
	c:PivotTo(
		(to + Vector3.new(0, h.HipHeight + root.Size.Y / 2 + 0.2, 0))
			* root.CFrame:ToObjectSpace(c:GetPivot())
	)
	AntiCheat.moved(player, root.Position)
end

local function lobbySpot(): CFrame
	local s = LobbyLayout.Spawn
	local at = LobbyLayout.Centre + Vector3.new(s[1], 0.1, -s[2])
	return CFrame.lookAt(at, at + Vector3.new(0, 0, -1))
end

local function leave(player: Player, back: boolean)
	local r = rooms[player]
	if r == nil then
		return
	end
	rooms[player] = nil
	if player.Character then
		Hands.hold(player.Character, "None")
		Hands.lamp(player.Character, false)
	end
	if back then
		move(player, lobbySpot())
	end
	r.model:Destroy()
	player:SetAttribute("Practising", nil)
	log:info("left", { player = player.Name })
end

local function start(player: Player)
	local c = player.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local map = museum()
	local from = room()
	if
		rooms[player]
		or starting[player]
		or player:GetAttribute("InRound") == true
		or h == nil
		or h.Health <= 0
		or map == nil
		or from == nil
	then
		return
	end
	starting[player] = true
	-- (no tour takes them from here on: it did in the seconds the room streams in, and they'd be in
	-- a round with "Practising" on, which services/AntiCheat leaves alone; 2026-12-25)
	player:SetAttribute("PracticeSoon", true)
	local slot = freeSlot()
	local shift = FIRST + APART * slot
	local mid = foyer() + shift
	local m = Instance.new("Model")
	m.Name = "Practice_" .. player.UserId
	m.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
	local copy = from:Clone()
	copy:PivotTo(CFrame.new(mid))
	copy.Parent = m
	-- (the real tour's places for the clock and a safe: config/TourPlaces)
	local clock = Parts.ground(map, TourPlaces.Museum.tasks[8].at) + shift
	for _, t in TourPlaces.Museum.tasks do
		if t.id == "clock" then
			clock = Parts.ground(map, t.at) + shift
		end
	end
	local station = Props.station("clock", clock, m)
	if station then
		station.Name = "Clock"
		station:SetAttribute("Task", "clock")
	end
	local safeAt = Parts.ground(map, { 236, 440, 1 }) + shift
	local safe = Safes.build(safeAt, m)
	safe:SetAttribute("Base", safeAt)
	rooms[player] = { slot = slot, model = m, since = os.clock(), steps = {}, last = "Started" }
	m.Parent = workspace
	m:AddPersistentPlayer(player)
	local at = mid + START
	move(player, CFrame.lookAt(at, at + Vector3.new(-1, 0, 0)))
	starting[player] = nil
	if rooms[player] and rooms[player].model == m then
		Hands.lamp(c, true)
		player:SetAttribute("Practising", mid)
		Analytics.tutorial(player, "Started")
		log:info("started", { player = player.Name, slot = slot })
	elseif player.Parent then
		-- (skipped while it was still on its way)
		move(player, lobbySpot())
	end
end

-- asked once ever, whatever they said
local function taught(player: Player)
	local d = Data.get(player)
	if d then
		d.Taught = d.Taught or {}
		d.Taught.tutorial = true
		player:SetAttribute("Taught_tutorial", true)
	end
end

function Practice.start()
	Net.listen("Practice", function(player: Player, what: any, step: any)
		if not Net.isString(what, 8) then
			return
		end
		local r = rooms[player]
		if what == "asked" then
			if player:GetAttribute("Taught_tutorial") ~= true then
				Analytics.step(player, "Tutorial", "Asked")
			end
			return
		elseif what == "start" then
			if player:GetAttribute("Taught_tutorial") ~= true then
				Analytics.answered(player, "yes")
			end
			taught(player)
			if starting[player] or rooms[player] then
				return
			end
			local ok, why = pcall(start, player)
			starting[player] = nil
			player:SetAttribute("PracticeSoon", nil)
			if not ok then
				log:warn("start failed", { why = tostring(why) })
			end
			return
		elseif what == "skip" or what == "done" then
			if player:GetAttribute("Taught_tutorial") ~= true then
				-- (NO, or a round took them with the question still up)
				Analytics.answered(
					player,
					if player:GetAttribute("InRound") == true then "no answer" else "no"
				)
			end
			taught(player)
			if r then
				if what == "done" then
					Analytics.tutorial(player, "Finished")
				else
					Analytics.event(
						player,
						"TutorialSkipped",
						math.floor(os.clock() - r.since),
						{ "after " .. r.last }
					)
				end
				leave(player, true)
			end
			return
		end
		local c = player.Character
		if r == nil or c == nil then
			return
		end
		if what == "knife" then
			Hands.hold(c, "Knife")
			Hands.lamp(c, false)
		elseif what == "belt" then
			Hands.hold(c, "None")
			Hands.lamp(c, true)
		elseif what == "stab" then
			if os.clock() - (lastStab[player] or 0) > 0.3 then
				lastStab[player] = os.clock()
				Hands.stab(c)
			end
		elseif what == "gun" then
			Hands.draw(c, "Revolver", true)
		elseif what == "throw" or what == "shoot" then
			if not r.steps[what] then
				r.steps[what] = true
				Analytics.event(player, "TutorialFight", math.floor(os.clock() - r.since), { what })
			end
			if os.clock() - (lastStab[player] or 0) > 0.3 then
				lastStab[player] = os.clock()
				local root = c:FindFirstChild("HumanoidRootPart") :: BasePart?
				if what == "throw" then
					Hands.throw(c)
				elseif
					root
					and typeof(step) == "Vector3"
					and (step - root.Position).Magnitude > 1
				then
					Hands.shoot(c, (step - root.Position).Unit)
				end
			end
		elseif what == "step" and Net.isString(step, 24) and STEPS[step] and not r.steps[step] then
			r.steps[step] = true
			r.last = step
			Analytics.tutorial(player, step)
		end
	end)
	local function watch(player: Player)
		-- (a new body spawns in the lobby: out of it)
		player.CharacterAdded:Connect(function()
			leave(player, false)
		end)
	end
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(p)
		local r = rooms[p]
		rooms[p], starting[p], lastStab[p] = nil, nil, nil
		if r then
			r.model:Destroy()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(5)
			for p, r in table.clone(rooms) do
				if os.clock() - r.since > MOST then
					task.spawn(leave, p, true)
				end
			end
		end
	end)
end

return Practice
