--!strict
-- Wardrobe  (client controller)  Skullduggery
--
-- OWNS: THE INVENTORY on this screen (the dressing room until 2026-12-07: the user, "name it
--   something that Roblox players will understand... I shouldn't be able to buy anything from
--   there... the dressing room is just to equip... the ones I have").
--   * THE PAD (Wardrobe/pad): a blue half pad, glowing, before the alcove's tall mirror, INVENTORY
--     floating big on a velvet board over it.
--   * STEP ON IT (or press the side menu's INVENTORY, which brings you here: services/Lobby): you
--     are put in its middle facing the courtyard, the camera comes in close in front of you, you on
--     the left, and the INVENTORY window (Wardrobe/locker: MM2's inventory on the result slip's paper
--     since the fifteenth pass) opens on the right: the kinds as tabs down the left, WHAT YOU OWN
--     as photographs in an even grid (EQUIPPED on what you wear), EQUIPPED down the right (the
--     user, 2026-12-19: "instead of wearing, you can have it say equipped. I think people maybe are
--     used to that"). A card pressed opens it with EQUIP, or TAKE OFF (a hat) / EQUIPPED (a skin).
--   * WHAT OTHERS SEE: you, standing on the pad, and what you put on, live (a hat appears on your
--     skull for everyone the moment you wear it). The folder and the camera are yours alone, as in
--     every Roblox game's changing spot; anyone can stand on the pad at once.
--   (EVERYONE'S PETS were here till 2026-12-18: the pets went, config/Cosmetics.)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local Cosmetics = require(ReplicatedStorage.Shared.config.Cosmetics)
local Layout = require(ReplicatedStorage.Shared.config.LobbyLayout)
local Net = require(ReplicatedStorage.Shared.net)
local UiSound = require(ReplicatedStorage.Shared.util.UiSound)
local G = require(script.Parent.Night.gallery)
local Paper = require(script.Parent.Night.paper)
local Pad = require(script.pad)
local Locker = require(script.locker)
local Icons = require(script.Parent.SideMenu.icons)
local Windows = require(script.Parent.Parent.ui.Windows)
local Track = require(script.Parent.Parent.ui.Track)
local Shop = require(script.Parent.Shop)

local Wardrobe = {}

local player = Players.LocalPlayer
local make = G.make

local NOTE = "Yours first, then what the Shop has right now."
local PAD = Layout.DressingPad

local opened: ((boolean) -> ())? = nil

local world = Pad.world

local function owned(kind: string, id: string): boolean
	local item = Cosmetics.find(kind, id)
	if item == nil then
		return false
	end
	if Cosmetics.free(item) then
		return true
	end
	local list = player:GetAttribute("Owned")
	if type(list) ~= "string" then
		return false
	end
	for key in string.gmatch(list, "[^,]+") do
		if key == Cosmetics.key(kind, id) then
			return true
		end
	end
	return false
end

local function worn(kind: string, id: string): boolean
	for _, k in Cosmetics.Kinds do
		if k.kind == kind then
			local now = player:GetAttribute(k.slot)
			local item = Cosmetics.find(kind, id)
			-- (an empty weapon slot is its free skin)
			if (now == nil or now == "") and (kind == "Knife" or kind == "Revolver") then
				return Cosmetics.free(item)
			end
			return now == id
		end
	end
	return false
end

---------------------------------------------------------------------------- the pad

local function buildPad(): (Vector3, Vector3)
	local folder, centre =
		Pad.build("InventoryPad", PAD.at, PAD.radius, PAD.open, Pad.look(PAD.look))
	Pad.sign(folder, centre, PAD.sign)
	local m = PAD.mirror
	return centre, world(m[1], m[2], m[3])
end

---------------------------------------------------------------------------- the folder

-- WHAT YOU COULD HAVE, UNDER WHAT YOU HAVE (2026-12-17; the user: "a place where people can see
-- all of them at once so that they can tell which ones they want to buy... how do people know what
-- they're missing out on?", then, of the first try, which listed every item with where it came
-- from: "Only show the ones that are in the shop, and like make it clear that these are not ones
-- that can be equipped. Maybe they're grayed out with like in shop... The price."). Roblox doesn't
-- allow links to a website from inside a game, so it's here: under YOURS, CURRENTLY IN SHOP lists
-- what the Shop has of this kind right now (today's stock and this hour's, as services/Shop
-- published them) that you don't own, greyed with its price (then: "Don't write in stock, just gray
-- it out... and say just in shop"); opened, GO TO THE SHOP.
local function inShop(kind: string): { [string]: boolean }
	local out = {}
	for _, name in { "ShopStock" } do
		local s = player:GetAttribute(name)
		if type(s) == "string" then
			for key in string.gmatch(s, "[^,]+") do
				local k, id = string.match(key, "^([^/]+)/(.+)$")
				if k == kind and id then
					out[id] = true
				end
			end
		end
	end
	return out
end

-- (a card you can't wear yet: grey, not its rarity's colour)
local LOCKED_GREY = Color3.fromHex("#6E6E6E")

local function rank(item: any): number
	return Cosmetics.Rarities[item.rarity or "Common"].rank
end

-- the inventory's window (Wardrobe/locker, laid out like MM2's: the kinds down the left, what you
-- own in the middle, what you wear down the right) and its redraw (on a kind)
local function buildPanel(): (ScreenGui, (string?) -> ())
	local gui = make("ScreenGui", {
		Name = "Wardrobe",
		-- (children over their parents: the item view's card over its dim, Wardrobe/locker)
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 35,
		Enabled = false,
	}, player:WaitForChild("PlayerGui"))
	local kind = Cosmetics.Kinds[1].kind
	local tabs: { Locker.Tab } = {}
	local kindOf: { [string]: string } = {}
	for _, spec in Cosmetics.Kinds do
		table.insert(tabs, {
			name = spec.label,
			colour = Locker.TAB_COLOUR[spec.label] or G.NIGHT_3,
			draw = Icons.tab(spec.label),
		})
		kindOf[spec.label] = spec.kind
	end
	local openId: string? = nil -- the item open in the item view (of `kind`)
	local redraw: () -> ()
	local l = Locker.build(gui, {
		title = "Inventory",
		tabs = tabs,
		column = true,
		purse = false,
		wearing = true,
		w = 720,
		h = 610,
		right = true,
		pick = function(label)
			if kind ~= kindOf[label] then
				kind = kindOf[label]
				openId = nil
				UiSound.play(UiSound.CLICK, 0.8)
				redraw()
			end
		end,
		close = function()
			if opened then
				opened(false)
			end
		end,
	})
	local function shut()
		openId = nil
		Locker.shut(l)
	end
	l.view.Activated:Connect(shut)
	l.foot.Text = NOTE

	local function act(item: any)
		if worn(kind, item.id) then
			if kind == "Hats" then
				Net.fire("Wardrobe", "off", kind, item.id)
			end
		else
			Net.fire("Wardrobe", "equip", kind, item.id)
		end
		UiSound.play(UiSound.CLICK, 1)
	end

	-- an item you own, open in the item view: EQUIP, or TAKE OFF (a hat) / EQUIPPED (a weapon's skin)
	local function view(item: any)
		local on = worn(kind, item.id)
		local colour, label = Locker.rarity(item)
		Track.once("inv:" .. kind .. ":" .. item.id, "inv_item", kind, label)
		local canOff = kind == "Hats"
		local strip = Locker.open(l, {
			kind = kind,
			item = item,
			kicker = label,
			colour = colour,
			name = item.name,
			line = if on then "Equipped." else "Yours to equip.",
		}, shut)
		-- ONE COLOUR A MEANING (the user, 2026-12-08: "put on your pet and take off. Why are they the
		-- same color?... have the color theory be more straightforward"): GREEN puts something on,
		-- RED takes it off, DARK is only a word (a weapon's skin you're wearing: nothing to press)
		-- (its word big enough to read on a phone: the user, 2026-12-27, "people don't understand how
		-- to get their guns and stuff equipped")
		local b = G.button(strip, { Size = UDim2.fromScale(1, 1), TextSize = 40 })
		if on and canOff then
			b.set("TAKE OFF", "blood")
		elseif on then
			b.set("EQUIPPED", "dark")
			b.button.AutoButtonColor = false
		else
			b.set("EQUIP", "green")
		end
		b.button.Activated:Connect(function()
			act(item)
		end)
	end

	-- one in the Shop you don't have, open: its price, and the way there
	local function viewMissing(item: any)
		local colour, label = Locker.rarity(item)
		local strip = Locker.open(l, {
			kind = kind,
			item = item,
			kicker = label,
			colour = colour,
			name = item.name,
			line = "In the Shop now for "
				.. Locker.commas(item.price)
				.. " doubloons. Buy it to wear it.",
		}, shut)
		local b = G.button(strip, { Size = UDim2.fromScale(1, 1), TextSize = 32 })
		b.set("GO TO THE SHOP", "green")
		b.button.Activated:Connect(function()
			UiSound.play(UiSound.CLICK, 1)
			shut()
			if opened then
				opened(false)
			end
			Shop.open("TODAY")
		end)
	end

	redraw = function()
		for _, spec in Cosmetics.Kinds do
			if spec.kind == kind then
				l.mark(spec.label)
			end
		end
		Locker.clear(l)
		Locker.shut(l)
		-- WEARING: what you have on, a card a kind (press one to open it)
		for k, spec in Cosmetics.Kinds do
			local on: any = nil
			for _, item in (Cosmetics :: any)[spec.kind] :: { any } do
				if owned(spec.kind, item.id) and worn(spec.kind, item.id) then
					on = item
				end
			end
			local w = Locker.worn(l, k, spec.label, spec.kind, on)
			if w and on then
				local id = on.id
				w.Activated:Connect(function()
					kind, openId = spec.kind, id
					UiSound.play(UiSound.CLICK, 0.7)
					redraw()
				end)
			end
		end
		-- what you own, then what the Shop has of it now (rarest last)
		local list, missing = {}, {}
		local stocked = inShop(kind)
		for _, item in (Cosmetics :: any)[kind] :: { any } do
			if owned(kind, item.id) then
				table.insert(list, item)
			elseif stocked[item.id] then
				table.insert(missing, item)
			end
		end
		table.sort(missing, function(a, b)
			if rank(a) ~= rank(b) then
				return rank(a) < rank(b)
			end
			return a.price < b.price
		end)
		-- (YOURS, no count: the user, 2026-12-17, "Don't write that 1 out of 7")
		local y = Locker.heading(l, 0, "YOURS", true)
		if #list == 0 then
			y = Locker.empty(l, y, "None yet.")
		end
		-- (MM2's inventory: an even grid)
		y = Locker.rows(l, y, #list, Locker.CARD, function(k, r)
			local item = list[k]
			local on = worn(kind, item.id)
			local card = Locker.card(l, r, {
				kind = kind,
				item = item,
				name = item.name,
				colour = (Locker.rarity(item)),
				-- (big and green: the user, 2026-12-19, of ON, "so small, people can barely see")
				tag = if on then "EQUIPPED" else nil,
				tagBig = true,
			})
			card.Activated:Connect(function()
				openId = item.id
				UiSound.play(UiSound.CLICK, 0.7)
				redraw()
			end)
			if openId == item.id then
				view(item)
			end
		end)
		if #missing > 0 then
			-- (each greyed, no price: pressed, it opens with it, as in the user's 2026-12-17 "it can
			-- say like click to get the price". Its NAME on its band and IN SHOP a red chip of its
			-- own since 2026-12-19, the user: IN SHOP sat on the band where YOURS have their names,
			-- "so the in shop message is unique and different")
			y = Locker.heading(l, y + 14, "IN THE SHOP NOW", true)
			y = Locker.rows(l, y, #missing, Locker.CARD, function(k, r)
				local item = missing[k]
				local card = Locker.card(l, r, {
					kind = kind,
					item = item,
					name = item.name,
					colour = LOCKED_GREY,
					locked = true,
					tag = "IN SHOP",
					tagInk = Paper.BLOOD,
					tagBig = true,
				})
				card.Activated:Connect(function()
					openId = item.id
					UiSound.play(UiSound.CLICK, 0.7)
					redraw()
				end)
				if openId == item.id then
					viewMissing(item)
				end
			end)
		end
		Locker.finish(l, y)
	end

	for _, attr in { "Owned", "Hat", "Knife", "Revolver" } do
		player:GetAttributeChangedSignal(attr):Connect(function()
			if gui.Enabled then
				redraw()
			end
		end)
	end
	-- (your Shop's stock turns on the hour: IN THE SHOP NOW follows it)
	for _, attr in { "ShopStock" } do
		player:GetAttributeChangedSignal(attr):Connect(function()
			if gui.Enabled then
				redraw()
			end
		end)
	end
	return gui, function(k: string?)
		if k then
			kind = k
		end
		openId = nil
		redraw()
	end
end

---------------------------------------------------------------------------- start

function Wardrobe.init() end

-- the side menu's INVENTORY: to the pad (services/Lobby moves you; the pad opens the folder)
local reopen: (() -> boolean)? = nil -- (Wardrobe.start's: opens it if you're on the pad already)
function Wardrobe.open()
	if reopen and reopen() then
		return
	end
	Net.fire("LobbyGo", "Inventory")
end

-- THE LESSON'S (Arrival/dressing): it opens on `kind` while that's set, and is put away
local firstKind: string? = nil
function Wardrobe.openOn(kind: string?)
	firstKind = kind
end
function Wardrobe.close()
	if opened then
		opened(false)
	end
end

function Wardrobe.start()
	local centre, mirror = buildPad()
	local gui, redraw = buildPanel()
	local onPad = false
	local fromMenu = false
	local function show(on: boolean)
		gui.Enabled = on
		if on then
			-- (one window at a time: the rewards' or records' goes)
			Track.forget("inv:")
			Windows.opened("Inventory", function()
				show(false)
			end)
			redraw(firstKind)
			UiSound.play(UiSound.CLICK, 0.8)
		end
		if not on then
			fromMenu = false
			Windows.closed("Inventory")
		end
	end
	opened = function(on: boolean)
		fromMenu = on and not onPad
		show(on)
		-- (the X: off the pad, as the shop's does, so the side menu's button can bring you back)
		if not on and onPad then
			Pad.stepOff(centre, PAD.radius, PAD.open, player.Character)
		end
	end
	reopen = function(): boolean
		if onPad and not gui.Enabled then
			show(true)
			return true
		end
		return onPad
	end

	-- THE CAMERA in front of you while you stand on the pad
	local looking = false
	local function lookFromMirror(on: boolean)
		if on == looking then
			return
		end
		looking = on
		local cam = workspace.CurrentCamera
		if on then
			RunService:BindToRenderStep(
				"WardrobeMirror",
				Enum.RenderPriority.Camera.Value + 5,
				function()
					local char = player.Character
					local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
					if root == nil then
						return
					end
					cam.CameraType = Enum.CameraType.Scriptable
					-- you, from the front, out in the courtyard (you turn your back to the mirror as you
					-- step on: the mirror is only ~4 studs off, too near to look back from without
					-- sitting in the wall, and from behind you your body hides it). Shifted so you
					-- stand left of the panel.
					local toYou =
						Vector3.new(root.Position.X - mirror.X, 0, root.Position.Z - mirror.Z)
					local d = if toYou.Magnitude > 0.1 then toYou.Unit else Vector3.new(1, 0, 0)
					local screenRight = (-d):Cross(Vector3.yAxis).Unit
					-- (close in: the user, 2026-12-07, "it should zoom in and face the camera")
					local look = root.Position + Vector3.new(0, 0.6, 0) + screenRight * 1.45
					local from = root.Position
						+ d * 5.8
						+ Vector3.new(0, 1.5, 0)
						+ screenRight * 1.45
					cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(from, look), 0.25)
				end
			)
		else
			RunService:UnbindFromRenderStep("WardrobeMirror")
			cam.CameraType = Enum.CameraType.Custom
			-- TAKEN TO THE SHOP (2026-12-17; the user: from the inventory, GO TO THE SHOP, and "stuff
			-- still blocking it because of the camera side"): handed back facing you, the camera stayed
			-- in front of you, between you and the stall, in its awning and jars. Moved off the pad (not
			-- stepped off it), the camera goes back behind you.
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and (root.Position - centre).Magnitude > PAD.radius * 2 then
				local at = root.Position + Vector3.new(0, 1.5, 0)
				cam.CFrame =
					CFrame.lookAt(at - root.CFrame.LookVector * 10 + Vector3.new(0, 2.5, 0), at)
			end
		end
	end

	-- everyone: the players, and the bots dressed like them (services/Night/bots, "BotGuest")
	local function owners(): { Instance }
		local list: { Instance } = Players:GetPlayers()
		for _, m in CollectionService:GetTagged("BotGuest") do
			if m:IsDescendantOf(workspace) then
				table.insert(list, m)
			end
		end
		return list
	end
	local function bodyOf(o: Instance): Model?
		return if o:IsA("Player") then o.Character else o :: Model
	end

	-- others hidden from this screen while you're on the pad (and their outlines turned off; the
	-- outline's own setting is put back after)
	local hiddenHere: { [Instance]: boolean } = {}
	local outlines: { [Highlight]: boolean } = {}
	local function vanish(m: Instance, gone: boolean)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") or d:IsA("Decal") then
				(d :: any).LocalTransparencyModifier = if gone then 1 else 0
			elseif d:IsA("Highlight") then
				-- (every frame: controllers/OutlineLod switches its far outline back on as the
				-- camera moves, and a Highlight draws whatever the parts' transparency)
				if gone then
					if outlines[d] == nil then
						outlines[d] = d.Enabled
					end
					d.Enabled = false
				elseif not gone and outlines[d] ~= nil then
					d.Enabled = outlines[d] :: boolean
					outlines[d] = nil
				end
			end
		end
	end
	RunService.RenderStepped:Connect(function(dt)
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		-- the pad
		local inLobby = player:GetAttribute("InRound") ~= true
		local near = false
		if root and inLobby then
			near = if onPad
				then Pad.still(centre, PAD.radius, PAD.open, root.Position)
				else Pad.on(centre, PAD.radius, PAD.open, root.Position)
		end
		if near ~= onPad then
			onPad = near
			if near then
				-- TO THE PAD'S MIDDLE, facing out (the user, 2026-12-07: "position me at the center of
				-- the square when I'm in the inventory one"): your own body is yours to move
				if root and char then
					local spot = Pad.spot(centre, PAD.radius, PAD.open)
					local at = Vector3.new(spot.X, root.Position.Y, spot.Z)
					local out = Vector3.new(at.X - mirror.X, 0, at.Z - mirror.Z)
					root.AssemblyLinearVelocity = Vector3.zero
					char:PivotTo(
						CFrame.lookAt(
							at,
							at + (if out.Magnitude > 0.1 then out.Unit else Vector3.xAxis)
						) * root.CFrame:ToObjectSpace(char:GetPivot())
					)
					local hum = char:FindFirstChildOfClass("Humanoid")
					if hum then
						hum:Move(Vector3.zero)
					end
				end
				show(true)
			elseif not fromMenu then
				show(false)
			end
		end
		lookFromMirror(onPad and gui.Enabled)
		-- YOU TURN ROUND TO FACE THE CAMERA, so you see what you put on (the user, 2026-12-07: "have it
		-- like turn my character around so like they stand facing me"): whenever you stand still on
		-- the pad, your body swings round to face out (back to the mirror, toward the dressing
		-- camera). Turned once on stepping on, a player still walking was swung back by Roblox's
		-- own turning; so every frame you're not moving, and smoothly, so it reads as a turn.
		if onPad and gui.Enabled and root and char then
			local hum = char:FindFirstChildOfClass("Humanoid")
			local face = Vector3.new(root.Position.X - mirror.X, 0, root.Position.Z - mirror.Z)
			if hum and hum.MoveDirection.Magnitude < 0.1 and face.Magnitude > 0.1 then
				local want = CFrame.lookAt(root.Position, root.Position + face.Unit)
				root.CFrame = root.CFrame:Lerp(want, math.min(1, dt * 9))
			end
		end
		if not inLobby and gui.Enabled then
			show(false)
		end
		-- ONLY YOU while you're on the pad (the user, 2026-12-07: "if multiple people step on it,
		-- you should only be seeing yourself when you're on the inventory one"): everyone else near
		-- the pad, and their weapons, gone from this screen till you step off
		local hide: { [Instance]: boolean } = {}
		if onPad then
			for _, p in owners() do
				local c = bodyOf(p)
				local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
				-- (EVERYONE else, players and bots, wherever they are: the user, 2026-12-11, "if
				-- someone steps onto it, they should disappear like the rest of the people around it
				-- so that they focus only on them"; was only those within the pad's own reach)
				if p ~= player and c and r then
					hide[c] = true
					local arms = c:FindFirstChild("Arms")
					if arms and arms:IsA("ObjectValue") and arms.Value then
						hide[arms.Value] = true
					end
				end
			end
		end
		for m in hiddenHere do
			if not hide[m] then
				hiddenHere[m] = nil
				vanish(m, false)
			end
		end
		for m in hide do
			hiddenHere[m] = true
			vanish(m, true)
		end
	end)
end

return Wardrobe
