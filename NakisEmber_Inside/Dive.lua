-- The places of the guide that lie under water, and how deep: the arrow says "dive" there (Arrow.lua, NR.roads.dive).
-- Only those that surely do: where the thing stands is known with its height (cMaNGOS classic-db and the game's own files),
-- and so is the water over it (the game's own files). Made by questdb/tools/inside/make_dive.py; how, is told there.
local NR = _G.EmbertraceInsideHost or select(2, ...)
if not NR then return end

-- land, world x, world y, yards under the surface
local SEA = {
	0, -12266.3, 612.8, 75.0,         -- Pearl Diving
	0, -12202.5, 625.5, 68.3,         -- Encrusted Tail Fins
	0, -12168.5, 631.9, 62.1,         -- The Curse of the Tides
	0, -12138.7, 638.3, 70.1,         -- The Vile Reef
	0, -10533.7, -3840.0, 37.1,       -- Pool of Tears
	0, -9367.0, -2471.4, 39.1,        -- The Lost Tools
	0, -9356.9, -2076.3, 13.8,        -- Hilary's Necklace
	0, -4752.4, -3389.5, 12.8,        -- Accept A Dark Threat Looms from Explosive Charge
	0, -4750.6, -3389.5, 12.8,        -- Turn in A Dark Threat Looms to Explosive Charge
	0, -2809.4, -989.2, 13.3,         -- Accept The Eye of Paleth from Intrepid's Locked Strongbox
	0, -2809.4, -985.1, 13.3,         -- Turn in Lifting the Curse to Intrepid's Locked Strongbox
	0, -2362.9, -2461.5, 20.9,        -- Accept Sully Balloo's Letter from Waterlogged Letter
	0, -2242.9, -1723.5, 64.7,        -- Sunken Treasure
	0, -2226.1, -1665.9, 55.3,        -- Drowned Sorrows
	0, -2161.3, -1694.7, 40.3,        -- Deep Sea Salvage
	0, -63.1, -3141.9, 15.7,          -- Sprinkle's Secret Ingredient
	0, 265.5, -4685.8, 8.6,           -- Turn in Cortello's Riddle to Cortello's Treasure
	0, 2510.6, -4162.1, 18.1,         -- Villains of Darrowshire
	1, -7673.6, -1801.4, 4.7,         -- It's a Secret to Everybody
	1, -3825.3, -4728.8, 25.7,        -- The Theramore Docks
	1, -1272.4, -3011.2, 16.3,        -- The Stagnant Oasis
	1, -402.3, 2745.2, 26.0,          -- Claim Rackmore's Treasure!
	1, -384.3, 2731.7, 21.4,          -- Clam Bait
	1, -162.1, -5304.2, 8.1,          -- From The Wreckage....
	1, 243.2, -5246.0, 9.9,           -- From The Wreckage....
	1, 1920.8, -1229.5, 30.3,         -- Accept The Befouled Element
	1, 6311.6, 858.8, 14.0,           -- Washed Ashore
	1, 6364.0, 799.8, 13.9,           -- The Shade of Elura
	1, 7075.7, 439.6, 21.3,           -- Deep Ocean, Vast Sea
}

-- How many yards under the surface the place at x, y lies; nil: not at all, or nobody knows.
function NR.dives(c, x, y)
	for i = 1, #SEA, 4 do
		if SEA[i] == c and (SEA[i + 1] - x) ^ 2 + (SEA[i + 2] - y) ^ 2 <= 1 then return SEA[i + 3] end
	end
end
