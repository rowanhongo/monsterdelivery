--!strict
-- UiFont  (shared)  Skullduggery
--
-- THE GAME'S TWO FONTS (the user, 2026-11-26: the text "is okay, but it's not appealing to the
-- eyes... use the one that was recommended by Roblox"; asked to pick from Luckiest Guy, Fredoka
-- One and Builder Sans after research):
--   TITLE  Luckiest Guy: the big words (role cards, KILLER WINS, MEETING, map and panel titles).
--          A display font: bold and eye-catching, at its best big and short.
--   BOLD / HEAVY / BODY  Builder Sans, Roblox's own font: everything small (lists, buttons, keys,
--          timers, the coin bag). Roblox made it for readability at every size and on phones;
--          Gotham, which the round's UI used, is deprecated.
-- Research 2026-11-26: Roblox DevForum "Introducing Builder Font + Deprecating Gotham and Arial";
-- Roblox UI font round-ups (display fonts for titles and buttons, a sans for body text).
-- Luckiest Guy sits high in its line (a tight ascender): give its labels a little height to spare.

local BUILDER = "rbxasset://fonts/families/BuilderSans.json"

local UiFont = {}

UiFont.TITLE = Font.fromEnum(Enum.Font.LuckiestGuy)
UiFont.BODY = Font.new(BUILDER, Enum.FontWeight.Medium)
UiFont.BOLD = Font.new(BUILDER, Enum.FontWeight.Bold)
UiFont.HEAVY = Font.new(BUILDER, Enum.FontWeight.ExtraBold)

return UiFont
