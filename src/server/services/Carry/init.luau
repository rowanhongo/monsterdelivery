--!strict
-- Carry  (server service)  GREYBOX (D28)
--
-- OWNS: The thing a player carries above their head (a cocoon on the way home, a baby on the
--   way to the house). One item at a time; everyone sees it. Greybox items are spheres in
--   the cocoon's rarity colour or the baby's colour.

local Players = game:GetService("Players")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Cocoon = require(ReplicatedStorage.Shared.util.Cocoon)

local Carry = {}

local held: { [Player]: BasePart } = {}

function Carry.hold(player: Player, name: string, color: Color3, size: number)
	Carry.drop(player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head") :: BasePart?
	if head == nil then
		return
	end
	local ball = Instance.new("Part")
	ball.Name = "Carried_" .. name
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.new(size, size, size)
	ball.Color = color
	ball.Material = Enum.Material.SmoothPlastic
	ball.CanCollide, ball.CanQuery, ball.CanTouch, ball.Massless = false, false, false, true
	ball.CastShadow = false
	ball.CFrame = head.CFrame * CFrame.new(0, 1 + size / 2, 0)
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = head, ball
	weld.Parent = ball
	ball.Parent = character
	held[player] = ball
end

-- A cocoon above the head (D33), patterned like the monster inside.
function Carry.holdCocoon(player: Player, look: any, height: number)
	Carry.drop(player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head") :: BasePart?
	if head == nil or character == nil then
		return
	end
	local root = Cocoon.make(
		character,
		"Carried_Cocoon",
		head.CFrame * CFrame.new(0, 1 + height / 2, 0),
		height,
		look,
		false
	)
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") then
			p.Massless = true
		end
	end
	root.Massless = true
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = head, root
	weld.Parent = root
	held[player] = root
end

function Carry.drop(player: Player)
	local b = held[player]
	if b then
		b:Destroy()
		held[player] = nil
	end
end

function Carry.holding(player: Player): string?
	local b = held[player]
	return if b and b.Parent then b.Name:sub(9) else nil
end

function Carry.init()
	Players.PlayerRemoving:Connect(function(p)
		held[p] = nil
	end)
end

function Carry.start() end

return Carry
