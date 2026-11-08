--!strict
-- Logger
--
-- Scoped, structured logging. Every system creates one:
--
--     local log = Logger.new("CocoonShop")
--     log:info("cocoon bought", { player = player.Name, cocoon = "town_rare" })
--     log:warn("buy refused", { player = player.Name, reason = "NotEnoughTips" })
--
-- Output:
--     [S:CocoonShop] cocoon bought  cocoon=town_rare player=345kazekane
--
-- WHY THIS EXISTS RATHER THAN print()
--
-- Roblox gives you one Output window shared by every script in the game, and by the
-- engine itself. Without a consistent shape you cannot filter it, and a bug reported as
-- "it just stopped working" is unanswerable. Three things make logs useful:
--
--   * A SCOPE, so you can filter Output to one system.
--   * A LEVEL, so warnings and errors stand out from chatter.
--   * STRUCTURED CONTEXT, so a line carries the values you need instead of prose you
--     have to reverse-engineer. `reason=NotEnoughTips` is answerable; "something went wrong"
--     is not.
--
-- Rule for this codebase: log at boundaries and on EVERY refusal path. A rejected
-- request that logs nothing is indistinguishable from one that never arrived.

local RunService = game:GetService("RunService")

local Logger = {}
Logger.__index = Logger

export type Context = { [string]: any }

export type Logger = typeof(setmetatable(
	{} :: {
		scope: string,
	},
	Logger
))

-- Debug lines are noise in production and detail in development. Gated on Studio so
-- there is no flag to remember to flip: the environment decides. (Anime Nexus also
-- enabled debug on a published dev place; add that here once a dev place exists.)
local debugEnabled = RunService:IsStudio()

-- Prefix so server and client lines are distinguishable at a glance. Roblox tags them
-- in Studio's Output, but not in server logs or a published client.
local side = if RunService:IsServer() then "S" else "C"

--------------------------------------------------------------------------------

-- Renders context as `key=value` pairs, sorted so the same call always produces the
-- same column order -- unsorted output is far harder to scan down.
local function formatContext(context: Context?): string
	if context == nil then
		return ""
	end

	local keys = {}
	for key in context do
		table.insert(keys, key)
	end
	if #keys == 0 then
		return ""
	end
	table.sort(keys)

	local parts = {}
	for _, key in keys do
		local value = context[key]
		local rendered: string
		if type(value) == "string" then
			-- Quote only when a space would break the key=value scan.
			rendered = if string.find(value, "%s") then `"{value}"` else value
		elseif type(value) == "number" then
			-- Trim pointless decimals: 2 rather than 2.0, but 2.15 kept.
			rendered = if value % 1 == 0
				then tostring(math.floor(value))
				else string.format("%.4g", value)
		elseif type(value) == "table" then
			-- Deliberately shallow. A logger that walks tables will eventually be handed
			-- a cyclic one and hang the server.
			rendered = "<table>"
		else
			rendered = tostring(value)
		end
		table.insert(parts, `{key}={rendered}`)
	end

	return "  " .. table.concat(parts, " ")
end

local function line(scope: string, level: string, message: string, context: Context?): string
	return `[{side}:{scope}] {level}{message}{formatContext(context)}`
end

--------------------------------------------------------------------------------

function Logger.new(scope: string): Logger
	assert(type(scope) == "string" and scope ~= "", "[Logger] scope must be a non-empty string")
	return setmetatable({ scope = scope }, Logger)
end

-- Detail useful while developing. Silent outside Studio.
function Logger.debug(self: Logger, message: string, context: Context?)
	if debugEnabled then
		print(line(self.scope, "", message, context))
	end
end

-- Normal, noteworthy events: a system started, a purchase completed.
function Logger.info(self: Logger, message: string, context: Context?)
	print(line(self.scope, "", message, context))
end

-- Something went wrong but the game continues. Refused requests, failed validation,
-- degraded fallbacks. This is the level most bugs are diagnosed from.
function Logger.warn(self: Logger, message: string, context: Context?)
	warn(line(self.scope, "WARN ", message, context))
end

-- Something is broken and a player is probably affected. Still does not throw --
-- use :fatal() when execution genuinely must not continue.
function Logger.error(self: Logger, message: string, context: Context?)
	warn(line(self.scope, "ERROR ", message, context))
end

-- Unrecoverable. Throws, with the traceback pointing at the caller rather than here.
function Logger.fatal(self: Logger, message: string, context: Context?): never
	error(line(self.scope, "FATAL ", message, context), 2)
end

return Logger
