--!strict
-- Night/watched  (client)  Skullduggery
--
-- WATCH YOUR BACK: all through the dark, for every guest who isn't shut in a safe (the user, 2026-12-25:
-- "should be there for the whole night if I'm not in a safe area. To keep the excitement up"), stronger
-- the nearer the murderer is (services/Night sets your "Watched", 0..1: how near, never who or which way):
--   * THE HEARTBEAT: louder and quicker the nearer they are.
--   * THE EDGES of the screen pulse red with each beat, all round (no side gives them away).
-- (THE EYE that opened over it, 2026-12-05 to 2026-12-26, went when the murderer's own eyes began to glow
-- in the dark, Night/eyes: eyes in the dark mean one thing.)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local AudioBus = require(ReplicatedStorage.Shared.util.AudioBus)
local Own = require(ReplicatedStorage.Shared.util.Own)
local UiFont = require(ReplicatedStorage.Shared.util.UiFont)
local S = require(script.Parent.state)

local Eyes = require(script.Parent.eyes)

local Watched = {}

local player = Players.LocalPlayer

-- how strong it is with the murderer nowhere near
local FAR = 0.35
local HEART = "rbxassetid://176554627" -- "Slow Heartbeat", a 1 s loop (sped up as it nears)
local HEART_VOLUME = 1.4

local EDGE = Color3.fromHex("#E8394A")

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	for k, v in props do
		(o :: any)[k] = v
	end
	if parent then
		o.Parent = parent
	end
	return o
end

function Watched.start()
	local gui = make("ScreenGui", {
		Name = "Watched",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		DisplayOrder = 12,
	}, player:WaitForChild("PlayerGui"))

	-- THE EDGES: four gradients from each side inward, all pulsing together
	local sides = {}
	for _, spec in
		{
			{ UDim2.fromScale(1, 0.2), UDim2.fromScale(0, 0), 90 },
			{ UDim2.fromScale(1, 0.2), UDim2.fromScale(0, 0.8), -90 },
			{ UDim2.fromScale(0.14, 1), UDim2.fromScale(0, 0), 0 },
			{ UDim2.fromScale(0.14, 1), UDim2.fromScale(0.86, 0), 180 },
		}
	do
		local f = make("Frame", {
			Size = spec[1],
			Position = spec[2],
			BackgroundColor3 = EDGE,
			BorderSizePixel = 0,
			BackgroundTransparency = 1,
		}, gui)
		make("UIGradient", {
			Rotation = spec[3],
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}, f)
		table.insert(sides, f)
	end

	local words = make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, S.below + 8),
		Size = UDim2.fromOffset(420, 24),
		BackgroundTransparency = 1,
		FontFace = UiFont.TITLE,
		TextSize = 20,
		TextColor3 = EDGE,
		TextStrokeColor3 = Color3.new(0, 0, 0),
		TextStrokeTransparency = 1,
		-- (2026-12-06: "the murderer is watching you doesn't seem to fit... on the prowl"; then
		-- 2026-12-07: "on the prowl... no one understands that. The murderer is hunting"; then the
		-- same day: "instead of murder is hunting have it say watch your back")
		Text = "WATCH YOUR BACK",
		TextTransparency = 1,
	}, gui)

	local heart = make("Sound", {
		Name = "Heartbeat",
		SoundId = HEART,
		Looped = true,
		Volume = 0,
	}, SoundService)
	AudioBus.route(heart, AudioBus.SFX)

	local shown = false
	local phase = 0
	S.fit(words)
	-- A GHOST'S LINE IN THE DARK (the user, 2026-12-21: ghosts "should not be told watch your
	-- back"; "tell them the murderer is making another killing or something... something funny"):
	-- no eye, no heartbeat, no red edges for a ghost (nothing can hurt them; it reverses
	-- 2026-12-07, when ghosts got the eye too), just this, at the top
	local ghostWords = make("TextLabel", {
		Name = "GhostLine",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, S.below + 8),
		Size = UDim2.fromOffset(620, 30),
		BackgroundTransparency = 1,
		FontFace = UiFont.TITLE,
		TextSize = 26,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeColor3 = Color3.new(0, 0, 0),
		TextStrokeTransparency = 1,
		Text = "SHHH... THE MURDERER'S AT WORK. A NEW GHOST FRIEND SOON?",
		TextTransparency = 1,
	}, gui)
	S.fit(ghostWords)
	local ghostShown = 0
	RunService.RenderStepped:Connect(function(dt)
		-- under the tour bar and the Curator's line (Night/hud keeps S.below up to date)
		words.Position = UDim2.new(0.5, 0, 0, S.below + 8)
		local inNight = S.role == "Innocent"
			and not S.out
			and workspace:GetAttribute("NightPhase") == "Night"
		local dark = workspace:GetAttribute("Blackout") == true
		-- (the same for everyone however far off the murderer is, so it gives nothing away)
		local w = Own.get(player, "Watched")
		local near = 0
		if inNight and dark and player:GetAttribute("InSafe") == nil then
			near = math.max(FAR, if type(w) == "number" then w else 0)
		end
		-- (a ghost: its own line, ghostWords; not this)
		local ghost = S.role ~= nil and S.out and workspace:GetAttribute("NightPhase") == "Night"
		ghostShown = math.clamp(
			ghostShown + dt * (if ghost and dark and not S.hushed() then 3 else -3),
			0,
			1
		)
		ghostWords.Position = UDim2.new(0.5, 0, 0, S.below + 8)
		ghostWords.TextTransparency = 1 - ghostShown
		ghostWords.TextStrokeTransparency = 1 - ghostShown
		-- (out of the way of the eyes themselves)
		words.Visible = Eyes.seen() == nil
		local on = near > 0 and dark
		if on ~= shown then
			shown = on
			local info = TweenInfo.new(if on then 0.12 else 0.5)
			TweenService:Create(words, info, {
				TextTransparency = if on then 0 else 1,
				TextStrokeTransparency = if on then 0.3 else 1,
			}):Play()
		end
		-- the heartbeat, and the edges pulsing with it
		if on and not ghost then
			heart.Volume = HEART_VOLUME * (0.4 + 0.6 * near)
			heart.PlaybackSpeed = 0.9 + near * 0.9
			if not heart.IsPlaying then
				heart:Play()
			end
		elseif heart.IsPlaying then
			heart:Stop()
		end
		local rate = if heart.IsPlaying then heart.PlaybackSpeed else 1
		phase = (phase + dt * rate) % 1
		local beat = math.exp(-phase * 7)
		local strength = if on and not ghost then (0.25 + 0.6 * near) * (0.35 + 0.65 * beat) else 0
		for _, f in sides do
			f.BackgroundTransparency = 1 - strength
		end
	end)
end

return Watched
