--!strict
-- Wardrobe/picture  (client)  Skullduggery
--
-- AN ITEM'S PHOTOGRAPH on its card (the shop, the inventory, the daily rewards, the invite's
-- prizes, the item view): one cell of a sheet of photographs (config/ItemIcons), fitted to the card.
-- (Was a live ViewportFrame of the thing till 2026-12-17, then the thing itself in the world behind
-- a hole in the page; the user, 2026-12-18: "we stopped using the 3D models... the low FPS... when
-- I move and they flicker". An image costs nothing to draw and can't lag the camera.) Its effects
-- (shine, snow, embers, the propeller's spin...) are Wardrobe/effects.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ItemIcons = require(ReplicatedStorage.Shared.config.ItemIcons)
local Effects = require(script.Parent.effects)
local Icons = require(script.Parent.Parent.SideMenu.icons)

-- (an event item not photographed yet: its kind's icon stands in)
local STAND_IN = { Hats = "HATS", Knife = "KNIVES", Revolver = "REVOLVERS" }

local function picture(parent: GuiObject, kind: string, item: any)
	local image, at = ItemIcons.get(kind, item.id)
	if image == nil or at == nil then
		if item.event and STAND_IN[kind] then
			Icons.tab(STAND_IN[kind], 1.9)(parent :: Frame)
		end
		return
	end
	local shot = Instance.new("ImageLabel")
	shot.Name = "Picture"
	shot.AnchorPoint = Vector2.new(0.5, 0.5)
	shot.Position = UDim2.fromScale(0.5, 0.5)
	-- (a little inside the card, as the old picture's fitting margin left it)
	shot.Size = UDim2.fromScale(0.94, 0.94)
	shot.BackgroundTransparency = 1
	shot.Image = image
	shot.ImageRectOffset = at
	shot.ImageRectSize = Vector2.new(ItemIcons.CELL, ItemIcons.CELL)
	shot.ScaleType = Enum.ScaleType.Fit
	shot.ZIndex = 2
	shot.Parent = parent
	-- (and what it does in the game, drawn flat: Wardrobe/effects)
	Effects.add(shot, kind .. "/" .. item.id)
end

return picture
