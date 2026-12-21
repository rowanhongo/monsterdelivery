--!strict
-- BoneSounds  (client controller)  Skullduggery
--
-- OWNS: the skeletons' own sounds, and how loud people's footsteps are, on this screen (sounds
--   are client-side: the server never plays them). EVERYTHING LOUDER (the user, 2026-11-30:
--   "increase the sounds like the footsteps and everything"): about twice what it was.
--   * FOOTSTEPS: people walk on Roblox's own footsteps, turned up and heard further.
--   * MOVING (the user, 2026-11-24: "when a skeleton is moving, use this sound, but very
--     softly, like the footstep sound volume"): a soft loop of rattling bones on every walking
--     skeleton, heard from nearby (so you can hear someone coming round a corner). It replaces
--     Roblox's plastic footsteps, which are muted.
--   * BREAKING APART (the user: "the sound that you play when a skeleton is being killed"):
--     on every skeleton's death, from its body, in place of Roblox's "uuhhh".
--   * THE KILL (the user: "when the killer kills you, we'll be using this sound"): on your own
--     death, straight in your ears. There is no killer yet, so any death plays it for now; when
--     the kill is built, it should cue this instead.
--   (The bones' hall echo was removed, the user, 2026-11-30: "doesn't need to echo".)
-- HOW: Roblox's character sounds (PlayerScripts.RbxCharacterSounds) put a "Running" and a
--   "Died" sound in each skeleton's HumanoidRootPart on every screen; this mutes the first,
--   re-voices the second, and adds the rattle beside them, faded in while the skeleton moves.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local AudioBus = require(ReplicatedStorage.Shared.util.AudioBus)

local SOUNDS = {
	move = "rbxassetid://109913671094159", -- "breaking-bones-skeleton", 3.0 s, looped
	breakApart = "rbxassetid://126181727887260", -- "skeleton_break", 2.0 s
	kill = "rbxassetid://112680636998289", -- 3.0 s
}
-- people's footsteps (Roblox's own play at 0.65), and how far they carry
local STEP_VOLUME = 1.3
local STEP_HEAR = 60
-- the rattle sits under the footsteps ("very softly")
local MOVE_VOLUME = 0.6
local MOVE_HEAR = 45 -- studs: the rattle fades out over this far
local MOVE_FADE = 0.15 -- seconds to fade in or out
local MOVING_SPEED = 2 -- studs/s across the floor before it counts as moving
local BREAK_VOLUME = 1.6
local BREAK_HEAR = 90
local KILL_VOLUME = 1.6

local BoneSounds = {}

type Walker = { humanoid: Humanoid, root: BasePart, rattle: Sound, gain: number }
local walkers: { [Model]: Walker } = {}

local function setUp(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if humanoid == nil or root == nil or character.Parent == nil then
		return
	end
	-- people are people: their own footsteps, louder, no bones (only the monster is a skeleton:
	-- services/Bodies)
	if character:GetAttribute("Monster") ~= true then
		local running = root:WaitForChild("Running", 10) :: Sound?
		if running then
			running.Volume = STEP_VOLUME
			running.RollOffMaxDistance = STEP_HEAR
		end
		-- A GHOST MAKES NO SOUND (2026-12-06: "it still makes running sounds if I move as the
		-- ghost"): every one of Roblox's movement sounds on it muted while it's a ghost
		local function hush()
			local ghost = character:GetAttribute("Ghost") == true
			for _, d in root:GetChildren() do
				if d:IsA("Sound") and d.Name ~= "Died" then
					if ghost then
						if d:GetAttribute("LiveVolume") == nil then
							d:SetAttribute("LiveVolume", d.Volume)
						end
						d.Volume = 0
					elseif d:GetAttribute("LiveVolume") ~= nil then
						d.Volume = d:GetAttribute("LiveVolume") :: number
						d:SetAttribute("LiveVolume", nil)
					end
				end
			end
		end
		character:GetAttributeChangedSignal("Ghost"):Connect(hush)
		root.ChildAdded:Connect(function(d)
			if d:IsA("Sound") then
				task.defer(hush)
			end
		end)
		hush()
		return
	end
	local rattle = Instance.new("Sound")
	rattle.Name = "BoneRattle"
	rattle.SoundId = SOUNDS.move
	rattle.Looped = true
	rattle.Volume = 0
	rattle.RollOffMode = Enum.RollOffMode.InverseTapered
	rattle.RollOffMinDistance = 6
	rattle.RollOffMaxDistance = MOVE_HEAR
	AudioBus.route(rattle, AudioBus.SFX)
	rattle.Parent = root
	walkers[character] = { humanoid = humanoid, root = root, rattle = rattle, gain = 0 }
	-- Roblox's own sounds arrive a moment after the character does
	task.spawn(function()
		local running = root:WaitForChild("Running", 10) :: Sound?
		if running then
			running.Volume = 0
		end
		local died = root:WaitForChild("Died", 10) :: Sound?
		if died then
			died.SoundId = SOUNDS.breakApart
			died.Volume = BREAK_VOLUME
			died.RollOffMode = Enum.RollOffMode.InverseTapered
			died.RollOffMinDistance = 10
			died.RollOffMaxDistance = BREAK_HEAR
		end
	end)
	humanoid.Died:Connect(function()
		local w = walkers[character]
		if w then
			w.rattle:Stop()
		end
		walkers[character] = nil
		if Players:GetPlayerFromCharacter(character) == Players.LocalPlayer then
			local kill = Instance.new("Sound")
			kill.Name = "Killed"
			kill.SoundId = SOUNDS.kill
			kill.Volume = KILL_VOLUME
			AudioBus.route(kill, AudioBus.SFX)
			kill.Parent = SoundService
			kill.Ended:Once(function()
				kill:Destroy()
			end)
			kill:Play()
		end
	end)
	character.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			walkers[character] = nil
		end
	end)
end

local function watch(p: Player)
	if p.Character then
		task.spawn(setUp, p.Character)
	end
	p.CharacterAdded:Connect(setUp)
end

local function update(dt: number)
	local step = dt / MOVE_FADE
	for _, w in walkers do
		local v = w.root.AssemblyLinearVelocity
		local state = w.humanoid:GetState()
		local onFoot = state == Enum.HumanoidStateType.Running
			or state == Enum.HumanoidStateType.RunningNoPhysics
		-- the killer climbing walls and ceilings is silent (the user, 2026-11-26: "as they climb
		-- the wall... it's quiet, so they don't make the bone sounds"), and so is an invisible
		-- one (services/Night/abilities)
		local body = w.humanoid.Parent
		local silent = body ~= nil
			and (body:GetAttribute("Invisible") == true or body:GetAttribute("OnWall") == true)
		-- on all fours on the floor (the killer's hunt mode) the bones still rattle
		local crawling = body ~= nil and body:GetAttribute("Crawling") == true
		local moving = (onFoot or crawling)
			and not silent
			and Vector2.new(v.X, v.Z).Magnitude > MOVING_SPEED
		local want = if moving then 1 else 0
		w.gain = if want > w.gain
			then math.min(want, w.gain + step)
			else math.max(want, w.gain - step)
		w.rattle.Volume = MOVE_VOLUME * w.gain
		if w.gain > 0 and not w.rattle.IsPlaying then
			w.rattle:Play()
		elseif w.gain == 0 and w.rattle.IsPlaying then
			w.rattle:Pause() -- picks up mid-rattle next time, so it never restarts the same way
		end
	end
end

function BoneSounds.init() end

function BoneSounds.start()
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	-- the game's own monster (services/Night/monster), in its folder while a night is on
	local function monsterFolder(f: Instance)
		if f.Name ~= "NightMonster" then
			return
		end
		for _, m in f:GetChildren() do
			task.spawn(setUp, m :: Model)
		end
		f.ChildAdded:Connect(function(m)
			task.spawn(setUp, m :: Model)
		end)
	end
	for _, f in workspace:GetChildren() do
		monsterFolder(f)
	end
	workspace.ChildAdded:Connect(monsterFolder)
	RunService.Heartbeat:Connect(update)
end

return BoneSounds
