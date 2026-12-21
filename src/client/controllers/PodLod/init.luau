--!strict
-- PodLod  (client controller)
--
-- OWNS: hiding the small parts of pods your camera is far from. The twelve pods sit round the
--   lobby, all inside the loading radius, at ~525 parts each (railing spindles, post caps,
--   planks, the chute and bench pieces): ~6,300 parts drawn wherever you stand. On a slow PC
--   that load queued the input (the camera kept turning a second after you let go). Past FAR
--   studs a part under SMALL studs is a few pixels, so it's hidden here (this screen only;
--   collision and everyone else's view are unchanged), and shown again as you come closer.
-- BRIDGES are left alone: only owned pods have one (Station parks a free pod's bridge in
--   ServerStorage), and those always show.

local FAR = 85 -- studs from the camera to the pod's centre
local NEAR = 75 -- shown again under this (a gap, so it doesn't flicker at the edge)
local SMALL = 2.2 -- a part's longest side under this counts as detail
local CHECK = 0.4 -- seconds between checks

type Pod = {
	folder: Instance,
	index: number,
	centre: Vector3,
	parts: { BasePart },
	hidden: boolean,
	dirty: boolean,
}

local PodLod = {}

local pods: { [Instance]: Pod } = {}

local function collect(p: Pod)
	p.parts = {}
	local sum, n = Vector3.zero, 0
	local bridge = p.folder:FindFirstChild("Bridge")
	for _, d in p.folder:GetDescendants() do
		if d:IsA("BasePart") and not (bridge and d:IsDescendantOf(bridge)) then
			sum += d.Position
			n += 1
			local s = d.Size
			if math.max(s.X, s.Y, s.Z) < SMALL and d.Transparency < 1 then
				table.insert(p.parts, d)
			end
		end
	end
	if n > 0 then
		p.centre = sum / n
	end
	p.dirty = false
end

local function set(p: Pod, hide: boolean)
	p.hidden = hide
	local m = if hide then 1 else 0
	for _, part in p.parts do
		part.LocalTransparencyModifier = m
	end
end

local function track(folder: Instance)
	if pods[folder] then
		return
	end
	local p: Pod = {
		folder = folder,
		index = tonumber(string.match(folder.Name, "%d+")) or 0,
		centre = Vector3.zero,
		parts = {},
		hidden = false,
		dirty = true,
	}
	pods[folder] = p
	-- pods build (and stream) in over time: re-read the list next check
	folder.DescendantAdded:Connect(function()
		p.dirty = true
	end)
	folder.DescendantRemoving:Connect(function()
		p.dirty = true
	end)
	folder.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			pods[folder] = nil
		end
	end)
end

function PodLod.init() end

function PodLod.start()
	task.spawn(function()
		local root = workspace:WaitForChild("Pods")
		for _, f in root:GetChildren() do
			track(f)
		end
		root.ChildAdded:Connect(track)
		while true do
			task.wait(CHECK)
			local cam = workspace.CurrentCamera
			if cam then
				local at = cam.CFrame.Position
				for _, p in pods do
					if p.dirty then
						local was = p.hidden
						set(p, false) -- un-hide the old list before replacing it
						collect(p)
						set(p, was)
					end
					local d = (p.centre - at).Magnitude
					if not p.hidden and d > FAR then
						set(p, true)
					elseif p.hidden and d < NEAR then
						set(p, false)
					end
				end
			end
		end
	end)
end

return PodLod
