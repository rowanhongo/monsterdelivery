--!strict
-- Nap  (server service)
--
-- OWNS: lying down on a delivery nest for a nap. Every nest (Station's DeliveryPad) gets a
--   "Nap" prompt (E); the player lies on their back on it, hands behind the head, one leg up.
--   The pose is set on the R15 joints here, so everyone sees it; moving or jumping
--   wakes you (client Nap fires Wake). Player attribute "Napping" is set while asleep.

local Players = game:GetService("Players")

local Net = require(game:GetService("ReplicatedStorage").Shared.net)

local Nap = {}

-- R15 joints (AnimationConstraint or Motor6D) -> extra rotation at the joint, in the parent's
-- frame (X right, Y up, Z back). Tuned by eye in Play.
local R = math.rad
local POSE: { [string]: CFrame } = {
	RightShoulder = CFrame.Angles(R(25), 0, R(150)),
	LeftShoulder = CFrame.Angles(R(25), 0, R(-150)),
	RightElbow = CFrame.Angles(0, 0, R(110)),
	LeftElbow = CFrame.Angles(0, 0, R(-110)),
	RightHip = CFrame.Angles(R(55), 0, 0),
	RightKnee = CFrame.Angles(R(-25), 0, 0),
}

-- what a joint is turned by: a Motor6D's C0, or an AnimationConstraint's parent-side attachment
type Saved = { joint: Instance, c0: CFrame }
type Sleep = { C0: { Saved }, cushion: BasePart }
local sleeping: { [Player]: Sleep } = {}

local function getJoint(j: Instance): CFrame?
	if j:IsA("Motor6D") then
		return j.C0
	elseif j:IsA("AnimationConstraint") and j.Attachment0 then
		return j.Attachment0.CFrame
	end
	return nil
end

local function setJoint(j: Instance, cf: CFrame)
	if j:IsA("Motor6D") then
		j.C0 = cf
	elseif j:IsA("AnimationConstraint") and j.Attachment0 then
		j.Attachment0.CFrame = cf
	end
end

local function wake(player: Player)
	local s = sleeping[player]
	sleeping[player] = nil
	player:SetAttribute("Napping", nil)
	if s == nil then
		return
	end
	for _, sv in s.C0 do
		setJoint(sv.joint, sv.c0)
	end
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.CFrame = root.CFrame * CFrame.Angles(math.rad(-90), 0, 0) + Vector3.new(0, 2.5, 0)
		root.Anchored = false
	end
end

local function sleep(player: Player, cushion: BasePart)
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	if c == nil or root == nil or sleeping[player] or player:GetAttribute("InRun") then
		return
	end
	local s: Sleep = { C0 = {}, cushion = cushion }
	for _, j in c:GetDescendants() do
		local extra = POSE[j.Name]
		local c0 = extra and getJoint(j)
		if c0 then
			table.insert(s.C0, { joint = j, c0 = c0 })
			setJoint(j, c0 * extra)
		end
	end
	sleeping[player] = s
	player:SetAttribute("Napping", true)
	-- on the back on the cushion's top, head the way the player was facing
	local look = root.CFrame.LookVector
	local head = Vector3.new(look.X, 0, look.Z).Unit
	local top = cushion.Position + Vector3.new(0, cushion.Size.Y / 2 + 0.55, 0)
	root.Anchored = true
	root.CFrame = CFrame.lookAt(top, top + Vector3.yAxis, head)
end

-- a baby on the nest, or storks on the way with one (server Workshop sets "Baby"): no nap then
local function occupied(cushion: BasePart): boolean
	return cushion:GetAttribute("Baby") == true
end

-- a nap prompt on one nest (its cushion); hidden while a baby is on it
function Nap.addNest(cushion: BasePart)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "NapPrompt"
	prompt.ActionText = "" -- just the E: what it does is the surprise
	prompt.ObjectText = ""
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 7
	prompt.RequiresLineOfSight = false
	prompt.Parent = cushion
	prompt.Triggered:Connect(function(player: Player)
		if not prompt.Enabled then
			return
		elseif not occupied(cushion) then
			sleep(player, cushion)
			prompt.Enabled = sleeping[player] == nil -- the E goes at once, not on the next check
		end
	end)
	task.spawn(function()
		while prompt.Parent do
			-- hidden while a baby is on it or someone naps on it (jump gets them up)
			local napped = false
			for _, s in sleeping do
				napped = napped or s.cushion == cushion
			end
			prompt.Enabled = not napped and not occupied(cushion)
			task.wait(0.5)
		end
	end)
end

function Nap.init() end

function Nap.start()
	Net.listen("Wake", function(player: Player)
		wake(player)
	end)
	Players.PlayerRemoving:Connect(function(p)
		sleeping[p] = nil
	end)
	Players.PlayerAdded:Connect(function(p)
		p.CharacterAdded:Connect(function()
			sleeping[p] = nil
			p:SetAttribute("Napping", nil)
		end)
	end)
end

return Nap
