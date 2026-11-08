--!strict
-- util/Cocoon  GREYBOX (D33)
--
-- Babies come from cocoons, not cocoons. A cocoon's PATTERN matches the monster inside, so
-- you can read what you will hatch: the shell is the rarity colour, the pattern is the
-- baby's own colour, and the pattern kind (stripes, spots, rings) comes from the species.
-- The baby sphere in the crib uses the same colour (Cocoon.look), so the two always match.
--
-- Greybox: a capsule (cylinder + two ball caps) with pattern parts welded on. Every part is
-- a child of the returned root, so destroying the root removes the whole cocoon.

local Palette = require(script.Parent.Parent.config.Palette)

local Cocoon = {}

local COLOURS = {
	Palette.Core.PostboxTeal,
	Palette.Core.Butter,
	Palette.Feedback.Warn,
	Palette.Rarity.Rare,
	Palette.Feedback.Good,
	Palette.Core.StampRed,
}
local KINDS = { "Stripes", "Spots", "Rings" }

local function hash(id: string): number
	local h = 0
	for i = 1, #id do
		h = (h * 31 + string.byte(id, i)) % 100003
	end
	return h
end

export type Look = { Shell: Color3, Pattern: Color3, Kind: string }

function Cocoon.look(species: { Id: string, Rarity: string }): Look
	local h = hash(species.Id)
	local pattern = COLOURS[h % #COLOURS + 1]
	local shell = (Palette.Rarity :: any)[species.Rarity] or Palette.Core.Cream
	if shell == pattern then
		pattern = Palette.Core.InkPlum
	end
	return { Shell = shell, Pattern = pattern, Kind = KINDS[(h // 7) % #KINDS + 1] }
end

local function piece(
	root: BasePart,
	shape: Enum.PartType,
	size: Vector3,
	offset: CFrame,
	color: Color3
)
	local p = Instance.new("Part")
	p.Name = "Pattern"
	p.Shape = shape
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless =
		false, false, false, false, true
	p.Anchored = false -- welded to the root; only the root is ever anchored
	p.CFrame = root.CFrame * offset
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = root, p
	w.Parent = p
	p.Parent = root
end

-- height is the whole cocoon; width is 0.75 of it. The root stands upright at cf.
function Cocoon.make(
	parent: Instance,
	name: string,
	cf: CFrame,
	height: number,
	look: Look,
	anchored: boolean
): Part
	local w = height * 0.75
	local body = height - w -- cylinder length between the two caps
	local up = CFrame.Angles(0, 0, math.pi / 2) -- Roblox cylinders lie along X
	local root = Instance.new("Part")
	root.Name = name
	root.Shape = Enum.PartType.Cylinder
	root.Size = Vector3.new(body, w, w)
	root.CFrame = cf * up
	root.Color = look.Shell
	root.Material = Enum.Material.SmoothPlastic
	root.CanCollide, root.CanQuery, root.CanTouch, root.CastShadow = false, true, false, false
	root.Anchored = anchored
	for _, x in { body / 2, -body / 2 } do
		piece(root, Enum.PartType.Ball, Vector3.new(w, w, w), CFrame.new(x, 0, 0), look.Shell)
	end
	local inset = 0.06
	if look.Kind == "Stripes" then
		for _, x in { -body / 2, 0, body / 2 } do
			piece(
				root,
				Enum.PartType.Cylinder,
				Vector3.new(height * 0.08, w + inset, w + inset),
				CFrame.new(x, 0, 0),
				look.Pattern
			)
		end
	elseif look.Kind == "Rings" then
		piece(
			root,
			Enum.PartType.Cylinder,
			Vector3.new(body * 0.55, w + inset, w + inset),
			CFrame.new(0, 0, 0),
			look.Pattern
		)
	else -- Spots
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			local x = (if i % 2 == 0 then 0.35 else -0.35) * height
			local spot = CFrame.new(x * 0.6, math.cos(a) * w / 2, math.sin(a) * w / 2)
			piece(root, Enum.PartType.Ball, Vector3.one * (w * 0.32), spot, look.Pattern)
		end
	end
	root.Parent = parent
	return root
end

return Cocoon
