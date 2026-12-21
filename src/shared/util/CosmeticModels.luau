--!strict
-- util/CosmeticModels  (shared)  Skullduggery
--
-- THE HATS of config/Cosmetics (the pets, built from parts here, went 2026-12-18). Each is a Model
-- whose "Root" (an invisible point) is where it goes: the middle of its underside, sat on the
-- skull's HatAttachment. Built at `s` = 1 for the skeleton's own skull (0.83 studs wide);
-- services/Wardrobe scales by the skull it sits on.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmeticModels = {}

-- THE HATS (2026-12-18; the user chose them modelled "like the knives"): painted models made in
-- Blender (Desktop\Roblox Assets\Skullduggery\Hats\source), one template each in
-- ReplicatedStorage.HatModels, saved in the place (a mesh can't be made from a script). Each was
-- fitted on the skeleton's own skull: its Root is the middle of its underside, its "Seat" how far
-- that sits below the top of the skull. Its moving pieces have a "Motion" (controllers/
-- CosmeticMotion).
function CosmeticModels.hat(id: string, s: number?): Model?
	local folder = ReplicatedStorage:FindFirstChild("HatModels")
	local template = folder and folder:FindFirstChild(id)
	if template == nil or not template:IsA("Model") then
		return nil
	end
	local m = template:Clone()
	m:ScaleTo(m:GetScale() * (s or 1))
	return m
end

return CosmeticModels
