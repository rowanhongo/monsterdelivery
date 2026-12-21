--!strict
-- config/Club  Skullduggery
--
-- THE SKULL CLUB (the user, 2026-12-19: "I want the subscription thing... Push Roblox subscription
-- so we make cash"; made in Creator Hub the same day: "Skull Club", 199 Robux a month, product type
-- Currency). Roblox's own monthly subscription (create.roblox.com/docs/production/monetization/
-- subscriptions). What it gives is what its Creator Hub description promises; KEEP THE TWO THE SAME
-- (Roblox's rules: honour the benefits for the whole term, the same on every device):
--   * `monthly` doubloons for every month paid (services/Club: only once Roblox reports the month
--     PAID, never on the status alone, which stays on through a renewal's grace period)
--   * x`pay` doubloons from every tour while a member (services/Night)
--   * a [SKULL CLUB] tag by your name in chat (controllers/Club)
-- Sold first on the shop's TODAY page (Bloxburg's and Slap Battles' way: the subscription the
-- first offer in the shop), a SKULL CLUB strip under the side menu, and once a visit a line on
-- the tour's pay card. Never popped up on arrival.

local Club = {}

Club.id = "EXP-2391623157126660573"
Club.monthly = 4000
Club.pay = 2
Club.tag = "SKULL CLUB"
Club.tagColour = "#E3B44A" -- (the leaderboards' 1st place gold)

return Club
