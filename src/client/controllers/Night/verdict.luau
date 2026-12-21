--!strict
-- Night/verdict  (client)  Skullduggery
--
-- WHO THEY WERE, AFTER THE SHOT, WITH A BEAT OF SUSPENSE (the user, 2026-12-07: "whoever was
-- innocent... it should light up red or green to let people know if they killed the right person...
-- And then can be like a bit of suspense. Maybe the curator says something"). services/Night:
--   "suspense"  the Curator draws it out ("And they were... let's see..."); in silence, the edges of
--               the screen dim, and the shot one's name waits in the middle: RED WAS...
--   "verdict"   the silence breaks on a stamp slammed under the name (Paper.slam, with its thud):
--               green MURDERER (you got them) or red INNOCENT (you didn't), and the whole screen's
--               edges flash that colour.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.config.Night)
local Paper = require(script.Parent.paper)
local S = require(script.Parent.state)

local Verdict = {}

local player = Players.LocalPlayer
local make = Paper.make

local GREEN = Color3.fromHex("#2FA84F")
local RED = Color3.fromHex("#D3263A")
-- (the drum roll and the innocent's sting were cut the same day, 2026-12-07: "they're not creepy.
-- They're removing the aura of creepiness. Keep it out": the wait is silent. An innocent's LETDOWN
-- came back 2026-12-16: "when you kill an innocent, there needs to be a sound to let down. It's
-- just so empty... a short one... a sound of disappointment")
local SOUNDS = {
	-- "1812 Overture (sting b)", APM Music: they got the murderer
	right = { id = "rbxassetid://9045751375", volume = 0.7 },
	-- "sad_trombone_slump_02" (Creator Store, 1.96 s): they shot an innocent
	wrong = { id = "rbxassetid://87193628501201", volume = 0.8 },
}
local HOLD = 2.8 -- seconds the verdict stays

local function play(spec: { id: string, volume: number }): Sound
	local s = Instance.new("Sound")
	s.SoundId = spec.id
	s.Volume = spec.volume
	s.Parent = SoundService
	s:Play()
	game:GetService("Debris"):AddItem(s, 8)
	return s
end

local function hexOf(colour: any): string
	for _, c in Config.BoneColours do
		if c.name == colour then
			return c.hex
		end
	end
	return "#EFE4CB"
end

function Verdict.start()
	-- (loaded now, so they land on the stamp, not a second after it: Night/blackout's scream)
	task.spawn(function()
		local list = {}
		for _, spec in SOUNDS do
			local pre = Instance.new("Sound")
			pre.SoundId = spec.id
			table.insert(list, pre)
		end
		game:GetService("ContentProvider"):PreloadAsync(list)
	end)
	local gui = make("ScreenGui", {
		Name = "TourVerdict",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		DisplayOrder = 40,
		Enabled = false,
	}, player:WaitForChild("PlayerGui"))
	-- the edges: dim while it waits, then the verdict's colour
	local edges = {}
	for _, spec in
		{
			{ UDim2.fromScale(1, 0.28), UDim2.fromScale(0, 0), 90 },
			{ UDim2.fromScale(1, 0.28), UDim2.fromScale(0, 0.72), -90 },
			{ UDim2.fromScale(0.2, 1), UDim2.fromScale(0, 0), 0 },
			{ UDim2.fromScale(0.2, 1), UDim2.fromScale(0.8, 0), 180 },
		}
	do
		local f = make("Frame", {
			Size = spec[1],
			Position = spec[2],
			BackgroundColor3 = Color3.new(0, 0, 0),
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
		table.insert(edges, f)
	end
	local middle = make("Frame", {
		Name = "Middle",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(560, 150),
		BackgroundTransparency = 1,
	}, gui)
	local scale = S.fit(middle)
	-- the name on a strip of newsprint: RED WAS...
	local plate = Paper.board(middle, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 52),
	}, true)
	make("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, plate)
	local name = Paper.words(plate, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		FontFace = Paper.LABEL,
		TextSize = 34,
		TextColor3 = Paper.PAPER,
		RichText = true,
	})
	local stamps: { [boolean]: Frame } = {}
	for _, right in { true, false } do
		local st = Paper.stamp(middle, if right then "MURDERER" else "INNOCENT", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.74),
			Size = UDim2.fromOffset(0, 64),
			Rotation = if right then -7 else 6,
			Visible = false,
		}, if right then GREEN else RED)
		-- (a solid paper back, so it reads over any room)
		st.BackgroundColor3 = Paper.WHITE
		st.BackgroundTransparency = 0.08
		stamps[right] = st
	end

	local stamp = 0
	local edgeTarget, edgeColour, dots = 1, Color3.new(0, 0, 0), 0
	local function setEdges(transparency: number, colour: Color3, seconds: number)
		edgeTarget, edgeColour = transparency, colour
		for _, f in edges do
			f.BackgroundColor3 = colour
			TweenService
				:Create(f, TweenInfo.new(seconds), { BackgroundTransparency = transparency })
				:Play()
		end
	end
	local waiting: { name: string, colour: string }? = nil
	local function hide(mine: number)
		if mine ~= stamp then
			return
		end
		setEdges(1, edgeColour, 0.4)
		task.delay(0.45, function()
			if mine == stamp then
				gui.Enabled = false
				waiting = nil
			end
		end)
	end
	local function label(who: string, colour: string, tail: string): string
		return string.format(
			'<font color="%s">%s</font> %s',
			hexOf(colour),
			string.upper(who),
			tail
		)
	end
	-- the dots after WAS tick on while it waits
	RunService.RenderStepped:Connect(function(dt)
		if waiting == nil then
			return
		end
		dots += dt * 2.5
		name.Text =
			label(waiting.name, waiting.colour, "WAS" .. string.rep(".", 1 + math.floor(dots) % 3))
	end)

	S.changed:Connect(function(what: string, kind: any, data: any)
		if what == "reset" then
			stamp += 1
			gui.Enabled = false
			waiting = nil
			return
		end
		if what ~= "event" or type(data) ~= "table" or S.role == nil then
			return
		end
		if kind == "suspense" then
			stamp += 1
			local mine = stamp
			gui.Enabled = true
			stamps[true].Visible, stamps[false].Visible = false, false
			waiting = { name = tostring(data.name or "?"), colour = tostring(data.colour or "") }
			dots = 0
			setEdges(0.35, Color3.new(0, 0, 0), 0.5)
			local size = S.scale()
			scale.Scale = size * 0.7
			TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = size })
				:Play()
			-- (should the verdict never come, it goes)
			task.delay((tonumber(data.seconds) or 2) + Config.Stage.verdict + 1, function()
				hide(mine)
			end)
		elseif kind == "verdict" then
			stamp += 1
			local mine = stamp
			local right = data.murderer == true
			gui.Enabled = true
			waiting = nil
			name.Text = label(tostring(data.name or "?"), tostring(data.colour or ""), "WAS")
			play(if right then SOUNDS.right else SOUNDS.wrong)
			-- stamped down, with the stamp's thud (the user, 2026-12-10: "let it stamp on... like a
			-- stamp like innocent. Also, murder stamps on the same way")
			local st = stamps[right]
			stamps[not right].Visible = false
			st.Visible = true
			Paper.slam(st)
			-- the screen lights up its colour, a flash then a glow
			local colour = if right then GREEN else RED
			setEdges(0, colour, 0.08)
			task.delay(0.2, function()
				if mine == stamp then
					setEdges(0.3, colour, 0.6)
				end
			end)
			task.delay(HOLD, function()
				hide(mine)
			end)
		end
	end)
	local _ = edgeTarget
end

return Verdict
