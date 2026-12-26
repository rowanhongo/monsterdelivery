--!strict
-- Analytics  (server service)  Skullduggery
--
-- OWNS: everything sent to Roblox's analytics (AnalyticsService), so the Creator Hub's Funnels,
--   Economy and Custom events pages show where players drop off and why (the user, 2026-12-21:
--   "funnels to track the onboarding process... a separate funnel to track... stuff that they do
--   in game... purchases, how many times they're opening, but why they're not purchasing").
--   Sent from the server only (Roblox's rule: events come from game servers, never the client or
--   Studio). In Studio each event is printed instead ("[Analytics] ..."), to check the wiring.
--
--   THE FUNNELS (10 on the dashboard; all 10 used, one by the old "Tour", which stopped at every
--     lights out and said nothing once the round went free-roam: nothing is sent to it now):
--     First session (onboarding, once per player): ONBOARD below, joining to the seventh round's
--       end. Only for a player who had finished fewer than 7 when they joined. (Steps were put in
--       between on 2026-12-26: look at dates after it, or old and new numbers mix.)
--     Round (each round, each player; since 2026-12-26): Started to the NEXT round started. Split
--       by murderer or guest, which round of theirs, and alone or with players: said on its first
--       step, the only one Roblox's filters read.
--     Shop (each opening), RobuxOffer (each offer seen: Packs, SkullClub, MurderBoost, MurderTurn, DoublePass,
--       PrivateServer), Invite, Rewards, Inventory, Tutorial: FUNNELS below.
--   THE EVENTS THAT SAY WHY (Custom events; 100 names allowed): Left (where they were, as what,
--     how long), PromptClosed (a Robux prompt shut without buying), CantAfford, Died, Vote,
--     TourFinished, WatchedTour, SitOut, Predict, Fps, ShopTab, FriendJoined, TutorialAnswer,
--     TutorialSkipped (after which step), WaitedForRound (seconds in the lobby before one).
--   THE DOUBLOONS (Economy): every doubloon earned (Source) and spent (Sink), with what for.
--   Every event carries up to 3 custom fields (Roblox's limit), always strings; the device
--   (phone/tablet/computer/console, said by the client: services/Analytics/track) rides on the
--   onboarding steps.
--   Rate: Roblox allows 120 + 20 x players events a minute; this sends a few a minute a player.
--
--   Analytics.onboard(player, step, fields?)       the first-session funnel's step (by name)
--   Analytics.step(player, funnel, step, fields?, key?)  a recurring funnel's step; step 1 starts
--                                                  a new session (`key`: one per offer)
--   Analytics.arrived(player)                      in the lobby, free to be put in a round
--   Analytics.backInLobby(player)                  out of a round, waiting for the next
--   Analytics.roundStarted / acted / roundOver     a round's steps, in both funnels
--   Analytics.answered / tutorial(player, step)    the tutorial's question, and its steps
--   Analytics.event(player, name, value?, fields?) a custom event
--   Analytics.earn / Analytics.spend(player, amount, why, sku?)  doubloons in and out
--   Analytics.tours(player)                        tours finished (the profile's record)
--   Analytics.watched(player)                      they watched a tour as a ghost before playing

local AnalyticsService = game:GetService("AnalyticsService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local Data = require(script.Parent.Data) :: any

local log = Logger.new("Analytics")

local Analytics = {}

local STUDIO = RunService:IsStudio()

-- THE FIRST SESSION, in order (Roblox numbers the steps 1, 2, 3...: never reorder, only add at the
-- end; a renamed step shows a warning on the dashboard)
local ONBOARD = {
	"Joined",
	"Loaded",
	"Tutorial answered",
	"In the lobby",
	"Countdown seen",
	"First round started",
	"Intro watched",
	"Role card",
	"Lights on",
	"First thing done",
	"First lights out",
	"First kill",
	"First meeting",
	"First vote",
	"First round over",
	"Result card",
	"Back in the lobby",
	"Second countdown seen",
	"Second round started",
	"Second round over",
	"Third round started",
	"Third round over",
	"Fifth round over",
	"Seventh round over",
}
local STARTED = { "First round started", "Second round started", "Third round started" }
local OVER = {
	[1] = "First round over",
	[2] = "Second round over",
	[3] = "Third round over",
	[5] = "Fifth round over",
	[7] = "Seventh round over",
}
local ONBOARD_TOURS = 7 -- onboarding is followed for players with fewer tours than this

-- THE OTHER FUNNELS' STEPS, in order
local FUNNELS: { [string]: { string } } = {
	Round = {
		"Started",
		"Role card",
		"Lights on",
		"First thing done",
		"First lights out",
		"First meeting",
		"First vote",
		"Round over",
		"Back in the lobby",
		"Next round started",
	},
	Shop = { "Opened", "Item looked at", "Buy pressed", "Bought" },
	RobuxOffer = { "Seen", "Prompt opened", "Bought" },
	Invite = { "Window opened", "Invite prompt", "Invite sent", "Friend joined" },
	Rewards = { "Opened", "Claimed" },
	FreeGun = { "Opened", "Favorited", "Got it" },
	Inventory = { "Opened", "Item looked at", "Equipped" },
	Tutorial = {
		"Asked",
		"Said yes",
		"Started",
		"Lights put out",
		"First kill",
		"Murderer part done",
		"At the task",
		"Task done",
		"Dark, run to the safe",
		"In the safe",
		"Body reported",
		"Murderer picked",
		"Finished",
		"Real round started",
	},
}

local FIELD_KEYS = {
	Enum.AnalyticsCustomFieldKeys.CustomField01.Name,
	Enum.AnalyticsCustomFieldKeys.CustomField02.Name,
	Enum.AnalyticsCustomFieldKeys.CustomField03.Name,
}

type Who = {
	joined: number,
	since: number?, -- waiting for a round since
	acted: boolean, -- has done something this round
	where: string?, -- where they are, and as what (spot)
	as: string?,
	window: string?, -- the lobby window up on their screen
	tutorial: string?, -- the last step of the tutorial they reached
	device: string,
	onboarding: boolean,
	sent: { [number]: boolean },
	sessions: { [string]: string },
	toursHere: number,
	watched: boolean,
}
local who: { [Player]: Who } = {}
local closing = false -- the server's shutting down (a publish, a restart): nobody chose to leave

local function of(player: Player): Who
	local w = who[player]
	if w == nil then
		w = {
			joined = os.clock(),
			device = "unknown",
			onboarding = false,
			sent = {},
			acted = false,
			sessions = {},
			toursHere = 0,
			watched = false,
		}
		who[player] = w
	end
	return w
end

-- up to three strings, as Roblox's custom fields
local function fieldsOf(list: { any }?): { [string]: string }?
	if list == nil or #list == 0 then
		return nil
	end
	local out = {}
	for k = 1, math.min(#list, 3) do
		out[FIELD_KEYS[k]] = string.sub(tostring(list[k]), 1, 50)
	end
	return out
end

local function send(what: string, fn: () -> (), detail: { [string]: any })
	if STUDIO then
		log:debug(what, detail)
		return
	end
	local ok, err = pcall(fn)
	if not ok then
		log:warn("send failed", { what = what, err = tostring(err) })
	end
end

local function indexOf(list: { string }, name: string): number?
	for k, v in list do
		if v == name then
			return k
		end
	end
	return nil
end

local function playing(player: Player): boolean
	return player.Parent ~= nil and player.UserId > 0
end

------------------------------------------------------------------------------------- the funnels

function Analytics.onboard(player: Player, step: string, fields: { any }?)
	if not playing(player) then
		return
	end
	local w = of(player)
	local n = indexOf(ONBOARD, step)
	if not w.onboarding or n == nil or w.sent[n] then
		return
	end
	w.sent[n] = true
	local list = { w.device }
	for _, f in fields or {} do
		table.insert(list, f)
	end
	local cf = fieldsOf(list)
	send("onboard", function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, n, step, cf)
	end, { player = player.Name, step = n, name = step, fields = table.concat(list, ",") })
end

local function funnelStep(
	player: Player,
	funnel: string,
	n: number,
	name: string,
	fields: { any }?,
	key: string?
)
	local w = of(player)
	local slot = funnel .. ":" .. (key or "")
	if n == 1 or w.sessions[slot] == nil then
		w.sessions[slot] = HttpService:GenerateGUID(false)
	end
	local id = w.sessions[slot]
	local cf = fieldsOf(fields)
	send("funnel", function()
		AnalyticsService:LogFunnelStepEvent(player, funnel, id, n, name, cf)
	end, {
		player = player.Name,
		funnel = funnel,
		step = n,
		name = name,
		fields = if fields then table.concat(fields :: { any }, ",") else "",
	})
end

function Analytics.step(
	player: Player,
	funnel: string,
	step: string,
	fields: { any }?,
	key: string?
)
	if not playing(player) then
		return
	end
	local steps = FUNNELS[funnel]
	local n = steps and indexOf(steps, step)
	if n == nil then
		log:warn("unknown step", { funnel = funnel, step = step })
		return
	end
	funnelStep(player, funnel, n, step, fields, key)
end

-- in the lobby, the tutorial answered or played: from here on they're waiting for a round
function Analytics.arrived(player: Player)
	local w = of(player)
	w.since = w.since or os.clock()
	Analytics.onboard(player, "In the lobby")
end

-- the clock's running to a round they'll be in
function Analytics.countdown(player: Player)
	local t = Analytics.tours(player)
	if t <= 1 then
		Analytics.onboard(player, if t == 0 then "Countdown seen" else "Second countdown seen")
	end
end

-- a lobby window came up on their screen, or the last one went (nil)
function Analytics.window(player: Player, name: string?)
	of(player).window = name
end

-- "play the tutorial?": "yes", "no", or "no answer" (a round took them with it still up)
function Analytics.answered(player: Player, answer: string)
	Analytics.onboard(player, "Tutorial answered", { answer })
	Analytics.event(player, "TutorialAnswer", 1, { answer, Analytics.device(player) })
	if answer == "yes" then
		Analytics.tutorial(player, "Said yes")
	end
end

function Analytics.tutorial(player: Player, step: string)
	if playing(player) then
		of(player).tutorial = step
		Analytics.step(player, "Tutorial", step)
	end
end

-- A ROUND THEY'RE IN STARTS, their `nth` ever. What a round is split by goes on its FIRST step:
-- Roblox's filters read no other (docs: funnel events, "Use funnel filters").
function Analytics.roundStarted(player: Player, nth: number, role: string, players: number)
	if not playing(player) then
		return
	end
	local w = of(player)
	w.acted = false
	local which = if nth <= 3 then "round " .. nth elseif nth <= 7 then "round 4-7" else "round 8+"
	if w.sessions["Round:"] then
		Analytics.step(player, "Round", "Next round started") -- (the last one's final step)
	end
	Analytics.step(player, "Round", "Started", {
		role,
		which,
		if players == 1 then "alone" else "with players",
	})
	if STARTED[nth] then
		Analytics.onboard(player, STARTED[nth], { role })
	end
	if w.tutorial == "Finished" then
		w.tutorial = nil
		Analytics.step(player, "Tutorial", "Real round started")
	end
	if w.since then
		Analytics.event(player, "WaitedForRound", math.floor(os.clock() - w.since), { which })
		w.since = nil
	end
end

-- they've done something in the round: a task, a coin, a safe, a report, a meeting, the lights
function Analytics.acted(player: Player?)
	if player == nil or not playing(player) or of(player).acted then
		return
	end
	of(player).acted = true
	Analytics.step(player, "Round", "First thing done")
	if Analytics.tours(player) == 0 then
		Analytics.onboard(player, "First thing done")
	end
end

function Analytics.roundOver(player: Player, nth: number, fields: { any })
	Analytics.step(player, "Round", "Round over", fields)
	if OVER[nth] then
		Analytics.onboard(player, OVER[nth], fields)
	end
end

-- out of a round and waiting for the next (its end, or a ghost who went back early)
function Analytics.backInLobby(player: Player)
	local w = of(player)
	w.since = os.clock()
	if Analytics.tours(player) == 1 then
		Analytics.onboard(player, "Back in the lobby")
	end
	Analytics.step(player, "Round", "Back in the lobby")
end

------------------------------------------------------------------------------------- the events

function Analytics.event(player: Player, name: string, value: number?, fields: { any }?)
	if not playing(player) then
		return
	end
	local cf = fieldsOf(fields)
	local v = value or 1
	send("event", function()
		AnalyticsService:LogCustomEvent(player, name, v, cf)
	end, {
		player = player.Name,
		name = name,
		value = v,
		fields = if fields then table.concat(fields :: { any }, ",") else "",
	})
end

-- doubloons in (`flow` Source) or out (Sink): `why` the transaction type, `sku` what exactly
local function economy(
	player: Player,
	flow: Enum.AnalyticsEconomyFlowType,
	amount: number,
	why: string,
	sku: string?,
	money: { name: string, balance: number }? -- not doubloons: the event's canes
)
	if not playing(player) or amount <= 0 then
		return
	end
	local d = Data.get(player)
	local balance = if money then money.balance elseif d then d.Doubloons or 0 else 0
	local currency = if money then money.name else "Doubloons"
	send("economy", function()
		AnalyticsService:LogEconomyEvent(player, flow, currency, amount, balance, why, sku)
	end, {
		player = player.Name,
		flow = flow.Name,
		currency = currency,
		amount = amount,
		balance = balance,
		why = why,
		sku = sku or "",
	})
end

-- Roblox's own transaction types where one fits (Gameplay, TimedReward, IAP, Shop), our own
-- names otherwise ("Mission", "Invite", "SkullClub", "Pickup")
function Analytics.earn(player: Player, amount: number, why: string, sku: string?, money: any?)
	economy(player, Enum.AnalyticsEconomyFlowType.Source, amount, why, sku, money)
end

function Analytics.spend(player: Player, amount: number, why: string, sku: string?, money: any?)
	economy(player, Enum.AnalyticsEconomyFlowType.Sink, amount, why, sku, money)
end

----------------------------------------------------------------------------- what's known of them

function Analytics.tours(player: Player): number
	local d = Data.get(player)
	return if d and d.Records then d.Records.Tours or 0 else 0
end

function Analytics.watched(player: Player)
	if playing(player) and not of(player).watched then
		of(player).watched = true
		Analytics.event(player, "WatchedTour")
	end
end

function Analytics.device(player: Player): string
	return of(player).device
end

function Analytics.setDevice(player: Player, device: string)
	of(player).device = device
end

-- a tour they took part in ended (for "Left": tours this visit)
function Analytics.tourDone(player: Player)
	local w = of(player)
	w.toursHere += 1
end

-------------------------------------------------------------------------------- leaving the game

local function bucket(n: number): string
	if n <= 2 then
		return tostring(n)
	elseif n <= 5 then
		return "3-5"
	end
	return "6+"
end

-- WHERE THEY ARE, and as what: the loading screen, the tutorial's question, the tutorial, the lobby
-- (and what's up on their screen, or what the round is doing without them), or the round's stage
local function spot(player: Player, w: Who): (string, string)
	if player:GetAttribute("Landed") ~= true then
		return "loading", "loading"
	elseif
		player:GetAttribute("Practising") ~= nil or player:GetAttribute("PracticeSoon") == true
	then
		return "tutorial", "after " .. (w.tutorial or "Said yes")
	elseif player:GetAttribute("InRound") == true then
		local where = tostring(workspace:GetAttribute("NightStage") or "round over")
		local State = require(script.Parent.Night.state) :: any
		local p = State.ofPlayer(player)
		if p == nil then
			return where, "tour"
		elseif p.spectator then
			return where, "watching"
		elseif p.alive then
			return where, if p.role == "Murderer" then "murderer" else "guest"
		end
		-- (straight after dying, or after watching a while?)
		local dead = os.clock() - (p.outAt or 0)
		return where,
			if dead < 15
				then "ghost under 15s"
				elseif dead < 60 then "ghost 15-60s"
				else "ghost 60s+"
	elseif player:GetAttribute("Arrived") ~= true then
		return "tutorial question", "tutorial question"
	elseif w.window then
		return "lobby", "window " .. w.window
	elseif player:GetAttribute("Afk") == true then
		return "lobby", "sitting out"
	elseif workspace:GetAttribute("RoundState") == "Playing" then
		return "lobby", "round on without them"
	end
	return "lobby", "next round soon"
end

-- THEY'VE LEFT: told as they were a moment before (Analytics.start notes it twice a second). Asked
-- only now it was wrong: the round puts a leaver out first, so the living were told as ghosts, and
-- a murderer's leaving had already ended the round (found by a test, 2026-12-26).
local function left(player: Player)
	local w = who[player]
	who[player] = nil
	if w == nil or player.UserId <= 0 then
		return
	end
	local where, as = w.where or "loading", w.as or "loading"
	if closing then
		where, as = "server closed", "server closed"
	end
	local minutes = math.floor((os.clock() - w.joined) / 6) / 10
	local fields = fieldsOf({ where, as, bucket(w.toursHere) })
	send("event", function()
		AnalyticsService:LogCustomEvent(player, "Left", minutes, fields)
	end, {
		player = player.Name,
		name = "Left",
		value = minutes,
		where = where,
		as = as,
		tours = w.toursHere,
	})
end

function Analytics.init()
	Players.PlayerAdded:Connect(function(player)
		of(player)
	end)
	for _, player in Players:GetPlayers() do
		of(player)
	end
	Players.PlayerRemoving:Connect(left)
	require(script.track).init(Analytics)
end

function Analytics.start()
	Data.onLoaded(function(player: Player)
		local w = of(player)
		w.onboarding = Analytics.tours(player) < ONBOARD_TOURS
		-- (at once: it waited up to 5 s for the client to say its device, and whoever left in those
		-- seconds was never counted, 2026-12-26. Roblox's own filter knows the device.)
		Analytics.onboard(player, "Joined")
	end)
	task.spawn(function()
		while true do
			for player, w in who do
				if player.Parent then
					w.where, w.as = spot(player, w)
				end
			end
			task.wait(0.5)
		end
	end)
	-- (the last one out is told of as the server shuts: a moment for it to be sent)
	game:BindToClose(function()
		closing = true
		if not STUDIO then
			task.wait(2)
		end
	end)
end

-- how long the loading took, bucketed (for the "Loaded" step)
function Analytics.loadTime(player: Player): string
	local s = os.clock() - of(player).joined
	if s < 10 then
		return "under 10s"
	elseif s < 20 then
		return "10-20s"
	elseif s < 40 then
		return "20-40s"
	end
	return "40s+"
end

return Analytics
