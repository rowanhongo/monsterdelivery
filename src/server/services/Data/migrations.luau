--!strict
-- Data/migrations  (server-only)
--
-- Steps that change saved data in ways Reconcile cannot: renames, moved fields, changed
-- meanings, removed fields. Each step upgrades from (Version - 1) to Version and runs at
-- most once per profile, in order, on load.
--
-- To add one: bump types/Profile.SCHEMA_VERSION to N, append { Version = N, ... } here.
-- Never edit or reorder a shipped step -- some profile somewhere is still waiting for it.
--
--     {
--         Version = 2,
--         Name = "rename Crib.Size to Crib.Capacity",
--         Apply = function(data)
--             data.Crib.Capacity = data.Crib.Size or data.Crib.Capacity
--             data.Crib.Size = nil
--         end,
--     },

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProfileTypes = require(ReplicatedStorage.Shared.types.Profile)

export type Migration = {
	Version: number,
	Name: string,
	Apply: (data: any) -> (),
}

local steps: { Migration } = {
	{
		Version = 2,
		Name = "drop the cocoon-era fields (cocoons, incubators, crib, jobs, gear, souvenirs)",
		Apply = function(data)
			for _, k in
				{
					"Cocoons",
					"Incubators",
					"Crib",
					"SpeedUps",
					"BabyIncFreeUsed",
					"Islands",
					"BigDeliveryDone",
					"Jobs",
					"Gear",
					"Souvenirs",
				}
			do
				data[k] = nil
			end
			if data.Stats then
				for _, k in { "LostCocoonsFound", "ShinyHatched", "GoldenHatched", "TwinsHatched" } do
					data.Stats[k] = nil
				end
			end
			-- the decoration step became the skateboard (2026-11-22)
			if
				data.Tutorial and (data.Tutorial.Guide == "Decor" or data.Tutorial.Guide == "Place")
			then
				data.Tutorial.Guide = "Shop"
			end
			data.DecorBag, data.DecorPlaced = nil, nil
			if data.Tutorial then
				data.Tutorial.Placed = nil
			end
		end,
	},
}

local migrations = {}

migrations.steps = steps

-- Brings `data` up to SCHEMA_VERSION. A profile newer than this server (a rollback) is
-- left alone rather than "downgraded".
function migrations.run(data: ProfileTypes.ProfileData)
	for _, step in steps do
		if data.SchemaVersion < step.Version then
			step.Apply(data)
			data.SchemaVersion = step.Version
		end
	end
	if data.SchemaVersion < ProfileTypes.SCHEMA_VERSION then
		data.SchemaVersion = ProfileTypes.SCHEMA_VERSION
	end
end

return migrations
