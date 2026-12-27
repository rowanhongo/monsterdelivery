--!strict
-- Night/odds  (server)  Skullduggery
--
-- WHO IS THE MURDERER, AND YOUR CHANCE OF IT (the user, 2026-12-06: "people should see the
-- percentage of... your chance to be the murderer... it seems like it's always a rolling
-- percentage because it goes up and then after a while I see it go back down... But not in a way
-- where someone can queue and then for like 10 games straight in a row they're not the murder").
-- Murder Mystery 2's kind of draw: everyone holds tickets, and every tour you aren't the murderer
-- you hold more; the murderer's go back to one. Your chance is your tickets over everyone's, so it
-- rolls: up as you wait, down when people join or others have waited longer.
--   * tickets = (tours since you were last the murderer + 1) ^ Odds.power
--   * (A SURE TURN from an invite milestone, 2026-12-16 to 2026-12-19, is gone: the user, "remove
--     that sure turn as the murderer". Fifteen friends brought pays a boost instead, Night/crew.)
--   * A MURDERER BOOST (Night/boost, bought): x Config.Boost.times your tickets until you're
--     drawn. The chance with one is published too ("MurdererChanceBoosted") for its window.
--   * A SURE TURN, bought (Night/boost): the first in the queue is drawn, whatever the tickets.
--   * THE CAP: anyone who has waited Odds.cap times the tour's size (rounded up) is drawn for sure
--     (the longest wait first). Nobody can be the murderer more often than one tour in n on
--     average, so the cap can't be n; at 1.5 n, simulated over 20,000 tours: the usual wait is
--     n tours and the longest 1.5 n (6 players: 9 at most; 12: 18), against 59 and 114 for a
--     plain draw (docs/skeleton/murder-tour.md, "Sixth pass").
--   * A NEW PLAYER'S FIRST TURNS (config/Night.NewPlayerAgain, 2026-12-26): the murderer in their
--     first round, and again by their seventh if the draw hasn't picked them in between. A bought
--     turn still goes first; several new players take turns. Nothing says so on any screen: no
--     chance is shown to anyone while one is waiting, except to whoever holds a boost, who is
--     always shown the true number (Roblox's paid random items rules).
-- The count lives in this server (a new server starts everyone level). Every player's chance is
-- published on their "MurdererChance" attribute (a whole percent), shown in the lobby
-- (controllers/RoundHud).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.config.Night)
local Own = require(ReplicatedStorage.Shared.util.Own)

local Data = require(script.Parent.Parent.Data) :: any

local Odds = {}

local waited: { [string]: number } = {} -- player or bot id -> tours since last the murderer
local rng = Random.new()

-- the player behind an id ("p<userId>"), if it's a player here
local function playerOf(id: string): Player?
	local userId = tonumber(string.match(id, "^p(%d+)$"))
	return if userId then Players:GetPlayerByUserId(userId) else nil
end

-- A MURDERER BOOST held (Night/boost): x Config.Boost.times their tickets till they're drawn
local function boosted(id: string): boolean
	local p = playerOf(id)
	local n = p and Own.get(p, "MurdererBoost")
	return type(n) == "number" and n > 0
end

-- THE SURE TURNS' QUEUE (Night/boost): who holds one, in the order they bought it or came in with
-- it. Whoever sits a tour out keeps their place and is passed over.
local queue: { string } = {}
local function line(ids: { string }): { string }
	for k = #queue, 1, -1 do
		local p = playerOf(queue[k])
		if p == nil or Own.get(p, "MurdererTurn") == nil then
			table.remove(queue, k)
		end
	end
	for _, p in Players:GetPlayers() do
		local id = "p" .. p.UserId
		if Own.get(p, "MurdererTurn") ~= nil and not table.find(queue, id) then
			table.insert(queue, id)
		end
	end
	local out = {}
	for _, id in queue do
		if table.find(ids, id) then
			table.insert(out, id)
		end
	end
	return out
end

-- A NEW PLAYER'S FIRST TURNS: their count (someone who had played before it was kept is not new)
local function startOf(id: string): { Rounds: number, Had: number }?
	local p = playerOf(id)
	local d = p and Data.get(p)
	local s = d and d.MurdererStart
	if s and s.Rounds == 0 and s.Had == 0 and d.Records.Tours > 0 then
		s.Had = 2
	end
	return s
end

-- the one in `ids` whose turn it is: a first round before a seventh, then the longest wait. Only
-- someone who has said they're here (never one put in with the tutorial's question still up).
local function newcomer(ids: { string }): string?
	local best: string? = nil
	local bestHad, bestRounds = 2, -1
	for _, id in ids do
		local s = startOf(id)
		local p = playerOf(id)
		if s == nil or p == nil or p:GetAttribute("Arrived") ~= true then
			continue
		end
		local due = s.Had == 0 or (s.Had == 1 and s.Rounds >= Config.NewPlayerAgain - 1)
		if due and (s.Had < bestHad or (s.Had == bestHad and s.Rounds > bestRounds)) then
			best, bestHad, bestRounds = id, s.Had, s.Rounds
		end
	end
	return best
end

-- `extra`: count that id as boosted too (the chance they'd have if they bought one)
local function tickets(id: string, extra: string?): number
	local t = ((waited[id] or 0) + 1) ^ Config.Odds.power
	if id == extra or boosted(id) then
		t *= Config.Boost.times
	end
	return t
end

local function capFor(n: number): number
	return math.ceil(n * Config.Odds.cap)
end

-- who in `ids` has waited past the cap (the longest wait only)
local function overdue(ids: { string }): { string }
	local cap = capFor(#ids)
	local most = -1
	local out = {}
	for _, id in ids do
		local w = waited[id] or 0
		if w >= cap then
			if w > most then
				most, out = w, { id }
			elseif w == most then
				table.insert(out, id)
			end
		end
	end
	return out
end

-- each id's chance (0..1) of being drawn from `ids` (`extra`: as if that id held a boost)
function Odds.chances(ids: { string }, extra: string?): { [string]: number }
	local out: { [string]: number } = {}
	local sure = line(ids)[1] or newcomer(ids)
	if sure then
		out[sure] = 1
		return out
	end
	local due = overdue(ids)
	if #due > 0 then
		for _, id in due do
			out[id] = 1 / #due
		end
		return out
	end
	local sum = 0
	for _, id in ids do
		sum += tickets(id, extra)
	end
	for _, id in ids do
		out[id] = if sum > 0 then tickets(id, extra) / sum else 0
	end
	return out
end

-- draw the murderer's id from `ids` (and whether it was a new player's turn, which uses up no
-- boost)
function Odds.draw(ids: { string }): (string, boolean)
	local sure = line(ids)[1]
	if sure then
		return sure, false
	end
	local new = newcomer(ids)
	if new then
		return new, true
	end
	local due = overdue(ids)
	if #due > 0 then
		return due[rng:NextInteger(1, #due)], false
	end
	local sum = 0
	for _, id in ids do
		sum += tickets(id)
	end
	local roll = rng:NextNumber() * sum
	for _, id in ids do
		roll -= tickets(id)
		if roll <= 0 then
			return id, false
		end
	end
	return ids[#ids], false
end

-- after the draw: the murderer starts again, everyone else in it has waited one more tour
function Odds.drawn(ids: { string }, murderer: string)
	for _, id in ids do
		waited[id] = if id == murderer then 0 else (waited[id] or 0) + 1
		local s = startOf(id)
		if s then
			s.Rounds += 1
			if id == murderer then
				s.Had = math.min(2, s.Had + 1)
				-- (every one counted: their buttons are big for the first few, Night/coach)
				s.Times = (tonumber(s.Times) or 0) + 1
				local p = playerOf(id)
				if p then
					Own.set(p, "MurdererTimes", s.Times)
				end
			end
		end
	end
	Odds.publish()
end

-- everyone's chance in the next tour: drawn from whoever would be in it (not sitting out)
function Odds.publish()
	local ids = {}
	local by: { [string]: Player } = {}
	-- (the test panel's one-tour roles: BE THE MURDERER is sure, BE A GUEST is out of the draw)
	local forced: Player? = nil
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("DevRole") == "Murderer" then
			forced = p
		end
	end
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Afk") ~= true and p:GetAttribute("DevRole") ~= "Innocent" then
			local id = "p" .. p.UserId
			table.insert(ids, id)
			by[id] = p
		end
	end
	-- (the bots that fill the tour are counted, so the number is the real draw's: in Studio the
	-- test count, live up to config/Night.Bots.fill)
	local n = workspace:GetAttribute("NightBots")
	local bots = if RunService:IsStudio()
		then (if type(n) == "number" then n else Config.BotsInStudio)
		else math.max(0, Config.Bots.fill - #ids)
	for k = 1, bots do
		table.insert(ids, "b" .. k)
	end
	local c = Odds.chances(ids)
	local turns = line(ids)
	local quiet = forced == nil and #turns == 0 and newcomer(ids) ~= nil
	for _, p in Players:GetPlayers() do
		local id = "p" .. p.UserId
		local chance = if by[id] then math.floor((c[id] or 0) * 100 + 0.5) else 0
		if forced then
			chance = if p == forced then 100 else 0
		end
		local shown = not quiet or boosted(id)
		Own.set(p, "MurdererChance", if shown then chance else nil)
		-- (how many sure turns come before theirs: the one they hold, or would buy now)
		local at = table.find(turns, id)
		Own.set(p, "MurdererQueue", if at then at - 1 else #turns)
		-- THE ODDS BEFORE BUYING A BOOST (Night/boost; Roblox's paid random items rules): the
		-- chance they'd have with one, for its window. Nil while they hold one (their chance is
		-- the boosted one already) or a role is forced.
		local with = nil
		if by[id] and not forced and not boosted(id) then
			with = math.floor((Odds.chances(ids, id)[id] or 0) * 100 + 0.5)
		end
		Own.set(p, "MurdererChanceBoosted", with)
	end
end

function Odds.start()
	local function watch(p: Player)
		p:GetAttributeChangedSignal("Afk"):Connect(Odds.publish)
		p:GetAttributeChangedSignal("DevRole"):Connect(Odds.publish)
		p:GetAttributeChangedSignal("Arrived"):Connect(Odds.publish)
		Own.changed(p, "MurdererBoost", Odds.publish)
		Own.changed(p, "MurdererTurn", Odds.publish)
		Odds.publish()
	end
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(p)
		waited["p" .. p.UserId] = nil
		task.delay(0.5, Odds.publish) -- (once they have gone from the list)
	end)
end

return Odds
