--!strict
-- Matchmaking  (server service)  Skullduggery
--
-- OWNS: TELLING ROBLOX'S MATCHMAKER WHICH SERVERS ARE ABOUT TO START A TOUR (the user,
--   2026-12-20: "ideally, several people, and the game is about to start. Those are the ones we
--   now want to fill. Then as more people join, we remove the bots"; and "we don't want to be
--   creating bot servers"). Someone who presses Play should land where a tour is about to start,
--   not in the lobby of one that has just begun (up to 8 minutes of waiting).
-- HOW: Roblox's Custom Matchmaking (create.roblox.com/docs/matchmaking) scores every running
--   server for each joining player and puts them in the best one. This sets one SERVER ATTRIBUTE,
--   "TourSoon" (boolean, MatchmakingService:SetServerAttribute), true while the next tour is close
--   enough that someone joining now lands in time for it. A custom signal in the Creator Hub
--   (server categorical, compare to the constant true) gives such a server extra weight; Roblox's
--   own Occupancy signal already prefers the fuller one of those (bots aren't players, so it counts
--   people only), and Friends outweighs both, so friends still land together. The settings are in
--   docs/skeleton/murder-tour.md (2026-12-20). The attribute does nothing until the Creator Hub has
--   it (Configurations > Custom matchmaking > Attributes): till then the set fails, once, quietly.
--   No new servers are made and nobody is teleported: this only steers who goes where.
--   The bots step aside by themselves: a tour takes as many bots as it needs to reach
--   config/Night.Bots.fill with the players there when it starts (services/Rounds), so every
--   player the matchmaker sends in is one bot fewer.
--   "TourSoon" is also on workspace, to see it in Studio.
-- WHEN IS A TOUR "SOON": the next one starts in roughly two minutes or less, and a player joining
--   now (loading in takes about LAND seconds) gets there before it does:
--     * Waiting: nobody has landed yet, so a tour starts as soon as someone does
--     * Intermission, with at least LAND seconds of the countdown left
--     * Ending: the moment after a tour, before everyone comes back
--     * Playing, once the tour is over (its result card) or on its last stop: with LAST_STOP or
--       fewer guests alive the murderer wins or is caught at this stop (each stop takes one by the
--       knife and usually one by the revolvers, and the murderer wins at one innocent left)

local MatchmakingService = game:GetService("MatchmakingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Matchmaking")

local Matchmaking = {}

local ATTRIBUTE = "TourSoon"
local LAND = 8 -- seconds of countdown a joining player needs to load in and land
local LAST_STOP = 4 -- guests alive (the murderer among them) on a tour's last stop

local function soon(): boolean
	local state = workspace:GetAttribute("RoundState")
	if state == "Waiting" or state == "Ending" then
		return true
	elseif state == "Intermission" then
		local ends = workspace:GetAttribute("RoundEndsAt")
		return type(ends) == "number" and ends - workspace:GetServerTimeNow() >= LAND
	elseif state == "Playing" then
		if workspace:GetAttribute("NightPhase") == "Over" then
			return true
		end
		local living = workspace:GetAttribute("NightLiving")
		return type(living) == "number" and living > 0 and living <= LAST_STOP
	end
	return false
end

function Matchmaking.init() end

function Matchmaking.start()
	if RunService:IsStudio() then
		-- (Studio has no Creator Hub schema: this stands in for it)
		pcall(function()
			MatchmakingService:InitializeServerAttributesForStudio({ [ATTRIBUTE] = false })
		end)
	end
	local shown: boolean? = nil
	local failed = false
	task.spawn(function()
		while true do
			local now = soon()
			if now ~= shown then
				shown = now
				workspace:SetAttribute(ATTRIBUTE, now)
				local ok, set, err = pcall(function()
					return MatchmakingService:SetServerAttribute(ATTRIBUTE, now)
				end)
				if not (ok and set) and not failed then
					-- (most likely the attribute isn't in the Creator Hub yet)
					failed = true
					log:warn(
						"server attribute not set",
						{ attribute = ATTRIBUTE, err = tostring(if ok then err else set) }
					)
				elseif ok and set then
					failed = false
				end
			end
			task.wait(1)
		end
	end)
	log:info("steering joins", { attribute = ATTRIBUTE })
end

return Matchmaking
