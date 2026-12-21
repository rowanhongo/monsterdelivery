--!strict
-- BossStork  (client controller)
--
-- OWNS: The boss stork in his office on Floor 2 (D42). He stands behind his desk, idling,
--   facing the spot where you spawn just in front of it, and greets you in speech bubbles
--   each time you arrive. Local only: every client draws its own boss.
--   He holds his flex the whole time (D52; it was now-and-then in D44).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local HqLayout = require(ReplicatedStorage.Shared.config.HqLayout)
local StorkLines = require(ReplicatedStorage.Shared.config.StorkLines)
local StorkRig = require(ReplicatedStorage.Shared.util.StorkRig)
local StorkTalk = require(script.Parent.Parent.ui.StorkTalk)
local Tutorial = require(script.Parent.Tutorial) :: any

-- His cloud of smoke (StorkAssets.BossSmoke), hugging him like a mantle, still: its width as a
-- share of his, and its centre as a share of his height. The mesh's arches open to his front.
local SMOKE_WIDTH = 0.62
local SMOKE_AT = 0.5
local SMOKE_DEPTH = 0.58 -- front-to-back squash, so it doesn't stick out behind him
local SMOKE_FORWARD = 0.6 -- studs toward his front, so the loop rests on his neck
local SMOKE_BOB = 0.015 -- bob height as a share of his height
local SMOKE_BOB_SECONDS = 2.4 -- one full up-and-down

local BossStork = {}

-- Hangs the smoke round the standing boss, square to him.
local function wearSmoke(rig: StorkRig.Rig, feet: CFrame)
	local template = ReplicatedStorage:FindFirstChild("StorkAssets")
	local smoke = template and template:FindFirstChild("BossSmoke") :: MeshPart?
	if smoke == nil then
		return
	end
	local top, width = -math.huge, 0
	for _, p in rig.Model:GetDescendants() do
		if p:IsA("MeshPart") then
			local rel = feet:PointToObjectSpace(p.Position)
			top = math.max(top, rel.Y + p.Size.Y / 2)
			width = math.max(width, math.abs(rel.X) * 2 + p.Size.X)
		end
	end
	local cloud = smoke:Clone()
	cloud.Size *= SMOKE_WIDTH * width / math.max(smoke.Size.X, smoke.Size.Z)
	cloud.Size *= Vector3.new(1, 1, SMOKE_DEPTH)
	local rest = feet * CFrame.new(0, top * SMOKE_AT, -SMOKE_FORWARD)
	cloud.Anchored = true
	cloud.CFrame = rest
	cloud.Parent = rig.Model
	-- a slow bob up and down, small but you can see it
	local bob = top * SMOKE_BOB
	RunService.RenderStepped:Connect(function()
		cloud.CFrame = rest
			* CFrame.new(0, math.sin(os.clock() * math.pi * 2 / SMOKE_BOB_SECONDS) * bob, 0)
	end)
end

function BossStork.start()
	local player = Players.LocalPlayer
	local model = HqLayout.findModel() or workspace:WaitForChild(HqLayout.MODEL_NAME, 30) :: Model?
	if model == nil then
		return
	end
	local pivot = model:GetPivot()
	local spot = HqLayout.onFloor(pivot, 2, HqLayout.BOSS_SPOT)
	local you = HqLayout.onFloor(pivot, 2, HqLayout.FIRST_SPAWN)
	local rig = StorkRig.new("StorkBoss")
	local feet = CFrame.lookAt(spot, spot + (you - spot) * Vector3.new(1, 0, 1))
	rig:moveTo(feet)
	rig:play(if rig:has("Flex") then "Flex" else "Idle")
	wearSmoke(rig, feet)
	-- talking to him (G) opens after your first delivery
	local talk = StorkTalk.prompt(rig, StorkLines.Boss, nil, 0.8)
	local function canTalk()
		if talk then
			talk.Enabled = ((player:GetAttribute("Deliveries") :: number?) or 0) >= 1
		end
	end
	player:GetAttributeChangedSignal("Deliveries"):Connect(canTalk)
	canTalk()
	-- your first day: once the loading screen is gone he says hello from his desk, and the arrows
	-- lead you to your pod (he used to walk you there, but players outpaced him)
	local function greet()
		if player:GetAttribute("Ready") ~= true then
			player:GetAttributeChangedSignal("Ready"):Wait()
		end
		task.wait(0.6)
		if player:GetAttribute("FirstDay") ~= "Unlock" then
			if player:GetAttribute("FirstDay") ~= nil then
				Tutorial.tip("Welcome back! Follow the arrows.", 4)
			end
			return
		end
		Tutorial.tip("Welcome to Cloud Post!", 2.6)
		task.wait(2.6)
		Tutorial.tip("You must be new here. Follow the arrows to your new home!", 5)
	end
	player.CharacterAdded:Connect(greet)
	if player.Character then
		task.spawn(greet)
	end
end

return BossStork
