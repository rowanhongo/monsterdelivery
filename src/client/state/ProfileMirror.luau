--!strict
-- ProfileMirror  (client-only)
--
-- The client's read-only copy of the player's own profile. Copied from Anime Nexus and
-- trimmed to this game's fields.
--
-- MIRROR, NOT SOURCE OF TRUTH. The server owns the real profile; this is a cached picture
-- of it, kept fresh by ProfileUpdated pushes. UI reads this so it can render instantly;
-- every ACTION still goes to the server and the result comes back as a new push. Never
-- write to it locally to make the UI feel snappier -- with currency, a number the server
-- then refuses is the kind of bug people report as theft.
--
-- THE JOIN RACE: the server pushes the profile once when it loads, which can arrive
-- before this client is listening. So the client also ASKS (GetProfile) a few times until
-- something has arrived. `waitForReady()` blocks until the first copy lands.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)
local ProfileTypes = require(ReplicatedStorage.Shared.types.Profile)

export type ClientProfile = ProfileTypes.ClientProfile

local log = Logger.new("ProfileMirror")

local ProfileMirror = {}

local current: ClientProfile? = nil
local listeners: { (profile: ClientProfile) -> () } = {}
local readyEvent = Instance.new("BindableEvent")
local initialised = false

local PULL_ATTEMPTS = 6
local PULL_RETRY_SECONDS = 3

local function apply(profile: ClientProfile)
	local isFirst = current == nil
	current = profile

	for _, listener in listeners do
		-- One bad listener must not stop the others, or a UI bug becomes a data bug.
		local ok, err = pcall(listener, profile)
		if not ok then
			log:error("listener errored", { err = tostring(err) })
		end
	end

	if isFirst then
		readyEvent:Fire()
	end
end

function ProfileMirror.init()
	assert(not initialised, "[ProfileMirror] init() called twice")
	assert(RunService:IsClient(), "[ProfileMirror] client only")
	initialised = true

	Net.on("ProfileUpdated", apply)

	task.spawn(function()
		for _ = 1, PULL_ATTEMPTS do
			if current ~= nil then
				return
			end
			local response = Net.invoke("GetProfile")
			if current ~= nil then
				return
			end
			if response.Ok == true and response.Profile ~= nil then
				apply(response.Profile :: ClientProfile)
				return
			end
			log:warn("profile pull failed; will retry", { reason = tostring(response.Reason) })
			task.wait(PULL_RETRY_SECONDS)
		end
		log:error("no profile after every pull attempt")
	end)
end

-- The current profile, or nil before the first one arrives.
function ProfileMirror.get(): ClientProfile?
	return current
end

function ProfileMirror.isReady(): boolean
	return current ~= nil
end

-- Yields until the first profile arrives. Returns nil on timeout, which callers must
-- handle rather than render an empty screen.
function ProfileMirror.waitForReady(timeoutSeconds: number?): ClientProfile?
	if current ~= nil then
		return current
	end

	local timeout = timeoutSeconds or 30
	task.delay(timeout, function()
		if current == nil then
			readyEvent:Fire()
		end
	end)

	readyEvent.Event:Wait()
	if current == nil then
		log:error("timed out waiting for profile", { timeout = timeout })
	end
	return current
end

-- Subscribe to every update. Fires immediately with the current profile if one has
-- already arrived. Returns a disconnect function.
function ProfileMirror.observe(listener: (profile: ClientProfile) -> ()): () -> ()
	table.insert(listeners, listener)

	if current ~= nil then
		local ok, err = pcall(listener, current)
		if not ok then
			log:error("listener errored on immediate call", { err = tostring(err) })
		end
	end

	return function()
		local index = table.find(listeners, listener)
		if index then
			table.remove(listeners, index)
		end
	end
end

function ProfileMirror.getTips(): number
	return if current then current.Tips else 0
end

-- Saved key overrides, action name -> KeyCode name. Empty before the profile arrives.
function ProfileMirror.getKeyBindings(): { [string]: string }
	return if current then current.KeyBindings else {}
end

-- Saved audio mix, 0..1 per bus. Full volume before the profile arrives (the template
-- default), so the first moments of a join sound like a player who never moved a slider.
function ProfileMirror.getAudioSettings(): { Music: number, Sfx: number }
	local saved = if current then current.AudioSettings else nil
	if type(saved) ~= "table" then
		return { Music = 1, Sfx = 1 }
	end
	return { Music = tonumber(saved.Music) or 1, Sfx = tonumber(saved.Sfx) or 1 }
end

return ProfileMirror
