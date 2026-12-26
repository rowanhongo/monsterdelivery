--!strict
-- Net
--
-- A thin typed wrapper over RemoteEvents and RemoteFunctions. Both sides require this
-- module; neither touches a remote instance directly.
--
-- Why a wrapper rather than raw remotes:
--   * Remotes are created from one shared definition list, so a typo is a boot error
--     rather than a call into the void.
--   * Handler errors are caught here, so a server stack trace never reaches a client.
--     Roblox propagates errors across a RemoteFunction, and a stack trace is a free map
--     of your codebase for anyone probing it.
--   * There is exactly one place to add logging, rate limiting or metrics later.
--
-- SECURITY POSTURE (Roblox's own guidance): assume every argument is fabricated. A
-- client can fire any remote, at any rate, with any arguments. Handlers here validate
-- the SHAPE; the services behind them validate the MEANING.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Definitions = require(script.definitions)

local log = Logger.new("Net")

local Net = {}

Net.Definitions = Definitions

local isServer = RunService:IsServer()
local folder: Folder? = nil

--------------------------------------------------------------------------------
-- setup
--------------------------------------------------------------------------------

-- Server: build every remote from the definition list.
-- Call once, early, before anything tries to bind a handler.
function Net.init()
	assert(isServer, "[Net] init() is server-only")
	assert(folder == nil, "[Net] init() called twice")

	local created = Instance.new("Folder")
	created.Name = Definitions.FOLDER_NAME

	for name, kind in Definitions.Remotes do
		local remote: Instance
		if kind == "Function" then
			remote = Instance.new("RemoteFunction")
		else
			remote = Instance.new("RemoteEvent")
		end
		remote.Name = name
		remote.Parent = created
	end

	-- Parent last, so the whole folder replicates as one unit. Parenting first and
	-- filling after would let a client observe a half-built folder.
	created.Parent = ReplicatedStorage
	folder = created

	local functionCount, eventCount = 0, 0
	for _, kind in Definitions.Remotes do
		if kind == "Function" then
			functionCount += 1
		else
			eventCount += 1
		end
	end
	log:info("remotes created", { functions = functionCount, events = eventCount })
end

local function getFolder(): Folder
	if folder == nil then
		if isServer then
			error("[Net] init() has not been called", 2)
		end
		-- Client: the folder arrives by replication, so waiting is correct rather than
		-- defensive. StreamingEnabled does not affect ReplicatedStorage, but timing
		-- still does -- a LocalScript can easily run before the folder lands.
		folder = ReplicatedStorage:WaitForChild(Definitions.FOLDER_NAME, 30) :: Folder
		if folder == nil then
			error("[Net] timed out waiting for the Net folder -- did the server call init()?", 2)
		end
	end
	return folder :: Folder
end

local function getRemote(name: string, expected: Definitions.Kind): Instance
	local kind = Definitions.Remotes[name]
	if kind == nil then
		error(`[Net] unknown remote "{name}" -- add it to definitions.luau`, 3)
	end
	if kind ~= expected then
		error(`[Net] "{name}" is a {kind}, not a {expected}`, 3)
	end

	local remote = getFolder():FindFirstChild(name)
	if remote == nil then
		error(`[Net] remote "{name}" is missing from the folder`, 3)
	end
	return remote
end

--------------------------------------------------------------------------------
-- server
--------------------------------------------------------------------------------

-- Refusals seen recently, for folding repeats into one log line (see `handle`).
local REFUSAL_LOG_WINDOW = 1
local refusals: { [string]: { At: number, Count: number } } = {}

-- NO FLOODING (2026-12-25): a cheat can fire a remote thousands of times a second to slow the server
-- for everyone. Each player may send MOST at once and PER_SECOND after that, all remotes together
-- (a player on every button at once sends about 10 a second); the rest are dropped unread.
local MOST, PER_SECOND = 120, 60
local spare: { [Player]: { n: number, at: number, told: boolean } } = {}
local function allowed(player: Player, name: string): boolean
	local now = os.clock()
	local s = spare[player]
	if s == nil then
		if player.Parent == nil then
			return false
		end
		s = { n = MOST, at = now, told = false }
		spare[player] = s
	end
	s.n = math.min(MOST, s.n + (now - s.at) * PER_SECOND)
	s.at = now
	if s.n < 1 then
		if not s.told then
			s.told = true
			log:warn("flooding, dropped", { player = player.Name, remote = name })
		end
		return false
	end
	s.n -= 1
	return true
end
if isServer then
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		spare[player] = nil
	end)
end

export type Response = { Ok: boolean, Reason: string?, [string]: any }

-- Binds a handler to a client -> server request.
--
-- The handler receives (player, ...) and returns a table. Errors are caught and
-- converted to a generic failure: the client learns the call failed, never why.
function Net.handle(name: string, handler: (player: Player, ...any) -> any)
	assert(isServer, "[Net] handle() is server-only")
	local remote = getRemote(name, "Function") :: RemoteFunction

	remote.OnServerInvoke = function(player: Player, ...)
		if not allowed(player, name) then
			return { Ok = false, Reason = "TooMany" }
		end
		local ok, result = pcall(handler, player, ...)

		if not ok then
			-- Full detail server-side; the client gets nothing useful. A stack trace is
			-- a free map of the codebase to anyone probing remotes.
			log:error("handler errored", {
				remote = name,
				player = player.Name,
				err = tostring(result),
			})
			return { Ok = false, Reason = "InternalError" }
		end

		-- Refusals are logged; successes are not. A rejected request that logs nothing
		-- is indistinguishable from one that never arrived, which is the single most
		-- common "it just doesn't work" report. Successes are the normal case and would
		-- drown the useful lines.
		if type(result) == "table" and result.Ok == false then
			-- ONE LINE PER SECOND per remote, player and reason: a held key that is refused 60 times a second is one finding, not
			-- sixty. The next line after the window says how many were folded in.
			local key = `{name}|{player.UserId}|{tostring(result.Reason)}`
			local now = os.clock()
			local seen = refusals[key]
			if seen == nil or now - seen.At >= REFUSAL_LOG_WINDOW then
				log:warn("request refused", {
					remote = name,
					player = player.Name,
					reason = tostring(result.Reason),
					folded = if seen ~= nil then seen.Count else nil,
				})
				refusals[key] = { At = now, Count = 0 }
			else
				seen.Count += 1
			end
		end

		return result
	end
end

-- Listens for a client -> server Event. Nothing is returned to the sender, and the
-- arguments are UNVALIDATED -- the callback must check every one, same as `handle`.
function Net.listen(name: string, callback: (player: Player, ...any) -> ()): RBXScriptConnection
	assert(isServer, "[Net] listen() is server-only")
	local remote = getRemote(name, "Event") :: RemoteEvent
	return remote.OnServerEvent:Connect(function(player: Player, ...)
		if allowed(player, name) then
			callback(player, ...)
		end
	end)
end

-- Server -> client push. Always an Event, never an invoke (see definitions.luau).
function Net.fireClient(name: string, player: Player, ...: any)
	assert(isServer, "[Net] fireClient() is server-only")
	local remote = getRemote(name, "Event") :: RemoteEvent
	remote:FireClient(player, ...)
end

function Net.fireAllClients(name: string, ...: any)
	assert(isServer, "[Net] fireAllClients() is server-only")
	local remote = getRemote(name, "Event") :: RemoteEvent
	remote:FireAllClients(...)
end

--------------------------------------------------------------------------------
-- client
--------------------------------------------------------------------------------

-- Client -> server request. Yields until the server replies.
--
-- Wrapped in pcall because a server-side failure would otherwise propagate as a client
-- error and break whatever UI made the call. Callers get a Response table either way,
-- so there is exactly one shape to handle.
function Net.invoke(name: string, ...: any): Response
	assert(not isServer, "[Net] invoke() is client-only")
	local remote = getRemote(name, "Function") :: RemoteFunction

	local ok, result = pcall(function(...)
		return remote:InvokeServer(...)
	end, ...)

	if not ok then
		log:error("invoke failed", { remote = name, err = tostring(result) })
		return { Ok = false, Reason = "NetworkError" }
	end
	if type(result) ~= "table" then
		log:error("malformed response", { remote = name, got = typeof(result) })
		return { Ok = false, Reason = "MalformedResponse" }
	end
	return result :: Response
end

-- Client -> server Event: fire and forget, nothing waits on an answer.
function Net.fire(name: string, ...: any)
	assert(not isServer, "[Net] fire() is client-only")
	local remote = getRemote(name, "Event") :: RemoteEvent
	remote:FireServer(...)
end

-- Listen for a server push.
function Net.on(name: string, callback: (...any) -> ()): RBXScriptConnection
	assert(not isServer, "[Net] on() is client-only")
	local remote = getRemote(name, "Event") :: RemoteEvent
	return remote.OnClientEvent:Connect(callback)
end

--------------------------------------------------------------------------------
-- shape validation helpers
--------------------------------------------------------------------------------

-- Client arguments arrive as whatever the client felt like sending. These check the
-- SHAPE so services behind them can assume basic types; the services still decide
-- whether the request is allowed.
--
-- Note Roblox's serialisation rules: functions become nil, metatables are stripped,
-- non-string table keys become strings. Never trust a table's structure either.

function Net.isString(value: any, maxLength: number?): boolean
	if type(value) ~= "string" then
		return false
	end
	-- An unbounded string is a cheap way to make the server allocate.
	return #value <= (maxLength or 128)
end

function Net.isBoolean(value: any): boolean
	return type(value) == "boolean"
end

-- A finite integer in [min, max]. NaN and inf fail (NaN fails every comparison, so it is
-- checked explicitly rather than trusted to fall out of the range test).
function Net.isInteger(value: any, min: number, max: number): boolean
	if type(value) ~= "number" or value ~= value or value % 1 ~= 0 then
		return false
	end
	return value >= min and value <= max
end

return Net
