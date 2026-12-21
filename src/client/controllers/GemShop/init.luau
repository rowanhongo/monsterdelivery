--!strict
-- GemShop  (client controller)  (2026-11-22)
--
-- OWNS: the gem packs screen (the Floor 2 Gem Shop stall, or the HUD's SHOP button), in the
--   Jungle Juice menu (ui/Panel.screen): a row of big pack cards. Robux sales aren't wired
--   yet, so the buttons say SOON.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.net)
local Palette = require(ReplicatedStorage.Shared.config.Palette)
local Panel = require(script.Parent.Parent.ui.Panel)
local Sounds = require(script.Parent.Parent.ui.Sounds)

local C = Palette.Core

local GemShop = {}

local PACKS = { { 1000, "Pile", 34 }, { 5000, "Sack", 48 }, { 12000, "Chest", 64 } }

function GemShop.show()
	local body = Panel.screen("GemShopScreen", "GEM SHOP", Palette.Rarity.Rare)
	local list = Panel.scroll(body)
	local r = Panel.section(
		list,
		1,
		"GEM PACKS",
		"More gems for stops and rides.",
		Vector2.new(240, 330),
		Palette.Rarity.Rare
	)
	for i, pk in PACKS do
		local s = Instance.new("Frame")
		s.BackgroundColor3 = C.PaperShade
		s.LayoutOrder = i
		Panel.edge(s, 18, 3)
		s.Parent = r
		local name = Panel.text(s, "Gem " .. pk[2], C.InkPlum, 30, Enum.Font.LuckiestGuy)
		name.Position = UDim2.fromOffset(0, 16)
		local gem = Panel.gem(s, pk[3])
		gem.AnchorPoint = Vector2.new(0.5, 0.5)
		gem.Position = UDim2.fromScale(0.5, 0.42)
		local n =
			Panel.text(s, ("+%d"):format(pk[1]), Palette.Rarity.Rare, 34, Enum.Font.LuckiestGuy)
		n.Position = UDim2.new(0, 0, 1, -130)
		local b = Panel.button(s, "SOON", C.MutedPlum)
		b.AnchorPoint = Vector2.new(0.5, 1)
		b.Position = UDim2.new(0.5, 0, 1, -16)
		b.Size = UDim2.new(1, -32, 0, 54)
	end
end

function GemShop.init()
	Net.on("GemShopOpen", function()
		Sounds.play("Ui")
		GemShop.show()
	end)
end

function GemShop.start() end

return GemShop
