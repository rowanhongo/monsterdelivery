--!strict
-- ui/Price  (client)  Skullduggery
--
-- WHAT A DEVELOPER PRODUCT COSTS THIS PLAYER. Regional pricing is on (the user, 2026-12-19):
-- Roblox may charge a player in a cheaper region less than the price set in Creator Hub (never
-- more, never under 30% of it), so a price written in the game could say R$ 99 while Roblox's
-- own buy prompt says R$ 45. The shop and the murder boost ask Roblox instead
-- (MarketplaceService:GetProductInfoAsync from the client answers with this player's own
-- price), once a session per product, and show the Creator Hub price till the answer is in.

local MarketplaceService = game:GetService("MarketplaceService")

local Price = {}

local known: { [number]: number } = {}
local asking: { [number]: boolean } = {}
local listeners: { () -> () } = {}

-- ask Roblox for `product`'s price for this player (nothing for an unmade product, 0)
function Price.fetch(product: number, kind: Enum.InfoType?)
	if product == 0 or known[product] ~= nil or asking[product] then
		return
	end
	asking[product] = true
	task.spawn(function()
		for attempt = 1, 3 do
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfoAsync(
					product,
					kind or Enum.InfoType.Product
				)
			end)
			if ok and type(info) == "table" and type(info.PriceInRobux) == "number" then
				known[product] = info.PriceInRobux
				for _, f in listeners do
					task.spawn(f)
				end
				break
			end
			task.wait(2 * attempt)
		end
		asking[product] = nil
	end)
end

-- "R$ n": this player's price for `product`, or `set` (the Creator Hub price) till it's known
function Price.text(product: number, set: number, kind: Enum.InfoType?): string
	Price.fetch(product, kind)
	return string.format("R$ %d", known[product] or set)
end

-- `f` runs whenever a price comes in (a window that's open redraws with it)
function Price.onKnown(f: () -> ())
	table.insert(listeners, f)
end

return Price
