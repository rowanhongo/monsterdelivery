--!strict
-- HeadTag  (client controller)  (2026-11-22)
--
-- OWNS: the small "12 DROPS" over other players' heads (like 99 Nights' days count): how
--   many babies they've delivered (their Deliveries attribute), so a vet is easy to spot.
--   Small, and only readable up close (MaxDistance). Not your own, not on anyone's run, and
--   not before their first delivery.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.config.Palette)

local C = Palette.Core
local me = Players.LocalPlayer

local HeadTag = {}

local function attach(p: Player, char: Model)
	local head = char:WaitForChild("Head", 10) :: BasePart?
	if head == nil then
		return
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "HeadTag"
	bb.Size = UDim2.fromOffset(110, 26)
	bb.StudsOffset = Vector3.new(0, 2.6, 0)
	bb.MaxDistance = 45
	bb.LightInfluence = 0
	bb.AlwaysOnTop = false
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.LuckiestGuy
	t.TextScaled = true
	t.TextColor3 = C.Butter
	t.TextStrokeColor3 = C.InkPlum
	t.TextStrokeTransparency = 0
	t.Parent = bb
	local function show()
		local n = (p:GetAttribute("Deliveries") :: number?) or 0
		bb.Enabled = n >= 1 and p:GetAttribute("State") == nil
		t.Text = ("%d DROP%s"):format(n, if n == 1 then "" else "S")
	end
	p:GetAttributeChangedSignal("Deliveries"):Connect(show)
	p:GetAttributeChangedSignal("State"):Connect(show)
	show()
	bb.Adornee = head
	bb.Parent = head
end

local function watch(p: Player)
	if p == me then
		return
	end
	p.CharacterAdded:Connect(function(c)
		attach(p, c)
	end)
	if p.Character then
		task.spawn(attach, p, p.Character)
	end
end

function HeadTag.init() end

function HeadTag.start()
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
end

return HeadTag
