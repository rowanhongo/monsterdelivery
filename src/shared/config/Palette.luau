--!strict
-- config/Palette
--
-- THE COLOUR BIBLE (docs/ART_DIRECTION.md, D8). Every colour in code comes from here, never
-- from a hand-typed Color3. No pure black or white: Ink Plum is the darkest colour and
-- Cream Paper the lightest. Add a colour here first, with a reason, before using it.

local function hex(value: string): Color3
	return Color3.fromHex(value)
end

local Palette = {}

Palette.Core = {
	InkPlum = hex("#3B2A4A"), -- outlines, text, shadows
	CreamPaper = hex("#FFF4E0"), -- panels, UI backgrounds
	PaperShade = hex("#F3DFC1"), -- insets, disabled
	ParcelKraft = hex("#E8B67A"), -- brand brown
	StampRed = hex("#E8505B"), -- brand red, danger accent
	PostboxTeal = hex("#2BB3A3"), -- primary buttons
	TealPressed = hex("#1F8C80"),
	Butter = hex("#FFD45C"), -- Tips, highlights
	MutedPlum = hex("#8A7590"), -- secondary text
	Walnut = hex("#A8693F"), -- dark carved-wood trim on the HQ (D27)
}

-- the first-day guide arrows: bright aqua into sky blue, which stands out on the yellow
-- floors, sand paths and green grass alike (2026-11-20: the pale teal was too faint)
Palette.Guide = {
	From = hex("#3FF0D2"),
	To = hex("#5AC8FF"),
}

-- the E popups (2026-11-21, the user's reference): a see-through grey word pill with white
-- words and a white E. The one place pure white is allowed: it has to read over any scene.
Palette.Prompt = {
	Back = hex("#2A2630"), -- drawn at PROMPT_SEE_THROUGH transparency
	Text = hex("#FFFFFF"),
}

-- the workshop catch game's column when nothing is in it (green/red come from Feedback)
Palette.Catch = {
	Idle = hex("#B9C2C9"),
}

Palette.Feedback = {
	Good = hex("#6CCB5F"),
	Bad = hex("#E8505B"),
	Warn = hex("#FFB23F"),
}

-- each island's colour on the order board (2026-11-18)
Palette.OrderIsland = {
	Jungle = hex("#6CCB5F"),
	Ocean = hex("#2BB3A3"),
	Lava = hex("#E8505B"),
}

Palette.Rarity = {
	Common = hex("#B9C2C9"),
	Rare = hex("#5AA9FF"),
	Epic = hex("#A877FF"),
	Legendary = hex("#FFB23F"),
	Mythic = hex("#FF6FA8"),
	Cosmic = hex("#3FE0E8"),
	Secret = hex("#3B2A4A"), -- drawn with a Butter shimmer
	Shiny = hex("#FFF7A8"),
	Golden = hex("#F2C14E"),
}

Palette.Grade = {
	["S+"] = hex("#FF6FA8"),
	S = hex("#FFB23F"),
	A = hex("#6CCB5F"),
	B = hex("#5AA9FF"),
	C = hex("#A877FF"),
	D = hex("#8A7590"),
}

-- the Baby Workshop room (2026-11-19): a soft sky wall the cream machine towers and their
-- bright caps stand out against
-- 2026-11-19 later: the sky wall read cold and flat; now a warm wallpaper over walnut panelling
Palette.Workshop = {
	Wall = hex("#F6D3B0"), -- warm peach wallpaper (the cream towers still stand out on it)
	WallStripe = hex("#F9E2C6"), -- its paler stripe
	Light = hex("#FFD9A8"), -- lamp light, about 2700K
	-- the delivery nest's blanket in every base: a soft baby pink (Mythic is too loud for cloth)
	Blanket = hex("#F7A8C4"),
}

-- delivery medals (D78)
Palette.Medal = {
	Gold = hex("#FFB23F"),
	Silver = hex("#9AA7B8"),
	Bronze = hex("#C9824A"),
	Late = hex("#8A7590"),
}

Palette.Island = {
	town = {
		Ground = hex("#9BDB7A"),
		Lane = hex("#6B6478"),
		Accent1 = hex("#E9967A"),
		Accent2 = hex("#E8505B"),
	},
	river = {
		Ground = hex("#7FC97F"),
		Lane = hex("#6FD3E6"),
		Accent1 = hex("#B07A4F"),
		Accent2 = hex("#FF9EC4"),
	},
	lava = {
		Ground = hex("#A89BB0"),
		Lane = hex("#FF7A3D"),
		Accent1 = hex("#5A4A63"),
		Accent2 = hex("#FFD45C"),
	},
}

Palette.Tung = {
	Purple = hex("#7D5BA6"),
	Slime = hex("#B6E35A"),
}

-- The storks (D42): imported meshes are split by material and coloured by part name
-- (Base_<suffix>, Kit_<suffix>), so the import needs no texture upload.
Palette.Stork = {
	Feather = hex("#F4F1EA"),
	Strap = hex("#6E4426"), -- the baby sack's strap and stitching (2026-11-22)
	WingTip = hex("#2E2A33"),
	Leg = hex("#F2A65A"),
	Beak = hex("#FFC857"),
	EyeWhite = hex("#FFF4E0"),
	Pupil = hex("#3B2A4A"),
	Teal = hex("#2BB3A3"),
	Cream = hex("#FFF4E0"),
	Butter = hex("#FFD45C"),
	Denim = hex("#4A7FD4"),
	Kraft = hex("#E8B67A"),
	Walnut = hex("#A8693F"),
	Gold = hex("#F2C14E"),
	Stache = hex("#6E4A2E"),
	Scar = hex("#C8414B"),
	-- the Boss's sister (D43); Suit has no entry so its pinstripe texture stays
	Hair = hex("#0A0A0C"),
	HairSplit = hex("#3A1F5C"),
	Shadow = hex("#3A3240"),
	Shirt = hex("#F5F1E8"),
	Satin = hex("#08080A"),
	Tie = hex("#7A1022"),
	Silver = hex("#C9CBD4"),
	Bone = hex("#EFE6CF"),
	Boot = hex("#0B0B0D"),
	Sole = hex("#26262B"),
}

-- The boss and sister statues by the chute (D44): carved stone on a darker plinth.
Palette.Statue = {
	Stone = hex("#9C9486"),
	Plinth = hex("#8F897D"),
	Bronze = hex("#8C6B3F"), -- the name plate
	Engraved = hex("#3A2B18"), -- letters cut into it
}

Palette.Sky = {
	Top = hex("#8FD3FF"),
	Horizon = hex("#FFD9B0"),
	Sun = hex("#FFE3A3"),
	-- airy sunset sky (2026-11-17, the user's LA-evening refs): peach-pink at the horizon
	-- fading up into lavender blue
	BlushHaze = hex("#FFC2B4"),
	BlushDecay = hex("#B7B2EC"),
	BlushShade = hex("#C9C2E4"),
}

return Palette
