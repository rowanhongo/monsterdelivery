--!strict
-- Babydex  (server service)
--
-- OWNS: the Babydex, the book of special combos (shared/config/Workshop .Dex). Build a baby
--   that matches a combo's rows (other rows can be anything) and it's yours for good: saved
--   in the profile (Babydex), told to the client (BabydexFound) with a Notice. Each milestone
--   share found (DexMilestones) pays its stars once (DexPaid).
--   Client asks GetBabydex() -> { Ok, Found = { id }, Paid = { index } }.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.config.Workshop)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)

local Data = require(script.Parent.Data) :: any

local log = Logger.new("Babydex")

local Babydex = {}

local function found(data: any): number
	local n = 0
	for _ in data.Babydex do
		n += 1
	end
	return n
end

-- a solo build was made with this look (Workshop)
function Babydex.record(player: Player, look: any)
	local data = Data.get(player)
	if data == nil then
		return
	end
	for _, id in Config.dexMatches(look) do
		if not data.Babydex[id] then
			data.Babydex[id] = true
			Net.fireClient("BabydexFound", player, id)
			log:info("found", { player = player.UserId, id = id })
		end
	end
	local share = found(data) / #Config.Dex
	for i, m in Config.DexMilestones do
		if share >= m.At - 1e-6 and not data.DexPaid[tostring(i)] then
			data.DexPaid[tostring(i)] = true
			local Session = require(script.Parent.Session) :: any
			Session.addTips(player, m.Gems)
			Net.fireClient(
				"Notice",
				player,
				string.format("Babydex %d%%! +%d gems", math.floor(m.At * 100), m.Gems)
			)
		end
	end
end

function Babydex.init()
	Net.handle("GetBabydex", function(player)
		local data = Data.get(player)
		if data == nil then
			return { Ok = false, Reason = "NotLoaded" }
		end
		local list, paid = {}, {}
		for id in data.Babydex do
			table.insert(list, id)
		end
		for k in data.DexPaid do
			table.insert(paid, tonumber(k))
		end
		return { Ok = true, Found = list, Paid = paid }
	end)
end

function Babydex.start() end

return Babydex
