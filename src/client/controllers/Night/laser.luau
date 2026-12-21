--!strict
-- Night/laser  Skullduggery
--
-- THE SIGHTS. At the reveal, before the volley, every raised revolver throws a red dotted line from
-- its muzzle and a red dot where it lands, so who is pointing at whom reads at a glance (the user,
-- 2026-12-10: "have a red line or a red dot showing who it pointed at who before the shot goes off
-- ... Like those dotted sites for snipers"). The line runs down the barrel itself, so it's honest:
-- it swings in as the arm comes up and shows only once the barrel is on its mark. services/Night
-- sends who points at whom with the "shot" event; gone at the volley (its fireAt).

local RunService = game:GetService("RunService")

local S = require(script.Parent.state)

local Laser = {}

local RED = Color3.fromRGB(255, 40, 40)
local GAP = 0.7 -- studs between dots
local DOT = 0.13 -- a dot of the line (smaller since 2026-12-10: "the dots the red ones make a bit smaller")
local SPOT = 0.45 -- the dot on the chest
local ON_MARK = math.rad(14) -- the barrel this near its mark: the sight shows

local function ball(size: number, parent: Instance): Part
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.one * size
	p.Material = Enum.Material.Neon
	p.Color = RED
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Parent = parent
	return p
end

-- the muzzle and the barrel's way (the muzzle is at the barrel's -X end: services/Night/hands)
local function barrelOf(model: Model): (Vector3?, Vector3?)
	local ref = model:FindFirstChild("Arms") :: ObjectValue?
	local arms = ref and ref.Value
	local barrel = arms and arms:FindFirstChild("Barrel", true) :: BasePart?
	if barrel == nil or model:GetAttribute("Holding") ~= "Revolver" then
		return nil, nil
	end
	local way = -barrel.CFrame.RightVector
	return barrel.Position + way * (barrel.Size.X / 2), way
end

function Laser.start()
	local folder: Folder? = nil
	local pool: { Part } = {}
	local spots: { Part } = {}
	local aims: { { from: Model, to: Model } } = {}
	local till = 0
	local conn: RBXScriptConnection? = nil

	local function stop()
		if conn then
			conn:Disconnect()
			conn = nil
		end
		if folder then
			folder:Destroy()
			folder = nil
		end
		pool, spots, aims = {}, {}, {}
	end

	local function draw()
		if
			workspace:GetServerTimeNow() >= till
			or workspace:GetAttribute("NightStage") ~= "shot"
		then
			stop()
			return
		end
		local f = folder :: Folder
		local used = 0
		for k, a in aims do
			local spot = spots[k]
			local chest = a.to.Parent
				and (a.to:FindFirstChild("UpperTorso") or a.to:FindFirstChild("Head")) :: BasePart?
			local from, way = barrelOf(a.from)
			local shown = false
			if chest and from and way then
				local to = chest.Position - from
				local far = to.Magnitude
				if far > 0.5 and math.acos(math.clamp(way:Dot(to.Unit), -1, 1)) < ON_MARK then
					shown = true
					-- (a little crawl down the line: the dots run toward the mark)
					local crawl = (os.clock() * 3) % GAP
					local d = crawl + GAP * 0.5
					while d < far - SPOT do
						used += 1
						local dot = pool[used]
						if dot == nil then
							dot = ball(DOT, f)
							pool[used] = dot
						end
						dot.Position = from + way * d
						dot.Transparency = 0
						d += GAP
					end
					spot.Position = from + way * far
					spot.Size = Vector3.one * (SPOT * (1 + 0.15 * math.sin(os.clock() * 14)))
				end
			end
			spot.Transparency = if shown then 0 else 1
		end
		for k = used + 1, #pool do
			pool[k].Transparency = 1
		end
	end

	S.changed:Connect(function(what: string, kind: any, data: any)
		if what == "reset" then
			stop()
			return
		end
		if
			what ~= "event"
			or kind ~= "shot"
			or type(data) ~= "table"
			or type(data.aims) ~= "table"
		then
			return
		end
		stop()
		local f = Instance.new("Folder")
		f.Name = "Sights"
		f.Parent = workspace.CurrentCamera
		folder = f
		for _, a in data.aims do
			if typeof(a.from) == "Instance" and typeof(a.to) == "Instance" then
				table.insert(aims, { from = a.from :: Model, to = a.to :: Model })
				local spot = ball(SPOT, f)
				spot.Transparency = 1
				table.insert(spots, spot)
			end
		end
		till = if type(data.fireAt) == "number"
			then data.fireAt
			else workspace:GetServerTimeNow() + 2
		conn = RunService.RenderStepped:Connect(draw)
	end)
end

return Laser
