--!strict
-- The temple floors (docs/research/06-extraction-floors-plan.md). Each floor is one fixed course:
-- the same seed builds the same layout every run, so it can be learned. The final gate is at
-- `metres`; extraction gates stand every GateEveryM before it.
--
-- Unlock: floor 1 is always open; floor N opens when all 3 keys of floor N-1 are extracted.
-- Keys are stored per floor as a 3-bit mask (1, 2, 4 = key 1, 2, 3).

export type Floor = { id: number, name: string, seed: number, metres: number }

local NAMES = {
	"Mossy Steps",
	"Root Hollow",
	"Vine Gate",
	"Sunken Court",
	"Idol Walk",
	"Serpent Stair",
	"Mist Falls",
	"Jaguar Run",
	"Ember Vault",
	"Sky Bridges",
	"Stone Heart",
	"Crown of Roots",
}

local list: { Floor } = {}
for i, name in NAMES do
	table.insert(list, {
		id = i,
		name = name,
		seed = 7100 + i * 37,
		metres = 1200 + (i - 1) * 150,
	})
end

local Floors = {
	list = list,
	GateEveryM = 400, -- an extraction gate this often (metres), none in the last GateEveryM / 2
	KeysPerFloor = 3,
	-- multiplier on what you bank: gate 1, gate 2, ... and the final gate
	GateMult = function(gate: number): number
		return 1 + 0.25 * gate
	end,
	FinalMult = 2.5,
}

function Floors.get(id: number?): Floor
	return list[id or 1] or list[1]
end

-- Gate distances (metres) for a floor, in order. The final gate is not in this list.
function Floors.gates(id: number): { number }
	local f = Floors.get(id)
	local t = {}
	local m = Floors.GateEveryM
	while m <= f.metres - Floors.GateEveryM / 2 do
		table.insert(t, m)
		m += Floors.GateEveryM
	end
	return t
end

function Floors.keyCount(mask: number?): number
	local n = 0
	local m = mask or 0
	for b = 0, Floors.KeysPerFloor - 1 do
		if bit32.btest(m, bit32.lshift(1, b)) then
			n += 1
		end
	end
	return n
end

-- keys: floor id -> key mask (string keys, as saved)
function Floors.unlocked(id: number, keys: { [string]: number }?): boolean
	if id <= 1 then
		return true
	end
	return Floors.keyCount(keys and keys[tostring(id - 1)]) >= Floors.KeysPerFloor
end

-- The FloorKeys player attribute: "mask1,mask2,..." for floors 1..n
function Floors.encodeKeys(keys: { [string]: number }): string
	local t = {}
	for i = 1, #list do
		t[i] = tostring(keys[tostring(i)] or 0)
	end
	return table.concat(t, ",")
end

function Floors.decodeKeys(s: string?): { [string]: number }
	local keys = {}
	local i = 0
	for part in string.gmatch(s or "", "[^,]+") do
		i += 1
		keys[tostring(i)] = tonumber(part) or 0
	end
	return keys
end

return table.freeze(Floors)
