--!strict
-- OutlineLod  (client controller)
--
-- OWNS: keeping the skeletons' black outlines at least MIN_PX pixels wide at any camera
--   distance (this screen only).
-- WHY: the outlines are inverted-hull shells (a black copy of each bone, inflated ~0.04 studs,
--   tagged with the attribute OutlineOf = the bone's name). Their width is fixed in studs, so
--   it shrinks on screen as the camera pulls back. Under ~1 px the line breaks into dashes
--   and checker speckle (measured 2026-11-24: 0.7 px at 24 studs; the user's "blurry skull").
-- HOW: per model, work out how many studs MIN_PX is at its distance, and grow each shell's
--   Size by the missing thickness on every axis. Close up nothing changes; the shells only
--   grow when the camera is far. Size is a local write, so other players are unaffected.
-- Anyone who swaps a bone or outline mesh (bone-slot cosmetics) just writes the new Size:
--   a Size this controller didn't write is taken as the new base.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)

local log = Logger.new("OutlineLod")

local MIN_PX = 1.5 -- narrowest outline allowed on screen, in pixels
local MAX_GROW = 0.1 -- studs; the most a shell grows per side (any more and the bones go black)
-- Past this the shells would have to be thicker than the bones to stay solid, so they are
-- hidden and a Highlight draws the outline instead: a screen-space silhouette line that stays
-- the same pixel width at any distance (no inner lines, but the skeleton is small by then).
-- Hiding them with no replacement lost the lines entirely (the user, 2026-11-24).
-- In studs of line width needed; shells come back under SHOW_AT so it doesn't flicker.
local HIDE_AT = 0.14
local SHOW_AT = 0.13
local STEP = 0.005 -- studs; growth is rounded to this so small zooms don't resize every frame
local CHECK = 0.05 -- seconds between checks

type Shell = {
	part: BasePart,
	bone: BasePart,
	size0: Vector3, -- the shell's own Size (not grown)
	boneSize: Vector3, -- the bone's Size when size0 was read
	base: number, -- the shell's own thickness in studs (thinnest axis)
	grow: number, -- growth currently applied, studs per side
	lastSet: Vector3?, -- the Size this controller last wrote
}

type Rig = { model: Model, shells: { Shell }, dirty: boolean, hidden: boolean, far: Highlight? }

local OutlineLod = {}

local rigs: { [Model]: Rig } = {}

local function read(shell: Shell)
	shell.size0 = shell.part.Size
	-- recorded on the shell, so a copy of the body (the Foyer mirror's) can start from the true
	-- thickness instead of whatever growth was on it the moment it was copied
	shell.part:SetAttribute("OutlineBase", shell.size0)
	shell.boneSize = shell.bone.Size
	local d = (shell.size0 - shell.boneSize) / 2
	shell.base = math.max(0, math.min(d.X, d.Y, d.Z))
	shell.grow = 0
	shell.lastSet = nil
end

local function collect(rig: Rig)
	local keep: { [BasePart]: Shell } = {}
	for _, s in rig.shells do
		keep[s.part] = s
	end
	rig.shells = {}
	for _, d in rig.model:GetDescendants() do
		local boneName = d:GetAttribute("OutlineOf")
		if d:IsA("BasePart") and type(boneName) == "string" and d.Parent then
			local bone = d.Parent:FindFirstChild(boneName)
			if bone and bone:IsA("BasePart") then
				local s = keep[d]
				if not s then
					s = {
						part = d,
						bone = bone,
						size0 = d.Size,
						boneSize = bone.Size,
						base = 0,
						grow = 0,
						lastSet = nil,
					}
					read(s)
				end
				table.insert(rig.shells, s)
			end
		end
	end
	rig.dirty = false
end

local function track(model: Model)
	if rigs[model] then
		return
	end
	local rig: Rig = { model = model, shells = {}, dirty = true, hidden = false }
	rigs[model] = rig
	model.DescendantAdded:Connect(function()
		rig.dirty = true
	end)
	model.DescendantRemoving:Connect(function()
		rig.dirty = true
	end)
	model.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			rigs[model] = nil
		end
	end)
end

local function watchPlayer(player: Player)
	if player.Character then
		track(player.Character)
	end
	player.CharacterAdded:Connect(track)
end

local function update(cam: Camera)
	local at = cam.CFrame.Position
	-- pixels per stud at distance d is k / d
	local k = cam.ViewportSize.Y / (2 * math.tan(math.rad(cam.FieldOfView) / 2))
	if k <= 0 then
		return
	end
	local mine = Players.LocalPlayer.Character
	for model, rig in rigs do
		-- (YOURS IS LEFT ALONE WHILE A SCENE HAS THE CAMERA: far off for the tour's opening, its lines
		-- were hidden and then brought back as the camera came home, and each change draws the whole
		-- body again, gone for a moment: the user, 2026-12-24)
		if model == mine and cam.CameraType == Enum.CameraType.Scriptable then
			continue
		end
		local fresh = rig.dirty
		if fresh then
			collect(rig)
		end
		local root = model.PrimaryPart or model:FindFirstChild("Head")
		if root and root:IsA("BasePart") and #rig.shells > 0 then
			local need = MIN_PX * (root.Position - at).Magnitude / k
			local hide = if rig.hidden then need > SHOW_AT else need > HIDE_AT
			if hide ~= rig.hidden or fresh then
				rig.hidden = hide
				for _, s in rig.shells do
					s.part.LocalTransparencyModifier = if hide then 1 else 0
				end
				if hide and not rig.far then
					local h = Instance.new("Highlight")
					h.Name = "OutlineLodFar"
					h.FillTransparency = 1
					h.OutlineColor = Color3.new(0, 0, 0)
					h.OutlineTransparency = 0
					h.DepthMode = Enum.HighlightDepthMode.Occluded
					h.Parent = model
					rig.far = h
				end
				if rig.far then
					rig.far.Enabled = hide
				end
			end
			for _, s in rig.shells do
				local size = s.part.Size
				if
					(s.lastSet and size ~= s.lastSet)
					or (not s.lastSet and size ~= s.size0)
					or s.bone.Size ~= s.boneSize
				then
					read(s) -- someone else resized it (mesh swap, ScaleTo): that is the new base
				end
				local grow = math.clamp(need - s.base, 0, MAX_GROW)
				grow = math.floor(grow / STEP + 0.5) * STEP
				if grow ~= s.grow then
					s.grow = grow
					local target = s.size0 + Vector3.one * (2 * grow)
					s.part.Size = target
					s.lastSet = target
				end
			end
		end
	end
end

-- another body to keep outlined, e.g. the Foyer mirror's copy of a skeleton (controllers/Mirror)
OutlineLod.track = track

function OutlineLod.init() end

function OutlineLod.start()
	for _, p in Players:GetPlayers() do
		watchPlayer(p)
	end
	Players.PlayerAdded:Connect(watchPlayer)
	log:info("started", { minPx = MIN_PX })

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < CHECK then
			return
		end
		acc = 0
		local cam = workspace.CurrentCamera
		if cam then
			update(cam)
		end
	end)
end

return OutlineLod
