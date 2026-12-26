--!strict
-- ui/Focus  (client)  Skullduggery
--
-- A CONTROLLER'S WAY ROUND EVERY WINDOW (the user, 2026-12-25: "for our console as well there are no
-- issues for them playing the game"). Roblox lights up a button to press with A only once you ask it
-- to; here whatever has just come up has one lit by itself, the stick or D-pad stays inside it, and B
-- shuts it. A mouse or a thumb never notices.
--   Focus.add(roots, { first, back, when })  once, as the thing is built. It counts while it's on
--       screen (and `when()`, if given); the last to come up is the one you're in. `first` is lit
--       first (else one with the attribute First, else the button nearest its middle), `back` is
--       what B does.
--   Focus.up()  is a controller in something now? (its D-pad is busy: controllers/Input)
-- Everything with Paper.close's X is added by it.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Device = require(ReplicatedStorage.Shared.util.Device)

local Focus = {}

export type Spec = {
	first: (GuiObject | () -> GuiObject?)?,
	back: (() -> ())?,
	when: (() -> boolean)?,
}
type Layer = { roots: { Instance }, spec: Spec, since: number?, order: number }

local layers: { Layer } = {}
local made = 0
local current: Layer? = nil
local lit: GuiObject? = nil -- (the one lit by this)
local lastAt: Vector2? = nil -- (where, for the one nearest it when a page is redrawn)

local function shown(o: Instance): boolean
	local a: Instance? = o
	while a do
		if a:IsA("GuiObject") and not a.Visible then
			return false
		elseif a:IsA("LayerCollector") then
			return a.Enabled and a.Parent ~= nil
		end
		a = a.Parent
	end
	return false
end

local function inside(o: Instance, layer: Layer): boolean
	for _, r in layer.roots do
		if o == r or o:IsDescendantOf(r) then
			return true
		end
	end
	return false
end

-- (not a sheet behind a window: pressing that shuts it)
local function pressable(o: Instance): boolean
	if not (o:IsA("GuiButton") and o.Active and o.Selectable and shown(o)) then
		return false
	end
	local size, all = o.AbsoluteSize, workspace.CurrentCamera.ViewportSize
	return size.X > 4 and size.Y > 4 and not (size.X > all.X * 0.6 and size.Y > all.Y * 0.6)
end

local function middle(o: GuiObject): Vector2
	return o.AbsolutePosition + o.AbsoluteSize / 2
end

local function choose(layer: Layer, near: Vector2?): GuiObject?
	local given: any = layer.spec.first
	local first: GuiObject? = if type(given) == "function" then given() else given
	if near == nil and first and pressable(first) then
		return first
	end
	local best, bestD = nil, math.huge
	local page: GuiObject? = nil -- (nothing to press, only to read: the stick scrolls it)
	for _, r in layer.roots do
		local from = near or (if r:IsA("GuiObject") then middle(r) else Vector2.zero)
		local list = r:GetDescendants()
		table.insert(list, r)
		for _, o in list do
			if o:IsA("GuiObject") and pressable(o) then
				if near == nil and o:GetAttribute("First") then
					return o
				end
				local d = (middle(o) - from).Magnitude
				if d < bestD then
					best, bestD = o, d
				end
			elseif best == nil and o:IsA("ScrollingFrame") and o.Selectable and shown(o) then
				page = o
			end
		end
	end
	return best or page
end

local function top(): Layer?
	local best: Layer? = nil
	for k = #layers, 1, -1 do
		local l = layers[k]
		if l.roots[1].Parent == nil then
			table.remove(layers, k)
			continue
		end
		local on = shown(l.roots[1]) and (l.spec.when == nil or l.spec.when())
		l.since = if on then l.since or os.clock() else nil
		if on then
			local a, b = l.since :: number, if best then best.since :: number else -1
			if best == nil or a > b or (a == b and l.order > best.order) then
				best = l
			end
		end
	end
	return best
end

-- A page that scrolls is lit up whole by Roblox, and A does nothing on it: with buttons in it, only
-- they are (and it scrolls to whichever's lit). The X never is: B does that.
local function skipPages(root: Instance)
	local function within(o: Instance)
		if not o:IsA("GuiButton") then
			return
		elseif o.Name == "Close" then
			o.Selectable = false
		end
		local a = o:FindFirstAncestorWhichIsA("ScrollingFrame")
		while a and a:IsDescendantOf(root) do
			a.Selectable = false
			a = a:FindFirstAncestorWhichIsA("ScrollingFrame")
		end
	end
	for _, o in root:GetDescendants() do
		within(o)
	end
	root.DescendantAdded:Connect(within)
end

function Focus.add(roots: { Instance }, spec: Spec)
	made += 1
	for _, r in roots do
		skipPages(r)
	end
	table.insert(layers, { roots = roots, spec = spec, since = nil, order = made })
	if #roots == 1 and roots[1]:IsA("GuiObject") then
		local r = roots[1] :: GuiObject
		r.SelectionGroup = true
		for _, way in { "Up", "Down", "Left", "Right" } do
			(r :: any)["SelectionBehavior" .. way] = Enum.SelectionBehavior.Stop
		end
	end
end

function Focus.up(): boolean
	return current ~= nil
end

local nextAt = 0
RunService.Heartbeat:Connect(function()
	if os.clock() < nextAt then
		return
	end
	nextAt = os.clock() + 0.08
	local pad = Device.mode() == "Pad"
	local l = if pad then top() else nil
	if l ~= current then
		current = l
		lastAt = nil
	end
	local now = GuiService.SelectedObject
	if l == nil then
		-- (whatever it is, on a controller: when the one lit goes, Roblox lights another by itself --
		-- the small map -- and from then on that has the D-pad, not the game)
		if now ~= nil and (pad or now == lit) then
			GuiService.SelectedObject = nil
		end
		lit = nil
		return
	end
	-- (the page was redrawn under it, and Roblox jumped to whatever was left)
	if lit and now ~= lit and not shown(lit) then
		now = nil
	end
	if now and shown(now) and inside(now, l) then
		lit = now
		lastAt = middle(now)
		return
	end
	lit = choose(l, lastAt)
	GuiService.SelectedObject = lit
end)

UserInputService.InputBegan:Connect(function(io: InputObject)
	local l = current
	if io.KeyCode == Enum.KeyCode.ButtonB and l and l.spec.back then
		l.spec.back()
	end
end)

return Focus
