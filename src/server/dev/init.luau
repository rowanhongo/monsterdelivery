--!strict
-- dev  (Studio-only test commands)
--
-- OWNS: commands for testing systems in Studio without playing through the loop -- grant
-- Tips, give a cocoon, finish incubators, jump the restock clock, run a route by seed.
--
-- Required by the server loader ONLY when RunService:IsStudio(), and it re-checks that
-- itself: nothing in here may ever run on a live server.
--
-- STUB. No commands yet.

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
	log:debug("dev commands ready", { count = 0 })
end

return Dev
