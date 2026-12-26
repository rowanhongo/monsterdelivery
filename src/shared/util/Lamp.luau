--!strict
-- util/Lamp  (shared)  Skullduggery
--
-- THE LANTERN everyone carries while the lights are on (the user, 2026-12-26: "people run around with the
-- lamp"; then of the first one: "looks nothing like the one in the advertising thumbnail... make it look as
-- good"): the hurricane lantern of that picture, modelled in Blender (Desktop\Roblox Assets\Skullduggery\
-- Lamp\lantern.py) and kept as ReplicatedStorage.Lantern: Body, Glass, Flame. Its "Root" (an invisible
-- point) is the top of the wire handle, in the fist; it hangs down -Y. controllers/Night/lamps keeps it
-- upright and burns its flame.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lamp = {}

-- how tall each one is, and how far its middle is under the fist, in studs (lantern.py prints them)
local TALL = { Body = 2.0652, Glass = 0.526, Flame = 0.289 }
local DOWN = { Body = 1.0161, Glass = 1.3214, Flame = 1.3782 }

export type Made = { model: Model, root: BasePart }

function Lamp.new(k: number): Made
	local m = Instance.new("Model")
	m.Name = "Lamp"
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.one * 0.05
	root.Transparency = 1
	root.CanCollide, root.CanQuery, root.CanTouch = false, false, false
	root.Massless = true
	root.Parent = m
	m.PrimaryPart = root
	local source = ReplicatedStorage:FindFirstChild("Lantern")
	if source == nil then
		-- (not in the place: a round goes on without lamps rather than not at all)
		warn("[Lamp] ReplicatedStorage.Lantern is missing: import Lantern.fbx")
		return { model = m, root = root }
	end
	local function piece(name: string, from: string, scale: number, down: number): BasePart
		local p = (source:FindFirstChild(from, true) :: MeshPart):Clone()
		p.Name = name
		p.Size *= TALL[from] / p.Size.Y * k * scale
		p.Anchored = false
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.Massless = true
		p.CastShadow = false
		local w = Instance.new("Weld")
		w.Part0 = root
		w.Part1 = p
		w.C0 = CFrame.new(0, -down * k, 0)
		w.Parent = p
		p.CFrame = root.CFrame * w.C0
		p.Parent = m
		return p
	end
	piece("Body", "Body", 1, DOWN.Body)
	local glass = piece("Glass", "Glass", 1, DOWN.Glass)
	glass.Material = Enum.Material.Neon
	glass.Color = Color3.fromHex("#FF7A1E")
	glass.Transparency = 0.66
	-- the flame: a hot heart in an orange tongue
	local flame = piece("Flame", "Flame", 1.15, DOWN.Flame - 0.02)
	flame.Material = Enum.Material.Neon
	flame.Color = Color3.fromHex("#FF6A10")
	flame.Transparency = 0.25
	local core = piece("Core", "Flame", 0.7, DOWN.Flame + 0.04)
	core.Material = Enum.Material.Neon
	core.Color = Color3.fromHex("#FFD9A0")
	return { model = m, root = root }
end

return Lamp
