--!strict
-- BuildBubble  (client controller)
--
-- OWNS: the round thought bubble that pops out of a pod owner's headshot icon (Station's
--   OwnerIcon) while they're at the Baby Workshop: the baby they're building, turning
--   slowly, and a hammer badge. Sized in studs and growing (and rising) further away, so it
--   stays readable across the deck. Everyone sees everyone's (yours
--   too). The server keeps the look on the pod's Bench part (attributes BuildLook = JSON,
--   Builder = name; Workshop service, WorkshopPreview); this only draws it. Hidden past
--   MAX_DISTANCE studs.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BabyLook = require(ReplicatedStorage.Shared.util.BabyLook)
local Palette = require(ReplicatedStorage.Shared.config.Palette)

local C = Palette.Core
local HEIGHT = 11 -- studs above the bench (when the pod has no owner icon)
local ICON_SIDE = 8 -- beside the owner's icon: this far to the right of it, on screen
local ICON_UP = 5 -- and this far up
local MAX_DISTANCE = 220
local SPIN = 0.8 -- radians a second
local BABY_SCALE = 0.8 -- the baby fits inside the circle
local CIRCLE_UP = 1.05 -- the circle's centre sits this far above the billboard's
-- further away it grows (up to GROW_MAX times) and rises, so it stays clear from across the deck
local NEAR = 35 -- studs: normal size closer than this
local GROW_MAX = 2.6
local RISE = 5 -- extra studs up at full growth

local BuildBubble = {}

type Bubble = {
	Gui: BillboardGui,
	Model: Model?,
	Born: number,
	Scale: number,
	Anchor: BasePart, -- the owner's headshot icon over the pod (or the bench if none)
}
local bubbles: { [BasePart]: Bubble } = {}
local folder: Folder

-- a small round thought bubble sized in studs (so it shrinks with distance like the world
-- does): the baby inside, a hammer badge, two little dots down to the bench
local SIZE = 6 -- studs across

-- the part the pod's owner icon floats on (Station: OwnerMark), so the bubble is theirs
local function anchorOf(bench: BasePart): BasePart
	local pod = bench:FindFirstAncestorWhichIsA("Model") and bench.Parent
	while pod and pod.Parent ~= workspace:FindFirstChild("Pods") do
		pod = pod.Parent
	end
	local mark = pod and pod:FindFirstChild("OwnerMark", true)
	return if mark and mark:IsA("BasePart") then mark else bench
end

local function make(bench: BasePart): Bubble
	local anchor = anchorOf(bench)
	local bb = Instance.new("BillboardGui")
	bb.Name = "BuildBubble"
	bb.Adornee = anchor
	bb.Size = UDim2.fromScale(SIZE, SIZE * 1.35)
	bb.MaxDistance = MAX_DISTANCE
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	local circle = Instance.new("Frame")
	circle.Size = UDim2.fromScale(1, 1 / 1.35)
	circle.BackgroundColor3 = C.CreamPaper
	circle.Parent = bb
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = circle
	local stroke = Instance.new("UIStroke")
	stroke.Color = C.InkPlum
	stroke.Thickness = 3
	stroke.Parent = circle
	-- thought dots
	for k, d in { 0.16, 0.1 } do
		local dot = Instance.new("Frame")
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.fromScale(0.2 - k * 0.12, 1 / 1.35 + k * 0.1)
		dot.Size = UDim2.fromScale(d, d)
		dot.SizeConstraint = Enum.SizeConstraint.RelativeXX
		dot.BackgroundColor3 = C.CreamPaper
		dot.Parent = bb
		local dc = Instance.new("UICorner")
		dc.CornerRadius = UDim.new(0.5, 0)
		dc.Parent = dot
		local ds = Instance.new("UIStroke")
		ds.Color = C.InkPlum
		ds.Thickness = 2
		ds.Parent = dot
	end
	-- hammer badge: "working on something"
	local badge = Instance.new("TextLabel")
	badge.AnchorPoint = Vector2.new(1, 0)
	badge.Position = UDim2.fromScale(1.02, -0.02)
	badge.Size = UDim2.fromScale(0.32, 0.32)
	badge.BackgroundColor3 = C.Butter
	badge.Font = Enum.Font.FredokaOne
	badge.TextScaled = true
	badge.Text = "🔨"
	badge.Parent = circle
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(0.5, 0)
	bc.Parent = badge
	local bs = Instance.new("UIStroke")
	bs.Color = C.InkPlum
	bs.Thickness = 2
	bs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bs.Parent = badge
	bb.Parent = bench
	return { Gui = bb, Model = nil, Born = os.clock(), Scale = 1, Anchor = anchor }
end

local function update(bench: BasePart)
	local json = bench:GetAttribute("BuildLook")
	local b = bubbles[bench]
	if type(json) ~= "string" then
		if b then
			if b.Model then
				b.Model:Destroy()
			end
			b.Gui:Destroy()
			bubbles[bench] = nil
		end
		return
	end
	local ok, look = pcall(HttpService.JSONDecode, HttpService, json)
	if not ok or type(look) ~= "table" then
		return
	end
	if b == nil then
		b = make(bench)
		bubbles[bench] = b
	end
	local bubble = b :: Bubble
	if bubble.Model then
		bubble.Model:Destroy()
	end
	-- a real little baby in the world, kept just in front of the circle (a ViewportFrame in a
	-- BillboardGui doesn't draw)
	local m = BabyLook.build(look)
	m:ScaleTo(BABY_SCALE * bubble.Scale)
	m.Parent = folder
	bubble.Model = m
end

local function watch(bench: Instance)
	if bench.Name ~= "Bench" or not bench:IsA("BasePart") then
		return
	end
	bench:GetAttributeChangedSignal("BuildLook"):Connect(function()
		update(bench)
	end)
	update(bench)
end

function BuildBubble.init() end

function BuildBubble.start()
	folder = Instance.new("Folder")
	folder.Name = "BuildBubbleBabies"
	folder.Parent = workspace
	task.spawn(function()
		local pods = workspace:WaitForChild("Pods")
		pods.DescendantAdded:Connect(watch)
		for _, d in pods:GetDescendants() do
			watch(d)
		end
	end)
	local angle = 0
	RunService.RenderStepped:Connect(function(dt)
		angle += dt * SPIN
		for bench, b in bubbles do
			if bench.Parent == nil then
				if b.Model then
					b.Model:Destroy()
				end
				b.Gui:Destroy()
				bubbles[bench] = nil
			elseif b.Model then
				local cam = workspace.CurrentCamera.CFrame.Position
				local dist = (cam - b.Anchor.Position).Magnitude
				local k = math.clamp(dist / NEAR, 1, GROW_MAX)
				local pop = math.min(1, (os.clock() - b.Born) / 0.2) -- pops in when it appears
				local rise = (k - 1) / (GROW_MAX - 1) * RISE
				local onIcon = b.Anchor ~= bench
				-- beside the icon (screen-relative, like the icon itself) or above the bench
				local side = if onIcon then ICON_SIDE + SIZE * (k - 1) / 2 else 0
				local up = if onIcon then ICON_UP + rise else HEIGHT + rise
				b.Gui.StudsOffsetWorldSpace = Vector3.zero
				-- a stud toward the camera so it always draws in front of the icon (equal depths flicker)
				b.Gui.StudsOffset = Vector3.new(side, up, if onIcon then 1.5 else 0)
				b.Gui.Size = UDim2.fromScale(SIZE * k * pop, SIZE * 1.35 * k * pop)
				local want = k * pop
				if math.abs(want - b.Scale) / b.Scale > 0.04 then
					b.Scale = want
					b.Model:ScaleTo(math.max(0.05, BABY_SCALE * want))
				end
				local camCf = workspace.CurrentCamera.CFrame
				local centre = b.Anchor.Position
					+ camCf.RightVector * side
					+ camCf.UpVector * (up + CIRCLE_UP * k)
				local toCam = cam - centre
				local far = dist > MAX_DISTANCE
				for _, part in b.Model:GetChildren() do
					if part:IsA("BasePart") then
						part.LocalTransparencyModifier = if far then 1 else 0
					end
				end
				-- face the camera (yaw only) with a gentle sway, a little in front of the circle
				local flat = Vector3.new(toCam.X, 0, toCam.Z)
				local yaw = if flat.Magnitude > 0.01 then math.atan2(-flat.X, -flat.Z) else 0
				b.Model:PivotTo(
					CFrame.new(centre + toCam.Unit * 1.5 * k - Vector3.new(0, 0.4 * k, 0))
						* CFrame.Angles(0, yaw + math.sin(angle) * 0.5, 0)
				)
			end
		end
	end)
end

return BuildBubble
