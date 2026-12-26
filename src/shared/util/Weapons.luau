--!strict
-- util/Weapons  (shared)  Skullduggery
--
-- (services/Night/weapons until 2026-12-07: shared since, so the shop and the inventory show the
-- real knife and revolver in each skin, controllers/Wardrobe/picture)
--
-- THE KNIFE AND THE REVOLVER every skeleton carries (the user, 2026-12-06:
-- "now we'll make proper gun and knife models"; "the gun should maybe be on the hip and the knife on
-- the back"). Each is a Model whose
-- "Root" (an invisible point) is where it is held: Night/hands welds the Root to the hand, the
-- hip or the back. No holster or sheath: worn bare, so a weapon skin shows (the user, 2026-12-06:
-- "should not be sheathed, should be bare so skins are visible").
--
-- Each weapon's own space: -Y is where it points (the barrel, the blade); -Z is its top (a held
--   hand points along its own -Y with its -Z up). The revolver's Root is the middle of its grip,
--   the knife's the middle of its handle: both are in the fist.
-- `k` scales everything to the hand it is made for (a skeleton at scale 1.6 has a 0.88 hand).

-- MODELLED WEAPONS (2026-12-16; the user: "I've also inserted Dio knife, which will be our basic
-- knife, karambit... and a butterfly one... for revolver, I have a revolver, and that would be the
-- basic revolver, but also the base for our skins"): saved in the place, in
-- ReplicatedStorage.WeaponModels (not in src: a mesh can't be made from a script), one Model each
-- ("Knife", "Karambit", "Butterfly", "Revolver"), laid out in the same space as the built ones below
-- (its "Root" in the fist, -Y the point, -Z the top) and sized for k = 1. The revolver keeps an
-- invisible "Barrel" down its bore, -X at the muzzle, for the aim and the shot. A skin names its
-- model (config/Cosmetics `model`).
-- THE REVOLVER SKINS' MODELS (2026-12-18; the user approved the twelve and imported them in one
-- file): "Revolver_<Skin>", each a clone of the user's revolver's Root and Barrel (same scale)
-- with the re-unwrapped body and cylinder painted in the skin, plus its own pieces ("Extra"),
-- lined up with the old body by overlaying both in Studio. The built-from-parts revolver and its
-- paint went with them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Weapons = {}

-- LIT ON THEIR OWN (the user, 2026-12-16: "since the map is dark, you can't really see the details
-- on the revolver or the knives... add some lighting only to the weapons, nothing else"): a light
-- would light the bones and floor round them too, so each mesh is drawn this much brighter than its
-- texture instead (a SpecialMesh's VertexColor: the templates' meshes are Parts with SpecialMeshes
-- for it). Tried first, and no good: a SurfaceAppearance's emissive drew another creator's texture
-- flat grey, and Neon leaves a texture as dark as it was (2026-12-16, in Play).
local GLOW = 2.6
-- THE KNIFE SKINS' MODELS (2026-12-17; the user approved the twelve: "Approved, export them"): one
-- template a skin in WeaponModels, "<Shape>_<Skin>" (Knife_Camo, Karambit_Midnight...), the
-- re-unwrapped mesh with the skin painted into one texture. Painted art already carries its own
-- light and shade, so the whole thing is drawn evenly brighter by the template's "Glow" attribute
-- (no steel tint on top: it would turn a print blue), extras included.

-- a modelled weapon at size `k`, or nil (no such model)
local function modelled(name: string?, k: number): Model?
	local folder = if name then ReplicatedStorage:FindFirstChild("WeaponModels") else nil
	local template = folder and folder:FindFirstChild(name :: string)
	if template == nil or not template:IsA("Model") then
		return nil
	end
	local m = template:Clone()
	m:ScaleTo(m:GetScale() * k)
	local glow = m:GetAttribute("Glow")
	for _, s in m:GetDescendants() do
		if s:IsA("SpecialMesh") then
			s.VertexColor = Vector3.one * (if type(glow) == "number" then glow else GLOW)
		end
	end
	return m
end

local function root(name: string): (Model, Part)
	local m = Instance.new("Model")
	m.Name = name
	local r = Instance.new("Part")
	r.Name = "Root"
	r.Size = Vector3.new(0.05, 0.05, 0.05)
	r.Transparency = 1
	r.CanCollide = false
	r.CanQuery = false
	r.CanTouch = false
	r.Massless = true
	r.CastShadow = false
	r.Parent = m
	m.PrimaryPart = r
	return m, r
end

-- THE REVOLVER: every revolver skin is a modelled one (WeaponModels "Revolver_<Skin>"); a skin
-- whose model is missing is held as the basic BLUED, so nobody is ever empty-handed
function Weapons.revolver(k: number, model: string?): Model
	local made = modelled(model, k) or modelled("Revolver_Blued", k)
	if made then
		made.Name = "Revolver"
		return made
	end
	return (root("Revolver"))
end

-- THE KNIFE: every knife skin is a modelled one (WeaponModels "<Shape>_<Skin>"); a skin whose
-- model is missing is held as the basic one, so nobody is ever empty-handed
function Weapons.knife(k: number, model: string?): Model
	local made = modelled(model, k) or modelled("Knife_Steel", k)
	if made then
		made.Name = "Knife"
		return made
	end
	return (root("Knife"))
end

-- turned to show its side (to -Z), knives point up; the offset from its middle
function Weapons.sideOn(m: Model, kind: string): CFrame
	local key = (
		m:FindFirstChild("Body")
		or m:FindFirstChild("Handle")
		or m:FindFirstChild("Blade")
	) :: BasePart?
	local turn = CFrame.identity
	if kind ~= "hat" and key then
		turn = CFrame.Angles(0, -math.pi / 2, 0)
		if kind == "knife" then
			turn *= CFrame.Angles(math.pi, 0, 0)
		end
		turn *= key.CFrame:ToObjectSpace(m:GetPivot())
	end
	m:PivotTo(turn)
	local box = m:GetBoundingBox()
	return CFrame.new(-box.Position) * turn
end

return Weapons
