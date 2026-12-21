--!strict
-- Night/crew  (server)  Skullduggery
--
-- THE CREW BONUS (config/Night.Crew): a friend who joins from your invite gives you both x2 tour
-- pay for the next tours, and you a gift of doubloons; every milestone of friends brought, a prize
-- (config/Night.Crew.milestones: a hat, doubloons or a murderer boost), each claimed once ever.
--   * a REFERRED JOIN is Player:GetJoinData().ReferredByPlayerId (Roblox's Friend Referral
--     System: set when someone joins from a friend's invite link or prompt); counted once, ever,
--     per joining player (their profile's Crew.Counted)
--   * the inviter is paid at once if they're in this server, or else the next time they come in
--     (a DataStore of what's owed, "CrewOwed", keyed by user id)
--   * the bonus lives in the profile (Crew.Tours) and on the "CrewTours" attribute:
--     controllers/RoundHud shows it under the murderer chance; the milestones paid in Crew.Claimed
--     (a hat's is the hat itself: Wardrobe.give says no to one you have)
--   * Crew.spent(player) after every tour they finished counts one down

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.config.Night)
local Cosmetics = require(ReplicatedStorage.Shared.config.Cosmetics)
local Boost = require(script.Parent.boost)
local Data = require(script.Parent.Parent.Data)
local Wardrobe = require(script.Parent.Parent.Wardrobe)
local Analytics = require(script.Parent.Parent.Analytics) :: any
local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Crew")

local Crew = {}

-- (not in Studio: Studio plays on a throwaway save, and taking what friends owe you into it lost
-- the real count, the pre-launch check, 2026-12-19)
local owedStore: DataStore? = nil
if not RunService:IsStudio() then
	pcall(function()
		owedStore = DataStoreService:GetDataStore("CrewOwed")
	end)
end

local function show(player: Player)
	local d = Data.get(player)
	player:SetAttribute("CrewTours", if d and d.Crew.Tours > 0 then d.Crew.Tours else nil)
	player:SetAttribute("CrewBrought", if d then d.Crew.Brought else 0)
end

-- every milestone reached (config/Night.Crew.milestones) not yet paid: a hat given and worn,
-- doubloons, or a murderer boost (Night/boost, x5 your chance till you're drawn); each once ever.
-- The screen names it (controllers/RoundHud, "CrewPrize").
local function prizes(player: Player)
	local d = Data.get(player)
	if d == nil then
		return
	end
	d.Crew.Claimed = d.Crew.Claimed or {}
	for _, m in Config.Crew.milestones do
		local key = tostring(m.friends)
		if d.Crew.Brought < m.friends or d.Crew.Claimed[key] then
			continue
		end
		local said: string? = nil
		if m.kind and m.id then
			if Wardrobe.give(player, m.kind, m.id) then
				local item = Cosmetics.find(m.kind, m.id)
				said = "THE " .. (if item then item.name else m.id)
			end
		elseif m.doubloons then
			d.Doubloons += m.doubloons
			player:SetAttribute("Doubloons", d.Doubloons)
			Analytics.earn(player, m.doubloons, "Invite", "milestone")
			said = string.format("+%d DOUBLOONS", m.doubloons)
		elseif m.boost then
			for _ = 1, m.boost do
				Boost.give(d)
			end
			Boost.show(player)
			said = "A MURDER BOOST"
		end
		d.Crew.Claimed[key] = true
		Data.push(player)
		if said then
			player:SetAttribute("CrewPrize", nil)
			player:SetAttribute("CrewPrize", said)
		end
		log:info("crew milestone", { player = player.Name, friends = m.friends, prize = said })
	end
end

-- give `player` the bonus (and the gift, if they brought the friend)
local function grant(player: Player, brought: number)
	local d = Data.get(player)
	if d == nil then
		return
	end
	local C = Config.Crew
	d.Crew.Tours = math.max(d.Crew.Tours, C.tours)
	if brought > 0 then
		local paid = math.min(brought, math.max(C.maxBrought - d.Crew.Brought, 0))
		d.Crew.Brought += brought
		if paid > 0 then
			d.Doubloons += paid * C.gift
			player:SetAttribute("Doubloons", d.Doubloons)
			Analytics.earn(player, paid * C.gift, "Invite", "friend joined")
		end
		player:SetAttribute("CrewGift", paid * C.gift) -- (the screen says thanks: controllers/RoundHud)
	end
	Data.push(player)
	show(player)
	prizes(player)
	log:info("crew bonus", { player = player.Name, brought = brought })
end

-- what's owed to `userId` from friends who joined while they were away: taken (set to 0)
local function takeOwed(userId: number): number
	local store = owedStore
	if store == nil then
		return 0
	end
	local got = 0
	local ok, err = pcall(function()
		store:UpdateAsync(tostring(userId), function(old: any)
			got = if type(old) == "number" then old else 0
			return if got > 0 then 0 else nil
		end)
	end)
	if not ok then
		log:warn("owed read failed", { err = tostring(err) })
		return 0
	end
	return got
end

local function owe(userId: number, n: number?)
	local store = owedStore
	if store == nil then
		return
	end
	local ok, err = pcall(function()
		-- (the user id with it, for Roblox's right-to-erasure requests)
		store:UpdateAsync(tostring(userId), function(old: any)
			return (if type(old) == "number" then old else 0) + (n or 1), { userId }
		end)
	end)
	if not ok then
		log:warn("owed write failed", { err = tostring(err) })
	end
end

local function loaded(player: Player)
	local d = Data.get(player)
	if d == nil then
		return
	end
	show(player)
	prizes(player) -- (friends brought before the milestones came in, 2026-12-16)
	-- friends who joined from your invite while you were away
	task.spawn(function()
		local n = takeOwed(player.UserId)
		if n > 0 then
			if player.Parent and Data.get(player) then
				grant(player, n)
			else
				owe(player.UserId, n) -- (gone before it was paid: kept for next time)
			end
		end
	end)
	-- did you join from a friend's invite
	if d.Crew.Counted then
		return
	end
	local ok, join = pcall(function()
		return player:GetJoinData()
	end)
	local by = if ok and type(join) == "table" then join.ReferredByPlayerId else nil
	if type(by) ~= "number" or by <= 0 or by == player.UserId then
		return
	end
	d.Crew.Counted = true
	grant(player, 0)
	Analytics.event(player, "JoinedFromInvite")
	local inviter = Players:GetPlayerByUserId(by)
	if inviter and Data.get(inviter) then
		Analytics.step(inviter, "Invite", "Friend joined")
		Analytics.event(inviter, "FriendJoined")
		grant(inviter, 1)
	else
		task.spawn(owe, by)
	end
end

-- the bonus's multiplier for `what` ("doubloons"): 1 without it
function Crew.boost(player: Player?, what: string): number
	if player == nil or what ~= "doubloons" then
		return 1
	end
	local t = player:GetAttribute("CrewTours")
	if type(t) ~= "number" or t <= 0 then
		return 1
	end
	return Config.Crew.doubloons
end

-- a tour they finished with the bonus: one fewer left
function Crew.spent(player: Player)
	local d = Data.get(player)
	if d and d.Crew.Tours > 0 then
		d.Crew.Tours -= 1
		Data.push(player)
		show(player)
	end
end

function Crew.start()
	Data.onLoaded(loaded)
end

return Crew
