"""build_sixty.py: the Level 60 page's goals (addon/NakisEmber_Sixty/Data.lua).

  python3 route/build_sixty.py

What a level 60 has left to do: riding, keys, the Onyxia
attunement, class quests, the dungeon armor, the weekly things, the standings. Sources: questdb and the game's
own tables (wago.tools, build 1.60.1.71619) for items and factions. Nothing that is not open yet
(Molten Core and later raids are in the client but not in the game).
Every word here must rest on one of those. What only guide sites say (what riding costs, which mount is free,
what the PvP weeks pay) stays out.

The addon reads names and places from here too: it does not load the whole quest database at 60.

  chain goal: { key, shelf, name, about, steps = { id or { any one of these } } (or A = / H = ),
                item = the thing that proves it, done = { A = ids, H = ids } (any one of these flagged),
                parts = how many steps each errand in it has (they don't wait for each other),
                each = true: no step waits for another, but for those of one errand where it has parts too,
                classes = { ... }, skills = { profession = the skill it takes }, main = true: counted on the card }
"""
import json
import os
import re
from collections import Counter

import build_after60 as A6
import build_side as B

OUT = os.path.join(B.ROOT, 'addon', 'NakisEmber_Sixty', 'Data.lua')

# ---- Onyxia: the only raid that asks for something first (Drakefire Amulet 16309)
ONY_A = [4182, 4183, 4184, 4185, 4186, 4223, 4224, 4241, 4242, 4264, 4282, 4322, 6402, [6403, 99435], 6501, 6502]
# (three of the four skulls open together, the last one after them)
ONY_H = ([4903, 4941, 4974, 6566, 6567, 6568, 6569, 6570], [6582], [6583], [6584], [6585, 6601, 6602])
# ---- dungeon keys
BRD = [3801, 3802]                  # Shadowforge Key 11000
UBRS = [4742, 4743]                 # Seal of Ascension 12344
SCHOLO_A = [[5066, 5090, 5091], 5092, 5097, 5533, 5537, 5538, 5801, 5803, 5505]      # Skeleton Key 13704
SCHOLO_H = [[5093, 5094, 5095], 5096, 5098, 838, 964, 5514, 5802, 5804, 5511]
# ---- class quests at 60: each errand of a class as a list of its own, for they don't wait for each other. The Sunken Temple
# chain (level 50) and the Dire Maul book (54) for everybody, then what a class has besides.
# (a pair is (Alliance, Horde), where the errand is not the same for both)
DARKREAVER = ([97168, 97169], [7667, [8258, 7668]])
CLASS = {
	1: [[8417, 8423, 8424, 8425], [7499], [84124]],
	2: [([8415, 8414, 8416, 8418], [93030, 99187]), [7501], [84318, 84319, 84330, 84414, 84332]],
	3: [[8151, 8153, 8231, 8232], [7503]],
	4: [[8233, 8234, 8235, 8236], [7498]],
	5: [[8254, 8255, 8256, 8257], [7504]],
	7: [([8411, 8412, 8413], [8410, 8412, 8413]), [7505], DARKREAVER],
	8: [[8250, 8251, 8252, 8253], [[90789, 9362]], [9364], [7463], [7500]],
	9: [[[8420, 8419], 8421, 8422], [7601, 7602, 7603], [7581, 7582, 7583], [7502]],
	11: [[9063, 9052, 9051, 9053], [7506]],
}
MOUNT_PALADIN_A = [7638, 7637, 7639, 7640, 7641, 7642, 7648, 7643, 7644, 7646, 7647]
MOUNT_PALADIN_H = ([97174], [97175, 97177, 97176], [97178, 97179, 97180], [97182, 97183, 97184, 97185])
MOUNT_WARLOCK = ([7562, 7563, 7564], [7626], [7627], [7628], [7630], [7623, 7624, 7625, 7629], [7631])
QUELSERRAR = [7507, 7508, 7509]
# ---- what the raids ask besides the attunement
ONYXIA_HEAD = {'A': [7495, 7496], 'H': [7490, 7491]}
BROOCH = [96265, 96266, 97252]             # Brooch of the Wardens 277136
SUMMIT = [93314, 99600, 99602]      # Jereman, inside Hyjal Summit
# ---- the quests that give a reputation with no hand-in (yet), as the live server's own quest descriptions say. In the
# order you can do them, an errand a list. Left out: what only one profession can do, and Classic's own that the new game
# doesn't offer.
ARMAMENTS = [8316, 8376, 8377, 8378, 8379, 8380, 8381, 8382]
FRONTIER = {'A': [[1015, 1019, 1047], 6761, 6762], 'H': [[1000, 1004, 1018], 1123]}      # to Rabine Saturna, each side's own way
# (the errands: the camp's supplies, Beetix, the Twilight's Hammer, the wanted board, Bor, Natalia, the Maw of Madness, the
# two halves of the glyphs, what comes of them, the geolords, the Plaguelands' wildlife, Dire Maul for Rabine)
CENARION = ([[8275, 8276], 8280, 8281], [8277, 8278, 8282], [8284, 8285, 8279, 8287], [8283], [8318], [8304], [8306], [8309], [8310],
	[8314, 8315, ARMAMENTS], [8320, 8321], [4984, 4985], [5527, 5526])
CENARION = {side: ([*way, 1124, 1125, 1126, 6844, 6845, 1185], *CENARION) for side, way in FRONTIER.items()}
THORIUM = [7722, 7723, 7724, 7727, 7701, 7728, 7729]
HYJAL = ([96321, 96131, 92612, 96209, 95006, 93773], [96930, 96931, 96939, 92317], [96964, 92335], [92171, 92500], [90647, 92169, 92833], [93521], [93848], [99670],
	SUMMIT)
STATUETTE = [97267]
# ---- one-time errands that end in gear
SILITHUS = [8304, 8306, 8309, 8310, 8314, 8315, [8316, 8376, 8377, 8378, 8379, 8380, 8381, 8382]]
VYRAL = [8320, 8321]
RING = [97235, 97266]               # the Watchers' rings
MANTLES = [[5513, 5507, 5504], [5517, 5521, 5524]]         # the same two at three quartermasters
CRAFT = {'smith': ([96351, 96344, 96366], (164, 165, 197)), 'alch': ([96404], (171,)), 'engi': ([96414, 96415], (202,)), 'ench': ([96422], (333,))}
# ---- battlegrounds: the insignia's six ranks and the general's weapon; and what is asked of you only once
ALTERAC = {'A': [7162, 7168, 7169, 7170, 7171, 7172, 7141, 8271], 'H': [7161, 7163, 7164, 7165, 7166, 7167, 7142, 8272]}
# (nobody asks for four bases before you have done the first Arathi quest: one for each ten levels, any of them will do)
FIRSTS = {'A': [7081, 7102, 7122, [8105, 8166, 8167, 8168], 8114, 8115, 98905, 98918], 'H': [7082, 7101, 7124, [8120, 8169, 8170, 8171], 8121, 8122, 98908, 98919]}
# ---- this week
DEMAND = [96075, 96076, 96087, 96088]        # In Demand: one of them each week
# what each of them asks for, one thing from each boss: { item: (the boss, as short as people say it, the dungeon, short) }
PIX = {
	96075: {272017: ('General Drakkisath', 'Drakkisath', 'Blackrock Spire', 'Spire'), 272018: ('Overlord Wyrmthalak', 'Wyrmthalak', 'Blackrock Spire', 'Spire'),
		272019: ('Emperor Dagran Thaurissan', 'Thaurissan', 'Blackrock Depths', 'Depths')},
	96076: {272020: ('Alzzin the Wildshaper', 'Alzzin', 'Dire Maul'), 272021: ('Prince Tortheldrin', 'Tortheldrin', 'Dire Maul'), 272022: ('King Gordok', 'King Gordok', 'Dire Maul')},
	96087: {272023: ('Darkmaster Gandling', 'Gandling', 'Scholomance'), 272024: ('Baron Rivendare', 'Rivendare', 'Stratholme'), 272025: ('Grand Crusader Dathrohan', 'Dathrohan', 'Stratholme')},
	96088: {272026: ('Shade of Eranikus', 'Eranikus', 'Sunken Temple'), 272027: ('Varrox Bleakhoof', 'Varrox', 'Blackmaw Hold'), 272028: ('Nanaya', 'Nanaya', "The Shaper's Terrace", 'Terrace')}}
# who has the thing a quest starts from, and where
BEGINS = {18422: ('Onyxia', "Onyxia's Lair"), 18423: ('Onyxia', "Onyxia's Lair"), 18401: ('any boss', 'Dire Maul'), 11446: ('the mobs', 'Blackrock Depths'),
	275985: ('the mobs', 'The Barrow Deeps'), 277154: ('the bosses', 'The Barrow Deeps')}
# The class books of the Dire Maul library: the quest data names the lorekeeper beside the book, but he only takes it back.
# The book itself has to drop first.
BOOKS = {q: 18356 + q - 7498 for q in range(7498, 7507)}
BEGINS.update({i: ('any boss', 'Dire Maul') for i in BOOKS.values()})
# Field of Honor: one quest for each week, each done once. The quest data has the first four. The game's own
# achievements (63340, 63341, 63342) name 96915 Week 4, 96918 Week 7 and 96921 Week 10, so the run is 96912 to 96921.
HONOR = [96912, 96913, 96914, 96915]
# what each asks, and the Rank Points it pays (the game's texts; nobody has seen the last two weeks yet)
HONOR_ASKS = {96912: ('Win 10 duels.', 500), 96913: ('Finish 3 battles in Warsong Gulch.', 500), 96914: ('Kill 25 players in Warsong Gulch.', 500),
	96915: ('Finish 3 battles in Arathi Basin.', 750), 96916: ('Kill 25 players in Arathi Basin.', 750),
	96917: ('Finish 3 battles in the Darkspear Islands.', 750), 96918: ('Kill 25 players in the Darkspear Islands.', 750),
	96919: ('Kill 25 players in the Battle Ring of the Gurubashi Arena.', 1000)}
HONOR_LATER = {q: (HONOR[0], f'Field of Honor: Week {k}') for k, q in enumerate(range(96916, 96922), 5)}
# The last step of the dungeon armor chain has one number for each class, and the new game added its own set.
# Some of those are missing from the quest data; they start and end where the others of their side do.
ARMOR_LATER = {'A': [84197, 84199, 84201], 'H': [84204, 84205, 84206, 84207, 84209]}
# whose they are: the game numbers each side's set by class name (Druid, Hunter, Mage, Paladin or Shaman, Priest ...),
# as the ones that are in the quest data show
ARMOR_CLASS = {84197: 8, 84199: 5, 84201: 9, 84204: 3, 84205: 8, 84206: 5, 84207: 4, 84209: 9}


# ---- reputation hand-ins you can do again and again. AllTheThings' Forever tables and the quest data name the quests,
# what they want and when they open; what each pays is from hand-ins recorded in the live game (Efficient Games):
# the reward steps 2, 3, 5, 6 and 7 paid 25, 50, 100, 150 and 200.
# { quest (or the same errand at another giver), pays (None: never seen paying), items it takes, side, what opens it
#   (in order; a list: any one of them), standing it opens at, standing it stops at, classes, how you come by the things
#   (who has them: the quest data's own list of drops), and what to call them where they are too many to say }
STONES = {'A': [5401, 5503], 'H': [5405, 5503]}
CAULDRONS = {'A': [[5092], [5215], [5216], [5217], [5219], [5220], [5222], [5223], [5225], [5226]],
	'H': [[5096], [5228], [5229], [5230], [5231], [5232], [5233], [5234], [5235], [5236]]}


def hand(q, pays, items, side=None, first=(), lo=None, hi=None, classes=None, how=None, what=None):
	return {'q': q if isinstance(q, list) else [q], 'pays': pays, 'items': items, 'side': side, 'first': [f if isinstance(f, list) else [f] for f in first],
		'lo': lo, 'hi': hi, 'classes': classes, 'how': how, 'what': what}


MARK = {'ws': 20558, 'ab': 20559, 'av': 20560, 'di': 274895}
MARK_NAMES = {'ws': 'Warsong Gulch', 'ab': 'Arathi Basin', 'av': 'Alterac Valley', 'di': 'Darkspear Islands'}
ALL_MARKS = {k: 3 for k in MARK.values()}
# things the quest data has no name for (the game's own item list)
PLAY = {'ws': 'Play Warsong Gulch', 'ab': 'Play Arathi Basin', 'av': 'Play Alterac Valley', 'di': 'Play the Darkspear Islands',
	'all': dict(how='Play all four battlegrounds', what='3 Marks of Honor from each')}
# more than one of a thing (of cloth and meat there is only the one word)
MANY = {12840: "Minion's Scourgestones", 12841: "Invader's Scourgestones", 13357: 'Osseous Agitators', 13356: 'Somatic Intensifiers', 273050: 'Blackmaw Pouches',
	235256: 'Severed Legashi Horns', 21377: 'Deadwood Headdress Feathers', 14344: 'Large Brilliant Shards', 16885: 'Heavy Junkboxes',
	**{i: 'Marks of Honor' for i in MARK.values()}}
ONE_WORD = {14047, 21383, 263439, 264360, 264361, 12622, 12623, 12938, 12753}
NAMES = {274895: 'Darkspear Islands Mark of Honor', 262917: 'Notarized Shipping Container', 285949: "Blood of Immol'thar",
	285951: "Direhorn Matriarch's Heart", 285952: 'Stone Heart of the Watcher', 285953: "Crown Jewels of Eldre'Thalas"}
HANDS = {
	'argent': [hand([a if side == 'A' else h, both], 25, {item: n}, side, [[*STONES[side]]], how='Farm undead in the Plaguelands') for a, h, both, item, n in (
			(5402, 5408, 5510, 12840, 20), (5403, 5407, 5509, 12841, 10), (5404, 5406, 5508, 12843, 1)) for side in 'AH']
		+ [hand(5582, 50, {13920: 1}, None, [5529], how='Kill Plagued Hatchlings in Scholomance')]
		+ [hand(q, 25, items, side, CAULDRONS[side][:n], how=f'Kill {who} in the Western Plaguelands') for q, items, n, who in (
			(5218, {13357: 6, 13320: 1, 14047: 4}, 4, 'skeletons'), (5221, {13356: 5, 13320: 1, 14047: 4}, 6, 'ghouls'), (5224, {13356: 5, 13320: 1, 14047: 4}, 8, 'ghouls')) for side in 'AH'],
	'timbermaw': [hand(96246, 100, {273050: 5}, None, [97327], how='Kill Blackmaw furbolgs in Azshara'), hand(86747, 100, {235256: 5}, None, [86746], how='Kill Legashi satyrs in Azshara'),
		hand(8466, 50, {21377: 5}, None, [8460], how='Kill Deadwood furbolgs in Felwood'), hand(8467, 50, {21377: 5}, None, [8461], how='Kill Deadwood furbolgs in Felwood'),
		hand(8469, 50, {21383: 5}, None, [8464], how='Kill Winterfall furbolgs in Winterspring')],
	'ravasaur': [hand(94399, 50, {264360: 5, 264361: 5}, 'H', how="Hunt in Un'Goro Crater"), hand(94400, 50, {}, 'H', [], 1500)],
	'barkskin': [hand(93925, 150, {263439: 8}, None, [93952], how='Kill Deadwood furbolgs in Mount Hyjal')],
	'durotar': [hand(93862, 50, {262917: 1}, 'H', [], 3000)],
	'commerce': [hand(93862, 50, {262917: 1}, 'A', [], 3000)],
	# Burninate doesn't offer these four in the new game yet (AllTheThings): they come back with the data
	'thorium': [hand(q, None, {18944: 2, 3857: 1, item: n}, None, [7722], 0, 3000) for q, item, n in ((7736, 3356, 4), (8241, 3575, 4), (8242, 4234, 10))]
		+ [hand(7737, None, {18945: 4}, None, [7722], 3000, 9000)],
	'wintersaber': [hand(4970, 50, {12622: 5, 12623: 5}, 'A', [], 0, how='Hunt in Winterspring'), hand(5201, None, {}, 'A', [], 1500), hand(5981, None, {}, 'A', [], 9000)],
	'shendralar': [hand(q, 200, {book: 1, 18335: 1, 14344: shards, extra: n}, side, [legends], how=f'Get a Libram of {of} in Dire Maul', what='it and its mats')
			for q, book, shards, extra, n, of in ((7483, 18332, 2, 12938, 2, 'Rapidity'), (7484, 18333, 4, 12753, 2, 'Focus'), (7485, 18334, 2, 12735, 1, 'Protection'), (98685, 282712, 2, 12363, 1, 'Binding'))
			for side, legends in (('A', 7482), ('H', 7481))],
	'ravenholdt': [hand([8249, 98529], 50, {16885: 5}, how='Pick pockets'), hand(6701, 100, {17124: 1}, None, [6681], None, 3000, [4], how='Kill the Syndicate in the Alterac Mountains')],
	'frostwolf': [hand(8387, 100, {MARK['av']: 3}, 'H', [8369], how=PLAY['av']), hand(8388, 150, ALL_MARKS, 'H', [8367], **PLAY['all'])],
	'stormpike': [hand(8383, 100, {MARK['av']: 3}, 'A', [8375], how=PLAY['av']), hand(8385, 150, ALL_MARKS, 'A', [8371], **PLAY['all'])],
	'warsong': [hand(8435, 100, {MARK['ws']: 3}, 'H', [[8430, 8429, 8428, 8427, 8426, 8368]], how=PLAY['ws']), hand(8388, 100, ALL_MARKS, 'H', [8367], **PLAY['all'])],
	'silverwing': [hand(8408, 100, {MARK['ws']: 3}, 'A', [[8403, 8402, 8401, 8400, 8399, 8372]], how=PLAY['ws']), hand(8385, 100, ALL_MARKS, 'A', [8371], **PLAY['all'])],
	'defilers': [hand(8443, 100, {MARK['ab']: 3}, 'H', [[8439, 8438, 8437, 8436, 8370]], how=PLAY['ab']), hand(8388, 100, ALL_MARKS, 'H', [8367], **PLAY['all'])],
	'arathor': [hand(8398, 100, {MARK['ab']: 3}, 'A', [[8396, 8395, 8394, 8393, 8374]], how=PLAY['ab']), hand(8385, 100, ALL_MARKS, 'A', [8371], **PLAY['all'])],
	'darkspear': [hand(98894, 100, {MARK['di']: 3}, 'H', [[98893, 98891, 98889, 98887]], how=PLAY['di']), hand(8388, 100, ALL_MARKS, 'H', [8367], **PLAY['all'])],
	'theramore': [hand(98902, 100, {MARK['di']: 3}, 'A', [[98901, 98899, 98897, 98895]], how=PLAY['di']), hand(8385, 100, ALL_MARKS, 'A', [8371], **PLAY['all'])],
	'stormwind': [hand(7796, 50, {14047: 20}, 'A', [7791, 7793, 7794, 7795])],
	'darnassus': [hand(7801, 50, {14047: 20}, 'A', [7792, 7798, 7799, 7800])],
	'ironforge': [hand(7806, 50, {14047: 20}, 'A', [7802, 7803, 7804, 7805])],
	'gnomeregan': [hand(7812, 50, {14047: 20}, 'A', [7807, 7808, 7809, 7811])],
	'highorder': [hand(99195, 50, {14047: 20}, 'A', [99191, 99192, 99193, 99194])],
	'windshapers': [hand(99200, 50, {14047: 20}, 'H', [99196, 99197, 99198, 99199])],
	'orgrimmar': [hand(7832, 50, {14047: 20}, 'H', [7826, 7827, 7831, 7824])],
	'trolls': [hand(7837, 50, {14047: 20}, 'H', [7833, 7834, 7835, 7836])],
	'thunderbluff': [hand(7825, 50, {14047: 20}, 'H', [7820, 7821, 7822, 7823])],
	'undercity': [hand(7819, 50, {14047: 20}, 'H', [7813, 7814, 7817, 7818])],
}
ERRANDS = {'cenarion': CENARION, 'thorium': [[q] for q in THORIUM], 'hyjal': HYJAL, 'watchers': [STATUETTE]}
# what else there is to do for one, where the hand-ins aren't open to you yet
FARM = {k: 'Hand in Craftsman\'s Writs, each asks for one crafted item' for k in ('durotar', 'commerce')}
# who has a thing the Farming page doesn't know: { who, where }
FROM = {264360: ('the diemetradons', "Un'Goro Crater"), 264361: ('the pterrordaxes', "Un'Goro Crater"), 282712: ('the creatures', 'Dire Maul')}
# ---- Tarnished Undermine Real (the game's currency 3469): a dungeon boss pays it once a day. AllTheThings' Forever tables
# have the hidden mark the game sets for each boss it knows; recorded kills show the other three dungeons paying too.
COIN = 3469
COIN_BOSSES = (      # the dungeon's map, its name, { the quest that marks a boss as paid: the boss }
	(229, 'Blackrock Spire', {83947: 'Highlord Omokk', 83948: "Shadow Hunter Vosh'gajin", 83949: 'War Master Voone', 83950: 'Mother Smolderweb',
		83951: 'Urok Doomhowl', 83952: 'Gizrul the Slavener', 83953: 'Halycon', 83954: 'Overlord Wyrmthalak'}),
	(230, 'Blackrock Depths', {83940: 'Lord Incendius', 83946: 'Fineous Darkvire', 83945: "Bael'Gar", 83943: 'General Angerforge', 83942: 'Golem Lord Argelmach',
		83944: 'Hurley Blackbreath', 83941: 'Phalanx', 83938: 'Magmus', 83937: 'Emperor Dagran Thaurissan'}),
	(329, 'Stratholme', {83984: 'Ezra Grimm', 83985: 'The Unforgiven', 83987: 'Timmy the Cruel', 83988: 'Malor the Zealous', 83990: 'Cannon Master Willey',
		83991: 'Archivist Galford', 83992: 'Balnazzar', 83993: 'Magistrate Barthilas', 83994: "Nerub'enkan", 83995: 'Maleki the Pallid',
		83996: 'Baroness Anastari', 83997: 'Ramstein the Gorger', 83998: 'Baron Rivendare'}),
	(109, 'Sunken Temple', {96185: "Atal'alarion", 96186: "Jammal'an the Prophet", 96187: 'Dreamscythe', 96188: 'Morphaz', 96189: 'Shade of Eranikus', 96190: 'Avatar of Hakkar'}),
	(2974, 'Blackmaw Hold', {96193: 'Withermaw', 96192: 'Impaan the Imprisoner', 96191: 'Bonesnout the Unbroken', 96196: 'Unbound Spirit',
		96195: 'Elder Shaman Bloodmane', 96194: 'Blackmaw Behemoth', 96197: 'Varrox Bleakhoof'}),
	# these pay too (EG Link's recorded kills), but which hidden quest is whose is not written down anywhere
	(289, 'Scholomance', {}), (429, 'Dire Maul', {}), (3001, "The Shaper's Terrace", {}))
# what Pix Xizzix sells for it: { item, price, whose (class ids), name, and a fifth word when it is no gear }; prices from the recorded vendor
COIN_WARES = (
	(272427, 50, [11], 'Howling Idol'), (272428, 50, [11], 'Enraged Idol'), (272429, 50, [11], 'Idol of Synthesis'), (272430, 50, [11], 'Swarming Idol'),
	(272431, 50, [7], 'Tidal Totem'), (272432, 50, [7], 'Totem of the Maelstrom'), (272433, 50, [7], 'Burning Totem'),
	(272434, 50, [2], "Sentinel's Libram"), (272435, 50, [2], 'Libram of Law'), (272436, 50, [2], 'Libram of Economy'),
	(272406, 75, None, "Channeler's Ring"), (272407, 75, None, 'Blessed Band of Light'), (272408, 75, None, "Cutthroat's Signet"), (272409, 75, None, 'Ring of Awareness'),
	(272411, 75, None, 'Arcanoweave Cloak'), (272413, 75, None, 'Drape of Recovery'), (272414, 75, None, "Howler's Furs"), (272415, 75, None, 'Stalwart Cloak'),
	(272393, 100, [5, 8, 9], "Magician's Cord"), (272394, 100, [5], "Penitent's Cinch"), (272395, 100, [4], "Assassin's Waistguard"),
	(272396, 100, [11], "Shifter's Belt"), (272398, 100, [11], "Caretaker's Cord"), (272401, 100, [11], 'Elunite Cord'), (272397, 100, [3], "Ranger's Belt"),
	(272399, 100, [7], "Stormseeker's Girdle"), (272402, 100, [7], "Prophet's Waistcord"), (272410, 100, [7], "Windseeker's Belt"),
	(272403, 100, [1], "Valiant's Waistguard"), (272404, 100, [2], "Vindicator's Belt"), (272405, 100, [2], "Redeemer's Waistcord"),
	(272437, 125, None, 'Adaptive Combat Assistant'), (272438, 125, None, 'Weakness Analyzer'), (272439, 125, None, 'Serenity Field'),
	(272440, 125, None, "Defender's Grip Stabilizer"),
	(293714, 5, None, 'Damaged Undermine Supply Crate', 'no gear'))
COIN_FIRST = 83934        # Show Me the Money!: Pix asks for one before he sells
# recipes with a wait of most of a day or more (the game's spells)
COOLDOWNS = (17187, 1317279, 18560, 17559, 17560, 17561, 17562, 17563, 17564, 17565, 17566, 1225469)
FISHING = 8193            # Master Angler: the game marks it weekly
# ---- the raid set: Loren Ravenlock in Mount Hyjal takes a token from a raid boss, and a find or two from the dungeons, for a
# piece of your class's set, as often as you like (the game's quests, items and sets). A token is for three classes.
TOKEN = {1: 1, 7: 1, 9: 1, 2: 2, 4: 2, 5: 2, 3: 3, 8: 3, 11: 3}       # Harbinger, Sentinel, Warden
PIECES = (      # the slot, who drops the token, where, the tokens, the quests, { a find: (who has it, where) }
	('Helm', 'Onyxia', "Onyxia's Lair", (279033, 279032, 279031), (98969, 98974, 98970),
		{285808: ('Warchief Rend Blackhand', 'Upper Blackrock Spire'), 285868: ('General Drakkisath', 'Upper Blackrock Spire')}),
	('Shoulders', 'Kathris the Haunted', 'Hyjal Summit', (279030, 279029, 279028), (98981, 98979, 99004),
		{285872: ('Balnazzar', 'Stratholme'), 285873: ('Baron Rivendare', 'Stratholme')}),
	('Chest', 'The Wild King', 'Hyjal Summit', (279026, 279025, 279024), (99019, 99025, 99020),
		{285951: ('Direhorn Matriarch', "The Shaper's Terrace"), 285952: ('Nanaya', "The Shaper's Terrace")}),
	('Gloves', 'Ravus', 'The Barrow Deeps', (279036, 279035, 279034), (99015, 99010, 99008), {285949: ("Immol'thar", 'Dire Maul')}),
	('Legs', 'Cache of the Warden', 'The Barrow Deeps', (279039, 279038, 279037), (99027, 99030, 99033), {285953: ('the Gordok tribute', 'Dire Maul')}),
	('Boots', 'Tracker Stillwind', 'Hyjal Summit', (279042, 279041, 279040), (99036, 99039, 99042),
		{285960: ('Ras Frostwhisper', 'Scholomance'), 285962: ('Darkmaster Gandling', 'Scholomance')}))
SETS = {      # by class, one line for each set, in the order of PIECES
	1: ('280904 280903 280902 280899 280901 280900', '280910 280909 280908 280905 280907 280906'),
	2: ('280930 280929 280928 280925 280927 280926', '280936 280935 280934 280931 280933 280932', '280937 280942 280941 280938 280940 280939'),
	3: ('280898 280897 280896 280893 280895 280894',), 4: ('280877 280876 280879 280875 280872 280878',),
	5: ('280918 280917 280912 280913 280915 280914', '280924 280923 280919 280920 280922 280921'),
	7: ('280951 280944 280950 280949 280947 280945', '280957 280956 280955 280952 280954 280953', '280963 280962 280961 280958 280960 280959'),
	8: ('280455 280454 280450 280451 280453 280452',), 9: ('280887 280882 280883 280888 280886 280889',),
	11: ('280977 280976 280974 280965 280971 280967', '280986 280987 280988 280991 280989 280990', '280998 280999 281000 281003 281001 281002',
		'280992 280993 280994 280997 280995 280996')}
# ---- Honor gear (AllTheThings' Forever tables; the vendors' recorded prices are the same on both sides): the blue pieces of a class
# in the order of HONOR_SLOTS, the weapons and off hands by price, and the two cloaks and the insignia for everybody
HONOR_ID = 1792
HONOR_SLOTS = ((9000, 'av', 15), (6350, 'ab', 10), (9350, 'ab', 15), (7500, 'ws', 10), (9000, 'ws', 15), (7500, 'di', 10), (4500, 'ws', 10), (6000, 'ab', 10))
HONOR_GEAR = {
	'A': {1: '272738 272741 272739 272717 272740 272716 272828 273325',
		2: '272854 272855 272852 273363 272853 273365 273364 273366 272743 272745 272742 272719 272744 272718 272721 272720',
		3: '272737 272736 272734 272715 272735 272713 272830 272712', 4: '272727 272729 272726 272708 272728 272704 272706 272710',
		5: '272677 272678 273448 273445 273447 273443 273444 273449 272814 272817 272816 272812 272815 272810 272811 272813',
		7: '274196 274181 274194 274177 274180 274192 274182 274214 274178 274197 274179 274193 274195 274176 274215 274225 274218 274222 274219 274220 274221 274217 274223 274224',
		8: '272725 272724 272722 272703 272723 272701 272702 272700', 9: '272671 272801 272800 272796 272657 272794 272795 272797',
		11: '273374 273375 273380 273377 273373 273379 272834 273378 272733 272732 272730 272709 272731 272705 272707 272711 272669 272670 273371 273368 272656 273370 272835 273369'},
	'H': {1: '272480 272637 272479 272478 272481 272477 272579 273324',
		2: '274246 274247 274244 274256 274245 274258 274257 274259 274231 274233 274230 274227 274232 274226 274229 274228',
		3: '272491 272640 272490 272495 272492 272496 272483 272494', 4: '272474 272475 272473 272467 272476 272608 272465 272468',
		5: '272649 272650 272634 272619 272663 272611 273450 275437 272562 272565 272564 272569 272563 272568 272567 272566',
		7: '272647 272489 272625 272485 272488 272609 272497 273352 272486 272648 272487 272617 272636 272484 273353 273372 273356 273360 273357 273358 273359 273355 273361 273362',
		8: '272457 272680 272459 272455 272458 272453 272454 272456', 9: '272643 272549 272548 272553 272630 272552 272551 272550',
		11: '272641 272642 272626 272464 272627 272606 272461 273367 272471 272469 272472 272614 272470 272462 272582 272463 273386 273387 273384 273382 273385 273383 273381 273388'}}
HONOR_ARMS = (      # price, mark, how many, the Alliance's, the Horde's
	(4500, 'ab', 10, '272698 272699', '272578 272589'), (7500, 'di', 10, '274969', '274968'),
	(10500, 'di', 10, '272838 278468 278158 278157', '278469 272591 272685 272686'),
	(12000, 'di', 10, '272841 272843 272846 272839 272845 272693 272856 272847 272842 272844 272859 272857',
		'272681 272452 272600 272592 272595 272598 272684 272596 272594 272597 272683 272599'),
	(22500, 'av', 20, '272848 272851 272858 272849 272850 272840', '272593 272682 272604 272602 272601 272603'))
HONOR_VENDOR = {'A': 12777, 'H': 12792}
# ---- mounts worth chasing at 60: { item, the spell it teaches, name, how, whose side }
MOUNTS = (
	(13335, 17481, "Deathcharger's Reins", 'Baron Rivendare in Stratholme', None),
	(280603, 1309381, 'Mossmane Groverunner', 'The Wild King in Hyjal Summit', None),
	(280579, 1309271, 'Shadowsong Prowler', 'The Watchers at Exalted, 200 gold', None),
	(262766, 1301636, 'Reins of the Pack Kodo', 'Azeroth Commerce Authority at Exalted', 'A'),
	(262766, 1301636, 'Reins of the Pack Kodo', 'Durotar Supply and Logistics at Exalted', 'H'),
	(13086, 17229, 'Reins of the Winterspring Frostsaber', 'Wintersaber Trainers at Exalted', 'A'),
	(46102, 64659, 'Whistle of the Venomhide Ravasaur', 'Ravasaur Trainers at Exalted', 'H'),
	(19030, 23510, 'Stormpike Battle Charger', 'Stormpike Guard at Exalted', 'A'), (19029, 23509, 'Horn of the Frostwolf Howler', 'Frostwolf Clan at Exalted', 'H'),
	(277718, 1302661, 'Reins of the Spectral Bear', '55 Legacy Points', None))
# The Dawn Waker, a secret nobody hands you. The steps, items
# and spots: AllTheThings (forever/secrets/the dawn waker.lua, MIT), checked against warcraft.wiki.gg (Befouled Water
# Globe, The Ancient Hilt, Altairus) and our own people and object spots; the words are ours. One thing to do in each:
# (name, the words before it on the card, (map, x, y), who or what the arrow goes to, what to do, what shows it is done).
# items: any of them on you; quests: any handed in; talk: you spoke to them, carrying that item; many: how many it takes;
# all: having this, everything before it is behind you too; start: ... back to that step;
# keep: the shrine's work is remembered even when the thing itself goes on.
ZEPHRAS, DUSKWOOD, DARKSHORE, ASHENVALE, SHENDRALAS, FERALAS, AZSHARA, WINTERSPRING, HYJAL = 2521, 1431, 1439, 1440, 2652, 1444, 1447, 1452, 2482
DIRE_MAUL_WEST = (FERALAS, 60.3, 31.4)
SEALS = [*range(18465, 18474)]
DAWN = (
	("Night Watchman's Torch", 'Get the ', (DUSKWOOD, 45.6, 79.0), 'a dead Night Watch Guard',
		'Dead Night Watch Guards lie in several places. Click one and take the torch from his hand.', dict(items=[280612, 272313, 282315], quests=[93161])),
	('Ancient Heirloom', 'Get the ', (ZEPHRAS, 41.7, 23.4), 'the Ancient Heirloom',
		"A ring, on the top floor of the tower in Thendal Village. Airships go to the island from Dalaran and Mulgore. Keep it: it shows you what others can't see.", dict(items=[264908])),
	('Ancient Hilt', 'Get the ', (ZEPHRAS, 58.1, 24.1), 'the Ancient Hilt',
		"At the back of the Ruins of Ban'aethal. Altairus guards it: pull him and run until he flies off. Then equip your torch there to see the hilt.", dict(items=[272313, 282315], quests=[93161])),
	('Ancient Skyborne Blade', 'Get the ', (ZEPHRAS, 47.5, 71.5), 'the Ancient Skyborne Blade',
		'A small blue light on the ground, in one of five spots: 47.5, 71.5 or 48.9, 72.7 or 50.4, 44.3 or 66.3, 43.2 or 59.9, 82.2.', dict(items=[264501, 276188], quests=[97029])),
	("Eluvi'ana", 'Get ', (ZEPHRAS, 65.8, 74.4), 'Ealaane Nimbuswalker',
		'Bring the hilt and the blade to Ealaane Nimbuswalker. She gives you this sword. Keep it, and keep the hilt she hands back.', dict(items=[276188], quests=[97029])),
	('Clouded Water Globe', 'Get the ', (DARKSHORE, 59.2, 22.6), 'the Fathom Stone',
		'Naga in the Ruins of Mathystra drop amulet fragments. Put 20 together at the Fathom Stone, down the spiral stairs. Use the amulet and kill Baron Marinous, a level 21 elite.',
		dict(side='A', items=[279275], quests=[98028])),
	('Strange Water Globe', 'Get the ', (ASHENVALE, 14.5, 14.2), 'Blackfathom Deeps',
		'Baron Aquanis in Blackfathom Deeps drops it. He comes up when somebody on the quest Amongst the Ruins takes the Fathom Stone.', dict(side='H', items=[16782], quests=[6922, 909])),
	('Befouled Water Globe', 'Get the ', (DARKSHORE, 43.5, 76.3), 'Onu',
		'Hand the Clouded Water Globe to Onu in the Grove of the Ancients. Then talk to him again and ask for it back.', dict(side='A', items=[282337], start=6)),
	('Befouled Water Globe', 'Get the ', (ASHENVALE, 11.6, 34.3), "Je'neu Sancrea",
		"Hand the Strange Water Globe to Je'neu Sancrea at Zoram'gar Outpost. Then talk to him again and ask for it back.", dict(side='H', items=[282337], start=6)),
	('The Highborne Spirit', 'Talk to ', (ASHENVALE, 15.7, 19.4), 'the Highborne Spirit',
		'Wear the Ancient Heirloom, or you will not see him. He stands on the Zoram Strand and tells you about a tome.', dict(talk=[273642, 282337], start=6)),
	("Narassin's Tome", 'Get ', (DARKSHORE, 56.4, 26.5), 'Athrikus Narassin',
		'Kill Athrikus Narassin at the top of the Tower of Althalaxx. His key opens the strongbox behind him.', dict(items=[282404], start=6)),
	('The Highborne Spirit again', 'Talk to ', (ASHENVALE, 15.7, 19.4), 'the Highborne Spirit',
		'Show the tome to the Highborne Spirit. Wear the Ancient Heirloom again.', dict(talk=[273642, 282404], start=6)),
	('Mordent Evenshade', 'Talk to ', (SHENDRALAS, 35.0, 46.6), 'Mordent Evenshade',
		"Give him the tome and show him the rest. Don't skip him: the Tears of Anguish only drop after this.", dict(quests=[98642], items=[282431], all=True)),
	('Star of Elune', 'Get the ', (FERALAS, 58.5, 71.6), "the Shen'dralar Vault",
		'Bring four friends who wear the ring too. In the vault in the Ruins of Isildien, four of you throw the four switches within 15 seconds and the fifth opens it.', dict(items=[282548])),
	('Abyssal Mote', 'Get the ', (AZSHARA, 66.0, 54.1), 'the Abyssal Chest',
		'First finish the quest Azsharite. The quests for it start with Kirith the Damned in the Blasted Lands. Then open the chest. It is under water.', dict(items=[282547])),
	('Tears of Anguish', 'Get 20 ', (WINTERSPRING, 53.6, 43.2), "Lake Kel'Theril",
		"The ghosts on Lake Kel'Theril drop them: Suffering and Anguished Highborne. Not every ghost has one.", dict(items=[282431], many=20)),
	('Cleansed Water Globe', 'Get the ', (HYJAL, 72.7, 37.2), 'the Shrine of Coalescence',
		'Bring the star, the mote and the 20 tears to the Shrine of Coalescence. There, use the globe in your bags.', dict(items=[282699], all=True, keep=True)),
	("Royal Seal of Eldre'Thalas", 'Get your ', DIRE_MAUL_WEST, 'the west of Dire Maul',
		'Prince Tortheldrin only talks to you if you have it. You get it from your class quest in the Dire Maul library: see Class quests at 60.', dict(items=SEALS)),
	('Prince Tortheldrin', 'Talk to ', DIRE_MAUL_WEST, 'the west of Dire Maul',
		"Don't fight him yet. Show him Eluvi'ana, the hilt and the clean globe, and he sends you to his library.", dict(talk=[11486, 282699])),
	('Arcanum of Binding', 'Get the ', DIRE_MAUL_WEST, 'the west of Dire Maul',
		'Lorekeeper Lydros makes it. Bring a Libram of Binding, which mobs in Dire Maul drop, a Pristine Black Diamond, 2 Large Brilliant Shards and an Arcane Crystal.', dict(items=[282707], quests=[98685, 98715])),
	('Scrawled Note', 'Get the ', DIRE_MAUL_WEST, 'the west of Dire Maul',
		'Use the Arcanum of Binding on the Ancient Hilt. Then talk to Prince Tortheldrin again.', dict(items=[283387], all=True)),
	("Eluvi'tor", 'Get ', (ZEPHRAS, 58.1, 24.1), 'Altairus',
		"Bring a raid. Place the hilt in front of Altairus. While his breath hits it, one of you uses Eluvi'ana on it and another Quel'Serrar. Everyone with a bound hilt gets the sword.", dict(items=[284042], all=True)),
)
# ---- Legacy challenges (the game's achievements): each is in the game under two numbers, and either counts.
# { what, first and last number, first and last of its twins }; a pair of numbers is a run
LEGACY = (
	('Every class at 25, 45 and 60', ((61499, 61504), 61989, (61992, 62011)), ((63969, 63995),)),
	('Crafts at 150, 225 and 300', ((62012, 62026), (62028, 62030)), ((63996, 64013),)),
	('Every dungeon, in three groups', ((62031, 62033),), ((64016, 64018),)),
	('Raids cleared', ((62034, 62035), 64030), ((64019, 64020), 64030)),
	('Dungeon armor, the whole chain', (62054,), (64014,)),
	('Every zone explored', (62382,), (64015,)),
	('PvP ranks 3, 7, 10, 13 and 14', ((62041, 62045),), ((64021, 64025),)),
	('Exalted in each battleground', ((62046, 62049),), ((64026, 64029),)),
	('Field of Honor, weeks 4, 7 and 10', ((63340, 63342),), ((64031, 64033),)))


def pairs(x):
	return '{ ' + ', '.join(f'{r[0]}, {r[1]}' if isinstance(r, tuple) else f'{r}, {r}' for r in x) + ' }'


def count(x):
	return sum(r[1] - r[0] + 1 if isinstance(r, tuple) else 1 for r in x)


if sum(count(a) for _, a, _ in LEGACY) != 65 or any(count(a) != count(b) for _, a, b in LEGACY):
	raise SystemExit('the game has 65 Legacy challenges, each under two numbers')
if any(len(x.split()) % len(HONOR_SLOTS) for g in HONOR_GEAR.values() for x in g.values()) or any(len(x.split()) != len(PIECES) for g in SETS.values() for x in g):
	raise SystemExit('a set is not whole')


def check(ids, quests):
	out = []
	for i in ids:
		for q in (i if isinstance(i, list) else [i]):
			x = quests.get(str(q))
			if not x or x.get('open') is False:
				out.append(q)
	if out:
		raise SystemExit(f'not in the quest data, or closed in game: {out}')


def own_side(steps, side, quests):
	"""Any one of a few, where some are the other side's: only your own side's are left."""
	out = []
	for x in steps:
		if isinstance(x, list):
			mine = [q for q in x if quests[str(q)].get('faction') not in ({'A', 'H'} - {side})]
			x = mine if len(mine) > 1 else mine[0]
		out.append(x)
	return out


def split(goal, quests):
	"""The same, for a goal both sides share: it is told apart by side when it has to be."""
	if isinstance(goal, dict):
		return {side: [own_side(part, side, quests) for part in parts] for side, parts in goal.items()}
	by = {side: [own_side(part, side, quests) for part in goal] for side in 'AH'}
	return list(goal) if by['A'] == by['H'] else by


def errand_cells(given, quests):
	"""A goal's errands as Sixty.lua reads them: the steps one after the other (by side where they differ), how long each errand
	is (parts), and which of them wait for a step of an earlier one (after: errand = the steps' places), as the quest data says."""
	if not given:
		return []
	given = split(given, quests)
	sides = given if isinstance(given, dict) else {'': given}
	steps, sizes, after = {}, {}, {}
	for side, lists in sides.items():
		flat = [x for part in lists for x in part]
		check(flat, quests)
		steps[side], sizes[side], after[side] = flat, [len(part) for part in lists], {}
		place = {q: k for k, x in enumerate(flat, 1) for q in (x if isinstance(x, list) else [x])}
		at = 0
		for n, part in enumerate(lists, 1):
			first = part[0][0] if isinstance(part[0], list) else part[0]
			before = sorted({place[q] for q in quests[str(first)].get('pre') or [] if q in place})
			if any(k > at for k in before):
				raise SystemExit(f'{first} comes before what it waits for')
			waits = {place[q]: q for x in part[1:] for q in quests[str(x[0] if isinstance(x, list) else x)].get('pre') or [] if q in place and not at < place[q] <= at + len(part)}
			if waits:
				raise SystemExit(f'{part} also waits for {waits}')
			if before:
				after[side][n] = before
			at += len(part)
			for a, b in zip(part, part[1:]):
				b = b[0] if isinstance(b, list) else b
				if quests[str(b)].get('pre') and not set(quests[str(b)]['pre']) & set(a if isinstance(a, list) else [a]):
					raise SystemExit(f'{b} does not follow {a}')

	def told(t):
		return '{ ' + ', '.join(f'[{k}] = {lua_steps(v)}' for k, v in t.items()) + ' }'

	def by(f, t):
		return f(t['']) if '' in t else '{ ' + ', '.join(f'{side} = {f(x)}' for side, x in t.items()) + ' }'

	out = [f'{side or "steps"} = {lua_steps(x)}' for side, x in steps.items()]
	if all(n == 1 for x in sizes.values() for n in x) and not any(after.values()):
		return [*out, 'each = true']
	return [*out, 'parts = ' + by(lua_steps, sizes), *(['after = ' + by(told, after)] if any(after.values()) else [])]


def lua_steps(steps):
	return '{ ' + ', '.join('{ ' + ', '.join(str(x) for x in s) + ' }' if isinstance(s, list) else str(s) for s in steps) + ' }'


def s(text):
	return B.lua_str(text)


def real(q, quests):
	"""Does the quest data know this one, with somebody who gives it?"""
	x = quests.get(str(q)) or {}
	return bool(x.get('start')) and 'vanilla_only' not in (x.get('flags') or [])


# who gives it, where the data names more than one and the first is wrong
GIVER = {7644: 14566}
# who takes it: the horse spirit takes the barding, as the Alliance's own quest (7643) says; the data has the paladin who sent you
TAKER = {97182: 14566}
CITIES = {'A': (1453, 1455, 1457), 'H': (1454, 1458, 1456)}

# ---- inside a dungeon: the words name the dungeon, and the arrow goes to its door.
# People the quest data has no place for (AllTheThings files their quests under these dungeons).
INSIDE = {10296: 'Blackrock Spire', 14504: 'Dire Maul/West', 14568: 'Scholomance', 16031: 'Stratholme', 16073: 'Blackrock Spire', 278025: 'Hyjal Summit'}
# (from forever-db, as the dungeon guide has it: the quest data's own list has no door for the raid)
DOOR_LATER = {'Hyjal Summit': [2482, 85.3, 33.0]}
WINGS = {13280: 'East', 11492: 'East', 11451: 'East', 11452: 'East', 11453: 'East', 11454: 'East'}      # Dire Maul, beside questdb/hints/wings.json
# what no dungeon has for you (you carry it, or it is made), whatever the lists of drops say
CARRIED = {18792}
# what the game itself calls a thing, where the quest data has an older name


class Dungeons:
	"""Who and what is inside which dungeon, and where its door is. A dungeon with doors of its own for each wing is
	"Dire Maul/West"."""

	def __init__(self, npcs, objects, items):
		self.npcs, self.objects, self.items = npcs, objects, items
		d = B.load('dungeons.json')
		self.inside, self.names = d['inside'], {k: v['name'] for k, v in d['instances'].items()}
		self.doors = {**{v['name']: v['doors'][0] for v in d['instances'].values() if v.get('doors')}, **DOOR_LATER}
		self.wing = {f'npc:{i}': w for i, w in WINGS.items()}
		with open(os.path.join(B.ROOT, 'questdb', 'hints', 'wings.json'), encoding='utf-8') as fh:
			for w in json.load(fh)['wings']:
				self.doors[w['inside'] + '/' + w['wing']] = w['door']
				self.wing.update({f'{kind}:{i}': w['wing'] for kind, l in (('npc', w['npcs']), ('object', w['objects'])) for i in l})

	def rec(self, ref):
		return (self.npcs if ref.startswith('npc:') else self.objects).get(ref.partition(':')[2]) or {}

	def of(self, ref):
		"""The dungeons somebody or something is only ever found in."""
		own = self.rec(ref).get('inside')
		return [own] if isinstance(own, str) else [self.names[k] for k in self.inside.get(ref) or {}]

	def home(self, ref):
		"""The dungeon a giver or taker stands in, or None."""
		if not ref or ref.startswith('item:'):
			return None
		if ref.startswith('npc:') and int(ref[4:]) in INSIDE:
			return INSIDE[int(ref[4:])]
		own = self.rec(ref).get('inside')
		return self.winged(own, [ref]) if isinstance(own, str) else None

	def winged(self, name, refs):
		if name in self.doors and not any(k.startswith(name + '/') for k in self.doors):
			return name
		wings = Counter(self.wing[r] for r in refs if r in self.wing)
		return f'{name}/{wings.most_common(1)[0][0]}' if wings else name

	def work(self, x):
		"""{ which objective: its dungeon } for the ones that are done in a dungeon and nowhere else to speak of: the one
		most of it comes from, where several have it. (As the game counts them: what a quest doesn't list is left out.)"""
		out = {}
		asked = {ob['target'] for ob in x.get('objectives') or []}
		for k, ob in enumerate(x.get('objectives') or [], 1):
			ref = ob['target']
			if ob.get('extra') or ref.startswith('area:') or ref.startswith('item:') and int(ref[5:]) in CARRIED:
				continue
			src = {ref: 1}
			if ref.startswith('item:'):
				known = {r.replace('vendor:', 'npc:'): v for r, v in ((self.items.get(ref[5:]) or {}).get('sources') or {}).items()}
				src = {r: known.get(r) for r in ob.get('from') or []} or known
			src = {r: v or 1 for r, v in src.items() if r.startswith(('npc:', 'object:'))}
			src = {r: v for r, v in src.items() if r in asked} or src      # (the boss you are sent to kill has it on him)
			if not src:
				continue
			best, share, whole = max(src.values()), Counter(), 0
			for r, v in src.items():
				if v < best / 4:      # (a stray drop says nothing)
					continue
				whole += v
				for name in self.of(r):
					share[name] += v / len(self.of(r))
			if share and sum(share.values()) > whole * 0.9 and share.most_common(1)[0][0] in self.doors:
				name = share.most_common(1)[0][0]
				out[k] = self.winged(name, [r for r in src if name in self.of(r)])
		return out


def giver_for(side, x, npcs):
	"""A class quest every trainer hands out: your own side's, in its first city where one stands there. The one the
	data ties to the fewest places first: a name with many spots stands at some of them only. (name, spot) or None."""
	best = None
	for r in x.get('start') or []:
		n = npcs.get(r[4:]) if r.startswith('npc:') else None
		if not n or n.get('faction') != side:
			continue
		for p in n.get('pos') or []:
			rank = CITIES[side].index(p[0]) if p[0] in CITIES[side] else 9
			if p[0] > 900 and (best is None or (rank, len(n['pos'])) < best[0]):
				best = (rank, len(n['pos'])), n['name'], p
	return best and best[1:]


def giver_ref(side, x, npcs):
	return next(r for r in x['start'] if npcs.get(r[4:], {}).get('faction') == side)


def sides_of(x, npcs):
	"""Which sides' people give it, when more than one person does; nothing where somebody of both sides comes first."""
	people = [npcs.get(r[4:], {}) for r in x.get('start') or [] if r.startswith('npc:')]
	if len({n.get('name') for n in people}) < 2 or people[0].get('faction') not in ('A', 'H'):
		return set()
	return {n.get('faction') for n in people} & {'A', 'H'}


def quest_row(q, quests, npcs, objects, items, dungeons, doors):
	"""id|name|level needed|giver|map|x|y|taker|map|x|y|item that starts it (id=name)|where its work is: which objective=which of `doors`.
	Nothing where unknown; no taker where it is the giver again, "?" where nobody knows one. Somebody inside a dungeon
	is "Vaelan@Blackrock Spire", and his spot is its door.
	Only spots on a world map (an instance's own id is no place for the arrow)."""
	x = quests[str(q)]

	def who(refs):
		for r in refs or []:
			kind, _, ident = r.partition(':')
			table = npcs if kind == 'npc' else objects if kind == 'object' else None
			if table and table.get(ident, {}).get('name'):
				return table[ident]['name']
		return None

	def spot(pos):
		for p in pos or []:
			if p and p[0] > 900:
				return [str(int(p[0])), '%.1f' % p[1], '%.1f' % p[2]]
		return [''] * 3

	def at(refs, pos):
		ids = [r for r in refs or []]
		if ids and ids[0].startswith('npc:'):
			return spot((pos or []) + (npcs.get(ids[0][4:], {}).get('pos') or []))
		return spot(pos)

	if q in BOOKS:
		x = dict(x, start=[f'item:{BOOKS[q]}'], start_pos=[])
	if q in GIVER:
		x = dict(x, start=[f'npc:{GIVER[q]}'], start_pos=[])
	if q in TAKER:
		x = dict(x, end=[f'npc:{TAKER[q]}'], end_pos=[])
	if 'repeatable' in (x.get('flags') or []) and x.get('start') == x.get('end') and sides_of(x, npcs) == {'A', 'H'}:
		x = dict(x, end=[giver_ref('A', x, npcs)], end_pos=[])      # one on each side takes it: the row is the Alliance's
	giver, taker = who(x.get('start')), who(x.get('end'))
	from_, to = at(x.get('start'), x.get('start_pos')), at(x.get('end'), x.get('end_pos'))
	sides = sides_of(x, npcs)
	if sides:
		mine = giver_for('H' if x.get('faction') == 'H' or 'A' not in sides else 'A', x, npcs)
		if mine:
			giver, from_ = mine[0], spot([mine[1]])
	item = None
	if not giver:
		for r in x.get('start') or []:
			if r.startswith('item:') and items.get(r[5:], {}).get('name'):
				item = r[5:] + '=' + items[r[5:]]['name']

	def home(refs, name, pos):
		"""the name with the dungeon it is in, and the spot: the dungeon's door"""
		ref = next((r for r in refs or [] if dungeons.rec(r).get('name') == name), None) if name else None
		inside = dungeons.home(ref)
		return (f'{name}@{inside.partition("/")[0]}', pos if pos[0] else spot([dungeons.doors[inside]])) if inside else (name or '', pos)

	giver, from_ = home(x.get('start'), giver, from_)
	taker, to = home(x.get('end'), taker, to)
	# the one who gives it takes it back, on the spot (3 in 1,000 of the map: his step to the side): said once
	same = giver and giver == taker and from_[0] and from_[0] == to[0] and all(abs(float(a) - float(b)) < 0.35 for a, b in zip(from_[1:], to[1:]))
	for d in (work := dungeons.work(x)).values():
		if d not in doors:
			doors.append(d)
	work = ','.join(f'{k}={doors.index(d) + 1}' for k, d in work.items())
	cells = [str(q), x['name'], str(x.get('min_level') or 1), giver, *from_, *([''] * 4 if same else [taker or '?', *to]), item or '', work]
	if any(c in v for v in cells for c in '|\n]'):
		raise SystemExit(f'a name with a mark of ours in it: {cells}')
	return '|'.join(cells).rstrip('|')


# What to do for a quest in the log, short enough for the card: only where the quest's own words run past it, or tell
# its story instead of its work. Facts from those words alone; everything else the card shortens by itself.
ASKS = [
	((3802,), 'Kill Fineous Darkvire for his hammer, Ironfel. Put it on the statue at the Shrine of Thaurissan.'),
	((4742,), [(12335, 'War Master Voone has Smolderthorn.'), (12336, 'Highlord Omokk has Spirestone.'), (12337, 'Overlord Wyrmthalak has Bloodaxe.')]),
	((4743,), "Fight Emberstrife until he is weak. Place the Unforged Seal in front of him, then use the Orb on him."),
	((4264,), 'Show the note to Marshal Windsor in Blackrock Depths.'),
	((4282,), [(11464, 'General Angerforge has one.'), (11465, 'Golem Lord Argelmach has one.')]),
	((4941,), "Talk to Eitrigg. He's in Thrall's chamber in Orgrimmar."),
	((6501,), "Haleh in Winterspring can restore the Fragment of the Dragon's Eye."),
	((7509,), 'Let Onyxia breathe fire on the Unfired Ancient Blade and pick it up. Kill her and drive the blade into her while it is hot.'),
	((6570,), "Wear the Amulet of Draconic Subversion in Emberstrife's Den, then talk to him."),
	((6582,), 'Kill Scryer, the champion of the blue drakes.'),
	((6584,), 'Kill Chronalis. He guards the Caverns of Time in Tanaris.'),
	((6585,), 'Kill Axtroz, the champion of the red drakes, in Grim Batol.'),
	((6601,), 'Show Rexxar the Dull Drakefire Amulet.'),
	((5096,), "Destroy the command tent in the Scarlet camp by Felstone Field, then put the Scourge banner there."),
	((5097, 5098), 'Stand in the doorway of each tower in Andorhal and use the Beacon Torch.'),
	((5801, 5802), 'Take the Skeleton Key Mold and 2 Thorium Bars to the lava lake on top of Fire Plume Ridge.'),
	((8924,), 'Use the Ectoplasmic Distiller near ghosts.'),
	((84163,), 'Bring a Wildheart Belt and Wildheart Gloves.'),
	((8925,), 'Kill Magma Lord Bokk in the Burning Steppes for his Magma Core.'),
	((8928,), 'Buy a Fel Elemental Rod from the imp in the cave at the entrance of Darkwhisper Gorge.'),
	((8929, 8930), "Use the Ghost Revealer at the entrance to Stratholme and talk to Anthion Harmon's ghost."),
	((8960, 9032), 'Use the Ghost Revealer in Blackrock Mountain to find Bodley near Blackrock Spire.'),
	((8306,), "Find Natalia Mar'alith. She should be in Hive'Regal, in the south."),
	((8309,), "Use the Transcription Kit on the Glyphed Crystals in Hive'Ashi, Hive'Zora and Hive'Regal."),
	((8315,), 'Draw the Glyphs in the sand at the Bones of Grakkarond, south of Cenarion Hold. Then kill the Emissary.'),
	((7161,), 'Find the Frostwolf Banner in the Wildpaw cavern, southeast of the main base.'),
	((7162,), 'Find the Stormpike Banner in the Icewing Caverns, southwest of Dun Baldar.'),
	((8466, 8467), 'Deadwood furbolgs wear the feathers. You hand in five at a time.'),
	((8469,), 'Winterfall furbolgs carry the spirit beads. You hand in five at a time.'),
	((84319,), "Look for a dead Abomination somewhere in Plaguewood. Orthas' missing armor is on it."),
	((84330,), 'Maleki the Pallid in Stratholme has the runestone. Then find the Rotting Dwarf Corpse.'),
	((7667,), 'Bring an Azerothian Diamond and a Pristine Black Diamond.'),
	((7623,), 'Buy Shadowy Potions from Gorzeeki and use them to get through Jaedenar.'),
	((7637,), "High Priest Rohan in Ironforge gives you his Exorcism Censer for 150 gold."),
	((97175,), "High Priest Zayus in Orgrimmar gives you the Exorcism Censer for 150 gold."),
	((7603,), 'Use the Fel Fire by the remains of Kroshius in Shatter Scar Vale and wait for him to come back.'),
	((7602,), [(18624, "Legashi satyrs have Azshara's."), (18622, "Jaedenar Legionnaires have Jaedenar's."), (18623, "Felguard Sentries have the Dark Portal's.")]),
	((7582,), 'The Hederine demons in Darkwhisper Gorge have the tears.'),
	((7583,), 'Find a Doomguard Commander in the Tainted Scar and use the Glowing Crystal Prison on it.'),
]



def main():
	quests = B.load('quests.json')
	npcs, objects, items = B.load('npcs.json'), B.load('objects.json'), B.load('items.json')
	# the dungeon armor chain, exactly as the After 60 page has it
	# Each class has its own number for the same errand, so quests that share a name are one step.
	armor, ends, later = {}, {}, {q: x for q, x in HONOR_LATER.items() if not real(q, quests)}
	for side, last in A6.ARMOUR_END.items():
		tail = sorted(q['id'] for q in quests.values() if q.get('name') == 'Saving the Best for Last' and last in (q.get('pre') or [])
			and A6.C.out_reason(q) in (None, 'level 60 endgame, not leveling') and 'vanilla_only' not in (q.get('flags') or []))
		steps = []
		for q in B.chain_of(last, quests, side) + [last]:
			if steps and quests[str(steps[-1][0])]['name'] == quests[str(q)]['name']:
				steps[-1].append(q)
			else:
				steps.append([q])
		# the Horde paladin's and the Alliance shaman's own quests stand beside the chain, not in it
		for x in steps:
			first = quests[str(x[0])]
			if first.get('classes'):
				x += sorted(q['id'] for q in quests.values() if q['name'] == first['name'] and q['id'] not in x and q.get('classes')
					and q.get('faction') == side and q.get('open') is not False)
		missing = [q for q in ARMOR_LATER[side] if not real(q, quests)]
		ends[side] = sorted({*tail, *ARMOR_LATER[side]})
		armor[side] = [x if len(x) > 1 else x[0] for x in steps] + [ends[side]]
		names = [quests[str(x[0] if isinstance(x, list) else x)]['name'] for x in armor[side]]
		if len(set(names)) != len(names):
			raise SystemExit(f'the armor chain names a step twice: {names}')
		later.update({q: (tail[0], 'Saving the Best for Last') for q in missing})
	# Journeyman Riding's mount quest, by race id
	epic = {}
	for q in range(99210, 99219):
		x = quests[str(q)]
		if x['name'] != 'An Epic Ride':
			raise SystemExit(f'{q} is {x["name"]}, not An Epic Ride')
		for r in x.get('races') or []:
			epic[r] = q
	groups = [ONY_A, ONY_H, BRD, UBRS, SCHOLO_A, SCHOLO_H, MOUNT_PALADIN_A, MOUNT_PALADIN_H, MOUNT_WARLOCK, QUELSERRAR, DEMAND, HONOR,
		*ONYXIA_HEAD.values(), BROOCH, SUMMIT, SILITHUS, VYRAL, RING, MANTLES, *ALTERAC.values(), *FIRSTS.values(), *(steps for steps, _ in CRAFT.values()),
		*(g for c in CLASS.values() for e in c for g in (e if isinstance(e, tuple) else (e,)))]
	for group in groups:
		check([q for x in group for q in x] if isinstance(group, tuple) else group, quests)

	# aim: what kind of gear a goal is for, so the goals can sort themselves by the gear you have (Sixty.lua, LEAN):
	# "dungeon" (dungeon gear, and the ways into dungeons), "set" (the better dungeon set), "raid", or "gear" (what is still to get)
	goals = []

	def goal(*parts):
		goals.append('\t{ ' + ', '.join(parts) + ' },')

	# a name too long for a row of the smallest book has a short one there (name); the page and the card say it whole (full)
	def chain(key, shelf, name, about, steps=None, A=None, H=None, full=None, errands=None, **more):
		parts = [f'key = {s(key)}', f'shelf = {s(shelf)}', f'name = {s(name)}', f'about = {s(about)}', 'kind = "chain"']
		if full:
			parts.append(f'full = {s(full)}')
		if steps is not None:
			parts.append('steps = ' + lua_steps(steps))
		if A is not None:
			parts.append('A = ' + lua_steps(A))
		if H is not None:
			parts.append('H = ' + lua_steps(H))
		parts += errand_cells(errands, quests)
		for k, v in more.items():
			parts.append(f'{k} = {v}')
		goal(*parts)

	goal('key = "riding"', 'shelf = "start"', 'name = "Fast riding"', 'full = "Journeyman Riding"',
		'about = "Lets you ride the fast mounts. Your riding trainer teaches it."',
		'kind = "ride"', 'main = true', 'skip = { 2, 9 }')
	chain('mountpal', 'start', 'Your paladin mount', 'The quest for your class mount. You get the fast riding skill with it.',
		errands={'A': (MOUNT_PALADIN_A,), 'H': MOUNT_PALADIN_H}, classes='{ 2 }', main='true', spell=33391)
	chain('mountlock', 'start', 'Your warlock mount', 'The quest for your class mount. You get the fast riding skill with it.',
		errands=MOUNT_WARLOCK, classes='{ 9 }', main='true', spell=33391)
	goal('key = "epic"', 'shelf = "start"', 'name = "Your epic mount"',
		'about = "Once you know Journeyman Riding, the mount seller next to your riding trainer has a quest for you."',
		'kind = "epic"', 'main = true', 'skip = { 2, 9 }', 'byRace = { ' + ', '.join(f'[{r}] = {q}' for r, q in sorted(epic.items())) + ' }')

	for cls, errands in sorted(CLASS.items()):
		mine = [[e[k] if isinstance(e, tuple) else e for e in errands] for k in (0, 1)]
		steps = [[q for e in m for q in e] for m in mine]
		sizes = [lua_steps([len(e) for e in m]) for m in mine]
		sides = {'steps': steps[0]} if steps[0] == steps[1] else {'A': steps[0], 'H': steps[1]}
		chain(f'class{cls}', 'start', 'Class quests at 60', 'Your class quests in the Sunken Temple and the Dire Maul library.' if len(errands) == 2
			else 'Quests only your class gets: the Sunken Temple, the Dire Maul library and more.', classes=f'{{ {cls} }}', main='true', aim='"dungeon"',
			parts=sizes[0] if sizes[0] == sizes[1] else f'{{ A = {sizes[0]}, H = {sizes[1]} }}', **sides)

	chain('brd', 'keys', 'Shadowforge Key', 'Opens the inner doors of Blackrock Depths.', steps=BRD, item=11000, main='true', aim='"dungeon"')
	chain('ubrs', 'keys', 'Upper Blackrock key', 'Two quests with the same name. The second one gives you the key. One key per group is enough.',
		full='Upper Blackrock Spire key', steps=UBRS, item=12344, main='true', aim='"dungeon"')
	chain('scholo', 'keys', 'Scholomance key', 'The Skeleton Key lets you into Scholomance.', A=SCHOLO_A, H=SCHOLO_H, item=13704, main='true', aim='"dungeon"')
	for key, name, item, about, how, page in (
		('crescent', 'Crescent Key', 18249, 'Opens the north and west wings of Dire Maul. Pusillin has it, in the east wing.', ('Pusillin', 'Dire Maul'), 'Dire Maul'),
		('stratkey', 'Key to the City', 12382, 'The master key to the gates of Stratholme.', ('Magistrate Barthilas', 'Stratholme'), 'Stratholme')):
		goal(f'key = {s(key)}', 'shelf = "keys"', f'name = {s(name)}', f'about = {s(about)}', 'kind = "own"', f'item = {item}',
			f'from = {{ {s(how[0])}, {s(how[1])} }}', 'page = "dungeons"', f'focus = {s(page)}', 'aim = "dungeon"', *(['main = true'] if key == 'crescent' else []))      # (the library, your class book and two of the three wings are behind it)
	# after the keys: its quests go through the same two dungeons
	chain('onyxia', 'raids', 'Onyxia attunement', "You need the Drakefire Amulet to get into Onyxia's Lair. The quests for it take you through the Blackrock dungeons.",
		errands={'A': (ONY_A,), 'H': ONY_H}, item=16309, done='{ A = { 6502 }, H = { 6602 } }', main='true', aim='"raid"')

	goal('key = "raidset"', 'shelf = "raids"', 'name = "Your raid set"',
		'about = "Each piece costs a token from a raid boss and some dungeon items. Loren Ravenlock in Mount Hyjal makes the trade."',
		'kind = "set"', 'main = true', 'aim = "raid"')
	chain('onyhead', 'raids', "Onyxia's head", "One player in the raid can loot her head. Hand it in for a ring, a necklace or a trinket.", A=ONYXIA_HEAD['A'], H=ONYXIA_HEAD['H'], aim='"raid"')
	chain('brooch', 'raids', 'Wardens\' brooch', 'It lets you into the prison inside The Barrow Deeps.',
		full='Brooch of the Wardens', steps=BROOCH, item=277136, main='true', aim='"raid"')
	chain('summit', 'raids', 'Hyjal raid quests', 'Jereman has three quests for you inside Hyjal Summit. Each one gives you reputation with the Guardians of Hyjal.', full='Hyjal Summit quests', steps=SUMMIT, main='true', aim='"raid"')

	chain('armor', 'gear', 'Dungeon armor', 'A long quest chain. You trade your dungeon armor set for a better one, piece by piece.',
		A=armor['A'], H=armor['H'], done='{ A = ' + lua_steps(ends['A']) + ', H = ' + lua_steps(ends['H']) + ' }', line='true', aim='"set"')
	chain('quelserrar', 'gear', "Quel'Serrar", 'A sword for warriors and paladins. It takes Onyxia to forge it.', steps=QUELSERRAR, classes='{ 1, 2 }', aim='"raid"')

	chain('silithus', 'gear', 'Silithus quests', 'Two quest chains. One ends with gear for your class, the other with gloves or a necklace. Both give Cenarion Circle reputation.',
		steps=SILITHUS + VYRAL, parts=lua_steps([len(SILITHUS), len(VYRAL)]))
	chain('rings', 'gear', "The Watchers' ring", 'Bring 8 Enchanted Thorium Bars and pick one of four rings. The Watchers make it better at Honored, Revered and Exalted.', steps=RING)
	chain('mantles', 'gear', 'Shoulder enchants', 'The Argent Dawn sells them for Valor Tokens. At Revered they protect you from one kind of magic, at Exalted from all of them.', steps=MANTLES)
	for key, name, about in (
		('smith', 'Raid armor recipes', 'Recipes from the Guardians of Hyjal, for blacksmiths, leatherworkers and tailors at 300. You pick which piece you learn.'),
		('alch', 'Raid flasks', 'Recipes from the Guardians of Hyjal, for alchemists at 300.'),
		('engi', 'Raid ammunition', 'Recipes from the Guardians of Hyjal, for engineers at 300.'),
		('ench', 'Raid enchants', 'Recipes from the Guardians of Hyjal, for enchanters at 300.')):
		steps, skills = CRAFT[key]
		chain('craft' + key, 'gear', name, about, steps=steps, skills='{ ' + ', '.join(f'[{k}] = 300' for k in skills) + ' }')

	# ---- today, and this week
	goal('key = "coins"', 'shelf = "today"', 'name = "Dungeon coins"',
		'about = "The bosses in level 60 dungeons give you Tarnished Undermine Reals, once a day each. Pix Xizzix in Booty Bay sells gear for them."',
		'kind = "coins"', 'week = true', 'aim = "dungeon"')
	goal('key = "cool"', 'shelf = "today"', 'name = "Profession cooldowns"', 'about = "The things you can only make once a day or less often."',
		'kind = "cool"', f'spells = {lua_steps(COOLDOWNS)}', 'week = true')
	goal('key = "demand"', 'shelf = "week"', 'name = "In Demand"',
		'about = "A weekly quest from Pix Xizzix in Booty Bay. Bring what dungeon bosses drop. It disappears at the weekly reset, so hand it in before then."',
		'kind = "weekly"', f'ids = {lua_steps(DEMAND)}', 'week = true')
	for key, name, mapid, about, need in (
		('ony-raid', "Onyxia's Lair", 249, "A 40 player raid in Dustwallow Marsh. It resets each week. Keep the Drakefire Amulet in your bags. You don't have to wear it.", 'onyxia'),
		('hyjal-raid', 'Hyjal Summit', 2981, 'A 20 player raid with 13 bosses, by the World Tree in Mount Hyjal. It resets each week.', None),
		('barrow-raid', 'The Barrow Deeps', 3052, 'A 10 player raid under Mount Hyjal. You can walk in from Mount Hyjal, Winterspring or Blackmaw Hold. It resets each week. The Brooch of the Wardens lets you into the prison inside it.', None)):
		parts = [f'key = {s(key)}', 'shelf = "week"', f'name = {s(name)}', f'about = {s(about)}', 'kind = "lock"', f'map = {mapid}', 'week = true', 'aim = "raid"']
		if need:
			parts.append(f'need = {s(need)}')
		goal(*parts)
	goal('key = "fish"', 'shelf = "week"', 'name = "Fishing contest"', 'about = "Every Sunday in Stranglethorn Vale. Bring 40 Speckled Tastyfish to Riggle Bassbait in Booty Bay."',
		'kind = "weekly"', f'ids = {{ {FISHING} }}', 'day = 1')
	chain('honor', 'pvp', 'Field of Honor', 'Ten PvP quests from Wizzik Dustfizz in Gadgetzan, a new one each week. They give Honor and Rank Points. You can still do the weeks you missed.',
		steps=HONOR + list(HONOR_LATER), each='true')
	goal('key = "honorgear"', 'shelf = "pvp"', 'name = "Honor gear"',
		'about = "Blue armor for your class and epic weapons. You buy them with Honor and battleground marks."', 'kind = "honor"')
	chain('alterac', 'pvp', 'Alterac rewards', 'A trinket that gets better as your reputation goes up, and a weapon you pick when you win.', full='Alterac Valley rewards',
		A=ALTERAC['A'], H=ALTERAC['H'], parts='{ 6, 2 }')
	chain('firsts', 'pvp', 'Battleground quests', 'The quests you can do once in each battleground: take graveyards, towers, mines and bases.', A=FIRSTS['A'], H=FIRSTS['H'], each='true', parts='{ 1, 1, 1, 3, 1, 1 }')

	# ---- standings (the game's own faction ids; 6 Honored, 7 Revered)
	WHOLE = {'durotar': 'Durotar Supply and Logistics', 'commerce': 'Azeroth Commerce Authority', 'theramore': 'Theramore Expeditionary Force'}
	things, only = {}, {}

	# (the button to where a thing drops is only for what the Farming page has)
	with open(os.path.join(B.ROOT, 'addon', 'NakisEmber_Farm', 'FarmDrops.lua'), encoding='utf-8') as fh:
		farmed = {int(i) for i in re.findall(r'^\t\[(\d+)\] = "', fh.read(), re.M)}

	def thing(i, *who):
		x = items.get(str(i)) or {}
		return (x.get('name') or NAMES[i], i in farmed and bool(who or x.get('sources')), *(who or FROM.get(i, ())))

	for (slot, boss, raid, tokens, turnins, finds), word in zip(PIECES, ('Helm', 'Pauldrons', 'Chestguard', 'Gloves', 'Leggings', 'Boots')):
		check(turnins, quests)
		for i, whose in zip(tokens, ('Harbinger', 'Sentinel', 'Warden')):
			name = f'Corrupted {word} of the {whose}'
			if (items.get(str(i)) or {}).get('name') not in (None, name):
				raise SystemExit(f'{i} is not {name}')
			things[i] = (name, False, boss, raid)
		for i, who in finds.items():
			things[i] = thing(i, *who)
		for q in turnins:
			only[q] = True
			asked = {int(o['target'][5:]) for o in quests[str(q)].get('objectives') or [] if o['target'].startswith('item:')}
			if not asked <= {tokens[turnins.index(q)], *finds}:
				raise SystemExit(f'{q} asks {asked}, not {tokens}, {finds}')
	for key, shelf, name, fid, want, about, side in (
		('watchers', 'rep', 'The Watchers', 2819, 8, 'An Unsullied Owl Statuette from The Barrow Deeps gives you 1,500 reputation. At Honored you can buy their Intricate Filigree for 180 gold, at Exalted a night saber to ride for 200.', None),
		('hyjal', 'rep', 'Guardians of Hyjal', 2765, 7, 'You earn it in Mount Hyjal and its raid. Crafters get recipes at Friendly. At Revered you can buy the Rousing Seed Pod.', None),
		('barkskin', 'rep', 'Barkskin Burrow', 2747, 8, 'Kill Deadwood furbolgs in Mount Hyjal and bring their beads to Brerufa. You can buy a bag at Honored and a trinket at Exalted.', None),
		('argent', 'rep', 'Argent Dawn', 529, 6, 'Kill the undead in the Plaguelands and hand in what they drop.', None),
		('timbermaw', 'rep', 'Timbermaw Hold', 576, 6, 'Friendly furbolgs between Felwood and Winterspring. Kill the other tribes and hand in their feathers, beads and pouches.', None),
		('cenarion', 'rep', 'Cenarion Circle', 609, 6, 'The druids in Silithus. Their quests take you about a third of the way to Honored. They have no repeatable hand-ins yet.', None),
		('thorium', 'rep', 'Thorium Brotherhood', 59, 6, 'The dwarves in Searing Gorge. You earn it with their quests there. They have no repeatable hand-ins yet.', None),
		('wintersaber', 'rep', 'Wintersaber Trainers', 589, 8, 'Rivern Frostwind, up on a rock in Winterspring, has quests you can do over and over.', 'A'),
		('ravasaur', 'rep', 'Ravasaur Trainers', 630, 8, "Mor'vek in Un'Goro Crater has quests you can do over and over. At Exalted he sells the Venomhide Ravasaur.", 'H'),
		('durotar', 'rep', 'Durotar Supply', 2587, 8, "Start with Craftsman's Writs, they give the most reputation. Each one asks for something crafted and counts once. You can buy recipes and enchants, and the Pack Kodo at Exalted.", 'H'),
		('commerce', 'rep', 'Azeroth Commerce', 2586, 8, "Start with Craftsman's Writs, they give the most reputation. Each one asks for something crafted and counts once. You can buy recipes and enchants, and the Pack Kodo at Exalted.", 'A'),
		('shendralar', 'rep', "Shen'dralar", 809, 8, 'The elves in the Dire Maul library. Bring them a libram and the things that go with it.', None),
		('ravenholdt', 'rep', 'Ravenholdt', 349, 8, 'The rogues at Ravenholdt Manor. They want Heavy Junkboxes, which rogues pick from pockets.', None),
		('orgrimmar', 'city', 'Orgrimmar', 76, 8, None, 'H'), ('trolls', 'city', 'Darkspear Trolls', 530, 8, None, 'H'),
		('thunderbluff', 'city', 'Thunder Bluff', 81, 8, None, 'H'), ('undercity', 'city', 'Undercity', 68, 8, None, 'H'),
		('windshapers', 'city', 'Windshapers', 2778, 8, None, 'H'),
		('stormwind', 'city', 'Stormwind', 72, 8, None, 'A'), ('ironforge', 'city', 'Ironforge', 47, 8, None, 'A'),
		('darnassus', 'city', 'Darnassus', 69, 8, None, 'A'), ('gnomeregan', 'city', 'Gnomeregan Exiles', 54, 8, None, 'A'),
		('highorder', 'city', 'High Order', 2779, 8, None, 'A'),
		('darkspear', 'pvp', 'Darkspear Raiders', 2798, 8, 'You earn it in the Darkspear Islands battleground.', 'H'),
		('theramore', 'pvp', 'Theramore Force', 2799, 8, 'You earn it in the Darkspear Islands battleground.', 'A'),
		('frostwolf', 'pvp', 'Frostwolf Clan', 729, 8, 'You earn it in Alterac Valley.', 'H'), ('stormpike', 'pvp', 'Stormpike Guard', 730, 8, 'You earn it in Alterac Valley.', 'A'),
		('warsong', 'pvp', 'Warsong Outriders', 889, 8, 'You earn it in Warsong Gulch.', 'H'), ('silverwing', 'pvp', 'Silverwing Sentinels', 890, 8, 'You earn it in Warsong Gulch.', 'A'),
		('defilers', 'pvp', 'The Defilers', 510, 8, 'You earn it in Arathi Basin.', 'H'), ('arathor', 'pvp', 'League of Arathor', 509, 8, 'You earn it in Arathi Basin.', 'A')):
		about = about or 'Hand in cloth for reputation: each kind once, then 20 Runecloth at a time, as often as you like.'
		parts = [f'key = {s(key)}', f'shelf = {s(shelf)}', f'name = {s(name)}', f'about = {s(about)}', 'kind = "rep"', f'faction = {fid}', f'want = {want}']
		if key in WHOLE:
			parts.append(f'full = {s(WHOLE[key])}')
		if side:
			parts.append(f'side = {s(side)}')
		parts += errand_cells(ERRANDS.get(key), quests)
		if key in FARM:
			parts.append(f'farm = {s(FARM[key])}')
		rows_ = []
		for h in HANDS.get(key, ()):
			if not any(real(q, quests) for q in h['q']):      # nobody offers it in this game (yet)
				continue
			check([h['q'], *h['first']], quests)
			for q in h['q']:
				asked = {o['target'][5:]: o.get('need') for o in quests[str(q)].get('objectives') or [] if o['target'].startswith('item:')}
				for i, n in h['items'].items():
					if q != 5582 and (str(i) not in asked or asked[str(i)] not in (None, n)):
						raise SystemExit(f'{q} asks {asked}, not {h["items"]}')
				only[q] = True
			for f in h['first']:
				for q in f:
					only.setdefault(q, s(key))
			for i, n in h['items'].items():
				things[i] = thing(i)
				if n > 1 and i not in MANY and i not in ONE_WORD:
					raise SystemExit(f'{n} of {things[i][0]}: what is the word for many?')
			if set(h['items']) - {14047, 262917} and not h['how']:      # (Runecloth, and a crate you make: nothing to say)
				raise SystemExit(f'{h["q"]}: how do you come by {h["items"]}?')
			cells = ['q = ' + lua_steps(h['q'])]
			for k in ('pays', 'lo', 'hi'):
				if h[k] is not None:
					cells.append(f'{k} = {h[k]}')
			if h['side'] and not side:
				cells.append(f'side = {s(h["side"])}')
			if h['classes']:
				cells.append(f'classes = {lua_steps(h["classes"])}')
			if h['first']:
				cells.append('first = ' + lua_steps([f if len(f) > 1 else f[0] for f in h['first']]))
			if h['items']:
				cells.append('items = { ' + ', '.join(f'{i}, {n}' for i, n in h['items'].items()) + ' }')
			for k in ('how', 'what'):
				if h[k]:
					cells.append(f'{k} = {s(h[k])}')
			rows_.append('{ ' + ', '.join(cells) + ' }')
		if rows_:
			parts.append('hand = {\n\t\t' + ',\n\t\t'.join(rows_) + ' }')
		goal(*parts)

	goal('key = "best"', 'shelf = "gear"', 'name = "Gear to chase"', 'about = "The best gear to get next for your class, and where it drops."',
		'kind = "gear"', 'page = "gear"', 'main = true', 'aim = "gear"')

	goal('key = "mounts"', 'shelf = "more"', 'name = "Mounts to chase"', 'about = "Rare mounts you can get at 60, and where they come from."', 'kind = "mounts"')
	goal('key = "dawn"', 'shelf = "more"', 'name = "The Dawn Waker"',
		'about = "A secret in 20 steps that no quest giver tells you about. One step takes five players, the last one a raid."',
		'kind = "hunt"', 'ids = { 93161, 97029, 98028, 6922, 98685 }')
	goal('key = "legacy"', 'shelf = "more"', 'name = "Legacy challenges"',
		'about = "Each one gives your whole account a Legacy Point. Innkeeper Wiley in Ratchet has rewards for them, starting at 15 points."', 'kind = "legacy"')

	# ---- the other pages of the book
	for key, shelf, name, about, page, focus in (
		('dungeons', 'gear', 'Level 60 dungeons', 'Every dungeon and its quests. Pick up the quests before you go in.', 'dungeons', 'all'),
		('farm', 'gear', 'Farming', 'Where things drop, and what is worth gathering.', 'farm', None),
		('profs', 'more', 'Professions', 'Get your skills to 300 and use their cooldowns.', 'profs', None),
		('after', 'more', 'Cloth and totems', 'Cloth for the cities, the Timbermaw totems and the Tanaris robot.', 'dungeons', 'after')):
		parts = [f'key = {s(key)}', f'shelf = {s(shelf)}', f'name = {s(name)}', f'about = {s(about)}', 'kind = "page"', f'page = {s(page)}']
		if focus:
			parts.append(f'focus = {s(focus)}')
		goal(*parts)

	used = set()
	for group in [*groups, armor['A'], armor['H'], list(epic.values())]:
		for i in group:
			used.update(i if isinstance(i, list) else [i])
	for given in ERRANDS.values():
		for part in [part for lists in (given.values() if isinstance(given, dict) else [given]) for part in lists]:
			for i in part:
				used.update(i if isinstance(i, list) else [i])
	for i, who in BEGINS.items():
		if not items.get(str(i)):
			raise SystemExit(f'no item {i}')
		things[i] = (items[str(i)]['name'], False, *who)
	for q, asked in PIX.items():
		if {int(o['target'][5:]) for o in quests[str(q)]['objectives'] if o['target'].startswith('item:')} != set(asked):
			raise SystemExit(f'{q} asks for something else now')
		for i, (boss, *_) in asked.items():
			who = {npcs[r[4:]]['name'] for r in items[str(i)].get('sources') or {} if r.startswith('npc:')}
			if boss not in who:
				raise SystemExit(f'{i} {items[str(i)]["name"]}: {who}, not {boss}')
	shared = set(used)
	only = {q: k for q, k in only.items() if k is True or q not in shared}      # opened for a reputation and nothing else
	used.update(only)
	used.update((COIN_FIRST, FISHING))
	used.update(HONOR_LATER)
	used.update(later)
	for q, (like, name) in later.items():
		quests[str(q)] = dict(quests[str(like)], id=q, name=name)
	# what players must know to find a giver: the project's own notes (questdb/hints, facts in our own words)
	with open(os.path.join(B.ROOT, 'questdb', 'hints', 'dungeon-hints.json'), encoding='utf-8') as fh:
		notes = {int(q): x['hint'] for q, x in json.load(fh)['quests'].items() if int(q) in used}
	# said only on the way to the spirit: it takes the first two and gives the others. What it eats is said before that.
	spirit = 'The spirit shows up in Dire Maul once you have killed Tendris Warpwood.'
	for q, seller in ((7643, 'Merideth Carlson in Southshore'), (97182, 'Nathanos Blightcaller in the Eastern Plaguelands')):
		feed = f'Bring the spirit Manna-Enriched Horse Feed. {seller} makes it from 20 Enriched Manna Biscuits, which the Argent Dawn sells, and 50 gold.'
		notes[q] = {'go': feed, 'log': feed, 'ready': spirit}
	for q in (5218, 5221, 5224):
		notes[q] = {'gather': 'Alchemist Arbington in Chillwind Camp and Apothecary Dithers at the Bulwark sell the Arcane Quickener.'}
	for q in (7644, 97183):
		notes[q] = {'go': spirit}
	# what starts from an item: how you come by it
	notes[7507] = {'go': 'A rare drop from any boss in Dire Maul. The dusty tomes lying around in there can have it too.'}
	for q in BOOKS:
		notes[q] = {'go': 'The dusty tomes lying around in there can have it too.'}
	notes[4264] = {'go': 'The mobs in Blackrock Depths drop it. It can take a few kills.'}
	notes[6681] = {'go': 'Ask a rogue trainer about it and you get the letter.'}
	for q in (7490, 7495):
		notes[q] = {'go': "Onyxia drops it. Her lair is a 40 player raid in Dustwallow Marsh."}
	notes[96265] = {'go': 'The bosses in The Barrow Deeps drop shards. Put them together and you get the gemstone.'}
	crate = 'You make one from an empty Waylaid Crate and a Forged Delivery Receipt. The scribe next to the people you hand it to sells the receipt.'
	notes[93862] = {'gather': crate, 'log': crate}
	# what each week of the Field of Honor asks, and pays
	for week, (q, (ask, points)) in enumerate(HONOR_ASKS.items(), 1):
		notes[q] = {'go': f'Week {week}: {ask[0].lower()}{ask[1:]} You get 300 Honor and {points:,} Rank Points.'}
	for week, q in ((9, 96920), (10, 96921)):
		notes[q] = {'go': f"We don't know what week {week} asks yet."}
	notes[3801] = notes[3802] = 'You can only see Franclorn while you are dead. Talk to him as a ghost.'      # (both quests are the ghost's; two lines on the card)
	mine = {q: quests[str(q)].get('classes') for q in used if quests[str(q)].get('classes')}
	mine.update({q: [c] for q, c in ARMOR_CLASS.items()})
	for side in 'AH':      # every step of the armor chain has a quest for every class of its side
		for x in armor[side]:
			if isinstance(x, list):
				got = sorted({c for q in x for c in mine[q]})
				if got != [1, 2, 3, 4, 5, 7, 8, 9, 11]:
					raise SystemExit(f'{side} {quests[str(x[0])]["name"]}: only classes {got}')
	cloth = {}
	for q in used:
		if quests[str(q)]['name'].startswith('A Donation of ') or q == RING[0] or q in MANTLES[0] + MANTLES[1]:
			o, = [o for o in quests[str(q)]['objectives'] if o['target'].startswith('item:')]
			cloth[q] = (int(o['target'][5:]), o['need'])
	# a standing somebody wants before they offer it (a hand-in you can repeat has its own: lo)
	need = {q: quests[str(q)]['min_rep'] for q in used if only.get(q) is not True and quests[str(q)].get('min_rep') and quests[str(q)]['min_rep'][1] > 0}
	dungeons = Dungeons(npcs, objects, items)
	doors = []
	rows = [quest_row(q, quests, npcs, objects, items, dungeons, doors) for q in sorted(used)]
	# a quest with a giver on each side: the row holds the Alliance's, these are the Horde's
	horde = {}
	for q in sorted(used):
		x = quests[str(q)]
		if sides_of(x, npcs) == {'A', 'H'} and x.get('faction') not in ('A', 'H'):
			name, p = giver_for('H', x, npcs)
			horde[q] = f'{{ {s(name)}, {p[0]}, {p[1]:.1f}, {p[2]:.1f} }}'

	os.makedirs(os.path.dirname(OUT), exist_ok=True)
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('-- Made by route/build_sixty.py from questdb. Do not edit by hand.\n'
			'-- The goals of the Level 60 page and the card at 60 (Sixty.lua, Page.lua), in the order the card picks them.\n'
			'local NR = _G.EmbertraceSixtyHost\nif not NR then return end\nNR.sixtyGoals = {\n' + '\n'.join(goals) + '\n}\n'
			'-- every quest of the goals, one a line, read when somebody looks at it (X.entry):\n'
			'-- id|name|level needed|giver|map|x|y|taker|map|x|y|item that starts it (id=name)|which objective=which of the doors below; no taker: the giver again\n'
			'NR.sixtyQuests = [[\n\n' + '\n'.join(rows) + '\n]]\n'
			'-- the dungeons that work is in, and their doors: { map, x, y, name }\n'
			'NR.sixtyDoors = {\n' + '\n'.join('\t{ %d, %.1f, %.1f, %s },' % (*dungeons.doors[d], s(d.partition('/')[0])) for d in doors) + '\n}\n'
			'-- who gives it to the Horde, where each side has its own: { giver, map, x, y }\n'
			'NR.sixtyHorde = {\n' + '\n'.join(f'\t[{q}] = {h},' for q, h in horde.items()) + '\n}\n'
			'-- whose quest it is, by class id, where an errand has one for each class\n'
			'NR.sixtyClass = {\n' + '\n'.join(f'\t[{q}] = ' + (str(c[0]) if len(c) == 1 else '{ ' + ', '.join(map(str, c)) + ' }') + ',' for q, c in sorted(mine.items())) + '\n}\n'
			'-- hand-ins you can do again (true), and the quests that only open them for a reputation (its goal)\n'
			'NR.sixtyOnly = {\n' + '\n'.join(f'\t[{q}] = {"true" if k is True else k},' for q, k in sorted(only.items())) + '\n}\n'
			'-- what the hand-ins take: { name, true when something drops it, who has it, where }\n'
			'NR.sixtyItems = {\n' + '\n'.join(f'\t[{i}] = {{ {s(n)}, {"true" if d else "false"}{"".join(", " + s(w) for w in who)} }},' for i, (n, d, *who) in sorted(things.items())) + '\n}\n'
			'-- and what more than one of them is called\n'
			'NR.sixtyMany = { ' + ', '.join(f'[{i}] = {s(n)}' for i, n in sorted(MANY.items())) + ' }\n'
			"-- what this week's In Demand can ask, by its quest: { item, name, boss, the boss for short, dungeon, the dungeon for short }\n"
			'NR.sixtyPix = {\n' + '\n'.join(f'\t[{q}] = {{ ' + ', '.join(f'{{ {i}, {s(items[str(i)]["name"])}, ' + ', '.join(s(w) for w in (*who, who[2])[:4]) + ' }' for i, who in asked.items()) + ' },' for q, asked in PIX.items()) + '\n}\n'
			'-- what a quest wants before it is offered: { faction, points }\n'
			'NR.sixtyNeed = {\n' + '\n'.join(f'\t[{q}] = {{ {f}, {n} }},' for q, (f, n) in sorted(need.items())) + '\n}\n'
			'-- the raid set: which token is yours by class, { slot, tokens, quests, finds }, and the pieces of your sets in the same order\n'
			'NR.sixtySet = { token = { ' + ', '.join(f'[{c}] = {k}' for c, k in sorted(TOKEN.items())) + ' },\n\tpieces = {\n'
			+ '\n'.join(f'\t\t{{ {s(slot)}, {lua_steps(tokens)}, {lua_steps(turnins)}, {lua_steps(finds)} }},' for slot, _, _, tokens, turnins, finds in PIECES)
			+ '\n\t},\n\tsets = { ' + ', '.join(f'[{c}] = {s(" ".join(x))}' for c, x in sorted(SETS.items())) + ' } }\n'
			'-- Honor gear: { price, mark, how many } by slot, the pieces of each class in that order, and the arms { price, mark, how many, A, H }\n'
			f'NR.sixtyHonor = {{ id = {HONOR_ID},\n\tslots = {{ ' + ', '.join(f'{{ {a}, {MARK[m]}, {n} }}' for a, m, n in HONOR_SLOTS) + ' },\n'
			+ ''.join(f'\t{side} = {{ ' + ', '.join(f'[{c}] = {s(x)}' for c, x in sorted(g.items())) + ' },\n' for side, g in HONOR_GEAR.items())
			+ '\tarms = { ' + ', '.join(f'{{ {a}, {MARK[m]}, {n}, {s(x)}, {s(y)} }}' for a, m, n, x, y in HONOR_ARMS) + ' },\n'
			'\tmarks = { ' + ', '.join(f'[{MARK[m]}] = {s(n)}' for m, n in MARK_NAMES.items()) + ' },\n\tvendor = { '
			+ ', '.join('{} = {{ {}, {}, {}, {} }}'.format(side, s(npcs[str(i)]['name']), *npcs[str(i)]['pos'][0]) for side, i in HONOR_VENDOR.items()) + ' } }\n'
			'-- mounts worth chasing: { item, spell, name, how, side }\n'
			'NR.sixtyMounts = {\n' + '\n'.join(f'\t{{ {i}, {sp}, {s(n)}, {s(how)}{", " + s(side) if side else ""} }},' for i, sp, n, how, side in MOUNTS) + '\n}\n'
			'-- the secret, a step a line, read only once somebody looks (X.hunt): name|words before it|map|x|y|who|what to do|what shows it is done\n'
			'NR.sixtyHunt = [[\n' + '\n'.join('|'.join([n, get, str(m), str(x), str(y), who, do, ' '.join(f'{k}={",".join(map(str, v)) if isinstance(v, list) else 1 if v is True else v}' for k, v in more.items())])
				for n, get, (m, x, y), who, do, more in DAWN) + '\n]]\n'
			'-- Legacy challenges: { what, first and last achievement of each run, the same of their twins }\n'
			'NR.sixtyLegacy = {\n' + '\n'.join(f'\t{{ {s(n)}, {pairs(a)}, {pairs(b)} }},' for n, a, b in LEGACY) + '\n}\n'
			f'NR.sixtyCoins = {{ id = {COIN}, first = {COIN_FIRST},\n\tplaces = {{\n'
			+ '\n'.join(f'\t\t{{ {s(n)}, {{ ' + ', '.join(f'{{ {q}, {s(b)} }}' for q, b in bosses.items()) + f' }}, {m} }},' for m, n, bosses in COIN_BOSSES) + '\n\t},\n'
			'\twares = {\n' + '\n'.join(f'\t\t{{ {i}, {p}, {lua_steps(c) if c else "false"}, {s(n)}{", true" if no else ""} }},' for i, p, c, n, *no in COIN_WARES) + '\n\t} }\n'
			'-- a first donation asks for more than you may carry: { item, how many, its name }\n'
			'NR.sixtyBring = {\n' + '\n'.join(f'\t[{q}] = {{ {i}, {n}, {s(items[str(i)]["name"].replace("Argent Dawn ", "") + ("" if items[str(i)]["name"].endswith("loth") else "s"))} }},' for q, (i, n) in sorted(cloth.items())) + '\n}\n'
			'NR.sixtyHints = {\n' + '\n'.join(f'\t[{q}] = {s(t)},' if isinstance(t, str) else f'\t[{q}] = {{ ' + ', '.join(f'{k} = {s(v)}' for k, v in t.items()) + ' },' for q, t in sorted(notes.items())) + '\n}\n'
			'-- what to do for a quest in your log, where its own words are too long for the card or leave out the one thing you need\n'
			'NR.sixtyAsk = {\n' + '\n'.join(f'\t[{q}] = {s(t) if isinstance(t, str) else "{ " + ", ".join(f"{i}, {s(x)}" for i, x in t) + " }"},' for q, t in sorted(((q, t) for ids, t in ASKS for q in ids if q in used), key=lambda a: a[0])) + '\n}\n')
	print(f'{OUT}: {len(goals)} goals, {len(rows)} quests')


if __name__ == '__main__':
	main()
