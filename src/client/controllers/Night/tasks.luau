--!strict
-- Night/tasks  (client)  Skullduggery
--
-- THE TASKS on this screen (services/Night/tasks: which stations are broken, whose turn it is).
--   * EVERY STATION MOVES: broken, it misbehaves where everyone can see it (the toaster won't stop,
--     the bath bubbles, the crate rattles); mended, it's still.
--   * DOING ONE (its E): the camera comes round to it and it's about six seconds of one of three
--     things, the same three everywhere, one button each (a tap, a click, Space, E or A):
--       MASH    keep pressing; it slips back if you stop (the bath, mummy, pufferfish, crate)
--       HOLD    hold, and let go in the green, twice (the dinosaur, rocket)
--       TIME    press as the marker's in the green, three times (the toaster, shield, clock)
--     Every press moves the thing itself, and a miss is a slapstick one: the skull drops, the hammer
--     clangs off the shield, the toast flies past.
--   * Walking off (or the X) gives it up; the lights going, a meeting or somebody else mending it
--     ends it.

local ContextActionService = game:GetService("ContextActionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local AudioBus = require(ReplicatedStorage.Shared.util.AudioBus)
local Config = require(ReplicatedStorage.Shared.config.Night)
local Device = require(ReplicatedStorage.Shared.util.Device)
local Net = require(ReplicatedStorage.Shared.net)
local ThirdPerson = require(script.Parent.Parent.ThirdPerson)
local Cursor = require(script.Parent.Parent.Parent.ui.Cursor)
local Keys = require(script.Parent.Parent.Parent.ui.Keys)
local Paper = require(script.Parent.paper)
local S = require(script.Parent.state)

local Tasks = {} :: any

local player = Players.LocalPlayer
local make = Paper.make

local GREEN = Color3.fromHex("#4FA85F")
local SOUND = {
	pop = "rbxassetid://109359226723492", -- a bubble pop: every press
	boing = "rbxassetid://2772396665", -- a cartoon boing: a miss
	done = "rbxassetid://75782190292686", -- a bright bell: mended
	thud = Paper.THUD,
}

-- what each one is: `kind`, and for the timed ones where the green is each time (0 to 1)
type Game = {
	kind: string,
	rounds: number,
	green: { number }?,
	wide: number?,
	beat: number?,
	tall: number?, -- a tall one: the camera this much further off (its top stays under the HUD)
}
local GAMES: { [string]: Game } = {
	bath = { kind = "mash", rounds = 1 },
	mummy = { kind = "mash", rounds = 1 },
	puffer = { kind = "mash", rounds = 1 },
	crate = { kind = "mash", rounds = 1 },
	dino = { kind = "hold", rounds = 2 },
	rocket = { kind = "hold", rounds = 2 },
	toaster = { kind = "time", rounds = 3, green = { 0.57, 0.57, 0.57 }, wide = 0.2, beat = 1.35 },
	shield = { kind = "time", rounds = 3, green = { 0.21, 0.79, 0.5 }, wide = 0.17, beat = 1.5 },
	clock = { kind = "time", rounds = 3, green = { 0.5, 0.5, 0.5 }, wide = 0.2, beat = 1.4 },
	-- the yacht's
	flamingo = { kind = "mash", rounds = 1 },
	anchor = { kind = "mash", rounds = 1 },
	cork = { kind = "hold", rounds = 2, tall = 1.3 },
	horn = { kind = "hold", rounds = 2 },
	lobster = { kind = "time", rounds = 3, green = { 0.5, 0.5, 0.5 }, wide = 0.2, beat = 1.5 },
}
local PRESSES = 20 -- to mash one done
local PRESS_GAP = 0.12 -- faster than this doesn't count
local HOLD_TIME = 1.5 -- seconds to fill the bar
local HOLD_GREEN = { 0.62, 0.84 }

local function play(id: string, volume: number, speed: number?)
	local s = make("Sound", { SoundId = id, Volume = volume, PlaybackSpeed = speed or 1 })
	AudioBus.route(s, AudioBus.SFX)
	s.Parent = SoundService
	s:Play()
	Debris:AddItem(s, 3)
end

------------------------------------------------------------------------------- the stations' poses

-- what a station is drawn from: `done` 0 to 1 (how mended), `kick` 1 falling to 0 after each press,
-- `miss` the same after each miss, `mark` where the bar's marker is, `round` how many rounds are in
type Pose = {
	model: Model,
	base: CFrame,
	pivots: { [string]: CFrame },
	parts: { [string]: Instance },
	done: number,
	kick: number,
	miss: number,
	mark: number,
	round: number,
	active: boolean, -- being done on this screen
	broken: boolean,
	still: boolean, -- posed as mended and left alone
	scale: number?,
	wraps: number?,
	wasRound: number?, -- (sinceRound's)
	roundAt: number?,
}

local function part(p: Pose, name: string): any
	local i = p.parts[name]
	if i == nil then
		i = p.model:FindFirstChild(name, true) :: Instance
		p.parts[name] = i
	end
	return i
end

-- group `name` moved by `by` in its own frame (its pivot, the station's axes)
local function move(p: Pose, name: string, by: CFrame)
	local m = part(p, name)
	if m == nil or not m:IsA("Model") then
		return
	end
	local rest = p.pivots[name]
	if rest == nil then
		rest = m:GetPivot()
		p.pivots[name] = rest
	end
	m:PivotTo(rest * by)
end

local function turn(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

local poses: { [string]: (Pose, number) -> () } = {}

function poses.toaster(p, t)
	if p.active then
		-- the toast flies over from the toaster, over the plate and off the other end
		local n = p.round
		for k = 1, 2 do
			if k == n % 2 + 1 then
				local x = lerp(0, 4.8, p.mark)
				local y = 3.4 * (1 - (2 * p.mark - 1) ^ 2) + lerp(0, -1, p.mark)
				move(p, "Toast" .. k, CFrame.new(x, y, 0) * turn(0, 0, -p.mark * 420))
			elseif n > 0 then
				-- (the last one caught, lying on the plate)
				move(p, "Toast" .. k, CFrame.new(2.75, -1.3 + n * 0.24, 0) * turn(90, 0, 0))
			else
				move(p, "Toast" .. k, CFrame.identity)
			end
		end
		move(
			p,
			"Toaster",
			CFrame.new(0, p.kick * 0.25, 0) * turn(0, 0, 14 * p.miss * math.sin(t * 40))
		)
	elseif p.broken then
		for k = 1, 2 do
			local y = math.abs(math.sin(t * 3.4 + k * 1.6)) ^ 0.7 * 3.2
			move(p, "Toast" .. k, CFrame.new(0, y, 0) * turn(0, 0, y * 60))
		end
		move(
			p,
			"Toaster",
			CFrame.new(0, 0.1 * math.abs(math.sin(t * 13)), 0) * turn(0, 0, 3 * math.sin(t * 27))
		)
	else
		for k = 1, 2 do
			move(p, "Toast" .. k, CFrame.new(2.75, -1.55 + k * 0.24, 0) * turn(90, 0, 0))
		end
		move(p, "Toaster", CFrame.identity)
	end
end

function poses.bath(p, t)
	local over = lerp(0.2, 0, p.done) -- brimming over till it's clear
	local shade = math.floor(p.done * 20 + 0.5)
	if p.wraps ~= shade then
		p.wraps = shade
		local water = part(p, "Water")
		for _, w in (if water then water:GetChildren() else {}) :: { Instance } do
			(w :: BasePart).Color = Color3.fromHex("#6E7B3A")
				:Lerp(Color3.fromHex("#58B8E8"), p.done)
		end
	end
	move(p, "Water", CFrame.new(0, over + 0.04 * math.sin(t * 5), 0))
	-- (the muck goes down as the suds come up)
	move(p, "Gunk", CFrame.new(0, over - 0.9 * p.done + 0.07 * math.sin(t * 4), 0))
	move(p, "Suds", CFrame.new(0, -0.9 * (1 - p.done) + 0.05 * math.sin(t * 3), 0))
	local bob = 0.12 * math.sin(t * 3) + p.kick * 0.9
	move(
		p,
		"Duck",
		CFrame.new(0, over + bob, 0) * turn(p.kick * 40, t * 25 % 360, 9 * math.sin(t * 2))
	)
	if p.done >= 1 and not p.active then
		move(p, "Plunger", CFrame.new(3.2, -1.4, 1.6) * turn(14, 0, -10))
	else
		move(p, "Plunger", CFrame.new(0, 0.9 - 1.2 * p.kick, 0) * turn(0, 0, 4 * math.sin(t * 2)))
	end
end

function poses.mummy(p, t)
	local n = math.floor(p.done * 9 + 0.001)
	if p.wraps ~= n then
		p.wraps = n
		for k = 1, 9 do
			local w = part(p, "Wrap" .. k)
			for _, r in (if w then w:GetChildren() else {}) :: { Instance } do
				(r :: BasePart).Transparency = if k <= n then 0 else 1
			end
		end
	end
	-- (unwrapped, it's cold: it shivers)
	local cold = (1 - p.done) * (if p.broken or p.active then 1 else 0)
	move(
		p,
		"Mummy",
		CFrame.new(cold * 0.05 * math.sin(t * 38), 0, 0)
			* turn(0, p.kick * 34 + cold * 5 * math.sin(t * 1.7), p.kick * 5)
	)
end

function poses.dino(p, t)
	-- each piece lies on the plinth till its turn, rises as you hold, and drops if you let go early
	local LIE = {
		Jaw = CFrame.new(-1.3, -4.6, 1.2) * turn(0, -30, 0),
		Skull = CFrame.new(-0.6, -4.9, 1.1) * turn(0, 40, 12),
	}
	for k, name in { "Jaw", "Skull" } do
		local up = if p.done >= 1 or p.round >= k
			then 1
			elseif p.active and p.round == k - 1 then math.min(p.mark / 0.72, 1.35)
			else 0
		local lie = LIE[name]
		local wag = if up == 0 and p.broken
			then turn(0, 0, 5 * math.abs(math.sin(t * 6)))
			else CFrame.identity
		if up > 0 and up < 1 then
			wag = turn(0, 0, 7 * math.sin(t * 9))
		end
		local over = math.max(up - 1, 0)
		move(p, name, lie:Lerp(CFrame.new(0, over * 3, 0), math.min(up, 1)) * wag)
	end
end

function poses.rocket(p, t)
	local fuel = if p.active then (p.round + math.min(p.mark, 1)) / 2 else p.done
	move(p, "Needle", turn(0, 0, lerp(125, -125, fuel) + 4 * math.sin(t * 21)))
	local pumping = if p.active and p.mark > 0 then math.sin(t * 16) else -1
	move(p, "Handle", CFrame.new(0, 0.55 * pumping - 0.1, 0))
	-- (empty, it only splutters; full, it's lit)
	local lit = if p.done >= 1 then 1 elseif p.broken and t % 1.6 < 0.16 then 0.6 else 0
	local flame = part(p, "Flame")
	if flame then
		for _, f in flame:GetChildren() do
			(f :: BasePart).Transparency = 1 - lit * 0.85
		end
	end
	move(p, "Flame", CFrame.new(0, 0.12 * math.sin(t * 30), 0))
	local jump = if p.broken and lit > 0 then 0.35 else 0
	move(
		p,
		"Rocket",
		CFrame.new(0, jump + p.miss * 1.6, 0) * turn(0, 0, 6 * p.miss * math.sin(t * 30))
	)
end

function poses.puffer(p, t)
	local air = p.done
	local size = lerp(0.42, 1, air) + p.kick * 0.07
	if p.broken or p.active then
		size += 0.012 * math.sin(t * 4)
	end
	local fish = part(p, "Fish")
	if fish and (p.scale == nil or math.abs((p.scale :: number) - size) > 0.008) then
		p.scale = size
		fish:ScaleTo(size)
	end
	-- (flat, it's lying on its side looking sorry)
	move(p, "Fish", turn(0, 0, lerp(24, 0, air) + p.kick * 6 * math.sin(t * 40)))
	move(p, "Handle", CFrame.new(0, 0.2 - 1.3 * p.kick, 0))
end

function poses.crate(p, t)
	local open = lerp(48, 0, math.min(p.done * 1.05, 1))
	local rattle = 0
	if p.broken or p.active then
		rattle = 9 * math.abs(math.sin(t * 8)) * (1 - p.done * 0.6)
	end
	local lid = math.max(0, (open + rattle) * (1 - p.kick * 0.9))
	move(p, "Lid", turn(-lid, 0, 0))
	local peek = lid / 55
	move(
		p,
		"Thing",
		CFrame.new(0, lerp(-2.6, 0.5, math.clamp(peek, 0, 1)), 0) * turn(0, 0, 4 * math.sin(t * 7))
	)
end

function poses.clock(p, t)
	local swing: number
	if p.active then
		swing = lerp(-1, 1, p.mark) * (14 + p.round * 6)
	elseif p.broken then
		swing = 17 + 0.8 * math.sin(t * 9) -- stuck to one side, twitching
	else
		swing = 24 * math.sin(t * 2.2)
	end
	move(p, "Pendulum", turn(0, 0, swing))
	local spin = if p.broken and not p.active
		then 4 * math.sin(t * 9)
		else (p.miss * 900) + p.round * 90
	move(p, "Minute", turn(0, 0, -40 - spin))
	move(p, "Hourhand", turn(0, 0, 70 - spin / 12))
end

function poses.shield(p, t)
	if p.active or p.broken then
		local loose = 3 - p.round
		local rock = if p.active then loose * 1.2 * math.sin(t * 3) else 7 * math.sin(t * 2.4)
		move(p, "Shield", turn(0, 0, rock + p.miss * 16 * math.sin(t * 34)))
	else
		move(p, "Shield", CFrame.identity)
	end
	local rounds = if p.done >= 1 then 3 elseif p.active then p.round else 0
	for k = 1, 3 do
		move(p, "Nail" .. k, CFrame.new(0, 0, if k <= rounds then -0.62 else 0))
	end
	if p.active then
		-- the hammer slides along over the nails, and comes down on a press
		local ys = { 5.8, 5.8, 3.15 }
		local x = lerp(-2.6, 2.6, p.mark)
		local y = ys[math.min(p.round + 1, 3)]
		local hit = math.max(p.kick, p.miss)
		move(p, "Hammer", CFrame.new(x - 2.9, y - 5.9, 0.2 - hit * 1.1) * turn(-hit * 30, 0, 0))
	else
		move(p, "Hammer", CFrame.new(-0.4, -2.3, -0.9) * turn(12, 0, 0))
	end
end

-- 0 to 1 over the `long` seconds after a round goes in (watching somebody else's: as it's mended)
local function sinceRound(p: Pose, t: number, long: number): number
	if p.wasRound ~= p.round then
		p.wasRound, p.roundAt = p.round, t
	end
	if not p.active then
		return p.done
	end
	return math.clamp((t - (p.roundAt or 0)) / long, 0, 1)
end

-- a group shrunk to `size` about its pivot
local function swell(p: Pose, name: string, size: number)
	local g = part(p, name)
	if g and math.abs(g:GetScale() - size) > 0.008 then
		g:ScaleTo(size)
	end
end

function poses.flamingo(p, t)
	local air = p.done
	local size = lerp(0.62, 1, air) + p.kick * 0.05
	if p.broken or p.active then
		size += 0.01 * math.sin(t * 4)
	end
	swell(p, "Float", size)
	move(p, "Float", turn(0, 0, p.kick * 3 * math.sin(t * 40)))
	-- (the neck's root rides on the float; flat, it hangs over the side with its beak on the deck)
	swell(p, "Neck", lerp(0.8, 1, air) + p.kick * 0.04)
	local root = Vector3.new(-1.3, 1.2, 0.2) * (size - 1)
	local flop = lerp(-104, 0, air ^ 0.8)
	move(
		p,
		"Neck",
		CFrame.new(root) * turn(0, 0, flop + p.kick * 9 + (1 - air) * 3 * math.sin(t * 2.6))
	)
	move(p, "Handle", CFrame.new(0, 0.2 - 1.3 * p.kick, 0))
end

function poses.lobster(p, t)
	local caught = if p.active then p.round elseif p.broken then 0 else 3
	local slam = math.max(p.kick, p.miss)
	for k = 1, 3 do
		local by: CFrame
		if k <= caught then
			-- (done for: on its back on the platter, one leg still going)
			by = CFrame.new((k - 2) * 1.75, 0.55, -1.25) * turn(0, 0, 180) * CFrame.new(0, -0.9, 0)
		elseif p.active then
			if k == caught + 1 then
				by = CFrame.new(lerp(-2.35, 2.35, p.mark), 0.09 * math.abs(math.sin(t * 22)), 0)
					* turn(0, 0, 7 * math.sin(t * 22))
			else
				-- (the next ones watch over the back of the table)
				by = CFrame.new((k - 2) * 1.9, 0.55 + 0.12 * math.sin(t * 9 + k), -1.4)
			end
		else
			-- loose: up and down the table, claws in the air
			by = CFrame.new(
				2.2 * math.sin(t * 1.9 + k * 2.1),
				0.1 * math.abs(math.sin(t * 20 + k)),
				0
			) * turn(0, 0, 8 * math.sin(t * 20 + k))
		end
		move(p, "Lobster" .. k, by)
	end
	local lid = part(p, "Lid")
	if p.active then
		move(
			p,
			"Lid",
			CFrame.new(0, 2.5 * (1 - math.min(slam * 1.6, 1)), 0) * turn(0, 0, 4 * math.sin(t * 3))
		)
	elseif lid then
		-- (put down: over the middle one once they're caught, else waiting above them)
		move(
			p,
			"Lid",
			if caught == 3
				then CFrame.new(0, 0.5, -1.3)
				else CFrame.new(0, 2.6 + 0.12 * math.sin(t * 2), 0)
		)
	end
end

function poses.cork(p, t)
	local out = if p.active then p.round else p.done * 2
	local power = if p.active and p.done < 1 then math.min(p.mark, 1) else 0
	local jig = if p.broken and not p.active then 0.03 else power * 0.13
	local shake = CFrame.new(jig * math.sin(t * 46), jig * 0.8 * math.abs(math.sin(t * 39)), 0)
	move(p, "Bottle", shake)
	local fly = if out >= 2 then sinceRound(p, t, 0.65) else 0
	if out < 2 or fly == 0 then
		-- (each shake lifts it, and it pulls itself back in)
		move(
			p,
			"Cork",
			shake
				* CFrame.new(0, out * 0.32 + power * 0.22 + p.miss * 0.25, 0)
				* turn(0, 0, 6 * p.miss * math.sin(t * 30))
		)
	else
		local x, y = 2.35 * fly, 1.7 * math.sin(math.min(fly * 1.15, 1) * math.pi) - 6.9 * fly ^ 2
		move(p, "Cork", CFrame.new(x, y, 1.1 * fly) * turn(0, 0, -450 * fly))
	end
	swell(p, "Foam", math.max(0.05, if out >= 2 then math.min(fly * 1.6, 1) else 0.05))
	move(p, "Foam", shake * CFrame.new(0, if out >= 2 then 0 else -0.6, 0))
end

function poses.horn(p, t)
	local steam = if p.active and p.done < 1 then math.min(p.mark, 1) else 0
	move(p, "Needle", turn(0, 0, lerp(125, -125, steam) + 3 * math.sin(t * 19)))
	move(p, "Handle", CFrame.new(0, -0.55 * steam, 0))
	local blow = if p.round > 0 and p.active then sinceRound(p, t, 0.6) else 1
	local blast = if blow < 1 then 1 - blow else 0
	move(p, "Horn", turn(0, 0, (steam ^ 2 * 2.5 + blast * 5) * math.sin(t * 42)))
	local breath = 0.03 * math.sin(t * 2.4)
	local dir = Vector3.new(0.8, 0.6, 0)
	if (p.active and p.round >= 2) or (not p.active and not p.broken) then
		-- blown out for good: over the top, and down on the boiler seeing stars
		local u = if p.active then blow else p.done
		local x, y = lerp(0, -1.95, u), 2.6 * math.sin(u * math.pi) + lerp(0, -1.3, u)
		move(p, "Gull", CFrame.new(x, y, 1.05 * u) * turn(0, 0, 360 * u + 12 * u))
	else
		local out = 1.9 * math.sin(blow * math.pi) * (if p.round > 0 and p.active then 1 else 0)
		move(
			p,
			"Gull",
			CFrame.new(dir * (out + steam * 0.28 + breath + p.miss * 0.4))
				* turn(0, 0, steam * 5 * math.sin(t * 38) - out * 12)
		)
	end
end

function poses.anchor(p, t)
	local up = p.done
	local tug = if p.done < 1 then 0.09 * math.sin(t * 5) else 0
	local down = -4.3 * (1 - up) + tug + p.kick * 0.22
	local wag = if p.done < 1
		then turn(0, 0, 3 * math.sin(t * 4) + p.kick * 6 * math.sin(t * 40))
		else CFrame.identity
	move(p, "Anchor", CFrame.new(0, down, 0) * wag)
	-- it lets go at the very top, and only its nose is left out of the water
	local drop = if up < 1
		then 0
		elseif p.active then math.clamp((t - (p.roundAt or t)) / 0.5, 0, 1)
		else 1
	if up < 1 then
		p.roundAt = t
	end
	move(p, "Shark", CFrame.new(0, down - 2.6 * drop ^ 2, 0) * wag)
	move(p, "Crank", turn(0, 0, -up * 1080 - p.kick * 20))
	-- the rope, from the sheave down to the anchor's eye
	local rope = part(p, "Rope")
	if rope then
		local top, low = 8.7, 7.65 + down
		local long = math.max(top - low, 0.1)
		rope.Size = Vector3.new(long, 0.2, 0.2)
		rope.CFrame = p.base * CFrame.new(-0.5, (top + low) / 2, 0) * turn(0, 0, 90)
	end
end

--------------------------------------------------------------------------------------- doing one

type Doing = {
	pose: Pose,
	id: string,
	game: Game,
	since: number,
	power: number, -- mash: how full; hold: the bar
	holding: boolean,
	from: number, -- time: when the marker set off
	pausedTill: number,
	lastPress: number,
	over: boolean,
	practice: (() -> ())?, -- the tutorial's (controllers/Practice): called when it's mended
}

function Tasks.start()
	local found: { [Instance]: Pose } = {}
	local doing: Doing? = nil

	local gui = make("ScreenGui", {
		Name = "TourTask",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		DisplayOrder = 28,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Enabled = false,
	}, player:WaitForChild("PlayerGui"))
	-- (the whole screen is the button)
	local hit = make("TextButton", {
		Name = "Hit",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
	}, gui)
	-- THE CARD (the user, 2026-12-24: "the UI for the mini games can look better"; it was a thin bar
	-- and three dots): the job on a dark band with a round tick for each go, the one button drawn big
	-- with your own key on it, and a fat gauge, red to amber to a green zone. The button squashes as
	-- you press and NICE! or MISS! jumps out over the gauge.
	local card = Paper.sheet(gui, {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -30),
		Size = UDim2.fromOffset(640, 188),
	}, true)
	-- (its own size, not S.fit's: on a phone that covered half the screen, and the thing you're mending)
	local cardScale = make("UIScale", {}, card)
	local band = make("Frame", {
		Name = "Band",
		Size = UDim2.new(1, 0, 0, 54),
		BackgroundColor3 = Paper.INK,
		BorderSizePixel = 0,
	}, card)
	local title = Paper.words(band, {
		Position = UDim2.fromOffset(176, 0),
		Size = UDim2.new(1, -350, 1, 0),
		FontFace = Paper.LABEL,
		TextSize = 34,
		TextColor3 = Paper.WHITE,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local how = Paper.words(card, {
		Position = UDim2.fromOffset(176, 58),
		Size = UDim2.new(1, -196, 0, 30),
		FontFace = Paper.LABEL,
		TextSize = 23,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	-- the button, half out of the card's left end
	local base = make("Frame", {
		Name = "Button",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(84, 88),
		Size = UDim2.fromOffset(150, 150),
		BackgroundColor3 = Paper.INK,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, card)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, base)
	make("UIStroke", { Color = Paper.WHITE, Thickness = 4 }, base)
	-- (its side, seen till it's pushed down)
	local side = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 6),
		Size = UDim2.fromOffset(124, 124),
		BackgroundColor3 = Paper.RED_DEEP,
		BorderSizePixel = 0,
	}, base)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, side)
	local face = make("Frame", {
		Name = "Face",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, -6),
		Size = UDim2.fromOffset(124, 124),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 2,
	}, base)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, face)
	local faceTint = make("UIGradient", { Rotation = 90 }, face)
	local key = Paper.words(face, {
		Name = "Key",
		FontFace = Paper.LABEL,
		TextColor3 = Paper.WHITE,
		ZIndex = 3,
	})
	make("UIStroke", { Color = Paper.INK, Thickness = 2.5 }, key)
	local verb = Paper.words(face, {
		Name = "Verb",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.62),
		Size = UDim2.new(1, 0, 0, 26),
		FontFace = Paper.LABEL,
		TextSize = 23,
		TextColor3 = Paper.WHITE,
		ZIndex = 3,
	})
	make("UIStroke", { Color = Paper.INK, Thickness = 2 }, verb)
	-- the gauge
	local track = make("Frame", {
		Name = "Track",
		Position = UDim2.fromOffset(180, 122),
		Size = UDim2.new(1, -208, 0, 42),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, card)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, track)
	make("UIStroke", { Color = Paper.INK, Thickness = 4 }, track)
	local trackTint = make("UIGradient", {}, track)
	local fill = make("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, track)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, fill)
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.fromHex("#FFE07A"), Color3.fromHex("#E89B22")),
	}, fill)
	local green = make("Frame", {
		Name = "Green",
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromScale(0.2, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 2,
	}, track)
	make("UIStroke", { Color = Paper.INK, Thickness = 3 }, green)
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.fromHex("#6FE07F"), Color3.fromHex("#2E9E4E")),
	}, green)
	local shine = Paper.gloss(track, 16, 0.55)
	shine.Position = UDim2.fromOffset(14, 5)
	shine.Size = UDim2.new(1, -28, 0, 12)
	shine.ZIndex = 3
	-- the marker: a needle with a round head
	local marker = make("Frame", {
		Name = "Marker",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(0, 9, 1, 22),
		BackgroundColor3 = Paper.WHITE,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, track)
	make("UICorner", { CornerRadius = UDim.new(0, 4) }, marker)
	make("UIStroke", { Color = Paper.INK, Thickness = 3 }, marker)
	local head = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(24, 24),
		BackgroundColor3 = Paper.RED_HI,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, marker)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, head)
	make("UIStroke", { Color = Paper.INK, Thickness = 3 }, head)
	-- how many are in: a ring each, ticked green
	type Pip = { ring: Frame, tick: Frame, scale: UIScale }
	local pips: { Pip } = {}
	for k = 1, 3 do
		local ring = make("Frame", {
			Name = "Pip" .. k,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(28, 28),
			BackgroundColor3 = Color3.fromHex("#453A31"),
			BorderSizePixel = 0,
		}, band)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ring)
		make("UIStroke", { Color = Paper.PAPER, Thickness = 2.5 }, ring)
		-- (two strokes of a tick, turned as one)
		local tick = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, -2),
			Size = UDim2.fromOffset(9, 16),
			BackgroundTransparency = 1,
			Rotation = 42,
			Visible = false,
		}, ring)
		for _, r in { UDim2.fromOffset(4, 16), UDim2.fromOffset(9, 4) } do
			make("Frame", {
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.fromScale(1, 1),
				Size = r,
				BackgroundColor3 = Paper.WHITE,
				BorderSizePixel = 0,
			}, tick)
		end
		pips[k] = { ring = ring, tick = tick, scale = make("UIScale", {}, ring) }
	end
	local function pipsAre(n: number, of: number)
		for k, pip in pips do
			pip.ring.Visible = of > 1 and k <= of
			pip.ring.Position = UDim2.new(1, -94 - (of - k) * 40, 0.5, 0)
			local on = k <= n
			if on and not pip.tick.Visible then
				pip.scale.Scale = 1.7
				TweenService:Create(
					pip.scale,
					TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
					{ Scale = 1 }
				):Play()
			end
			pip.tick.Visible = on
			pip.ring.BackgroundColor3 = if on then Paper.GREEN else Color3.fromHex("#453A31")
		end
	end
	-- NICE! and MISS!, out over the gauge
	local pop = Paper.words(card, {
		Name = "Pop",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 78, 0, -34),
		Size = UDim2.fromOffset(300, 60),
		FontFace = Paper.LABEL,
		TextSize = 56,
		Visible = false,
		ZIndex = 8,
	})
	make("UIStroke", { Color = Paper.INK, Thickness = 5 }, pop)
	local popScale = make("UIScale", {}, pop)
	local popped = 0
	local function shout(text: string, colour: Color3, keep: boolean?)
		popped += 1
		local mine = popped
		pop.Text = text
		pop.TextColor3 = colour
		pop.Visible = true
		popScale.Scale = 0.4
		TweenService:Create(
			popScale,
			TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = 1 }
		):Play()
		if not keep then
			task.delay(0.6, function()
				if popped == mine then
					pop.Visible = false
				end
			end)
		end
	end
	local stopButton = make("TextButton", {
		Name = "Stop",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(40, 40),
		BackgroundColor3 = Paper.BLOOD,
		BorderSizePixel = 0,
		FontFace = Paper.LABEL,
		TextSize = 24,
		TextColor3 = Paper.PAPER,
		Text = "X",
		ZIndex = 5,
	}, band)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, stopButton)
	Keys.glyph(stopButton, Enum.KeyCode.ButtonB, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromScale(0.75, 0.75),
		ZIndex = 7,
	})
	Keys.glyph(key, Enum.KeyCode.ButtonA, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(78, 78),
		ZIndex = key.ZIndex + 1,
	})

	-- the face: your key and what to do with it, green in the green
	local lit: boolean? = nil
	local function light(on: boolean)
		if lit ~= on then
			lit = on
			faceTint.Color = if on
				then ColorSequence.new(Color3.fromHex("#6FE07F"), Color3.fromHex("#2E9E4E"))
				else ColorSequence.new(Paper.RED_HI, Paper.BLOOD)
			side.BackgroundColor3 = if on then Color3.fromHex("#1C6B33") else Paper.RED_DEEP
		end
	end
	local function label(kind: string)
		local does = if kind == "hold" then "HOLD" else "PRESS"
		local mode = Device.mode()
		if mode == "Touch" then
			key.Text = if kind == "hold" then "HOLD" else "TAP"
			key.TextSize = 42
			key.Position = UDim2.fromScale(0, 0)
			key.Size = UDim2.fromScale(1, 1)
			verb.Visible = false
		else
			key.Text = if mode == "Pad" then "" else "E" -- (a controller's A is drawn: ui/Keys)
			key.TextSize = 66
			key.Position = UDim2.fromScale(0, 0.06)
			key.Size = UDim2.fromScale(1, 0.58)
			verb.Text = does
			verb.Visible = true
		end
	end
	-- the gauge's colours for a green zone from `lo` to `hi` (none: a plain dark well)
	local function zone(lo: number?, hi: number?)
		if lo == nil or hi == nil then
			trackTint.Color = ColorSequence.new(Color3.fromHex("#453A31"))
			green.Visible = false
			return
		end
		green.Visible = true
		green.Position = UDim2.fromScale((lo + hi) / 2, 0)
		green.Size = UDim2.fromScale(hi - lo, 1)
		local red, amber = Color3.fromHex("#C22F3A"), Color3.fromHex("#F0A92C")
		trackTint.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, red),
			ColorSequenceKeypoint.new(lo, amber),
			ColorSequenceKeypoint.new(hi, amber),
			ColorSequenceKeypoint.new(1, red),
		})
	end
	local function zoneFor(g: Game, n: number)
		if g.kind == "hold" then
			zone(HOLD_GREEN[1], HOLD_GREEN[2])
		elseif g.kind == "time" then
			local at = (g.green :: { number })[math.min(n + 1, 3)]
			local w = (g.wide or 0.2) / 2
			zone(at - w, at + w)
		else
			zone()
		end
	end

	local function poseOf(m: Model): Pose?
		local p = found[m]
		if p == nil then
			if m:GetAttribute("Task") == nil or m:FindFirstChild("Grip") == nil then
				return nil
			end
			p = {
				model = m,
				base = m:GetPivot(),
				pivots = {},
				parts = {},
				done = 1,
				kick = 0,
				miss = 0,
				mark = 0,
				round = 0,
				active = false,
				broken = false,
				still = false,
			}
			found[m] = p :: Pose
		end
		return p
	end

	local function stop(say: string?)
		local d = doing
		if d == nil then
			return
		end
		doing = nil
		S.busy = false
		S.fire("busy")
		ContextActionService:UnbindAction("TourTask")
		ContextActionService:UnbindAction("TourTaskStop")
		Cursor.need("Task", false)
		d.pose.active = false
		gui.Enabled = false
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Custom
		if say then
			S.fire("event", "curator", { text = say })
		end
	end

	local function finished(d: Doing)
		d.over = true
		d.pose.done = 1
		shout("FIXED!", GREEN, true)
		how.Text = ""
		light(true)
		pipsAre(d.pose.round, d.game.rounds)
		play(SOUND.done, 0.9)
		-- (the server takes none sooner than config/Night.TaskLeast)
		task.delay(math.max(0.7, Config.TaskLeast + 0.2 - (os.clock() - d.since)), function()
			if doing == d then
				if d.practice then
					stop()
					d.practice()
				else
					Net.fire("NightTask", "done")
					stop()
				end
			end
		end)
	end

	-- one round of a held or timed one went in, or missed
	local function round(d: Doing, good: boolean)
		local p = d.pose
		if good then
			p.round += 1
			p.kick = 1
			play(SOUND.thud, 1, 1.1 + p.round * 0.12)
			if p.round >= d.game.rounds then
				finished(d)
				return
			end
		else
			p.miss = 1
			play(SOUND.boing, 0.8, 0.95 + math.random() * 0.25)
		end
		shout(if good then "NICE!" else "MISS!", if good then GREEN else Paper.RED_HI)
		pipsAre(p.round, d.game.rounds)
		zoneFor(d.game, p.round)
		d.pausedTill = os.clock() + 0.35
		d.from = d.pausedTill
		d.power = 0
	end

	local function markNow(d: Doing): number
		-- there and back, at an even pace
		local beat = d.game.beat or 1.4
		local x = math.max(os.clock() - d.from, 0) / beat % 2
		return if x <= 1 then x else 2 - x
	end

	local function press(down: boolean)
		local d = doing
		if d == nil or d.over then
			return
		end
		local now = os.clock()
		local kind = d.game.kind
		if kind == "mash" then
			if down and now - d.lastPress >= PRESS_GAP then
				d.lastPress = now
				d.power = math.min(1, d.power + 1 / PRESSES)
				d.pose.kick = 1
				play(SOUND.pop, 0.55, 0.8 + d.power * 0.7)
				if d.power >= 1 then
					finished(d)
				end
			end
		elseif now < d.pausedTill then
			return
		elseif kind == "time" then
			if down then
				local at = (d.game.green :: { number })[d.pose.round + 1]
				local off = math.abs(markNow(d) - at)
				round(d, off <= (d.game.wide or 0.2) / 2 + 0.02)
			end
		elseif down then
			d.holding = true
		elseif d.holding then
			d.holding = false
			if d.power > 0.12 then
				round(d, d.power >= HOLD_GREEN[1] - 0.02 and d.power <= HOLD_GREEN[2] + 0.02)
			else
				d.power = 0
			end
		end
	end

	hit.InputBegan:Connect(function(io: InputObject)
		if
			io.UserInputType == Enum.UserInputType.Touch
			or io.UserInputType == Enum.UserInputType.MouseButton1
		then
			press(true)
		end
	end)
	hit.InputEnded:Connect(function(io: InputObject)
		if
			io.UserInputType == Enum.UserInputType.Touch
			or io.UserInputType == Enum.UserInputType.MouseButton1
		then
			press(false)
		end
	end)
	local function giveUp()
		if doing and not (doing :: Doing).over then
			if (doing :: Doing).practice == nil then
				Net.fire("NightTask", "stop")
			end
			stop()
		end
	end
	stopButton.Activated:Connect(giveUp)

	local function begin(m: Model, id: string, practice: (() -> ())?)
		local p = poseOf(m)
		local g = GAMES[id]
		if p == nil or g == nil or doing ~= nil then
			return
		end
		p.active, p.round, p.mark, p.done, p.kick, p.miss = true, 0, 0, 0, 0, 0
		local now = os.clock()
		doing = {
			pose = p,
			id = id,
			game = g,
			since = now,
			power = 0,
			holding = false,
			from = now + 0.4,
			pausedTill = now + 0.4,
			lastPress = 0,
			over = false,
			practice = practice,
		}
		S.busy = true
		S.fire("busy")
		Cursor.need("Task", true)
		ContextActionService:BindActionAtPriority(
			"TourTask",
			function(_, state: Enum.UserInputState): Enum.ContextActionResult
				if state == Enum.UserInputState.Begin then
					press(true)
				elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
					press(false)
				end
				return Enum.ContextActionResult.Sink
			end,
			false,
			3000,
			Enum.KeyCode.Space,
			Enum.KeyCode.E,
			Enum.KeyCode.ButtonA,
			Enum.KeyCode.ButtonX
		)
		ContextActionService:BindActionAtPriority(
			"TourTaskStop",
			function(_, state: Enum.UserInputState): Enum.ContextActionResult
				if state == Enum.UserInputState.Begin then
					giveUp()
				end
				return Enum.ContextActionResult.Sink
			end,
			false,
			3000,
			Enum.KeyCode.ButtonB
		)
		local words = Config.TaskWords[id]
		title.Text = words.prompt
		how.Text = words.how
		cardScale.Scale = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 640, 0.66, 1.15)
		marker.Visible = g.kind ~= "mash"
		fill.Visible = g.kind == "mash"
		label(g.kind)
		light(false)
		zoneFor(g, 0)
		for _, pip in pips do
			pip.tick.Visible = false
		end
		pipsAre(0, g.rounds)
		popped += 1
		pop.Visible = false
		gui.Enabled = true
	end

	-- THE TUTORIAL'S (controllers/Practice): the same station and the same game, `done` when it's
	-- mended; its station drawn like the tour's while it's there (nil: put away)
	local practiceStation: Model? = nil
	function Tasks.station(m: Model?)
		stop()
		practiceStation = m
	end
	function Tasks.practice(m: Model, id: string, done: () -> ())
		begin(m, id, done)
	end

	S.changed:Connect(function(what: string, kind: any, data: any)
		if what == "event" then
			if kind == "task" and typeof(data.model) == "Instance" then
				begin(data.model, tostring(data.id))
			elseif kind == "taskOver" then
				local mended = type(data) == "table" and data.mended == true
				if doing and not (doing :: Doing).over then
					stop(if mended then "Somebody else just finished that one!" else nil)
				elseif doing then
					stop()
				end
			elseif kind == "taskFaked" then
				S.fire("event", "curator", {
					text = "You faked it. It's still broken, so walk away before anyone looks!",
				})
			end
		elseif what == "reset" or what == "out" then
			stop()
		end
	end)

	-- whoever's hidden from this camera while you work
	local unseen: { [Model]: boolean } = {}
	local function show(m: Model, on: boolean)
		-- (the knife and revolver on a belt are kept apart, under workspace.SkeletonArms)
		local arms = workspace:FindFirstChild("SkeletonArms")
		local worn = arms and arms:FindFirstChild(m.Name)
		for _, from in { m, worn :: any } do
			for _, b in (from :: Instance):GetDescendants() do
				if b:IsA("BasePart") then
					b.LocalTransparencyModifier = if on then 0 else 1
				end
			end
		end
	end
	-- the living (ghosts are hidden already, by controllers/Night/ghost)
	local function guests(): { Model }
		local out = {}
		for _, pl in Players:GetPlayers() do
			if pl.Character and not pl:GetAttribute("Ghost") then
				table.insert(out, pl.Character)
			end
		end
		local bots = workspace:FindFirstChild("NightBots")
		for _, m in (if bots then bots:GetChildren() else {}) :: { Instance } do
			if m:IsA("Model") then
				table.insert(out, m)
			end
		end
		return out
	end

	RunService:BindToRenderStep("TourTasks", Enum.RenderPriority.Camera.Value + 2, function(dt)
		local t = os.clock()
		local cam = workspace.CurrentCamera
		-- every station
		local folder = workspace:FindFirstChild("NightTasks")
		local all = (if folder then folder:GetChildren() else {}) :: { Instance }
		if practiceStation then
			table.insert(all, practiceStation)
		end
		for _, m in all do
			if not m:IsA("Model") then
				continue
			end
			local p = poseOf(m)
			local id = m:GetAttribute("Task")
			local pose = if type(id) == "string" then poses[id] else nil
			if p == nil or pose == nil then
				continue
			end
			local broken = m:GetAttribute("Broken") == true
			if broken ~= p.broken then
				p.broken = broken
				p.still = false
				if broken and not p.active then
					p.round = 0
				end
			end
			p.kick = math.max(0, p.kick - dt * 6)
			p.miss = math.max(0, p.miss - dt * 1.8)
			if not p.active then
				local want = if broken then 0 else 1
				p.done += math.clamp(want - p.done, -dt * 2, dt * 2)
			end
			-- (a mended one is left alone, but for the clock's pendulum)
			local settled = not broken
				and not p.active
				and p.done >= 1
				and p.kick == 0
				and p.miss == 0
			if settled and p.still and id ~= "clock" then
				continue
			end
			p.still = settled
			if (cam.CFrame.Position - p.base.Position).Magnitude < 160 or settled then
				pose(p, t)
			end
		end
		for m in found do
			if m.Parent == nil then
				found[m] = nil
			end
		end
		-- the one you're at
		local d = doing
		if d == nil then
			return
		end
		local p = d.pose
		local c = player.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if
			p.model.Parent == nil
			or h == nil
			or (d.practice == nil and workspace:GetAttribute("NightStage") ~= "roam")
		then
			stop()
			return
		end
		if not d.over and t - d.since > 0.4 and h.MoveDirection.Magnitude > 0.2 then
			giveUp()
			return
		end
		if not d.over then
			local kind = d.game.kind
			if kind == "mash" then
				-- (it slips back if you stop)
				if t - d.lastPress > 0.45 then
					d.power = math.max(0, d.power - dt * 0.12)
				end
				p.done = d.power
				-- (never narrower than its own round ends)
				fill.Size = UDim2.fromScale(if d.power <= 0 then 0 else math.max(d.power, 0.11), 1)
			elseif kind == "hold" then
				if d.holding then
					d.power += dt / HOLD_TIME
					if d.power >= 1 then
						d.holding = false
						round(d, false)
					end
				end
				p.mark = d.power
				marker.Position = UDim2.fromScale(math.min(d.power, 1), 0.5)
				light(d.power >= HOLD_GREEN[1] and d.power <= HOLD_GREEN[2])
			else
				p.mark = markNow(d)
				local at = (d.game.green :: { number })[math.min(p.round + 1, 3)]
				marker.Position = UDim2.fromScale(p.mark, 0.5)
				light(math.abs(p.mark - at) <= (d.game.wide or 0.2) / 2)
			end
		end
		-- (the button goes down as you press; a mashed one keeps bobbing to say so)
		local down = if d.holding then 1 else p.kick
		if d.game.kind == "mash" and not d.over and t - d.lastPress > 0.45 then
			down = 0.5 + 0.5 * math.sin(t * 14)
		end
		face.Position = UDim2.new(0.5, 0, 0.5, -6 + 11 * down)
		-- the camera: round to the front of it, you out of the way
		cam.CameraType = Enum.CameraType.Scriptable
		-- (low, so the thing itself stands clear above the card)
		local tall = d.game.tall or 1
		local look = p.base * Vector3.new(0.2, 2.2 + 1.3 * (tall - 1), 0)
		local want = ThirdPerson.clear(
			p.base * Vector3.new(0, 5, 3),
			p.base * (Vector3.new(2.4, 7, 13) * tall)
		)
		local shake = p.miss ^ 2 * 0.35
		local to = CFrame.lookAt(want, look)
			* CFrame.new(shake * math.sin(t * 60), shake * math.sin(t * 47), 0)
		local ease = math.min(1, (t - d.since) / 0.35)
		cam.CFrame = if ease < 1 then cam.CFrame:Lerp(to, ease) else to
		-- (you, your knife and revolver too, and anyone standing in the shot)
		if c then
			show(c, false)
			unseen[c] = true
		end
		for _, m in guests() do
			local near = (m:GetPivot().Position - p.base.Position).Magnitude < 17
			if near then
				unseen[m] = true
				show(m, false)
			elseif unseen[m] and m ~= c then
				unseen[m] = nil
				show(m, true)
			end
		end
	end)
	-- (your body back once you're done: Roblox's own camera leaves it as it was)
	S.changed:Connect(function(what: string)
		if what == "busy" and not S.busy then
			for m in unseen do
				show(m, true)
			end
			table.clear(unseen)
		end
	end)
end

return Tasks
