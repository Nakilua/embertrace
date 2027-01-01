-- Made by route/build_sixty.py from questdb. Do not edit by hand.
-- The goals of the Level 60 page and the card at 60 (Sixty.lua, Page.lua), in the order the card picks them.
local NR = _G.EmbertraceSixtyHost
if not NR then return end
NR.sixtyGoals = {
	{ key = "riding", shelf = "start", name = "Fast riding", full = "Journeyman Riding", about = "Lets you ride the fast mounts. Your riding trainer teaches it.", kind = "ride", main = true, skip = { 2, 9 } },
	{ key = "mountpal", shelf = "start", name = "Your paladin mount", about = "The quest for your class mount. You get the fast riding skill with it.", kind = "chain", A = { 7638, 7637, 7639, 7640, 7641, 7642, 7648, 7643, 7644, 7646, 7647 }, H = { 97174, 97175, 97177, 97176, 97178, 97179, 97180, 97182, 97183, 97184, 97185 }, parts = { A = { 11 }, H = { 1, 3, 3, 4 } }, after = { A = {  }, H = { [2] = { 1 }, [3] = { 1 }, [4] = { 4, 7 } } }, classes = { 2 }, main = true, spell = 33391 },
	{ key = "mountlock", shelf = "start", name = "Your warlock mount", about = "The quest for your class mount. You get the fast riding skill with it.", kind = "chain", steps = { 7562, 7563, 7564, 7626, 7627, 7628, 7630, 7623, 7624, 7625, 7629, 7631 }, parts = { 3, 1, 1, 1, 1, 4, 1 }, after = { [2] = { 3 }, [3] = { 3 }, [4] = { 3 }, [5] = { 4, 5, 6 }, [6] = { 3 }, [7] = { 7, 11 } }, classes = { 9 }, main = true, spell = 33391 },
	{ key = "epic", shelf = "start", name = "Your epic mount", about = "Once you know Journeyman Riding, the mount seller next to your riding trainer has a quest for you.", kind = "epic", main = true, skip = { 2, 9 }, byRace = { [1] = 99213, [2] = 99215, [3] = 99210, [4] = 99214, [5] = 99211, [6] = 99217, [7] = 99212, [8] = 99218, [95] = 99216, [96] = 99216 } },
	{ key = "class1", shelf = "start", name = "Class quests at 60", about = "Quests only your class gets: the Sunken Temple, the Dire Maul library and more.", kind = "chain", steps = { 8417, 8423, 8424, 8425, 7499, 84124 }, classes = { 1 }, main = true, aim = "dungeon", parts = { 4, 1, 1 } },
	{ key = "class2", shelf = "start", name = "Class quests at 60", about = "Quests only your class gets: the Sunken Temple, the Dire Maul library and more.", kind = "chain", A = { 8415, 8414, 8416, 8418, 7501, 84318, 84319, 84330, 84414, 84332 }, H = { 93030, 99187, 7501, 84318, 84319, 84330, 84414, 84332 }, classes = { 2 }, main = true, aim = "dungeon", parts = { A = { 4, 1, 5 }, H = { 2, 1, 5 } } },
	{ key = "class3", shelf = "start", name = "Class quests at 60", about = "Your class quests in the Sunken Temple and the Dire Maul library.", kind = "chain", steps = { 8151, 8153, 8231, 8232, 7503 }, classes = { 3 }, main = true, aim = "dungeon", parts = { 4, 1 } },
	{ key = "class4", shelf = "start", name = "Class quests at 60", about = "Your class quests in the Sunken Temple and the Dire Maul library.", kind = "chain", steps = { 8233, 8234, 8235, 8236, 7498 }, classes = { 4 }, main = true, aim = "dungeon", parts = { 4, 1 } },
	{ key = "class5", shelf = "start", name = "Class quests at 60", about = "Your class quests in the Sunken Temple and the Dire Maul library.", kind = "chain", steps = { 8254, 8255, 8256, 8257, 7504 }, classes = { 5 }, main = true, aim = "dungeon", parts = { 4, 1 } },
	{ key = "class7", shelf = "start", name = "Class quests at 60", about = "Quests only your class gets: the Sunken Temple, the Dire Maul library and more.", kind = "chain", A = { 8411, 8412, 8413, 7505, 97168, 97169 }, H = { 8410, 8412, 8413, 7505, 7667, { 8258, 7668 } }, classes = { 7 }, main = true, aim = "dungeon", parts = { 3, 1, 2 } },
	{ key = "class8", shelf = "start", name = "Class quests at 60", about = "Quests only your class gets: the Sunken Temple, the Dire Maul library and more.", kind = "chain", steps = { 8250, 8251, 8252, 8253, { 90789, 9362 }, 9364, 7463, 7500 }, classes = { 8 }, main = true, aim = "dungeon", parts = { 4, 1, 1, 1, 1 } },
	{ key = "class9", shelf = "start", name = "Class quests at 60", about = "Quests only your class gets: the Sunken Temple, the Dire Maul library and more.", kind = "chain", steps = { { 8420, 8419 }, 8421, 8422, 7601, 7602, 7603, 7581, 7582, 7583, 7502 }, classes = { 9 }, main = true, aim = "dungeon", parts = { 3, 3, 3, 1 } },
	{ key = "class11", shelf = "start", name = "Class quests at 60", about = "Your class quests in the Sunken Temple and the Dire Maul library.", kind = "chain", steps = { 9063, 9052, 9051, 9053, 7506 }, classes = { 11 }, main = true, aim = "dungeon", parts = { 4, 1 } },
	{ key = "brd", shelf = "keys", name = "Shadowforge Key", about = "Opens the inner doors of Blackrock Depths.", kind = "chain", steps = { 3801, 3802 }, item = 11000, main = true, aim = "dungeon" },
	{ key = "ubrs", shelf = "keys", name = "Upper Blackrock key", about = "Two quests with the same name. The second one gives you the key. One key per group is enough.", kind = "chain", full = "Upper Blackrock Spire key", steps = { 4742, 4743 }, item = 12344, main = true, aim = "dungeon" },
	{ key = "scholo", shelf = "keys", name = "Scholomance key", about = "The Skeleton Key lets you into Scholomance.", kind = "chain", A = { { 5066, 5090, 5091 }, 5092, 5097, 5533, 5537, 5538, 5801, 5803, 5505 }, H = { { 5093, 5094, 5095 }, 5096, 5098, 838, 964, 5514, 5802, 5804, 5511 }, item = 13704, main = true, aim = "dungeon" },
	{ key = "crescent", shelf = "keys", name = "Crescent Key", about = "Opens the north and west wings of Dire Maul. Pusillin has it, in the east wing.", kind = "own", item = 18249, from = { "Pusillin", "Dire Maul" }, page = "dungeons", focus = "Dire Maul", aim = "dungeon", main = true },
	{ key = "stratkey", shelf = "keys", name = "Key to the City", about = "The master key to the gates of Stratholme.", kind = "own", item = 12382, from = { "Magistrate Barthilas", "Stratholme" }, page = "dungeons", focus = "Stratholme", aim = "dungeon" },
	{ key = "onyxia", shelf = "raids", name = "Onyxia attunement", about = "You need the Drakefire Amulet to get into Onyxia's Lair. The quests for it take you through the Blackrock dungeons.", kind = "chain", A = { 4182, 4183, 4184, 4185, 4186, 4223, 4224, 4241, 4242, 4264, 4282, 4322, 6402, { 6403, 99435 }, 6501, 6502 }, H = { 4903, 4941, 4974, 6566, 6567, 6568, 6569, 6570, 6582, 6583, 6584, 6585, 6601, 6602 }, parts = { A = { 16 }, H = { 8, 1, 1, 1, 3 } }, after = { A = {  }, H = { [2] = { 8 }, [3] = { 8 }, [4] = { 8 }, [5] = { 9, 10, 11 } } }, item = 16309, done = { A = { 6502 }, H = { 6602 } }, main = true, aim = "raid" },
	{ key = "raidset", shelf = "raids", name = "Your raid set", about = "Each piece costs a token from a raid boss and some dungeon items. Loren Ravenlock in Mount Hyjal makes the trade.", kind = "set", main = true, aim = "raid" },
	{ key = "onyhead", shelf = "raids", name = "Onyxia's head", about = "One player in the raid can loot her head. Hand it in for a ring, a necklace or a trinket.", kind = "chain", A = { 7495, 7496 }, H = { 7490, 7491 }, aim = "raid" },
	{ key = "brooch", shelf = "raids", name = "Wardens' brooch", about = "It lets you into the prison inside The Barrow Deeps.", kind = "chain", full = "Brooch of the Wardens", steps = { 96265, 96266, 97252 }, item = 277136, main = true, aim = "raid" },
	{ key = "summit", shelf = "raids", name = "Hyjal raid quests", about = "Jereman has three quests for you inside Hyjal Summit. Each one gives you reputation with the Guardians of Hyjal.", kind = "chain", full = "Hyjal Summit quests", steps = { 93314, 99600, 99602 }, main = true, aim = "raid" },
	{ key = "armor", shelf = "gear", name = "Dungeon armor", about = "A long quest chain. You trade your dungeon armor set for a better one, piece by piece.", kind = "chain", A = { { 84147, 84148, 84149, 84150, 84151, 84152, 84153, 84154, 97447, 8905, 8906, 8907, 8908, 8909, 8910, 8911, 8912 }, 8922, 8921, 8924, 8925, 8928, 8977, { 84163, 84164, 84165, 84166, 84167, 84168, 84169, 84170, 97448, 8926, 8931, 8932, 8933, 8934, 8935, 8936, 8937 }, 8929, 8945, 8946, 8947, 8948, 8949, 8950, 9015, { 84179, 84180, 84181, 84182, 84183, 84184, 84185, 84186, 97449, 8951, 8952, 8953, 8954, 8955, 8956, 8958, 8959 }, 8960, 8961, { 8962, 8963, 8964, 8965 }, { 8966, 8967, 8968, 8969 }, 8970, { 8985, 8986, 8987, 8988 }, { 8989, 8990, 8991, 8992 }, 8994, 8995, 8996, 8997, { 84195, 84196, 84197, 84198, 84199, 84200, 84201, 84202, 97450 } }, H = { { 84155, 84156, 84157, 84158, 84159, 84160, 84161, 84162, 97411, 8913, 8914, 8915, 8916, 8917, 8918, 8919, 8920 }, 8923, 8921, 8924, 8925, 8928, 8978, { 84171, 84172, 84173, 84174, 84175, 84176, 84177, 84178, 97412, 8927, 8938, 8939, 8940, 8941, 8942, 8943, 8944 }, 8930, 8945, 8946, 8947, 8948, 8949, 8950, 9015, { 84187, 84188, 84189, 84190, 84191, 84192, 84193, 84194, 97413, 8957, 9016, 9017, 9018, 9019, 9020, 9021, 9022 }, 9032, 8961, { 8962, 8963, 8964, 8965 }, { 8966, 8967, 8968, 8969 }, 8970, { 8985, 8986, 8987, 8988 }, { 8989, 8990, 8991, 8992 }, 8994, 8995, 8996, 8998, { 84203, 84204, 84205, 84206, 84207, 84208, 84209, 84210, 97414 } }, done = { A = { 84195, 84196, 84197, 84198, 84199, 84200, 84201, 84202, 97450 }, H = { 84203, 84204, 84205, 84206, 84207, 84208, 84209, 84210, 97414 } }, line = true, aim = "set" },
	{ key = "quelserrar", shelf = "gear", name = "Quel'Serrar", about = "A sword for warriors and paladins. It takes Onyxia to forge it.", kind = "chain", steps = { 7507, 7508, 7509 }, classes = { 1, 2 }, aim = "raid" },
	{ key = "silithus", shelf = "gear", name = "Silithus quests", about = "Two quest chains. One ends with gear for your class, the other with gloves or a necklace. Both give Cenarion Circle reputation.", kind = "chain", steps = { 8304, 8306, 8309, 8310, 8314, 8315, { 8316, 8376, 8377, 8378, 8379, 8380, 8381, 8382 }, 8320, 8321 }, parts = { 7, 2 } },
	{ key = "rings", shelf = "gear", name = "The Watchers' ring", about = "Bring 8 Enchanted Thorium Bars and pick one of four rings. The Watchers make it better at Honored, Revered and Exalted.", kind = "chain", steps = { 97235, 97266 } },
	{ key = "mantles", shelf = "gear", name = "Shoulder enchants", about = "The Argent Dawn sells them for Valor Tokens. At Revered they protect you from one kind of magic, at Exalted from all of them.", kind = "chain", steps = { { 5513, 5507, 5504 }, { 5517, 5521, 5524 } } },
	{ key = "craftsmith", shelf = "gear", name = "Raid armor recipes", about = "Recipes from the Guardians of Hyjal, for blacksmiths, leatherworkers and tailors at 300. You pick which piece you learn.", kind = "chain", steps = { 96351, 96344, 96366 }, skills = { [164] = 300, [165] = 300, [197] = 300 } },
	{ key = "craftalch", shelf = "gear", name = "Raid flasks", about = "Recipes from the Guardians of Hyjal, for alchemists at 300.", kind = "chain", steps = { 96404 }, skills = { [171] = 300 } },
	{ key = "craftengi", shelf = "gear", name = "Raid ammunition", about = "Recipes from the Guardians of Hyjal, for engineers at 300.", kind = "chain", steps = { 96414, 96415 }, skills = { [202] = 300 } },
	{ key = "craftench", shelf = "gear", name = "Raid enchants", about = "Recipes from the Guardians of Hyjal, for enchanters at 300.", kind = "chain", steps = { 96422 }, skills = { [333] = 300 } },
	{ key = "coins", shelf = "today", name = "Dungeon coins", about = "The bosses in level 60 dungeons give you Tarnished Undermine Reals, once a day each. Pix Xizzix in Booty Bay sells gear for them.", kind = "coins", week = true, aim = "dungeon" },
	{ key = "cool", shelf = "today", name = "Profession cooldowns", about = "The things you can only make once a day or less often.", kind = "cool", spells = { 17187, 1317279, 18560, 17559, 17560, 17561, 17562, 17563, 17564, 17565, 17566, 1225469 }, week = true },
	{ key = "demand", shelf = "week", name = "In Demand", about = "A weekly quest from Pix Xizzix in Booty Bay. Bring what dungeon bosses drop. It disappears at the weekly reset, so hand it in before then.", kind = "weekly", ids = { 96075, 96076, 96087, 96088 }, week = true },
	{ key = "ony-raid", shelf = "week", name = "Onyxia's Lair", about = "A 40 player raid in Dustwallow Marsh. It resets each week. Keep the Drakefire Amulet in your bags. You don't have to wear it.", kind = "lock", map = 249, week = true, aim = "raid", need = "onyxia" },
	{ key = "hyjal-raid", shelf = "week", name = "Hyjal Summit", about = "A 20 player raid with 13 bosses, by the World Tree in Mount Hyjal. It resets each week.", kind = "lock", map = 2981, week = true, aim = "raid" },
	{ key = "barrow-raid", shelf = "week", name = "The Barrow Deeps", about = "A 10 player raid under Mount Hyjal. You can walk in from Mount Hyjal, Winterspring or Blackmaw Hold. It resets each week. The Brooch of the Wardens lets you into the prison inside it.", kind = "lock", map = 3052, week = true, aim = "raid" },
	{ key = "fish", shelf = "week", name = "Fishing contest", about = "Every Sunday in Stranglethorn Vale. Bring 40 Speckled Tastyfish to Riggle Bassbait in Booty Bay.", kind = "weekly", ids = { 8193 }, day = 1 },
	{ key = "honor", shelf = "pvp", name = "Field of Honor", about = "Ten PvP quests from Wizzik Dustfizz in Gadgetzan, a new one each week. They give Honor and Rank Points. You can still do the weeks you missed.", kind = "chain", steps = { 96912, 96913, 96914, 96915, 96916, 96917, 96918, 96919, 96920, 96921 }, each = true },
	{ key = "honorgear", shelf = "pvp", name = "Honor gear", about = "Blue armor for your class and epic weapons. You buy them with Honor and battleground marks.", kind = "honor" },
	{ key = "alterac", shelf = "pvp", name = "Alterac rewards", about = "A trinket that gets better as your reputation goes up, and a weapon you pick when you win.", kind = "chain", full = "Alterac Valley rewards", A = { 7162, 7168, 7169, 7170, 7171, 7172, 7141, 8271 }, H = { 7161, 7163, 7164, 7165, 7166, 7167, 7142, 8272 }, parts = { 6, 2 } },
	{ key = "firsts", shelf = "pvp", name = "Battleground quests", about = "The quests you can do once in each battleground: take graveyards, towers, mines and bases.", kind = "chain", A = { 7081, 7102, 7122, { 8105, 8166, 8167, 8168 }, 8114, 8115, 98905, 98918 }, H = { 7082, 7101, 7124, { 8120, 8169, 8170, 8171 }, 8121, 8122, 98908, 98919 }, each = true, parts = { 1, 1, 1, 3, 1, 1 } },
	{ key = "watchers", shelf = "rep", name = "The Watchers", about = "An Unsullied Owl Statuette from The Barrow Deeps gives you 1,500 reputation. At Honored you can buy their Intricate Filigree for 180 gold, at Exalted a night saber to ride for 200.", kind = "rep", faction = 2819, want = 8, steps = { 97267 }, each = true },
	{ key = "hyjal", shelf = "rep", name = "Guardians of Hyjal", about = "You earn it in Mount Hyjal and its raid. Crafters get recipes at Friendly. At Revered you can buy the Rousing Seed Pod.", kind = "rep", faction = 2765, want = 7, steps = { 96321, 96131, 92612, 96209, 95006, 93773, 96930, 96931, 96939, 92317, 96964, 92335, 92171, 92500, 90647, 92169, 92833, 93521, 93848, 99670, 93314, 99600, 99602 }, parts = { 6, 4, 2, 2, 3, 1, 1, 1, 3 }, after = { [2] = { 6 }, [3] = { 8 }, [4] = { 6 }, [5] = { 10, 12, 14 }, [6] = { 16 }, [7] = { 17 }, [8] = { 17 } } },
	{ key = "barkskin", shelf = "rep", name = "Barkskin Burrow", about = "Kill Deadwood furbolgs in Mount Hyjal and bring their beads to Brerufa. You can buy a bag at Honored and a trinket at Exalted.", kind = "rep", faction = 2747, want = 8, hand = {
		{ q = { 93925 }, pays = 150, first = { 93952 }, items = { 263439, 8 }, how = "Kill Deadwood furbolgs in Mount Hyjal" } } },
	{ key = "argent", shelf = "rep", name = "Argent Dawn", about = "Kill the undead in the Plaguelands and hand in what they drop.", kind = "rep", faction = 529, want = 6, hand = {
		{ q = { 5402, 5510 }, pays = 25, side = "A", first = { { 5401, 5503 } }, items = { 12840, 20 }, how = "Farm undead in the Plaguelands" },
		{ q = { 5408, 5510 }, pays = 25, side = "H", first = { { 5405, 5503 } }, items = { 12840, 20 }, how = "Farm undead in the Plaguelands" },
		{ q = { 5403, 5509 }, pays = 25, side = "A", first = { { 5401, 5503 } }, items = { 12841, 10 }, how = "Farm undead in the Plaguelands" },
		{ q = { 5407, 5509 }, pays = 25, side = "H", first = { { 5405, 5503 } }, items = { 12841, 10 }, how = "Farm undead in the Plaguelands" },
		{ q = { 5404, 5508 }, pays = 25, side = "A", first = { { 5401, 5503 } }, items = { 12843, 1 }, how = "Farm undead in the Plaguelands" },
		{ q = { 5406, 5508 }, pays = 25, side = "H", first = { { 5405, 5503 } }, items = { 12843, 1 }, how = "Farm undead in the Plaguelands" },
		{ q = { 5582 }, pays = 50, first = { 5529 }, items = { 13920, 1 }, how = "Kill Plagued Hatchlings in Scholomance" },
		{ q = { 5218 }, pays = 25, side = "A", first = { 5092, 5215, 5216, 5217 }, items = { 13357, 6, 13320, 1, 14047, 4 }, how = "Kill skeletons in the Western Plaguelands" },
		{ q = { 5218 }, pays = 25, side = "H", first = { 5096, 5228, 5229, 5230 }, items = { 13357, 6, 13320, 1, 14047, 4 }, how = "Kill skeletons in the Western Plaguelands" },
		{ q = { 5221 }, pays = 25, side = "A", first = { 5092, 5215, 5216, 5217, 5219, 5220 }, items = { 13356, 5, 13320, 1, 14047, 4 }, how = "Kill ghouls in the Western Plaguelands" },
		{ q = { 5221 }, pays = 25, side = "H", first = { 5096, 5228, 5229, 5230, 5231, 5232 }, items = { 13356, 5, 13320, 1, 14047, 4 }, how = "Kill ghouls in the Western Plaguelands" },
		{ q = { 5224 }, pays = 25, side = "A", first = { 5092, 5215, 5216, 5217, 5219, 5220, 5222, 5223 }, items = { 13356, 5, 13320, 1, 14047, 4 }, how = "Kill ghouls in the Western Plaguelands" },
		{ q = { 5224 }, pays = 25, side = "H", first = { 5096, 5228, 5229, 5230, 5231, 5232, 5233, 5234 }, items = { 13356, 5, 13320, 1, 14047, 4 }, how = "Kill ghouls in the Western Plaguelands" } } },
	{ key = "timbermaw", shelf = "rep", name = "Timbermaw Hold", about = "Friendly furbolgs between Felwood and Winterspring. Kill the other tribes and hand in their feathers, beads and pouches.", kind = "rep", faction = 576, want = 6, hand = {
		{ q = { 96246 }, pays = 100, first = { 97327 }, items = { 273050, 5 }, how = "Kill Blackmaw furbolgs in Azshara" },
		{ q = { 86747 }, pays = 100, first = { 86746 }, items = { 235256, 5 }, how = "Kill Legashi satyrs in Azshara" },
		{ q = { 8466 }, pays = 50, first = { 8460 }, items = { 21377, 5 }, how = "Kill Deadwood furbolgs in Felwood" },
		{ q = { 8467 }, pays = 50, first = { 8461 }, items = { 21377, 5 }, how = "Kill Deadwood furbolgs in Felwood" },
		{ q = { 8469 }, pays = 50, first = { 8464 }, items = { 21383, 5 }, how = "Kill Winterfall furbolgs in Winterspring" } } },
	{ key = "cenarion", shelf = "rep", name = "Cenarion Circle", about = "The druids in Silithus. Their quests take you about a third of the way to Honored. They have no repeatable hand-ins yet.", kind = "rep", faction = 609, want = 6, A = { { 1015, 1019, 1047 }, 6761, 6762, 1124, 1125, 1126, 6844, 6845, 1185, 8275, 8280, 8281, 8277, 8278, 8282, 8284, 8285, 8279, 8287, 8283, 8318, 8304, 8306, 8309, 8310, 8314, 8315, { 8316, 8376, 8377, 8378, 8379, 8380, 8381, 8382 }, 8320, 8321, 4984, 4985, 5527, 5526 }, H = { { 1000, 1004, 1018 }, 1123, 1124, 1125, 1126, 6844, 6845, 1185, 8276, 8280, 8281, 8277, 8278, 8282, 8284, 8285, 8279, 8287, 8283, 8318, 8304, 8306, 8309, 8310, 8314, 8315, { 8316, 8376, 8377, 8378, 8379, 8380, 8381, 8382 }, 8320, 8321, 4984, 4985, 5527, 5526 }, parts = { A = { 9, 3, 3, 4, 1, 1, 1, 1, 1, 1, 3, 2, 2, 2 }, H = { 8, 3, 3, 4, 1, 1, 1, 1, 1, 1, 3, 2, 2, 2 } }, after = { A = { [8] = { 22 }, [9] = { 22 }, [10] = { 22 }, [11] = { 24, 25 } }, H = { [8] = { 21 }, [9] = { 21 }, [10] = { 21 }, [11] = { 23, 24 } } } },
	{ key = "thorium", shelf = "rep", name = "Thorium Brotherhood", about = "The dwarves in Searing Gorge. You earn it with their quests there. They have no repeatable hand-ins yet.", kind = "rep", faction = 59, want = 6, steps = { 7722, 7723, 7724, 7727, 7701, 7728, 7729 }, each = true },
	{ key = "wintersaber", shelf = "rep", name = "Wintersaber Trainers", about = "Rivern Frostwind, up on a rock in Winterspring, has quests you can do over and over.", kind = "rep", faction = 589, want = 8, side = "A", hand = {
		{ q = { 4970 }, pays = 50, lo = 0, items = { 12622, 5, 12623, 5 }, how = "Hunt in Winterspring" },
		{ q = { 5201 }, lo = 1500 },
		{ q = { 5981 }, lo = 9000 } } },
	{ key = "ravasaur", shelf = "rep", name = "Ravasaur Trainers", about = "Mor'vek in Un'Goro Crater has quests you can do over and over. At Exalted he sells the Venomhide Ravasaur.", kind = "rep", faction = 630, want = 8, side = "H", hand = {
		{ q = { 94399 }, pays = 50, items = { 264360, 5, 264361, 5 }, how = "Hunt in Un'Goro Crater" },
		{ q = { 94400 }, pays = 50, lo = 1500 } } },
	{ key = "durotar", shelf = "rep", name = "Durotar Supply", about = "Start with Craftsman's Writs, they give the most reputation. Each one asks for something crafted and counts once. You can buy recipes and enchants, and the Pack Kodo at Exalted.", kind = "rep", faction = 2587, want = 8, full = "Durotar Supply and Logistics", side = "H", farm = "Hand in Craftsman's Writs, each asks for one crafted item", hand = {
		{ q = { 93862 }, pays = 50, lo = 3000, items = { 262917, 1 } } } },
	{ key = "commerce", shelf = "rep", name = "Azeroth Commerce", about = "Start with Craftsman's Writs, they give the most reputation. Each one asks for something crafted and counts once. You can buy recipes and enchants, and the Pack Kodo at Exalted.", kind = "rep", faction = 2586, want = 8, full = "Azeroth Commerce Authority", side = "A", farm = "Hand in Craftsman's Writs, each asks for one crafted item", hand = {
		{ q = { 93862 }, pays = 50, lo = 3000, items = { 262917, 1 } } } },
	{ key = "shendralar", shelf = "rep", name = "Shen'dralar", about = "The elves in the Dire Maul library. Bring them a libram and the things that go with it.", kind = "rep", faction = 809, want = 8, hand = {
		{ q = { 7483 }, pays = 200, side = "A", first = { 7482 }, items = { 18332, 1, 18335, 1, 14344, 2, 12938, 2 }, how = "Get a Libram of Rapidity in Dire Maul", what = "it and its materials" },
		{ q = { 7483 }, pays = 200, side = "H", first = { 7481 }, items = { 18332, 1, 18335, 1, 14344, 2, 12938, 2 }, how = "Get a Libram of Rapidity in Dire Maul", what = "it and its materials" },
		{ q = { 7484 }, pays = 200, side = "A", first = { 7482 }, items = { 18333, 1, 18335, 1, 14344, 4, 12753, 2 }, how = "Get a Libram of Focus in Dire Maul", what = "it and its materials" },
		{ q = { 7484 }, pays = 200, side = "H", first = { 7481 }, items = { 18333, 1, 18335, 1, 14344, 4, 12753, 2 }, how = "Get a Libram of Focus in Dire Maul", what = "it and its materials" },
		{ q = { 7485 }, pays = 200, side = "A", first = { 7482 }, items = { 18334, 1, 18335, 1, 14344, 2, 12735, 1 }, how = "Get a Libram of Protection in Dire Maul", what = "it and its materials" },
		{ q = { 7485 }, pays = 200, side = "H", first = { 7481 }, items = { 18334, 1, 18335, 1, 14344, 2, 12735, 1 }, how = "Get a Libram of Protection in Dire Maul", what = "it and its materials" },
		{ q = { 98685 }, pays = 200, side = "A", first = { 7482 }, items = { 282712, 1, 18335, 1, 14344, 2, 12363, 1 }, how = "Get a Libram of Binding in Dire Maul", what = "it and its materials" },
		{ q = { 98685 }, pays = 200, side = "H", first = { 7481 }, items = { 282712, 1, 18335, 1, 14344, 2, 12363, 1 }, how = "Get a Libram of Binding in Dire Maul", what = "it and its materials" } } },
	{ key = "ravenholdt", shelf = "rep", name = "Ravenholdt", about = "The rogues at Ravenholdt Manor. They want Heavy Junkboxes, which rogues pick from pockets.", kind = "rep", faction = 349, want = 8, hand = {
		{ q = { 8249, 98529 }, pays = 50, items = { 16885, 5 }, how = "Pick pockets" },
		{ q = { 6701 }, pays = 100, hi = 3000, classes = { 4 }, first = { 6681 }, items = { 17124, 1 }, how = "Kill the Syndicate in the Alterac Mountains" } } },
	{ key = "orgrimmar", shelf = "city", name = "Orgrimmar", about = "Hand in cloth for reputation: each kind once, then 20 Runecloth at a time, as often as you like.", kind = "rep", faction = 76, want = 8, side = "H", hand = {
		{ q = { 7832 }, pays = 50, first = { 7826, 7827, 7831, 7824 }, items = { 14047, 20 } } } },
	{ key = "trolls", shelf = "city", name = "Darkspear Trolls", about = "Hand in cloth for reputation: each kind once, then 20 Runecloth at a time, as often as you like.", kind = "rep", faction = 530, want = 8, side = "H", hand = {
		{ q = { 7837 }, pays = 50, first = { 7833, 7834, 7835, 7836 }, items = { 14047, 20 } } } },
	{ key = "thunderbluff", shelf = "city", name = "Thunder Bluff", about = "Hand in cloth for reputation: each kind once, then 20 Runecloth at a time, as often as you like.", kind = "rep", faction = 81, want = 8, side = "H", hand = {
		{ q = { 7825 }, pays = 50, first = { 7820, 7821, 7822, 7823 }, items = { 14047, 20 } } } },
	{ key = "undercity", shelf = "city", name = "Undercity", about = "Hand in cloth for reputation: each kind once, then 20 Runecloth at a time, as often as you like.", kind = "rep", faction = 68, want = 8, side = "H", hand = {
		{ q = { 7819 }, pays = 50, first = { 7813, 7814, 7817, 7818 }, items = { 14047, 20 } } } },
	{ key = "windshapers", shelf = "city", name = "Windshapers", about = "Hand in cloth for reputation: each kind once, then 20 Runecloth at a time, as often as you like.", kind = "rep", faction = 2778, want = 8, side = "H", hand = {
		{ q = { 99200 }, pays = 50, first = { 99196, 99197, 99198, 99199 }, items = { 14047, 20 } } } },
	{ key = "stormwind", shelf = "city", name = "Stormwind", about = "Hand in cloth for reputation: each kind once, then 20 Runecloth at a time, as often as you like.", kind = "rep", faction = 72, want = 8, side = "A", hand = {
		{ q = { 7796 }, pays = 50, first = { 7791, 7793, 7794, 7795 }, items = { 14047, 20 } } } },
	{ key = "ironforge", shelf = "city", name = "Ironforge", about = "Hand in cloth for reputation: each kind once, then 20 Runecloth at a time, as often as you like.", kind = "rep", faction = 47, want = 8, side = "A", hand = {
		{ q = { 7806 }, pays = 50, first = { 7802, 7803, 7804, 7805 }, items = { 14047, 20 } } } },
	{ key = "darnassus", shelf = "city", name = "Darnassus", about = "Hand in cloth for reputation: each kind once, then 20 Runecloth at a time, as often as you like.", kind = "rep", faction = 69, want = 8, side = "A", hand = {
		{ q = { 7801 }, pays = 50, first = { 7792, 7798, 7799, 7800 }, items = { 14047, 20 } } } },
	{ key = "gnomeregan", shelf = "city", name = "Gnomeregan Exiles", about = "Hand in cloth for reputation: each kind once, then 20 Runecloth at a time, as often as you like.", kind = "rep", faction = 54, want = 8, side = "A", hand = {
		{ q = { 7812 }, pays = 50, first = { 7807, 7808, 7809, 7811 }, items = { 14047, 20 } } } },
	{ key = "highorder", shelf = "city", name = "High Order", about = "Hand in cloth for reputation: each kind once, then 20 Runecloth at a time, as often as you like.", kind = "rep", faction = 2779, want = 8, side = "A", hand = {
		{ q = { 99195 }, pays = 50, first = { 99191, 99192, 99193, 99194 }, items = { 14047, 20 } } } },
	{ key = "darkspear", shelf = "pvp", name = "Darkspear Raiders", about = "You earn it in the Darkspear Islands battleground.", kind = "rep", faction = 2798, want = 8, side = "H", hand = {
		{ q = { 98894 }, pays = 100, first = { { 98893, 98891, 98889, 98887 } }, items = { 274895, 3 }, how = "Play the Darkspear Islands" },
		{ q = { 8388 }, pays = 100, first = { 8367 }, items = { 20558, 3, 20559, 3, 20560, 3, 274895, 3 }, how = "Play all four battlegrounds", what = "3 Marks of Honor from each" } } },
	{ key = "theramore", shelf = "pvp", name = "Theramore Force", about = "You earn it in the Darkspear Islands battleground.", kind = "rep", faction = 2799, want = 8, full = "Theramore Expeditionary Force", side = "A", hand = {
		{ q = { 98902 }, pays = 100, first = { { 98901, 98899, 98897, 98895 } }, items = { 274895, 3 }, how = "Play the Darkspear Islands" },
		{ q = { 8385 }, pays = 100, first = { 8371 }, items = { 20558, 3, 20559, 3, 20560, 3, 274895, 3 }, how = "Play all four battlegrounds", what = "3 Marks of Honor from each" } } },
	{ key = "frostwolf", shelf = "pvp", name = "Frostwolf Clan", about = "You earn it in Alterac Valley.", kind = "rep", faction = 729, want = 8, side = "H", hand = {
		{ q = { 8387 }, pays = 100, first = { 8369 }, items = { 20560, 3 }, how = "Play Alterac Valley" },
		{ q = { 8388 }, pays = 150, first = { 8367 }, items = { 20558, 3, 20559, 3, 20560, 3, 274895, 3 }, how = "Play all four battlegrounds", what = "3 Marks of Honor from each" } } },
	{ key = "stormpike", shelf = "pvp", name = "Stormpike Guard", about = "You earn it in Alterac Valley.", kind = "rep", faction = 730, want = 8, side = "A", hand = {
		{ q = { 8383 }, pays = 100, first = { 8375 }, items = { 20560, 3 }, how = "Play Alterac Valley" },
		{ q = { 8385 }, pays = 150, first = { 8371 }, items = { 20558, 3, 20559, 3, 20560, 3, 274895, 3 }, how = "Play all four battlegrounds", what = "3 Marks of Honor from each" } } },
	{ key = "warsong", shelf = "pvp", name = "Warsong Outriders", about = "You earn it in Warsong Gulch.", kind = "rep", faction = 889, want = 8, side = "H", hand = {
		{ q = { 8435 }, pays = 100, first = { { 8430, 8429, 8428, 8427, 8426, 8368 } }, items = { 20558, 3 }, how = "Play Warsong Gulch" },
		{ q = { 8388 }, pays = 100, first = { 8367 }, items = { 20558, 3, 20559, 3, 20560, 3, 274895, 3 }, how = "Play all four battlegrounds", what = "3 Marks of Honor from each" } } },
	{ key = "silverwing", shelf = "pvp", name = "Silverwing Sentinels", about = "You earn it in Warsong Gulch.", kind = "rep", faction = 890, want = 8, side = "A", hand = {
		{ q = { 8408 }, pays = 100, first = { { 8403, 8402, 8401, 8400, 8399, 8372 } }, items = { 20558, 3 }, how = "Play Warsong Gulch" },
		{ q = { 8385 }, pays = 100, first = { 8371 }, items = { 20558, 3, 20559, 3, 20560, 3, 274895, 3 }, how = "Play all four battlegrounds", what = "3 Marks of Honor from each" } } },
	{ key = "defilers", shelf = "pvp", name = "The Defilers", about = "You earn it in Arathi Basin.", kind = "rep", faction = 510, want = 8, side = "H", hand = {
		{ q = { 8443 }, pays = 100, first = { { 8439, 8438, 8437, 8436, 8370 } }, items = { 20559, 3 }, how = "Play Arathi Basin" },
		{ q = { 8388 }, pays = 100, first = { 8367 }, items = { 20558, 3, 20559, 3, 20560, 3, 274895, 3 }, how = "Play all four battlegrounds", what = "3 Marks of Honor from each" } } },
	{ key = "arathor", shelf = "pvp", name = "League of Arathor", about = "You earn it in Arathi Basin.", kind = "rep", faction = 509, want = 8, side = "A", hand = {
		{ q = { 8398 }, pays = 100, first = { { 8396, 8395, 8394, 8393, 8374 } }, items = { 20559, 3 }, how = "Play Arathi Basin" },
		{ q = { 8385 }, pays = 100, first = { 8371 }, items = { 20558, 3, 20559, 3, 20560, 3, 274895, 3 }, how = "Play all four battlegrounds", what = "3 Marks of Honor from each" } } },
	{ key = "best", shelf = "gear", name = "Gear to chase", about = "The best gear to get next for your class, and where it drops.", kind = "gear", page = "gear", main = true, aim = "gear" },
	{ key = "mounts", shelf = "more", name = "Mounts to chase", about = "Rare mounts you can get at 60, and where they come from.", kind = "mounts" },
	{ key = "dawn", shelf = "more", name = "The Dawn Waker", about = "A secret in 20 steps that no quest giver tells you about. One step takes five players, the last one a raid.", kind = "hunt", ids = { 93161, 97029, 98028, 6922, 98685 } },
	{ key = "legacy", shelf = "more", name = "Legacy challenges", about = "Each one gives your whole account a Legacy Point. Innkeeper Wiley in Ratchet has rewards for them, starting at 15 points.", kind = "legacy" },
	{ key = "dungeons", shelf = "gear", name = "Level 60 dungeons", about = "Every dungeon and its quests. Pick up the quests before you go in.", kind = "page", page = "dungeons", focus = "all" },
	{ key = "farm", shelf = "gear", name = "Farming", about = "Where things drop, and what is worth gathering.", kind = "page", page = "farm" },
	{ key = "profs", shelf = "more", name = "Professions", about = "Get your skills to 300 and use their cooldowns.", kind = "page", page = "profs" },
	{ key = "after", shelf = "more", name = "Cloth and totems", about = "Cloth for the cities, the Timbermaw totems and the Tanaris robot.", kind = "page", page = "dungeons", focus = "after" },
}
-- every quest of the goals, one a line, read when somebody looks at it (X.entry):
-- id|name|level needed|giver|map|x|y|taker|map|x|y|item that starts it (id=name)|which objective=which of the doors below; no taker: the giver again
NR.sixtyQuests = [[

838|Scholomance|55|High Executor Derrington|1420|83.1|68.9|Apothecary Dithers|1420|83.2|69.3
964|Skeletal Fragments|55|Apothecary Dithers|1420|83.3|69.2
1000|The New Frontier|54|Bluff Runner Windstrider|1456|41.4|54.2|Arch Druid Hamuul Runetotem|1456|78.4|28.7
1004|The New Frontier|54|Harbinger Balthazad|1458|70.2|35.6|Arch Druid Hamuul Runetotem|1456|78.4|28.7
1015|The New Frontier|54|Crier Goodman|1453|62.6|72.5|Arch Druid Fandral Staghelm|1457|34.7|9.1
1018|The New Frontier|54|Warcaller Gorlach|1454|46.6|64.6|Arch Druid Hamuul Runetotem|1456|78.4|28.7
1019|The New Frontier|54|Courier Hammerfall|1455|28.7|21.4|Arch Druid Fandral Staghelm|1457|34.7|9.1
1047|The New Frontier|54|Herald Moonstalker|1457|47.8|82.0|Arch Druid Fandral Staghelm|1457|34.7|9.1
1123|Rabine Saturna|54|Arch Druid Hamuul Runetotem|1456|78.4|28.4|Rabine Saturna|1450|51.7|45.0
1124|Wasteland|54|Rabine Saturna|1450|51.7|45.1|Layo Starstrike|1451|81.8|18.9
1125|The Spirits of Southwind|54|Layo Starstrike|1451|81.8|18.8
1126|Hive in the Tower|54|Layo Starstrike|1451|81.8|18.8
1185|Under the Chitin Was...|54|Umber|1450|44.9|35.6
3801|Dark Iron Legacy|48|Franclorn Forgewright|1428|29.0|28.9
3802|Dark Iron Legacy|48|Franclorn Forgewright|1428|29.0|28.9|Monument of Franclorn Forgewright@Blackrock Depths|1427|34.8|85.3||1=1
4182|Dragonkin Menace|48|Helendis Riverhorn|1428|85.8|69.0
4183|The True Masters|48|Helendis Riverhorn|1428|85.8|69.0|Magistrate Solomon|1433|24.9|44.4
4184|The True Masters|48|Magistrate Solomon|1433|24.9|44.4|Highlord Bolvar Fordragon|1453|80.1|38.5
4185|The True Masters|48|Highlord Bolvar Fordragon|1453|79.8|38.6
4186|The True Masters|48|Highlord Bolvar Fordragon|1453|79.8|38.6|Magistrate Solomon|1433|24.9|44.4
4223|The True Masters|48|Magistrate Solomon|1433|24.9|44.4|Marshal Maxwell|1428|84.7|68.9
4224|The True Masters|48|Marshal Maxwell|1428|84.7|69.0
4241|Marshal Windsor|48|Marshal Maxwell|1428|84.7|69.0|Marshal Windsor@Blackrock Depths|1427|34.8|85.3
4242|Abandoned Hope|48|Marshal Windsor@Blackrock Depths|1427|34.8|85.3|Marshal Maxwell|1428|84.7|68.9
4264|A Crumpled Up Note|50|||||Marshal Windsor@Blackrock Depths|1427|34.8|85.3|11446=A Crumpled Up Note
4282|A Shred of Hope|50|Marshal Windsor@Blackrock Depths|1427|34.8|85.3||||||1=1,2=1
4322|Jail Break!|50|Marshal Windsor@Blackrock Depths|1427|34.8|85.3|Marshal Maxwell|1428|84.7|68.9||1=1
4742|Seal of Ascension|57|Scarshield Infiltrator@Blackrock Spire|1427|34.8|85.3|Vaelan@Blackrock Spire|1427|34.8|85.3||1=2,2=2,3=2,4=2
4743|Seal of Ascension|57|Scarshield Infiltrator@Blackrock Spire|1427|34.8|85.3|Vaelan@Blackrock Spire|1427|34.8|85.3
4903|Warlord's Command|55|Warlord Goretooth|1418|5.8|47.6|Warlord Goretooth|1418|3.3|47.9||1=2,2=2,3=2,4=2
4941|Eitrigg's Wisdom|55|Warlord Goretooth|1418|5.8|47.6|Thrall|1454|32.0|37.9
4970|Frostsaber Provisions|58|Rivern Frostwind|1452|49.8|9.8
4974|For The Horde!|55|Thrall|1454|32.0|37.8||||||1=2
4984|The Wildlife Suffers Too|51|Mulgris Deepriver|1422|53.6|64.6
4985|The Wildlife Suffers Too|51|Mulgris Deepriver|1422|53.6|64.6
5066|A Call to Arms: The Plaguelands!|50|Crier Goodman|1453|62.6|72.5|Commander Ashlam Valorfist|1422|42.8|84.0
5090|A Call to Arms: The Plaguelands!|50|Courier Hammerfall|1455|28.7|21.4|Commander Ashlam Valorfist|1422|42.8|84.0
5091|A Call to Arms: The Plaguelands!|50|Herald Moonstalker|1457|47.8|82.0|Commander Ashlam Valorfist|1422|42.8|84.0
5092|Clear the Way|50|Commander Ashlam Valorfist|1422|42.7|84.1
5093|A Call to Arms: The Plaguelands!|50|Warcaller Gorlach|1454|46.6|64.6|High Executor Derrington|1420|83.1|69.0
5094|A Call to Arms: The Plaguelands!|50|Harbinger Balthazad|1458|70.2|35.6|High Executor Derrington|1420|83.1|69.0
5095|A Call to Arms: The Plaguelands!|50|Bluff Runner Windstrider|1456|41.4|54.2|High Executor Derrington|1420|83.1|69.0
5096|Scarlet Diversions|50|High Executor Derrington|1420|83.0|69.0
5097|All Along the Watchtowers|50|Commander Ashlam Valorfist|1422|42.7|84.1
5098|All Along the Watchtowers|50|High Executor Derrington|1420|83.0|69.0
5201|Winterfall Intrusion|58|Rivern Frostwind|1452|49.8|9.8
5215|The Scourge Cauldrons|50|Commander Ashlam Valorfist|1422|42.7|84.1|High Priestess MacDonnell|1422|43.0|84.5
5216|Target: Felstone Field|50|High Priestess MacDonnell|1422|43.0|84.5|Scourge Cauldron|1422|37.1|56.9
5217|Return to Chillwind Camp|50|Scourge Cauldron|1422|37.2|56.9|High Priestess MacDonnell|1422|43.0|84.5
5218|Felstone Field Cauldron|50|Scourge Cauldron|1422|37.2|56.9
5219|Target: Dalson's Tears|50|High Priestess MacDonnell|1422|43.0|84.5|Scourge Cauldron|1422|46.2|52.1
5220|Return to Chillwind Camp|50|Scourge Cauldron|1422|46.2|52.0|High Priestess MacDonnell|1422|43.0|84.5
5221|Dalson's Tears Cauldron|50|Scourge Cauldron|1422|46.2|52.0
5222|Target: Writhing Haunt|50|High Priestess MacDonnell|1422|43.0|84.5|Scourge Cauldron|1422|52.9|65.8
5223|Return to Chillwind Camp|50|Scourge Cauldron|1422|53.0|65.7|High Priestess MacDonnell|1422|43.0|84.5
5224|Writhing Haunt Cauldron|50|Scourge Cauldron|1422|53.0|65.7
5228|The Scourge Cauldrons|50|High Executor Derrington|1420|83.0|69.0|Shadow Priestess Vandis|1420|83.0|71.9
5229|Target: Felstone Field|50|Shadow Priestess Vandis|1420|83.0|71.8|Scourge Cauldron|1422|37.1|56.9
5230|Return to the Bulwark|50|Scourge Cauldron|1422|37.2|56.9|Shadow Priestess Vandis|1420|83.0|71.9
5231|Target: Dalson's Tears|50|Shadow Priestess Vandis|1420|83.0|71.8|Scourge Cauldron|1422|46.2|52.1
5232|Return to the Bulwark|50|Scourge Cauldron|1422|46.2|52.0|Shadow Priestess Vandis|1420|83.0|71.9
5233|Target: Writhing Haunt|50|Shadow Priestess Vandis|1420|83.0|71.8|Scourge Cauldron|1422|52.9|65.8
5234|Return to the Bulwark|50|Scourge Cauldron|1422|53.0|65.7|Shadow Priestess Vandis|1420|83.0|71.9
5401|Argent Dawn Commission|50|Argent Officer Pureheart|1422|43.0|83.6
5402|Minion's Scourgestones|50|Argent Officer Pureheart|1422|43.0|83.6
5403|Invader's Scourgestones|50|Argent Officer Pureheart|1422|43.0|83.6
5404|Corruptor's Scourgestones|50|Argent Officer Pureheart|1422|43.0|83.6
5405|Argent Dawn Commission|50|Argent Officer Garush|1420|83.2|68.4
5406|Corruptor's Scourgestones|50|Argent Officer Garush|1420|83.2|68.4
5407|Invader's Scourgestones|50|Argent Officer Garush|1420|83.2|68.4
5408|Minion's Scourgestones|50|Argent Officer Garush|1420|83.2|68.4
5503|Argent Dawn Commission|50|Duke Nicholas Zverenhoff|1423|71.6|50.1
5504|Mantles of the Dawn|55|Argent Quartermaster Hasana|1420|83.2|68.2
5505|The Key to Scholomance|55|Alchemist Arbington|1422|42.6|83.8
5507|Mantles of the Dawn|55|Argent Quartermaster Lightspark|1422|42.8|83.8
5508|Corruptor's Scourgestones|50|Duke Nicholas Zverenhoff|1423|71.6|50.1
5509|Invader's Scourgestones|50|Duke Nicholas Zverenhoff|1423|71.6|50.1
5510|Minion's Scourgestones|50|Duke Nicholas Zverenhoff|1423|71.6|50.1
5511|The Key to Scholomance|55|Apothecary Dithers|1420|83.2|69.2
5513|Mantles of the Dawn|55|Quartermaster Miranda Breechlock|1423|71.8|50.2
5514|Mold Rhymes With...|55|Apothecary Dithers|1420|83.3|69.2|Krinkle Goodsteel|1446|51.5|28.8
5517|Chromatic Mantle of the Dawn|55|Quartermaster Miranda Breechlock|1423|71.8|50.2
5521|Chromatic Mantle of the Dawn|55|Argent Quartermaster Lightspark|1422|42.8|83.8
5524|Chromatic Mantle of the Dawn|55|Argent Quartermaster Hasana|1420|83.2|68.2
5526|Shards of the Felvine|56|Rabine Saturna|1450|51.7|45.1
5527|A Reliquary of Purity|56|Rabine Saturna|1450|51.7|45.1
5529|Plagued Hatchlings|55|Betina Bigglezink|1423|71.7|49.9||||||1=3
5533|Scholomance|55|Commander Ashlam Valorfist|1422|42.7|84.0|Alchemist Arbington|1422|42.7|83.9
5537|Skeletal Fragments|55|Alchemist Arbington|1422|42.7|83.8
5538|Mold Rhymes With...|55|Alchemist Arbington|1422|42.7|83.8|Krinkle Goodsteel|1446|51.5|28.8
5582|Healthy Dragon Scale|55|||||Betina Bigglezink|1423|71.6|50.0|13920=Healthy Dragon Scale
5801|Fire Plume Forged|55|Krinkle Goodsteel|1446|51.5|28.8|Alchemist Arbington|1422|42.7|83.9
5802|Fire Plume Forged|55|Krinkle Goodsteel|1446|51.5|28.8|Apothecary Dithers|1420|83.2|69.3
5803|Araj's Scarab|55|Alchemist Arbington|1422|42.7|83.8
5804|Araj's Scarab|55|Apothecary Dithers|1420|83.3|69.2
5981|Rampaging Giants|58|Rivern Frostwind|1452|49.8|9.8
6402|Stormwind Rendezvous|50|Marshal Maxwell|1428|84.7|69.0|Reginald Windsor|1453|73.6|91.0
6403|The Great Masquerade|50|Reginald Windsor|1453|73.4|90.7|Highlord Bolvar Fordragon|1453|80.1|38.5
6501|The Dragon's Eye|50|Highlord Bolvar Fordragon|1453|79.8|38.6|Haleh|1452|54.5|51.2
6502|Drakefire Amulet|50|Haleh|1452|54.5|51.2||||||1=2
6566|What the Wind Carries|55|Thrall|1454|32.0|37.8
6567|The Champion of the Horde|55|Thrall|1454|32.0|37.8|Rexxar|1443|53.4|6.8
6568|The Testament of Rexxar|55|Rexxar|1443|53.4|6.8|Myranda the Hag|1422|50.8|77.9
6569|Oculus Illusions|55|Myranda the Hag|1422|50.8|77.8||||||1=2
6570|Emberstrife|55|Myranda the Hag|1422|50.8|77.8|Emberstrife|1445|56.7|87.7
6582|The Test of Skulls, Scryer|55|Emberstrife|1445|56.8|87.4
6583|The Test of Skulls, Somnus|55|Emberstrife|1445|56.8|87.4
6584|The Test of Skulls, Chronalis|55|Emberstrife|1445|56.8|87.4
6585|The Test of Skulls, Axtroz|55|Emberstrife|1445|56.8|87.4
6601|Ascension...|55|Emberstrife|1445|56.8|87.4|Rexxar|1443|53.4|6.8
6602|Blood of the Black Dragon Champion|55|Rexxar|1443|53.4|6.8||||||1=2
6681|The Manor, Ravenholdt|24|||||Fahrad|1416|84.5|80.4|17126=Elegant Letter
6701|Syndicate Emblems|24|Ravenholdt Guard|1416|85.2|79.4|Ravenholdt Guard|1416|78.2|81.9
6761|The New Frontier|54|Arch Druid Fandral Staghelm|1457|34.8|8.8|Mathrengyl Bearwalker|1457|35.2|8.4
6762|Rabine Saturna|54|Mathrengyl Bearwalker|1457|35.2|8.0|Rabine Saturna|1450|51.7|45.0
6844|Umber, Archivist|54|Layo Starstrike|1451|81.8|18.8|Umber|1450|44.9|35.5
6845|Uncovering Past Secrets|54|Umber|1450|44.9|35.6|Rabine Saturna|1450|51.7|45.0
7081|Alterac Valley Graveyards|51|Sergeant Durgen Stormpike|1416|36.8|77.2
7082|The Graveyards of Alterac|51|Corporal Teeka Bloodsnarl|1416|65.6|55.1
7101|Towers and Bunkers|51|Corporal Teeka Bloodsnarl|1416|65.6|55.1
7102|Towers and Bunkers|51|Sergeant Durgen Stormpike|1416|36.8|77.2
7122|Capture a Mine|51|Sergeant Durgen Stormpike|1416|36.8|77.2
7124|Capture a Mine|51|Corporal Teeka Bloodsnarl|1416|65.5|55.3
7141|The Battle of Alterac|58|Prospector Stonehewer|1416|41.0|79.6
7142|The Battle for Alterac|58|Voggah Deathgrip|1416|63.6|60.4
7161|Proving Grounds|51|Warmaster Laggrond|1416|62.2|59.0
7162|Proving Grounds|51|Lieutenant Haggerdin|1416|39.6|81.0
7163|Rise and Be Recognized|51|Warmaster Laggrond|1416|62.2|59.0
7164|Honored Amongst the Clan|51|Warmaster Laggrond|1416|62.2|59.0
7165|Earned Reverence|51|Warmaster Laggrond|1416|62.2|59.0
7166|Legendary Heroes|51|Warmaster Laggrond|1416|62.2|59.0
7167|The Eye of Command|51|Warmaster Laggrond|1416|62.2|59.0
7168|Rise and Be Recognized|51|Lieutenant Haggerdin|1416|39.6|81.0
7169|Honored Amongst the Guard|51|Lieutenant Haggerdin|1416|39.6|81.0
7170|Earned Reverence|51|Lieutenant Haggerdin|1416|39.6|81.0
7171|Legendary Heroes|51|Lieutenant Haggerdin|1416|39.6|81.0
7172|The Eye of Command|51|Lieutenant Haggerdin|1416|39.6|81.0
7463|Arcane Refreshment|60|Lorekeeper Lydros@Dire Maul|1444|60.3|31.4||||||1=4
7481|Elven Legends|54|Sage Korolusk|1444|75.3|43.8|Sage Korolusk|1444|74.8|43.9||1=5
7482|Elven Legends|54|Scholar Runethorn|1444|31.2|43.9|Scholar Runethorn|1444|31.1|44.3||1=5
7483|Libram of Rapidity|54|Lorekeeper Lydros@Dire Maul|1444|60.3|31.4||||||1=4
7484|Libram of Focus|54|Lorekeeper Lydros@Dire Maul|1444|60.3|31.4||||||1=4
7485|Libram of Protection|54|Lorekeeper Lydros@Dire Maul|1444|60.3|31.4||||||1=5,4=6
7490|Victory for the Horde|60|||||Thrall|1454|32.0|37.9|18422=Head of Onyxia
7491|For All To See|60|Thrall|1454|32.0|37.8|Overlord Runthak|1411|46.2|6.8
7495|Victory for the Alliance|60|||||Highlord Bolvar Fordragon|1453|80.1|38.5|18423=Head of Onyxia
7496|Celebrating Good Times|60|Highlord Bolvar Fordragon|1453|80.1|38.5|Major Mattingly|1453|67.2|85.5
7498|Garona: A Study on Stealth and Treachery|54|||||Lorekeeper Kildrath@Dire Maul|1444|60.3|31.4|18356=Garona: A Study on Stealth and Treachery
7499|Codex of Defense|54|||||Lorekeeper Kildrath@Dire Maul|1444|60.3|31.4|18357=Codex of Defense
7500|The Arcanist's Cookbook|54|||||Lorekeeper Kildrath@Dire Maul|1444|60.3|31.4|18358=The Arcanist's Cookbook
7501|The Light and How To Swing It|54|||||Lorekeeper Mykos@Dire Maul|1444|60.3|31.4|18359=The Light and How to Swing It
7502|Harnessing Shadows|54|||||Lorekeeper Mykos@Dire Maul|1444|60.3|31.4|18360=Harnessing Shadows
7503|The Greatest Race of Hunters|54|||||Lorekeeper Mykos@Dire Maul|1444|60.3|31.4|18361=The Greatest Race of Hunters
7504|Holy Bologna: What the Light Won't Tell You|54|||||Lorekeeper Javon@Dire Maul|1444|60.3|31.4|18362=Holy Bologna: What the Light Won't Tell You
7505|Frost Shock and You|54|||||Lorekeeper Javon@Dire Maul|1444|60.3|31.4|18363=Frost Shock and You
7506|The Emerald Dream...|54|||||Lorekeeper Javon@Dire Maul|1444|60.3|31.4|18364=The Emerald Dream
7507|Nostro's Compendium|60|||||Lorekeeper Lydros@Dire Maul|1444|60.3|31.4|18401=Nostro's Compendium of Dragon Slaying
7508|The Forging of Quel'Serrar|60|Lorekeeper Lydros@Dire Maul|1444|60.3|31.4
7509|The Forging of Quel'Serrar|60|Lorekeeper Lydros@Dire Maul|1444|60.3|31.4||||||1=7
7562|Mor'zul Bloodbringer|60|Spackle Thornberry|1453|39.5|84.8|Mor'zul Bloodbringer|1428|12.7|31.6
7563|Rage of Blood|60|Mor'zul Bloodbringer|1428|12.6|31.6
7564|Wildeyes|60|Mor'zul Bloodbringer|1428|12.6|31.6|Gorzeeki Wildeyes|1428|12.6|31.5
7581|The Prison's Bindings|60|Daio the Decrepit|1419|34.0|50.2||||||1=4
7582|The Prison's Casing|60|Daio the Decrepit|1419|34.0|50.2
7583|Suppression|60|Daio the Decrepit|1419|34.0|50.2
7601|What Niby Commands|50|Niby the Almighty|1448|41.4|44.8|Impsy|1448|41.4|45.0
7602|Flawless Fel Essence|50|Impsy|1448|41.6|44.8
7603|Kroshius' Infernal Core|50|Impsy|1448|41.6|45.0|Niby the Almighty|1448|41.4|44.9
7623|Lord Banehollow|60|Gorzeeki Wildeyes|1428|12.4|31.6|Lord Banehollow|1439|51.4|66.5
7624|Ulathek the Traitor|60|Lord Banehollow|1448|36.0|44.6|Lord Banehollow|1439|51.4|66.5
7625|Xorothian Stardust|60|Lord Banehollow|1448|36.0|44.6|Gorzeeki Wildeyes|1428|12.6|31.5
7626|Bell of Dethmoora|60|Mor'zul Bloodbringer|1428|12.6|31.6|Gorzeeki Wildeyes|1428|12.6|31.5
7627|Wheel of the Black March|60|Mor'zul Bloodbringer|1428|12.6|31.6|Gorzeeki Wildeyes|1428|12.6|31.5
7628|Doomsday Candle|60|Mor'zul Bloodbringer|1428|12.6|31.6|Gorzeeki Wildeyes|1428|12.6|31.5
7629|Imp Delivery|60|Gorzeeki Wildeyes|1428|12.4|31.6
7630|Arcanite|60|Gorzeeki Wildeyes|1428|12.4|31.6
7631|Dreadsteed of Xoroth|60|Mor'zul Bloodbringer|1428|12.6|31.6|Dreadsteed Spirit@Dire Maul|1444|60.3|31.4
7637|Emphasis on Sacrifice|60|Lord Grayson Shadowbreaker|1453|48.6|50.0|High Priest Rohan|1455|25.0|8.1
7638|Lord Grayson Shadowbreaker|60|Duthorian Rall|1453|50.5|47.5|Lord Grayson Shadowbreaker|1453|48.5|50.2
7639|To Show Due Judgment|60|High Priest Rohan|1455|25.0|8.2|Lord Grayson Shadowbreaker|1453|48.5|50.2
7640|Exorcising Terrordale|60|Lord Grayson Shadowbreaker|1453|48.6|50.0
7641|The Work of Grimand Elmore|60|Lord Grayson Shadowbreaker|1453|48.6|50.0|Grimand Elmore|1453|59.7|34.0
7642|Collection of Goods|60|Grimand Elmore|1453|59.7|33.8||||||1=6
7643|Ancient Equine Spirit|60|Lord Grayson Shadowbreaker|1453|48.5|50.2|Ancient Equine Spirit@Dire Maul|1444|60.3|31.4
7644|Blessed Arcanite Barding|60|Ancient Equine Spirit@Dire Maul|1444|60.3|31.4|Lord Grayson Shadowbreaker|1453|48.5|50.2
7646|The Divination Scryer|60|Lord Grayson Shadowbreaker|1453|48.6|50.0
7647|Judgment and Redemption|60|Lord Grayson Shadowbreaker|1453|48.6|50.0|Darkreaver's Fallen Charger@Scholomance|1422|69.7|73.2||1=3
7648|Grimand's Finest Work|60|Grimand Elmore|1453|59.7|33.8|Lord Grayson Shadowbreaker|1453|48.5|50.2
7667|Material Assistance|58|Sagorne Creststrider|1454|38.7|36.3
7668|The Darkreaver Menace|58|Sagorne Creststrider|1454|38.7|35.9|Sagorne Creststrider|1454|38.7|36.3||1=3
7701|WANTED: Overseer Maltorius|45|Wanted/Missing/Lost & Found|1427|37.7|26.5|Lookout Captain Lolo Longstriker|1427|37.7|26.7
7722|What the Flux?|45|Master Smith Burninate|1427|38.8|28.5
7723|Curse These Fat Fingers|45|Hansel Heavyhands|1427|38.6|27.8
7724|Fiery Menace!|45|Hansel Heavyhands|1427|38.6|27.8
7727|Incendosaurs? Whateverosaur is More Like It|45|Hansel Heavyhands|1427|38.6|27.8
7728|STOLEN: Smithing Tuyere and Lookout's Spyglass|45|Wanted/Missing/Lost & Found|1427|37.7|26.5|Taskmaster Scrange|1427|38.9|27.7
7729|JOB OPPORTUNITY: Culling the Competition|45|Wanted/Missing/Lost & Found|1427|37.7|26.5|Taskmaster Scrange|1427|38.9|27.7
7791|A Donation of Wool|12|Clavicus Knavingham|1453|53.9|81.7
7792|A Donation of Wool|12|Raedon Duskstriker|1457|64.0|23.0
7793|A Donation of Silk|26|Clavicus Knavingham|1453|53.9|81.7
7794|A Donation of Mageweave|40|Clavicus Knavingham|1453|53.9|81.7
7795|A Donation of Runecloth|50|Clavicus Knavingham|1453|53.9|81.7
7796|Additional Runecloth|50|Clavicus Knavingham|1453|53.9|81.7
7798|A Donation of Silk|26|Raedon Duskstriker|1457|64.0|23.0
7799|A Donation of Mageweave|40|Raedon Duskstriker|1457|64.0|23.0
7800|A Donation of Runecloth|50|Raedon Duskstriker|1457|64.0|23.0
7801|Additional Runecloth|50|Raedon Duskstriker|1457|64.0|23.0
7802|A Donation of Wool|12|Mistina Steelshield|1455|43.2|31.9
7803|A Donation of Silk|26|Mistina Steelshield|1455|43.2|31.9
7804|A Donation of Mageweave|40|Mistina Steelshield|1455|43.2|31.9
7805|A Donation of Runecloth|50|Mistina Steelshield|1455|43.2|31.9
7806|Additional Runecloth|50|Mistina Steelshield|1455|43.2|31.9
7807|A Donation of Wool|12|Bubulo Acerbus|1455|74.1|48.1
7808|A Donation of Silk|26|Bubulo Acerbus|1455|74.1|48.1
7809|A Donation of Mageweave|40|Bubulo Acerbus|1455|74.1|48.1
7811|A Donation of Runecloth|50|Bubulo Acerbus|1455|74.1|48.1
7812|Additional Runecloth|50|Bubulo Acerbus|1455|74.1|48.1
7813|A Donation of Wool|12|Ralston Farnsley|1458|71.8|29.0
7814|A Donation of Silk|26|Ralston Farnsley|1458|71.8|29.0
7817|A Donation of Mageweave|40|Ralston Farnsley|1458|71.8|29.0
7818|A Donation of Runecloth|50|Ralston Farnsley|1458|71.8|29.0
7819|Additional Runecloth|50|Ralston Farnsley|1458|71.8|29.0
7820|A Donation of Wool|12|Rumstag Proudstrider|1456|43.2|42.8
7821|A Donation of Silk|26|Rumstag Proudstrider|1456|43.2|42.8
7822|A Donation of Mageweave|40|Rumstag Proudstrider|1456|43.2|42.8
7823|A Donation of Runecloth|50|Rumstag Proudstrider|1456|43.2|42.8
7824|A Donation of Runecloth|50|Rashona Straglash|1454|63.4|51.0
7825|Additional Runecloth|50|Rumstag Proudstrider|1456|43.2|42.8
7826|A Donation of Wool|12|Rashona Straglash|1454|63.4|51.0
7827|A Donation of Silk|26|Rashona Straglash|1454|63.4|51.0
7831|A Donation of Mageweave|40|Rashona Straglash|1454|63.4|51.0
7832|Additional Runecloth|50|Rashona Straglash|1454|63.4|51.0
7833|A Donation of Wool|12|Vehena|1454|37.8|87.6|Vehena|1411|42.5|10.1
7834|A Donation of Silk|26|Vehena|1454|37.8|87.6|Vehena|1411|42.5|10.1
7835|A Donation of Mageweave|40|Vehena|1454|37.8|87.6|Vehena|1411|42.5|10.1
7836|A Donation of Runecloth|50|Vehena|1454|37.8|87.6|Vehena|1411|42.5|10.1
7837|Additional Runecloth|50|Vehena|1454|37.8|87.6|Vehena|1411|42.5|10.1
8105|The Battle for Arathi Basin!|50|Field Marshal Oslight|1417|45.8|45.6
8114|Control Four Bases|50|Field Marshal Oslight|1417|45.8|45.6
8115|Control Five Bases|50|Field Marshal Oslight|1417|45.8|45.6
8120|The Battle for Arathi Basin!|50|Deathmaster Dwire|1417|73.3|29.7
8121|Take Four Bases|50|Deathmaster Dwire|1417|73.3|29.7
8122|Take Five Bases|50|Deathmaster Dwire|1417|73.3|29.7
8151|The Hunter's Charm|50|Ulfir Ironbeard|1453|67.5|36.0|Ogtinc|1447|42.4|42.7
8153|Courser Antlers|50|Ogtinc|1447|42.2|42.6
8166|The Battle for Arathi Basin!|40|Field Marshal Oslight|1417|45.8|45.6
8167|The Battle for Arathi Basin!|30|Field Marshal Oslight|1417|45.8|45.6
8168|The Battle for Arathi Basin!|20|Field Marshal Oslight|1417|45.8|45.6
8169|The Battle for Arathi Basin!|40|Deathmaster Dwire|1417|73.3|29.7
8170|The Battle for Arathi Basin!|30|Deathmaster Dwire|1417|73.3|29.8
8171|The Battle for Arathi Basin!|20|Deathmaster Dwire|1417|73.3|29.7
8193|Master Angler|1|Riggle Bassbait|1434|27.4|76.9
8231|Wavethrashing|50|Ogtinc|1447|42.2|42.6
8232|The Green Drake|50|Ogtinc|1447|42.2|42.6||||||1=8
8233|A Simple Request|50|Osborne the Night Man|1453|77.3|65.3|Lord Jorach Ravenholdt|1416|86.0|78.9
8234|Sealed Azure Bag|50|Lord Jorach Ravenholdt|1416|86.0|79.0|Archmage Xylem|1447|29.7|40.4
8235|Encoded Fragments|50|Archmage Xylem|1447|29.6|40.6
8236|The Azure Key|50|Archmage Xylem|1447|29.6|40.6|Lord Jorach Ravenholdt|1416|86.0|78.9||1=8
8249|Junkboxes Needed|50|Fahrad|1416|84.4|80.3
8250|Magecraft|50|Maginor Dumas|1453|49.2|87.8|Sanath Lim-yo|1447|28.1|50.1
8251|Magic Dust|50|Archmage Xylem|1447|29.6|40.6
8252|The Siren's Coral|50|Archmage Xylem|1447|29.6|40.6
8253|Destroy Morphaz|50|Archmage Xylem|1447|29.6|40.6||||||1=8
8254|Cenarion Aid|50|Brother Joshua|1453|49.6|45.1|Ogtinc|1447|42.4|42.7
8255|Of Coursers We Know|50|Ogtinc|1447|42.2|42.6
8256|The Ichor of Undeath|50|Ogtinc|1447|42.2|42.6
8257|Blood of Morphaz|50|Ogtinc|1447|42.2|42.6|Greta Mosshoof|1448|51.2|82.2||1=8
8258|The Darkreaver Menace|58|Sagorne Creststrider|1454|38.7|35.9|Sagorne Creststrider|1454|38.7|36.3||1=3
8271|Hero of the Stormpike|58|Prospector Stonehewer|1416|41.0|79.6
8272|Hero of the Frostwolf|58|Voggah Deathgrip|1416|63.6|60.4
8275|Taking Back Silithus|54|Cenarion Emissary Jademoon|1455|58.5|47.3|Windcaller Proudhorn|1451|51.2|38.1
8276|Taking Back Silithus|54|Cenarion Emissary Blackhoof|1454|47.6|65.8|Windcaller Proudhorn|1451|51.2|38.1
8277|Deadly Desert Venom|54|Beetix Ficklespragg|1451|51.6|38.6
8278|Noggle's Last Hope|54|Beetix Ficklespragg|1451|51.6|38.6
8279|The Twilight Lexicon|54|Hermit Ortell|1451|67.0|69.6|Hermit Ortell|1449|9.1|65.4
8280|Securing the Supply Lines|54|Windcaller Proudhorn|1451|51.2|38.3
8281|Stepping Up Security|54|Windcaller Proudhorn|1451|51.2|38.3
8282|Noggle's Lost Satchel|54|Noggle Ficklespragg|1451|51.6|38.5
8283|WANTED: Deathclasp, Terror of the Sands|54|Wanted Poster: Deathclasp|1451|51.3|38.3|Vish Kozus|1451|50.8|33.7
8284|The Twilight Mystery|54|Geologist Larksbane|1451|49.7|37.5
8285|The Deserter|54|Geologist Larksbane|1451|49.7|37.5|Hermit Ortell|1449|9.1|65.4
8287|A Terrible Purpose|54|Hermit Ortell|1451|67.0|69.6|Commander Mar'alith|1451|49.2|34.2
8304|Dearest Natalia|58|Commander Mar'alith|1451|49.2|34.2
8306|Into The Maw of Madness|58|Commander Mar'alith|1451|49.2|34.2
8309|Glyph Chasing|58|Rutgar Glyphshaper|1451|41.2|88.4
8310|Breaking the Code|58|Frankal Stonebridge|1451|40.8|88.6
8314|Unraveling the Mystery|58|Rutgar Glyphshaper|1451|41.2|88.4|Geologist Larksbane|1451|49.7|37.3
8315|The Calling|58|Geologist Larksbane|1451|49.7|37.5
8316|Armaments of War|58|Geologist Larksbane|1451|49.7|37.5
8318|Secret Communication|57|Bor Wildmane|1451|48.6|37.8
8320|Twilight Geolords|60|Huum Wildmane|1451|48.7|37.9
8321|Vyral the Vile|60|Huum Wildmane|1451|48.7|37.9
8367|For Great Honor|51|Horde Warbringer|1413|64.8|35.1
8368|Battle of Warsong Gulch|10|Horde Warbringer|1413|64.8|35.1
8369|Invaders of Alterac Valley|51|Horde Warbringer|1413|64.8|35.1
8370|Conquering Arathi Basin|20|Horde Warbringer|1413|64.8|35.1
8371|Concerted Efforts|51|Alliance Brigadier General|1416|39.3|82.3
8372|Fight for Warsong Gulch|10|Alliance Brigadier General|1416|39.3|82.3
8374|Claiming Arathi Basin|20|Alliance Brigadier General|1416|39.3|82.3
8375|Remember Alterac Valley!|51|Alliance Brigadier General|1416|39.3|82.3
8376|Armaments of War|58|Geologist Larksbane|1451|49.7|37.5
8377|Armaments of War|58|Geologist Larksbane|1451|49.7|37.5
8378|Armaments of War|58|Geologist Larksbane|1451|49.7|37.5
8379|Armaments of War|58|Geologist Larksbane|1451|49.7|37.5
8380|Armaments of War|58|Geologist Larksbane|1451|49.7|37.5
8381|Armaments of War|58|Geologist Larksbane|1451|49.7|37.5
8382|Armaments of War|58|Geologist Larksbane|1451|49.7|37.5
8383|Remember Alterac Valley!|51|Alliance Brigadier General|1416|39.3|82.3
8385|Concerted Efforts|51|Alliance Brigadier General|1416|39.3|82.3
8387|Invaders of Alterac Valley|51|Horde Warbringer|1413|64.8|35.1
8388|For Great Honor|51|Horde Warbringer|1413|64.8|35.1
8393|Claiming Arathi Basin|30|Alliance Brigadier General|1416|39.3|82.3
8394|Claiming Arathi Basin|40|Alliance Brigadier General|1416|39.3|82.3
8395|Claiming Arathi Basin|50|Alliance Brigadier General|1416|39.3|82.3
8396|Claiming Arathi Basin|60|Alliance Brigadier General|1416|39.3|82.3
8398|Claiming Arathi Basin|60|Alliance Brigadier General|1416|39.3|82.3
8399|Fight for Warsong Gulch|20|Alliance Brigadier General|1416|39.3|82.3
8400|Fight for Warsong Gulch|30|Alliance Brigadier General|1416|39.3|82.3
8401|Fight for Warsong Gulch|40|Alliance Brigadier General|1416|39.3|82.3
8402|Fight for Warsong Gulch|50|Alliance Brigadier General|1416|39.3|82.3
8403|Fight for Warsong Gulch|60|Alliance Brigadier General|1416|39.3|82.3
8408|Fight for Warsong Gulch|60|Alliance Brigadier General|1416|39.3|82.3
8410|Elemental Mastery|50|Searn Firewarder|1454|38.0|37.4|Bath'rah the Windwatcher|1416|80.4|66.9
8411|Mastering the Elements|50|Bath'rah the Windwatcher|1416|80.4|66.8
8412|Spirit Totem|50|Bath'rah the Windwatcher|1416|80.4|66.8
8413|Da Voodoo|50|Bath'rah the Windwatcher|1416|80.4|66.8||||||1=8,2=8,3=8
8414|Dispelling Evil|50|Commander Ashlam Valorfist|1422|42.8|84.0|High Priest Thel'danis|1422|52.1|83.3
8415|Chillwind Point|50|Lord Grayson Shadowbreaker|1453|48.5|50.2|Commander Ashlam Valorfist|1422|42.8|84.0
8416|Inert Scourgestones|50|High Priest Thel'danis|1422|52.2|83.6|Commander Ashlam Valorfist|1422|42.8|84.0
8417|A Troubled Spirit|50|Wu Shen|1453|80.7|59.7|Fallen Hero of the Horde|1435|34.3|66.0
8418|Forging the Mightstone|50|Commander Ashlam Valorfist|1422|42.8|84.0||||||1=8,2=8,3=8
8419|An Imp's Request|50|Zevrost|1454|48.3|45.9|Impsy|1448|41.4|45.0
8420|Hot and Itchy|50|Impsy|1448|41.6|45.0
8421|The Wrong Stuff|50|Impsy|1448|41.6|45.0
8422|Trolls of a Feather|50|Impsy|1448|41.6|45.0||||||1=8,2=8,3=8
8423|Warrior Kinship|50|Fallen Hero of the Horde|1435|34.3|66.2
8424|War on the Shadowsworn|50|Fallen Hero of the Horde|1435|34.3|66.2
8425|Voodoo Feathers|50|Fallen Hero of the Horde|1435|34.3|66.2||||||1=8,2=8,3=8
8426|Battle of Warsong Gulch|20|Horde Warbringer|1413|64.8|35.1
8427|Battle of Warsong Gulch|30|Horde Warbringer|1458|58.1|97.6|Horde Warbringer|1413|64.8|35.1
8428|Battle of Warsong Gulch|40|Horde Warbringer|1413|64.8|35.1
8429|Battle of Warsong Gulch|50|Horde Warbringer|1413|64.8|35.1
8430|Battle of Warsong Gulch|60|Horde Warbringer|1413|64.8|35.1
8435|Battle of Warsong Gulch|60|Horde Warbringer|1413|64.8|35.1
8436|Conquering Arathi Basin|30|Horde Warbringer|1413|64.8|35.1
8437|Conquering Arathi Basin|40|Horde Warbringer|1413|64.8|35.1
8438|Conquering Arathi Basin|50|Horde Warbringer|1413|64.8|35.1
8439|Conquering Arathi Basin|60|Horde Warbringer|1413|64.8|35.1
8443|Conquering Arathi Basin|60|Horde Warbringer|1413|64.8|35.1
8460|Timbermaw Ally|45|Grazle|1448|50.9|85.0
8461|Deadwood of the North|45|Nafien|1448|64.8|8.2
8464|Winterfall Activity|45|Salfa|1452|27.8|34.6
8466|Feathers for Grazle|45|Grazle|1448|50.9|85.0
8467|Feathers for Nafien|45|Nafien|1448|64.8|8.2
8469|Beads for Salfa|50|Salfa|1452|27.8|34.6
8905|An Earnest Proposition|58|Deliana|1455|43.5|52.6||||||2=6
8906|An Earnest Proposition|58|Deliana|1455|43.5|52.6||||||2=6
8907|An Earnest Proposition|58|Deliana|1455|43.5|52.6||||||2=2
8908|An Earnest Proposition|58|Deliana|1455|43.5|52.6||||||2=3
8909|An Earnest Proposition|58|Deliana|1455|43.5|52.6||||||2=6
8910|An Earnest Proposition|58|Deliana|1455|43.5|52.6
8911|An Earnest Proposition|58|Deliana|1455|43.5|52.6||||||2=2
8912|An Earnest Proposition|58|Deliana|1455|43.5|52.6||||||2=2
8913|An Earnest Proposition|58|Mokvar|1454|34.9|38.3||||||2=6
8914|An Earnest Proposition|58|Mokvar|1454|34.9|38.3||||||2=6
8915|An Earnest Proposition|58|Mokvar|1454|34.9|38.3||||||2=2
8916|An Earnest Proposition|58|Mokvar|1454|34.9|38.3||||||2=6
8917|An Earnest Proposition|58|Mokvar|1454|34.9|38.3
8918|An Earnest Proposition|58|Mokvar|1454|34.9|38.3||||||2=6
8919|An Earnest Proposition|58|Mokvar|1454|34.9|38.3||||||2=2
8920|An Earnest Proposition|58|Mokvar|1454|34.9|38.3||||||2=2
8921|The Ectoplasmic Distiller|58|Mux Manascrambler|1446|52.4|27.2
8922|A Supernatural Device|58|Deliana|1455|43.5|52.6|Mux Manascrambler|1446|52.4|27.3
8923|A Supernatural Device|58|Mokvar|1454|35.0|38.3|Mux Manascrambler|1446|52.4|27.3
8924|Hunting for Ectoplasm|58|Mux Manascrambler|1446|52.4|27.2
8925|A Portable Power Source|58|Mux Manascrambler|1446|52.4|27.2
8926|Just Compensation|58|Deliana|1455|43.5|52.6||||||1=3,2=2
8927|Just Compensation|58|Mokvar|1454|34.9|38.3||||||1=3,2=2
8928|A Shifty Merchant|58|Mux Manascrambler|1446|52.4|27.2
8929|In Search of Anthion|58|Deliana|1455|43.5|52.6|Anthion Harmon|1423|26.1|11.7
8930|In Search of Anthion|58|Mokvar|1454|35.0|38.3|Anthion Harmon|1423|26.1|11.7
8931|Just Compensation|58|Deliana|1455|43.5|52.6||||||1=2,2=2
8932|Just Compensation|58|Deliana|1455|43.5|52.6||||||1=6,2=3
8933|Just Compensation|58|Deliana|1455|43.5|52.6||||||1=6,2=6
8934|Just Compensation|58|Deliana|1455|43.5|52.6||||||1=2,2=6
8935|Just Compensation|58|Deliana|1455|43.5|52.6||||||1=2,2=2
8936|Just Compensation|58|Deliana|1455|43.5|52.6||||||1=6,2=3
8937|Just Compensation|58|Deliana|1455|43.5|52.6||||||1=6,2=6
8938|Just Compensation|58|Mokvar|1454|34.9|38.3||||||1=2,2=2
8939|Just Compensation|58|Mokvar|1454|34.9|38.3||||||1=6,2=3
8940|Just Compensation|58|Mokvar|1454|34.9|38.3||||||1=2,2=6
8941|Just Compensation|58|Mokvar|1454|34.9|38.3||||||1=2,2=2
8942|Just Compensation|58|Mokvar|1454|34.9|38.3||||||1=2,2=2
8943|Just Compensation|58|Mokvar|1454|34.9|38.3||||||1=6,2=3
8944|Just Compensation|58|Mokvar|1454|34.9|38.3||||||1=6,2=6
8945|Dead Man's Plea|58|Anthion Harmon|1423|26.1|11.3|Ysida Harmon@Stratholme|1423|26.5|10.4
8946|Proof of Life|58|Ysida Harmon@Stratholme|1423|26.5|10.4|Anthion Harmon|1423|26.1|11.7
8947|Anthion's Strange Request|58|Anthion Harmon|1423|26.2|11.3|Anthion Harmon|1423|26.1|11.7
8948|Anthion's Old Friend|58|Anthion Harmon|1423|26.2|11.3|Falrin Treeshaper@Dire Maul|1444|60.3|31.4
8949|Falrin's Vendetta|58|Falrin Treeshaper@Dire Maul|1444|60.3|31.4||||||1=2
8950|The Instigator's Enchantment|58|Falrin Treeshaper@Dire Maul|1444|60.3|31.4||||||1=5,2=3
8951|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.7|Deliana|1455|43.5|52.6||1=2,2=6,3=2
8952|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.7|Deliana|1455|43.5|52.6||1=6,2=6,3=2
8953|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.7|Deliana|1455|43.5|52.6||1=6,2=6,3=3
8954|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.7|Deliana|1455|43.5|52.6||2=6,3=2
8955|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.7|Deliana|1455|43.5|52.6||1=6,2=6,3=2
8956|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.7|Deliana|1455|43.5|52.6||1=3,2=6,3=6
8957|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.7|Mokvar|1454|34.9|38.3||1=2,2=6,3=2
8958|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.7|Deliana|1455|43.5|52.6||1=6,2=6,3=3
8959|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.7|Deliana|1455|43.5|52.6||1=3,2=6,3=2
8960|Bodley's Unfortunate Fate|58|Deliana|1455|43.5|52.6|Bodley|1428|32.3|25.9
8961|Three Kings of Flame|58|Bodley|1428|32.3|25.9||||||1=1,2=2
8962|Components of Importance|58|Bodley|1428|32.3|25.9
8963|Components of Importance|58|Bodley|1428|32.3|25.9
8964|Components of Importance|58|Bodley|1428|32.3|25.9
8965|Components of Importance|58|Bodley|1428|32.3|25.9
8966|The Left Piece of Lord Valthalak's Amulet|58|Bodley|1428|32.3|25.9||||||1=2,2=2
8967|The Left Piece of Lord Valthalak's Amulet|58|Bodley|1428|32.3|25.9||||||1=4,2=4
8968|The Left Piece of Lord Valthalak's Amulet|58|Bodley|1428|32.3|25.9||||||1=6,2=6,3=6
8969|The Left Piece of Lord Valthalak's Amulet|58|Bodley|1428|32.3|25.9||||||1=3,2=3
8970|I See Alcaz Island In Your Future...|58|Bodley|1428|32.3|25.9
8977|Return to Deliana|58|Mux Manascrambler|1446|52.4|27.2|Deliana|1455|43.6|52.6
8978|Return to Mokvar|58|Mux Manascrambler|1446|52.4|27.2|Mokvar|1454|35.0|38.2
8985|More Components of Importance|58|Bodley|1428|32.3|25.9
8986|More Components of Importance|58|Bodley|1428|32.3|25.9
8987|More Components of Importance|58|Bodley|1428|32.3|25.9
8988|More Components of Importance|58|Bodley|1428|32.3|25.9
8989|The Right Piece of Lord Valthalak's Amulet|58|Bodley|1428|32.3|25.9||||||1=2
8990|The Right Piece of Lord Valthalak's Amulet|58|Bodley|1428|32.3|25.9||||||1=4
8991|The Right Piece of Lord Valthalak's Amulet|58|Bodley|1428|32.3|25.9||||||1=6,2=6
8992|The Right Piece of Lord Valthalak's Amulet|58|Bodley|1428|32.3|25.9||||||1=3
8994|Final Preparations|58|Bodley|1428|32.3|25.9||||||1=2
8995|Mea Culpa, Lord Valthalak|58|Bodley|1428|32.3|25.9|Spirit of Lord Valthalak@Blackrock Spire|1427|34.8|85.3||1=2
8996|Return to Bodley|58|Spirit of Lord Valthalak@Blackrock Spire|1427|34.8|85.3|Bodley|1428|32.3|25.9
8997|Back to the Beginning|58|Bodley|1428|32.3|25.9|Deliana|1455|43.6|52.6
8998|Back to the Beginning|58|Bodley|1428|32.3|25.9|Mokvar|1454|35.0|38.2
9015|The Challenge|58|Falrin Treeshaper@Dire Maul|1444|60.3|31.4|Anthion Harmon|1423|26.1|11.7
9016|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.7|Mokvar|1454|34.9|38.3||1=2,2=6,3=2
9017|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.7|Mokvar|1454|34.9|38.3||1=6,2=6,3=2
9018|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.7|Mokvar|1454|34.9|38.3||1=6,2=6,3=3
9019|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.7|Mokvar|1454|34.9|38.3||1=6,2=6,3=2
9020|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.7|Mokvar|1454|34.9|38.3||1=3,2=6,3=6
9021|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.7|Mokvar|1454|34.9|38.3||1=6,2=6,3=3
9022|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.7|Mokvar|1454|34.9|38.3||1=3,2=6,3=2
9032|Bodley's Unfortunate Fate|58|Mokvar|1454|35.0|38.3|Bodley|1428|32.3|25.9
9051|Toxic Test|50|Torwa Pathfinder|1449|71.6|76.0
9052|Bloodpetal Poison|50|Torwa Pathfinder|1449|71.6|76.0
9053|A Better Ingredient|50|Torwa Pathfinder|1449|71.6|76.0||||||1=8
9063|Torwa Pathfinder|50|Loganaar|1450|52.5|40.5|Torwa Pathfinder|1449|71.6|76.0
9362|Warlord Krellian|60|Archmage Xylem|1447|29.6|40.6
9364|Fragmented Magic|60|Archmage Xylem|1447|29.6|40.6
83934|Show Me the Money!|55|Pix Xizzix|1434|28.5|75.8
84124|Legacy of Valor|55|Revered Champion|1428|39.6|28.0|Altar of Reverence|1428|39.5|27.8
84147|An Earnest Proposition|58|Deliana|1455|43.5|52.5||||||2=6
84148|An Earnest Proposition|58|Deliana|1455|43.5|52.5||||||2=6
84149|An Earnest Proposition|58|Deliana|1455|43.5|52.5||||||2=2
84150|An Earnest Proposition|58|Deliana|1455|43.5|52.5||||||2=3
84151|An Earnest Proposition|58|Deliana|1455|43.5|52.5||||||2=6
84152|An Earnest Proposition|58|Deliana|1455|43.5|52.5
84153|An Earnest Proposition|58|Deliana|1455|43.5|52.5||||||2=2
84154|An Earnest Proposition|58|Deliana|1455|43.5|52.5||||||2=2
84155|An Earnest Proposition|58|Mokvar|1454|35.0|38.0||||||2=6
84156|An Earnest Proposition|58|Mokvar|1454|35.0|38.0||||||2=6
84157|An Earnest Proposition|58|Mokvar|1454|35.0|38.0||||||2=2
84158|An Earnest Proposition|58|Mokvar|1454|35.0|38.0||||||2=6
84159|An Earnest Proposition|58|Mokvar|1454|35.0|38.0
84160|An Earnest Proposition|58|Mokvar|1454|35.0|38.0||||||2=6
84161|An Earnest Proposition|58|Mokvar|1454|35.0|38.0||||||2=2
84162|An Earnest Proposition|58|Mokvar|1454|35.0|38.0||||||2=2
84163|Just Compensation|58|Deliana|1455|43.5|52.5||||||1=3,2=2
84164|Just Compensation|58|Deliana|1455|43.5|52.5||||||1=2,2=2
84165|Just Compensation|58|Deliana|1455|43.5|52.5||||||1=6,2=3
84166|Just Compensation|58|Deliana|1455|43.5|52.5||||||1=6,2=6
84167|Just Compensation|58|Deliana|1455|43.5|52.5||||||1=2,2=6
84168|Just Compensation|58|Deliana|1455|43.5|52.5||||||1=2,2=2
84169|Just Compensation|58|Deliana|1455|43.5|52.5||||||1=6,2=3
84170|Just Compensation|58|Deliana|1455|43.5|52.5||||||1=6,2=6
84171|Just Compensation|58|Mokvar|1454|35.0|38.0||||||1=3,2=2
84172|Just Compensation|58|Mokvar|1454|35.0|38.0||||||1=2,2=2
84173|Just Compensation|58|Mokvar|1454|35.0|38.0||||||1=6,2=3
84174|Just Compensation|58|Mokvar|1454|35.0|38.0||||||1=2,2=6
84175|Just Compensation|58|Mokvar|1454|35.0|38.0||||||1=2,2=2
84176|Just Compensation|58|Mokvar|1454|35.0|38.0||||||1=2,2=2
84177|Just Compensation|58|Mokvar|1454|35.0|38.0||||||1=6,2=3
84178|Just Compensation|58|Mokvar|1454|35.0|38.0||||||1=6,2=6
84179|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.3|Deliana|1455|43.6|52.6||1=2,2=6,3=2
84180|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.3|Deliana|1455|43.6|52.6||1=6,2=6,3=2
84181|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.3|Deliana|1455|43.6|52.6||1=6,2=6,3=3
84182|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.3|Deliana|1455|43.6|52.6||2=6,3=2
84183|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.3|Deliana|1455|43.6|52.6||1=6,2=6,3=2
84184|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.3|Deliana|1455|43.6|52.6||1=3,2=6,3=6
84185|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.3|Deliana|1455|43.6|52.6||1=6,2=6,3=3
84186|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.3|Deliana|1455|43.6|52.6||1=3,2=6,3=2
84187|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.3|Mokvar|1454|35.0|38.2||1=2,2=6,3=2
84188|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.3|Mokvar|1454|35.0|38.2||1=6,2=6,3=2
84189|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.3|Mokvar|1454|35.0|38.2||1=6,2=6,3=3
84190|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.3|Mokvar|1454|35.0|38.2||1=6,2=6,3=2
84191|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.3|Mokvar|1454|35.0|38.2||1=3,2=6,3=6
84192|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.3|Mokvar|1454|35.0|38.2||1=2,2=6,3=2
84193|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.3|Mokvar|1454|35.0|38.2||1=6,2=6,3=3
84194|Anthion's Parting Words|58|Anthion Harmon|1423|26.2|11.3|Mokvar|1454|35.0|38.2||1=3,2=6,3=2
84195|Saving the Best for Last|58|Deliana|1455|43.5|52.5||||||1=3,2=2
84196|Saving the Best for Last|58|Deliana|1455|43.5|52.5||||||1=3,2=2
84197|Saving the Best for Last|58|Deliana|1455|43.5|52.5||||||1=3,2=2
84198|Saving the Best for Last|58|Deliana|1455|43.5|52.5||||||1=3,2=2
84199|Saving the Best for Last|58|Deliana|1455|43.5|52.5||||||1=3,2=2
84200|Saving the Best for Last|58|Deliana|1455|43.5|52.5||||||1=3,2=2
84201|Saving the Best for Last|58|Deliana|1455|43.5|52.5||||||1=3,2=2
84202|Saving the Best for Last|58|Deliana|1455|43.5|52.5||||||1=3,2=2
84203|Saving the Best for Last|58|Mokvar|1454|35.0|38.0||||||1=3,2=2
84204|Saving the Best for Last|58|Mokvar|1454|35.0|38.0||||||1=3,2=2
84205|Saving the Best for Last|58|Mokvar|1454|35.0|38.0||||||1=3,2=2
84206|Saving the Best for Last|58|Mokvar|1454|35.0|38.0||||||1=3,2=2
84207|Saving the Best for Last|58|Mokvar|1454|35.0|38.0||||||1=3,2=2
84208|Saving the Best for Last|58|Mokvar|1454|35.0|38.0||||||1=3,2=2
84209|Saving the Best for Last|58|Mokvar|1454|35.0|38.0||||||1=3,2=2
84210|Saving the Best for Last|58|Mokvar|1454|35.0|38.0||||||1=3,2=2
84318|Oi!|54|Orthas|1423|53.4|58.5
84319|Oh No Ye Don't!|54|Orthas|1423|53.5|58.5
84330|A Wee Bit O' Necromancy|54|Orthas|1423|53.4|58.5|Rotting Dwarf Corpse|1423|23.1|73.5||1=6
84332|A Thane's Gratitude|54|Mysterious Chest|1423|23.0|73.5
84414|Send Me On Me Way|54|Rotting Dwarf Corpse|1423|23.0|73.5|Mysterious Chest|1423|23.1|73.5
86746|The Legashi Threat|47|Ekkal|1447|42.0|38.8
86747|Legashi Horns|47|Ekkal|1447|42.0|38.8
90647|The Staff of the Mountain|54|Ketharas|2482|73.2|81.8|Tiala Whitemane|2482|68.9|50.5
90789|Scalebeard|60|Archmage Xylem|1447|29.2|40.2|Archmage Xylem|1447|29.7|40.4
92169|Paying Back the Pact|54|Tiala Whitemane|2482|68.8|50.4
92171|Taking to New Heights|54|Ketharas|2482|73.2|81.8|Skylord Omnuron|2482|54.3|63.9
92317|Stolen Life|54|Marrosis|2482|27.0|50.2|Ketharas|2482|73.3|81.9
92335|Ashes of the Legion Ascent|54|Renalard|2482|60.0|49.2|Ketharas|2482|73.3|81.9
92500|A Bit of the Sky|54|Skylord Omnuron|2482|54.2|63.8|Ketharas|2482|73.3|81.9
92612|Aid from Moonglade|54|Ketharas|2482|73.2|81.8|Dendrite Starblaze|1450|56.2|30.6
92833|Ve'han's Fall|54|Tiala Whitemane|2482|68.8|50.4
93030|The Knight of Mourning|50|Knight of Mourning|1420|17.6|67.4
93314|The Gods of the Summit|60|Jereman@Hyjal Summit|2482|85.3|33.0
93521|Challenger of the Gods|57|Bookshelf|2482|76.9|35.4|Tiala Whitemane|2482|68.9|50.5
93773|The Pact|54|Dendrite Starblaze|1450|56.2|30.4|Ketharas|2482|73.3|81.9
93848|Work Well Done|54|Tiala Whitemane|2482|68.8|50.4|Ketharas|2482|73.3|81.9
93862|Crate Return|1|Marcy Baker|1433|9.7|71.0
93925|Beads for Brerufa|54|Brerufa|2482|20.6|71.6
93952|Balance Through Strength|54|Brerufa|2482|20.6|71.6
94399|Ravasaur Provisions|58|Mor'vek|1449|71.4|73.8
94400|Silithid Intrusion|58|Mor'vek|1449|71.4|73.8
95006|Stolen Power|54|Orokai|1450|41.0|43.6|Dendrite Starblaze|1450|56.2|30.6
96075|In Demand - Blackrock Legal Records|60|Pix Xizzix|1434|28.4|75.8||||||1=2,2=2,3=1
96076|In Demand - Ancient Elven Curiosities|60|Pix Xizzix|1434|28.4|75.8||||||1=4,2=9,3=5
96087|In Demand - Plague Records|60|Pix Xizzix|1434|28.4|75.8||||||1=3,2=6,3=6
96088|In Demand - Titan Relics|60|Pix Xizzix|1434|28.4|75.8||||||1=8,2=10,3=11
96131|An Oldstone But An Old Friend|54|Curious Crow|2482|48.2|85.8|Ketharas|2482|73.3|81.9
96209|The Ancient, Orokai|54|Dendrite Starblaze|1450|56.2|30.4|Orokai|1450|41.2|43.4
96246|Blackmaw Pouches|55|Ekkal|1447|42.0|38.8||||||1=10
96265|Secret of the Barrow Deeps|60|||||Thera Duskwhisper|1452|52.9|40.4|277154=Corrupted Gemstone
96266|Secret of the Barrow Deeps|60|Thera Duskwhisper|1452|52.8|40.4
96321|The Dying God|54|Velician|2482|36.6|78.2|Curious Crow|2482|48.3|85.8
96344|Friendly Advice|60|Aisarra Nightmeadow|2482|71.0|51.2
96351|Skill Issue|60|Rhylin Stonethorn|2482|70.6|51.2|Aisarra Nightmeadow|2482|71.0|51.0
96366|Honorable Mentions|60|Aisarra Nightmeadow|2482|71.0|51.2
96404|A Useful Concoction|60|Aisarra Nightmeadow|2482|71.0|51.2
96414|Choice Ammunition|60|Aisarra Nightmeadow|2482|71.0|51.2
96415|Your Aim is Always True|60|Aisarra Nightmeadow|2482|71.0|51.2|?
96422|Dust to Dust|60|Aisarra Nightmeadow|2482|71.0|51.2
96912|Field of Honor: Week 1|60|Wizzik Dustfizz|1446|51.8|27.0
96913|Field of Honor: Week 2|60|Wizzik Dustfizz|1446|51.8|27.2
96914|Field of Honor: Week 3|60|Wizzik Dustfizz|1446|51.8|27.2
96915|Field of Honor: Week 4|60|Wizzik Dustfizz|1446|51.8|27.2
96916|Field of Honor: Week 5|60|Wizzik Dustfizz|1446|51.8|27.2
96917|Field of Honor: Week 6|60|Wizzik Dustfizz|1446|51.8|27.2
96918|Field of Honor: Week 7|60|Wizzik Dustfizz|1446|51.8|27.2
96919|Field of Honor: Week 8|60|Wizzik Dustfizz|1446|51.8|27.0
96920|Field of Honor: Week 9|60|Wizzik Dustfizz|1446|51.8|27.0
96921|Field of Honor: Week 10|60|Wizzik Dustfizz|1446|51.8|27.0
96930|The Capricious Corvid|54|Ketharas|2482|73.2|81.8|Curious Crow|2482|48.3|85.8
96931|Heading Up the Mountain|54|Curious Crow|2482|48.2|85.8|Jereman|2482|41.6|45.6
96939|The Balance of Life and Death|54|Jereman|2482|41.4|45.0|Marrosis|2482|27.0|50.1
96964|A Clever Creature|54|Jereman|2482|41.4|45.0|Renalard|2482|60.0|49.2
97168|Material Assistance|58|Eldrun Stormbreaker|1455|47.4|13.6|Eldrun Stormbreaker|1455|46.9|14.0
97169|The Darkreaver Menace|58|Eldrun Stormbreaker|1455|47.4|13.4|Eldrun Stormbreaker|1455|46.9|14.0||1=3
97174|A Worthy Endeavor|60|Alodan the Hopeful|1456|25.5|14.5|Danitha Morr|1420|22.1|44.7
97175|Due Sacrifice|60|Danitha Morr|1420|22.0|44.6|Zayus|1411|42.0|9.9
97176|Exorcising Terrordale|60|Danitha Morr|1420|22.0|44.6
97177|Acts of Mercy|60|Zayus|1454|35.2|87.6|Danitha Morr|1420|22.1|44.7
97178|Ott of Tarren Mill|60|Danitha Morr|1420|22.0|44.6|Ott|1424|60.5|26.2
97179|Collection of Goods|60|Ott|1424|60.4|26.0||||||1=6
97180|Ott's Finest Work|60|Ott|1424|60.4|26.0|Danitha Morr|1420|22.1|44.7
97182|An Offering of Vengeance|60|Danitha Morr|1420|22.0|44.6|Ancient Equine Spirit@Dire Maul|1444|60.3|31.4
97183|Blessed Arcanite Barding|60|Ancient Equine Spirit@Dire Maul|1444|60.3|31.4|Danitha Morr|1420|22.1|44.7
97184|The Divination Scryer|60|Danitha Morr|1420|22.0|44.6
97185|Justice and Retribution|60|Danitha Morr|1420|22.0|44.6
97235|A Ring of Gems|60|Nelanna Keeneye|1452|52.8|40.4
97252|Secret of the Barrow Deeps|60|Thera Duskwhisper|1452|52.8|40.4
97266|First One's Free|60|Nelanna Keeneye|1452|52.8|40.4
97267|Unsullied Owl Statuette|60|||||Thera Duskwhisper|1452|52.9|40.4|275985=Unsullied Owl Statuette
97327|Blackmaw Pouches|55|Ekkal|1447|42.0|38.8||||||1=10
97411|An Earnest Proposition|58|Mokvar|1454|35.0|38.0||||||2=3
97412|Just Compensation|58|Mokvar|1454|35.0|38.0||||||1=6,2=6
97413|Anthion's Parting Words|58|Anthion Harmon|1423|26.1|11.7|Mokvar|1454|35.0|38.2||2=6,3=2
97414|Saving the Best for Last|58|Mokvar|1454|35.0|38.0||||||1=3,2=2
97447|An Earnest Proposition|58|Deliana|1455|43.6|52.6||||||2=6
97448|Just Compensation|58|Deliana|1455|43.6|52.6||||||1=2,2=2
97449|Anthion's Parting Words|58|Anthion Harmon|1423|26.1|11.7|Deliana|1455|43.6|52.6||1=2,2=6,3=2
97450|Saving the Best for Last|58|Deliana|1455|43.6|52.6||||||1=3,2=2
98529|Junkboxes Needed|50|Fahrad|1416|84.4|80.3
98685|Libram of Binding|54|Lorekeeper Lydros@Dire Maul|1444|60.3|31.4||||||1=5
98887|Conflict at Darkspear Islands|30|Horde Warbringer|1413|64.8|35.1
98889|Conflict at Darkspear Islands|40|Horde Warbringer|1413|64.8|35.1
98891|Conflict at Darkspear Islands|50|Horde Warbringer|1413|64.8|35.1
98893|Conflict at Darkspear Islands|60|Horde Warbringer|1413|64.8|35.1
98894|Conflict at Darkspear Islands|60|Horde Warbringer|1413|64.8|35.1
98895|Darkspear Islands Clash|30|Alliance Brigadier General|1416|39.3|82.3
98897|Darkspear Islands Clash|40|Alliance Brigadier General|1416|39.3|82.3
98899|Darkspear Islands Clash|50|Alliance Brigadier General|1416|39.3|82.3
98901|Darkspear Islands Clash|60|Alliance Brigadier General|1416|39.3|82.3
98902|Darkspear Islands Clash|60|Alliance Brigadier General|1416|39.3|82.3
98905|The Battle for Darkspear Islands!|50|Brelinda McFarry|1413|63.4|58.8
98908|The Battle for Darkspear Islands!|50|Nizook Boof|1413|65.0|34.8
98918|Conquering the Isles|50|Brelinda McFarry|1413|63.3|58.8
98919|Conquering the Island|50|Nizook Boof|1413|65.0|34.9
98969|The Eyes of the Spire|60|Loren Ravenlock|2482|68.6|47.6||||||1=7,2=2,3=2
98970|The Eyes of the Spire|60|Loren Ravenlock|2482|68.6|47.6||||||1=2,2=2,3=7
98974|The Eyes of the Spire|60|Loren Ravenlock|2482|68.6|47.6||||||1=7,2=2,3=2
98979|The Weight of the World|60|Loren Ravenlock|2482|68.6|47.6||||||2=6,3=6
98981|The Weight of the World|60|Loren Ravenlock|2482|68.6|47.6||||||2=6,3=6
99004|The Weight of the World|60|Loren Ravenlock|2482|68.6|47.6||||||2=6,3=6
99008|Blood Pact|60|Loren Ravenlock|2482|68.6|47.6||||||2=5
99010|Blood Pact|60|Loren Ravenlock|2482|68.6|47.6||||||2=5
99015|Blood Pact|60|Loren Ravenlock|2482|68.6|47.6||||||2=5
99019|Heart of Flesh, Heart of Stone|60|Loren Ravenlock|2482|68.6|47.6||||||2=11,3=11
99020|Heart of Flesh, Heart of Stone|60|Loren Ravenlock|2482|68.6|47.6||||||2=11,3=11
99025|Heart of Flesh, Heart of Stone|60|Loren Ravenlock|2482|68.6|47.6||||||2=11,3=11
99027|A Kingly Tribute|60|Loren Ravenlock|2482|68.6|47.6||||||2=9
99030|A Kingly Tribute|60|Loren Ravenlock|2482|68.6|47.6||||||2=9
99033|A Kingly Tribute|60|Loren Ravenlock|2482|68.6|47.6||||||2=9
99036|The Path of Frost|60|Loren Ravenlock|2482|68.6|47.6||||||2=3,3=3
99039|The Path of Frost|60|Loren Ravenlock|2482|68.6|47.6||||||2=3,3=3
99042|The Path of Frost|60|Loren Ravenlock|2482|68.6|47.6||||||2=3,3=3
99187|The Reliquary of Tyr|50|Knight of Mourning|1420|17.6|67.4||||||1=10
99191|A Donation of Wool|12|Belanaa Windveil|1416|11.6|57.9
99192|A Donation of Silk|26|Belanaa Windveil|1416|11.6|57.9
99193|A Donation of Mageweave|40|Belanaa Windveil|1416|11.6|57.8
99194|A Donation of Runecloth|50|Belanaa Windveil|1416|11.6|57.8
99195|Additional Runecloth|50|Belanaa Windveil|1416|11.6|57.8
99196|A Donation of Wool|12|Oura Stormspinner|1412|34.2|22.4
99197|A Donation of Silk|26|Oura Stormspinner|1412|34.2|22.4
99198|A Donation of Mageweave|40|Oura Stormspinner|1412|34.2|22.4
99199|A Donation of Runecloth|50|Oura Stormspinner|1412|34.2|22.4
99200|Additional Runecloth|50|Oura Stormspinner|1412|34.2|22.4
99210|An Epic Ride|60|Veron Amberstill|1426|63.4|50.4
99211|An Epic Ride|60|Zachariah Post|1420|59.8|52.6
99212|An Epic Ride|60|Milli Featherwhistle|1426|49.2|48.0
99213|An Epic Ride|60|Katie Hunter|1429|84.0|65.4
99214|An Epic Ride|60|Lelanai|1457|38.2|15.4
99215|An Epic Ride|60|Ogunaro Wolfrunner|1454|69.2|12.6
99216|An Epic Ride|60|Genn Fairweather|2521|53.8|81.2
99217|An Epic Ride|60|Harb Clawhoof|1412|46.6|62.0
99218|An Epic Ride|60|Zjolnir|1411|55.2|75.6
99435|The Great Masquerade|50|Squire Rowe|1453|74.0|90.4|Highlord Bolvar Fordragon|1453|80.1|38.5
99600|The Darkness Below|60|Jereman@Hyjal Summit|2482|85.3|33.0
99602|The Wild King Must Die|60|Jereman@Hyjal Summit|2482|85.3|33.0
99670|Return to Jereman|54|Tiala Whitemane|2482|68.8|50.4|Jereman|2482|41.6|45.6
]]
-- the dungeons that work is in, and their doors: { map, x, y, name }
NR.sixtyDoors = {
	{ 1427, 34.8, 85.3, "Blackrock Depths" },
	{ 1427, 34.8, 85.3, "Blackrock Spire" },
	{ 1422, 69.7, 73.2, "Scholomance" },
	{ 1444, 64.8, 30.1, "Dire Maul" },
	{ 1444, 60.3, 31.4, "Dire Maul" },
	{ 1423, 26.5, 10.4, "Stratholme" },
	{ 1445, 52.6, 76.8, "Onyxia's Lair" },
	{ 1435, 69.9, 53.5, "Sunken Temple" },
	{ 1444, 62.6, 24.9, "Dire Maul" },
	{ 1447, 38.6, 33.2, "Blackmaw Hold" },
	{ 1449, 48.0, 6.0, "The Shaper's Terrace" },
}
-- who gives it to the Horde, where each side has its own: { giver, map, x, y }
NR.sixtyHorde = {
	[7562] = { "Kurgul", 1454, 47.8, 46.8 },
	[8151] = { "Ormak Grimshot", 1454, 66.1, 18.9 },
	[8233] = { "Ormok", 1454, 44.1, 54.7 },
	[8250] = { "Uthel'nay", 1454, 39.0, 86.0 },
	[8254] = { "Ur'kyo", 1454, 35.5, 87.6 },
	[8417] = { "Sorek", 1454, 80.2, 32.4 },
	[93862] = { "Dokimi", 1413, 50.1, 29.3 },
}
-- whose quest it is, by class id, where an errand has one for each class
NR.sixtyClass = {
	[6681] = 4,
	[6701] = 4,
	[7463] = 8,
	[7498] = 4,
	[7499] = 1,
	[7500] = 8,
	[7501] = 2,
	[7502] = 9,
	[7503] = 3,
	[7504] = 5,
	[7505] = 7,
	[7506] = 11,
	[7507] = { 1, 2 },
	[7508] = { 1, 2 },
	[7509] = { 1, 2 },
	[7562] = 9,
	[7563] = 9,
	[7564] = 9,
	[7581] = 9,
	[7582] = 9,
	[7583] = 9,
	[7601] = 9,
	[7602] = 9,
	[7603] = 9,
	[7623] = 9,
	[7624] = 9,
	[7625] = 9,
	[7626] = 9,
	[7627] = 9,
	[7628] = 9,
	[7629] = 9,
	[7630] = 9,
	[7631] = 9,
	[7637] = 2,
	[7638] = 2,
	[7639] = 2,
	[7640] = 2,
	[7641] = 2,
	[7642] = 2,
	[7643] = 2,
	[7644] = 2,
	[7646] = 2,
	[7647] = 2,
	[7648] = 2,
	[7667] = 7,
	[7668] = 7,
	[8151] = 3,
	[8153] = 3,
	[8231] = 3,
	[8232] = 3,
	[8233] = 4,
	[8234] = 4,
	[8235] = 4,
	[8236] = 4,
	[8250] = 8,
	[8251] = 8,
	[8252] = 8,
	[8253] = 8,
	[8254] = 5,
	[8255] = 5,
	[8256] = 5,
	[8257] = 5,
	[8258] = 7,
	[8316] = 1,
	[8376] = 2,
	[8377] = 3,
	[8378] = 4,
	[8379] = 5,
	[8380] = 7,
	[8381] = { 8, 9 },
	[8382] = 11,
	[8410] = 7,
	[8411] = 7,
	[8412] = 7,
	[8413] = 7,
	[8414] = 2,
	[8415] = 2,
	[8416] = 2,
	[8417] = 1,
	[8418] = 2,
	[8419] = 9,
	[8420] = 9,
	[8421] = 9,
	[8422] = 9,
	[8423] = 1,
	[8424] = 1,
	[8425] = 1,
	[8905] = 11,
	[8906] = 3,
	[8907] = 8,
	[8908] = 2,
	[8909] = 5,
	[8910] = 4,
	[8911] = 9,
	[8912] = 1,
	[8913] = 11,
	[8914] = 3,
	[8915] = 8,
	[8916] = 5,
	[8917] = 4,
	[8918] = 7,
	[8919] = 9,
	[8920] = 1,
	[8926] = 11,
	[8927] = 11,
	[8931] = 3,
	[8932] = 8,
	[8933] = 2,
	[8934] = 5,
	[8935] = 4,
	[8936] = 9,
	[8937] = 1,
	[8938] = 3,
	[8939] = 8,
	[8940] = 5,
	[8941] = 4,
	[8942] = 7,
	[8943] = 9,
	[8944] = 1,
	[8951] = 11,
	[8952] = 3,
	[8953] = 8,
	[8954] = 2,
	[8955] = 5,
	[8956] = 4,
	[8957] = 7,
	[8958] = 9,
	[8959] = 1,
	[8962] = { 1, 8 },
	[8963] = { 9, 11 },
	[8964] = { 3, 4 },
	[8965] = { 2, 5, 7 },
	[8966] = { 1, 8 },
	[8967] = { 9, 11 },
	[8968] = { 3, 4 },
	[8969] = { 2, 5, 7 },
	[8985] = { 1, 4 },
	[8986] = { 2, 7, 11 },
	[8987] = { 5, 8 },
	[8988] = { 3, 9 },
	[8989] = { 2, 7, 11 },
	[8990] = { 1, 4 },
	[8991] = { 5, 8 },
	[8992] = { 3, 9 },
	[9016] = 11,
	[9017] = 3,
	[9018] = 8,
	[9019] = 5,
	[9020] = 4,
	[9021] = 9,
	[9022] = 1,
	[9051] = 11,
	[9052] = 11,
	[9053] = 11,
	[9063] = 11,
	[9362] = 8,
	[9364] = 8,
	[84124] = 1,
	[84147] = 11,
	[84148] = 3,
	[84149] = 8,
	[84150] = 2,
	[84151] = 5,
	[84152] = 4,
	[84153] = 9,
	[84154] = 1,
	[84155] = 11,
	[84156] = 3,
	[84157] = 8,
	[84158] = 5,
	[84159] = 4,
	[84160] = 7,
	[84161] = 9,
	[84162] = 1,
	[84163] = 11,
	[84164] = 3,
	[84165] = 8,
	[84166] = 2,
	[84167] = 5,
	[84168] = 4,
	[84169] = 9,
	[84170] = 1,
	[84171] = 11,
	[84172] = 3,
	[84173] = 8,
	[84174] = 5,
	[84175] = 4,
	[84176] = 7,
	[84177] = 9,
	[84178] = 1,
	[84179] = 11,
	[84180] = 3,
	[84181] = 8,
	[84182] = 2,
	[84183] = 5,
	[84184] = 4,
	[84185] = 9,
	[84186] = 1,
	[84187] = 11,
	[84188] = 3,
	[84189] = 8,
	[84190] = 5,
	[84191] = 4,
	[84192] = 7,
	[84193] = 9,
	[84194] = 1,
	[84195] = 11,
	[84196] = 3,
	[84197] = 8,
	[84198] = 2,
	[84199] = 5,
	[84200] = 4,
	[84201] = 9,
	[84202] = 1,
	[84203] = 11,
	[84204] = 3,
	[84205] = 8,
	[84206] = 5,
	[84207] = 4,
	[84208] = 7,
	[84209] = 9,
	[84210] = 1,
	[84318] = 2,
	[84319] = 2,
	[84330] = 2,
	[84332] = 2,
	[84414] = 2,
	[90789] = 8,
	[93030] = 2,
	[97168] = 7,
	[97169] = 7,
	[97174] = 2,
	[97175] = 2,
	[97176] = 2,
	[97177] = 2,
	[97178] = 2,
	[97179] = 2,
	[97180] = 2,
	[97182] = 2,
	[97183] = 2,
	[97184] = 2,
	[97185] = 2,
	[97411] = 2,
	[97412] = 2,
	[97413] = 2,
	[97414] = 2,
	[97447] = 7,
	[97448] = 7,
	[97449] = 7,
	[97450] = 7,
	[99187] = 2,
}
-- hand-ins you can do again (true), and the quests that only open them for a reputation (its goal)
NR.sixtyOnly = {
	[4970] = true,
	[5201] = true,
	[5215] = "argent",
	[5216] = "argent",
	[5217] = "argent",
	[5218] = true,
	[5219] = "argent",
	[5220] = "argent",
	[5221] = true,
	[5222] = "argent",
	[5223] = "argent",
	[5224] = true,
	[5228] = "argent",
	[5229] = "argent",
	[5230] = "argent",
	[5231] = "argent",
	[5232] = "argent",
	[5233] = "argent",
	[5234] = "argent",
	[5401] = "argent",
	[5402] = true,
	[5403] = true,
	[5404] = true,
	[5405] = "argent",
	[5406] = true,
	[5407] = true,
	[5408] = true,
	[5503] = "argent",
	[5508] = true,
	[5509] = true,
	[5510] = true,
	[5529] = "argent",
	[5582] = true,
	[5981] = true,
	[6681] = "ravenholdt",
	[6701] = true,
	[7481] = "shendralar",
	[7482] = "shendralar",
	[7483] = true,
	[7484] = true,
	[7485] = true,
	[7791] = "stormwind",
	[7792] = "darnassus",
	[7793] = "stormwind",
	[7794] = "stormwind",
	[7795] = "stormwind",
	[7796] = true,
	[7798] = "darnassus",
	[7799] = "darnassus",
	[7800] = "darnassus",
	[7801] = true,
	[7802] = "ironforge",
	[7803] = "ironforge",
	[7804] = "ironforge",
	[7805] = "ironforge",
	[7806] = true,
	[7807] = "gnomeregan",
	[7808] = "gnomeregan",
	[7809] = "gnomeregan",
	[7811] = "gnomeregan",
	[7812] = true,
	[7813] = "undercity",
	[7814] = "undercity",
	[7817] = "undercity",
	[7818] = "undercity",
	[7819] = true,
	[7820] = "thunderbluff",
	[7821] = "thunderbluff",
	[7822] = "thunderbluff",
	[7823] = "thunderbluff",
	[7824] = "orgrimmar",
	[7825] = true,
	[7826] = "orgrimmar",
	[7827] = "orgrimmar",
	[7831] = "orgrimmar",
	[7832] = true,
	[7833] = "trolls",
	[7834] = "trolls",
	[7835] = "trolls",
	[7836] = "trolls",
	[7837] = true,
	[8249] = true,
	[8367] = "darkspear",
	[8368] = "warsong",
	[8369] = "frostwolf",
	[8370] = "defilers",
	[8371] = "theramore",
	[8372] = "silverwing",
	[8374] = "arathor",
	[8375] = "stormpike",
	[8383] = true,
	[8385] = true,
	[8387] = true,
	[8388] = true,
	[8393] = "arathor",
	[8394] = "arathor",
	[8395] = "arathor",
	[8396] = "arathor",
	[8398] = true,
	[8399] = "silverwing",
	[8400] = "silverwing",
	[8401] = "silverwing",
	[8402] = "silverwing",
	[8403] = "silverwing",
	[8408] = true,
	[8426] = "warsong",
	[8427] = "warsong",
	[8428] = "warsong",
	[8429] = "warsong",
	[8430] = "warsong",
	[8435] = true,
	[8436] = "defilers",
	[8437] = "defilers",
	[8438] = "defilers",
	[8439] = "defilers",
	[8443] = true,
	[8460] = "timbermaw",
	[8461] = "timbermaw",
	[8464] = "timbermaw",
	[8466] = true,
	[8467] = true,
	[8469] = true,
	[86746] = "timbermaw",
	[86747] = true,
	[93862] = true,
	[93925] = true,
	[93952] = "barkskin",
	[94399] = true,
	[94400] = true,
	[96246] = true,
	[97327] = "timbermaw",
	[98529] = true,
	[98685] = true,
	[98887] = "darkspear",
	[98889] = "darkspear",
	[98891] = "darkspear",
	[98893] = "darkspear",
	[98894] = true,
	[98895] = "theramore",
	[98897] = "theramore",
	[98899] = "theramore",
	[98901] = "theramore",
	[98902] = true,
	[98969] = true,
	[98970] = true,
	[98974] = true,
	[98979] = true,
	[98981] = true,
	[99004] = true,
	[99008] = true,
	[99010] = true,
	[99015] = true,
	[99019] = true,
	[99020] = true,
	[99025] = true,
	[99027] = true,
	[99030] = true,
	[99033] = true,
	[99036] = true,
	[99039] = true,
	[99042] = true,
	[99191] = "highorder",
	[99192] = "highorder",
	[99193] = "highorder",
	[99194] = "highorder",
	[99195] = true,
	[99196] = "windshapers",
	[99197] = "windshapers",
	[99198] = "windshapers",
	[99199] = "windshapers",
	[99200] = true,
}
-- what the hand-ins take: { name, true when something drops it, who has it, where }
NR.sixtyItems = {
	[11446] = { "A Crumpled Up Note", false, "the enemies", "Blackrock Depths" },
	[12363] = { "Arcane Crystal", true },
	[12622] = { "Shardtooth Meat", true },
	[12623] = { "Chillwind Meat", true },
	[12735] = { "Frayed Abomination Stitching", true },
	[12753] = { "Skin of Shadow", true },
	[12840] = { "Minion's Scourgestone", true },
	[12841] = { "Invader's Scourgestone", true },
	[12843] = { "Corruptor's Scourgestone", true },
	[12938] = { "Blood of Heroes", true },
	[13320] = { "Arcane Quickener", true },
	[13356] = { "Somatic Intensifier", true },
	[13357] = { "Osseous Agitator", true },
	[13920] = { "Healthy Dragon Scale", true },
	[14047] = { "Runecloth", true },
	[14344] = { "Large Brilliant Shard", false },
	[16885] = { "Heavy Junkbox", true },
	[17124] = { "Syndicate Emblem", true },
	[18332] = { "Libram of Rapidity", true },
	[18333] = { "Libram of Focus", true },
	[18334] = { "Libram of Protection", true },
	[18335] = { "Pristine Black Diamond", true },
	[18356] = { "Garona: A Study on Stealth and Treachery", false, "any boss", "Dire Maul" },
	[18357] = { "Codex of Defense", false, "any boss", "Dire Maul" },
	[18358] = { "The Arcanist's Cookbook", false, "any boss", "Dire Maul" },
	[18359] = { "The Light and How to Swing It", false, "any boss", "Dire Maul" },
	[18360] = { "Harnessing Shadows", false, "any boss", "Dire Maul" },
	[18361] = { "The Greatest Race of Hunters", false, "any boss", "Dire Maul" },
	[18362] = { "Holy Bologna: What the Light Won't Tell You", false, "any boss", "Dire Maul" },
	[18363] = { "Frost Shock and You", false, "any boss", "Dire Maul" },
	[18364] = { "The Emerald Dream", false, "any boss", "Dire Maul" },
	[18401] = { "Nostro's Compendium of Dragon Slaying", false, "any boss", "Dire Maul" },
	[18422] = { "Head of Onyxia", false, "Onyxia", "Onyxia's Lair" },
	[18423] = { "Head of Onyxia", false, "Onyxia", "Onyxia's Lair" },
	[20558] = { "Warsong Gulch Mark of Honor", false },
	[20559] = { "Arathi Basin Mark of Honor", false },
	[20560] = { "Alterac Valley Mark of Honor", false },
	[21377] = { "Deadwood Headdress Feather", true },
	[21383] = { "Winterfall Spirit Beads", true },
	[235256] = { "Severed Legashi Horn", true },
	[262917] = { "Notarized Shipping Container", false },
	[263439] = { "Deadwood Tribal Beads", true },
	[264360] = { "Diemetradon Meat", false, "the diemetradons", "Un'Goro Crater" },
	[264361] = { "Pterrordax Meat", false, "the pterrordaxes", "Un'Goro Crater" },
	[273050] = { "Blackmaw Pouch", true },
	[274895] = { "Darkspear Islands Mark of Honor", false },
	[275985] = { "Unsullied Owl Statuette", false, "the enemies", "The Barrow Deeps" },
	[277154] = { "Corrupted Gemstone", false, "the bosses", "The Barrow Deeps" },
	[279024] = { "Corrupted Chestguard of the Warden", false, "The Wild King", "Hyjal Summit" },
	[279025] = { "Corrupted Chestguard of the Sentinel", false, "The Wild King", "Hyjal Summit" },
	[279026] = { "Corrupted Chestguard of the Harbinger", false, "The Wild King", "Hyjal Summit" },
	[279028] = { "Corrupted Pauldrons of the Warden", false, "Kathris the Haunted", "Hyjal Summit" },
	[279029] = { "Corrupted Pauldrons of the Sentinel", false, "Kathris the Haunted", "Hyjal Summit" },
	[279030] = { "Corrupted Pauldrons of the Harbinger", false, "Kathris the Haunted", "Hyjal Summit" },
	[279031] = { "Corrupted Helm of the Warden", false, "Onyxia", "Onyxia's Lair" },
	[279032] = { "Corrupted Helm of the Sentinel", false, "Onyxia", "Onyxia's Lair" },
	[279033] = { "Corrupted Helm of the Harbinger", false, "Onyxia", "Onyxia's Lair" },
	[279034] = { "Corrupted Gloves of the Warden", false, "Ravus", "The Barrow Deeps" },
	[279035] = { "Corrupted Gloves of the Sentinel", false, "Ravus", "The Barrow Deeps" },
	[279036] = { "Corrupted Gloves of the Harbinger", false, "Ravus", "The Barrow Deeps" },
	[279037] = { "Corrupted Leggings of the Warden", false, "Cache of the Warden", "The Barrow Deeps" },
	[279038] = { "Corrupted Leggings of the Sentinel", false, "Cache of the Warden", "The Barrow Deeps" },
	[279039] = { "Corrupted Leggings of the Harbinger", false, "Cache of the Warden", "The Barrow Deeps" },
	[279040] = { "Corrupted Boots of the Warden", false, "Tracker Stillwind", "Hyjal Summit" },
	[279041] = { "Corrupted Boots of the Sentinel", false, "Tracker Stillwind", "Hyjal Summit" },
	[279042] = { "Corrupted Boots of the Harbinger", false, "Tracker Stillwind", "Hyjal Summit" },
	[282712] = { "Libram of Binding", false, "the creatures", "Dire Maul" },
	[285808] = { "Eye of Blackhand", true, "Warchief Rend Blackhand", "Upper Blackrock Spire" },
	[285868] = { "Eye of Drakkisath", true, "General Drakkisath", "Upper Blackrock Spire" },
	[285872] = { "Mantle of the Grand Crusader", false, "Balnazzar", "Stratholme" },
	[285873] = { "Shattered Pauldron of Rivendare", false, "Baron Rivendare", "Stratholme" },
	[285949] = { "Blood of Immol'thar", true, "Immol'thar", "Dire Maul" },
	[285951] = { "Direhorn Matriarch's Heart", false, "Direhorn Matriarch", "The Shaper's Terrace" },
	[285952] = { "Stone Heart of the Watcher", false, "Nanaya", "The Shaper's Terrace" },
	[285953] = { "Crown Jewels of Eldre'Thalas", false, "the Gordok tribute", "Dire Maul" },
	[285960] = { "Everfrost Sample", false, "Ras Frostwhisper", "Scholomance" },
	[285962] = { "Gandling's Signet Ring", false, "Darkmaster Gandling", "Scholomance" },
}
-- and what more than one of them is called
NR.sixtyMany = { [12840] = "Minion's Scourgestones", [12841] = "Invader's Scourgestones", [13356] = "Somatic Intensifiers", [13357] = "Osseous Agitators", [14344] = "Large Brilliant Shards", [16885] = "Heavy Junkboxes", [20558] = "Marks of Honor", [20559] = "Marks of Honor", [20560] = "Marks of Honor", [21377] = "Deadwood Headdress Feathers", [235256] = "Severed Legashi Horns", [273050] = "Blackmaw Pouches", [274895] = "Marks of Honor" }
-- what this week's In Demand can ask, by its quest: { item, name, boss, the boss for short, dungeon, the dungeon for short }
NR.sixtyPix = {
	[96075] = { { 272017, "Nefarion's Remit", "General Drakkisath", "Drakkisath", "Blackrock Spire", "Spire" }, { 272018, "Overseer's License", "Overlord Wyrmthalak", "Wyrmthalak", "Blackrock Spire", "Spire" }, { 272019, "Bronzebeard Wedding Contract", "Emperor Dagran Thaurissan", "Thaurissan", "Blackrock Depths", "Depths" } },
	[96076] = { { 272020, "Felvine Seed", "Alzzin the Wildshaper", "Alzzin", "Dire Maul", "Dire Maul" }, { 272021, "Ancient Memento", "Prince Tortheldrin", "Tortheldrin", "Dire Maul", "Dire Maul" }, { 272022, "Earthstone Diamond Pinky Ring", "King Gordok", "King Gordok", "Dire Maul", "Dire Maul" } },
	[96087] = { { 272023, "Headmaster's Records", "Darkmaster Gandling", "Gandling", "Scholomance", "Scholomance" }, { 272024, "Grain Shipment Records", "Baron Rivendare", "Rivendare", "Stratholme", "Stratholme" }, { 272025, "Dathrohan's Correspondence", "Grand Crusader Dathrohan", "Dathrohan", "Stratholme", "Stratholme" } },
	[96088] = { { 272026, "Ysera's Tear", "Shade of Eranikus", "Eranikus", "Sunken Temple", "Sunken Temple" }, { 272027, "Mark of Xavius", "Varrox Bleakhoof", "Varrox", "Blackmaw Hold", "Blackmaw Hold" }, { 272028, "Freya's Sigil", "Nanaya", "Nanaya", "The Shaper's Terrace", "Terrace" } },
}
-- what a quest wants before it is offered: { faction, points }
NR.sixtyNeed = {
	[5504] = { 529, 21000 },
	[5507] = { 529, 21000 },
	[5513] = { 529, 21000 },
	[5517] = { 529, 42000 },
	[5521] = { 529, 42000 },
	[5524] = { 529, 42000 },
	[7163] = { 729, 3000 },
	[7164] = { 729, 9000 },
	[7165] = { 729, 21000 },
	[7166] = { 729, 42000 },
	[7167] = { 729, 42998 },
	[7168] = { 730, 3000 },
	[7169] = { 730, 9000 },
	[7170] = { 730, 21000 },
	[7171] = { 730, 42000 },
	[7172] = { 730, 42998 },
	[8114] = { 509, 3000 },
	[8115] = { 509, 42000 },
	[8121] = { 510, 3000 },
	[8122] = { 510, 42000 },
	[96344] = { 2765, 3000 },
	[96351] = { 2765, 3000 },
	[96404] = { 2765, 3000 },
	[96414] = { 2765, 3000 },
	[96415] = { 2765, 9000 },
	[96422] = { 2765, 3000 },
	[97235] = { 2819, 3000 },
}
-- the raid set: which token is yours by class, { slot, tokens, quests, finds }, and the pieces of your sets in the same order
NR.sixtySet = { token = { [1] = 1, [2] = 2, [3] = 3, [4] = 2, [5] = 2, [7] = 1, [8] = 3, [9] = 1, [11] = 3 },
	pieces = {
		{ "Helm", { 279033, 279032, 279031 }, { 98969, 98974, 98970 }, { 285808, 285868 } },
		{ "Shoulders", { 279030, 279029, 279028 }, { 98981, 98979, 99004 }, { 285872, 285873 } },
		{ "Chest", { 279026, 279025, 279024 }, { 99019, 99025, 99020 }, { 285951, 285952 } },
		{ "Gloves", { 279036, 279035, 279034 }, { 99015, 99010, 99008 }, { 285949 } },
		{ "Legs", { 279039, 279038, 279037 }, { 99027, 99030, 99033 }, { 285953 } },
		{ "Boots", { 279042, 279041, 279040 }, { 99036, 99039, 99042 }, { 285960, 285962 } },
	},
	sets = { [1] = "280904 280903 280902 280899 280901 280900 280910 280909 280908 280905 280907 280906", [2] = "280930 280929 280928 280925 280927 280926 280936 280935 280934 280931 280933 280932 280937 280942 280941 280938 280940 280939", [3] = "280898 280897 280896 280893 280895 280894", [4] = "280877 280876 280879 280875 280872 280878", [5] = "280918 280917 280912 280913 280915 280914 280924 280923 280919 280920 280922 280921", [7] = "280951 280944 280950 280949 280947 280945 280957 280956 280955 280952 280954 280953 280963 280962 280961 280958 280960 280959", [8] = "280455 280454 280450 280451 280453 280452", [9] = "280887 280882 280883 280888 280886 280889", [11] = "280977 280976 280974 280965 280971 280967 280986 280987 280988 280991 280989 280990 280998 280999 281000 281003 281001 281002 280992 280993 280994 280997 280995 280996" } }
-- Honor gear: { price, mark, how many } by slot, the pieces of each class in that order, and the arms { price, mark, how many, A, H }
NR.sixtyHonor = { id = 1792,
	slots = { { 9000, 20560, 15 }, { 6350, 20559, 10 }, { 9350, 20559, 15 }, { 7500, 20558, 10 }, { 9000, 20558, 15 }, { 7500, 274895, 10 }, { 4500, 20558, 10 }, { 6000, 20559, 10 } },
	A = { [1] = "272738 272741 272739 272717 272740 272716 272828 273325", [2] = "272854 272855 272852 273363 272853 273365 273364 273366 272743 272745 272742 272719 272744 272718 272721 272720", [3] = "272737 272736 272734 272715 272735 272713 272830 272712", [4] = "272727 272729 272726 272708 272728 272704 272706 272710", [5] = "272677 272678 273448 273445 273447 273443 273444 273449 272814 272817 272816 272812 272815 272810 272811 272813", [7] = "274196 274181 274194 274177 274180 274192 274182 274214 274178 274197 274179 274193 274195 274176 274215 274225 274218 274222 274219 274220 274221 274217 274223 274224", [8] = "272725 272724 272722 272703 272723 272701 272702 272700", [9] = "272671 272801 272800 272796 272657 272794 272795 272797", [11] = "273374 273375 273380 273377 273373 273379 272834 273378 272733 272732 272730 272709 272731 272705 272707 272711 272669 272670 273371 273368 272656 273370 272835 273369" },
	H = { [1] = "272480 272637 272479 272478 272481 272477 272579 273324", [2] = "274246 274247 274244 274256 274245 274258 274257 274259 274231 274233 274230 274227 274232 274226 274229 274228", [3] = "272491 272640 272490 272495 272492 272496 272483 272494", [4] = "272474 272475 272473 272467 272476 272608 272465 272468", [5] = "272649 272650 272634 272619 272663 272611 273450 275437 272562 272565 272564 272569 272563 272568 272567 272566", [7] = "272647 272489 272625 272485 272488 272609 272497 273352 272486 272648 272487 272617 272636 272484 273353 273372 273356 273360 273357 273358 273359 273355 273361 273362", [8] = "272457 272680 272459 272455 272458 272453 272454 272456", [9] = "272643 272549 272548 272553 272630 272552 272551 272550", [11] = "272641 272642 272626 272464 272627 272606 272461 273367 272471 272469 272472 272614 272470 272462 272582 272463 273386 273387 273384 273382 273385 273383 273381 273388" },
	arms = { { 4500, 20559, 10, "272698 272699", "272578 272589" }, { 7500, 274895, 10, "274969", "274968" }, { 10500, 274895, 10, "272838 278468 278158 278157", "278469 272591 272685 272686" }, { 12000, 274895, 10, "272841 272843 272846 272839 272845 272693 272856 272847 272842 272844 272859 272857", "272681 272452 272600 272592 272595 272598 272684 272596 272594 272597 272683 272599" }, { 22500, 20560, 20, "272848 272851 272858 272849 272850 272840", "272593 272682 272604 272602 272601 272603" } },
	marks = { [20558] = "Warsong Gulch", [20559] = "Arathi Basin", [20560] = "Alterac Valley", [274895] = "Darkspear Islands" },
	vendor = { A = { "Captain Dirgehammer", 1453, 75.9, 66.9 }, H = { "Lady Palanseer", 1454, 37.1, 64.8 } } }
-- mounts worth chasing: { item, spell, name, how, side }
NR.sixtyMounts = {
	{ 13335, 17481, "Deathcharger's Reins", "Baron Rivendare in Stratholme" },
	{ 280603, 1309381, "Mossmane Groverunner", "The Wild King in Hyjal Summit" },
	{ 280579, 1309271, "Shadowsong Prowler", "The Watchers at Exalted, 200 gold" },
	{ 262766, 1301636, "Reins of the Pack Kodo", "Azeroth Commerce Authority at Exalted", "A" },
	{ 262766, 1301636, "Reins of the Pack Kodo", "Durotar Supply and Logistics at Exalted", "H" },
	{ 13086, 17229, "Reins of the Winterspring Frostsaber", "Wintersaber Trainers at Exalted", "A" },
	{ 46102, 64659, "Whistle of the Venomhide Ravasaur", "Ravasaur Trainers at Exalted", "H" },
	{ 19030, 23510, "Stormpike Battle Charger", "Stormpike Guard at Exalted", "A" },
	{ 19029, 23509, "Horn of the Frostwolf Howler", "Frostwolf Clan at Exalted", "H" },
	{ 277718, 1302661, "Reins of the Spectral Bear", "55 Legacy Points" },
}
-- the secret, a step a line, read only once somebody looks (X.hunt): name|words before it|map|x|y|who|what to do|what shows it is done
NR.sixtyHunt = [[
Night Watchman's Torch|Get the |1431|45.6|79.0|a dead Night Watch Guard|Dead Night Watch Guards lie in several places. Click one and take the torch from his hand.|items=280612,272313,282315 quests=93161
Ancient Heirloom|Get the |2521|41.7|23.4|the Ancient Heirloom|A ring, on the top floor of the tower in Thendal Village. Airships go to the island from Dalaran and Mulgore. Keep it: it shows you what others can't see.|items=264908
Ancient Hilt|Get the |2521|58.1|24.1|the Ancient Hilt|At the back of the Ruins of Ban'aethal. Altairus guards it: pull him and run until he flies off. Then equip your torch there to see the hilt.|items=272313,282315 quests=93161
Ancient Skyborne Blade|Get the |2521|47.5|71.5|the Ancient Skyborne Blade|A small blue light on the ground, in one of five spots: 47.5, 71.5 or 48.9, 72.7 or 50.4, 44.3 or 66.3, 43.2 or 59.9, 82.2.|items=264501,276188 quests=97029
Eluvi'ana|Get |2521|65.8|74.4|Ealaane Nimbuswalker|Bring the hilt and the blade to Ealaane Nimbuswalker. She gives you this sword. Keep it, and keep the hilt she hands back.|items=276188 quests=97029
Clouded Water Globe|Get the |1439|59.2|22.6|the Fathom Stone|Naga in the Ruins of Mathystra drop amulet fragments. Put 20 together at the Fathom Stone, down the spiral stairs. Use the amulet and kill Baron Marinous, a level 21 elite.|side=A items=279275 quests=98028
Strange Water Globe|Get the |1440|14.5|14.2|Blackfathom Deeps|Baron Aquanis in Blackfathom Deeps drops it. He comes up when somebody on the quest Amongst the Ruins takes the Fathom Stone.|side=H items=16782 quests=6922,909
Befouled Water Globe|Get the |1439|43.5|76.3|Onu|Hand the Clouded Water Globe to Onu in the Grove of the Ancients. Then talk to him again and ask for it back.|side=A items=282337 start=6
Befouled Water Globe|Get the |1440|11.6|34.3|Je'neu Sancrea|Hand the Strange Water Globe to Je'neu Sancrea at Zoram'gar Outpost. Then talk to him again and ask for it back.|side=H items=282337 start=6
The Highborne Spirit|Talk to |1440|15.7|19.4|the Highborne Spirit|Wear the Ancient Heirloom, or you will not see him. He stands on the Zoram Strand and tells you about a tome.|talk=273642,282337 start=6
Narassin's Tome|Get |1439|56.4|26.5|Athrikus Narassin|Kill Athrikus Narassin at the top of the Tower of Althalaxx. His key opens the strongbox behind him.|items=282404 start=6
The Highborne Spirit again|Talk to |1440|15.7|19.4|the Highborne Spirit|Show the tome to the Highborne Spirit. Wear the Ancient Heirloom again.|talk=273642,282404 start=6
Mordent Evenshade|Talk to |2652|35.0|46.6|Mordent Evenshade|Give him the tome and show him the rest. Don't skip him: the Tears of Anguish only drop after this.|quests=98642 items=282431 all=1
Star of Elune|Get the |1444|58.5|71.6|the Shen'dralar Vault|Bring four friends who wear the ring too. In the vault in the Ruins of Isildien, four of you throw the four switches within 15 seconds and the fifth opens it.|items=282548
Abyssal Mote|Get the |1447|66.0|54.1|the Abyssal Chest|First finish the quest Azsharite. The quests for it start with Kirith the Damned in the Blasted Lands. Then open the chest. It is under water.|items=282547
Tears of Anguish|Get 20 |1452|53.6|43.2|Lake Kel'Theril|The ghosts on Lake Kel'Theril drop them: Suffering and Anguished Highborne. Not every ghost has one.|items=282431 many=20
Cleansed Water Globe|Get the |2482|72.7|37.2|the Shrine of Coalescence|Bring the star, the mote and the 20 tears to the Shrine of Coalescence. There, use the globe in your bags.|items=282699 all=1 keep=1
Royal Seal of Eldre'Thalas|Get your |1444|60.3|31.4|the west of Dire Maul|Prince Tortheldrin only talks to you if you have it. You get it from your class quest in the Dire Maul library: see Class quests at 60.|items=18465,18466,18467,18468,18469,18470,18471,18472,18473
Prince Tortheldrin|Talk to |1444|60.3|31.4|the west of Dire Maul|Don't fight him yet. Show him Eluvi'ana, the hilt and the clean globe, and he sends you to his library.|talk=11486,282699
Arcanum of Binding|Get the |1444|60.3|31.4|the west of Dire Maul|Lorekeeper Lydros makes it. Bring a Libram of Binding, which mobs in Dire Maul drop, a Pristine Black Diamond, 2 Large Brilliant Shards and an Arcane Crystal.|items=282707 quests=98685,98715
Scrawled Note|Get the |1444|60.3|31.4|the west of Dire Maul|Use the Arcanum of Binding on the Ancient Hilt. Then talk to Prince Tortheldrin again.|items=283387 all=1
Eluvi'tor|Get |2521|58.1|24.1|Altairus|Bring a raid. Place the hilt in front of Altairus. While his breath hits it, one of you uses Eluvi'ana on it and another Quel'Serrar. Everyone with a bound hilt gets the sword.|items=284042 all=1
]]
-- Legacy challenges: { what, first and last achievement of each run, the same of their twins }
NR.sixtyLegacy = {
	{ "Every class at 25, 45 and 60", { 61499, 61504, 61989, 61989, 61992, 62011 }, { 63969, 63995 } },
	{ "Crafts at 150, 225 and 300", { 62012, 62026, 62028, 62030 }, { 63996, 64013 } },
	{ "Every dungeon, in three groups", { 62031, 62033 }, { 64016, 64018 } },
	{ "Raids cleared", { 62034, 62035, 64030, 64030 }, { 64019, 64020, 64030, 64030 } },
	{ "Dungeon armor, the whole chain", { 62054, 62054 }, { 64014, 64014 } },
	{ "Every zone explored", { 62382, 62382 }, { 64015, 64015 } },
	{ "PvP ranks 3, 7, 10, 13 and 14", { 62041, 62045 }, { 64021, 64025 } },
	{ "Exalted in each battleground", { 62046, 62049 }, { 64026, 64029 } },
	{ "Field of Honor, weeks 4, 7 and 10", { 63340, 63342 }, { 64031, 64033 } },
}
NR.sixtyCoins = { id = 3469, first = 83934,
	places = {
		{ "Blackrock Spire", { { 83947, "Highlord Omokk" }, { 83948, "Shadow Hunter Vosh'gajin" }, { 83949, "War Master Voone" }, { 83950, "Mother Smolderweb" }, { 83951, "Urok Doomhowl" }, { 83952, "Gizrul the Slavener" }, { 83953, "Halycon" }, { 83954, "Overlord Wyrmthalak" } }, 229 },
		{ "Blackrock Depths", { { 83940, "Lord Incendius" }, { 83946, "Fineous Darkvire" }, { 83945, "Bael'Gar" }, { 83943, "General Angerforge" }, { 83942, "Golem Lord Argelmach" }, { 83944, "Hurley Blackbreath" }, { 83941, "Phalanx" }, { 83938, "Magmus" }, { 83937, "Emperor Dagran Thaurissan" } }, 230 },
		{ "Stratholme", { { 83984, "Ezra Grimm" }, { 83985, "The Unforgiven" }, { 83987, "Timmy the Cruel" }, { 83988, "Malor the Zealous" }, { 83990, "Cannon Master Willey" }, { 83991, "Archivist Galford" }, { 83992, "Balnazzar" }, { 83993, "Magistrate Barthilas" }, { 83994, "Nerub'enkan" }, { 83995, "Maleki the Pallid" }, { 83996, "Baroness Anastari" }, { 83997, "Ramstein the Gorger" }, { 83998, "Baron Rivendare" } }, 329 },
		{ "Sunken Temple", { { 96185, "Atal'alarion" }, { 96186, "Jammal'an the Prophet" }, { 96187, "Dreamscythe" }, { 96188, "Morphaz" }, { 96189, "Shade of Eranikus" }, { 96190, "Avatar of Hakkar" } }, 109 },
		{ "Blackmaw Hold", { { 96193, "Withermaw" }, { 96192, "Impaan the Imprisoner" }, { 96191, "Bonesnout the Unbroken" }, { 96196, "Unbound Spirit" }, { 96195, "Elder Shaman Bloodmane" }, { 96194, "Blackmaw Behemoth" }, { 96197, "Varrox Bleakhoof" } }, 2974 },
		{ "Scholomance", {  }, 289 },
		{ "Dire Maul", {  }, 429 },
		{ "The Shaper's Terrace", {  }, 3001 },
	},
	wares = {
		{ 272427, 50, { 11 }, "Howling Idol" },
		{ 272428, 50, { 11 }, "Enraged Idol" },
		{ 272429, 50, { 11 }, "Idol of Synthesis" },
		{ 272430, 50, { 11 }, "Swarming Idol" },
		{ 272431, 50, { 7 }, "Tidal Totem" },
		{ 272432, 50, { 7 }, "Totem of the Maelstrom" },
		{ 272433, 50, { 7 }, "Burning Totem" },
		{ 272434, 50, { 2 }, "Sentinel's Libram" },
		{ 272435, 50, { 2 }, "Libram of Law" },
		{ 272436, 50, { 2 }, "Libram of Economy" },
		{ 272406, 75, false, "Channeler's Ring" },
		{ 272407, 75, false, "Blessed Band of Light" },
		{ 272408, 75, false, "Cutthroat's Signet" },
		{ 272409, 75, false, "Ring of Awareness" },
		{ 272411, 75, false, "Arcanoweave Cloak" },
		{ 272413, 75, false, "Drape of Recovery" },
		{ 272414, 75, false, "Howler's Furs" },
		{ 272415, 75, false, "Stalwart Cloak" },
		{ 272393, 100, { 5, 8, 9 }, "Magician's Cord" },
		{ 272394, 100, { 5 }, "Penitent's Cinch" },
		{ 272395, 100, { 4 }, "Assassin's Waistguard" },
		{ 272396, 100, { 11 }, "Shifter's Belt" },
		{ 272398, 100, { 11 }, "Caretaker's Cord" },
		{ 272401, 100, { 11 }, "Elunite Cord" },
		{ 272397, 100, { 3 }, "Ranger's Belt" },
		{ 272399, 100, { 7 }, "Stormseeker's Girdle" },
		{ 272402, 100, { 7 }, "Prophet's Waistcord" },
		{ 272410, 100, { 7 }, "Windseeker's Belt" },
		{ 272403, 100, { 1 }, "Valiant's Waistguard" },
		{ 272404, 100, { 2 }, "Vindicator's Belt" },
		{ 272405, 100, { 2 }, "Redeemer's Waistcord" },
		{ 272437, 125, false, "Adaptive Combat Assistant" },
		{ 272438, 125, false, "Weakness Analyzer" },
		{ 272439, 125, false, "Serenity Field" },
		{ 272440, 125, false, "Defender's Grip Stabilizer" },
		{ 293714, 5, false, "Damaged Undermine Supply Crate", true },
	} }
-- a first donation asks for more than you may carry: { item, how many, its name }
NR.sixtyBring = {
	[5504] = { 12844, 10, "Valor Tokens" },
	[5507] = { 12844, 10, "Valor Tokens" },
	[5513] = { 12844, 10, "Valor Tokens" },
	[5517] = { 12844, 25, "Valor Tokens" },
	[5521] = { 12844, 25, "Valor Tokens" },
	[5524] = { 12844, 25, "Valor Tokens" },
	[7791] = { 2592, 60, "Wool Cloth" },
	[7792] = { 2592, 60, "Wool Cloth" },
	[7793] = { 4306, 60, "Silk Cloth" },
	[7794] = { 4338, 60, "Mageweave Cloth" },
	[7795] = { 14047, 60, "Runecloth" },
	[7798] = { 4306, 60, "Silk Cloth" },
	[7799] = { 4338, 60, "Mageweave Cloth" },
	[7800] = { 14047, 60, "Runecloth" },
	[7802] = { 2592, 60, "Wool Cloth" },
	[7803] = { 4306, 60, "Silk Cloth" },
	[7804] = { 4338, 60, "Mageweave Cloth" },
	[7805] = { 14047, 60, "Runecloth" },
	[7807] = { 2592, 60, "Wool Cloth" },
	[7808] = { 4306, 60, "Silk Cloth" },
	[7809] = { 4338, 60, "Mageweave Cloth" },
	[7811] = { 14047, 60, "Runecloth" },
	[7813] = { 2592, 60, "Wool Cloth" },
	[7814] = { 4306, 60, "Silk Cloth" },
	[7817] = { 4338, 60, "Mageweave Cloth" },
	[7818] = { 14047, 60, "Runecloth" },
	[7820] = { 2592, 60, "Wool Cloth" },
	[7821] = { 4306, 60, "Silk Cloth" },
	[7822] = { 4338, 60, "Mageweave Cloth" },
	[7823] = { 14047, 60, "Runecloth" },
	[7824] = { 14047, 60, "Runecloth" },
	[7826] = { 2592, 60, "Wool Cloth" },
	[7827] = { 4306, 60, "Silk Cloth" },
	[7831] = { 4338, 60, "Mageweave Cloth" },
	[7833] = { 2592, 60, "Wool Cloth" },
	[7834] = { 4306, 60, "Silk Cloth" },
	[7835] = { 4338, 60, "Mageweave Cloth" },
	[7836] = { 14047, 60, "Runecloth" },
	[97235] = { 12655, 8, "Enchanted Thorium Bars" },
	[99191] = { 2592, 60, "Wool Cloth" },
	[99192] = { 4306, 60, "Silk Cloth" },
	[99193] = { 4338, 60, "Mageweave Cloth" },
	[99194] = { 14047, 60, "Runecloth" },
	[99196] = { 2592, 60, "Wool Cloth" },
	[99197] = { 4306, 60, "Silk Cloth" },
	[99198] = { 4338, 60, "Mageweave Cloth" },
	[99199] = { 14047, 60, "Runecloth" },
}
NR.sixtyHints = {
	[3801] = "You can only see Franclorn while you are dead. Talk to him as a ghost.",
	[3802] = "You can only see Franclorn while you are dead. Talk to him as a ghost.",
	[4264] = { go = "Enemies in Blackrock Depths drop it. It can take a few kills." },
	[5218] = { gather = "Alchemist Arbington in Chillwind Camp and Apothecary Dithers at the Bulwark sell the Arcane Quickener." },
	[5221] = { gather = "Alchemist Arbington in Chillwind Camp and Apothecary Dithers at the Bulwark sell the Arcane Quickener." },
	[5224] = { gather = "Alchemist Arbington in Chillwind Camp and Apothecary Dithers at the Bulwark sell the Arcane Quickener." },
	[6502] = "Haleh only comes out when you stand on the blue rune at the far end of the Mazthoril cave.",
	[6681] = { go = "Ask a rogue trainer about it and you get the letter." },
	[7490] = { go = "Onyxia drops it. Her lair is a 40 player raid in Dustwallow Marsh." },
	[7495] = { go = "Onyxia drops it. Her lair is a 40 player raid in Dustwallow Marsh." },
	[7498] = { go = "The dusty tomes lying around in there can have it too." },
	[7499] = { go = "The dusty tomes lying around in there can have it too." },
	[7500] = { go = "The dusty tomes lying around in there can have it too." },
	[7501] = { go = "The dusty tomes lying around in there can have it too." },
	[7502] = { go = "The dusty tomes lying around in there can have it too." },
	[7503] = { go = "The dusty tomes lying around in there can have it too." },
	[7504] = { go = "The dusty tomes lying around in there can have it too." },
	[7505] = { go = "The dusty tomes lying around in there can have it too." },
	[7506] = { go = "The dusty tomes lying around in there can have it too." },
	[7507] = { go = "A rare drop from any boss in Dire Maul. The dusty tomes lying around in there can have it too." },
	[7643] = { go = "Bring the spirit Manna-Enriched Horse Feed. Merideth Carlson in Southshore makes it from 20 Enriched Manna Biscuits, which the Argent Dawn sells, and 50 gold.", log = "Bring the spirit Manna-Enriched Horse Feed. Merideth Carlson in Southshore makes it from 20 Enriched Manna Biscuits, which the Argent Dawn sells, and 50 gold.", ready = "The spirit shows up in Dire Maul once you have killed Tendris Warpwood." },
	[7644] = { go = "The spirit shows up in Dire Maul once you have killed Tendris Warpwood." },
	[93862] = { gather = "You make one from an empty Waylaid Crate and a Forged Delivery Receipt. The scribe next to the people you hand it to sells the receipt.", log = "You make one from an empty Waylaid Crate and a Forged Delivery Receipt. The scribe next to the people you hand it to sells the receipt." },
	[96265] = { go = "The bosses in The Barrow Deeps drop shards. Put them together and you get the gemstone." },
	[96912] = { go = "Week 1: win 10 duels. You get 300 Honor and 500 Rank Points." },
	[96913] = { go = "Week 2: finish 3 battles in Warsong Gulch. You get 300 Honor and 500 Rank Points." },
	[96914] = { go = "Week 3: kill 25 players in Warsong Gulch. You get 300 Honor and 500 Rank Points." },
	[96915] = { go = "Week 4: finish 3 battles in Arathi Basin. You get 300 Honor and 750 Rank Points." },
	[96916] = { go = "Week 5: kill 25 players in Arathi Basin. You get 300 Honor and 750 Rank Points." },
	[96917] = { go = "Week 6: finish 3 battles in the Darkspear Islands. You get 300 Honor and 750 Rank Points." },
	[96918] = { go = "Week 7: kill 25 players in the Darkspear Islands. You get 300 Honor and 750 Rank Points." },
	[96919] = { go = "Week 8: kill 25 players in the Battle Ring of the Gurubashi Arena. You get 300 Honor and 1,000 Rank Points." },
	[96920] = { go = "I don't know what week 9 asks yet." },
	[96921] = { go = "I don't know what week 10 asks yet." },
	[97182] = { go = "Bring the spirit Manna-Enriched Horse Feed. Nathanos Blightcaller in the Eastern Plaguelands makes it from 20 Enriched Manna Biscuits, which the Argent Dawn sells, and 50 gold.", log = "Bring the spirit Manna-Enriched Horse Feed. Nathanos Blightcaller in the Eastern Plaguelands makes it from 20 Enriched Manna Biscuits, which the Argent Dawn sells, and 50 gold.", ready = "The spirit shows up in Dire Maul once you have killed Tendris Warpwood." },
	[97183] = { go = "The spirit shows up in Dire Maul once you have killed Tendris Warpwood." },
}
-- what to do for a quest in your log, where its own words are too long for the card or leave out the one thing you need
NR.sixtyAsk = {
	[3802] = "Kill Fineous Darkvire for his hammer, Ironfel. Put it on the statue at the Shrine of Thaurissan.",
	[4264] = "Show the note to Marshal Windsor in Blackrock Depths.",
	[4282] = { 11464, "General Angerforge has one.", 11465, "Golem Lord Argelmach has one." },
	[4742] = { 12335, "War Master Voone has Smolderthorn.", 12336, "Highlord Omokk has Spirestone.", 12337, "Overlord Wyrmthalak has Bloodaxe." },
	[4743] = "Fight Emberstrife until he is weak. Place the Unforged Seal in front of him, then use the Orb on him.",
	[4941] = "Talk to Eitrigg. He's in Thrall's chamber in Orgrimmar.",
	[5096] = "Destroy the command tent in the Scarlet camp by Felstone Field, then put the Scourge banner there.",
	[5097] = "Stand in the doorway of each tower in Andorhal and use the Beacon Torch.",
	[5098] = "Stand in the doorway of each tower in Andorhal and use the Beacon Torch.",
	[5801] = "Take the Skeleton Key Mold and 2 Thorium Bars to the lava lake on top of Fire Plume Ridge.",
	[5802] = "Take the Skeleton Key Mold and 2 Thorium Bars to the lava lake on top of Fire Plume Ridge.",
	[6501] = "Haleh in Winterspring can restore the Fragment of the Dragon's Eye.",
	[6570] = "Wear the Amulet of Draconic Subversion in Emberstrife's Den, then talk to him.",
	[6582] = "Kill Scryer, the champion of the blue drakes.",
	[6584] = "Kill Chronalis. He guards the Caverns of Time in Tanaris.",
	[6585] = "Kill Axtroz, the champion of the red drakes, in Grim Batol.",
	[6601] = "Show Rexxar the Dull Drakefire Amulet.",
	[7161] = "Find the Frostwolf Banner in the Wildpaw cavern, southeast of the main base.",
	[7162] = "Find the Stormpike Banner in the Icewing Caverns, southwest of Dun Baldar.",
	[7509] = "Let Onyxia breathe fire on the Unfired Ancient Blade and pick it up. Kill her and drive the blade into her while it is hot.",
	[7582] = "The Hederine demons in Darkwhisper Gorge have the tears.",
	[7583] = "Find a Doomguard Commander in the Tainted Scar and use the Glowing Crystal Prison on it.",
	[7602] = { 18624, "Legashi satyrs have Azshara's.", 18622, "Jaedenar Legionnaires have Jaedenar's.", 18623, "Felguard Sentries have the Dark Portal's." },
	[7603] = "Use the Fel Fire by the remains of Kroshius in Shatter Scar Vale and wait for him to come back.",
	[7623] = "Buy Shadowy Potions from Gorzeeki and use them to get through Jaedenar.",
	[7637] = "High Priest Rohan in Ironforge gives you his Exorcism Censer for 150 gold.",
	[7667] = "Bring an Azerothian Diamond and a Pristine Black Diamond.",
	[8306] = "Find Natalia Mar'alith. She should be in Hive'Regal, in the south.",
	[8309] = "Use the Transcription Kit on the Glyphed Crystals in Hive'Ashi, Hive'Zora and Hive'Regal.",
	[8315] = "Draw the Glyphs in the sand at the Bones of Grakkarond, south of Cenarion Hold. Then kill the Emissary.",
	[8466] = "Deadwood furbolgs wear the feathers. You hand in five at a time.",
	[8467] = "Deadwood furbolgs wear the feathers. You hand in five at a time.",
	[8469] = "Winterfall furbolgs carry the spirit beads. You hand in five at a time.",
	[8924] = "Use the Ectoplasmic Distiller near ghosts.",
	[8925] = "Kill Magma Lord Bokk in the Burning Steppes for his Magma Core.",
	[8928] = "Buy a Fel Elemental Rod from the imp in the cave at the entrance of Darkwhisper Gorge.",
	[8929] = "Use the Ghost Revealer at the entrance to Stratholme and talk to Anthion Harmon's ghost.",
	[8930] = "Use the Ghost Revealer at the entrance to Stratholme and talk to Anthion Harmon's ghost.",
	[8960] = "Use the Ghost Revealer in Blackrock Mountain to find Bodley near Blackrock Spire.",
	[9032] = "Use the Ghost Revealer in Blackrock Mountain to find Bodley near Blackrock Spire.",
	[84163] = "Bring a Wildheart Belt and Wildheart Gloves.",
	[84319] = "Look for a dead Abomination somewhere in Plaguewood. Orthas' missing armor is on it.",
	[84330] = "Maleki the Pallid in Stratholme has the runestone. Then find the Rotting Dwarf Corpse.",
	[97175] = "High Priest Zayus in Orgrimmar gives you the Exorcism Censer for 150 gold.",
}
