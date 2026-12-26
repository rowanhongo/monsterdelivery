--!strict
-- config/ItemIcons  (shared)  Skullduggery
--
-- EVERY ITEM'S PHOTOGRAPH, for its cards (Wardrobe/picture: the shop, the inventory, the daily
-- rewards, the invite's prizes, the item view). 2026-12-18, the user: "we stopped using the 3D
-- models... I just use the old photos... that might be contributing to the low FPS... when I move
-- and they flicker". Each is the card's old ViewportFrame picture photographed in Play on black and
-- on white (the difference gives a clean see-through edge), trimmed, and packed four by four at 256
-- px into two 1024 sheets, so the whole lot is two images to upload and two to download.
-- The sheets: Desktop/Roblox Assets/Skullduggery/to import/Icons/ItemIcons1.png and ItemIcons2.png
-- (rebuilt by the scratch script that made them; to add an item, photograph it the same way into
-- a free cell). `Sheets` holds their uploaded ids: 0 until uploaded, and a 0 sheet's items show
-- no picture.

local ItemIcons = {}

ItemIcons.CELL = 256

ItemIcons.Sheets = {
	ItemIcons1 = 127111140056117, -- the twelve knives, then TOP HAT, FEZ, PROPELLER CAP, VIKING HELMET
	ItemIcons2 = 102521270520159, -- the twelve revolvers, then HALO, CROWN, CANDLE
	ItemIcons3 = 128722562578992, -- KRAMPUS & EL SILBON's six
} :: { [string]: number }

-- "Kind/id" = { sheet, x, y } (the cell's top left, px)
ItemIcons.At = {
	["Hats/Candle"] = { "ItemIcons2", 512, 768 },
	["Hats/Crown"] = { "ItemIcons2", 256, 768 },
	["Hats/Fez"] = { "ItemIcons1", 256, 768 },
	["Hats/Halo"] = { "ItemIcons2", 0, 768 },
	["Hats/Krampus"] = { "ItemIcons3", 512, 0 },
	["Hats/PropCap"] = { "ItemIcons1", 512, 768 },
	["Hats/Sombrero"] = { "ItemIcons3", 512, 256 },
	["Hats/TopHat"] = { "ItemIcons1", 0, 768 },
	["Hats/Viking"] = { "ItemIcons1", 768, 768 },
	["Knife/Butterfly"] = { "ItemIcons1", 0, 512 },
	["Knife/Camo"] = { "ItemIcons1", 256, 0 },
	["Knife/Carbon"] = { "ItemIcons1", 512, 0 },
	["Knife/Frost"] = { "ItemIcons1", 256, 512 },
	["Knife/Gilded"] = { "ItemIcons1", 768, 0 },
	["Knife/Karambit"] = { "ItemIcons1", 256, 256 },
	["Knife/Krampus"] = { "ItemIcons3", 0, 0 },
	["Knife/Midnight"] = { "ItemIcons1", 512, 512 },
	["Knife/Obsidian"] = { "ItemIcons1", 768, 512 },
	["Knife/Ruby"] = { "ItemIcons1", 512, 256 },
	["Knife/Sakura"] = { "ItemIcons1", 0, 256 },
	["Knife/Silbon"] = { "ItemIcons3", 0, 256 },
	["Knife/Steel"] = { "ItemIcons1", 0, 0 },
	["Knife/Tiger"] = { "ItemIcons1", 768, 256 },
	["Revolver/Blued"] = { "ItemIcons2", 0, 0 },
	["Revolver/Camo"] = { "ItemIcons2", 512, 0 },
	["Revolver/Gilded"] = { "ItemIcons2", 0, 256 },
	["Revolver/Glacier"] = { "ItemIcons2", 256, 512 },
	["Revolver/Jade"] = { "ItemIcons2", 768, 256 },
	["Revolver/Jungle"] = { "ItemIcons2", 0, 512 },
	["Revolver/Krampus"] = { "ItemIcons3", 256, 0 },
	["Revolver/Obsidian"] = { "ItemIcons2", 768, 512 },
	["Revolver/Paintball"] = { "ItemIcons2", 256, 0 },
	["Revolver/Pearl"] = { "ItemIcons2", 768, 0 },
	["Revolver/Rose"] = { "ItemIcons2", 256, 256 },
	["Revolver/Sakura"] = { "ItemIcons2", 512, 256 },
	["Revolver/Silbon"] = { "ItemIcons3", 256, 256 },
	["Revolver/Solar"] = { "ItemIcons2", 512, 512 },
} :: { [string]: { any } }

-- the image and its cell for an item, or nil (not photographed, or its sheet not uploaded yet)
function ItemIcons.get(kind: string, id: string): (string?, Vector2?)
	local at = ItemIcons.At[kind .. "/" .. id]
	if at == nil then
		return nil, nil
	end
	local sheet = ItemIcons.Sheets[at[1]]
	if sheet == nil or sheet == 0 then
		return nil, nil
	end
	return "rbxassetid://" .. sheet, Vector2.new(at[2], at[3])
end

-- THE EFFECTS' SHEET (Wardrobe/effects; 2026-12-18, the user: "the icons... don't have the effects
-- that they'll have on Roblox... It would be really cool if they could"). One more 1024 sheet,
-- to import/Icons/ItemFx.png: the shine's outlines, a soft glow, and the moving pieces lifted out of
-- the photographs (the PROPELLER CAP's blades and the CANDLE's flame are no longer in ItemIcons1/2:
-- upload all three sheets together). Particles (snow, embers, glints) need no sheet: they're
-- Roblox's own sparkle and fire, the in-game effects' textures.
ItemIcons.FxSheet = 109601777645431 -- ItemFx: 0 until uploaded

-- the shine's outlines: "Kind/id" = the cell's top left (CELL square), white where the item is
ItemIcons.Masks = {
	["Hats/Viking"] = Vector2.new(0, 0),
	["Revolver/Jade"] = Vector2.new(256, 0),
	["Knife/Midnight"] = Vector2.new(512, 0),
} :: { [string]: Vector2 }

-- the pieces: where on the sheet (at, size, px) and where on the item's photograph (place: x, y,
-- width, height as parts of the cell; Blades and Gem by their middle, Flame by its foot)
ItemIcons.Pieces = {
	Glow = { at = Vector2.new(768, 0), size = Vector2.new(256, 256), place = { 0.5, 0.5, 1, 1 } },
	Blades = {
		at = Vector2.new(0, 256),
		size = Vector2.new(263, 60),
		place = { 0.4119, 0.1828, 0.5137, 0.1172 },
	},
	Flame = {
		at = Vector2.new(600, 256),
		size = Vector2.new(60, 99),
		place = { 0.4634, 0.2461, 0.1172, 0.1934 },
	},
	Gem = {
		at = Vector2.new(720, 256),
		size = Vector2.new(58, 56),
		place = { 0.5, 0.5, 0.1133, 0.1094 },
	},
} :: { [string]: { at: Vector2, size: Vector2, place: { number } } }

-- the CROWN's gems' circle round its band (parts of the cell; ry: how flat, seen from the side)
ItemIcons.Orbit = { cx = 0.5, cy = 0.6031, rx = 0.5163, ry = 0.0859 }

-- THE HEAPS OF DOUBLOONS (2026-12-19, the user: the drawn piles "don't feel like a lot... look for
-- pictures online and arrange them more attractively... the treasury is still like visually way
-- more than pouch"; of the first render, "I really like that realistic one... All of them. I like
-- that lighting, how they're shaded"): six renders of the lobby's own doubloon (Desktop/Roblox
-- Assets/Skullduggery/Lobby/Doubloon.fbx) heaped in Blender, each a step bigger, the biggest with
-- gold bars and gems, on Desktop/Roblox Assets/Skullduggery/to import/Icons/CoinPiles.png: 512 x
-- 341 cells, two across. HANDFUL is the daily rewards' few; the rest are the packs'.
ItemIcons.PilesSheet = 101049946521096 -- CoinPiles
ItemIcons.PILE = Vector2.new(512, 341)
ItemIcons.Piles = {
	Handful = Vector2.new(0, 0),
	Pouch = Vector2.new(512, 0),
	Chest = Vector2.new(0, 341),
	Hoard = Vector2.new(512, 341),
	Vault = Vector2.new(0, 682),
	Treasury = Vector2.new(512, 682),
} :: { [string]: Vector2 }

-- the effects' sheet, or nil while it isn't uploaded
function ItemIcons.fx(): string?
	return if ItemIcons.FxSheet ~= 0 then "rbxassetid://" .. ItemIcons.FxSheet else nil
end

return ItemIcons
