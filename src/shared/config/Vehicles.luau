--!strict
-- config/Vehicles
--
-- What the Stork Shop on Floor 2 sells (Vehicles service): skins for your stork (2026-11-22;
-- it sold a skateboard before). The one you wear is the player's "Vehicle" attribute (the
-- stork wears it on runs, client StorkForm). Prices are in gems (the Tips attribute).

export type Vehicle = { Id: string, Name: string, Price: number, Rarity: string, Blurb: string }

local Vehicles = {}

Vehicles.List = {
	-- the Stork Shop's first stork skin (2026-11-22: the shop sells looks for your stork, not
	-- rides): worn on every run; looks only, no boost (2026-11-22: items give the power-ups)
	{
		Id = "Bandana",
		Name = "Blue Bandana",
		Price = 750,
		Rarity = "Common",
		Blurb = "A blue bandana for your stork. Looks sharp on every run!",
	},
} :: { Vehicle }

function Vehicles.get(id: any): Vehicle?
	for _, v in Vehicles.List do
		if v.Id == id then
			return v
		end
	end
	return nil
end

return Vehicles
