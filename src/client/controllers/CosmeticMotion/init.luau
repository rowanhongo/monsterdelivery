--!strict
-- CosmeticMotion  (client controller)  Skullduggery
--
-- OWNS: the moving pieces of the modelled hats and of the Godly revolver (2026-12-18; the hats the
--   user picked each have their own motion, and the skins' ladder says "godlies will be having
--   animations"). A model tagged "CosmeticMotion" (its template in ReplicatedStorage.HatModels or
--   WeaponModels) has pieces whose "Motion" attribute says how each one moves, about its "Pivot" (a
--   point in the Root's space at the template's size) by its "Amount":
--     swing    the FEZ's tassel: a pendulum the head's starts, stops and turns set going (Amount:
--              the most it tips, degrees)
--     spin     the PROPELLER CAP's propeller: turns slowly standing, fast on the move (Amount: turns
--              a second at a run)
--     flicker  the CANDLE's flame: stretches and leans, never twice the same (Amount: how much)
--     float    the HALO: bobs and slowly turns (Amount: how high, studs)
--     orbit    the CROWN's gems: circle the crown, each at its own "Phase" round, "Radius" out
--              (Amount: turns a second)
--     roll     the OBSIDIAN revolver's cylinder: every few seconds a gunslinger's roll
--   Pieces that hang together (El Silbón's sack, its string and the bone in its neck; the Krampus
--   karambit's chain and bell) share a "Seed" attribute so they swing as one. A swinging piece
--   on a weapon hangs along its "Hang" (a direction in the Root's space; -Y, straight down, if
--   none): it tips about the two axes across that, as the tassel tips about X and Z.
--   Each piece moves by its own weld's C0 on each screen (a client's C0 never goes back to the
--   server), so it's smooth at any ping; out of range it's put back and left still. Kept apart from
--   KnifeFlip, which owns the butterfly's two-handle flip.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local TAG = "CosmeticMotion"
-- not drawn past this far from the camera (studs)
local RANGE = 70
-- SWING: the tassel's spring (how stiff, how quickly it settles) and how hard a start or stop kicks it
local STIFF, DAMP, KICK = 70, 3.2, 0.09
-- SPIN: turns a second standing still, and the run speed the propeller reaches its Amount at
local SPIN_IDLE, SPIN_RUN = 0.35, 25
-- ROLL: how long a roll takes, and the wait between rolls
local ROLL, ROLL_WAIT_MIN, ROLL_WAIT_MAX = 0.9, 3, 5.5

local CosmeticMotion = {}

type Piece = {
	part: BasePart,
	weld: Weld,
	base: CFrame, -- its weld's C0 at scale 1 (a model scaled later moves it with it)
	size: Vector3, -- and its size
	motion: string,
	pivot: Vector3,
	amount: number,
	radius: number,
	phase: number,
	seed: number,
	hang: CFrame, -- swing: a turn taking the piece's hanging line to -Y (the identity for a hat)
	-- swing: tip about X and Z and how fast; roll: when the next starts, and when this one did
	ax: number,
	az: number,
	vx: number,
	vz: number,
	turn: number,
	nextAt: number,
	started: number?,
}
type Thing = {
	model: Model,
	root: BasePart,
	pieces: { Piece },
	last: Vector3?, -- the Root's place and speed last frame
	vel: Vector3,
	moving: boolean,
}

local things: { [Model]: Thing } = {}
local waiting: { [Model]: RBXScriptConnection } = {}

local function scaleOf(m: Model): number
	local ok, s = pcall(function()
		return m:GetScale()
	end)
	return if ok and type(s) == "number" and s > 0 then s else 1
end

-- every part and its weld here yet? (a model reaches a screen before its parts do: the template's
-- "Parts" says how many it has)
local function whole(m: Model): boolean
	local n = 0
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and (p.Name == "Root" or p:FindFirstChildOfClass("Weld")) then
			n += 1
		end
	end
	return n >= (m:GetAttribute("Parts") or math.huge) :: number
end

local function weldOf(p: BasePart): Weld?
	for _, w in p:GetChildren() do
		if w:IsA("Weld") and w.Part1 == p then
			return w
		end
	end
	return nil
end

local function add(m: Instance)
	if not m:IsA("Model") or things[m] or waiting[m] then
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
	local root = m:FindFirstChild("Root") :: BasePart?
	if root == nil then
		return
	end
	local s = scaleOf(m)
	local pieces = {}
	for _, p in m:GetChildren() do
		local motion = p:GetAttribute("Motion")
		local w = if p:IsA("BasePart") then weldOf(p) else nil
		if p:IsA("BasePart") and type(motion) == "string" and w then
			local c0 = w.C0
			local base = CFrame.new(c0.Position / s) * c0.Rotation
			local pivot = p:GetAttribute("Pivot")
			-- pieces hung on one another (a sack and its string) share a "Seed", so they sway as one
			local seed = p:GetAttribute("Seed")
			local hang = p:GetAttribute("Hang")
			local frame = CFrame.identity
			if typeof(hang) == "Vector3" and hang.Magnitude > 0 then
				local up = -hang.Unit
				local across = if math.abs(up.Y) < 0.9 then Vector3.yAxis else Vector3.xAxis
				frame = CFrame.fromMatrix(Vector3.zero, across:Cross(up).Unit, up)
			end
			table.insert(pieces, {
				part = p,
				weld = w,
				base = base,
				size = p.Size / s,
				motion = motion,
				pivot = if typeof(pivot) == "Vector3" then pivot else base.Position,
				amount = (p:GetAttribute("Amount") or 0) :: number,
				radius = (p:GetAttribute("Radius") or 0) :: number,
				phase = (p:GetAttribute("Phase") or 0) :: number,
				seed = if type(seed) == "number" then seed else math.random() * 100,
				hang = frame,
				ax = 0,
				az = 0,
				vx = 0,
				vz = 0,
				turn = 0,
				nextAt = os.clock() + ROLL_WAIT_MIN * math.random(),
				started = nil,
			})
		end
	end
	if #pieces > 0 then
		things[m] = {
			model = m,
			root = root,
			pieces = pieces,
			last = nil,
			vel = Vector3.zero,
			moving = true,
		}
	end
end

local function remove(m: Instance)
	things[m :: Model] = nil
	local w = waiting[m :: Model]
	if w then
		w:Disconnect()
		waiting[m :: Model] = nil
	end
end

-- a turn about the Root's upright through `at`
local function aboutY(at: Vector3, a: number): CFrame
	return CFrame.new(at) * CFrame.Angles(0, a, 0) * CFrame.new(-at)
end

local function ease(t: number): number
	t = math.clamp(t, 0, 1)
	return 1 - (1 - t) ^ 3
end

-- each piece where it is now; `s` the model's size, `accel` the Root's (its own space), `speed` its
local function pose(pc: Piece, s: number, now: number, dt: number, accel: Vector3, speed: number)
	local base = CFrame.new(pc.base.Position * s) * pc.base.Rotation
	local pivot = pc.pivot * s
	local m = pc.motion
	if m == "swing" then
		-- the tassel lags a start or a stop: a forward push (-Z) tips it back, a push right tips it left
		local limit = math.rad(pc.amount)
		local idle = math.sin(now * 1.3 + pc.seed) * 3
		local push = pc.hang:VectorToObjectSpace(accel)
		pc.vx += (-STIFF * pc.ax - DAMP * pc.vx + push.Z * KICK + idle) * dt
		pc.vz += (-STIFF * pc.az - DAMP * pc.vz - push.X * KICK) * dt
		pc.ax = math.clamp(pc.ax + pc.vx * dt, -limit, limit)
		pc.az = math.clamp(pc.az + pc.vz * dt, -limit, limit)
		pc.weld.C0 = CFrame.new(pivot)
			* pc.hang
			* CFrame.Angles(pc.ax, 0, pc.az)
			* pc.hang:Inverse()
			* CFrame.new(-pivot)
			* base
	elseif m == "spin" then
		local rate = SPIN_IDLE + (pc.amount - SPIN_IDLE) * math.clamp(speed / SPIN_RUN, 0, 1.4)
		pc.turn = (pc.turn + rate * math.pi * 2 * dt) % (math.pi * 2)
		pc.weld.C0 = aboutY(pivot, pc.turn) * base
	elseif m == "flicker" then
		local n = math.noise(now * 7, pc.seed)
		local stretch = 1 + n * pc.amount * 2.4
		local lean = CFrame.Angles(
			math.noise(now * 5, pc.seed + 3) * 0.25,
			0,
			math.noise(now * 5, pc.seed + 7) * 0.25
		)
		local up = (base.Position - pivot) * Vector3.new(1, stretch, 1)
		pc.part.Size = pc.size * s * Vector3.new(1 - n * pc.amount, stretch, 1 - n * pc.amount)
		pc.weld.C0 = CFrame.new(pivot) * lean * CFrame.new(up) * base.Rotation
	elseif m == "float" then
		local lift = math.sin(now * math.pi) * pc.amount * s
		pc.weld.C0 = CFrame.new(0, lift, 0) * aboutY(pivot, now * 0.5) * base
	elseif m == "orbit" then
		local a = (pc.phase + now * pc.amount) * math.pi * 2
		local r = pc.radius * s
		local at = pivot
			+ Vector3.new(math.cos(a) * r, math.sin(a * 2 + pc.seed) * 0.03 * s, math.sin(a) * r)
		pc.weld.C0 = CFrame.new(at) * CFrame.Angles(0, -a * 2, 0) * base.Rotation
	elseif m == "roll" then
		if pc.started then
			local t = (now - pc.started) / ROLL
			if t >= 1 then
				pc.started = nil
				pc.nextAt = now + ROLL_WAIT_MIN + math.random() * (ROLL_WAIT_MAX - ROLL_WAIT_MIN)
				pc.weld.C0 = base
			else
				-- one and a half turns, slowing to a stop on a chamber (a sixth of a turn each)
				pc.weld.C0 = aboutY(pivot, ease(t) * math.pi * 3) * base
			end
		elseif now >= pc.nextAt then
			pc.started = now
		end
	end
end

local function rest(th: Thing)
	local s = scaleOf(th.model)
	for _, pc in th.pieces do
		pc.weld.C0 = CFrame.new(pc.base.Position * s) * pc.base.Rotation
		if pc.motion == "flicker" then
			pc.part.Size = pc.size * s
		end
		pc.started = nil
	end
end

function CosmeticMotion.start()
	for _, m in CollectionService:GetTagged(TAG) do
		add(m)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)
	RunService.RenderStepped:Connect(function(frame: number)
		if next(things) == nil then
			return
		end
		local now = os.clock()
		local dt = math.min(frame, 1 / 20)
		local cam = workspace.CurrentCamera
		for m, th in things do
			local root = th.root
			local near = cam ~= nil
				and root.Parent == m
				and m:IsDescendantOf(workspace)
				and (root.Position - cam.CFrame.Position).Magnitude < RANGE
			if not near then
				if th.moving then
					th.moving = false
					th.last = nil
					rest(th)
				end
				continue
			end
			th.moving = true
			local at = root.Position
			local vel = if th.last and dt > 0 then (at - th.last) / dt else Vector3.zero
			th.last = at
			-- (a teleport isn't a kick)
			if vel.Magnitude > 120 then
				vel = th.vel
			end
			local accel = root.CFrame:VectorToObjectSpace((vel - th.vel) / math.max(dt, 1 / 240))
			if accel.Magnitude > 150 then
				accel = accel.Unit * 150
			end
			th.vel = vel
			local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
			local s = scaleOf(m)
			for _, pc in th.pieces do
				pose(pc, s, now, dt, accel, speed)
			end
		end
	end)
end

return CosmeticMotion
