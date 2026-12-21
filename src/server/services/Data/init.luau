--!strict
-- Data  (server service)
--
-- OWNS: every player's persistent data. NOTHING else touches ProfileStore directly --
-- systems call the methods below. Adapted from Anime Nexus's ProfileService, with that
-- game's characters, locks and currencies removed.
--
-- Why session locking: if a player's data is live on two servers at once, one can save
-- stale state -- data loss and item duplication. Tips are bought with Robux (Tips packs),
-- so that is a direct monetisation exploit. ProfileStore holds a lock per key; only the
-- holding server may write.
--
-- LOAD ORDER per player: StartSessionAsync -> AddUserId (GDPR) -> Reconcile (fills new
-- template fields) -> migrations (changes Reconcile cannot do) -> onLoaded listeners ->
-- the client snapshot push (replicator.luau).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Logger = require(ReplicatedStorage.Shared.util.Logger)
local ProfileStore = require(ServerScriptService.ServerPackages.ProfileStore)
local ProfileTypes = require(ReplicatedStorage.Shared.types.Profile)
local migrations = require(script.migrations)
local replicator = require(script.replicator)
local template = require(script.template)

type ProfileData = ProfileTypes.ProfileData

-- ProfileStore's types are generic over the template; `any` at this one boundary keeps
-- the rest of the file strictly typed.
type Profile = any

local log = Logger.new("Data")

local Data = {}

local STORE_NAME = "PlayerData_v1"

-- Processed PurchaseIds, so a receipt can never grant twice. A rolling window keeps the
-- list from growing toward the 4 MB key cap.
local MAX_PURCHASE_IDS = 100

local store: any = nil
local profiles: { [Player]: Profile } = {}
local loadedCallbacks: { (player: Player, data: ProfileData) -> () } = {}
local initialised = false

-- A profile whose session has ended must never be written to -- those writes are silently
-- discarded, which is how "my purchase vanished" bugs happen.
local function getActiveData(player: Player): ProfileData?
	local profile = profiles[player]
	if profile == nil or not profile:IsActive() then
		return nil
	end
	return profile.Data
end

local function onPlayerAdded(player: Player)
	-- `Cancel` lets ProfileStore give up if the player leaves while we are still waiting,
	-- so we never hold a lock for someone who is already gone.
	-- (Studio plays on ProfileStore's Mock: a throwaway save that starts empty and is never
	-- written, so testing can't touch a real save, yours included. Till 2026-12-10 Studio
	-- emptied the REAL profile to play as a new player, and saved that.)
	local from = if RunService:IsStudio() then store.Mock else store
	local profile = from:StartSessionAsync(`{player.UserId}`, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})

	if profile == nil then
		-- No lock (another server holds it, or DataStores are down). Playing without
		-- persistence would lose whatever they earn, so kick.
		log:warn("session not started; kicking", { player = player.Name })
		player:Kick("Could not load your data. Please rejoin.")
		return
	end

	profile:AddUserId(player.UserId)
	profile:Reconcile()

	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		if player.Parent == Players then
			player:Kick("Your data session was ended. Please rejoin.")
		end
	end)

	if player.Parent ~= Players then
		profile:EndSession()
		return
	end

	local data = profile.Data :: ProfileData
	local fromVersion = data.SchemaVersion
	-- (a migration that throws must not leave the save locked with nobody holding it: end the
	-- session, unchanged steps re-run next time, SchemaVersion only moves on a step's success)
	local migrated, migrateErr = pcall(migrations.run, data)
	if not migrated then
		log:error("migration failed", { player = player.Name, err = tostring(migrateErr) })
		profile:EndSession()
		player:Kick("Could not load your data. Please rejoin.")
		return
	end
	if data.SchemaVersion ~= fromVersion then
		log:info("profile migrated", {
			player = player.Name,
			from = fromVersion,
			to = data.SchemaVersion,
		})
	end

	profiles[player] = profile
	log:debug("profile loaded", { player = player.Name })

	for _, callback in loadedCallbacks do
		-- One bad listener must not stop the others.
		local ok, err = pcall(callback, player, data)
		if not ok then
			log:error("loaded callback errored", { player = player.Name, err = tostring(err) })
		end
	end
end

local function onPlayerRemoving(player: Player)
	local profile = profiles[player]
	if profile ~= nil then
		profile:EndSession()
	end
end

--------------------------------------------------------------------------------
-- lifecycle
--------------------------------------------------------------------------------

function Data.init()
	assert(not initialised, "[Data] init() called twice")
	assert(RunService:IsServer(), "[Data] server only")
	initialised = true

	store = ProfileStore.New(STORE_NAME, template)
	replicator.init(Data)
end

-- Players are connected in start(), not init(): every other service registers its
-- onLoaded listener during its own init(), and all of those must be in place before the
-- first profile can finish loading.
function Data.start()
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	-- No BindToClose: ProfileStore ends sessions itself on shutdown.
end

--------------------------------------------------------------------------------
-- API
--------------------------------------------------------------------------------

-- Runs when a player's data becomes available. Returns a disconnect function.
function Data.onLoaded(callback: (player: Player, data: ProfileData) -> ()): () -> ()
	table.insert(loadedCallbacks, callback)
	return function()
		local index = table.find(loadedCallbacks, callback)
		if index then
			table.remove(loadedCallbacks, index)
		end
	end
end

function Data.isLoaded(player: Player): boolean
	return getActiveData(player) ~= nil
end

-- The live data table, or nil when the player has no active session. Services mutate it
-- only through their own validated methods, then call Data.push(player).
function Data.get(player: Player): ProfileData?
	return getActiveData(player)
end

-- Sends the owner a fresh client snapshot. Call after any change they should see.
function Data.push(player: Player)
	replicator.push(player)
end

-- Receipt idempotency, in the order Roblox requires: check unprocessed -> grant in
-- memory -> record the id -> return PurchaseGranted.
function Data.hasProcessedPurchase(player: Player, purchaseId: string): boolean
	local data = getActiveData(player)
	return data ~= nil and table.find(data.PurchaseIds, purchaseId) ~= nil
end

-- Saves now and waits till the save holding `purchaseId` is written (ProfileStore's own
-- purchase pattern): only then may a receipt say PurchaseGranted, or a server going down
-- between the grant and the next autosave would lose what they paid for.
function Data.confirmPurchase(player: Player, purchaseId: string): boolean
	local profile = profiles[player]
	local function saved(): boolean
		local last = profile and profile.LastSavedData
		return last ~= nil
			and type(last.PurchaseIds) == "table"
			and table.find(last.PurchaseIds, purchaseId) ~= nil
	end
	local from = os.clock()
	while profile ~= nil and profile:IsActive() and os.clock() - from < 20 do
		if saved() then
			return true
		end
		profile:Save()
		local done = false
		local c = profile.OnAfterSave:Connect(function()
			done = true
		end)
		local waited = os.clock()
		while not done and os.clock() - waited < 6 and profile:IsActive() do
			task.wait(0.1)
		end
		c:Disconnect()
	end
	return saved()
end

function Data.recordPurchase(player: Player, purchaseId: string): boolean
	local data = getActiveData(player)
	if data == nil then
		return false
	end
	table.insert(data.PurchaseIds, purchaseId)
	while #data.PurchaseIds > MAX_PURCHASE_IDS do
		table.remove(data.PurchaseIds, 1)
	end
	return true
end

return Data
