--!strict
-- Rebirth  (server service)  (D81, docs/PROGRESSION_LOOP.md)
--
-- OWNS: rebirthing. Paid in STARS (config/Rebirths); resets your gems (Tips) to 0 and keeps
--   everything else. Each rebirth raises the box-slot cap (config/Rebirths SlotCap) and adds
--   Rebirths.TipsBonusPerRebirth to the gems a delivery pays (RouteRun reads Rebirth.bonus).
--   Attributes for the client: Rebirths, BoxCap.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = require(script.Parent.Data)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)
local RebirthConfig = require(ReplicatedStorage.Shared.config.Rebirths)
local Session = require(script.Parent.Session) :: any

local log = Logger.new("Rebirth")

local Rebirth = {}

-- most box slots you may own after `n` rebirths
function Rebirth.slotCap(n: number): number
	local entry = RebirthConfig.List[n]
	return if entry then entry.SlotCap else RebirthConfig.SlotCapAtStart
end

-- the gem multiplier for a delivery
function Rebirth.bonus(player: Player): number
	local data = Data.get(player)
	return 1 + (if data then data.Rebirths else 0) * RebirthConfig.TipsBonusPerRebirth
end

local function publish(player: Player, data: any)
	player:SetAttribute("Rebirths", data.Rebirths)
	player:SetAttribute("BoxCap", Rebirth.slotCap(data.Rebirths))
end

function Rebirth.init()
	Data.onLoaded(function(player, data)
		publish(player, data)
	end)
	Net.handle("Rebirth", function(player: Player)
		local data = Data.get(player)
		if data == nil then
			return { Ok = false, Reason = "NoData" }
		end
		local nextOne = RebirthConfig.List[data.Rebirths + 1]
		if nextOne == nil then
			return { Ok = false, Reason = "Max" }
		end
		if player:GetAttribute("InRun") then
			return { Ok = false, Reason = "InRun" }
		end
		if ((player:GetAttribute("Level") :: number?) or 1) < nextOne.MinLevel then
			return { Ok = false, Reason = "Level" }
		end
		local s = Session.get(player)
		if s == nil or s.Tips < nextOne.CostGems then
			return { Ok = false, Reason = "Gems" }
		end
		Session.addTips(player, -nextOne.CostGems) -- the price; the rest of your gems stay
		data.Rebirths += 1
		publish(player, data)
		log:info("rebirth", { player = player.UserId, n = data.Rebirths })
		return { Ok = true }
	end)
end

function Rebirth.start()
	for _, p in Players:GetPlayers() do
		local data = Data.get(p)
		if data then
			publish(p, data)
		end
	end
end

return Rebirth
