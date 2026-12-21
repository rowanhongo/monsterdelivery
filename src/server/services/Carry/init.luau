--!strict
-- Carry  (server service)  GREYBOX (D28)
--
-- OWNS: The thing a player carries (a baby on the way to the house: in its sack, in front). One
--   item at a time; everyone sees it. Greybox items are spheres in the baby's colour.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BabyLook = require(ReplicatedStorage.Shared.util.BabyLook)
local BabySack = require(ReplicatedStorage.Shared.util.BabySack)

local Carry = {}

local held: { [Player]: Instance } = {}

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

-- a workshop baby (D74): the baby the player built, held above their head
function Carry.holdLook(player: Player, look: any, crown: boolean?)
	Carry.drop(player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head") :: BasePart?
	if head == nil then
		return
	end
	local m = BabyLook.build(look)
	m.Name = "Carried_Baby"
	if crown then -- the Server Request winner's baby
		local c = Instance.new("Part")
		c.Name = "Crown"
		c.Shape = Enum.PartType.Cylinder
		c.Size = Vector3.new(0.9, 1.6, 1.6)
		c.CFrame = CFrame.new(0, 2.6, 0) * CFrame.Angles(0, 0, math.pi / 2)
		c.Color = Color3.fromRGB(242, 193, 78)
		c.Material = Enum.Material.SmoothPlastic
		c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.Massless =
			true, false, false, false, true
		c.Parent = m
	end
	-- in its sack, held in front of your chest (2026-11-22, the game icon); as a stork it
	-- hangs from your beak instead (client StorkForm draws that)
	BabySack.wrap(m)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart? or head
	local _, size = m:GetBoundingBox()
	m:PivotTo(root.CFrame * CFrame.new(0, 0.4, -(1.2 + size.Z / 2)))
	BabyLook.weld(m)
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = root, m.PrimaryPart
	weld.Parent = m
	m.Parent = character
	held[player] = m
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
