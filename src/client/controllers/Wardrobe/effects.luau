--!strict
-- Wardrobe/effects  (client)  Skullduggery
--
-- THE ITEMS' EFFECTS ON THEIR CARDS (2026-12-18; the user: "the icons... don't have the effects that
-- they'll have on Roblox. And that's how people, I think, see them... It would be really cool if
-- they could"). The photograph (Wardrobe/picture) gets what the thing does in the game, drawn flat:
--   SHINE   a bright band sweeps over the item's own outline every few seconds (the VIKING HELMET,
--           JADE and MIDNIGHT shimmer in the game): a white outline (config/ItemIcons.Masks) under
--           a UIGradient, which only draws where the outline is (measured in Play)
--   SNOW, EMBERS, GLINTS, SPARKLES  Roblox's UI particles (ParticleEmitter2D, out 2026-12-09), with
--           the in-game emitters' own sparkle and fire: FROST and GLACIER snow, both OBSIDIANs'
--           embers rise, SOLAR and the CROWN glint, the HALO sparkles
--   GLOW    a soft light behind (SOLAR, the CANDLE's flame)
--   MOVING PIECES  lifted out of the photographs (config/ItemIcons.Pieces): the PROPELLER CAP's
--           blades spin (narrowing and widening about the hub, as a propeller turning side-on
--           looks), the CANDLE's flame flickers and leans, the CROWN's four gems circle it (behind
--           it on the far side), the HALO floats
-- COST: one Heartbeat for every card on screen, and only the cards you can see move: a card in a
-- shut window, scrolled out of sight or faded ("Still", Wardrobe/locker) stops, and its particles
-- with it. Nothing is ever a 3D view.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ItemIcons = require(ReplicatedStorage.Shared.config.ItemIcons)

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"

type Look = {
	shine: Color3?, -- the band's colour
	snow: boolean?,
	embers: boolean?,
	glints: Color3?, -- stars that wink on the item
	sparkles: Color3?, -- stars that wink and drift up (the HALO)
	glow: Color3?,
	bob: boolean?,
	spin: boolean?,
	flame: boolean?,
	orbit: boolean?,
}

local LOOKS: { [string]: Look } = {
	["Hats/Viking"] = { shine = Color3.fromHex("#DDF4FF") },
	["Revolver/Jade"] = { shine = Color3.fromHex("#B8FFD8") },
	["Knife/Midnight"] = { shine = Color3.fromHex("#9CC4FF") },
	["Knife/Frost"] = { snow = true },
	["Revolver/Glacier"] = { snow = true },
	["Knife/Obsidian"] = { embers = true },
	["Revolver/Obsidian"] = { embers = true },
	["Revolver/Solar"] = { glints = Color3.fromHex("#FFD36B"), glow = Color3.fromHex("#FFC24A") },
	["Hats/Crown"] = { glints = Color3.fromHex("#FFFFFF"), orbit = true },
	["Hats/Halo"] = { sparkles = Color3.fromHex("#FFE9A6"), bob = true },
	["Hats/PropCap"] = { spin = true },
	["Hats/Candle"] = { flame = true, glow = Color3.fromHex("#FFB43C") },
}

-- the CROWN's gems, as its own (red, green, blue, and a diamond)
local GEMS = {
	Color3.fromHex("#E0323F"),
	Color3.fromHex("#2EB35A"),
	Color3.fromHex("#3A6FE0"),
	Color3.fromHex("#F4F4F4"),
}

type Live = {
	shot: ImageLabel,
	look: Look,
	front: Frame,
	back: Frame,
	seed: number,
	on: boolean,
	band: UIGradient?,
	blades: ImageLabel?,
	flame: ImageLabel?,
	glow: ImageLabel?,
	gems: { { front: ImageLabel, back: ImageLabel } },
	emitters: { { e: ParticleEmitter2D, size: NumberSequence, speed: NumberRange } },
}

local live: { Live } = {}
local beat: RBXScriptConnection? = nil
local nextLook = 0

local function make(class: string, props: { [string]: any }, parent: Instance): any
	local o = Instance.new(class)
	for k, v in props do
		(o :: any)[k] = v
	end
	o.Parent = parent
	return o
end

-- a square the size of the photograph as drawn (a square image fitted into its box)
local function square(parent: GuiObject, name: string, z: number): Frame
	local f = make("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = z,
	}, parent)
	make("UIAspectRatioConstraint", { AspectRatio = 1 }, f)
	return f
end

-- a piece of the effects' sheet
local function sprite(
	sheet: string,
	name: string,
	parent: Instance,
	props: { [string]: any }
): ImageLabel
	local p = ItemIcons.Pieces[name]
	local l = make("ImageLabel", {
		Name = name,
		BackgroundTransparency = 1,
		Image = sheet,
		ImageRectOffset = p.at,
		ImageRectSize = p.size,
		ScaleType = Enum.ScaleType.Stretch,
	}, parent)
	for k, v in props do
		(l :: any)[k] = v
	end
	return l
end

local function seq(points: { { number } }): NumberSequence
	local k = {}
	for _, p in points do
		table.insert(k, NumberSequenceKeypoint.new(p[1], p[2]))
	end
	return NumberSequence.new(k)
end

-- a particle emitter over the item (spawning anywhere on it); sizes and speeds are for a 200 px
-- photograph and follow the card's size (Live.emitters)
local function emitter(l: Live, texture: string, props: { [string]: any })
	local e = make("ParticleEmitter2D", {
		TextureContent = Content.fromUri(texture),
		ZIndex = 4,
		Enabled = false,
	}, l.front)
	for k, v in props do
		(e :: any)[k] = v
	end
	table.insert(l.emitters, { e = e, size = e.Size, speed = e.Speed })
end

local function build(shot: ImageLabel, key: string, look: Look): Live
	local parent = shot.Parent :: GuiObject
	local l: Live = {
		shot = shot,
		look = look,
		front = square(shot, "Fx", shot.ZIndex + 1),
		-- (behind the photograph: its sibling, a step under it)
		back = square(parent, "FxBack", shot.ZIndex - 1),
		seed = math.random() * 100,
		on = false,
		gems = {},
		emitters = {},
	}
	l.back.Size = shot.Size
	local sheet = ItemIcons.fx()
	if sheet then
		if look.shine and ItemIcons.Masks[key] then
			local outline = make("ImageLabel", {
				Name = "Shine",
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Image = sheet,
				ImageRectOffset = ItemIcons.Masks[key],
				ImageRectSize = Vector2.new(ItemIcons.CELL, ItemIcons.CELL),
				ImageColor3 = look.shine,
				ZIndex = 3,
			}, l.front)
			l.band = make("UIGradient", {
				Rotation = 24,
				Transparency = seq({ { 0, 1 }, { 0.44, 1 }, { 0.5, 0.05 }, { 0.56, 1 }, { 1, 1 } }),
				Offset = Vector2.new(-1, 0),
			}, outline)
		end
		if look.glow then
			local at = if look.flame then ItemIcons.Pieces.Flame.place else { 0.5, 0.5, 1.15, 1.15 }
			local big = if look.flame then 0.62 else at[3]
			l.glow = sprite(sheet, "Glow", l.back, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(
					at[1],
					if look.flame then at[2] - at[4] * 0.45 else at[2]
				),
				Size = UDim2.fromScale(big, big),
				ImageColor3 = look.glow,
				ImageTransparency = 0.5,
				ZIndex = 1,
			})
		end
		if look.spin then
			local p = ItemIcons.Pieces.Blades.place
			l.blades = sprite(sheet, "Blades", l.front, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(p[1], p[2]),
				Size = UDim2.fromScale(p[3], p[4]),
				ZIndex = 3,
			})
		end
		if look.flame then
			local p = ItemIcons.Pieces.Flame.place
			l.flame = sprite(sheet, "Flame", l.front, {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.fromScale(p[1], p[2]),
				Size = UDim2.fromScale(p[3], p[4]),
				ZIndex = 3,
			})
		end
		if look.orbit then
			local p = ItemIcons.Pieces.Gem.place
			for _, colour in GEMS do
				local function gem(holder: Frame): ImageLabel
					return sprite(sheet, "Gem", holder, {
						AnchorPoint = Vector2.new(0.5, 0.5),
						Size = UDim2.fromScale(p[3], p[4]),
						ImageColor3 = colour,
						ZIndex = 3,
					})
				end
				table.insert(l.gems, { front = gem(l.front), back = gem(l.back) })
			end
		end
	end
	if look.snow then
		emitter(l, SPARKLE, {
			Rate = 5,
			Lifetime = NumberRange.new(1.6, 2.4),
			EmissionAngle = 180,
			SpreadAngle = 25,
			Speed = NumberRange.new(16, 30),
			RotSpeed = NumberRange.new(-60, 60),
			Size = seq({ { 0, 13 }, { 1, 7 } }),
			Color = ColorSequence.new(Color3.fromHex("#EAF6FF")),
			Brightness = 1.4,
			Transparency = seq({ { 0, 1 }, { 0.15, 0.1 }, { 0.75, 0.25 }, { 1, 1 } }),
		})
	end
	if look.embers then
		emitter(l, FIRE, {
			Rate = 6,
			Lifetime = NumberRange.new(0.9, 1.5),
			EmissionAngle = 0,
			SpreadAngle = 22,
			Speed = NumberRange.new(20, 42),
			Size = seq({ { 0, 16 }, { 1, 3 } }),
			Blend = 1,
			Brightness = 3,
			Color = ColorSequence.new(Color3.fromHex("#FFE2A0"), Color3.fromHex("#FF5A1E")),
			Transparency = seq({ { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } }),
		})
	end
	if look.glints or look.sparkles then
		emitter(l, SPARKLE, {
			Rate = if look.sparkles then 3.5 else 3,
			Lifetime = NumberRange.new(0.5, 0.8),
			EmissionAngle = 0,
			Speed = if look.sparkles then NumberRange.new(6, 14) else NumberRange.new(0, 0),
			RotSpeed = NumberRange.new(-90, 90),
			Size = seq({ { 0, 0 }, { 0.4, 34 }, { 1, 0 } }),
			Blend = 1,
			Brightness = 1.6,
			Color = ColorSequence.new((look.glints or look.sparkles) :: Color3),
		})
	end
	return l
end

-- can it be seen? (its window up, nothing over it hidden, not scrolled away, not faded)
local function seen(l: Live): boolean
	local shot = l.shot
	if shot:GetAttribute("Still") == true then
		return false
	end
	local size = shot.AbsoluteSize
	if size.X < 6 then
		return false
	end
	local pos = shot.AbsolutePosition
	local a = shot :: Instance?
	while a do
		if a:IsA("LayerCollector") then
			return (a :: any).Enabled
		elseif a:IsA("GuiObject") then
			if not a.Visible then
				return false
			end
			if a:IsA("ScrollingFrame") then
				local p, s = a.AbsolutePosition, a.AbsoluteSize
				if
					pos.X > p.X + s.X
					or pos.X + size.X < p.X
					or pos.Y > p.Y + s.Y
					or pos.Y + size.Y < p.Y
				then
					return false
				end
			end
		end
		a = a.Parent
	end
	return false
end

local function wobble(t: number, s: number): number
	return math.sin(t * 7.3 + s) * 0.5
		+ math.sin(t * 11.9 + s * 2.1) * 0.3
		+ math.sin(t * 3.1 + s * 0.7) * 0.2
end

local function step()
	local t = os.clock()
	-- every 0.3 s: who is seen (and the gone dropped)
	if t >= nextLook then
		nextLook = t + 0.3
		for k = #live, 1, -1 do
			local l = live[k]
			if l.shot.Parent == nil then
				l.back:Destroy()
				table.remove(live, k)
				continue
			end
			local on = seen(l)
			if on ~= l.on then
				l.on = on
				l.front.Visible = on
				l.back.Visible = on
				if not on and l.look.bob then
					l.shot.Position = UDim2.fromScale(0.5, 0.5)
				end
			end
			local px = l.front.AbsoluteSize.X / 200
			for _, em in l.emitters do
				em.e.Enabled = on
				if on then
					local pts = {}
					for _, kp in em.size.Keypoints do
						table.insert(pts, NumberSequenceKeypoint.new(kp.Time, kp.Value * px))
					end
					em.e.Size = NumberSequence.new(pts)
					em.e.Speed = NumberRange.new(em.speed.Min * px, em.speed.Max * px)
				end
			end
		end
		if #live == 0 and beat then
			beat:Disconnect()
			beat = nil
			return
		end
	end
	for _, l in live do
		if not l.on then
			continue
		end
		local look, s = l.look, l.seed
		if l.band then
			-- a sweep of 0.9 s every 3.2 s (each card at its own time)
			local c = (t + s) % 3.2
			l.band.Offset = Vector2.new(if c < 0.9 then -1 + 2 * (c / 0.9) else -1, 0)
		end
		if l.glow then
			l.glow.ImageTransparency = 0.5
				+ 0.08 * math.sin(t * 2.4 + s)
				+ (if look.flame then 0.06 * wobble(t, s) else 0)
		end
		if l.blades then
			local p = ItemIcons.Pieces.Blades.place
			local w = math.max(0.05, math.abs(math.cos(t * 2 * math.pi * 1.2 + s)))
			l.blades.Size = UDim2.fromScale(p[3] * w, p[4])
		end
		if l.flame then
			local p = ItemIcons.Pieces.Flame.place
			local n = wobble(t, s)
			l.flame.Size = UDim2.fromScale(p[3] * (1 - 0.06 * n), p[4] * (1 + 0.12 * n))
			l.flame.Rotation = 4 * wobble(t * 0.6, s + 5)
		end
		if #l.gems > 0 then
			local o = ItemIcons.Orbit
			for k, g in l.gems do
				local a = t * 2 * math.pi * 0.22 + (k - 1) * math.pi / 2 + s
				local x, y = o.cx + o.rx * math.cos(a), o.cy + o.ry * math.sin(a)
				local near = math.sin(a) > 0
				g.front.Visible = near
				g.back.Visible = not near
				local gem = if near then g.front else g.back
				gem.Position = UDim2.fromScale(x, y)
			end
		end
		if look.bob then
			l.shot.Position =
				UDim2.new(0.5, 0, 0.5, math.sin(t * 2.2 + s) * l.front.AbsoluteSize.Y * 0.025)
		end
	end
end

local Effects = {}

-- give the photograph `shot` (of "Kind/id" `key`) its effects, if it has any
function Effects.add(shot: ImageLabel, key: string)
	local look = LOOKS[key]
	if look == nil or shot.Parent == nil then
		return
	end
	table.insert(live, build(shot, key, look))
	nextLook = 0
	if beat == nil then
		beat = RunService.Heartbeat:Connect(step)
	end
end

return Effects
