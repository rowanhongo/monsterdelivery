--!strict
-- Night/state  (client)  Skullduggery
--
-- What this player's screen knows about the tour: its own role (nobody else's) and bone colour.
-- Every part of controllers/Night reads it and hears `changed(what, ...)`.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Device = require(ReplicatedStorage.Shared.util.Device)
local UiFont = require(ReplicatedStorage.Shared.util.UiFont)

local S = {}

S.role = nil :: string? -- "Murderer", "Innocent"; nil outside a tour
S.colour = "" -- your bone colour's name
S.out = false -- killed or shot this tour (a ghost now)
S.spectator = false -- joined mid-tour: a ghost from the start, watching (services/Night.spectate)
-- ONE THING AT A TIME WHEN YOU DIE (the user, 2026-12-24: "the murderer's at work, you've been
-- murdered, predict, all at the same time"): till this moment only the MURDERED! card shows
S.HUSH = 4.2 -- seconds of it
S.hushTill = 0
S.busy = false -- doing a task (Night/tasks): no prompts meanwhile
S.closeUps = false -- a ghost watching the vote's close-ups (Night/hands): its own buttons go
S.below = 0 -- px from the top: where the space under the tour bar and the Curator's line starts
S.badge = nil :: GuiObject? -- your role's badge, top left (Night/hud): the role card flies into it
-- a picture of one of the museum's rooms, taken as the intro flies through it (Night/intro): the
-- photo clipped to the role card's case folder (Night/reveal)
S.casePhoto = nil :: Content?

local changedEvent = Instance.new("BindableEvent")
S.changed = changedEvent.Event

function S.fire(what: string, ...: any)
	changedEvent:Fire(what, ...)
end

function S.hushed(): boolean
	return os.clock() < S.hushTill
end

-- (`wait`: seconds till you actually die, for a shot still to be fired)
function S.hush(wait: number)
	S.hushTill = os.clock() + wait + S.HUSH
	task.delay(wait + S.HUSH + 0.05, function()
		if S.out and not S.hushed() then
			changedEvent:Fire("hushOver")
		end
	end)
end

function S.reset()
	S.spectator = false
	S.role = nil
	S.colour = ""
	S.out = false
	S.hushTill = 0
	S.busy = false
	-- (a local flag the lobby's own screens wait on, so they don't come up under the tour's
	-- banner, credits and role tag: controllers/SideMenu)
	game:GetService("Players").LocalPlayer:SetAttribute("TourShown", nil)
	changedEvent:Fire("reset")
end

-- the palette (docs/skeleton/draft-v2.md decisions block)
S.INK = Color3.fromHex("#1E1A33")
S.BONE = Color3.fromHex("#F4EBD9")
S.GOLD = Color3.fromHex("#FFC94A")
S.RED = Color3.fromHex("#D94A5A")
-- THE PLATES behind the tour's words (2026-12-06 night, the user: "the big blocks of like blue";
-- their Society of Suspects screenshots have near-black plates with a thin warm edge): a warm
-- black, not INK's blue
S.PLATE = Color3.fromHex("#15110E")
S.EDGE = Color3.fromHex("#4A3B2A")

function S.now(): number
	return workspace:GetServerTimeNow()
end

-- THE TOUR'S UI SIZE on this screen (2026-12-06, the third pass's UI checklist in
-- docs/skeleton/murder-tour.md): drawn for a screen 864 px tall; bigger on a big screen (1080 px:
-- 1.25, so 18 px words are about 22, near Xbox's 18 px minimum body height on a PC), and never under
-- 0.85 on a small window.
-- A PHONE is 0.7 (0.85 till 2026-12-24; the user, with a phone's screenshot: "the size of the UI on
-- mobile, it's very big... it's blocking, and the minimap doesn't fit as well"), and lays out its own
-- way: the tour bar beside Roblox's buttons, the map in the very corner (Night/hud, Night/map).
-- By its height alone: what was last pressed flips on a tablet or in Studio, and the layout with it.
-- Their smallest words are drawn bigger there, so they still come out at 11 to 12 px.
function S.phone(): boolean
	local cam = workspace.CurrentCamera
	return cam ~= nil and cam.ViewportSize.Y < 500 and cam.ViewportSize.Y > 1 -- (1: not measured yet)
end
function S.scale(): number
	local cam = workspace.CurrentCamera
	local tall = if cam then cam.ViewportSize.Y else 864
	if S.phone() then
		return math.clamp(tall / 520, 0.7, 0.85)
	end
	return math.clamp(tall / 864, 0.85, 1.3)
end
-- the corner map's width, px at S.scale() 1 (the tour bar keeps clear of it on a phone)
function S.mapWide(): number
	return if S.phone() then 210 elseif Device.prefersTouch() then 194 else 236
end

-- `o` (and all it holds) drawn at S.scale(), kept up to date as the screen changes size
local scaled: { [UIScale]: boolean } = {}
function S.fit(o: GuiObject): UIScale
	local u = Instance.new("UIScale")
	u.Scale = S.scale()
	u.Parent = o
	scaled[u] = true
	return u
end

local function rescale()
	for u in scaled :: any do
		if (u :: UIScale).Parent then
			(u :: UIScale).Scale = S.scale()
		end
	end
	changedEvent:Fire("layout")
end
local watching: RBXScriptConnection? = nil
local function watchCamera()
	if watching then
		watching:Disconnect()
	end
	local cam = workspace.CurrentCamera
	if cam then
		watching = cam:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end
	rescale()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
task.defer(watchCamera)

-- a rounded dark panel
function S.panel(parent: Instance, name: string): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundColor3 = S.INK
	f.BackgroundTransparency = 0.15
	f.BorderSizePixel = 0
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 10)
	c.Parent = f
	f.Parent = parent
	return f
end

function S.label(parent: Instance, name: string, text: string, size: number, font: Font?): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.FontFace = font or UiFont.BOLD
	l.Text = text
	l.TextSize = size
	l.TextColor3 = S.BONE
	l.TextStrokeColor3 = S.INK
	l.TextStrokeTransparency = 0.4
	l.RichText = true
	l.Parent = parent
	return l
end

return S
