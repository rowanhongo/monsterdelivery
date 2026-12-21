--!strict
-- util/Bones  (shared)  Skullduggery
--
-- Which parts of a skeleton are its BONES, the parts a bone colour paints (services/Bodies on the
-- real bodies, controllers/Night/reveal on the role card's copy): not its black outlines, its eyes,
-- its sockets or its root, nor anything it wears (an Outfit accessory, a wardrobe "WornHat").

local Bones = {}

function Bones.isBone(p: BasePart): boolean
	if p.Name == "HumanoidRootPart" or p.Name == "EyeGlow" or p.Name == "SocketsDark" then
		return false
	end
	if string.find(p.Name, "Outline", 1, true) then
		return false
	end
	return p:FindFirstAncestorOfClass("Accessory") == nil and p:FindFirstAncestor("WornHat") == nil
end

-- every bone of `model` this colour
function Bones.paint(model: Instance, colour: Color3)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and Bones.isBone(d) then
			d.Color = colour
		end
	end
end

return Bones
