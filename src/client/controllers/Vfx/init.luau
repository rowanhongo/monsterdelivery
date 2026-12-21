--!strict
-- Vfx  (client controller)
--
-- OWNS: Client-side visual effects. The server only cues (Confetti, Dizzy); clients draw.
--   Confetti: a burst of small paper squares in the bible colours that flutter down
--     (a cocoon hatching, a delivery).
--   Dizzy: a ring of butter stars spinning round a player's head while they are stunned
--     (fell off the course), and round your own head on each stumble (hit an obstacle).
--   Greybox (D29): plain parts, client-only, cleaned up by Debris.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)

local CONFETTI = 60
local COLOURS = {
	Palette.Core.StampRed,
	Palette.Core.PostboxTeal,
	Palette.Core.Butter,
	Palette.Rarity.Rare,
	Palette.Feedback.Warn,
	Palette.Feedback.Good,
}

local Vfx = {}

local function confetti(pos: Vector3)
	local rng = Random.new()
	for _ = 1, CONFETTI do
		local p = Instance.new("Part")
		p.Size = Vector3.new(0.5, 0.08, 0.35)
		p.Color = COLOURS[rng:NextInteger(1, #COLOURS)]
		p.Material = Enum.Material.SmoothPlastic
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		p.CFrame = CFrame.new(pos)
			* CFrame.Angles(rng:NextNumber(0, 6.3), rng:NextNumber(0, 6.3), 0)
		p.AssemblyLinearVelocity =
			Vector3.new(rng:NextNumber(-14, 14), rng:NextNumber(22, 40), rng:NextNumber(-14, 14))
		p.AssemblyAngularVelocity =
			Vector3.new(rng:NextNumber(-12, 12), rng:NextNumber(-12, 12), rng:NextNumber(-12, 12))
		-- air drag so the paper flutters instead of dropping like a stone
		local drag = Instance.new("VectorForce")
		local a = Instance.new("Attachment", p)
		drag.Attachment0 = a
		drag.RelativeTo = Enum.ActuatorRelativeTo.World
		drag.Force = Vector3.new(0, workspace.Gravity * p:GetMass() * 0.82, 0)
		drag.Parent = p
		p.Parent = workspace
		Debris:AddItem(p, rng:NextNumber(2.5, 3.5))
	end
end

local function star(): Part
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(0.7, 0.7, 0.7)
	p.Color = Palette.Core.Butter
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow =
		true, false, false, false, false
	return p
end

local function dizzy(player: Player, seconds: number)
	local head = player.Character and player.Character:FindFirstChild("Head") :: BasePart?
	if head == nil then
		return
	end
	local stars = {}
	for i = 1, 5 do
		local s = star()
		s.Parent = workspace
		stars[i] = s
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > seconds or head.Parent == nil then
			conn:Disconnect()
			for _, s in stars do
				s:Destroy()
			end
			return
		end
		for i, s in stars do
			local a = t * 6 + i / #stars * math.pi * 2
			s.CFrame = head.CFrame
				* CFrame.new(math.cos(a) * 1.8, 1.4 + math.sin(t * 8 + i) * 0.15, math.sin(a) * 1.8)
		end
	end)
end

function Vfx.init()
	Net.on("Confetti", function(pos)
		if typeof(pos) == "Vector3" then
			confetti(pos)
		end
	end)
	Net.on("Dizzy", function(player, seconds)
		if typeof(player) == "Instance" and player:IsA("Player") and type(seconds) == "number" then
			dizzy(player, math.min(seconds, 5))
		end
	end)
end

function Vfx.start()
	-- bumping into a log, root, wall or barricade on a run: the same stars, for the stumble
	local Runner = require(script.Parent.Parent.runner.Runner) :: any
	local Config = require(ReplicatedStorage.Shared.runner.Config) :: any
	Runner.onStumble.Event:Connect(function()
		dizzy(game:GetService("Players").LocalPlayer, Config.StumbleSeconds + 0.4)
	end)
end

return Vfx
