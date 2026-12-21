--!strict
-- Analytics  (client controller)  Skullduggery
--
-- Tells services/Analytics this player's device as they join (it rides on the first-session
-- funnel's steps), and their frame rate: the average over a minute, at two minutes in and at ten,
-- with where they were (the lobby or the tour), so slow phones show up as a reason players leave.
-- Everything else the screens say through ui/Track where it happens.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Track = require(script.Parent.Parent.ui.Track)

local Analytics = {}

local player = Players.LocalPlayer

local SAMPLES = { 120, 600 } -- seconds in, when the frame rate is sent

function Analytics.init() end

function Analytics.start()
	Track.send("device", Track.device())
	task.spawn(function()
		local began = os.clock()
		for _, at in SAMPLES do
			local wait = at - 60 - (os.clock() - began)
			if wait > 0 then
				task.wait(wait)
			end
			local frames, from = 0, os.clock()
			local c = RunService.RenderStepped:Connect(function()
				frames += 1
			end)
			task.wait(60)
			c:Disconnect()
			local place = if player:GetAttribute("InRound") == true then "tour" else "lobby"
			Track.send("fps", frames / math.max(os.clock() - from, 1), place)
		end
	end)
end

return Analytics
