--!strict
-- KnifeFlip  (client controller)  Skullduggery
--
-- OWNS: the Godly butterfly knife's flip in the hand (the catalogue, signed off 2026-12-17: OBSIDIAN
--   "flips open and shut in the hand"; the user's ladder: "godlies will be having animations").
--   A knife template tagged "KnifeFlip" (WeaponModels.Butterfly_Obsidian) is a balisong: a Blade
--   and two handles, each handle on its own pin at the blade's tang. While its owner holds it
--   (services/Night/hands sets the knife's "Held"), every few seconds the blade swings a full turn
--   round the held handle's pin and the bite handle whirls round its own pin behind it, landing
--   back open. (A real balisong's close-and-open, two half swings each way, was tried the same day
--   and the user kept this one: "I don't like the new butterfly animation. Just keep the old one.")
--   Drawn on each screen from the parts' own welds (a client's C0 never goes back to the server),
--   so it's smooth at any ping; far away it's skipped.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local TAG = "KnifeFlip"
-- seconds a flip takes, and the wait between flips
local FLIP = 0.62
local WAIT_MIN, WAIT_MAX = 2.2, 4
-- the bite handle trails the blade by this much of the flip
local TRAIL = 0.18
-- not drawn past this far from the camera (studs)
local RANGE = 70

local KnifeFlip = {}

type Joint = { weld: Weld, base: CFrame }
type Knife = {
	model: Model,
	blade: { Joint }, -- the blade and what rides on it (the extras at its guard)
	bite: Joint,
	pinHeld: Vector3, -- in the Root's space
	pinBite: Vector3,
	nextAt: number,
	started: number?,
}

local knives: { [Model]: Knife } = {}

local function joint(p: Instance?): Joint?
	local w = p and p:FindFirstChild("Hold")
	if w and w:IsA("Weld") then
		return { weld = w, base = w.C0 }
	end
	return nil
end

-- a handle's pin: through its blade end (its -Y end in the Root's space), a little in
local function pin(j: Joint, part: BasePart): Vector3
	local c = j.base.Position
	return Vector3.new(c.X, c.Y - part.Size.Y / 2 + part.Size.Y * 0.04, c.Z)
end

-- every part and its weld here yet? (a model reaches a screen before its parts do: the template's
-- "Parts" says how many it has)
local function whole(m: Model): boolean
	local n = 0
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and (p.Name == "Root" or p:FindFirstChild("Hold")) then
			n += 1
		end
	end
	return n >= (m:GetAttribute("Parts") or math.huge) :: number
end

local waiting: { [Model]: RBXScriptConnection } = {}

local function add(m: Instance)
	if not m:IsA("Model") or knives[m] or waiting[m] then
		return
	end
	if not whole(m) then
		waiting[m] = m.DescendantAdded:Connect(function()
			if whole(m) then
				waiting[m]:Disconnect()
				waiting[m] = nil
				add(m)
			end
		end)
		return
	end
	local held = m:FindFirstChild("Handle") :: BasePart?
	local biteP = m:FindFirstChild("BiteHandle") :: BasePart?
	local heldJ, biteJ = joint(held), joint(biteP)
	if held == nil or biteP == nil or heldJ == nil or biteJ == nil then
		return
	end
	local blade = {}
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and (p.Name == "Blade" or p:GetAttribute("Extra") == true) then
			local j = joint(p)
			if j then
				table.insert(blade, j)
			end
		end
	end
	knives[m] = {
		model = m,
		blade = blade,
		bite = biteJ,
		pinHeld = pin(heldJ, held),
		pinBite = pin(biteJ, biteP),
		nextAt = os.clock() + WAIT_MIN,
	}
end

local function ease(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- a turn of `a` radians about the Root's X axis through `at`
local function about(at: Vector3, a: number): CFrame
	return CFrame.new(at) * CFrame.Angles(a, 0, 0) * CFrame.new(-at)
end

local function pose(k: Knife, t: number)
	local a = math.pi * 2 * ease(t)
	local b = -math.pi * 2 * ease((t - TRAIL) / (1 - TRAIL))
	local turn = about(k.pinHeld, a)
	for _, j in k.blade do
		j.weld.C0 = turn * j.base
	end
	-- the bite handle's pin rides on the blade; the handle whirls round it the other way
	local moved = turn * k.pinBite
	k.bite.weld.C0 = CFrame.new(moved)
		* CFrame.Angles(a + b, 0, 0)
		* CFrame.new(-k.pinBite)
		* k.bite.base
end

local function rest(k: Knife)
	for _, j in k.blade do
		j.weld.C0 = j.base
	end
	k.bite.weld.C0 = k.bite.base
end

function KnifeFlip.start()
	for _, m in CollectionService:GetTagged(TAG) do
		add(m)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(m)
		knives[m :: Model] = nil
		local w = waiting[m :: Model]
		if w then
			w:Disconnect()
			waiting[m :: Model] = nil
		end
	end)
	RunService.RenderStepped:Connect(function()
		if next(knives) == nil then
			return
		end
		local now = os.clock()
		local cam = workspace.CurrentCamera
		for m, k in knives do
			local root = m:FindFirstChild("Root") :: BasePart?
			local near = root ~= nil
				and cam ~= nil
				and (root.Position - cam.CFrame.Position).Magnitude < RANGE
			if m:GetAttribute("Held") ~= true or not near or not m:IsDescendantOf(workspace) then
				if k.started then
					k.started = nil
					rest(k)
				end
				k.nextAt = math.max(k.nextAt, now + 0.6)
			elseif k.started then
				local t = (now - k.started) / FLIP
				if t >= 1 then
					k.started = nil
					rest(k)
					k.nextAt = now + WAIT_MIN + math.random() * (WAIT_MAX - WAIT_MIN)
				else
					pose(k, t)
				end
			elseif now >= k.nextAt then
				k.started = now
			end
		end
	end)
end

return KnifeFlip
