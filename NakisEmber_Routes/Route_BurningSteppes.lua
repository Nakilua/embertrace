-- Made by route/build_route.py from questdb. Do not edit by hand.
-- Planned from the quest database and checked by a program. Steps marked guess are not confirmed yet.
local _, NR = ...
-- Horde routes only: a character of the other side never loads them (saves memory).
if UnitFactionGroup and UnitFactionGroup("player") == "Alliance" then return end
NR.routes = NR.routes or {}
NR.routes["burningsteppes-horde"] = { zone = 1428, name = "Burning Steppes", faction = "H", steps = {
	{ k = "note", q = nil, pos = nil, lv = 50, text = "Pick up Dreadmaul Rock at Kargath in Badlands on the way: Krom'Grul here follows it." },
	{ k = "accept", q = 4726, pos = {1428,65.2,23.8}, lv = 50, text = "Accept Broodling Essence from Tinkee Steamboil", npc = 10267, min = 50, ql = 52, after = {4808}, w = 510000200090 },
	{ k = "accept", q = 4296, pos = {1428,65.2,23.8}, lv = 50, text = "Accept Tablet of the Seven from Maxwort Uberglint", npc = 9536, min = 50, ql = 50, w = 235000000030 },
	{ k = "do", q = 4296, pos = {1428,54.1,40.8}, lv = 50, text = "Tablet of the Seven: Tablet Transcript, Tablet of the Seven", work = "collect" },
	{ k = "do", q = 4726, pos = {1428,86.7,31.2}, lv = 50, text = "Broodling Essence: Broodling Essence", work = "collect" },
	{ k = "turnin", q = 4296, pos = {1428,65.2,24.1}, lv = 50, text = "Turn in Tablet of the Seven to Maxwort Uberglint", tnpc = 9536 },
	{ k = "turnin", q = 4726, pos = {1428,65.2,24.0}, lv = 50, text = "Turn in Broodling Essence to Tinkee Steamboil", tnpc = 10267 },
	{ k = "accept", q = 4808, pos = {1428,65.2,23.8}, lv = 50, text = "Accept Felnok Steelspring from Tinkee Steamboil", npc = 10267, min = 50, ql = 54, after = {4809}, pre = {4726}, w = 270000000000, pace = 3, cut = "pays about half of this zone's usual XP for its time" },
	{ k = "note", q = nil, pos = nil, lv = 50, text = "Keep Felnok Steelspring in your log: you hand it in at Everlook, in Winterspring.", only = {[3] = true} },
	{ k = "accept", q = 3821, pos = {1418,3.4,48.0}, lv = 50, text = "Accept Dreadmaul Rock from Thal'trak Proudtusk", npc = 9082, min = 48, ql = 52, after = {3822}, w = 510000000000 },
	{ k = "turnin", q = 4808, pos = {1452,61.6,38.6}, lv = 50, text = "Turn in Felnok Steelspring to Felnok Steelspring", tnpc = 10468 },
	{ k = "turnin", q = 3821, pos = {1428,80.0,45.4}, lv = 50, text = "Turn in Dreadmaul Rock to Sha'ni Proudtusk", tnpc = 9136 },
	{ k = "accept", q = 3822, pos = {1428,79.8,45.4}, lv = 50, text = "Accept Krom'Grul from Sha'ni Proudtusk", npc = 9136, min = 48, ql = 53, pre = {3821}, w = 525000100030 },
	{ k = "do", q = 3822, pos = {1428,79.7,47.4}, lv = 50, text = "Krom'Grul: Sha'ni's Nose-Ring", work = "collect" },
	{ k = "turnin", q = 3822, pos = {1418,3.5,48.0}, lv = 50, text = "Turn in Krom'Grul to Thal'trak Proudtusk", tnpc = 9082 },
}, paces = { [1] = { o = {3,1,2,5,7,4,6,8,11,10,12,13,14,15}, lv = {50,50,50,50,50,50,50,50,50,50,50,50,50,50} }, [2] = { o = {1,3,2,4,5,6,7,8,11,10,12,13,14,15}, lv = {50,50,50,50,50,50,50,50,50,50,50,50,50,50} } } }
