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
--   THE FUNNELS (10 allowed; 7 used):
--     First session (onboarding, once per player): ONBOARD below, joining to the third tour's end.
--       Only for a player who had finished fewer than 3 tours when they joined.
--     Tour (each tour, each player): Started, Role card, Mingle, Stop 1, Stop 2, ... (one step per
--       stop's lights out). How it ended is the "TourFinished" event: a tour's length varies, and
--       Roblox counts a skipped step as done, so no "finished" step after the stops.
--     Shop (each opening), RobuxOffer (each offer seen: Packs, SkullClub, MurderBoost, DoublePass,
--       PrivateServer), Invite, Rewards, Inventory: FUNNELS below.
--   THE EVENTS THAT SAY WHY (Custom events; 100 names allowed): Left (where they were, as what,
--     how long), PromptClosed (a Robux prompt shut without buying), CantAfford, Died, Vote,
--     TourFinished, WatchedTour, SitOut, Predict, Fps, ShopTab, FriendJoined.
--   THE DOUBLOONS (Economy): every doubloon earned (Source) and spent (Sink), with what for.
--   Every event carries up to 3 custom fields (Roblox's limit), always strings; the device
--   (phone/tablet/computer/console, said by the client: services/Analytics/track) rides on the
--   onboarding steps.
--   Rate: Roblox allows 120 + 20 x players events a minute; this sends a few a minute a player.
--
--   Analytics.onboard(player, step, fields?)       the first-session funnel's step (by name)
--   Analytics.step(player, funnel, step, fields?, key?)  a recurring funnel's step; step 1 starts
--                                                  a new session (`key`: one per offer)
--   Analytics.tourStop(player, n)                  the Tour funnel's "Stop n"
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
	"In the lobby",
	"First tour started",
	"Intro",
	"Role card",
	"Lights on",
	"First lights out",
	"First vote",
	"First tour finished",
	"Result card",
	"Back in the lobby",
	"Second tour started",
	"Second tour finished",
	"Third tour started",
	"Third tour finished",
}
local ONBOARD_TOURS = 3 -- onboarding is followed for players with fewer tours than this

-- THE OTHER FUNNELS' STEPS, in order (the Tour's stops come after its three: tourStop)
local FUNNELS: { [string]: { string } } = {
	Tour = { "Started", "Role card", "Lights on" },
	Shop = { "Opened", "Item looked at", "Buy pressed", "Bought" },
	RobuxOffer = { "Seen", "Prompt opened", "Bought" },
	Invite = { "Window opened", "Invite prompt", "Invite sent", "Friend joined" },
	Rewards = { "Opened", "Claimed" },
	Inventory = { "Opened", "Item looked at", "Equipped" },
}

local FIELD_KEYS = {
	Enum.AnalyticsCustomFieldKeys.CustomField01.Name,
	Enum.AnalyticsCustomFieldKeys.CustomField02.Name,
	Enum.AnalyticsCustomFieldKeys.CustomField03.Name,
}

type Who = {
	joined: number,
	device: string,
	onboarding: boolean,
	sent: { [number]: boolean },
	sessions: { [string]: string },
	toursHere: number,
	watched: boolean,
}
local who: { [Player]: Who } = {}

local function of(player: Player): Who
	local w = who[player]
	if w == nil then
		w = {
			joined = os.clock(),
			device = "unknown",
			onboarding = false,
			sent = {},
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

-- the Tour funnel's stop `n` (its lights out): after Started, Role card, Mingle
function Analytics.tourStop(player: Player, n: number)
	if not playing(player) or n < 1 or n > 90 then
		return
	end
	funnelStep(player, "Tour", #FUNNELS.Tour + n, "Stop " .. n, nil, nil)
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

function Analytics.hasWatched(player: Player): boolean
	return of(player).watched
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

-- WHERE THEY WERE WHEN THEY LEFT: the loading screen, the lobby, or the tour's stage, and as what
local function left(player: Player)
	local w = who[player]
	who[player] = nil
	if w == nil or player.UserId <= 0 then
		return
	end
	local where, as = "lobby", "lobby"
	if player:GetAttribute("Landed") ~= true then
		where, as = "loading", "loading"
	elseif player:GetAttribute("InRound") == true then
		where = tostring(workspace:GetAttribute("NightStage") or "tour")
		local ok, State = pcall(function()
			return require(script.Parent.Night.state) :: any
		end)
		local p = if ok then State.ofPlayer(player) else nil
		as = if p == nil
			then "tour"
			elseif p.spectator then "watching"
			elseif p.alive then "alive"
			else "ghost"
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
		-- (a moment for the client to say its device, which rides on every step)
		task.spawn(function()
			local t = os.clock() + 5
			while w.device == "unknown" and player.Parent and os.clock() < t do
				task.wait(0.25)
			end
			Analytics.onboard(player, "Joined")
		end)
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
