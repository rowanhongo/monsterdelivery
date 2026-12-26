--!strict
-- Night/names  (client)  Skullduggery
--
-- WHO'S WHO (the user, 2026-12-24: "the names of people should show when the lights are on... so that
-- it's easy to figure out who you're talking to... But when it's lights off, they shouldn't appear
-- at all for anyone included, no matter"): a small name over each head.
--   * NONE from the lights' first stutter till they're back on, for anyone: a guest, the murderer, a
--     ghost. None in the shots with a camera of their own either (a body, the close-ups, the shot).
--   * Only near, and only in sight: never through a wall, so a name gives nobody away.
--   * NEVER JUMBLED ("they jumble with each other, especially when people are close"): drawn on the
--     screen itself, not in the world. The nearest keeps its place; one that would sit on it moves
--     up just over it, and one with no room near its head isn't drawn.
--   * Ghosts' names (pale) are for ghosts only, as the ghosts are. In the lobby: the others there.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.config.Night)
local UiFont = require(ReplicatedStorage.Shared.util.UiFont)
local Paper = require(script.Parent.paper)
local S = require(script.Parent.state)

local Names = {}

local player = Players.LocalPlayer
local make = Paper.make

local LIT = { roam = true, talk = true, vote = true }
local FAR, FAR_GHOST = 65, 95 -- studs from the camera
local BIG, SMALL = 17, 13 -- px, near and far (S.scale() 1)
local LEAST = 11 -- px: never smaller, on a phone
local OVER = 1.9 -- studs over the head's middle
local MOST = 16 -- letters
local GHOST = Color3.fromHex(Config.Ghost.colour)
local LOOK_EVERY = 0.15 -- seconds between looks for a wall in the way

type Tag = { label: TextLabel, seen: boolean, looked: number }
type Spot = { model: Model, head: BasePart, away: number, ghost: boolean }

local function nameOf(m: Model): string
	local p = Players:GetPlayerFromCharacter(m)
	local name = if p then p.DisplayName else m.Name
	local n = utf8.len(name)
	if n and n > MOST then
		return string.sub(name, 1, utf8.offset(name, MOST) - 1) .. "…"
	end
	return name
end

function Names.start()
	local gui = make("ScreenGui", {
		Name = "TourNames",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		-- (as the camera counts its pixels: inside a phone's notch, or every name hangs to the left
		-- of its skeleton; drawn past the notch all the same)
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		ClipToDeviceSafeArea = false,
		DisplayOrder = 1,
	}, player:WaitForChild("PlayerGui"))
	local tags: { [Model]: Tag } = {}
	local rays = RaycastParams.new()
	rays.FilterType = Enum.RaycastFilterType.Exclude
	rays.RespectCanCollide = true

	-- whether names show at all now, and whether that's the tour's or the lobby's
	local function up(): (boolean, boolean)
		local cam = workspace.CurrentCamera
		if S.role == nil or player:GetAttribute("InRound") ~= true then
			return player:GetAttribute("InRound") ~= true
				and cam.CameraType == Enum.CameraType.Custom,
				false
		end
		local stage = workspace:GetAttribute("NightStage")
		local on = workspace:GetAttribute("NightPhase") == "Night"
			and LIT[stage :: any] == true
			and workspace:GetAttribute("Blackout") ~= true
			and workspace:GetAttribute("Flicker") ~= true
			and not S.busy
			and not S.hushed()
		-- (the vote: till its close-ups)
		if on and stage == "vote" then
			local ends = tonumber(workspace:GetAttribute("NightStageEndsAt")) or 0
			on = ends - S.now() > Config.CloseUps
		end
		return on, true
	end

	local function find(tour: boolean): { Spot }
		local out: { Spot } = {}
		local from = workspace.CurrentCamera.CFrame.Position
		local me = player.Character
		local amGhost = player:GetAttribute("Ghost") == true
		local far = if amGhost then FAR_GHOST else FAR
		local function add(m: Instance?)
			if m == nil or not m:IsA("Model") or m == me then
				return
			end
			local ghost = m:GetAttribute("Ghost") == true
			local head = m:FindFirstChild("Head") :: BasePart?
			if head == nil or (ghost and not amGhost) or m:GetAttribute("InSafe") == true then
				return
			end
			local away = (head.Position - from).Magnitude
			if away <= far then
				table.insert(out, { model = m, head = head, away = away, ghost = ghost })
			end
		end
		for _, p in Players:GetPlayers() do
			if (p:GetAttribute("InRound") == true) == tour then
				add(p.Character)
			end
		end
		for _, name in if tour then { "NightBots", "NightGhosts" } else { "LobbyBots" } do
			local f = workspace:FindFirstChild(name)
			for _, m in (if f then f:GetChildren() else {}) :: { Instance } do
				add(m)
			end
		end
		table.sort(out, function(a, b)
			return a.away < b.away
		end)
		return out
	end

	RunService:BindToRenderStep("TourNames", Enum.RenderPriority.Camera.Value + 5, function()
		local on, tour = up()
		gui.Enabled = on
		if not on then
			return
		end
		local cam = workspace.CurrentCamera
		local list = find(tour)
		local bodies: { Instance } = {}
		local here: { [Model]: boolean } = {}
		for _, s in list do
			table.insert(bodies, s.model)
			here[s.model] = true
		end
		if player.Character then
			table.insert(bodies, player.Character)
		end
		rays.FilterDescendantsInstances = bodies
		for m, t in tags do
			if not here[m] then
				t.label:Destroy()
				tags[m] = nil
			end
		end
		local now = os.clock()
		local scale = math.max(S.scale(), 0.8)
		local far = if player:GetAttribute("Ghost") == true then FAR_GHOST else FAR
		local drawn: { Rect } = {}
		for _, s in list do
			local t = tags[s.model]
			if t == nil then
				local label = make("TextLabel", {
					Name = "Name",
					AnchorPoint = Vector2.new(0.5, 1),
					AutomaticSize = Enum.AutomaticSize.XY,
					BackgroundTransparency = 1,
					FontFace = UiFont.HEAVY,
					TextColor3 = if s.ghost then GHOST else Paper.WHITE,
					Text = nameOf(s.model),
				}, gui)
				make("UIStroke", { Color = Paper.INK, Thickness = 1.8 }, label)
				t = { label = label, seen = false, looked = 0 }
				tags[s.model] = t
			end
			-- (a wall in the way, looked for a few times a second)
			if now - t.looked > LOOK_EVERY then
				t.looked = now
				local from = cam.CFrame.Position
				t.seen = s.ghost or workspace:Raycast(from, s.head.Position - from, rays) == nil
			end
			local at, inView = cam:WorldToViewportPoint(s.head.Position + Vector3.new(0, OVER, 0))
			local label = t.label
			label.Visible = false
			if not t.seen or not inView then
				continue
			end
			local k = math.clamp((s.away - 12) / (far - 12), 0, 1)
			-- (whole sizes: a size that slides makes the letters shimmer)
			label.TextSize = math.max(LEAST, math.floor((BIG + (SMALL - BIG) * k) * scale + 0.5))
			local size = label.AbsoluteSize
			if size.X < 1 then
				label.Visible = true
				label.Position = UDim2.fromOffset(-500, -500)
				continue
			end
			local y = at.Y
			local room = false
			for _ = 1, 4 do
				local hit: Rect? = nil
				for _, r in drawn do
					if
						at.X - size.X / 2 < r.Max.X + 4
						and at.X + size.X / 2 > r.Min.X - 4
						and y - size.Y < r.Max.Y
						and y > r.Min.Y
					then
						hit = r
						break
					end
				end
				if hit == nil then
					room = true
					break
				end
				y = hit.Min.Y
			end
			if not room or at.Y - y > size.Y * 2.2 then
				continue
			end
			table.insert(drawn, Rect.new(at.X - size.X / 2, y - size.Y, at.X + size.X / 2, y))
			label.Position = UDim2.fromOffset(math.round(at.X), math.round(y))
			label.Visible = true
		end
	end)
end

return Names
