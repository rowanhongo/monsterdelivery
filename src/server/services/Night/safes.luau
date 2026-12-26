--!strict
-- Night/safes  (server)  Skullduggery
--
-- THE SAFES, the only safe places in the dark (the user, 2026-12-24, after the playtests: "people
-- felt there was no way they could avoid the murderer"). config/Night.safesFor says how many, by how
-- many are left; config/TourPlaces where they can stand.
--   * WHY A SAFE: they were coffins for a day, and "the save zones being coffins is just confusing.
--     Mark them better": a coffin says death. A museum's big steel safe says SAFE, and it does say so,
--     on a lit sign: red and LOCKED, then green and SAFE. Green and a shield mean it everywhere else
--     too (the map, the sign seen through the walls, its E).
--   * DEALT as the lights come on, in different rooms, never where the last ones stood; on
--     everyone's map from then, the murderer's too. Shut and padlocked. They stay, locked or
--     unlocked, till the lights go out with the tasks done; then there are new ones.
--   * OPEN at the flicker, if the tasks were all done (Night/tasks): then it's a race. One each: E
--     gets in, the door shuts, and nobody can tell who's inside. The knife can't reach in, nor
--     out: the murderer may take one, and gives up that kill.
--   * THROWN OPEN just before the lights come back; everyone inside steps out.
-- Each safe's "State" ("locked", "open", "taken", "over") is what every screen draws from
-- (controllers/Night/safes). A body inside carries "InSafe", and so does its player.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Maps = require(ReplicatedStorage.Shared.config.Maps)
local TourPlaces = require(ReplicatedStorage.Shared.config.TourPlaces)

local Analytics = require(script.Parent.Parent.Analytics) :: any
local AntiCheat = require(script.Parent.Parent.AntiCheat)
local Parts = require(script.Parent.parts)
local State = require(script.Parent.state)

local log = Logger.new("Safes")

local Safes = {}

type Participant = State.Participant
export type Safe = {
	model: Model,
	base: CFrame,
	place: number, -- which of config/TourPlaces it stands at
	prompt: ProximityPrompt,
	inside: Participant?,
}

local STEEL, STEEL_DARK, TRIM, INSIDE = "#4C6485", "#2C3B52", "#D5DAE2", "#2F9E57"
local BRASS, GOLD = "#C9983A", "#EDB52E"

local folder: Folder? = nil
local list: { Safe } = {}
local lastPlaces: { [number]: boolean } = {}
local rng = Random.new()

local DEEP = 3.2
local W, H = 6, 9.6 -- its front, studs

local function build(base: CFrame, parent: Instance): (Model, BasePart)
	local kit = Parts.kit(base)
	local m = Instance.new("Model")
	m.Name = "Safe"
	m.WorldPivot = base
	local metal = Enum.Material.Metal
	local plain = Enum.Material.SmoothPlastic
	local rad = math.rad
	-- the box, open at the front, green inside; its upright edges rounded
	local mid = H / 2 + 0.35
	kit.box(m, "Back", { W - 0.6, H, 0.4 }, Vector3.new(0, mid, -DEEP / 2 + 0.2), STEEL_DARK, plain)
	kit.box(
		m,
		"Lining",
		{ W - 0.8, H - 0.8, 0.1 },
		Vector3.new(0, mid, -DEEP / 2 + 0.45),
		INSIDE,
		plain
	)
	for _, s in { 1, -1 } do
		kit.box(
			m,
			"Wall",
			{ 0.45, H, DEEP - 0.6 },
			Vector3.new(s * (W / 2 - 0.22), mid, 0),
			STEEL,
			plain
		)
		for _, z in { 1, -1 } do
			kit.rod(
				m,
				"Edge",
				H,
				0.62,
				Vector3.new(s * (W / 2 - 0.31), mid, z * (DEEP / 2 - 0.31)),
				STEEL,
				plain
			)
			kit.egg(
				m,
				"Foot",
				{ 1, 0.6, 1 },
				Vector3.new(s * (W / 2 - 0.7), 0.25, z * (DEEP / 2 - 0.6)),
				TRIM,
				metal
			)
		end
		-- a brass band round the top and the foot
		for _, y in { 0.9, H - 0.1 } do
			kit.box(
				m,
				"Band",
				{ 0.12, 0.35, DEEP - 0.6 },
				Vector3.new(s * (W / 2 + 0.02), y, 0),
				BRASS,
				metal
			)
		end
	end
	kit.box(m, "Roof", { W - 0.4, 0.45, DEEP }, Vector3.new(0, H + 0.12, 0), STEEL, plain)
	kit.box(m, "Floor", { W - 0.4, 0.45, DEEP }, Vector3.new(0, 0.58, 0), STEEL, plain)
	-- THE SIGN on top, lit: every screen writes and colours it (controllers/Night/safes)
	kit.box(m, "SignBack", { W - 0.8, 1.7, 0.5 }, Vector3.new(0, H + 1.15, 0.9), "#1C1713", plain)
	for _, s in { 1, -1 } do
		kit.rod(
			m,
			"SignEnd",
			0.5,
			1.7,
			CFrame.new(s * (W / 2 - 0.4), H + 1.15, 0.9) * CFrame.Angles(rad(90), 0, 0),
			"#1C1713",
			plain
		)
		kit.ball(m, "SignLamp", 0.42, Vector3.new(s * (W / 2 - 0.1), H + 1.15, 1.2), BRASS, metal)
	end
	kit.box(
		m,
		"Sign",
		{ W - 1.1, 1.3, 0.1 },
		Vector3.new(0, H + 1.15, 1.2),
		"#B3242F",
		Enum.Material.Neon
	)
	-- THE DOOR, hung on its left edge: every screen swings it about its pivot
	local front = DEEP / 2 + 0.2
	local door = kit.group(m, "Door", Vector3.new(-W / 2, 0, front))
	kit.box(door, "Slab", { W - 0.2, H - 0.2, 0.5 }, Vector3.new(0, mid, front), STEEL, plain)
	kit.box(
		door,
		"Frame",
		{ W - 0.8, H - 0.8, 0.12 },
		Vector3.new(0, mid, front + 0.28),
		BRASS,
		metal
	)
	kit.box(
		door,
		"Panel",
		{ W - 1.1, H - 1.1, 0.14 },
		Vector3.new(0, mid, front + 0.3),
		STEEL_DARK,
		plain
	)
	-- rivets down both sides
	for _, x in { -W / 2 + 0.28, W / 2 - 0.28 } do
		for k = 0, 5 do
			kit.ball(
				door,
				"Rivet",
				0.26,
				Vector3.new(x, 1.1 + k * (H - 1.5) / 5, front + 0.27),
				TRIM,
				metal
			)
		end
	end
	for _, y in { 2.1, 8 } do
		kit.rod(door, "Hinge", 1.7, 0.6, Vector3.new(-W / 2 + 0.05, y, front + 0.25), BRASS, metal)
	end
	kit.box(door, "Peep", { 2.8, 0.7, 0.1 }, Vector3.new(0, 8.15, front + 0.36), BRASS, metal)
	kit.box(door, "Slit", { 2.4, 0.36, 0.12 }, Vector3.new(0, 8.15, front + 0.38), "#0B0A09", plain)
	-- the dial, its marks, and the big wheel
	local dial = Vector3.new(-1.35, 6.5, front + 0.42)
	kit.rod(
		door,
		"DialRim",
		0.2,
		1.4,
		CFrame.new(dial) * CFrame.Angles(rad(90), 0, 0),
		BRASS,
		metal
	)
	kit.rod(
		door,
		"DialFace",
		0.26,
		1.15,
		CFrame.new(dial) * CFrame.Angles(rad(90), 0, 0),
		"#1C1713",
		plain
	)
	for k = 0, 11 do
		kit.box(
			door,
			"Mark",
			{ 0.05, 0.14, 0.04 },
			CFrame.new(dial + Vector3.new(0, 0, 0.14))
				* CFrame.Angles(0, 0, rad(30 * k))
				* CFrame.new(0, 0.46, 0),
			"#F4F1EA",
			plain
		)
	end
	kit.rod(
		door,
		"DialKnob",
		0.4,
		0.55,
		CFrame.new(dial + Vector3.new(0, 0, 0.12)) * CFrame.Angles(rad(90), 0, 0),
		TRIM,
		metal
	)
	local hub = Vector3.new(0.35, 5, front + 0.85)
	kit.rod(
		door,
		"Axle",
		0.8,
		0.7,
		CFrame.new(0.35, 5, front + 0.55) * CFrame.Angles(rad(90), 0, 0),
		BRASS,
		metal
	)
	kit.egg(door, "Hub", { 0.95, 0.95, 0.5 }, hub, BRASS, metal)
	kit.ring(door, "Rim", hub, 1.35, 0.26, 16, TRIM, metal)
	for k = 0, 4 do
		local a = rad(90 + 72 * k)
		local out = Vector3.new(math.cos(a), math.sin(a), 0)
		kit.beam(door, "Spoke", hub, hub + out * 1.75, { 0.2, 0.2 }, TRIM, metal)
		kit.ball(door, "Grip", 0.4, hub + out * 1.8, "#B3242F", plain)
	end
	-- THE PADLOCK, gone once the tasks are done: fat and brass, on a chain across the door
	local lock = kit.group(m, "Lock", Vector3.new(0.9, 3, front + 0.9))
	local lx, ly, lz = 0.9, 2.05, front + 0.95
	for k = 0, 13 do
		local x = -W / 2 + 0.35 + k * (W - 0.7) / 13
		local sag = 3 + ((x - lx) / 3.4) ^ 2 * 0.55
		kit.egg(
			lock,
			"Link",
			if k % 2 == 0 then { 0.58, 0.36, 0.16 } else { 0.58, 0.16, 0.36 },
			CFrame.new(x, sag, front + 0.55) * CFrame.Angles(0, 0, rad((x - lx) * 5)),
			TRIM,
			metal
		)
	end
	kit.box(lock, "Body", { 1.35, 1.45, 0.62 }, Vector3.new(lx, ly - 0.15, lz), GOLD, metal)
	for _, s in { 1, -1 } do
		kit.rod(lock, "Side", 1.45, 0.62, Vector3.new(lx + s * 0.68, ly - 0.15, lz), GOLD, metal)
	end
	for _, y in { -0.8, 0.5 } do
		kit.box(lock, "Trim", { 1.75, 0.16, 0.7 }, Vector3.new(lx, ly + y, lz), "#A87A1E", metal)
	end
	kit.rod(
		lock,
		"Hole",
		0.1,
		0.42,
		CFrame.new(lx, ly - 0.02, lz + 0.33) * CFrame.Angles(rad(90), 0, 0),
		"#1C1713",
		plain
	)
	kit.box(
		lock,
		"Slot",
		{ 0.17, 0.5, 0.1 },
		Vector3.new(lx, ly - 0.35, lz + 0.33),
		"#1C1713",
		plain
	)
	local bow = { Vector3.new(lx - 0.5, ly + 0.5, lz) }
	for k = 0, 6 do
		local a = rad(180 - 30 * k)
		table.insert(bow, Vector3.new(lx + math.cos(a) * 0.5, ly + 1 + math.sin(a) * 0.5, lz))
	end
	table.insert(bow, Vector3.new(lx + 0.5, ly + 0.5, lz))
	kit.tube(lock, "Bow", bow, 0.27, TRIM, metal)
	kit.solid(m, { W, 10, DEEP }, Vector3.new(0, 5, 0))
	local grip = kit.box(m, "Grip", { 0.2, 0.2, 0.2 }, Vector3.new(0, 5, front + 0.9), "#000000")
	grip.Transparency = 1
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	m:SetAttribute("State", "locked")
	m.Parent = parent
	return m, grip
end

-- (services/Practice has one of its own)
Safes.build = build

function Safes.clear()
	Safes.release()
	for _, c in list do
		c.model:Destroy()
	end
	table.clear(list)
	workspace:SetAttribute("NightSafes", nil)
end

-- `count` new ones for this lights-on, in as many different rooms
function Safes.deal(count: number)
	Safes.clear()
	local map = Maps.current()
	local places = TourPlaces.of(map.name)
	if places == nil or count <= 0 then
		return
	end
	if folder == nil or (folder :: Folder).Parent == nil then
		local f = Instance.new("Folder")
		f.Name = "NightSafes"
		f.Parent = workspace
		folder = f
	end
	local order = {}
	for k in places.safes do
		table.insert(order, k)
	end
	rng:Shuffle(order)
	local rooms: { [string]: boolean } = {}
	local now: { [number]: boolean } = {}
	for _, k in order do
		if #list >= count then
			break
		end
		local spot = places.safes[k]
		if rooms[spot.room] or lastPlaces[k] then
			continue
		end
		rooms[spot.room] = true
		now[k] = true
		local base = Parts.ground(map, spot.at)
		local model, grip = build(base, folder :: Folder)
		local c: Safe = {
			model = model,
			base = base,
			place = k,
			prompt = Parts.prompt(grip, "Safe", "GET IN", 9),
			inside = nil,
		}
		c.prompt.Triggered:Connect(function(player: Player)
			local p = State.ofPlayer(player)
			if p then
				Safes.enter(p, c)
			end
		end)
		table.insert(list, c)
	end
	lastPlaces = now
	workspace:SetAttribute("NightSafes", "locked")
	log:info("dealt", { count = #list })
end

-- the same ones go on, `count` at most (fewer guests are left)
function Safes.keep(count: number)
	while #list > count do
		local c = table.remove(list) :: Safe
		c.model:Destroy()
	end
end

-- out of the way for a meeting (it may be in a safe's room), and back
function Safes.stow(away: boolean)
	for _, c in list do
		c.model.Parent = if away then nil else folder
	end
end

function Safes.all(): { Safe }
	return list
end

local function set(c: Safe, state: string)
	c.model:SetAttribute("State", state)
	c.prompt.Enabled = state == "open"
end

-- the tasks are done: the padlocks drop, the doors still shut till the flicker
function Safes.ready()
	workspace:SetAttribute("NightSafes", "ready")
	for _, c in list do
		set(c, "ready")
	end
end

-- the flicker: the doors swing open
function Safes.open()
	workspace:SetAttribute("NightSafes", "open")
	for _, c in list do
		set(c, "open")
	end
end

function Safes.holds(p: Participant?): boolean
	return p ~= nil and p.model ~= nil and p.model:GetAttribute("InSafe") == true
end

-- `p` gets into `c` (false: too late, or not allowed)
function Safes.enter(p: Participant, c: Safe): boolean
	local root = State.root(p)
	local m = p.model
	if
		not p.alive
		or root == nil
		or m == nil
		or c.inside ~= nil
		or c.model:GetAttribute("State") ~= "open"
		or Safes.holds(p)
		or (root.Position - c.base.Position).Magnitude > 16
	then
		return false
	end
	c.inside = p
	set(c, "taken")
	if p.player then
		AntiCheat.allow(p.player, 2)
	end
	root.AssemblyLinearVelocity = Vector3.zero
	root.Anchored = true
	-- (standing on the safe's floor, looking out)
	local h = m:FindFirstChildOfClass("Humanoid")
	local up = if h then h.HipHeight + root.Size.Y / 2 else 4.4
	m:PivotTo(c.base * CFrame.new(0, 0.6 + up, -0.15) * CFrame.Angles(0, math.pi, 0))
	m:SetAttribute("InSafe", true)
	if p.player then
		p.player:SetAttribute("InSafe", c.base)
	end
	Analytics.acted(p.player)
	log:info("in", { who = p.id })
	return true
end

-- every door open and everyone out (the lights are about to come back)
function Safes.release()
	for _, c in list do
		local p = c.inside
		c.inside = nil
		if c.model.Parent then
			set(c, "over")
		end
		if p and p.model then
			local m = p.model
			m:SetAttribute("InSafe", nil)
			local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and m.Parent then
				if p.player then
					AntiCheat.allow(p.player, 2)
				end
				m:PivotTo(
					c.base
						* CFrame.new(0, root.Position.Y - c.base.Position.Y, 4.6)
						* CFrame.Angles(0, math.pi, 0)
				)
				root.Anchored = false
				AntiCheat.moved(p.player, root.Position)
				-- (anchoring hands a body back to whichever screen is nearest, and a slow one let
				-- bots drop through the floor: 2026-12-24, a meeting said 7 guests and 4 stood in it)
				if p.bot then
					pcall(root.SetNetworkOwner, root, nil)
				end
			end
		end
		if p and p.player then
			p.player:SetAttribute("InSafe", nil)
		end
	end
	if #list > 0 then
		workspace:SetAttribute("NightSafes", "over")
	end
end

return Safes
