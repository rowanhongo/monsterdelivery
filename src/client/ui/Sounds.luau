--!strict
-- Sounds  (client ui helper)
--
-- The workshop's and delivery screens' one-shot sounds, by name, played flat on the SFX bus.
-- Ids picked by the user; Win, Menu, Click and Start are the same clips Jungle Juice uses.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local AudioBus = require(ReplicatedStorage.Shared.util.AudioBus)

-- Start skips a clip's quiet lead-in so it lands on the press
type Def = {
	Id: string,
	Volume: number,
	Length: number?,
	Delay: number?,
	Start: number?,
	Speed: number?,
}
-- Win, Menu and the conveyor are the user's picks (Win and Menu are Jungle Juice's clips). The
-- rest were chosen from the free Creator Store by name and maker (bright cartoon pops, boings,
-- chimes, ProSoundEffects' spray) for the satisfying Pet-Simulator feel; swap any that don't land.
local DEFS: { [string]: Def } = {
	Angel = { Id = "rbxassetid://121538758381608", Volume = 0.9 }, -- your baby touching down: a short angel choir (2026-11-21)
	Win = { Id = "rbxassetid://128418686371809", Volume = 0.8 }, -- a baby made, a delivery done
	Menu = { Id = "rbxassetid://117904822279498", Volume = 1 }, -- the workshop opening: a reward chime
	Belt = { Id = "rbxassetid://133106042794013", Volume = 2, Start = 0.25, Length = 0.75 }, -- the conveyor moving (it fades in: skip the quiet start)
	Done = { Id = "rbxassetid://117011707307950", Volume = 1, Speed = 1.25 }, -- DONE: a glitter sparkle (pitched up)
	Flip = { Id = "rbxassetid://119528197720595", Volume = 1 }, -- an order card turning (Balatro's flip)
	Accept = { Id = "rbxassetid://99980076888596", Volume = 1 }, -- TAKE: a positive jingle
	Letter = { Id = "rbxassetid://106984966606682", Volume = 1.2 }, -- the order letter popping up
	Paper = { Id = "rbxassetid://9125723588", Volume = 1 }, -- the paper rustle under the letter's pop
	Restock = { Id = "rbxassetid://104000340117740", Volume = 0.8 }, -- new orders on the board
	GotIt = { Id = "rbxassetid://133820081532712", Volume = 1 }, -- its Got it! button: a soft swoosh away
	Celebrate = { Id = "rbxassetid://2789429656", Volume = 0.8 }, -- a finished baby (also the base unlock)
	Board = { Id = "rbxassetid://6874964659", Volume = 0.6 }, -- the orders board opening (Jungle Juice's menu sound)
	Ui = { Id = "rbxassetid://88442833509532", Volume = 1 }, -- SHOP, REWARDS, BABYDEX and every X
	Button = { Id = "rbxassetid://6586979979", Volume = 1 }, -- HUD buttons (HOME, DELIVER, SHOP...)
	Body = { Id = "rbxassetid://2772396665", Volume = 1.2 }, -- the stamp: a cartoon boing
	Call = { Id = "rbxassetid://109359226723492", Volume = 0.35 }, -- the mailbox hopping for you: Face's pop, soft
	Face = { Id = "rbxassetid://109359226723492", Volume = 1.5 }, -- eyes on: a bubble pop
	Colour = { Id = "rbxassetid://18816874251", Volume = 1.5, Delay = 1 }, -- a paint splash as the baby goes in
	Pattern = { Id = "rbxassetid://9113046623", Volume = 1.5 }, -- the spray can's hiss
	Outfit = { Id = "rbxassetid://138269694368715", Volume = 1.8 }, -- the curtain (the user's original pick)
	Ready = { Id = "rbxassetid://75782190292686", Volume = 0.9 }, -- a machine finished its job: a bright bell ding (2026-11-21, replaced 9126073001)
	Cannon = { Id = "rbxassetid://113437569668587", Volume = 1.6 }, -- the launch tube firing you off (a shockwave boom)
	Gem = { Id = "rbxassetid://80977935658780", Volume = 1.9, Start = 0.1 }, -- a gem picked up on the run (the stamp screen's tick, louder)
	Tap = { Id = "rbxassetid://80977935658780", Volume = 1, Start = 0.1 }, -- each E on the padlock
	Extra = { Id = "rbxassetid://89673330133050", Volume = 1.5, Delay = 0.5 }, -- the claw clicking the accessory on
}

local Sounds = {}

-- one loaded copy of every sound, made up front; each play clones it. A play before its clip
-- has downloaded waits for it (a fresh Sound with a TimePosition set before loading can stay
-- silent: the padlock's first taps on a slow sign-in were lost that way)
local loaded: { [string]: Sound } = {}
local holder = Instance.new("Folder")
holder.Name = "UiSounds"
holder.Parent = SoundService
for _, def in DEFS do
	local s = Instance.new("Sound")
	s.SoundId = def.Id
	s.Parent = holder
	loaded[def.Id] = s
end

local function fire(def: Def, speed: number?)
	local base = loaded[def.Id]
	if not base.IsLoaded then
		local t0 = os.clock()
		while not base.IsLoaded and os.clock() - t0 < 2 do
			task.wait()
		end
	end
	local s = base:Clone()
	s.Volume = def.Volume
	s.PlaybackSpeed = speed or def.Speed or 1
	s.TimePosition = def.Start or 0
	AudioBus.route(s, AudioBus.SFX)
	s.Parent = SoundService
	s.Ended:Once(function()
		s:Destroy()
	end)
	Debris:AddItem(s, def.Length or 30)
	s:Play()
end

-- `speed` is the pitch (1 = as recorded)
function Sounds.play(name: string, speed: number?)
	local def = DEFS[name]
	if def == nil then
		return
	end
	-- (never yields the caller, even while a clip is still loading)
	if def.Delay then -- played a beat late, on the move's moment
		task.delay(def.Delay, fire, def, speed)
	else
		task.spawn(fire, def, speed)
	end
end

return Sounds
