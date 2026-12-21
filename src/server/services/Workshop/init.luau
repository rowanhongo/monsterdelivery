--!strict
-- Workshop  (server service)  GREYBOX (D74)
--
-- OWNS: Where babies come from. Two ways in, one loop (build, then deliver):
--   * SOLO, always on: every player has a family's request waiting at their pod's Baby
--     Workshop bench. "Build a monster baby" opens the builder (WorkshopOpen); the built look comes
--     back (WorkshopBuild), is scored 1..3 stars (never a fail), and the baby goes straight
--     into the player's arms to deliver as usual. A new request follows. No timer.
--   * SERVER REQUEST, every Workshop.Event.Every seconds on the server clock (optional):
--     Join (opt in) -> Build (timed, everyone the same request) -> Vote (hearts, never your
--     own; the monster parents' match stars count NpcWeight) -> Race (everyone delivers their
--     OWN baby to the same house; racers don't collide; finishing in time earns a sticker,
--     the winner's baby wears a crown) -> Results (the winner is "Star Builder").
--     With fewer than MinLive players the parents judge alone, so it works with 1 player.
--   Not yet: ghost racers for quiet servers, saving stickers/titles, the collection book.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BabyLook = require(ReplicatedStorage.Shared.util.BabyLook)
local Config = require(ReplicatedStorage.Shared.config.Workshop)
local Greybox = require(ReplicatedStorage.Shared.util.Greybox)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)
local TownIsland = require(ReplicatedStorage.Shared.content.islands.town) :: any
local TownSpecies = require(ReplicatedStorage.Shared.content.species.town) :: any

local Carry = require(script.Parent.Carry) :: any
local Session = require(script.Parent.Session) :: any
local Station = require(script.Parent.Station) :: any

local log = Logger.new("Workshop")
local E = Config.Event
local RACE_HOUSES = 3 -- the greybox Route Board lists the first three houses
local RACE_BONUS = 1.5 -- Tips x this for finishing the race in time
local GROUP = "Racers"
local DROP_SECONDS = 9 -- (was 5: you were still in the room when they landed, 2026-11-21) from DONE to the storks setting the baby down (D75)

local Workshop = {}

local rng = Random.new()
local requests: { [Player]: any } = {}
-- built babies the storks are bringing or have set down at the pod, waiting to be picked up
local pending: { [Player]: { Req: any, Look: any, Stars: number, At: Vector3, Model: Model? } } = {}
local dropFolder: Folder
local nextId = 0
local previewAt: { [Player]: number } = {}

-- the event
local phase = "Idle"
local current: any = nil -- this round's request
local joined: { [Player]: boolean } = {}
local entries: { [Player]: any } = {} -- look
local votes: { [Player]: Player } = {}
local raceHouse = 1
local raceEnds = 0

local function notice(player: Player, text: string)
	Net.fireClient("Notice", player, text)
end

local function speciesFor(rarity: string): any
	local pool = {}
	for _, sp in TownSpecies do
		if sp.Rarity == rarity and not sp.Tutorial then
			table.insert(pool, sp)
		end
	end
	if #pool == 0 then
		return TownSpecies[1]
	end
	return pool[rng:NextInteger(1, #pool)]
end

local function requestOf(player: Player): any
	local r = requests[player]
	if r == nil then
		r = Config.request(rng, (player:GetAttribute("Level") or 1) :: number)
		requests[player] = r
	end
	return r
end

-- the baby goes into the player's arms
local function give(player: Player, req: any, look: any, stars: number, crown: boolean?): any
	local s = Session.get(player)
	local species = speciesFor((Config.KindRarity :: any)[req.Kind] or "Common")
	nextId += 1
	local baby = {
		Id = nextId,
		SpeciesId = species.Id,
		Name = "the " .. req.Family .. "' baby",
		Rarity = species.Rarity,
		-- an order from the board pays what its card said at three stars (Orders: req.Gems)
		Tips = if type(req.Gems) == "number"
			then math.floor(req.Gems * Config.StarPay[stars] / Config.StarPay[3])
			else math.floor(species.Tips * Config.StarPay[stars]),
		Color = (Config.Colours :: any)[look.Colour],
		Look = look,
		Xp = req.Xp, -- an order from the board: XP and stars when it's delivered (Orders)
		Stars = stars,
	}
	s.Carrying = baby
	Carry.holdLook(player, look, crown)
	return baby
end

-- where the storks set the baby down: the delivery nest (else the floor by the bench)
local function dropSpot(player: Player): Vector3?
	local pod = Station.pod(player)
	if pod == nil then
		return nil
	end
	if pod.Pad then -- the delivery nest: on its blanket
		local pad = pod.Pad
		return pad.Position + Vector3.new(0, pad.Size.Y / 2, 0)
	end
	local bench = pod.Bench.Position
	local mid = pod.Frame.Position
	local p = bench:Lerp(Vector3.new(mid.X, bench.Y, mid.Z), 0.45)
	return Vector3.new(p.X, mid.Y, p.Z)
end

local function soloBuild(player: Player, look: any)
	local s = Session.get(player)
	if s == nil then
		return
	end
	if s.Carrying or pending[player] then
		return notice(player, "Deliver the baby you've got first!")
	end
	if not player:GetAttribute("HasOrder") then
		return notice(player, "Pick an order at your ORDERS chute first!")
	end
	local at = dropSpot(player)
	if at == nil then
		return
	end
	local req = requestOf(player)
	local stars = Config.score(req, look)
	-- now and then the baby comes out sparkling: bonus gems, and it glitters all the way home
	local sparkle = rng:NextNumber() < Config.SparkleChance
	if sparkle then
		look.Sparkle = true
		Session.addTips(player, Config.SparkleGems)
	end
	requests[player] = nil
	player:SetAttribute("HasOrder", nil)
	local species = speciesFor((Config.KindRarity :: any)[req.Kind] or "Common")
	Net.fireClient("WorkshopResult", player, {
		Stars = stars,
		Reward = reward,
		Sparkle = sparkle,
		-- an order from the board pays what its card said at three stars (Orders: req.Gems)
		Tips = if type(req.Gems) == "number"
			then math.floor(req.Gems * Config.StarPay[stars] / Config.StarPay[3])
			else math.floor(species.Tips * Config.StarPay[stars]),
	})
	-- the stars pop up first; then two storks fly the baby in and set it down
	local entry = { Req = req, Look = look, Stars = stars, At = at, Model = nil :: Model? }
	pending[player] = entry
	-- the nest is taken from now until the baby is picked up: no napping on it (server Nap)
	local pod = Station.pod(player)
	if pod and pod.Pad then
		pod.Pad:SetAttribute("Baby", true)
	end
	local lands = workspace:GetServerTimeNow() + DROP_SECONDS
	Net.fireAllClients("StorkDrop", { UserId = player.UserId, Look = look, At = at, Lands = lands })
	task.delay(DROP_SECONDS, function()
		if pending[player] ~= entry then
			return
		end
		local m = BabyLook.build(look)
		m.Name = tostring(player.UserId)
		m:PivotTo(CFrame.new(at + Vector3.new(0, 1.6, 0)) * CFrame.Angles(0, math.pi, 0))
		m.Parent = dropFolder
		entry.Model = m
		Net.fireClient("BabyLanded", player, at)
	end)
	local Babydex = require(script.Parent.Babydex) :: any
	Babydex.record(player, look)
	log:info("built", { player = player.UserId, kind = req.Kind, stars = stars })
end

local function pickUp(player: Player)
	local entry = pending[player]
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if entry == nil or entry.Model == nil or root == nil then
		return
	end
	-- (no range check: the HUD's DELIVER button picks it up from anywhere, D79)
	pending[player] = nil
	entry.Model:Destroy()
	local pod = Station.pod(player)
	if pod and pod.Pad then
		pod.Pad:SetAttribute("Baby", nil)
	end
	give(player, entry.Req, entry.Look, entry.Stars)
	Net.fireClient("BabyLanded", player, nil)
end

-- Opens the builder if this player can build here now, or says why not.
local function tryOpen(player: Player, pod: any)
	local mine = Station.pod(player)
	local why: string? = nil
	if mine == nil or mine.Index ~= pod.Index then
		why = "This is someone else's workshop"
	elseif (Session.get(player) or {} :: any).Carrying then
		why = "Deliver the baby you're holding first!"
	elseif pending[player] then
		why = "Your baby is waiting for you, take it to deliver!"
	elseif not player:GetAttribute("HasOrder") then
		why = "Pick an order at your ORDERS chute first!"
	end
	if why then
		notice(player, why)
		return
	end
	Net.fireClient("WorkshopOpen", player, requestOf(player))
end

-- Your bench opens with E only (2026-11-22: opening it as you walked up was annoying).
local function wireBenches()
	while #Station.all() == 0 do
		task.wait(0.5)
	end
	for _, pod in Station.all() do
		local pr = Greybox.prompt(pod.Bench, "Build your monster order", "")
		-- floats just above the worktop, over the craft bits
		pr.UIOffset = Vector2.new(0, -25)
		pr.HoldDuration = 0
		pr.Triggered:Connect(function(player)
			tryOpen(player, pod)
		end)
	end
end

-- A taken order becomes this player's bench request (Orders).
function Workshop.setRequest(player: Player, req: any)
	requests[player] = req
end

-- Server Request ------------------------------------------------------------------------

local function broadcast(payload: any)
	Net.fireAllClients("ServerRequest", phase, payload)
end

local function setRacing(player: Player, on: boolean)
	local char = player.Character
	if char == nil then
		return
	end
	for _, p in char:GetDescendants() do
		if p:IsA("BasePart") then
			p.CollisionGroup = if on then GROUP else "Default"
		end
	end
end

local function waitUntil(t: number)
	while workspace:GetServerTimeNow() < t do
		task.wait(0.25)
	end
end

local function runEvent()
	local now = workspace:GetServerTimeNow()
	current = Config.request(rng)
	joined, entries, votes = {}, {}, {}

	phase = "Join"
	broadcast({ Request = current, Ends = now + E.Join })
	waitUntil(now + E.Join)
	if next(joined) == nil then
		phase = "Idle"
		broadcast({ Message = "Nobody joined the Server Delivery" })
		return
	end

	phase = "Build"
	local ends = workspace:GetServerTimeNow() + E.Build
	broadcast({ Request = current, Ends = ends })
	for p in joined do
		Net.fireClient("WorkshopOpen", p, current, { Event = true, Ends = ends })
	end
	waitUntil(ends)

	local list = {}
	for p, look in entries do
		if p.Parent then
			table.insert(list, { Id = p.UserId, Name = p.DisplayName, Look = look })
		end
	end
	if #list == 0 then
		phase = "Idle"
		broadcast({ Message = "No babies were built this time" })
		return
	end
	-- Studio practice round (D75): three pretend builders, so a solo test sees a full vote.
	-- They only appear on the vote cards; they never win, race or take hearts.
	if RunService:IsStudio() then
		for i, name in { "Practice Pip", "Practice Mo", "Practice Bea" } do
			table.insert(list, { Id = -i, Name = name, Look = Config.random(rng) })
		end
	end

	phase = "Vote"
	ends = workspace:GetServerTimeNow() + E.Vote
	broadcast({ Entries = list, Ends = ends, Request = current })
	waitUntil(ends)

	-- score: parents' stars (0..1) and hearts (0..1, share of the most hearts)
	local hearts: { [number]: number } = {}
	local most = 0
	for _, target in votes do
		hearts[target.UserId] = (hearts[target.UserId] or 0) + 1
		most = math.max(most, hearts[target.UserId])
	end
	local live = #Players:GetPlayers() >= E.MinLive and most > 0
	local w = if live then E.NpcWeight else 1
	local best, bestScore = nil, -1
	for p, look in entries do
		if p.Parent == nil then
			continue
		end
		local stars = Config.score(current, look)
		local score = w * stars / 3
			+ (if live then (1 - w) * (hearts[p.UserId] or 0) / most else 0)
			+ rng:NextNumber() * 1e-3 -- ties
		if score > bestScore then
			best, bestScore = p, score
		end
	end

	-- race: everyone carries their own baby to the same house
	phase = "Race"
	raceHouse = rng:NextInteger(1, RACE_HOUSES)
	raceEnds = workspace:GetServerTimeNow() + E.Race
	local house = (TownIsland.Houses[raceHouse] or {}).Name or ("House " .. raceHouse)
	for p, look in entries do
		local s = Session.get(p)
		if p.Parent == nil or s == nil then
			continue
		end
		if s.Carrying then
			notice(p, "Your hands were full, so your event baby waits for next time")
			continue
		end
		local stars = Config.score(current, look)
		local baby = give(p, current, look, stars, p == best)
		s.House = raceHouse
		setRacing(p, true)
		baby.OnDelivered = function(who: Player)
			setRacing(who, false)
			if workspace:GetServerTimeNow() <= raceEnds then
				local bonus = math.floor(baby.Tips * (RACE_BONUS - 1))
				Session.addTips(who, bonus)
				who:SetAttribute("Stickers", (who:GetAttribute("Stickers") or 0) + 1)
				notice(who, "Delivered in time! Sticker + " .. bonus .. " bonus Tips")
			end
		end
	end
	broadcast({
		House = house,
		Ends = raceEnds,
		Winner = best and best.DisplayName,
		WinnerLook = best and entries[best],
	})
	waitUntil(raceEnds)
	for p in entries do
		if p.Parent then
			setRacing(p, false)
		end
	end

	phase = "Results"
	if best and best.Parent then
		best:SetAttribute("Title", "Star Builder")
	end
	broadcast({ Winner = best and best.DisplayName, WinnerLook = best and entries[best] })
	task.wait(E.Results)
	phase = "Idle"
	broadcast({})
	log:info("server request done", { entries = #list, winner = best and best.UserId })
end

function Workshop.init()
	dropFolder = Instance.new("Folder")
	dropFolder.Name = "DroppedBabies"
	dropFolder.Parent = workspace
	Net.listen("WorkshopPickup", pickUp)
	Players.PlayerRemoving:Connect(function(player)
		local entry = pending[player]
		if entry and entry.Model then
			entry.Model:Destroy()
		end
		pending[player] = nil
		local pod = Station.pod(player)
		if pod and pod.Pad then
			pod.Pad:SetAttribute("Baby", nil)
		end
	end)
	PhysicsService:RegisterCollisionGroup(GROUP)
	PhysicsService:CollisionGroupSetCollidable(GROUP, GROUP, false)

	Net.listen("WorkshopBuild", function(player, look)
		-- every part is free to use (levels only mark parts NEW), so no level check
		if not Config.valid(look) then
			return
		end
		local clean = {
			Body = look.Body,
			Face = look.Face,
			Nose = look.Nose,
			Colour = look.Colour,
			Extra = look.Extra,
			Pattern = look.Pattern,
			Outfit = look.Outfit,
		}
		if phase == "Build" and joined[player] then
			entries[player] = clean
			Net.fireClient("WorkshopResult", player, { Stars = Config.score(current, clean), Event = true })
			return
		end
		soloBuild(player, clean)
	end)
	-- the build bubble over your workshop (BuildBubble draws it): the look you're making, or
	-- nil when you leave the bench. Stored as JSON on your pod's Bench part.
	Net.listen("WorkshopPreview", function(player, look)
		local pod = Station.pod(player)
		if pod == nil then
			return
		end
		if look ~= nil and not Config.validPart(look, math.huge) then
			return
		end
		local now = os.clock()
		if look ~= nil and now - (previewAt[player] or 0) < 0.15 then
			return -- tapping fast: a few updates a second is plenty
		end
		previewAt[player] = now
		pod.Bench:SetAttribute(
			"BuildLook",
			if look
				then HttpService:JSONEncode({
					Body = look.Body,
					Face = look.Face,
					Nose = look.Nose,
					Nose = look.Nose,
					Colour = look.Colour,
					Extra = look.Extra,
					Pattern = look.Pattern,
					Outfit = look.Outfit,
				})
				else nil
		)
		pod.Bench:SetAttribute("Builder", if look then player.DisplayName else nil)
	end)
	Net.listen("RequestJoin", function(player)
		if phase == "Join" then
			joined[player] = true
			notice(player, "You're in! Get ready to build")
		end
	end)
	Net.listen("RequestVote", function(player, id)
		if phase ~= "Vote" or not Net.isInteger(id, 1, math.huge) or id == player.UserId then
			return
		end
		local target = Players:GetPlayerByUserId(id)
		if target and entries[target] then
			votes[player] = target
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		requests[p] = nil
		previewAt[p] = nil
		joined[p], entries[p], votes[p] = nil, nil, nil
	end)
end

-- Server Delivery is paused while the core loop is built (docs/RUNNER_PORT.md, planned).
local SERVER_DELIVERY_ON = false

function Workshop.start()
	task.spawn(wireBenches)
	if not SERVER_DELIVERY_ON then
		return
	end
	task.spawn(function()
		while true do
			-- the next round on the shared clock; Studio: workspace:SetAttribute("RequestNow", true)
			local now = workspace:GetServerTimeNow()
			local at = (math.floor(now / E.Every) + 1) * E.Every
			-- Studio: the first round starts 40 s after Play, so a test never waits 10 minutes
			if RunService:IsStudio() and workspace:GetAttribute("StudioFirstRound") == nil then
				workspace:SetAttribute("StudioFirstRound", true)
				at = math.min(at, now + 40)
			end
			workspace:SetAttribute("NextServerDelivery", at)
			while workspace:GetServerTimeNow() < at and not workspace:GetAttribute("RequestNow") do
				task.wait(0.5)
			end
			workspace:SetAttribute("RequestNow", nil)
			local ok, err = pcall(runEvent)
			if not ok then
				log:warn("server request failed", { err = tostring(err) })
				phase = "Idle"
				broadcast({})
			end
		end
	end)
end

return Workshop
