-- The Cozy Sleeping Bag chain as a guide of its own.
-- The chain runs across the world, so it sits scattered in the zone routes; here it is
-- in one place, in order, with every stop on the arrow: ... and that note you found, Stepping Stones, Scramble, Wet Job,
-- Eagle's Fist, This Must Be The Place, which rewards the Cozy Sleeping Bag (item 211527; AllTheThings, quest 79976).
-- The steps are the zone routes' own rows, taken as they are (without the pace cuts: this guide's whole job is the chain). `special` keeps it out of the zone choice (it is never
-- offered as "next zone" and is never picked for you): you pick it under Guides, and it holds until it is done.
local _, NR = ...
NR.routes = NR.routes or {}
local side = UnitFactionGroup and UnitFactionGroup("player")
if side ~= "Alliance" then
NR.routes["sleepingbag-horde"] = { zone = 1413, name = "Cozy Sleeping Bag", faction = "H", special = true, steps = {
	{ k = "accept", q = 79007, pos = {1413,46.4,73.9}, lv = 20, text = "Accept ... and that note you found from Burned-Out Remains", min = 14, ql = 22, after = {79192}, obj = true, w = 180400000000 },
	{ k = "turnin", q = 79007, pos = {1436,37.4,50.7}, lv = 23, text = "Turn in ... and that note you found to Burned-Out Remains" },
	{ k = "accept", q = 79192, pos = {1413,46.4,73.8}, lv = 23, text = "Accept Stepping Stones from Nailed Plank", min = 14, ql = 24, after = {79980}, pre = {79007}, obj = true, w = 201600000000 },
	{ k = "turnin", q = 79192, pos = {1442,40.8,52.6}, lv = 23, text = "Turn in Stepping Stones to Pocket Litter" },
	{ k = "accept", q = 79980, pos = {1442,40.8,52.5}, lv = 20, text = "Accept Scramble from Pocket Litter", min = 14, ql = 24, after = {79974}, pre = {79192}, obj = true, w = 201600000000 },
	{ k = "turnin", q = 79980, pos = {1442,39.6,49.8}, lv = 20, text = "Turn in Scramble to Mound of Dirt" },
	{ k = "accept", q = 79974, pos = {1442,39.6,49.9}, lv = 28, text = "Accept Wet Job from Mound of Dirt", min = 14, ql = 32, after = {79975}, pre = {79980}, obj = true, w = 294400000000 },
	{ k = "turnin", q = 79974, pos = {1432,49.4,12.9}, lv = 28, text = "Turn in Wet Job to Carved Figurine" },
	{ k = "accept", q = 79975, pos = {1432,49.5,12.8}, lv = 30, text = "Accept Eagle's Fist from Carved Figurine", min = 14, ql = 32, after = {79976}, pre = {79974}, obj = true, w = 294400000000 },
	{ k = "turnin", q = 79975, pos = {1417,22.5,24.1}, lv = 30, text = "Turn in Eagle's Fist to Messenger Bag" },
	{ k = "accept", q = 79976, pos = {1417,22.5,24.2}, lv = 30, text = "Accept This Must Be The Place from Messenger Bag", min = 14, ql = 32, pre = {79975}, obj = true, w = 294400000000 },
	{ k = "turnin", q = 79976, pos = {1417,22.5,24.1}, lv = 30, text = "Turn in This Must Be The Place to Hastily Rolled-Up Satchel" },
} }
end
if side ~= "Horde" then
NR.routes["sleepingbag-alliance"] = { zone = 1413, name = "Cozy Sleeping Bag", faction = "A", special = true, steps = {
	{ k = "accept", q = 79008, pos = {1436,37.4,50.7}, lv = 18, text = "Accept ... and that note you found from Burned-Out Remains", min = 14, ql = 22, after = {79192}, obj = true, w = 180400000000 },
	{ k = "turnin", q = 79008, pos = {1413,46.4,73.9}, lv = 18, text = "Turn in ... and that note you found to Burned-Out Remains" },
	{ k = "accept", q = 79192, pos = {1413,46.4,73.8}, lv = 21, text = "Accept Stepping Stones from Nailed Plank", min = 14, ql = 24, after = {79980}, pre = {79008}, obj = true, w = 201600000000 },
	{ k = "turnin", q = 79192, pos = {1442,40.8,52.6}, lv = 21, text = "Turn in Stepping Stones to Pocket Litter" },
	{ k = "accept", q = 79980, pos = {1442,40.8,52.5}, lv = 21, text = "Accept Scramble from Pocket Litter", min = 14, ql = 24, after = {79974}, pre = {79192}, obj = true, w = 201600000000 },
	{ k = "turnin", q = 79980, pos = {1442,39.6,49.8}, lv = 21, text = "Turn in Scramble to Mound of Dirt" },
	{ k = "accept", q = 79974, pos = {1442,39.6,49.9}, lv = 28, text = "Accept Wet Job from Mound of Dirt", min = 14, ql = 32, after = {79975}, pre = {79980}, obj = true, w = 294400000000 },
	{ k = "turnin", q = 79974, pos = {1432,49.4,12.9}, lv = 28, text = "Turn in Wet Job to Carved Figurine" },
	{ k = "accept", q = 79975, pos = {1432,49.5,12.8}, lv = 30, text = "Accept Eagle's Fist from Carved Figurine", min = 14, ql = 32, after = {79976}, pre = {79974}, obj = true, w = 294400000000 },
	{ k = "turnin", q = 79975, pos = {1417,22.5,24.1}, lv = 30, text = "Turn in Eagle's Fist to Messenger Bag" },
	{ k = "accept", q = 79976, pos = {1417,22.5,24.2}, lv = 30, text = "Accept This Must Be The Place from Messenger Bag", min = 14, ql = 32, pre = {79975}, obj = true, w = 294400000000 },
	{ k = "turnin", q = 79976, pos = {1417,22.5,24.1}, lv = 30, text = "Turn in This Must Be The Place to Hastily Rolled-Up Satchel" },
} }
end
