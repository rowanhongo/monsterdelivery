--!strict
-- Policy  (server service)
--
-- OWNS: each player's Roblox policy answers (PolicyService), cached once per session.
-- Adapted from Anime Nexus's PolicyCheck, which cached only content sharing.
--
-- What this game gates on it:
--   * ArePaidRandomItemsRestricted       -> hide Mystery Parcels (paid random items) and
--                                           refuse to sell them
--   * IsEligibleToPurchaseSubscription   -> hide the Delivery Club offer
--   * IsPaidItemTradingAllowed           -> recorded for completeness; the game has no
--                                           trading at all, gifting only
--
-- WHY CACHED: the call yields and is rate-limited, and a policy does not change
-- mid-session. WHY FAILURE MEANS THE RESTRICTIVE ANSWER: if the lookup fails we do not
-- know, and "unknown" must never turn into a policy breach. Failing closed costs a player
-- a shop item until they rejoin; failing open is a moderation risk for the experience.
--
-- https://create.roblox.com/docs/reference/engine/classes/PolicyService

local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)

local log = Logger.new("Policy")

local Policy = {}

local MAX_ATTEMPTS = 3
local RETRY_DELAY = 2

-- nil until resolved; every reader treats nil as the restrictive answer.
type Entry = {
	PaidRandomItemsRestricted: boolean?,
	SubscriptionEligible: boolean?,
	PaidItemTradingAllowed: boolean?,
	Resolved: boolean,
}

local cache: { [Player]: Entry } = {}
local initialised = false

local function readBool(info: any, field: string): boolean?
	local value = info[field]
	return if type(value) == "boolean" then value else nil
end

local function fetch(player: Player)
	for attempt = 1, MAX_ATTEMPTS do
		local ok, info = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)

		local entry = cache[player]
		if entry == nil or player.Parent == nil then
			return
		end

		if ok and type(info) == "table" then
			entry.PaidRandomItemsRestricted = readBool(info, "ArePaidRandomItemsRestricted")
			entry.SubscriptionEligible = readBool(info, "IsEligibleToPurchaseSubscription")
			entry.PaidItemTradingAllowed = readBool(info, "IsPaidItemTradingAllowed")
			entry.Resolved = true
			log:debug("policy resolved", {
				player = player.Name,
				paidRandomRestricted = tostring(entry.PaidRandomItemsRestricted),
				subscriptionEligible = tostring(entry.SubscriptionEligible),
				attempts = attempt,
			})
			return
		end

		if attempt < MAX_ATTEMPTS then
			task.wait(RETRY_DELAY)
		else
			entry.Resolved = true
			log:warn("policy lookup failed; using restrictive defaults", {
				player = player.Name,
				attempts = attempt,
				err = tostring(info),
			})
		end
	end
end

local function track(player: Player)
	cache[player] = { Resolved = false }
	task.spawn(fetch, player)
end

-- TRUE unless proven false: Mystery Parcels stay hidden while the lookup is in flight,
-- if it failed, and for a player who has left.
function Policy.arePaidRandomItemsRestricted(player: Player): boolean
	local entry = cache[player]
	return entry == nil or entry.PaidRandomItemsRestricted ~= false
end

-- FALSE unless proven true.
function Policy.isSubscriptionEligible(player: Player): boolean
	local entry = cache[player]
	return entry ~= nil and entry.SubscriptionEligible == true
end

function Policy.isResolved(player: Player): boolean
	local entry = cache[player]
	return entry ~= nil and entry.Resolved
end

function Policy.init()
	assert(not initialised, "[Policy] init() called twice")
	assert(RunService:IsServer(), "[Policy] server only")
	initialised = true

	-- The client asks so it knows what to DRAW. Never a permission: every server path
	-- re-checks the cache, because a client could lie about its own policy.
	Net.handle("GetContentPolicy", function(player: Player)
		return {
			Ok = true,
			PaidRandomItemsRestricted = Policy.arePaidRandomItemsRestricted(player),
			SubscriptionEligible = Policy.isSubscriptionEligible(player),
			Resolved = Policy.isResolved(player),
		}
	end)
end

function Policy.start()
	for _, player in Players:GetPlayers() do
		track(player)
	end
	Players.PlayerAdded:Connect(track)
	Players.PlayerRemoving:Connect(function(player)
		cache[player] = nil
	end)
	log:debug("started")
end

return Policy
