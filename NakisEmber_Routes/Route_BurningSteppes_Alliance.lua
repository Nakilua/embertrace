-- Made by route/build_route.py from questdb. Do not edit by hand.
-- Planned from the quest database and checked by a program. Steps marked guess are not confirmed yet.
local _, NR = ...
-- Alliance routes only: a character of the other side never loads them (saves memory).
if UnitFactionGroup and UnitFactionGroup("player") == "Horde" then return end
NR.routes = NR.routes or {}
NR.routes["burningsteppes-alliance"] = { zone = 1428, name = "Burning Steppes", faction = "A", steps = {
	{ k = "accept", q = 3823, pos = {1428,84.6,68.8}, lv = 50, text = "Accept Extinguish the Firegut from Oralius", npc = 9177, min = 48, ql = 52, after = {3824}, w = 510000300090 },
	{ k = "accept", q = 4182, pos = {1428,85.8,69.0}, lv = 50, text = "Accept Dragonkin Menace from Helendis Riverhorn", npc = 9562, min = 48, ql = 54, after = {4183}, elite = "Black Dragonspawn", w = 545000400360 },
	{ k = "do", q = 3823, pos = {1428,80.2,44.0}, lv = 50, text = "Extinguish the Firegut: Firegut Ogre Mage, Firegut Ogre, Firegut Brute", work = "kill" },
	{ k = "accept", q = 4296, pos = {1428,65.2,23.8}, lv = 50, text = "Accept Tablet of the Seven from Maxwort Uberglint", npc = 9536, min = 50, ql = 50, w = 235000000030 },
	{ k = "accept", q = 4726, pos = {1428,65.2,23.8}, lv = 50, text = "Accept Broodling Essence from Tinkee Steamboil", npc = 10267, min = 50, ql = 52, after = {4808}, w = 510000200090 },
	{ k = "do", q = 4296, pos = {1428,54.1,40.8}, lv = 50, text = "Tablet of the Seven: Tablet Transcript, Tablet of the Seven", work = "collect" },
	{ k = "do", q = 4726, pos = {1428,86.7,31.2}, lv = 50, text = "Broodling Essence: Broodling Essence", work = "collect" },
	{ k = "do", q = 4182, pos = {1428,86.7,31.2}, lv = 50, text = "Dragonkin Menace: Black Broodling, Black Dragonspawn, Black Wyrmkin", elite = "Black Dragonspawn", work = "kill", danger = { kind = "elite", text = "Elite: Black Dragonspawn" } },
	{ k = "turnin", q = 4296, pos = {1428,65.2,24.1}, lv = 50, text = "Turn in Tablet of the Seven to Maxwort Uberglint", tnpc = 9536 },
	{ k = "turnin", q = 4726, pos = {1428,65.2,24.0}, lv = 50, text = "Turn in Broodling Essence to Tinkee Steamboil", tnpc = 10267 },
	{ k = "accept", q = 4808, pos = {1428,65.2,23.8}, lv = 50, text = "Accept Felnok Steelspring from Tinkee Steamboil", npc = 10267, min = 50, ql = 54, after = {4809}, pre = {4726}, w = 270000000000 },
	{ k = "do", q = 4182, pos = {1428,82.4,61.8}, lv = 50, text = "Dragonkin Menace: Black Drake", elite = "Black Drake", work = "kill", danger = { kind = "elite", text = "Elite: Black Drake" } },
	{ k = "turnin", q = 3823, pos = {1428,84.6,68.7}, lv = 50, text = "Turn in Extinguish the Firegut to Oralius", tnpc = 9177 },
	{ k = "accept", q = 3824, pos = {1428,84.6,68.6}, lv = 50, text = "Accept Gor'tesh the Brute Lord from Oralius", npc = 9177, min = 48, ql = 53, after = {3825}, pre = {3823}, w = 525000100030 },
	{ k = "turnin", q = 4182, pos = {1428,85.8,68.9}, lv = 50, text = "Turn in Dragonkin Menace to Helendis Riverhorn", tnpc = 9562 },
	{ k = "do", q = 3824, pos = {1428,39.3,55.3}, lv = 50, text = "Gor'tesh the Brute Lord: Gor'tesh's Lopped Off Head", work = "kill" },
	{ k = "turnin", q = 3824, pos = {1428,84.6,68.7}, lv = 50, text = "Turn in Gor'tesh the Brute Lord to Oralius", tnpc = 9177 },
	{ k = "accept", q = 3825, pos = {1428,84.6,68.8}, lv = 50, text = "Accept Ogre Head On A Stick = Party from Oralius", npc = 9177, min = 48, ql = 53, pre = {3824}, w = 525000200075 },
	{ k = "do", q = 3825, pos = {1428,81.0,46.8}, lv = 50, text = "Ogre Head On A Stick = Party: Soft Dirt Mound", work = "use" },
	{ k = "turnin", q = 3825, pos = {1428,84.6,68.7}, lv = 50, text = "Turn in Ogre Head On A Stick = Party to Oralius", tnpc = 9177 },
	{ k = "accept", q = 4283, pos = {1428,84.6,68.8}, lv = 51, text = "Accept FIFTY! YEP! from Oralius", npc = 9177, min = 50, ql = 56, w = 580000100038 },
	{ k = "turnin", q = 4808, pos = {1452,61.6,38.6}, lv = 51, text = "Turn in Felnok Steelspring to Felnok Steelspring", tnpc = 10468 },
	{ k = "note", q = nil, pos = nil, lv = 52, text = "Nothing is open until level 52: quest nearby, or head on and come back.", gap = 52 },
	{ k = "do", q = 4283, pos = {1428,50.6,54.7}, lv = 52, text = "FIFTY! YEP!: Blackrock Medallion", work = "collect" },
	{ k = "turnin", q = 4283, pos = {1428,84.6,68.7}, lv = 52, text = "Turn in FIFTY! YEP! to Oralius", tnpc = 9177 },
	{ k = "note", q = nil, pos = nil, lv = 51, text = "Nothing is open until level 51: quest nearby, or head on and come back.", gap = 51, only = {[1] = true,[2] = true} },
}, paces = { [1] = { o = {1,2,3,13,14,4,5,7,8,10,6,16,17,18,19,20,12,15,26,21,23,11,9,24,25,22}, lv = {50,50,50,50,50,50,50,50,50,50,50,50,50,50,50,50,50,50,51,51,52,52,52,52,52,52} }, [2] = { o = {1,2,3,13,14,4,5,7,8,10,6,16,17,18,19,20,12,15,26,21,23,11,9,24,25,22}, lv = {50,50,50,50,50,50,50,50,50,50,50,50,50,50,50,50,50,50,51,51,52,52,52,52,52,52} } } }
