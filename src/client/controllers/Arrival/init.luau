--!strict
-- Arrival  (client controller)  Skullduggery
--
-- OWNS: what happens between the loading screen and the lobby. The loading screen's map fades
-- straight onto you, standing in the lobby where you spawned (the user, 2026-12-10: "remove the
-- running to the lobby. Just have it be there as normal once you're done with the loading
-- screen"; the run up the lane to the gate, 2026-12-09 to 2026-12-10, is gone). (Today's reward
-- came first till 2026-12-19; now it opens after your first tour: controllers/Rewards.)
-- Then "Arrived" tells services/Rounds you can be put in a tour, and the curator's soft
-- tutorial (Arrival/guide) says what the tour is doing ("it's about to start", "watch it as a
-- ghost"). "Arriving" (a local attribute) is on till all of that is done: the welcome back gift
-- and the reward's own opening after a tour wait for it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.net)
local Practice = require(script.Parent.Practice)
local Dressing = require(script.dressing)
local Guide = require(script.guide)

local Arrival = {}

local player = Players.LocalPlayer

local WAIT_MOST = 40 -- seconds to wait for the loading screen before going on without it
function Arrival.init() end

function Arrival.start()
	player:SetAttribute("Arriving", true)
	Guide.watchGhost()
	task.spawn(function()
		-- the loading screen's map up till it's all in
		local from = os.clock()
		while player:GetAttribute("LoadingOver") ~= true and os.clock() - from < WAIT_MOST do
			task.wait(0.1)
		end
		-- the lobby is the picture: the loading screen fades straight off it
		player:SetAttribute("ArrivalShot", true)
		-- here: the tours may run (services/Rounds)
		Net.fire("Landed")
		-- THE FIRST TIME EVER, before any tour: play the tutorial? (controllers/Practice; the user,
		-- 2026-12-24: "They're not put into a game immediately. There should be a pop-up")
		local okPractice, played = pcall(Practice.offer)
		if not okPractice then
			warn("[Arrival] tutorial failed: " .. tostring(played))
		end
		-- played it through: then how to put your things on (Arrival/dressing), before any round
		local dressed = played == true and Dressing.due()
		if dressed then
			Dressing.run()
		end
		-- in: services/Rounds may put you in a tour now; then the curator's guide (Arrival/guide)
		-- says what the tour's doing, the first time; the daily rewards wait till that's done
		Net.fire("Arrived")
		-- (not on top of that lesson: one's enough)
		if not dressed then
			local okGuide, why = pcall(Guide.run)
			if not okGuide then
				warn("[Arrival] guide failed: " .. tostring(why))
			end
		end
		player:SetAttribute("Arriving", false)
	end)
	-- NO TUTORIAL? The dressing lesson after your first round instead, ahead of that moment's other
	-- pop-ups (they wait for "Arriving")
	player:GetAttributeChangedSignal("InRound"):Connect(function()
		if
			player:GetAttribute("InRound") == true
			or player:GetAttribute("Arriving") ~= false
			or not Dressing.due()
		then
			return
		end
		player:SetAttribute("Arriving", true)
		Net.fire("Dressing", "hold")
		local from = os.clock()
		while player:GetAttribute("TourShown") == true and os.clock() - from < 40 do
			task.wait(0.1)
		end
		task.wait(1)
		if player:GetAttribute("InRound") ~= true then
			Dressing.run()
		end
		player:SetAttribute("Arriving", false)
	end)
end

return Arrival
