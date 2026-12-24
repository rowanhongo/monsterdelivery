--!strict
-- Night/intro  (client)  Skullduggery
--
-- THE TOUR'S INTRO, before the role cards (the user, 2026-12-06: "at the beginning it should be
-- like, welcome to the tour of the museum, and then you see the rooms flashing one by one, and you
-- guys will be guests... so there's context before every game. Just a short intro, with the
-- stork's face as he speaks, so they know who's speaking"). It plays through the "welcome" stage
-- (config/Night.Opening.welcome), the same on every screen:
--   1. the Foyer from above, the camera drifting in: the Curator welcomes everyone;
--   2. the tour's rooms flash past one by one, each with its name in ransom letters, like photos
--      in a case file: the Curator says why everyone is a skeleton (it's the museum's night: the
--      old bones step off their plinths for one tour) and that they are his guests;
--   3. back to the guests in the Foyer: "go wherever you like, but mind the lights" - then the cards.
-- The Curator speaks in the tour's dialogue box with his face (Night/hud, "say"). Black bars top
-- and bottom make it a film; any stage change ends it at once.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Areas = require(ReplicatedStorage.Shared.util.MuseumAreas)
local Maps = require(ReplicatedStorage.Shared.config.Maps)
local Paper = require(script.Parent.paper)
local S = require(script.Parent.state)
local Shot = require(script.Parent.Parent.Parent.ui.Shot)

local Intro = {}

local player = Players.LocalPlayer
local make = Paper.make

-- the script: what the Curator says, from when, for how long (seconds into the intro)
local LINES = {
	-- (tonight's place by name: one of the game's tours, config/Night.Tonight)
	{
		at = 0.3,
		text = "", -- (set as it plays: tonight's map, config/Maps)
		hold = 3.9,
	},
	-- (the plinths line went 2026-12-21, the intro down to 10 s: config/Night.Opening.welcome)
	{
		at = 6.4,
		text = "Go wherever you like. But whatever you do... mind the lights.",
		hold = 3.4,
	},
}
local FOYER_SHOT = 3.0 -- the Foyer from above (4.2 till 2026-12-21)
local ROOM_SHOT = 0.8 -- each room (1.0 till 2026-12-21)
local ROOMS_SHOWN = 6
local BAR = 0.11 -- the black bars, a share of the screen's height each

local function roomLabel(name: string): string
	return string.upper(Maps.label(name))
end

function Intro.start()
	local gui = make("ScreenGui", {
		Name = "TourIntro",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		DisplayOrder = 7, -- under the tour hud (8), whose dialogue box speaks over it
		Enabled = false,
	}, player:WaitForChild("PlayerGui"))
	-- (the bars and the flash keep these names: controllers/Record leaves them on screen)
	local top = make("Frame", {
		Name = "Top",
		Size = UDim2.fromScale(1, BAR),
		Position = UDim2.fromScale(0, -BAR),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
	}, gui)
	local bottom = make("Frame", {
		Name = "Bottom",
		AnchorPoint = Vector2.new(0, 1),
		Size = UDim2.fromScale(1, BAR),
		Position = UDim2.fromScale(0, 1 + BAR),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
	}, gui)
	-- a camera flash at each cut
	local flash = make("Frame", {
		Name = "Flash",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Paper.WHITE,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, gui)
	-- the room's name, top left under the bar, ransom letters
	local caption = make("Frame", {
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.new(0.05, 0, BAR, 18),
		Size = UDim2.fromOffset(0, 46),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Visible = false,
	}, gui)
	S.fit(caption)
	local captionWords = Paper.ransom(caption, 42, {})
	-- the title over the Foyer
	local title = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(0, 70),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Visible = false,
	}, gui)
	local titleScale = S.fit(title)
	local titleWords = Paper.ransom(title, 64, {})
	titleWords.set("THE MIDNIGHT TOUR", true)
	-- WHERE TONIGHT'S TOUR IS, under it (the user, 2026-12-07: "the museum will be one of many
	-- maps... more specific... for tonight to tour the museum"): a strip of newsprint
	local tonight = Paper.board(title, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, 8),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 34),
	}, true)
	make("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, tonight)
	local tonightText = Paper.words(tonight, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		FontFace = Paper.LABEL,
		TextSize = 20,
		TextColor3 = Paper.PAPER,
		Text = "",
	})

	local camParams = RaycastParams.new()
	camParams.FilterType = Enum.RaycastFilterType.Exclude
	local function ignoreList(): { Instance }
		local out: { Instance } = {}
		for _, p in Players:GetPlayers() do
			if p.Character then
				table.insert(out, p.Character)
			end
		end
		for _, name in { "NightBots", "NightBodies", "Curator" } do
			local f = workspace:FindFirstChild(name)
			if f then
				table.insert(out, f)
			end
		end
		return out
	end

	-- A SHOT OF A ROOM: from high in a corner, looking across at the middle. The corner is one
	-- that's inside the room (an L-shaped room's box has corners outside it), with a clear view of
	-- the middle (not behind an exhibit), under whatever is above it (the ceilings differ), worked
	-- out once per room. `f` (0..1) drifts it in a little.
	local picked: { [string]: { from: Vector3, look: Vector3 } | false } = {}
	local function pick(name: string, high: number): { from: Vector3, look: Vector3 }?
		local got = picked[name]
		if got then
			return got
		end
		local r = Areas.bounds(name)
		local c = Areas.centre(name)
		if r == nil or c == nil then
			return nil
		end
		camParams.FilterDescendantsInstances = ignoreList()
		camParams.RespectCanCollide = true
		local look = c + Vector3.new(0, 2.5, 0)
		for _, inset in { 0.18, 0.28 } do
			for _, corner in { { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } } do
				local x = c.X + corner[1] * (r.x1 - r.x0) * (0.5 - inset)
				local z = c.Z + corner[2] * (r.z1 - r.z0) * (0.5 - inset)
				local floor = Vector3.new(x, c.Y + 2, z)
				if Areas.at(floor) ~= name then
					continue
				end
				local roof = workspace:Raycast(floor, Vector3.new(0, high, 0), camParams)
				local up = if roof then roof.Distance - 1.5 else high
				if up < 5 then
					continue
				end
				local from = floor + Vector3.new(0, up, 0)
				if workspace:Raycast(from, look - from, camParams) == nil then
					local got2 = { from = from, look = look }
					picked[name] = got2
					return got2
				end
			end
		end
		return nil
	end
	local function roomShot(name: string, f: number, high: number): CFrame?
		local p = pick(name, high)
		if p == nil then
			return nil
		end
		return CFrame.lookAt(p.from:Lerp(p.look, 0.12 * f), p.look)
	end

	-- the guests in the Foyer, from in front and a little above. Where they stand is taken ONCE, as
	-- the shot starts: worked out each frame, the camera swung after everyone walking about (the
	-- user, 2026-12-11: "people are moving around, the camera also moves around with them")
	local groupMid: Vector3? = nil
	local groupFrom: (mid: Vector3, f: number) -> CFrame
	local function groupShot(f: number): CFrame?
		if groupMid then
			return groupFrom(groupMid, f)
		end
		local sum, n = Vector3.zero, 0
		for _, p in Players:GetPlayers() do
			local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if r and p:GetAttribute("InRound") == true then
				sum += r.Position
				n += 1
			end
		end
		local bots = workspace:FindFirstChild("NightBots")
		for _, b in (bots and bots:GetChildren() or {}) :: { Instance } do
			local r = b:FindFirstChild("HumanoidRootPart") :: BasePart?
			if r then
				sum += r.Position
				n += 1
			end
		end
		if n == 0 then
			return nil
		end
		groupMid = sum / n
		return groupFrom(sum / n, f)
	end
	groupFrom = function(mid: Vector3, f: number): CFrame
		local c = Areas.centre(Maps.current().first) or mid
		local away = (mid - c) * Vector3.new(1, 0, 1)
		away = if away.Magnitude > 1 then away.Unit else Vector3.new(0, 0, 1)
		local want = mid + away * (16 - 4 * f) + Vector3.new(0, 7 - 2 * f, 0)
		camParams.FilterDescendantsInstances = ignoreList()
		local hit = workspace:Raycast(mid + Vector3.new(0, 3, 0), want - mid, camParams)
		local at = if hit then mid + (want - mid).Unit * math.max(hit.Distance - 1.5, 4) else want
		return CFrame.lookAt(at, mid + Vector3.new(0, 2, 0))
	end

	local function cut()
		flash.BackgroundTransparency = 0.25
		TweenService:Create(flash, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
	end

	-- ask for every room the intro shows (and the Foyer), all at once; back when they're in or
	-- after `most` seconds
	local function prestream(most: number)
		local left = 0
		local map = Maps.current()
		for _, name in { map.first, table.unpack(map.shown) } do
			local c = Areas.centre(name)
			if c then
				left += 1
				task.spawn(function()
					pcall(player.RequestStreamAroundAsync, player, c, most)
					left -= 1
				end)
			end
		end
		local t0 = os.clock()
		while left > 0 and os.clock() - t0 < most do
			task.wait(0.1)
		end
	end
	-- (and as soon as you're on your way to the tour, well before the intro)
	player:GetAttributeChangedSignal("InRound"):Connect(function()
		if player:GetAttribute("InRound") == true then
			task.spawn(prestream, 10)
		end
	end)

	local stamp = 0
	local function play()
		stamp += 1
		local mine = stamp
		-- tonight's map (config/Maps): its name, its first room, the rooms shown
		local map = Maps.current()
		LINES[1].text = "Good evening, guests! Tonight's midnight tour: " .. map.place .. "."
		tonightText.Text = "TONIGHT: " .. string.upper(map.place)
		-- the rooms it flashes through: the showpieces (the Storeroom and the Cafe don't sell a
		-- museum), any without a clear shot left out. EACH ROOM IS STREAMED IN FIRST (the user,
		-- 2026-12-07: "some rooms aren't loading... for new fresh servers"): the museum streams
		-- round where you stand, so the far rooms weren't on this screen yet. While the Foyer shot
		-- plays, every room is asked for, and only then are the shots picked
		local rooms = {}
		local roomsEnd = math.huge
		task.spawn(function()
			prestream(2.5)
			if mine ~= stamp then
				return
			end
			for _, r in map.shown do
				if #rooms < ROOMS_SHOWN and pick(r, 16) then
					table.insert(rooms, r)
				end
			end
			roomsEnd = FOYER_SHOT + #rooms * ROOM_SHOT
		end)
		gui.Enabled = true
		local ease = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(top, ease, { Position = UDim2.fromScale(0, 0) }):Play()
		TweenService:Create(bottom, ease, { Position = UDim2.fromScale(0, 1) }):Play()
		title.Visible = true
		titleScale.Scale = S.scale() * 0.7
		TweenService
			:Create(titleScale, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Scale = S.scale() })
			:Play()
		for _, line in LINES do
			task.delay(line.at, function()
				if mine == stamp then
					S.fire("say", line.text, line.hold, "bottom")
				end
			end)
		end
		local t0 = os.clock()
		local shown = 0
		RunService:BindToRenderStep("TourIntro", Enum.RenderPriority.Camera.Value + 3, function()
			local cam = workspace.CurrentCamera
			local t = os.clock() - t0
			if mine ~= stamp or workspace:GetAttribute("NightStage") ~= "welcome" then
				RunService:UnbindFromRenderStep("TourIntro")
				cam.CameraType = Enum.CameraType.Custom
				gui.Enabled = false
				top.Position = UDim2.fromScale(0, -BAR)
				bottom.Position = UDim2.fromScale(0, 1 + BAR)
				caption.Visible = false
				title.Visible = false
				return
			end
			cam.CameraType = Enum.CameraType.Scriptable
			local shot: CFrame? = nil
			if t < FOYER_SHOT or roomsEnd == math.huge then
				shot = roomShot(map.first, math.min(t / FOYER_SHOT, 1), 20)
				title.Visible = t < FOYER_SHOT - 0.6
			elseif t < roomsEnd then
				title.Visible = false
				local k = math.floor((t - FOYER_SHOT) / ROOM_SHOT) + 1
				if k ~= shown then
					shown = k
					cut()
					caption.Visible = true
					captionWords.set(roomLabel(rooms[k]), k % 2 == 0)
					-- the case folder's photo: the first room, half way through its shot (the
					-- screen's own render, no UI: ui/Shot)
					if k == 1 then
						local which = stamp
						task.delay(ROOM_SHOT * 0.5, function()
							if
								which == stamp
								and workspace:GetAttribute("NightStage") == "welcome"
							then
								Shot.take(function(c: Content?)
									if c then
										S.casePhoto = c
									end
								end)
							end
						end)
					end
				end
				shot = roomShot(rooms[k], ((t - FOYER_SHOT) % ROOM_SHOT) / ROOM_SHOT, 16)
			else
				if shown ~= -1 then
					shown = -1
					groupMid = nil
					cut()
					caption.Visible = false
				end
				shot = groupShot(math.clamp((t - roomsEnd) / 4, 0, 1))
			end
			if shot then
				cam.CFrame = shot
			end
		end)
	end

	workspace:GetAttributeChangedSignal("NightStage"):Connect(function()
		if
			workspace:GetAttribute("NightStage") == "welcome"
			and player:GetAttribute("InRound") == true
		then
			play()
		end
	end)
	S.changed:Connect(function(what: string)
		if what == "reset" then
			stamp += 1
		end
	end)
end

return Intro
