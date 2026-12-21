--!strict
-- StorkTalk: speech bubbles over a stork, and the "Talk" prompt (E on PC, tap on phone)
-- that makes it say a random line. Client only: every player sees their own conversation.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.config.Palette)
local StorkLines = require(ReplicatedStorage.Shared.config.StorkLines)
local StorkRig = require(ReplicatedStorage.Shared.util.StorkRig)

local AudioBus = require(ReplicatedStorage.Shared.util.AudioBus)

local BLIP_ID = "rbxassetid://72473428563427" -- talk beep, one per few letters
local BLIP_EVERY = 2 -- letters per beep
local BLIP_VOLUME = 0.42 -- (0.35 till 2026-12-16, the user: "that sound that plays when the stork speaks increase by 20 per cent")

local StorkTalk = {}

local blip: Sound? = nil
local function beep(pitch: number)
	if blip == nil then
		local s = Instance.new("Sound")
		s.Name = "StorkBlip"
		s.SoundId = BLIP_ID
		s.Volume = BLIP_VOLUME
		AudioBus.route(s, AudioBus.SFX)
		s.Parent = game:GetService("SoundService")
		blip = s
	end
	local s = blip :: Sound
	s.PlaybackSpeed = pitch * (0.95 + math.random() * 0.1)
	s.TimePosition = 0
	s:Play()
end

-- the talk beep on its own (the Boss's pop-up types with it too)
StorkTalk.beep = beep

-- A VOICE FOR TYPED-OUT WORDS, SPARING (the user, 2026-12-19, of the Curator: "it can beep every
-- other time, not on every [letter]... It can beep where it's pleasant"; it had beeped every third
-- letter at a speed set by the frame rate, so on a fast PC a constant buzz, and was cut that
-- morning). Researched (dialogue "blips": typewriter dialogue plays its blip every Nth letter, not
-- on spaces or punctuation, with a little pitch spread): a beep on every other letter or digit,
-- never on a space or a mark, and never closer than GAP s, whatever the frame rate or speed.
-- Call the returned function with each character as it appears, and `at`, when it was due on the
-- typing's own clock (so a slow PC, several letters a frame, beeps to the same beat as a fast one).
local GAP = 0.11 -- s: at most about 9 beeps a second
function StorkTalk.voice(pitch: number): (string, number?) -> ()
	local letters, last = 0, -math.huge
	return function(ch: string, at: number?)
		if not string.match(ch, "^%w") then
			return
		end
		letters += 1
		local now = at or os.clock()
		if letters % 2 ~= 1 or now - last < GAP then
			return
		end
		last = now
		beep(pitch)
	end
end

-- a text's characters, one per entry (for StorkTalk.voice, beside MaxVisibleGraphemes)
function StorkTalk.chars(text: string): { string }
	local out = {}
	for _, c in utf8.codes(text) do
		table.insert(out, utf8.char(c))
	end
	return out
end

local function body(rig: StorkRig.Rig): BasePart?
	local head = rig.Model:FindFirstChild("Head", true)
	return head and head.Parent :: BasePart?
end

-- Shows one line over the stork (typed out), then removes it. Yields.
-- pitch: the voice (the boss is lower than the workers).
function StorkTalk.bubble(rig: StorkRig.Rig, text: string, seconds: number, pitch: number?)
	local part = body(rig)
	if part == nil then
		return
	end
	local old = rig.Model:FindFirstChild("Bubble")
	if old then
		old:Destroy()
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Bubble"
	gui.Size = UDim2.fromOffset(300, 90)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 80
	local box = Instance.new("TextLabel")
	box.Size = UDim2.fromScale(1, 1)
	box.BackgroundColor3 = Palette.Core.CreamPaper
	box.TextColor3 = Palette.Core.InkPlum
	box.Font = Enum.Font.FredokaOne
	box.TextScaled = true
	box.TextWrapped = true
	box.Text = ""
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 16)
	corner.Parent = box
	local stroke = Instance.new("UIStroke")
	stroke.Parent = box
	stroke.Color, stroke.Thickness = Palette.Core.InkPlum, 3
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local pad = Instance.new("UIPadding")
	pad.Parent = box
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	box.Parent = gui
	gui.Adornee = part
	gui.Parent = rig.Model
	for i = 1, #text do
		if gui.Parent == nil then
			return
		end
		box.Text = string.sub(text, 1, i)
		local ch = string.sub(text, i, i)
		if i % BLIP_EVERY == 1 and ch ~= " " then
			beep(pitch or 1)
		end
		task.wait(0.025)
	end
	task.wait(seconds)
	gui:Destroy()
end

-- Adds a Talk prompt. onTalk (optional) runs first, e.g. to stop the stork and face you.
function StorkTalk.prompt(
	rig: StorkRig.Rig,
	lines: { string },
	onTalk: (() -> ())?,
	pitch: number?
): ProximityPrompt?
	local part = body(rig)
	if part == nil then
		return nil
	end
	local p = Instance.new("ProximityPrompt")
	p.ActionText = "Talk"
	p.ObjectText = ""
	-- talking has its own key, so it never fights E (unlock, orders, launch): G on a keyboard,
	-- Y on a controller (X is every other prompt's); phones tap the prompt as usual
	p.KeyboardKeyCode = Enum.KeyCode.G
	p.GamepadKeyCode = Enum.KeyCode.ButtonY
	p.HoldDuration = 0
	p.MaxActivationDistance = 12
	p.RequiresLineOfSight = false
	p.Parent = part
	local busy = false
	p.Triggered:Connect(function()
		if busy then
			return
		end
		busy = true
		p.Enabled = false
		if onTalk then
			onTalk()
		end
		StorkTalk.bubble(rig, StorkLines.pick(lines), 2.5, pitch)
		p.Enabled = true
		busy = false
	end)
	return p
end

return StorkTalk
