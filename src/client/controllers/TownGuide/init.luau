--!strict
-- TownGuide  (client controller)
--
-- OWNS: What only the runner sees of their own town course (server/runner/TownCourse): the
--   dashed lane lines down the route, the barricades on the way straight on at each turn, and
--   the course walls made solid. The server keeps all of it invisible and non-colliding, so
--   courses that share a street never show up or get in the way for anyone else.
--
--   init()   wiring. Must not yield.
--   start()  follows the player's Course attribute.

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")

local player = Players.LocalPlayer
local GUIDE_SEEN = 0.25 -- the line's transparency when shown

local TownGuide = {}

local shown: Instance? = nil

local function apply(course: Instance, on: boolean)
	local guide = course:FindFirstChild("Guide")
	if guide then
		for _, p in guide:GetChildren() do
			if p:IsA("BasePart") then
				p.Transparency = if on then GUIDE_SEEN else 1
			end
		end
	end
	for _, name in { "Barricades", "Props" } do -- Props: the run's own logs, roots and walls
		local f = course:FindFirstChild(name)
		if f then
			for _, p in f:GetDescendants() do
				if p:IsA("BasePart") then
					p.Transparency = if on then (p:GetAttribute("Show") :: number? or 0) else 1
				end
			end
		end
	end
	for _, p in course:GetDescendants() do
		if p:IsA("BasePart") and CollectionService:HasTag(p, "TownWall") then
			p.CanCollide = on
		end
	end
end

local function refresh()
	if shown and shown.Parent then
		apply(shown, false)
	end
	shown = nil
	local seed = player:GetAttribute("Course")
	local path = workspace:FindFirstChild("Path")
	if seed == nil or path == nil then
		return
	end
	local course = path:WaitForChild("Course" .. tostring(seed), 10)
	if course and course:GetAttribute("Town") and player:GetAttribute("Course") == seed then
		-- the course streams in with the town: wait for its parts near the landing
		task.wait(0.5)
		apply(course, true)
		shown = course
		-- parts that stream in later
		local pending = false
		course.DescendantAdded:Connect(function()
			if shown == course and not pending then
				pending = true
				task.delay(0.25, function()
					pending = false
					if shown == course then
						apply(course, true)
					end
				end)
			end
		end)
	end
end

function TownGuide.init() end

function TownGuide.start()
	player:GetAttributeChangedSignal("Course"):Connect(function()
		task.spawn(refresh)
	end)
	task.spawn(refresh)
end

return TownGuide
