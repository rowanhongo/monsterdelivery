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
--   * THE CAP: anyone who has waited Odds.cap times the tour's size (rounded up) is drawn for sure
--     (the longest wait first). Nobody can be the murderer more often than one tour in n on
--     average, so the cap can't be n; at 1.5 n, simulated over 20,000 tours: the usual wait is
--     n tours and the longest 1.5 n (6 players: 9 at most; 12: 18), against 59 and 114 for a
--     plain draw (docs/skeleton/murder-tour.md, "Sixth pass").
-- The count lives in this server (a new server starts everyone level). Every player's chance is
-- published on their "MurdererChance" attribute (a whole percent), shown in the lobby
-- (controllers/RoundHud).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.config.Night)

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
	local n = p and p:GetAttribute("MurdererBoost")
	return type(n) == "number" and n > 0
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

-- draw the murderer's id from `ids`
function Odds.draw(ids: { string }): string
	local due = overdue(ids)
	if #due > 0 then
		return due[rng:NextInteger(1, #due)]
	end
	local sum = 0
	for _, id in ids do
		sum += tickets(id)
	end
	local roll = rng:NextNumber() * sum
	for _, id in ids do
		roll -= tickets(id)
		if roll <= 0 then
			return id
		end
	end
	return ids[#ids]
end

-- after the draw: the murderer starts again, everyone else in it has waited one more tour
function Odds.drawn(ids: { string }, murderer: string)
	for _, id in ids do
		waited[id] = if id == murderer then 0 else (waited[id] or 0) + 1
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
	for _, p in Players:GetPlayers() do
		local id = "p" .. p.UserId
		local chance = if by[id] then math.floor((c[id] or 0) * 100 + 0.5) else 0
		if forced then
			chance = if p == forced then 100 else 0
		end
		p:SetAttribute("MurdererChance", chance)
		-- THE ODDS BEFORE BUYING A BOOST (Night/boost; Roblox's paid random items rules): the
		-- chance they'd have with one, for its window. Nil while they hold one (their chance is
		-- the boosted one already) or a role is forced.
		local with = nil
		if by[id] and not forced and not boosted(id) then
			with = math.floor((Odds.chances(ids, id)[id] or 0) * 100 + 0.5)
		end
		p:SetAttribute("MurdererChanceBoosted", with)
	end
end

function Odds.start()
	local function watch(p: Player)
		p:GetAttributeChangedSignal("Afk"):Connect(Odds.publish)
		p:GetAttributeChangedSignal("DevRole"):Connect(Odds.publish)
		p:GetAttributeChangedSignal("MurdererBoost"):Connect(Odds.publish)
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
