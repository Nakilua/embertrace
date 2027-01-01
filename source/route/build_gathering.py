"""build_gathering.py: what the gathering professions need to know, small enough to ship.

  python route/build_gathering.py
  python route/build_gathering.py --in-place     only the smelts, the beasts and the corrected zones (LIES), into the file as
                                                 it stands (no spawn lists needed): the very same rows a full build writes

Writes addon/NakisEmber/Data/Gather.lua and route/out/gathering.md to read.

For Mining and Herbalism: every kind of vein or herb, the skill it needs, and the zones that
have the most of it on each continent (counted from pfQuest's vanilla spawn list, MIT). Only
counts per zone: no spots, no marks. Your map addon shows the nodes; we only say which zone is
worth the walk at your skill and level.

For Mining also the smelts a trainer teaches (questdb recipes.json: client colours), so the
card can say "smelt 8 Copper Ore now" when the ore in your bags still gives points. The colours are
the game's own (SkillLineAbility): Steel, Mithril, Truesilver, Thorium and Azerothium are grey from the
skill that teaches them, so nobody is promised points for those.

For Fishing: the skill each zone's water wants before fish stop getting away (cMaNGOS
skill_fishing_base_level, GPL; a zone's base plus 95 catches everything).

Forever's own zones are in neither: theirs are the places players' games met a vein or herb (EG Link, CC BY 4.0, data
from Efficient Games), a low count that grows with every refresh. Zephras Isle is left out: it lies on neither
continent, and nobody should be sent there from one.

For Skinning: the skill a beast wants follows from its level; how many beasts of which levels a zone has
is counted from who can be skinned (the "hides" of addon/NakisEmber_Tips/Facts.lua, made by build_tips.py: run
that first) and where they stand (questdb/data/npcs.json). Beasts anybody can meet alone: no elites, no rares.

Inputs (gitignored, see questdb/.sources/):
  questdb/.sources/pfquest/db/objects.lua, db/enUS/objects.lua, db/enUS/zones.lua
  questdb/.sources/cmangos/ClassicDB_1_12_1_z2815.sql.gz
  questdb/.sources/eglink (route/forever_counts.py)
  questdb/data/recipes.json, questdb/client/trainer-ranks.json
No Wowhead, no Polestar, no guide routes.
"""
import gzip
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SRC = os.path.join(ROOT, 'questdb', '.sources')
OUT = os.path.join(ROOT, 'addon', 'NakisEmber', 'Data', 'Gather.lua')
REPORT = os.path.join(HERE, 'out', 'gathering.md')

sys.path.insert(0, os.path.join(ROOT, 'questdb', 'tools'))
from build import MAP_NAMES, NEW_MAPS  # noqa: E402  (uiMap id -> zone name)
from area_grid import AreaGrid  # noqa: E402  (which zone the ground itself says a spot lies in)
import trainer_ranks  # noqa: E402
sys.path.insert(0, HERE)
import forever_counts  # noqa: E402

NEW = {m: n for m, n in NEW_MAPS.items() if m != 2521}      # not Zephras Isle, see above
ZONES = {**MAP_NAMES, **NEW}

KALIMDOR = {1411, 1412, 1413, 1438, 1439, 1440, 1441, 1442, 1443, 1444, 1445, 1446, 1447,
            1448, 1449, 1450, 1451, 1452, 1454, 1456, 1457, 2482, 2652}
CITIES = {1453, 1454, 1455, 1456, 1457, 1458}
BATTLEGROUNDS = {1459, 1460, 1461}
# Veins that sit in the same spots as a common one, now and then: worth taking, never worth a trip.
RARE = {'Incendicite', 'Silver', 'Lesser Bloodstone', 'Indurium', 'Gold', 'Truesilver', 'Dark Iron'}
# Herbs that grow in few places: picked when you pass them, never a rung of the ladder.
RARE_HERBS = {'Stranglekelp', 'Grave Moss', 'Wintersbite', "Arthas' Tears", 'Ghost Mushroom', 'Black Lotus'}
TOP = 99           # zones kept per kind of node per continent (all with MIN_NODES or more)
MIN_NODES = 8      # fewer than this in a zone is not worth naming
MIN_NEW = 6        # and in Forever's own zones, where only the few spots players met are known
MIN_BEASTS = 40    # and for beasts, whose spots are kept 40 to a kind at most

# (node names on the map, skill to gather, the item it gives, the plain name we say)
VEINS = [
	(('Copper Vein',), 1, 2770, 'Copper'),
	(('Tin Vein',), 65, 2771, 'Tin'),
	(('Incendicite Mineral Vein',), 65, 3340, 'Incendicite'),
	(('Silver Vein', 'Ooze Covered Silver Vein'), 75, 2775, 'Silver'),
	(('Lesser Bloodstone Deposit',), 75, 4278, 'Lesser Bloodstone'),
	(('Iron Deposit', 'Ooze Covered Iron Deposit'), 125, 2772, 'Iron'),
	(('Indurium Mineral Vein',), 150, 5833, 'Indurium'),
	(('Gold Vein', 'Ooze Covered Gold Vein'), 155, 2776, 'Gold'),
	(('Mithril Deposit', 'Ooze Covered Mithril Deposit'), 175, 3858, 'Mithril'),
	(('Truesilver Deposit', 'Ooze Covered Truesilver Deposit'), 230, 7911, 'Truesilver'),
	(('Dark Iron Deposit',), 230, 11370, 'Dark Iron'),
	(('Small Thorium Vein', 'Ooze Covered Thorium Vein'), 245, 10620, 'Thorium'),
	(('Rich Thorium Vein', 'Ooze Covered Rich Thorium Vein'), 275, 10620, 'Rich Thorium'),
]
HERBS = [
	('Peacebloom', 1, 2447), ('Silverleaf', 1, 765), ('Earthroot', 15, 2449), ('Mageroyal', 50, 785),
	('Briarthorn', 70, 2450), ('Stranglekelp', 85, 3820), ('Bruiseweed', 100, 2453),
	('Wild Steelbloom', 115, 3355), ('Grave Moss', 120, 3369), ('Kingsblood', 125, 3356),
	('Liferoot', 150, 3357), ('Fadeleaf', 160, 3818), ('Goldthorn', 170, 3821),
	("Khadgar's Whisker", 185, 3358), ('Wintersbite', 195, 3819), ('Firebloom', 205, 4625),
	('Purple Lotus', 210, 8831), ("Arthas' Tears", 220, 8836), ('Sungrass', 230, 8838),
	('Blindweed', 235, 8839), ('Ghost Mushroom', 245, 8845), ('Gromsblood', 250, 8846),
	('Golden Sansam', 260, 13464), ('Dreamfoil', 270, 13463), ('Mountain Silversage', 280, 13465),
	('Plaguebloom', 285, 13466), ('Icecap', 290, 13467), ('Black Lotus', 300, 13468),
]
# How many there really are, where the spawn list has it wrong; 0: none grow there (low players were sent to the Barrens
# for Goldthorn and Mithril). The list files a spot near a border under the zone next door. Looked at with area_grid.py, by the
# ground under every spot we still have (questdb/data/objects.json, FarmDrops.lua), and with the places in ProfParts.lua, which
# were made from the world's own coordinates. A row changes only where more than one in ten lies elsewhere.
LIES = {
	'Copper': {1413: 259, 1448: 0},                       # 72 of 83 in the Barrens; Felwood's is Darkshore's, as its silver is
	'Tin': {1428: 0, 1448: 0},                            # Burning Steppes: the one we have is Redridge's
	'Silver': {1422: 0, 1448: 0},
	'Iron': {1413: 11, 1422: 0},                          # the Barrens' south end: two in seven of its iron, silver, gold and mithril
	'Gold': {1413: 11},
	'Mithril': {1413: 0, 1424: 0}, 'Truesilver': {1413: 0, 1424: 0},          # (they take turns in the same spots)
	'Thorium': {1435: 12},                                # 11 of 15, the others in the Blasted Lands
	'Peacebloom': {1422: 0, 1443: 0}, 'Silverleaf': {1422: 0, 1443: 0}, 'Earthroot': {1422: 0},
	'Stranglekelp': {1417: 0}, 'Bruiseweed': {1445: 0}, 'Grave Moss': {1443: 21}, 'Liferoot': {1413: 0},
	'Goldthorn': {1413: 0}, "Khadgar's Whisker": {1413: 0, 1424: 0}, 'Wintersbite': {1424: 0}, 'Ghost Mushroom': {1425: 25},
}
# The ores a smelt takes, by name, for the report only.
ORE_NAMES = {2770: 'Copper Ore', 2771: 'Tin Ore', 2775: 'Silver Ore', 2772: 'Iron Ore', 2776: 'Gold Ore',
             3858: 'Mithril Ore', 7911: 'Truesilver Ore', 11370: 'Dark Iron Ore', 10620: 'Thorium Ore',
             2840: 'Copper Bar', 3576: 'Tin Bar', 3575: 'Iron Bar', 3857: 'Coal', 249426: 'Azerothium Ore', 248815: 'Heavy Thorium'}
# A bar you can smelt from the ore in your bags counts as that bar.
FROM_ORE = {2840: 2770, 3576: 2771, 3575: 2772}


def lua_table(path):
	with open(path, encoding='utf-8', errors='replace') as fh:
		return fh.read()


def object_names():
	text = lua_table(os.path.join(SRC, 'pfquest', 'db', 'enUS', 'objects.lua'))
	out = {}
	for m in re.finditer(r'\[(\d+)\] = "((?:[^"\\]|\\.)*)"', text):
		out[int(m.group(1))] = m.group(2).replace("\\'", "'")
	return out


def zone_names():
	text = lua_table(os.path.join(SRC, 'pfquest', 'db', 'enUS', 'zones.lua'))
	return {int(m.group(1)): m.group(2).replace("\\'", "'") for m in re.finditer(r'\[(\d+)\] = "((?:[^"\\]|\\.)*)"', text)}


def object_spawns(want):
	"""{object id: [area id, ...]} for the ids in want, one entry per spawn."""
	text = lua_table(os.path.join(SRC, 'pfquest', 'db', 'objects.lua'))
	out = {}
	for m in re.finditer(r'\n  \[(\d+)\] = \{\n    \["coords"\] = \{\n(.*?)\n    \}', text, re.S):
		oid = int(m.group(1))
		if oid not in want:
			continue
		out[oid] = [int(c.group(1)) for c in re.finditer(r'\{ [\d.\-]+, [\d.\-]+, (\d+), \d+ \}', m.group(2))]
	return out


def area_to_map():
	by_name = {name: ui for ui, name in ZONES.items()}
	return {area: by_name[name] for area, name in zone_names().items() if name in by_name}


def count_nodes(groups, names, a2m):
	"""groups: [(node names, ...)] -> per group {uiMap: count}."""
	ids = {}
	for oid, name in names.items():
		ids.setdefault(name, []).append(oid)
	want = {oid for g in groups for n in g for oid in ids.get(n, [])}
	spawns = object_spawns(want)
	out = []
	for g in groups:
		counts = {}
		for n in g:
			for oid in ids.get(n, []):
				for area in spawns.get(oid, []):
					ui = a2m.get(area)
					if ui and ui not in CITIES and ui not in BATTLEGROUNDS:
						counts[ui] = counts.get(ui, 0) + 1
		out.append(counts)
	return out


def add_seen(groups, counts, eg):
	"""Forever's own zones, in place: the different places players met one of a group's nodes there"""
	word = {n: k for k, g in enumerate(groups) for n in g}
	for name, spots in eg.objects.values():
		if name in word:
			for m in NEW:
				if spots.get(m):
					c = counts[word[name]]
					c[m] = c.get(m, 0) + len(spots[m])


def true_counts(word, counts):
	"""the counts of one kind of node with LIES put right, and nothing where there is only a handful"""
	return {z: n for z, n in {**counts, **{z: n for z, n in LIES.get(word, {}).items() if z in counts}}.items() if n >= (MIN_NEW if z in NEW else MIN_NODES)}


def best(counts):
	"""'K=1413:120,1442:80;E=1424:96' : the zones with the most, per continent."""
	parts = []
	for tag, keep in (('K', lambda z: z in KALIMDOR), ('E', lambda z: z not in KALIMDOR)):
		zs = sorted(((c, z) for z, c in counts.items() if keep(z)), reverse=True)[:TOP]
		if zs:
			parts.append(tag + '=' + ','.join('%d:%d' % (z, c) for c, z in zs))
	return ';'.join(parts)


def smelts():
	"""Trainer smelts with the game's colours: (spell, name, learned, orange, yellow, green, grey, 'item:n,item/its ore:n')."""
	with open(os.path.join(ROOT, 'questdb', 'data', 'recipes.json'), encoding='utf-8') as fh:
		recipes = json.load(fh)
	trainer_ranks.apply(recipes)
	out = []
	for r in recipes.values():
		if r['skill'] != 186 or not r.get('trainer') or r.get('removed') or not r['name'].startswith('Smelt '):
			continue
		if not r.get('reagents') or not r.get('colours'):
			continue
		c = r['colours']
		o, y, g, gr = c['orange'], c['yellow'], c['green'], c['grey']
		learned = r['learned_at']
		if learned >= 300:
			continue             # no points left to win
		if r['id'] == 2657:
			learned = o = 1      # Smelt Copper comes with Mining itself, at 1 (the client row says 25: its yellow)
		o = min(o, learned) if o else learned
		takes = ','.join('%d%s:%d' % (item, '/%d' % FROM_ORE[item] if item in FROM_ORE else '', n) for item, n in r['reagents'])
		out.append((r['id'], r['name'], learned, o, y, min(max(g, y), gr), gr, takes))
	out.sort(key=lambda s: (s[2], s[0]))
	return out


def beasts():
	"""The bands of beasts, as rows like the veins': the skill that takes all of a band, its highest level, and the zones
	that have the most of them, by the ground under each. Not those inside a dungeon: their spot is its door."""
	grid = AreaGrid()
	with open(os.path.join(ROOT, 'addon', 'NakisEmber_Tips', 'Facts.lua'), encoding='utf-8') as fh:
		steps = re.search(r'hides = "([\d,]+)"', fh.read()).group(1)
	with open(os.path.join(ROOT, 'questdb', 'data', 'npcs.json'), encoding='utf-8') as fh:
		npcs = json.load(fh)
	bands, at = {top: {} for top in range(10, 61, 5)}, 0
	for step in steps.split(','):
		at += int(step)
		who = npcs.get(str(at)) or {}
		levels = [int(n) for n in re.findall(r'\d+', str(who.get('level') or ''))]
		if not levels or max(levels) > 60 or who.get('rank') or who.get('inside'):
			continue
		band = bands[max(10, -(-max(levels) // 5) * 5)]
		for spot in who.get('pos') or []:
			ui = grid.home(*spot)[0]
			if ui in ZONES and ui not in CITIES and ui not in BATTLEGROUNDS:
				band[ui] = band.get(ui, 0) + 1
	need = lambda top: 1 if top <= 10 else (top - 10) * 10 if top <= 20 else top * 5          # (G.skinNeed)
	return ['N|%d|0|%d|%s|' % (need(top), top, best({z: n for z, n in c.items() if n >= MIN_BEASTS})) for top, c in sorted(bands.items())]


SMELT = 'M|%d|%s|%d|%d|%d|%d|%d|%s'
SKINNING = '\t[393] = { name = "Skinning", data = [==[\n%s\n]==] },'
HEADER = [
	"-- Made by route/build_gathering.py from pfQuest (MIT) spawn counts, EG Link (CC BY 4.0, Efficient Games) for Forever's own",
	'-- zones, cMaNGOS (GPL) fishing levels and beasts, questdb recipes. Do not edit by hand. Counts per zone: no spots, no marks.',
	"--   N|skill|item|name|K=map:count,...;E=map:count,...|r   veins, herbs, beasts (named by their highest level); r: rare",
	"--   M|spell|name|learned at|orange|yellow|green|grey|item/its ore:count,...   Mining: trainer smelts",
	"--   F|map=base,...   Fishing: fish stop getting away at base + 95",
]


def in_place():
	"""The header, the smelts, the beasts and the corrected counts of the made file as main() would write them; everything
	else stays as it is."""
	with open(OUT, encoding='utf-8', newline='') as fh:
		old = fh.read()
	new = re.sub(r'(?:^M\|.*\n)+', lambda m: ''.join(SMELT % s + '\n' for s in smelts()), old, count=1, flags=re.M)
	new = re.sub(r'^\t\[393\] = \{ name = "Skinning"(?: \},|, data = \[==\[\n.*?\n\]==\] \},)$', lambda m: SKINNING % '\n'.join(beasts()), new, count=1, flags=re.M | re.S)
	new = re.sub(r'^(N\|\d+\|[1-9]\d*\|([^|]+)\|)([^|]*)', lambda m: m.group(1) + best(true_counts(m.group(2), {int(z): int(n) for z, n in re.findall(r'(\d+):(\d+)', m.group(3))})), new, flags=re.M)
	new = '\n'.join(HEADER) + new[new.index('\nlocal _, NR'):]
	with open(OUT, 'w', encoding='utf-8', newline='') as fh:
		fh.write(new)
	print('%d lines were %d' % (new.count('\n'), old.count('\n')))


def fishing():
	path = os.path.join(SRC, 'cmangos', 'ClassicDB_1_12_1_z2815.sql.gz')
	with gzip.open(path, 'rt', encoding='utf-8', errors='replace') as fh:
		for line in fh:
			if line.startswith('INSERT INTO `skill_fishing_base_level`'):
				pairs = re.findall(r'\((\d+),(-?\d+)\)', line)
				break
		else:
			raise SystemExit('skill_fishing_base_level not found')
	a2m = area_to_map()
	out = {}
	for area, base in pairs:
		ui = a2m.get(int(area))
		if ui and ui not in BATTLEGROUNDS:
			out[ui] = int(base)
	return out


def main():
	names = object_names()
	a2m = area_to_map()
	vein_counts = count_nodes([v[0] for v in VEINS], names, a2m)
	herb_counts = count_nodes([(h[0],) for h in HERBS], names, a2m)
	eg = forever_counts.EG(os.path.join(SRC, 'eglink'))
	add_seen([v[0] for v in VEINS], vein_counts, eg)
	add_seen([(h[0],) for h in HERBS], herb_counts, eg)
	vein_counts = [true_counts(v[3], c) for v, c in zip(VEINS, vein_counts)]
	herb_counts = [true_counts(h[0], c) for h, c in zip(HERBS, herb_counts)]
	used = set()
	mining = ['N|%d|%d|%s|%s|%s' % (req, item, word, best(c), 'r' if word in RARE else '') for (_, req, item, word), c in zip(VEINS, vein_counts)]
	herbs = ['N|%d|%d|%s|%s|%s' % (req, item, word, best(c), 'r' if word in RARE_HERBS else '') for (word, req, item), c in zip(HERBS, herb_counts)]
	for row in mining + herbs:
		for z in re.findall(r'(\d{4}):\d+', row.split('|')[4]):
			used.add(int(z))
	sm = smelts()
	mining += [SMELT % s for s in sm]
	fish = fishing()
	used |= set(fish)
	fish_row = 'F|' + ','.join('%d=%d' % (z, b) for z, b in sorted(fish.items()))
	zone_row = ','.join('%d=%s' % (z, ZONES[z]) for z in sorted(used) if z in ZONES)
	cont_row = ','.join(str(z) for z in sorted(KALIMDOR & used))

	lines = HEADER + [
		'local _, NR = ...',
		'NR.gather = {',
		'\t[186] = { name = "Mining", data = [==[\n' + '\n'.join(mining) + '\n]==] },',
		'\t[182] = { name = "Herbalism", data = [==[\n' + '\n'.join(herbs) + '\n]==] },',
		SKINNING % '\n'.join(beasts()),
		'\t[356] = { name = "Fishing", data = [==[\n' + fish_row + '\n]==] },',
		'}',
		'NR.gatherZones = [==[' + zone_row + ']==]',
		'NR.gatherKalimdor = [==[' + cont_row + ']==]',
		'',
	]
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('\n'.join(lines))

	os.makedirs(os.path.dirname(REPORT), exist_ok=True)
	rep = ['# Gathering data (build_gathering.py)', '',
	       'Counts per zone from pfQuest vanilla spawns; Forever\'s own zones from where players met them (EG Link).', '']
	for title, rows in (('Mining', zip(VEINS, vein_counts)), ('Herbalism', zip(HERBS, herb_counts))):
		rep += ['## ' + title, '', '| Node | Skill | Most (Kalimdor) | Most (Eastern Kingdoms) |', '|---|--:|---|---|']
		for v, c in rows:
			word, req = (v[3], v[1]) if title == 'Mining' else (v[0], v[1])
			k = ', '.join('%s %d' % (ZONES[z], n) for n, z in sorted(((n, z) for z, n in c.items() if z in KALIMDOR), reverse=True)[:4])
			e = ', '.join('%s %d' % (ZONES[z], n) for n, z in sorted(((n, z) for z, n in c.items() if z not in KALIMDOR), reverse=True)[:4])
			rep.append('| %s | %d | %s | %s |' % (word, req, k or '-', e or '-'))
		rep.append('')
	rep += ['## Smelts', '', '| Smelt | Learn | Orange | Yellow | Green | Grey | Takes |', '|---|--:|--:|--:|--:|--:|---|']
	for s in sm:
		takes = ', '.join('%s %s' % (n, ORE_NAMES.get(int(i.split('/')[0]), i)) for i, n in (t.split(':') for t in s[7].split(',')))
		rep.append('| %s | %d | %d | %d | %d | %d | %s |' % (s[1], s[2], s[3], s[4], s[5], s[6], takes))
	rep += ['', '## Fishing', '', '| Zone | Base | Every fish from |', '|---|--:|--:|']
	for z, b in sorted(fish.items(), key=lambda kv: (kv[1], ZONES.get(kv[0], ''))):
		rep.append('| %s | %d | %d |' % (ZONES.get(z, z), b, max(1, b + 95)))
	with open(REPORT, 'w', encoding='utf-8') as fh:
		fh.write('\n'.join(rep) + '\n')
	size = os.path.getsize(OUT)
	print('wrote %s (%.1f KB), %d veins, %d herbs, %d smelts, %d fishing zones' % (OUT, size / 1024, len(VEINS), len(HERBS), len(sm), len(fish)))


if __name__ == '__main__':
	in_place() if '--in-place' in sys.argv else main()
