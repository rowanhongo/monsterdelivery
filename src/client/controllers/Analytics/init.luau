--!strict
-- Analytics  (client controller)  Skullduggery
--
-- Tells services/Analytics this player's device as they join (it rides on the first-session
-- funnel's steps), and their frame rate: over the first seconds past the loading screen ("start":
-- whoever gives up early on a slow phone was never heard from, 2026-12-26), then over a minute at two
-- minutes in and at ten, with where they were (the lobby or the tour).
-- Everything else the screens say through ui/Track where it happens.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Track = require(script.Parent.Parent.ui.Track)

local Analytics = {}

local player = Players.LocalPlayer

local START = 15 -- seconds of the first one
local SAMPLES = { 120, 600 } -- seconds in, when the others are sent

function Analytics.init() end

function Analytics.start()
	Track.send("device", Track.device())
	task.spawn(function()
		local began = os.clock()
		local function measure(seconds: number, where: string?)
			local frames, from = 0, os.clock()
			local c = RunService.RenderStepped:Connect(function()
				frames += 1
			end)
			task.wait(seconds)
			c:Disconnect()
			local place = where
				or (if player:GetAttribute("InRound") == true then "tour" else "lobby")
			Track.send("fps", frames / math.max(os.clock() - from, 1), place)
		end
		while player:GetAttribute("LoadingOver") ~= true and os.clock() - began < 40 do
			task.wait(0.2)
		end
		measure(START, "start")
		for _, at in SAMPLES do
			local wait = at - 60 - (os.clock() - began)
			if wait > 0 then
				task.wait(wait)
			end
			measure(60)
		end
	end)
end

return Analytics
