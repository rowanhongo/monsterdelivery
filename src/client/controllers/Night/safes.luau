--!strict
-- Night/safes  (client)  Skullduggery
--
-- THE SAFES on this screen (services/Night/safes says each one's "State"):
--   locked  shut and padlocked, its sign red: LOCKED | ready  the padlock drops off, the sign goes
--   green: SAFE | open  the door swings wide, a green shield over it to run for (through the walls,
--   near enough) | taken  slammed shut, TAKEN, and nobody can tell who's in there | over  thrown open
-- INSIDE ONE you look out through the slot in the door: a slit of the dark room, and whoever walks
-- past it.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AudioBus = require(ReplicatedStorage.Shared.util.AudioBus)
local MapView = require(script.Parent.map)
local Paper = require(script.Parent.paper)
local S = require(script.Parent.state)

local Safes = {} :: any

local player = Players.LocalPlayer
local make = Paper.make
-- the sign: its words and colour by state
local SIGN = {
	locked = { "LOCKED", Color3.fromHex("#B3242F") },
	ready = { "SAFE", Color3.fromHex("#2FA65A") },
	open = { "SAFE", Color3.fromHex("#2FD06A") },
	taken = { "TAKEN", Color3.fromHex("#4A4F5C") },
	over = { "SAFE", Color3.fromHex("#4A4F5C") },
}
local WIDE = 118 -- degrees the door opens
local SEEN = 170 -- studs the green shield over an open one is seen from
local SLIT = 0.3 -- the gap you look out of, a share of the screen's height

type Shut = {
	model: Model,
	door: Model,
	lock: Model?,
	shut: CFrame,
	turn: number, -- where the door is, degrees
	fell: number?, -- when the padlock dropped
	lockAt: CFrame?,
	sign: BillboardGui,
	board: SurfaceGui,
	words: TextLabel,
	plate: BasePart?,
	state: string,
}

local function thump(at: Vector3, speed: number, volume: number)
	local a = make("Attachment", { WorldPosition = at }, workspace.Terrain)
	local s = make("Sound", {
		SoundId = Paper.THUD,
		PlaybackSpeed = speed,
		Volume = volume,
		RollOffMinDistance = 12,
		RollOffMaxDistance = 110,
	}, a)
	AudioBus.route(s, AudioBus.SFX)
	s:Play()
	Debris:AddItem(a, 2)
end

function Safes.start()
	local all: { [Instance]: Shut } = {}
	local signs = make("ScreenGui", {
		Name = "SafeSigns",
		ResetOnSpawn = false,
		DisplayOrder = 4,
	}, player:WaitForChild("PlayerGui"))

	local function add(m: Instance)
		if not m:IsA("Model") then
			return
		end
		local door = m:WaitForChild("Door", 5)
		if door == nil or not door:IsA("Model") or m.Parent == nil then
			return
		end
		local lock = m:FindFirstChild("Lock") :: Model?
		local sign = make("BillboardGui", {
			Name = "Open",
			Size = UDim2.fromOffset(72, 88),
			StudsOffsetWorldSpace = Vector3.new(0, 8, 0),
			AlwaysOnTop = true,
			LightInfluence = 0,
			MaxDistance = SEEN,
			Adornee = m:FindFirstChild("Grip"),
			Enabled = false,
		}, signs)
		local shield = MapView.shield(sign, 46)
		shield.mark.Position = UDim2.fromScale(0.5, 0.42)
		shield.set("open")
		local tag = make("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.fromOffset(70, 26),
			BackgroundTransparency = 1,
			FontFace = Paper.LABEL,
			TextSize = 24,
			TextColor3 = Paper.WHITE,
			Text = "SAFE",
		}, sign)
		make("UIStroke", { Color = Paper.INK, Thickness = 3 }, tag)
		-- the sign on the safe itself
		local plate = m:FindFirstChild("Sign") :: BasePart?
		local board = make("SurfaceGui", {
			Name = "SafeSign",
			Adornee = plate,
			Face = Enum.NormalId.Back,
			SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
			PixelsPerStud = 40,
			LightInfluence = 0,
			MaxDistance = 220,
		}, signs)
		local boardWords = make("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			FontFace = Paper.LABEL,
			TextSize = 46,
			TextColor3 = Paper.WHITE,
			Text = "",
		}, board)
		all[m] = {
			model = m,
			door = door,
			lock = lock,
			shut = door:GetPivot(),
			turn = 0,
			fell = nil,
			lockAt = lock and lock:GetPivot(),
			sign = sign,
			board = board,
			words = boardWords,
			plate = plate,
			state = "",
		}
	end
	-- (the tutorial's: controllers/Practice)
	Safes.add = add
	local function watch(f: Instance)
		if f.Name ~= "NightSafes" then
			return
		end
		for _, m in f:GetChildren() do
			task.spawn(add, m)
		end
		f.ChildAdded:Connect(add)
	end
	workspace.ChildAdded:Connect(watch)
	for _, f in workspace:GetChildren() do
		watch(f)
	end

	-- the view from inside
	local gui = make("ScreenGui", {
		Name = "InSafe",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		DisplayOrder = 5,
		Enabled = false,
	}, player:WaitForChild("PlayerGui"))
	local top = make("Frame", {
		Size = UDim2.fromScale(1, 0.5),
		BackgroundColor3 = Color3.fromHex("#0D1013"),
		BorderSizePixel = 0,
	}, gui)
	local bottom = make("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 0.5),
		BackgroundColor3 = Color3.fromHex("#0D1013"),
		BorderSizePixel = 0,
	}, gui)
	-- (the slot's steel edge along the gap)
	for _, spec in { { top, 1 }, { bottom, 0 } } :: { any } do
		make("Frame", {
			AnchorPoint = Vector2.new(0, spec[2]),
			Position = UDim2.fromScale(0, spec[2]),
			Size = UDim2.new(1, 0, 0, 10),
			BackgroundColor3 = Color3.fromHex("#5B6B80"),
			BorderSizePixel = 0,
		}, spec[1])
	end
	local words = Paper.words(bottom, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.9, 0.5),
		FontFace = Paper.LABEL,
		TextSize = 30,
		TextColor3 = Paper.PAPER,
		TextWrapped = true,
	})
	S.fit(words)

	local inside = false
	local since = 0
	local function leave()
		inside = false
		gui.Enabled = false
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Custom
		cam.FieldOfView = 70
	end

	RunService:BindToRenderStep("TourSafes", Enum.RenderPriority.Camera.Value + 3, function(dt)
		for m, l in all do
			if m.Parent == nil then
				l.sign:Destroy()
				l.board:Destroy()
				all[m] = nil
				continue
			end
			local state = tostring(m:GetAttribute("State") or "locked")
			if state ~= l.state then
				if state == "taken" then
					thump(l.shut.Position, 0.55, 1.6)
				elseif state == "open" or state == "over" then
					thump(l.shut.Position, 0.85, 1)
				end
				if state ~= "locked" and l.fell == nil then
					l.fell = os.clock()
				end
				l.state = state
				local s = SIGN[state] or SIGN.locked
				l.words.Text = s[1]
				if l.plate then
					l.plate.Color = s[2]
				end
			end
			local want = if state == "open" or state == "over" then WIDE else 0
			if math.abs(want - l.turn) > 0.2 then
				-- (it swings open; slammed shut, it's quick)
				l.turn += (want - l.turn) * math.min(1, dt * (if want == 0 then 16 else 7))
				l.door:PivotTo(l.shut * CFrame.Angles(0, -math.rad(l.turn), 0))
			end
			local fell, lock = l.fell, l.lock
			if fell and lock and l.lockAt then
				local t = os.clock() - fell
				if t > 1.2 then
					lock:Destroy()
					l.lock = nil
				else
					local y = math.max(-16 * t * t, -3)
					lock:PivotTo(
						l.lockAt
							* CFrame.new(0, y, math.min(t, 0.4) * 1.6)
							* CFrame.Angles(0, 0, t * 4)
					)
				end
			end
			l.sign.Enabled = state == "open"
				and not inside
				and ((S.role ~= nil and not S.out) or player:GetAttribute("Practising") ~= nil)
		end

		local base = player:GetAttribute("InSafe")
		if typeof(base) ~= "CFrame" or player:GetAttribute("Ghost") == true then
			if inside then
				leave()
			end
			return
		end
		if not inside then
			inside = true
			since = os.clock()
			gui.Enabled = true
			words.Text = if S.role == "Murderer"
				then "You're in a safe. No stabbing from in here!"
				else "Shhh! The murderer can't get you in here."
		end
		-- the door shuts over the view, then holds still but for a breath
		local t = os.clock() - since
		local gap = 1 + (SLIT - 1) * math.clamp(t / 0.3, 0, 1) ^ 2
		gap += 0.012 * math.sin(os.clock() * 2.2)
		top.Size = UDim2.fromScale(1, (1 - gap) / 2)
		bottom.Size = top.Size
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = 70
		-- (just past the door, looking out)
		cam.CFrame = base
			* CFrame.new(0, 7.2, 2.5)
			* CFrame.Angles(0, math.pi + math.rad(4) * math.sin(os.clock() * 0.7), 0)
	end)
end

return Safes
