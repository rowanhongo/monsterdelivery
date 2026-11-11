--!strict
-- Crate  (client controller)  GREYBOX (D69; players see BASKETS, the code says crate)
--
-- OWNS: This player's side of a basket delivery:
--   * the delivery (CrateIncoming), drawn only for this player: TWO storks come out of the
--     sky portal carrying the basket between them (every basket, cheap or dear: buying is not
--     the main game), arc down to just above the pod, let go, barrel-roll apart and fly back.
--     The blanket is cream in the air; after it lands the server cycles it through the rarity
--     colours and stops on yours (D70);
--   * the jack-in-the-box pop when the blanket is pulled (CratePopped, everyone near);
--   * the result banner (CrateOpened), including refusals and the server-wide Mythic shout.
--   The shop is controllers/CrateShop. The server decides everything; this only draws.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local StorkRig = require(ReplicatedStorage.Shared.util.StorkRig)

local player = Players.LocalPlayer
local C = Palette.Core
local STORK_HEIGHT = 2.6 -- the stork's feet sit this far above the basket it carries
local SWOOP = 140 -- how far before and after the drop point the arc runs level-ish
local OUT_SECONDS = 2.6 -- drop point back into the portal
local ROLL_SECONDS = 0.7 -- the barrel roll right after letting go
local FADE = 0.35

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

local function prop(parent: Instance, size: Vector3, col: Color3): Part
	local p = Instance.new("Part")
	p.Size = size
	p.Color = col
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CastShadow = true, false, false, false
	p.Parent = parent
	return p
end

-- Two storks out of the portal, carrying the basket between them on a swooping arc that
-- bottoms out just above the drop point; they let go, barrel-roll apart and climb back in.
-- The blanket is plain cream: the rarity is revealed after landing (server colour cycle).
local function flyIn(drop: any, seconds: any)
	if typeof(drop) ~= "Vector3" or typeof(seconds) ~= "number" then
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
	local storks = {}
	for i = 1, 2 do
		local rig = StorkRig.new("StorkBase")
		rig:play("Fly")
		storks[i] = rig
		task.spawn(fade, rig.Model, 1, 0, FADE)
	end
	local SPREAD = 3.2 -- each stork this far to the side of the basket
	local basket = prop(folder, Vector3.new(5, 3, 5), C.ParcelKraft)
	basket.Material = Enum.Material.Fabric
	local blanket = prop(folder, Vector3.new(5.4, 0.4, 5.4), C.CreamPaper)

	local t = 0
	while t < seconds do
		t += RunService.RenderStepped:Wait()
		local s = math.min(1, t / seconds)
		local u = 1 - (1 - s) ^ 2 -- fast out of the portal, slowing into the drop
		local at, dir = bezier(gate, inCtrl, low, u)
		for i, rig in storks do
			local k = if i == 1 then -1 else 1
			pose(rig, at + side * SPREAD * k + Vector3.new(0, math.sin(t * 6 + i) * 0.3, 0), dir, 0)
		end
		local under = at - Vector3.new(0, STORK_HEIGHT + 1.5, 0)
		basket.CFrame = CFrame.new(under)
		blanket.CFrame = CFrame.new(under + Vector3.new(0, 1.7, 0))
	end
	-- the server's basket takes over from here and falls
	basket:Destroy()
	blanket:Destroy()
	t = 0
	local faded = false
	while t < OUT_SECONDS do
		t += RunService.RenderStepped:Wait()
		local s = math.min(1, t / OUT_SECONDS)
		local u = s * s -- picks up speed on the climb
		local at, dir = bezier(low, outCtrl, gate, u)
		local r = math.min(1, t / ROLL_SECONDS)
		local roll = (r * r * (3 - 2 * r)) * math.pi * 2
		for i, rig in storks do
			local k = if i == 1 then -1 else 1
			-- they peel apart as they roll, mirror images of each other
			pose(rig, at + side * (SPREAD + s * 6) * k, dir, roll * k)
		end
		if not faded and t > OUT_SECONDS - FADE then
			faded = true
			for _, rig in storks do
				task.spawn(fade, rig.Model, 0, 1, FADE)
			end
		end
	end
	for _, rig in storks do
		rig:destroy()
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
	Net.on("CrateIncoming", function(drop, seconds)
		task.spawn(flyIn, drop, seconds)
	end)
	Net.on("CrateOpened", show)
	Net.on("CratePopped", function(at, rarity)
		task.spawn(popOut, at, rarity)
	end)
end

function Crate.start() end

return Crate
