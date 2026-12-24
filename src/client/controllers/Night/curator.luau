--!strict
-- Night/curator  (client)  Skullduggery
--
-- THE CURATOR on this screen: the stork who leads the tour (services/Night/curator decides where
-- it stands and publishes it on workspace attributes; this draws it). Monster Delivery's boss stork
-- (util/StorkRig "StorkBoss": the suit and the moustache), standing where the server says, facing
-- the guests, playing its idle. (The walk ahead to the next room and the lit doorways went in the
-- third pass: the map shows the way now, Night/travel.)
-- WHILE THE LIGHTS ARE OUT IT IS UP IN THE RAFTERS (the user, 2026-12-06: "it would be really funny
-- if he just flew up... instead of disappearing. Then he flies back down after a death"), carried
-- in A BEAM OF GOLDEN LIGHT (same night: "they float up like a beam of light... just how they are...
-- but in a creepy way... a golden light"): when CuratorShown turns false a gold column lights up
-- round it and it rises, standing stock still in its idle, slowly, through the ceiling; when it
-- turns true again the column comes back and it sinks onto its spot the same way, and the light
-- dies. The column breathes a little, like something alive. Moved somewhere new (the map's black
-- screen, the blink before the ring) it just appears there.
-- QUICK, AND THE BEAM GOES WITH HIM (2026-12-07: "as soon as he beams up, it shouldn't take so long
-- when he's leaving... beam up and then the beam goes with him"): the light snaps on, he shoots up
-- in under half a second and the column's foot follows his feet up through the ceiling, gone with
-- him; back down the same way, the light dying as he lands. SILENT: the instant-transmission zip
-- was tried and cut the same day ("not creepy. Just remove it. Just have it go out").

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Logger = require(ReplicatedStorage.Shared.util.Logger)
local Maps = require(ReplicatedStorage.Shared.config.Maps)

local log = Logger.new("Curator")

local Curator = {}

local AWAY = CFrame.new(0, -1000, 0)
local TURN_RATE = 8 -- how fast it turns to face the way it should (per second, eased)
local UP_TIME = 0.45 -- seconds to shoot up out of sight
local DOWN_TIME = 0.6 -- seconds to drop back onto its spot
local HIGH = 70 -- how far up it rises where there's no ceiling (studs)
local GOLD = Color3.fromHex("#FFC94A")
local BEAM_WIDE, BEAM_CORE = 7, 2.6 -- the column's width and its bright core's (studs)
local BEAM_ON = 0.1 -- seconds for the light to snap on
local BEAM_OFF = 0.3 -- ...and to die once it has stopped

-- up: off the floor, then shooting away; down: dropping in fast, then settling
local function easeUp(t: number): number
	return t * t * t
end
local function easeDown(t: number): number
	return 1 - (1 - t) * (1 - t) * (1 - t)
end

local rig: any = nil

-- the golden column: a soft wide glow round a brighter core, and a gold light on the stork
local function newBeam(): (Model, BasePart, BasePart, PointLight)
	local m = Instance.new("Model")
	m.Name = "CuratorBeam"
	local function column(width: number): BasePart
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Cylinder
		p.Material = Enum.Material.Neon
		p.Color = GOLD
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Size = Vector3.new(10, width, width)
		p.Transparency = 1
		p.Parent = m
		return p
	end
	local wide = column(BEAM_WIDE)
	local core = column(BEAM_CORE)
	local light = Instance.new("PointLight")
	light.Color = GOLD
	light.Range = 18
	light.Brightness = 0
	light.Shadows = false
	light.Parent = core
	m.Parent = workspace
	return m, wide, core, light
end

function Curator.start()
	local ok, StorkRig = pcall(require, ReplicatedStorage.Shared.util.StorkRig)
	if not ok then
		log:warn("no StorkRig", { err = tostring(StorkRig) })
		return
	end
	local facing = Vector3.new(0, 0, -1)
	local where: Vector3? = nil
	local air = 1 -- 0 on its spot, 1 up out of sight
	local rise = HIGH -- how far up "out of sight" is over this spot (through its ceiling)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local _, wide, core, light = newBeam()
	local glow = 0 -- the beam's light, 0..1
	local moving = false
	local function drawBeam(at: Vector3?, height: number, dt: number)
		glow = math.clamp(glow + (if moving then dt / BEAM_ON else -dt / BEAM_OFF), 0, 1)
		if at == nil or glow <= 0 then
			wide.Transparency, core.Transparency, light.Brightness = 1, 1, 0
			return
		end
		-- from his feet up through the ceiling: the foot rises with him
		local tall = math.max(rise + 14 - height, 0.5)
		local breathe = 1 + 0.12 * math.sin(os.clock() * 5.3) + 0.06 * math.sin(os.clock() * 13.1)
		local mid = CFrame.new(at + Vector3.new(0, height + tall / 2 - 1, 0))
			* CFrame.Angles(0, 0, math.pi / 2)
		wide.Size = Vector3.new(tall, BEAM_WIDE * breathe, BEAM_WIDE * breathe)
		core.Size = Vector3.new(tall, BEAM_CORE, BEAM_CORE)
		wide.CFrame, core.CFrame = mid, mid
		wide.Transparency = 1 - 0.3 * glow * breathe
		core.Transparency = 1 - 0.6 * glow
		light.Brightness = 3 * glow
		light.Parent = core
	end
	RunService.RenderStepped:Connect(function(dt)
		local at = workspace:GetAttribute("CuratorAt")
		local shown = workspace:GetAttribute("CuratorShown") == true
		if typeof(at) ~= "Vector3" then
			if rig then
				rig:moveTo(AWAY)
			end
			where, air, moving = nil, 1, false
			drawBeam(nil, 0, dt)
			return
		end
		if where ~= at then
			-- a new spot (while the screen was black): there at once, on the floor or gone. How
			-- high its ceiling is: the map's walls and roofs only (no guests, no props' tops)
			air = if shown then 0 else 1
			local map = workspace:FindFirstChild(Maps.current().model)
			rise = HIGH
			if map then
				params.FilterDescendantsInstances = { map }
				local hit =
					workspace:Raycast(at + Vector3.new(0, 6, 0), Vector3.new(0, HIGH, 0), params)
				if hit then
					rise = hit.Distance + 6 + 8 -- through the roof and out of sight above it
				end
			end
		end
		local was = air
		air = math.clamp(air + (if shown then -dt / DOWN_TIME else dt / UP_TIME), 0, 1)
		moving = was ~= air and where == at
		local height = rise * (if shown then 1 - easeDown(1 - air) else easeUp(air))
		drawBeam(at, height, dt)
		if air >= 1 and not shown then
			if rig then
				rig:moveTo(AWAY)
			end
			where = at
			return
		end
		if rig == nil then
			-- (the stork's model comes from the server once the tour starts)
			if ReplicatedStorage:FindFirstChild("StorkAssets") == nil then
				return
			end
			rig = StorkRig.new("StorkBoss")
			rig.Model.Name = "Curator"
			rig:play("Idle")
		end
		local look = workspace:GetAttribute("CuratorLook")
		local want = if typeof(look) == "Vector3" and look.Magnitude > 0.1
			then look.Unit
			else facing
		if where ~= at then
			-- moved: face the right way at once
			where = at
			facing = want
		else
			local f = 1 - math.exp(-TURN_RATE * dt)
			local blended = facing:Lerp(want, f)
			facing = if blended.Magnitude > 1e-3 then blended.Unit else want
		end
		-- stock still in its idle, carried by the light (no flapping)
		rig:play("Idle")
		local y = Vector3.new(0, height, 0)
		rig:moveTo(CFrame.lookAt(at + y, at + y + facing))
	end)
end

return Curator
