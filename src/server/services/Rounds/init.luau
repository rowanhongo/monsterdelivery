--!strict
-- Rounds  (server service)  Skullduggery
--
-- OWNS: the round loop for the whole server (config/Rounds says why it is server-wide). States,
--   published on workspace attributes for every screen to read (controllers/RoundHud):
--     RoundState  "Waiting" (too few players), "Intermission" (counting down), "Playing",
--                 "Ending" (the moment after a round, before everyone comes back)
--     RoundEndsAt the server time (workspace:GetServerTimeNow) the current state ends, or 0
--     RoundNeed   how many players a round needs (config/Rounds.MinPlayers)
--   Each player: "InRound" while they are in the round (watching it as a ghost too), "Afk" while
--   they SIT OUT (SetAfk; never called AFK on screen: the user, 2026-12-07, "AFK has such a bad
--   connotation").
-- HOW: when the countdown ends, every player in the lobby who isn't sitting out is moved to the
--   museum's arrival point together, their torch filled; when the round ends (on its clock,
--   until it has its own ending) the ones still in it are brought back to the lobby. Someone who
--   respawns during a round respawns in the lobby, and is out of it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)
local Config = require(ReplicatedStorage.Shared.config.Rounds)
local NightConfig = require(ReplicatedStorage.Shared.config.Night)
local LobbyLayout = require(ReplicatedStorage.Shared.config.LobbyLayout)
local Maps = require(ReplicatedStorage.Shared.config.Maps)
local Night = require(script.Parent.Night)
local MapVote = require(script.Parent.MapVote)
local AntiCheat = require(script.Parent.AntiCheat)
local Data = require(script.Parent.Data)
local Analytics = require(script.Parent.Analytics) :: any

local log = Logger.new("Rounds")

local Rounds = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function setState(state: string, endsAt: number?)
	workspace:SetAttribute("RoundState", state)
	workspace:SetAttribute("RoundEndsAt", endsAt or 0)
end

-- ARRIVED (controllers/Arrival, 2026-12-09): a new player's walk up the lane to the gate, and the
-- treasure map the first time, play first; till their screen says "Arrived" they're not put in a
-- tour or floated in to watch one (a tour starting as you joined drew its intro over the walk).
-- After ARRIVE_MOST seconds they count anyway, in case that word never comes.
local ARRIVE_MOST = 90
-- (one who has landed is answering "play the tutorial?" (controllers/Practice): that long for it)
local ASKED_MOST = 240
-- the guide's lessons a player can have been shown (controllers/Arrival/guide)
-- ("tutorial": services/Practice)
-- ("equip": Arrival/dressing, how to put your things on)
local LESSONS = { on = true, soon = true, predict = true, tutorial = true, equip = true }
-- DRESSING (Arrival/dressing): in that lesson they're not put in a round, for this long at most
local DRESS_MOST = 100
local dressing: { [Player]: number } = {}
local DRESS_STEPS = {
	Started = true,
	["Inventory opened"] = true,
	["Item tapped"] = true,
	Equipped = true,
	Finished = true,
}
local joined: { [Player]: number } = {}
local function arrived(p: Player): boolean
	-- (in the tutorial, services/Practice: not till they're out of it)
	if p:GetAttribute("Practising") ~= nil or p:GetAttribute("PracticeSoon") == true then
		return false
	end
	if os.clock() - (dressing[p] or -math.huge) < DRESS_MOST then
		return false
	end
	local most = if p:GetAttribute("Landed") == true then ASKED_MOST else ARRIVE_MOST
	return p:GetAttribute("Arrived") == true or os.clock() - (joined[p] or 0) >= most
end
-- LANDED: past the loading screen. A tour can start once anyone has (the daily reward window no
-- longer holds it: the user, 2026-12-16, "while I'm on the daily screen, it will always say match
-- starting soon until I close it. So if there's a real server, the match would start regardless"
-- - a tour waiting on one player's window gave the bots away). You're still only put in one once
-- Arrived; one that started without you, you can float in and watch.
local function landed(p: Player): boolean
	return p:GetAttribute("Landed") == true or arrived(p)
end

-- LEARNING: on "play the tutorial?" or in it (controllers/Practice), so not ready for a round yet
local function learning(p: Player): boolean
	return p:GetAttribute("Landed") == true and not arrived(p)
end

-- players who would go into the next round: in the game with a character, arrived, not sitting
-- out, not already in a round
local function ready(): { Player }
	local out = {}
	for _, p in Players:GetPlayers() do
		local c = p.Character
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if
			hum
			and hum.Health > 0
			and p:GetAttribute("Afk") ~= true
			and p:GetAttribute("InRound") ~= true
			and arrived(p)
		then
			table.insert(out, p)
		end
	end
	return out
end

-- the bots (services/Night/bots) fill the round, so they count toward the minimum: one player
-- plus the bots can start a tour (in Studio the test count; live, up to config/Night.Bots.fill)
local function fillBots(): number
	if RunService:IsStudio() then
		local n = workspace:GetAttribute("NightBots")
		return if type(n) == "number" then n else NightConfig.BotsInStudio
	end
	return math.max(0, NightConfig.Bots.fill - #ready())
end

local function enough(): boolean
	-- (bots fill it, so it never waits for players, and it goes on even if everyone sits out:
	-- the user, 2026-12-10, "remove that waiting for players... Just have it to go automatically").
	-- But only once someone's here: never a tour of bots alone, for no one, while the first player
	-- is still loading in or walking up to the gate (they'd sit out a tour they never saw start).
	-- Anyone who comes after joins the next one, or floats in to watch.
	-- AND NEVER ONE THAT LEAVES THE ONLY PLAYER BEHIND (2026-12-26): it started 12 s after they
	-- landed, while they were still on "play the tutorial?" or in the tutorial, and they waited out
	-- a whole round of bots (measured: 231 s). Funnels: 66 in the lobby, 47 ever in a round.
	local anyone = false
	for _, p in Players:GetPlayers() do
		if landed(p) and not learning(p) then
			anyone = true
		end
	end
	if not anyone then
		return false
	end
	-- (and with someone still learning, not for people sitting out or in the shop either: it waits
	-- till there's a player to put in it)
	if #ready() == 0 then
		for _, p in Players:GetPlayers() do
			if learning(p) then
				return false
			end
		end
	end
	return #ready() + fillBots() >= Config.MinPlayers
end

-- the k-th spot (from 0) in a grid round a point, facing the given way
local function spot(centre: Vector3, k: number, facing: Vector3): CFrame
	local row, col = k // 4, k % 4
	local p = centre + Vector3.new((col - 1.5) * Config.Spacing, 0, row * Config.Spacing)
	return CFrame.lookAt(p, p + facing)
end

-- where the tour arrives on tonight's map (config/Maps): its layout's Arrive, or the middle of
-- its first room
local function museumArrive(): Vector3
	local L = Maps.current().layout
	local S, o = L.Scale, L.Origin
	local a = L.Arrive
	if a == nil then
		local b = Maps.box(Maps.current().first) or { o.X, o.Z, o.X, o.Z }
		return Vector3.new((b[1] + b[3]) / 2, o.Y + 4, (b[2] + b[4]) / 2)
	end
	return Vector3.new(o.X + a.X * S, o.Y + 4, o.Z + a.Y * S)
end

local function lobbySpawn(): Vector3
	local s = LobbyLayout.Spawn
	return LobbyLayout.Centre + Vector3.new(s[1], 4, -s[2])
end

local function inRound(): { Player }
	local out = {}
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("InRound") == true then
			table.insert(out, p)
		end
	end
	return out
end

-- move everyone to their spots, each only once their screen has the place streamed in: the
-- museum is far from the lobby, and moving someone before its floor reaches their screen dropped
-- them through it (the user, 2026-11-25: "I keep falling through the floor when I'm teleported
-- into the museum"), so they died and respawned in the lobby, out of the round
local function moveAll(players: { Player }, centre: Vector3)
	local left = #players
	for k, p in players do
		task.spawn(function()
			local cf = spot(centre, k - 1, Vector3.new(0, 0, -1))
			AntiCheat.allow(p, 12)
			pcall(p.RequestStreamAroundAsync, p, cf.Position, 8)
			local c = p.Character
			if c then
				c:PivotTo(cf)
				local root = c:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root then
					AntiCheat.moved(p, root.Position)
				end
			end
			left -= 1
		end)
	end
	local t0 = os.clock()
	while left > 0 and os.clock() - t0 < 10 do
		task.wait(0.1)
	end
end

local function startRound(players: { Player })
	for _, p in players do
		p:SetAttribute("InRound", true)
	end
	-- tonight's map, by the lobby's vote (services/MapVote sets "TourMap")
	MapVote.decide(players)
	moveAll(players, museumArrive())
	log:info("round started", { players = #players })
end

local function endRound()
	local players = inRound()
	for _, p in players do
		p:SetAttribute("InRound", false)
	end
	-- (the tour's bots come back with everyone: services/Night)
	task.spawn(Night.backToLobby, lobbySpawn())
	moveAll(players, lobbySpawn())
	log:info("round ended")
end

local function loop()
	while true do
		if not enough() then
			setState("Waiting")
			repeat
				task.wait(1)
			until enough()
		end
		local endsAt = now() + Config.IntermissionSeconds
		setState("Intermission", endsAt)
		local ok = true
		while now() < endsAt do
			if not enough() then
				ok = false
				break
			end
			for _, p in ready() do
				Analytics.countdown(p)
			end
			-- the Studio test panel's START NIGHT NOW
			if workspace:GetAttribute("DevStartNow") == true then
				workspace:SetAttribute("DevStartNow", nil)
				break
			end
			task.wait(0.25)
		end
		if not ok then
			continue
		end
		local players = ready()
		startRound(players)
		setState("Playing", now() + Config.RoundSeconds)
		-- the night runs itself (services/Night) and returns when it's over: sunrise, the
		-- killer caught, or the killer's win
		-- (a round nobody's in, only bots, runs out soon once someone's waiting for the next)
		local running = true
		task.spawn(function()
			while running do
				task.wait(1)
				if running and #ready() > 0 then
					Night.abandoned()
				end
			end
		end)
		Night.run(players)
		running = false
		setState("Ending", now() + Config.EndSeconds)
		task.wait(Config.EndSeconds)
		endRound()
	end
end

-- THE GUIDE'S LESSONS (controllers/Arrival/guide): each one shown once ever, kept in the
-- profile's Taught and published as "Taught_<lesson>" attributes ("TaughtLoaded" once they're in)
function Rounds.init()
	Data.onLoaded(function(player: Player, data: any)
		for lesson in data.Taught or {} do
			player:SetAttribute("Taught_" .. lesson, true)
		end
		player:SetAttribute("TaughtLoaded", true)
	end)
end

function Rounds.start()
	workspace:SetAttribute(
		"RoundNeed",
		math.max(
			1,
			Config.MinPlayers
				- (if RunService:IsStudio() then fillBots() else NightConfig.Bots.fill)
		)
	)
	setState("Waiting")
	-- sitting out: only in the lobby (someone in a round plays it out)
	local lastAfk: { [Player]: number } = {}
	Net.listen("SetAfk", function(player: Player, on: any)
		-- (a change only, a few a second at most: each one works out everyone's odds again)
		if not Net.isBoolean(on) or player:GetAttribute("Afk") == on then
			return
		end
		if os.clock() - (lastAfk[player] or 0) < 0.3 then
			return
		end
		lastAfk[player] = os.clock()
		player:SetAttribute("Afk", on)
		if on then
			Analytics.event(player, "SitOut")
		else
			Analytics.event(player, "PlayAgain")
		end
	end)
	Net.listen("Dressing", function(player: Player, step: any)
		if not Net.isString(step, 20) or player:GetAttribute("Taught_equip") == true then
			dressing[player] = nil
			return
		end
		if (step == "hold" or step == "Started") and dressing[player] == nil then
			dressing[player] = os.clock()
		elseif step == "over" then
			-- (kept, long past: it's held once)
			dressing[player] = -math.huge
		end
		if DRESS_STEPS[step] then
			Analytics.step(player, "Dressing", step)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastAfk[player] = nil
		dressing[player] = nil
	end)
	-- WATCHING A TOUR THAT'S ON (services/Night.spectate): anyone in the lobby can press WATCH
	-- (controllers/RoundHud). Not a sitter-out: they may be shopping. Someone who joins mid-tour is
	-- NOT floated in any more (it was Society of Suspects' way, 2026-12-07; the user, 2026-12-10:
	-- "if there's a game, don't immediately throw me in. You have to first wait and tell me"):
	-- controllers/Arrival/guide tells them, and points at WATCH.
	local function spectate(p: Player)
		if
			workspace:GetAttribute("RoundState") ~= "Playing"
			or p:GetAttribute("InRound") == true
			or p:GetAttribute("Practising") ~= nil
			or p:GetAttribute("PracticeSoon") == true
		then
			return
		end
		Night.spectate(p)
	end
	Net.listen("Spectate", spectate)
	Net.listen("Arrived", function(player: Player)
		player:SetAttribute("Arrived", true)
		Analytics.arrived(player)
	end)
	Net.listen("Landed", function(player: Player)
		if player:GetAttribute("Landed") ~= true then
			Analytics.onboard(player, "Loaded", { Analytics.loadTime(player) })
		end
		player:SetAttribute("Landed", true)
	end)
	-- (the guide's lessons: see Rounds.init)
	Net.listen("Taught", function(player: Player, lesson: any)
		if not (Net.isString(lesson, 16) and LESSONS[lesson]) then
			return
		end
		local data = Data.get(player)
		if data then
			data.Taught = data.Taught or {}
			data.Taught[lesson] = true
			player:SetAttribute("Taught_" .. lesson, true)
		end
	end)
	local function watch(p: Player)
		joined[p] = os.clock()
		p.CharacterAdded:Connect(function()
			-- a new body spawns in the lobby: whoever had one in the round is out of it (not a body
			-- swapped in where they stand: services/Bodies)
			if p:GetAttribute("InRound") == true and p:GetAttribute("BodySwap") ~= true then
				p:SetAttribute("InRound", false)
			end
		end)
	end
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(p)
		joined[p] = nil
	end)
	task.spawn(loop)
	log:info("rounds ready", { min = Config.MinPlayers, intermission = Config.IntermissionSeconds })
end

return Rounds
