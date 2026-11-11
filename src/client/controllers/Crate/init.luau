--!strict
-- Crate  (client controller)  GREYBOX (D69; players see BASKETS, the code says crate)
--
-- OWNS: This player's side of a basket delivery:
--   * the stork (CrateIncoming), drawn only for this player: out of the sky portal, an arc
--     down to just above the pod, let go, a barrel roll and back into the portal. On the way
--     down it LEVELS UP to the rarity inside: Rare a second stork joins, Epic balloons,
--     Legendary the stork turns gold with a crown, Mythic a rainbow trail. The blanket takes
--     the rarity's colour at the last level. (Never the Boss Stork: he is the boss.)
--   * the jack-in-the-box pop when the blanket is pulled (CratePopped, everyone near);
--   * the result banner (CrateOpened), including refusals and the server-wide Mythic shout.
--   The shop is controllers/CrateShop. The server decides everything; this only draws.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local Rarities = require(ReplicatedStorage.Shared.config.Rarities)
local StorkRig = require(ReplicatedStorage.Shared.util.StorkRig)

local player = Players.LocalPlayer
local C = Palette.Core
local STORK_HEIGHT = 2.6 -- the stork's feet sit this far above the basket it carries
local SWOOP = 140 -- how far before and after the drop point the arc runs level-ish
local OUT_SECONDS = 2.6 -- drop point back into the portal
local ROLL_SECONDS = 0.7 -- the barrel roll right after letting go
local FADE = 0.35
local LEVELS = { "Rare", "Epic", "Legendary", "Mythic" } -- the level-ups, in order
local LEVEL_AT = { 0.3, 0.5, 0.68, 0.84 } -- share of the flight where each level-up lands

local Crate = {}

local gui: ScreenGui
local banner: TextLabel

local function label(parent: Instance, text: string, color: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = color
	t.TextStrokeTransparency = 0
	t.TextStrokeColor3 = C.InkPlum
	t.Parent = parent
	return t
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "Crate"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.Parent = player:WaitForChild("PlayerGui")
	banner = label(gui, "", C.CreamPaper)
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.fromScale(0.5, 0.25)
	banner.Size = UDim2.new(0.9, 0, 0, 56)
	banner.Visible = false
end

local shownAt = 0
local function show(result: any)
	if typeof(result) ~= "table" then
		return
	end
	local text, colour
	if result.Message then
		text = tostring(result.Message)
		colour = result.Colour or (Palette.Rarity :: any)[result.Rarity] or C.CreamPaper
	else
		local v = if result.Variant then result.Variant .. " " else ""
		text = tostring(result.Rarity) .. "! " .. v .. tostring(result.Name)
		colour = (Palette.Rarity :: any)[result.Rarity] or C.CreamPaper
	end
	banner.Text = text
	banner.TextColor3 = colour
	banner.Visible = true
	shownAt = os.clock()
	local mine = shownAt
	task.delay(2.8, function()
		if shownAt == mine then
			banner.Visible = false
		end
	end)
end

local function fade(model: Model, from: number, to: number, seconds: number)
	local parts = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(parts, p)
		end
	end
	local t = 0
	while t < seconds do
		t += RunService.RenderStepped:Wait()
		local v = from + (to - from) * math.min(1, t / seconds)
		for _, p in parts do
			p.LocalTransparencyModifier = v
		end
	end
end

local function bezier(a: Vector3, b: Vector3, c: Vector3, t: number): (Vector3, Vector3)
	local p = a * (1 - t) ^ 2 + b * 2 * (1 - t) * t + c * t * t
	local d = (b - a) * 2 * (1 - t) + (c - b) * 2 * t
	return p, d
end

-- the stork's body faces along the path, banked by `roll` radians
local function pose(rig: StorkRig.Rig, at: Vector3, dir: Vector3, roll: number)
	local look = if dir.Magnitude > 1e-3 then dir.Unit else Vector3.new(0, 0, -1)
	rig:moveTo(CFrame.lookAt(at, at + look) * CFrame.Angles(0, 0, roll))
end

local function rank(rarity: string): number
	for i, r in Rarities.Order do
		if r == rarity then
			return i
		end
	end
	return 1
end

local function prop(parent: Instance, shape: Enum.PartType, size: Vector3, col: Color3): Part
	local p = Instance.new("Part")
	p.Shape = shape
	p.Size = size
	p.Color = col
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CastShadow = true, false, false, false
	p.Parent = parent
	return p
end

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 110, 90)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 200, 80)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(120, 220, 120)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(90, 160, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(170, 120, 255)),
})

-- Out of the portal, a swooping arc that bottoms out just above the drop point, levelling up
-- on the way, let go, a barrel roll, and a climb back into the portal.
local function flyIn(drop: any, rarity: any, seconds: any)
	if typeof(drop) ~= "Vector3" or type(rarity) ~= "string" or typeof(seconds) ~= "number" then
		return
	end
	local portal = workspace:FindFirstChild("SkyPortal")
	local gate = if portal and portal:IsA("BasePart")
		then portal.Position
		else drop + Vector3.new(0, 250, 200)
	local low = drop + Vector3.new(0, STORK_HEIGHT, 0)
	local across = (low - gate) * Vector3.new(1, 0, 1)
	across = if across.Magnitude > 1 then across.Unit else Vector3.new(0, 0, -1)
	local side = across:Cross(Vector3.yAxis)
	local inCtrl = low - across * SWOOP
	local outCtrl = low + across * SWOOP + Vector3.new(0, SWOOP * 0.4, 0)

	local folder = Instance.new("Folder")
	folder.Name = "StorkDelivery"
	folder.Parent = workspace
	local rig = StorkRig.new("StorkBase")
	rig:play("Fly")
	local basket = prop(folder, Enum.PartType.Block, Vector3.new(5, 3, 5), C.ParcelKraft)
	basket.Material = Enum.Material.Fabric
	local blanket = prop(folder, Enum.PartType.Block, Vector3.new(5.4, 0.4, 5.4), C.CreamPaper)
	local wingman: any = nil
	local balloons: { Part } = {}
	local crown: Part? = nil
	local level = 0
	local top = rank(rarity) - 1 -- how many level-ups this delivery gets

	local function levelUp(k: number)
		local name = LEVELS[k]
		local colour = (Palette.Rarity :: any)[name]
		show({ Message = name .. "!", Colour = colour })
		if k == 1 then
			wingman = StorkRig.new("StorkBase")
			wingman:play("Fly")
		elseif k == 2 then
			for i, col in { C.Butter, C.PostboxTeal, C.StampRed } do
				local b = prop(folder, Enum.PartType.Ball, Vector3.one * 1.8, col)
				b.Name = "Balloon" .. i
				table.insert(balloons, b)
			end
		elseif k == 3 then
			local glow = Instance.new("Highlight")
			glow.FillColor = (Palette.Rarity :: any).Golden
			glow.FillTransparency = 0.25
			glow.OutlineTransparency = 1
			glow.Parent = rig.Model
			crown = prop(
				folder,
				Enum.PartType.Cylinder,
				Vector3.new(0.8, 1.6, 1.6),
				(Palette.Rarity :: any).Golden
			)
		elseif k == 4 then
			local a0 = Instance.new("Attachment")
			a0.Position = Vector3.new(-2.5, 0, 0)
			a0.Parent = basket
			local a1 = Instance.new("Attachment")
			a1.Position = Vector3.new(2.5, 0, 0)
			a1.Parent = basket
			local tr = Instance.new("Trail")
			tr.Attachment0, tr.Attachment1 = a0, a1
			tr.Lifetime = 1.2
			tr.LightEmission = 0.3
			tr.Color = RAINBOW
			tr.Parent = basket
		end
		if k == top then
			blanket.Color = colour
		end
	end

	pose(rig, gate, inCtrl - gate, 0)
	task.spawn(fade, rig.Model, 1, 0, FADE)
	local t = 0
	while t < seconds do
		t += RunService.RenderStepped:Wait()
		local s = math.min(1, t / seconds)
		while level < top and s >= LEVEL_AT[level + 1] do
			level += 1
			levelUp(level)
		end
		local u = 1 - (1 - s) ^ 2 -- fast out of the portal, slowing into the drop
		local at, dir = bezier(gate, inCtrl, low, u)
		pose(rig, at, dir, 0)
		local under = at - Vector3.new(0, STORK_HEIGHT + 1.5, 0)
		basket.CFrame = CFrame.new(under)
		blanket.CFrame = CFrame.new(under + Vector3.new(0, 1.7, 0))
		if wingman then
			pose(wingman, at + side * 6 + Vector3.new(0, 1.5 + math.sin(t * 6) * 0.4, 0), dir, 0)
		end
		for i, b in balloons do
			b.CFrame =
				CFrame.new(under + Vector3.new((i - 2) * 1.6, 6 + math.sin(t * 3 + i) * 0.3, 0))
		end
		if crown then
			crown.CFrame = CFrame.new(at + Vector3.new(0, 3.2, 0))
				* CFrame.Angles(0, 0, math.pi / 2)
		end
	end
	if top == 0 then
		blanket.Color = (Palette.Rarity :: any).Common
	end
	-- the server's basket takes over from here and falls; balloons float off
	basket:Destroy()
	blanket:Destroy()
	for _, b in balloons do
		task.spawn(function()
			local from = b.Position
			local k = 0
			while k < 1.5 and b.Parent do
				k += RunService.RenderStepped:Wait()
				b.CFrame = CFrame.new(from + Vector3.new(0, k * 14, 0))
				b.Transparency = k / 1.5
			end
		end)
	end
	t = 0
	local faded = false
	while t < OUT_SECONDS do
		t += RunService.RenderStepped:Wait()
		local s = math.min(1, t / OUT_SECONDS)
		local u = s * s -- picks up speed on the climb
		local at, dir = bezier(low, outCtrl, gate, u)
		local r = math.min(1, t / ROLL_SECONDS)
		local roll = (r * r * (3 - 2 * r)) * math.pi * 2
		pose(rig, at, dir, roll)
		if wingman then
			pose(wingman, at + side * 6, dir, -roll)
		end
		if crown then
			crown.CFrame = CFrame.new(at + Vector3.new(0, 3.2, 0))
				* CFrame.Angles(0, 0, math.pi / 2)
		end
		if not faded and t > OUT_SECONDS - FADE then
			faded = true
			task.spawn(fade, rig.Model, 0, 1, FADE)
			if wingman then
				task.spawn(fade, wingman.Model, 0, 1, FADE)
			end
		end
	end
	rig:destroy()
	if wingman then
		wingman:destroy()
	end
	folder:Destroy()
end

-- Jack-in-the-box pop: a coil shoots up out of the lid with the baby on top, overshoots,
-- bobs, then fades. Everyone near sees it (D66).
local function popOut(at: any, rarity: any)
	if typeof(at) ~= "Vector3" or type(rarity) ~= "string" then
		return
	end
	local colour = (Palette.Rarity :: any)[rarity] or C.CreamPaper
	local folder = Instance.new("Folder")
	folder.Name = "CratePop"
	local function part(shape: Enum.PartType, size: Vector3, col: Color3): Part
		local p = Instance.new("Part")
		p.Shape = shape
		p.Size = size
		p.Color = col
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored, p.CanCollide, p.CanQuery, p.CastShadow = true, false, false, false
		p.Parent = folder
		return p
	end
	local coil = part(Enum.PartType.Cylinder, Vector3.new(0.1, 1.2, 1.2), C.Butter)
	local baby = part(Enum.PartType.Ball, Vector3.one * 2.6, colour)
	folder.Parent = workspace
	local up = CFrame.Angles(0, 0, math.pi / 2)
	local t = 0
	local life = 1.6
	while t < life do
		t += RunService.RenderStepped:Wait()
		-- spring curve: shoot past 5 studs, settle back to it with a damped bob
		local h = 5 * (1 - math.exp(-t * 7) * math.cos(t * 16))
		coil.Size = Vector3.new(math.max(h, 0.1), 1.2, 1.2)
		coil.CFrame = CFrame.new(at + Vector3.new(0, h / 2, 0)) * up
		baby.CFrame = CFrame.new(at + Vector3.new(0, h + 1.3, 0))
		if t > life - 0.4 then
			local f = (t - (life - 0.4)) / 0.4
			coil.Transparency, baby.Transparency = f, f
		end
	end
	folder:Destroy()
end

function Crate.init()
	build()
	Net.on("CrateIncoming", function(drop, rarity, seconds)
		task.spawn(flyIn, drop, rarity, seconds)
	end)
	Net.on("CrateOpened", show)
	Net.on("CratePopped", function(at, rarity)
		task.spawn(popOut, at, rarity)
	end)
end

function Crate.start() end

return Crate
