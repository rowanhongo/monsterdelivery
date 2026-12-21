--!strict
-- Cctv  (server service)  Skullduggery
--
-- OWNS: the security desk in the Storeroom (the user, 2026-11-25: press E at the desk and the
--   screens turn green, each showing its room and how many people are in it). A prompt on the
--   desk (E, or a tap) starts and stops watching; while you watch, this counts the living
--   skeletons in every room and corridor once a second and sends you the numbers (CctvFeed),
--   and controllers/Cctv puts each on its room's monitor. Only numbers ever leave here, never
--   who or where in a room. Walk away (or die) and the feed stops; the watcher's STOP WATCHING
--   bar (CctvStop) stops it too.
-- The Storeroom is the one dead end, so watching is a risk: you're cornered while you look.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Areas = require(ReplicatedStorage.Shared.util.MuseumAreas)
local Layout = require(ReplicatedStorage.Shared.config.MuseumLayout)
local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Net = require(ReplicatedStorage.Shared.net)

local log = Logger.new("Cctv")

local Cctv = {}

local watching: { [Player]: boolean } = {}

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if character == nil or hum == nil or hum.Health <= 0 then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- every room's and corridor's head count, empty ones included
local function counts(): { [string]: number }
	local out: { [string]: number } = {}
	for _, a in Areas.list() do
		out[a.name] = 0
	end
	for _, p in Players:GetPlayers() do
		local root = rootOf(p)
		local name = if root then Areas.at(root.Position) else nil
		if name then
			out[name] += 1
		end
	end
	return out
end

function Cctv.init() end

function Cctv.start()
	local cfg = Layout.Cctv
	Players.PlayerRemoving:Connect(function(p)
		watching[p] = nil
	end)
	Net.listen("CctvStop", function(p)
		if watching[p] then
			watching[p] = nil
			Net.fireClient("CctvFeed", p, nil)
		end
	end)
	task.spawn(function()
		local museum = workspace:WaitForChild("Museum", 120)
		local room = museum and museum:WaitForChild(cfg.room, 120)
		local centre = Areas.centre(cfg.room)
		if room == nil or centre == nil then
			log:warn("no room for the security desk", { room = cfg.room })
			return
		end
		local desk = Instance.new("Part")
		desk.Name = "CctvDesk"
		desk.Anchored = true
		desk.CanCollide = false
		desk.CanQuery = false
		desk.CanTouch = false
		desk.Transparency = 1
		desk.Size = Vector3.new(1, 1, 1)
		desk.CFrame = CFrame.new(centre + Areas.offset(cfg.desk))
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Watch cameras"
		prompt.ObjectText = "SECURITY"
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 8
		prompt.RequiresLineOfSight = false
		prompt.Parent = desk
		desk.Parent = room
		prompt.Triggered:Connect(function(player)
			if watching[player] then
				watching[player] = nil
				Net.fireClient("CctvFeed", player, nil)
			else
				watching[player] = true
				Net.fireClient("CctvFeed", player, counts())
			end
		end)
		log:info("security desk ready", { screens = #cfg.screens })
		while true do
			task.wait(cfg.every)
			if next(watching) == nil then
				continue
			end
			local now = counts()
			for p in watching do
				local root = rootOf(p)
				if root == nil or (root.Position - desk.Position).Magnitude > cfg.reach then
					watching[p] = nil
					Net.fireClient("CctvFeed", p, nil)
				else
					Net.fireClient("CctvFeed", p, now)
				end
			end
		end
	end)
end

return Cctv
