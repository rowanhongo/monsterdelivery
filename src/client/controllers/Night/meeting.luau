--!strict
-- Night/meeting  (client)  Skullduggery
--
-- A MEETING on this screen (services/Night `meeting`):
--   * EMERGENCY MEETING: when it was the button, who pressed it, in ransom letters (a body has its
--     own shot, Night/body);
--   * THE BLINK: a quick fade to black and back while the server stands everyone in the ring;
--   * THE ACCUSATION: while everyone talks, whoever called it gets the lineup, WHO DID IT?, and may
--     press one face. Everyone sees it: a banner, and ACCUSED over that skeleton till the verdict.
--     Everyone still points at whoever they like.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.config.Night)
local Net = require(ReplicatedStorage.Shared.net)
local Cursor = require(script.Parent.Parent.Parent.ui.Cursor)
local Focus = require(script.Parent.Parent.Parent.ui.Focus)
local Paper = require(script.Parent.paper)
local S = require(script.Parent.state)

local Meeting = {}

local player = Players.LocalPlayer
local make = Paper.make
local TILE_W, TILE_H = 96, 122

local function colourOf(name: any): Color3
	for _, c in Config.BoneColours do
		if c.name == name then
			return Color3.fromHex(c.hex)
		end
	end
	return S.BONE
end

local function others(): { Model }
	local out = {}
	for _, p in Players:GetPlayers() do
		local c = p.Character
		if
			p ~= player
			and c
			and c:GetAttribute("Ghost") ~= true
			and p:GetAttribute("InRound") == true
		then
			table.insert(out, c)
		end
	end
	local bots = workspace:FindFirstChild("NightBots")
	for _, b in (bots and bots:GetChildren() or {}) :: { Instance } do
		if b:IsA("Model") and b:GetAttribute("Ghost") ~= true then
			table.insert(out, b)
		end
	end
	return out
end

function Meeting.start()
	local pg = player:WaitForChild("PlayerGui")
	-- (its name and "Black" are the ones controllers/Record leaves on screen)
	local blinkGui = make("ScreenGui", {
		Name = "TourBlink",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		DisplayOrder = 60,
	}, pg)
	local black = make("Frame", {
		Name = "Black",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, blinkGui)
	local function fade(to: number, seconds: number)
		TweenService:Create(black, TweenInfo.new(seconds, Enum.EasingStyle.Sine), {
			BackgroundTransparency = to,
		}):Play()
	end

	local gui = make("ScreenGui", {
		Name = "TourMeeting",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 11,
	}, pg)
	-- the splash and the banner: a big line in ransom letters, a slip with who under it
	local splash = make("Frame", {
		Name = "Splash",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(0, 130),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Visible = false,
	}, gui)
	make("UIListLayout", {
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, splash)
	local splashScale = S.fit(splash)
	local splashTitle = Paper.ransom(splash, 60, { LayoutOrder = 1 })
	local slip = Paper.sheet(splash, {
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 44),
	}, true)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 16),
		PaddingRight = UDim.new(0, 16),
	}, slip)
	local slipWords = Paper.words(slip, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		FontFace = Paper.LABEL,
		TextSize = 26,
	})
	local splashStamp = 0
	local function show(title: string, under: string, seconds: number, y: number)
		splashStamp += 1
		local mine = splashStamp
		splashTitle.set(title, true)
		slipWords.Text = under
		splash.Position = UDim2.fromScale(0.5, y)
		splash.Visible = true
		local size = S.scale()
		splashScale.Scale = size * 1.6
		TweenService
			:Create(splashScale, TweenInfo.new(0.28, Enum.EasingStyle.Back), { Scale = size })
			:Play()
		Paper.thud(0.7, 1.2)
		task.delay(seconds, function()
			if mine == splashStamp then
				splash.Visible = false
			end
		end)
	end

	-- WHO DID IT? the caller's lineup, along the foot of the screen
	local lineup = make("Frame", {
		Name = "Accuse",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -18),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundColor3 = Paper.PAPER,
		BorderSizePixel = 0,
		Visible = false,
	}, gui)
	make("UICorner", { CornerRadius = UDim.new(0, 4) }, lineup)
	make("UIStroke", {
		Color = Paper.INK,
		Thickness = 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, lineup)
	make("UIPadding", {
		PaddingTop = UDim.new(0, 12),
		PaddingBottom = UDim.new(0, 14),
		PaddingLeft = UDim.new(0, 16),
		PaddingRight = UDim.new(0, 16),
	}, lineup)
	make("UIListLayout", {
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, lineup)
	local lineupScale = make("UIScale", {}, lineup)
	Paper.words(lineup, {
		LayoutOrder = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 30),
		FontFace = Paper.LABEL,
		TextSize = 28,
		TextColor3 = Paper.BLOOD,
		Text = "ACCUSE SOMEONE",
	})
	local row = make("Frame", {
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
	}, lineup)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, row)

	local function shut()
		if lineup.Visible then
			lineup.Visible = false
			Cursor.need("Accuse", false)
		end
	end
	Focus.add({ lineup }, { back = shut })
	local function open()
		for _, c in row:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local list = others()
		for k, m in list do
			local p = Players:GetPlayerFromCharacter(m)
			local tile = make("TextButton", {
				LayoutOrder = k,
				Size = UDim2.fromOffset(TILE_W, TILE_H),
				BackgroundColor3 = Paper.WHITE,
				BorderSizePixel = 0,
				Text = "",
			}, row)
			make("UICorner", { CornerRadius = UDim.new(0, 5) }, tile)
			make("UIStroke", {
				Color = Paper.INK,
				Thickness = 2,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}, tile)
			local shot = make("Frame", {
				Position = UDim2.fromOffset(5, 5),
				Size = UDim2.fromOffset(TILE_W - 10, TILE_W - 10),
				BackgroundColor3 = colourOf(m:GetAttribute("BoneColour")):Lerp(Paper.INK, 0.35),
				BorderSizePixel = 0,
				ClipsDescendants = true,
			}, tile)
			Paper.portrait(shot, m, true)
			Paper.words(tile, {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -4),
				Size = UDim2.new(1, -8, 0, 22),
				FontFace = Paper.LABEL,
				TextSize = 16,
				TextTruncate = Enum.TextTruncate.AtEnd,
				RichText = false,
				Text = string.upper(if p then p.DisplayName else m.Name),
			})
			tile.Activated:Connect(function()
				Net.fire("NightAccuse", m)
				shut()
			end)
		end
		local wide = #list * (TILE_W + 10) + 40
		lineupScale.Scale = math.min(S.scale(), gui.AbsoluteSize.X * 0.94 / wide)
		lineup.Visible = true
		Cursor.need("Accuse", true)
	end

	-- ACCUSED, over their head till it's settled
	local mark: BillboardGui? = nil
	local function unmark()
		if mark then
			(mark :: BillboardGui):Destroy()
			mark = nil
		end
	end
	local function markOn(m: Model)
		unmark()
		local k = S.scale()
		local b = make("BillboardGui", {
			Name = "Accused",
			Adornee = m:FindFirstChild("Head"),
			Size = UDim2.fromOffset(170 * k, 40 * k),
			StudsOffsetWorldSpace = Vector3.new(0, 4.4, 0),
			AlwaysOnTop = true,
			LightInfluence = 0,
		}, gui)
		local tag = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.9, 0.9),
			BackgroundColor3 = Paper.BLOOD,
			BorderSizePixel = 0,
		}, b)
		make("UIStroke", { Color = Paper.INK, Thickness = 3 }, tag)
		Paper.words(tag, {
			Size = UDim2.fromScale(1, 1),
			FontFace = Paper.LABEL,
			TextSize = 24 * k,
			TextColor3 = Paper.WHITE,
			Text = "ACCUSED",
		})
		mark = b
	end

	workspace:GetAttributeChangedSignal("NightStage"):Connect(function()
		local stage = workspace:GetAttribute("NightStage")
		if stage ~= "talk" then
			shut()
		end
		-- (the counts go over the heads as the shots are called)
		if stage ~= "talk" and stage ~= "vote" then
			unmark()
		end
	end)
	S.changed:Connect(function(what: string, kind: any, data: any)
		if what == "reset" then
			shut()
			unmark()
			splashStamp += 1
			splash.Visible = false
			black.BackgroundTransparency = 1
			return
		elseif what ~= "event" or type(data) ~= "table" then
			return
		end
		if kind == "blink" then
			local seconds = tonumber(data.seconds) or 0.6
			fade(0, seconds * 0.3)
			task.delay(seconds * 0.5, function()
				fade(1, seconds * 0.5)
			end)
		elseif kind == "called" then
			show(
				"EMERGENCY MEETING",
				string.format("%s called everyone together", string.upper(tostring(data.name))),
				Config.Stage.called - 0.2,
				0.42
			)
		elseif kind == "talk" then
			if data.by == player.Character and player.Character ~= nil and not S.out then
				open()
			end
		elseif kind == "accused" then
			show(
				"ACCUSED!",
				string.format(
					"%s says it was %s",
					string.upper(tostring(data.by)),
					string.upper(tostring(data.name))
				),
				3,
				0.42
			)
			if typeof(data.who) == "Instance" and data.who:IsA("Model") then
				markOn(data.who)
			end
		end
	end)
end

return Meeting
