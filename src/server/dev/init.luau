--!strict
-- dev  (Studio-only test commands)
--
-- OWNS: commands for testing systems in Studio without playing through the loop -- grant
-- Tips, give a cocoon, finish incubators, jump the restock clock, run a route by seed.
--
-- Required by the server loader ONLY when RunService:IsStudio(), and it re-checks that
-- itself: nothing in here may ever run on a live server.
--
-- Commands are SERVER attributes, set from Studio's command bar or an MCP server script:
--   player:SetAttribute("DevTips", 50000)   grant that many Tips (then the attribute clears)
--   player:SetAttribute("DevDoubloons", 20000)  the same, doubloons

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("Dev")

local Dev = {}

function Dev.init()
	if not RunService:IsStudio() then
		log:error("dev commands refused outside Studio")
		return
	end
	local Session = require(script.Parent.services.Session) :: any
	local Data = require(script.Parent.services.Data) :: any
	local function watch(player: Player)
		player:GetAttributeChangedSignal("DevDoubloons"):Connect(function()
			local n = player:GetAttribute("DevDoubloons")
			local d = Data.get(player)
			if type(n) == "number" and d then
				player:SetAttribute("DevDoubloons", nil)
				d.Doubloons += n
				player:SetAttribute("Doubloons", d.Doubloons)
			end
		end)
		player:GetAttributeChangedSignal("DevTips"):Connect(function()
			local n = player:GetAttribute("DevTips")
			if type(n) == "number" then
				player:SetAttribute("DevTips", nil)
				Session.addTips(player, n)
				log:info("granted tips", { player = player.UserId, tips = n })
			end
		end)
	end
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerAdded:Connect(watch)
	log:debug("dev commands ready", { count = 1 })
end

return Dev
