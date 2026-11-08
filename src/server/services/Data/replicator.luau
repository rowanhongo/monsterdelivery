--!strict
-- Data/replicator  (server-only)
--
-- Pushes a client-safe snapshot of a player's profile to them. Adapted from Anime Nexus's
-- ProfileReplicator, folded under Data because it has no other owner here.
--
-- FAIL CLOSED: the snapshot is an explicit field list. A new saved field stays invisible
-- to the client until it is deliberately added here. (PurchaseIds, for one, never go.)
--
-- Push AND pull: the server pushes when the profile loads, and the client also asks
-- (GetProfile), because the push can land before the client is listening.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.net)
local ProfileTypes = require(ReplicatedStorage.Shared.types.Profile)

type ProfileData = ProfileTypes.ProfileData
type ClientProfile = ProfileTypes.ClientProfile

-- How long a client's GetProfile may wait for the profile to load (session locks can
-- take several seconds).
local PROFILE_WAIT_SECONDS = 30

type DataApi = {
	get: (player: Player) -> ProfileData?,
	onLoaded: (callback: (player: Player, data: ProfileData) -> ()) -> () -> (),
}

local replicator = {}

local dataApi: DataApi? = nil

local function toClientProfile(data: ProfileData): ClientProfile
	return {
		Tips = data.Tips,
		Rebirths = data.Rebirths,
		Cocoons = data.Cocoons,
		Incubators = data.Incubators,
		Crib = data.Crib,
		SpeedUps = data.SpeedUps,
		Islands = data.Islands,
		Houses = data.Houses,
		BigDeliveryDone = data.BigDeliveryDone,
		Routes = data.Routes,
		Stats = data.Stats,
		DaysWorked = data.DaysWorked,
		Locker = data.Locker,
		Jobs = data.Jobs,
		Gear = data.Gear,
		BabyBook = data.BabyBook,
		BookPagesClaimed = data.BookPagesClaimed,
		Patches = data.Patches,
		Timed = data.Timed,
		Inventory = data.Inventory,
		Tutorial = data.Tutorial,
		AudioSettings = data.AudioSettings,
		KeyBindings = data.KeyBindings,
	}
end

function replicator.init(api: DataApi)
	dataApi = api

	Net.handle("GetProfile", function(player: Player)
		local deadline = os.clock() + PROFILE_WAIT_SECONDS
		local data = api.get(player)
		while data == nil and os.clock() < deadline and player.Parent ~= nil do
			task.wait(0.25)
			data = api.get(player)
		end
		if data == nil then
			return { Ok = false, Reason = "NotLoaded" }
		end
		return { Ok = true, Profile = toClientProfile(data) }
	end)

	-- DEFERRED so the push carries any grants other onLoaded listeners make on join
	-- (Days Worked, a daily Club cocoon) whatever order they registered in.
	api.onLoaded(function(player)
		task.defer(replicator.push, player)
	end)
end

function replicator.push(player: Player)
	if dataApi == nil then
		return
	end
	local data = dataApi.get(player)
	if data == nil then
		-- Not an error: the player may have left mid-request.
		return
	end
	Net.fireClient("ProfileUpdated", player, toClientProfile(data))
end

return replicator
