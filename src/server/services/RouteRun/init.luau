--!strict
-- RouteRun  (server service)  GREYBOX (D28)
--
-- OWNS: A delivery, from choosing a house to the stork ride home.
--   1. Route Board (Floor 1): pick a house.  2. Drop hatch: "Shout: Sweet Town!" carries you
--   down the chute and through the sky to the island's landing (the Drop, D13).
--   3. The run: the timer starts on landing; a car hit (RouteHit from the client) means 2 s
--   dizzy and back to the last safe lane.  4. Deliver at the door: grade = time / T
--   (config/Grades), Tips = species Tips x grade.  5. The stork lifts you home to your pod.
--   Remotes: RunStarted(T) and RunFinished(result) to the runner; RouteHit from the runner.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Grades = require(ReplicatedStorage.Shared.config.Grades)
local Greybox = require(ReplicatedStorage.Shared.util.Greybox)
local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local TownIsland = require(ReplicatedStorage.Shared.content.islands.town) :: any
local WorldLayout = require(ReplicatedStorage.Shared.config.WorldLayout)

local Carry = require(script.Parent.Carry) :: any
local RouteZone = require(script.Parent.RouteZone) :: any
local Session = require(script.Parent.Session) :: any
local Station = require(script.Parent.Station) :: any

local log = Logger.new("RouteRun")

local BOARD_HOUSES = 3 -- greybox board lists the first three houses
local DIZZY = 2

local RouteRun = {}

type Run = { Island: string, House: number, StartedAt: number, Dizzy: boolean }
local runs: { [Player]: Run } = {}
local boardPart: BasePart? = nil
local hatchPart: BasePart? = nil

function RouteRun.board(): BasePart?
	return boardPart
end

local function rootOf(player: Player): BasePart?
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Moves an anchored root along points (each {pos, seconds}), facing the way it travels.
local function glide(root: BasePart, points: { { any } })
	root.Anchored = true
	for _, pt in points do
		local to: Vector3, t: number = pt[1], pt[2]
		local dir = to - root.Position
		local flat = Vector3.new(dir.X, 0, dir.Z)
		local look = if flat.Magnitude > 0.1 then flat.Unit else root.CFrame.LookVector
		local tw = TweenService:Create(
			root,
			TweenInfo.new(t, pt[3] or Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
			{
				CFrame = CFrame.lookAt(to, to + look),
			}
		)
		tw:Play()
		tw.Completed:Wait()
	end
end

local function drop(player: Player)
	local s = Session.get(player)
	local root = rootOf(player)
	local zone = s and s.House and RouteZone.route("town", s.House)
	if
		s == nil
		or root == nil
		or zone == nil
		or runs[player]
		or s.Carrying == nil
		or s.House == nil
		or hatchPart == nil
	then
		return
	end
	if (root.Position - hatchPart.Position).Magnitude > 9 then
		return
	end
	runs[player] = { Island = "town", House = s.House, StartedAt = math.huge, Dizzy = false }
	player:SetAttribute("InRun", true)
	local hatch = hatchPart.Position
	local land = zone.Start.Position
	local secs = WorldLayout.Tutorial.DropSeconds
	glide(root, {
		{ hatch - Vector3.new(0, 25, 0), 0.6, Enum.EasingStyle.Quad }, -- down the chute
		{
			Vector3.new(
				(hatch.X + land.X) / 2,
				(hatch.Y + land.Y) / 2 + 40,
				(hatch.Z + land.Z) / 2
			),
			secs * 0.55,
		},
		{ land + Vector3.new(0, 6, 0), secs * 0.45 },
		{ land, 0.25 },
	})
	root.Anchored = false
	root.AssemblyLinearVelocity = Vector3.zero
	runs[player].StartedAt = os.clock()
	Net.fireClient("RunStarted", player, zone.T, s.House)
	Session.setStep(player, "Run", zone.Door)
	log:info("drop", { player = player.UserId, house = s.House })
end

local function stork(player: Player)
	local root = rootOf(player)
	local pod = Station.pod(player)
	if root == nil or pod == nil then
		return
	end
	-- greybox stork: a cream body with a butter beak, carrying you by the scruff
	local bird = Instance.new("Folder")
	bird.Name = "Stork"
	local body = Greybox.ball(
		bird,
		"Body",
		root.Position + Vector3.new(0, 7, 0),
		5,
		Palette.Core.CreamPaper,
		{ CanCollide = false }
	)
	local beak = Greybox.part(
		bird,
		"Beak",
		body.CFrame * CFrame.new(0, 0, -3.5),
		Vector3.new(1, 1, 3),
		Palette.Core.Butter,
		{ CanCollide = false }
	)
	local wings = Greybox.part(
		bird,
		"Wings",
		body.CFrame,
		Vector3.new(14, 0.6, 3),
		Palette.Core.CreamPaper,
		{ CanCollide = false }
	)
	for _, p in { beak, wings } do
		p.Anchored = false
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = body, p
		w.Parent = p
	end
	body.Anchored = false
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = root, body
	w.Parent = body
	bird.Parent = workspace
	local home = pod.Spawn.Position
	local up = Vector3.new(root.Position.X, home.Y + 60, root.Position.Z)
	local secs = WorldLayout.Tutorial.StorkSeconds
	glide(root, {
		{ up, secs * 0.5 },
		{ home + Vector3.new(0, 20, 0), secs * 0.4 },
		{ home, secs * 0.1 },
	})
	bird:Destroy()
	root.Anchored = false
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = pod.Spawn
end

local function deliver(player: Player, door: BasePart)
	local run = runs[player]
	local s = Session.get(player)
	local zone = run and RouteZone.route(run.Island, run.House)
	if run == nil or s == nil or s.Carrying == nil or zone == nil or run.StartedAt == math.huge then
		return
	end
	if door ~= zone.Door then
		return -- someone else's house
	end
	local elapsed = os.clock() - run.StartedAt
	local ratio = elapsed / zone.T
	local grade = Grades.Order[#Grades.Order]
	for _, g in Grades.Order do
		if not g.BeatOwnS and (g.MaxRatio == nil or ratio <= g.MaxRatio) then
			grade = g
			break
		end
	end
	local baby = s.Carrying
	local tips = math.floor(baby.Tips * grade.Multiplier)
	s.Carrying = nil
	Carry.drop(player)
	Session.addTips(player, tips)
	runs[player] = nil
	Net.fireAllClients("Confetti", door.Position + Vector3.new(0, 4, 2))
	Net.fireClient("RunFinished", player, {
		Grade = grade.Id,
		Tips = tips,
		Baby = baby.Name,
		Seconds = math.floor(elapsed * 10) / 10,
		T = math.floor(zone.T * 10) / 10,
		House = (TownIsland.Houses[run.House] or {}).Name,
	})
	log:info(
		"delivered",
		{ player = player.UserId, grade = grade.Id, tips = tips, seconds = elapsed }
	)
	task.wait(2.2)
	stork(player)
	player:SetAttribute("InRun", nil)
	s.House = nil
	local CocoonShop = require(script.Parent.CocoonShop) :: any
	Session.setStep(player, "Again", CocoonShop.counter())
end

-- Car hit or fell off: stars spin round your head (every client draws them, Dizzy), you
-- stagger in place, then land back on the last safe pad before the obstacle.
local function hit(player: Player)
	local run = runs[player]
	local root = rootOf(player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local zone = run and RouteZone.route(run.Island, run.House)
	if
		run == nil
		or root == nil
		or humanoid == nil
		or zone == nil
		or run.Dizzy
		or run.StartedAt == math.huge
	then
		return
	end
	run.Dizzy = true
	local back = zone.Checkpoints[1]
	for _, cp in zone.Checkpoints do
		if cp.Position.Z >= root.Position.Z - 1 then
			back = cp
		end
	end
	Net.fireAllClients("Dizzy", player, DIZZY)
	local speed, jump = humanoid.WalkSpeed, humanoid.JumpPower
	humanoid.WalkSpeed, humanoid.JumpPower = 0, 0
	task.wait(DIZZY)
	if runs[player] == run then
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = back
	end
	humanoid.WalkSpeed, humanoid.JumpPower = speed, jump
	run.Dizzy = false
end

local function buildHq(model: Model)
	local pivot = model:GetPivot()
	local f = Greybox.folder(model, "Delivery")
	local Z = 201.4
	-- Route Board: a hologram table by the west wall of Floor 1, one pad per house
	local boardCf =
		CFrame.lookAt(HqLayout.world(pivot, -38, 8, Z + 3), HqLayout.world(pivot, 0, 8, Z + 3))
	Greybox.part(
		f,
		"Table",
		boardCf * CFrame.new(0, -1.5, 0),
		Vector3.new(16, 3, 6),
		Palette.Core.InkPlum
	)
	boardPart = Greybox.sign(
		f,
		"RouteBoard",
		boardCf * CFrame.new(0, 6, 1.5),
		Vector2.new(16, 4),
		"ROUTE BOARD",
		Palette.Core.PostboxTeal,
		Palette.Core.CreamPaper
	)
	for h = 1, BOARD_HOUSES do
		local house = TownIsland.Houses[h]
		local pad = Greybox.part(
			f,
			"House" .. h,
			boardCf * CFrame.new((h - 2) * 5, 0.3, 0),
			Vector3.new(4, 0.6, 4),
			Palette.Core.Butter
		)
		local pr = Greybox.prompt(pad, "Pick " .. house.Name, "Walking A")
		pr.Triggered:Connect(function(player)
			local s = Session.get(player)
			if s and s.Carrying and runs[player] == nil then
				s.House = h
				Session.setStep(player, "Drop", hatchPart)
			end
		end)
	end
	-- the Drop hatch: stand on it and shout where you're going
	hatchPart = Greybox.part(
		f,
		"DropShout",
		CFrame.new(HqLayout.world(pivot, 0, -29, Z + 3)),
		Vector3.new(4, 4, 4),
		Palette.Core.StampRed,
		{
			Transparency = 1,
			CanCollide = false,
		}
	)
	-- the hatch stays shut under your feet; the Drop carries you through it
	Greybox.disc(
		f,
		"HatchLid",
		HqLayout.world(pivot, 0, -29, Z - 0.2),
		13,
		0.4,
		Palette.Core.TealPressed
	)
	local pr = Greybox.prompt(hatchPart :: BasePart, "Shout: Sweet Town!", "Drop hatch")
	pr.Triggered:Connect(function(player)
		task.spawn(drop, player)
	end)
end

function RouteRun.init()
	Net.listen("RouteHit", function(player)
		task.spawn(hit, player)
	end)
	Players.PlayerRemoving:Connect(function(p)
		runs[p] = nil
	end)
end

function RouteRun.start()
	local model = HqLayout.findModel() or workspace:WaitForChild(HqLayout.MODEL_NAME, 30) :: Model?
	if model == nil then
		return
	end
	buildHq(model)
	local zone = RouteZone.get("town")
	if zone == nil then
		return
	end
	for _, route in zone.Routes do
		local pr = Greybox.prompt(route.Door, "Deliver", "Front door")
		pr.Triggered:Connect(function(player)
			task.spawn(deliver, player, route.Door)
		end)
	end
	-- off the edge onto the island floor (or out of the sky) counts as a hit
	task.spawn(function()
		while true do
			task.wait(0.25)
			for player, run in runs do
				local route = RouteZone.route(run.Island, run.House)
				local root = rootOf(player)
				if
					route
					and root
					and not root.Anchored
					and not run.Dizzy
					and run.StartedAt ~= math.huge
				then
					if root.Position.Y < route.WaterY then -- in the water, or off the street onto the grass
						task.spawn(hit, player)
					end
				end
			end
		end
	end)
end

return RouteRun
