--!strict
-- MapVote  (server service)  Skullduggery
--
-- OWNS: THE MAP VOTE (the user, 2026-12-21: a second map, the night forest, "so people can vote";
--   then "show two pictures and people click the map they want"). In the lobby each screen shows
--   a picture of each map (controllers/MapVote); a click sends `VoteMap(name)`. When a round
--   starts (services/Rounds) the map with the most votes wins, a tie by coin toss; the votes are
--   cleared for the next. The counts are the workspace attributes "MapVotes_<map>"; your own vote,
--   your "MapVote".
--
--   THE BOTS VOTE TOO (the user, 2026-12-22: "the bots don't vote"). The bots that will fill the
--   tour (config/Night.Bots.fill less the players) cast their votes one by one through the voting
--   time, so the counts tick up like a full lobby's. They make the lobby look like it is behind
--   the players' choice, and they never decide against it:
--     * up to 4 players: the bots vote with the players' majority (a players' tie: one of the tied
--       maps, picked once), all but one or two of them, who vote another map so it looks real.
--       A player on their own gets their map 9 times in 10; the 10th, the bots favour the other
--       one ("not every time I'm picking a map to play").
--     * no player has voted: the bots lean to a map picked at random.
--     * 5 or more players: the bots don't vote; the players decide.
--   The winner is always the map with the most votes on the screen, so what everyone saw is what
--   is played.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Maps = require(ReplicatedStorage.Shared.config.Maps)
local NightConfig = require(ReplicatedStorage.Shared.config.Night)
local Rounds = require(ReplicatedStorage.Shared.config.Rounds)
local Net = require(ReplicatedStorage.Shared.net)
local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("MapVote")

local MapVote = {}

local OPEN = Maps.open() -- the maps to choose from

-- the players this far (more and the bots don't vote), and how often a player on their own gets
-- their map
local LEAD_UP_TO = 4
local SOLO_GETS_IT = 0.9

local votes: { [Player]: string } = {}
local rng = Random.new()

-- this intermission's bots: how many have voted yet, and what was rolled for them at its start
type Session = {
	shown: number, -- bots that have voted so far
	dissent: { [number]: boolean }, -- the bots (by their turn) who vote against the lead
	upset: boolean, -- a player on their own doesn't get their map this time
	idle: string, -- the map they lean to when no player has voted
	ties: { [string]: string }, -- a players' tie, settled once: the tied maps -> the one backed
	against: { [string]: string }, -- the odd ones' map, settled once for each lead
	cast: { [number]: string }, -- each bot's vote as it stands
}
local session: Session? = nil

-- the players in the lobby who can vote (not in a round, not sitting out)
local function voters(): { Player }
	local out = {}
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("InRound") ~= true and p:GetAttribute("Afk") ~= true then
			table.insert(out, p)
		end
	end
	return out
end

-- the bots that will fill the coming tour (as services/Night counts them)
local function botCount(humans: number): number
	if RunService:IsStudio() then
		local n = workspace:GetAttribute("NightBots")
		return if type(n) == "number" then n else NightConfig.BotsInStudio
	end
	return math.max(0, NightConfig.Bots.fill - humans)
end

local function otherThan(name: string): string
	local others = {}
	for _, m in OPEN do
		if m.name ~= name then
			table.insert(others, m.name)
		end
	end
	return if #others > 0 then others[rng:NextInteger(1, #others)] else name
end

-- what the bots want, beside these players' votes: the lead (most of them) and the map the odd
-- ones out vote; nil if the bots don't vote (5 or more players)
local function wanted(s: Session, humans: { Player }): (string?, string?)
	if #humans > LEAD_UP_TO then
		return nil, nil
	end
	local n: { [string]: number } = {}
	local any = false
	for _, p in humans do
		local v = votes[p]
		if v then
			n[v] = (n[v] or 0) + 1
			any = true
		end
	end
	local lead: string
	if not any then
		lead = s.idle
	else
		local best, top = {}, 0
		for _, m in OPEN do
			local k = n[m.name] or 0
			if k > top then
				best, top = { m.name }, k
			elseif k == top and k > 0 then
				table.insert(best, m.name)
			end
		end
		if #best == 1 then
			lead = best[1]
		else
			local key = table.concat(best, "|")
			s.ties[key] = s.ties[key] or best[rng:NextInteger(1, #best)]
			lead = s.ties[key]
		end
		if #humans == 1 and s.upset then
			lead = otherThan(lead)
		end
	end
	s.against[lead] = s.against[lead] or otherThan(lead)
	return lead, s.against[lead]
end

-- the bots' votes as they stand: map -> count
local function botVotes(): { [string]: number }
	local out: { [string]: number } = {}
	local s = session
	if s then
		for _, v in s.cast do
			out[v] = (out[v] or 0) + 1
		end
	end
	return out
end

local function publish()
	local n: { [string]: number } = botVotes()
	for _, map in votes do
		n[map] = (n[map] or 0) + 1
	end
	for _, m in OPEN do
		local k = n[m.name] or 0
		if workspace:GetAttribute("MapVotes_" .. m.name) ~= k then
			workspace:SetAttribute("MapVotes_" .. m.name, k)
		end
	end
end

-- an intermission began: its bots vote one by one once the vote shows (config/Rounds.VoteAfter),
-- the last a second before it ends
local function openSession(endsAt: number)
	if #OPEN < 2 then
		return -- (nothing to choose)
	end
	local bots = botCount(#voters())
	local dissent: { [number]: boolean } = {}
	local odd = if bots >= 4 then rng:NextInteger(1, 2) elseif bots == 3 then 1 else 0
	-- (never among the first two to vote: the first go with the lead)
	local turns = {}
	for i = 3, bots do
		table.insert(turns, i)
	end
	for k = 1, math.min(odd, #turns) do
		local j = rng:NextInteger(k, #turns)
		turns[k], turns[j] = turns[j], turns[k]
		dissent[turns[k]] = true
	end
	local s: Session = {
		shown = 0,
		dissent = dissent,
		upset = rng:NextNumber() >= SOLO_GETS_IT,
		idle = OPEN[rng:NextInteger(1, #OPEN)].name,
		ties = {},
		against = {},
		cast = {},
	}
	session = s
	local from = workspace:GetServerTimeNow() + Rounds.VoteAfter + 0.6
	local to = math.max(from + 0.5, endsAt - 1)
	-- the times they vote: spread through the window, unevenly
	local at = {}
	for i = 1, bots do
		at[i] = from + (to - from) * rng:NextNumber() ^ 1.4
	end
	table.sort(at)
	-- each new bot votes what they want now; one that voted before and no longer agrees changes its
	-- vote, one at a time, every second or so (never the whole lot at once: that looks fake)
	task.spawn(function()
		local nextSwitch = 0
		while session == s do
			local now = workspace:GetServerTimeNow()
			local lead, against = wanted(s, voters())
			local changed = false
			if lead == nil then
				if next(s.cast) then
					table.clear(s.cast)
					changed = true
				end
			elseif s.shown < bots and now >= at[s.shown + 1] then
				s.shown += 1
				s.cast[s.shown] = if s.dissent[s.shown] then against :: string else lead
				changed = true
			elseif now >= nextSwitch then
				for i = 1, s.shown do
					local want = if s.dissent[i] then against :: string else lead
					if s.cast[i] ~= want then
						s.cast[i] = want
						changed = true
						nextSwitch = now + rng:NextNumber(0.5, 1.3)
						break
					end
				end
			end
			if changed then
				publish()
			end
			task.wait(0.1)
		end
	end)
	log:debug("bots voting", { bots = bots, odd = odd, upset = s.upset })
end

-- tonight's map from the votes of `players` (the round's) and the bots', set as the workspace's
-- "TourMap"; the votes are cleared
function MapVote.decide(players: { Player }): string
	local s = session
	if s then
		-- every bot has had its say, and come round to what it wants (START NIGHT NOW in Studio
		-- cuts the time short)
		local lead, against = wanted(s, players)
		table.clear(s.cast)
		if lead then
			for i = 1, botCount(#players) do
				s.cast[i] = if s.dissent[i] then against :: string else lead
			end
		end
	end
	local n: { [string]: number } = botVotes()
	for _, p in players do
		local v = votes[p]
		if v then
			n[v] = (n[v] or 0) + 1
		end
	end
	local best, top = {}, -1
	for _, m in OPEN do
		local k = n[m.name] or 0
		if k > top then
			best, top = { m.name }, k
		elseif k == top then
			table.insert(best, m.name)
		end
	end
	local won = best[rng:NextInteger(1, #best)]
	session = nil
	for p in votes do
		p:SetAttribute("MapVote", nil)
	end
	table.clear(votes)
	publish()
	workspace:SetAttribute("TourMap", won)
	log:info("map chosen", { map = won, votes = top, tied = #best, players = #players })
	return won
end

function MapVote.init() end

function MapVote.start()
	publish()
	Players.PlayerRemoving:Connect(function(p)
		votes[p] = nil
		publish()
	end)
	local function onState()
		-- (Rounds sets RoundEndsAt just after RoundState)
		task.defer(function()
			local state = workspace:GetAttribute("RoundState")
			if state == "Intermission" then
				local endsAt = workspace:GetAttribute("RoundEndsAt")
				openSession(
					if type(endsAt) == "number" then endsAt else workspace:GetServerTimeNow() + 12
				)
			elseif state ~= "Playing" and session then
				-- (back to waiting for players: the bots' votes go)
				session = nil
				publish()
			end
		end)
	end
	workspace:GetAttributeChangedSignal("RoundState"):Connect(onState)
	onState()
	Net.listen("VoteMap", function(player: Player, name: any)
		if type(name) ~= "string" or player:GetAttribute("InRound") == true then
			return
		end
		for _, m in OPEN do
			if m.name == name then
				votes[player] = name
				player:SetAttribute("MapVote", name)
				publish()
				return
			end
		end
	end)
end

return MapVote
