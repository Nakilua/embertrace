"""fishing_waters.py: what the open water gives, zone by zone (schools and wreckage are not in here).

  python3 route/fishing_waters.py [--cmangos DIR] [--db2 DIR] [--check]

Writes questdb/data/fishing/waters.json for the fishing journal. For every zone (uiMap), every named part of it that
has a list of its own, every city and every dungeon with water: what bites, how often, the skill it takes, fresh
water or sea, and what players really caught there in Forever.

Where each thing comes from (no Wowhead, no guide sites):
  * cMaNGOS classic-db (GPL-3), Full_DB/ClassicDB_*.sql.gz plus its Updates/: fishing_loot_template and the shared
    lists in reference_loot_template (rolled as the server rolls them: one of a group, unpriced fish share what is
    left), skill_fishing_base_level, the winter and summer conditions, and the loot of the fishing schools, which only
    tells us which catches come from a school and not from open water. This is the original game, not Forever.
  * EG Link (CC BY 4.0, data from Efficient Games, https://efficient.games): `fishing:<uiMap>` in loot.json is every
    loot window players got out of a fishing cast in Forever; `Fishing Bobber` in npcs.json and those windows say where
    they stood. It counts a zone as a whole, open water and schools together, and does not say which catch was which.
    But it keeps each build, solo and in a group, apart. So a share is only worked out from the counts in which nothing
    came up that only a school or a wreck gives: one trunk or one Stranglekelp in a count means somebody was fishing
    schools, and the Oily Blackmouth in it may be from there too. The counts left out are kept beside it
    (forever.mixed). Where what is left disagrees with the lists, Forever wins and both numbers are kept.
  * AllTheThings (MIT), db/Camelot (its Forever database): the hours and the seasons of the fish that keep them, and
    the zones it names for each fish.
  * The client's own tables, build BUILD, from wago.tools: AreaTable and UiMapAssignment (which part belongs to which
    zone and map), Map (instance names), ItemSparse (the names Forever uses).
  * pfQuest (MIT), db/zones.lua: where a named part lies on its zone's map.

The skill rule is cMaNGOS's own (mangos-classic, GameObject.cpp, the fishing bobber): below the water's base nothing
bites; at the base 5 casts in 100 land a fish and every point of skill, gear and lure counted, adds one more, so from
base + 95 no fish gets away. A part's own base comes before its zone's.

Guesses are marked "guess" in the file, each with its reason. Nothing without a source is filled in: a zone nobody has
data for says so.
"""
import argparse
import collections
import csv
import glob
import gzip
import json
import math
import os
import re
import sys
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SRC = os.path.join(ROOT, 'questdb', '.sources')
OUT = os.path.join(ROOT, 'questdb', 'data', 'fishing', 'waters.json')
BUILD = '1.60.1.71619'
DB2 = ('AreaTable', 'UiMapAssignment', 'Map', 'ItemSparse')

sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(ROOT, 'questdb', 'tools'))
from farm_sources import _tuples  # noqa: E402
import read_cmangos as classic  # noqa: E402
from build import MAP_NAMES, NEW_MAPS  # noqa: E402

TABLES = ('fishing_loot_template', 'reference_loot_template', 'reference_loot_template_names', 'gameobject_loot_template',
	'gameobject_template', 'skill_fishing_base_level', 'item_template', 'quest_template')
# Updates/ files we know touch fishing, and what we take from them. Any other one stops the build: read it first.
UPDATES = {
	'4606_TDB-0341_classic_loot_cleanup.sql': 'a shared list is always rolled (groupid 0)',
	'4880_TDB-0034_skill_fishing_base_level.sql': 'base skills added or changed',
	'9999_Final_Misc_Cleanup_Queries.sql': 'comments only',
}
CITIES = {1453, 1454, 1455, 1456, 1457, 1458}
SKIP_MAPS = {947, 1414, 1415, 1459, 1460, 1461, 1463, 1464, 2665}     # the world, continents, battlegrounds, a second Zephras map
WORLD = {0, 1, 2991}          # Eastern Kingdoms, Kalimdor, Zephras Isle: every other map number is an instance
SEAS = {'The Great Sea', 'The Veiled Sea', 'The Forbidding Sea'}
WINTER, SUMMER = '322', '323' # cMaNGOS conditions: Winter Season Fishing (event 35), Summer Season Fishing (event 36)
SEASON_LIST = 13755
SEASON_FISH = {13755, 13756}  # AllTheThings: open sea only. cMaNGOS hangs them on the whole of Azshara, lakes and all
# Feralas's isles have only the season row and no list names them. The next coast's list (The Forgotten Coast) is a guess.
ISLES = {1116: 1108, 1117: 1108, 1120: 1108, 1121: 1108}
LAVA = {11106}                # Fire Plume Ridge: its list is coal and old skulls
# mangos-classic Spell.cpp also refuses the cast itself below a skill, in these places (zone, or instance map).
CAST_ZONE = {1: 0, 12: 0, 38: 0, 40: 0, 85: 0, 130: 0, 10: 55, 11: 55, 44: 55, 267: 55, 1519: 55, 33: 130, 45: 130, 28: 205, 47: 205,
	41: 330, 139: 330, 14: 0, 17: 0, 141: 0, 148: 0, 215: 0, 1657: 0, 331: 55, 406: 55, 15: 130, 405: 130, 357: 205, 440: 205, 16: 330, 618: 330}
CAST_AREA = {1112: 330}
# Dungeons the client's AreaTable files under a continent: their instance map. Sunken Temple has two areas for one place.
INSTANCE_AREA = {1477: 109, 1583: 229, 1584: 230}
SAME_PLACE = {1477: 1417}
CAST_INSTANCE = {43: 55, 48: 55, 189: 205, 349: 205, 289: 330, 309: 330, 329: 330, 429: 330}
ENOUGH = 20                   # catches of one kind of water before Forever's own share is shown
Z = 2.576                     # 99 in 100: how sure before we say Forever differs from the original
FEW = 3                       # and at least this many catches more or fewer than the lists say
NEAR = 0.8                    # map percent: spots this close are one spot


# ---------------------------------------------------------------- readers

def read_cmangos(root):
	paths = sorted(glob.glob(os.path.join(root, 'Full_DB', 'ClassicDB_*.sql.gz')) + glob.glob(os.path.join(root, 'ClassicDB_*.sql.gz')))
	if not paths:
		raise SystemExit(classic.NONE + ', or pass --cmangos DIR')
	cols, rows, cur = {}, {t: [] for t in TABLES}, None
	with gzip.open(paths[-1], 'rt', encoding='utf-8', errors='replace') as fh:
		for line in fh:
			m = re.match(r'CREATE TABLE `(\w+)`', line)
			if m:
				cur = m.group(1) if m.group(1) in rows else None
				if cur:
					cols[cur] = []
				continue
			if cur and line.startswith('  `'):
				cols[cur].append(line.split('`')[1])
				continue
			m = re.match(r'INSERT INTO `(\w+)`', line)
			if m and m.group(1) in rows:
				rows[m.group(1)].extend(_tuples(line[line.index('VALUES') + 6:]))
	D = {t: [dict(zip(cols[t], r)) for r in rows[t]] for t in TABLES}
	skill = {int(r['entry']): int(r['skill']) for r in D['skill_fishing_base_level']}
	for p in sorted(glob.glob(os.path.join(root, 'Updates', '*.sql')) + glob.glob(os.path.join(root, 'Updates', '*', '*.sql'))):
		with open(p, encoding='utf-8', errors='replace') as fh:
			text = fh.read()
		if 'fishing_loot_template' not in text and 'skill_fishing_base_level' not in text:
			continue
		name = os.path.basename(p)
		if name not in UPDATES:
			raise SystemExit(f'{name} touches fishing and is new: read it, then add it to UPDATES')
		if name.startswith('4880'):
			for a, s in re.findall(r'^\((\d+),\s*(-?\d+)\)', text, re.M):
				skill[int(a)] = int(s)
	return D, skill, os.path.basename(paths[-1])


def read_db2(folder):
	os.makedirs(folder, exist_ok=True)
	out = {}
	for t in DB2:
		p = os.path.join(folder, f'{t}.csv')
		if not os.path.exists(p):
			req = urllib.request.Request(f'https://wago.tools/db2/{t}/csv?build={BUILD}', headers={'User-Agent': 'curl/8'})
			with urllib.request.urlopen(req, timeout=300) as r, open(p, 'wb') as fh:
				fh.write(r.read())
		with open(p, encoding='utf-8', newline='') as fh:
			out[t] = list(csv.DictReader(fh))
	return out


def _json(p):
	try:
		with open(p, encoding='utf-8') as fh:
			return json.load(fh)
	except FileNotFoundError:
		return {}


def read_eglink():
	"""{uiMap: {tries, players, builds, items {id: seen}, quest {ids}, spots [[x, y]], counts}}, bobbers seen, item names.
	counts: every build's own count, solo and in a group apart: (key, windows, {id: seen})"""
	Z_ = collections.defaultdict(lambda: {'tries': 0, 'players': 0, 'builds': [], 'items': collections.Counter(), 'quest': set(), 'spots': [], 'counts': []})
	bobbers, names = 0, {}
	for d in sorted(glob.glob(os.path.join(SRC, 'eglink', 'data', 'w*', '*', '')), key=lambda p: int(p.rstrip('/').rsplit('.', 1)[-1])):
		build = os.path.basename(d.rstrip('/'))
		most = collections.Counter()
		for key, v in _json(d + 'loot.json').get('sources', {}).items():
			m = re.match(r'fishing:(\d+)', key)
			if not m:
				continue
			z = Z_[int(m.group(1))]
			z['tries'] += v['windows']
			z['counts'].append((key, v['windows'], {int(i): x['drops'] for i, x in v['items'].items()}))
			most[int(m.group(1))] = max(most[int(m.group(1))], v.get('sources') or 0)
			for i, x in v['items'].items():
				z['items'][int(i)] += x['drops']
				if x.get('quest'):
					z['quest'].add(int(i))
			z['spots'] += [_spot(p) for p in v.get('positions', []) if p.get('mapX') is not None]
		for mp, n in most.items():
			Z_[mp]['builds'].append(build)
			Z_[mp]['players'] = max(Z_[mp]['players'], n)
		bob = _json(d + 'npcs.json').get('approached', {}).get('35591') or {}
		bobbers += bob.get('times', 0)
		for p in bob.get('positions', []):
			if p.get('uiMap') and p.get('mapX') is not None:
				Z_[int(p['uiMap'])]['spots'].append(_spot(p))
		for f in glob.glob(d + 'item_hotfixes.enUS.json'):
			for i, r in (_json(f).get('items') or {}).items():
				if isinstance(r, dict) and r.get('name'):
					names[int(i)] = r['name']
	return Z_, bobbers, names


def _spot(p):
	return (round(p['mapX'] * 100, 1), round(p['mapY'] * 100, 1))


def merge_spots(pts):
	out = []
	for x, y in pts:
		for g in out:
			if math.hypot(g[0] / g[2] - x, g[1] / g[2] - y) <= NEAR:
				g[0] += x
				g[1] += y
				g[2] += 1
				break
		else:
			out.append([x, y, 1])
	return sorted([[round(x / n, 1), round(y / n, 1)] for x, y, n in out])


MONTHS = {m: i + 1 for i, m in enumerate(('january', 'february', 'march', 'april', 'may', 'june', 'july', 'august',
	'september', 'october', 'november', 'december'))}


def read_att(ids):
	"""{item: zones it names}, {item: when}: the hours or the season in AllTheThings' own words, and read as numbers"""
	zones, when, header = collections.defaultdict(set), {}, ''
	for name in ('Craftables.lua', 'Holidays.lua'):
		with open(os.path.join(SRC, 'allthethings', 'db', 'Camelot', 'Categories', name), encoding='utf-8') as fh:
			for line in fh:
				if line.startswith('h('):
					header = line
				m = re.match(r'(?:i\(|s\(\d+,)(\d+),\{(.*)', line)
				if not m or int(m.group(1)) not in ids:
					continue
				it, rest = int(m.group(1)), m.group(2)
				mm = re.search(r'maps_disp=\{([\d,]+)\}', rest)
				if mm:
					zones[it] |= {int(x) for x in mm.group(1).split(',')}
				mm = re.search(r'description="([^"]*)"', rest)
				if not mm:
					continue
				text = mm.group(1)
				h = re.search(r'(day|night) time: (\d+):00\S* to (\d+):00', text)
				s = re.search(r'from (\d+)\w* (\w+) to (\d+)\w* (\w+)', text)
				if h:
					when[it] = {'time': h.group(1), 'hours': [int(h.group(2)), int(h.group(3))], 'src': 'allthethings', 'says': text}
				elif s and s.group(2).lower() in MONTHS and s.group(4).lower() in MONTHS:
					a = (MONTHS[s.group(2).lower()], int(s.group(1)))
					b = (MONTHS[s.group(4).lower()], int(s.group(3)))
					mm = re.search(r'\bmaps=\{([\d,]+)\}', header)
					if mm:
						zones[it] |= {int(x) for x in mm.group(1).split(',')}
					when[it] = {'season': 'winter' if a > b else 'summer', 'from': '%02d-%02d' % a, 'to': '%02d-%02d' % b, 'src': 'allthethings', 'says': text}
	return zones, when


def read_att_catches():
	"""every item on AllTheThings' own page for fishing, in its order, but not what the skill only crafts"""
	out, on, inside = [], False, 0             # inside: how deep in what a catch itself holds (a Bloated Redgill's necklace)
	with open(os.path.join(SRC, 'allthethings', 'db', 'Camelot', 'Categories', 'Craftables.lua'), encoding='utf-8') as fh:
		for line in fh:
			if line.startswith('prof('):
				on = line.startswith('prof(356,')
			m = re.match(r'(?:i\(|s\(\d+,)(\d+)', line)
			if inside:
				inside = max(0, inside + line.count('{') - line.count('}'))
			elif on and m and 'requireSkill' not in line:
				out.append(int(m.group(1)))
				inside = max(0, line.count('{') - line.count('}'))
	return out


def read_boxes():
	"""{area: [x, y, width, height]} in map percent, the middle first (pfQuest)"""
	with open(os.path.join(SRC, 'pfquest', 'db', 'zones.lua'), encoding='utf-8') as fh:
		return {int(a): [float(x), float(y), float(w), float(h)] for a, w, h, x, y in
			re.findall(r'\[(\d+)\] = \{ \d+, ([\d.]+), ([\d.]+), ([\d.]+), ([\d.]+) \}', fh.read())}


# ---------------------------------------------------------------- rolling the lists

class Lists:
	def __init__(self, D):
		self.ref = self._rows(D['reference_loot_template'])
		self.area = self._rows(D['fishing_loot_template'])
		self.name = {int(r['entry']): r['name'] for r in D['reference_loot_template_names']}

	@staticmethod
	def _rows(rows):
		out = collections.defaultdict(list)
		for r in rows:
			g = int(r['groupid'])
			mc = int(r['mincountOrRef'])
			out[int(r['entry'])].append((int(r['item']), float(r['ChanceOrQuestChance']), g, mc, int(r['maxcount']), r['condition_id']))
		return out

	def roll(self, rows, season=None, quest=False, depth=0):
		"""{item: chance (0-1) one catch has it}, the way farm_sources.resolve does it, with the seasons on top"""
		miss = collections.defaultdict(lambda: 1.0)

		def add(it, mc, rolls, p):
			if mc < 0:
				if depth <= 6:
					for i2, p2 in self.roll(self.ref.get(-mc, []), season, quest, depth + 1).items():
						miss[i2] *= (1 - p * p2) ** max(1, rolls)
			else:
				miss[it] *= 1 - p
		groups, held = collections.defaultdict(list), collections.Counter()
		for it, ch, g, mc, mx, cond in rows:
			if cond in (WINTER, SUMMER) and cond != season:
				continue
			if ch < 0:
				if not quest:             # a quest's fish: only while you are on it. In a group its turn is taken all the same
					if g and mc > 0:
						held[g] -= ch
					continue
				ch = -ch
			if g and mc > 0:          # Updates/4606: a shared list is never part of a group
				groups[g].append((it, ch, mc, mx))
			else:
				add(it, mc, mx, (ch or 100) / 100)
		for g, lst in groups.items():
			left = max(0.0, 100 - held[g] - sum(ch for _, ch, _, _ in lst))
			zero = sum(1 for x in lst if x[1] == 0)
			for it, ch, mc, mx in lst:
				add(it, mc, mx, min(1.0, (ch if ch > 0 else left / zero) / 100))
		return {it: 1 - m for it, m in miss.items() if m < 1}

	def full(self, rows):
		"""[(item, percent, kind)]: kind None, 'winter', 'summer' or 'quest'"""
		plain = self.roll(rows)
		out = {it: [p, None] for it, p in plain.items()}
		for cond, word in ((WINTER, 'winter'), (SUMMER, 'summer')):
			for it, p in self.roll(rows, cond).items():
				if p > plain.get(it, 0) + 1e-9:
					out[it] = [p, word]
		for it, p in self.roll(rows, None, True).items():
			if it not in plain:
				out[it] = [p, 'quest']
		return plain, out

	def held(self, rows):
		"""percent of the casts a quest's fish in a group takes from everybody, on its quest or not"""
		return sum(-ch if mc > 0 else self.held(self.ref.get(-mc, [])) if mc < 0 else 0 for _, ch, g, mc, _, _ in rows if mc < 0 or ch < 0 and g)

	def items_under(self, rows, seen=None):
		seen = set() if seen is None else seen
		for it, _, _, mc, _, _ in rows:
			if mc < 0:
				self.items_under(self.ref.get(-mc, []), seen)
			else:
				seen.add(it)
		return seen


def wilson(k, n):
	p, zz = k / n, Z * Z
	mid = (p + zz / (2 * n)) / (1 + zz / n)
	half = Z * math.sqrt(p * (1 - p) / n + zz / (4 * n * n)) / (1 + zz / n)
	return max(0.0, mid - half), min(1.0, mid + half)


def skill_of(base, cast=None, where=None):
	"""what the base means to a player; the rule is in the file's `skill_rule`"""
	if base is None:
		return None
	s = {'base': base, 'bite': max(1, base), 'safe': base + 95, 'src': 'cmangos'}
	if where:
		s['of'] = where
	if cast is not None and cast > s['bite']:
		s['cast_other'] = cast              # the server's other table, the one that refuses the cast itself, wants more
	return s


# ---------------------------------------------------------------- the build

def main():
	ap = argparse.ArgumentParser()
	dump = classic.newest(SRC)
	here = os.path.dirname(dump) if dump else os.path.join(SRC, 'cmangos')
	ap.add_argument('--cmangos', default=os.path.dirname(here) if os.path.basename(here) == 'Full_DB' else here)      # (Updates/ lies beside Full_DB)
	ap.add_argument('--db2', default='/tmp/fish-openwater/db2')
	ap.add_argument('--check', action='store_true', help='say what would be written, write nothing')
	a = ap.parse_args()
	D, skill, dump = read_cmangos(a.cmangos)
	T = read_db2(a.db2)
	EG, bobbers, eg_names = read_eglink()
	L = Lists(D)
	boxes = read_boxes()

	areas = {int(r['ID']): (r['AreaName_lang'], int(r['ParentAreaID']), int(r['ContinentID'])) for r in T['AreaTable']}

	def root(i):
		seen = set()
		while areas[i][1] in areas and i not in seen:
			seen.add(i)
			i = areas[i][1]
		return i
	map_of = {}                       # zone area -> uiMap
	for r in T['UiMapAssignment']:
		if int(r['AreaID']) and int(r['UiMapID']) not in SKIP_MAPS:
			map_of[int(r['AreaID'])] = int(r['UiMapID'])
	inst_name = {int(r['ID']): r['MapName_lang'] for r in T['Map']}
	names = {int(r['ID']): (r['Display_lang'], int(r['OverallQualityID'])) for r in T['ItemSparse']}
	old = {int(r['entry']): (r['name'], int(r['Quality'])) for r in D['item_template']}

	def item(i):
		n, q = names.get(i) or (None, None)
		return n or eg_names.get(i) or old.get(i, (None, 1))[0] or f'item {i}', q if q is not None else old.get(i, (None, 1))[1]

	# which catches come out of a school or a wreck
	go = Lists._rows(D['gameobject_loot_template'])
	school = collections.defaultdict(set)
	for r in D['gameobject_template']:
		if int(r['type']) == 25:
			for it in L.items_under(go.get(int(r['data1']), [])):
				school[it].add(r['name'])
	quest_of = {}
	for r in D['quest_template']:
		for c in ('ReqItemId1', 'ReqItemId2', 'ReqItemId3', 'ReqItemId4'):
			if int(r[c]):
				quest_of.setdefault(int(r[c]), {'id': int(r['entry']), 'name': r['Title']})

	# ---- which area uses which list. The dump lost some rows: a list's own name says which areas it is for.
	named = {}
	for e, n in L.name.items():
		if n.startswith('Fishing Loot') and e != SEASON_LIST:
			for x in re.findall(r'\((\d+)\)', n):
				if int(x) in areas:
					named[int(x)] = e
	rows_of, came = {}, {}
	for ar in set(L.area) | set(named):
		if ar not in areas:
			continue
		rows = list(L.area.get(ar, ()))
		whole = any(r[2] and r[3] > 0 for r in rows) or any(r[3] < 0 and -r[3] != SEASON_LIST for r in rows)
		src = 'row'
		if not whole:
			ref = named.get(ar)
			src = 'list name'
			if ref is None and ar in ISLES:
				ref, src = named[ISLES[ar]], 'guess'
			if ref is None:
				raise SystemExit(f'area {ar} {areas[ar][0]} has only extras and no list names it')
			rows.append((ref, 100.0, 0, -ref, 1, '0'))
		rows_of[ar], came[ar] = rows, src

	def refs(rows):
		return tuple(sorted(-r[3] for r in rows if r[3] < 0 and -r[3] != SEASON_LIST))

	# ---- sea or fresh. A list named for a sea area is sea; so is one with the open-sea season fish in it. The rest
	# goes by the fish: mostly fish of those lists is sea, else fresh water.
	base_lists = {e: L.full(L.ref[e])[1] for e in set(named.values())}
	base_lists[('own', 357)] = L.full(rows_of[357])[1]
	seed = {named[ar] for ar in named if areas[ar][0] in SEAS} | {e for e, got in base_lists.items() if 13756 in got}
	weight = collections.defaultdict(lambda: [0.0, 0.0])
	for e, got in base_lists.items():
		for it, (p, _) in got.items():
			weight[it][0 if e in seed else 1] += p
	water_of = {}
	for e, got in base_lists.items():
		sea = sum(p for it, (p, _) in got.items() if any(it in base_lists[s] for s in seed))
		water_of[e] = 'lava' if e in LAVA else 'sea' if e in seed or sea > 0.5 * sum(p for p, _ in got.values()) else 'fresh'

	def list_water(ar):
		rr = refs(rows_of[ar])
		return water_of[rr[0]] if rr else water_of[('own', ar)]
	fish_water = {}
	for it in weight:
		w = {water_of[e] for e, got in base_lists.items() if it in got} - {'lava'}
		fish_water[it] = 'both' if len(w) == 2 else (w.pop() if w else 'lava')
	for it in (13755, 13756):
		fish_water[it] = 'sea'

	# ---- the lists, each once
	every = set(school) | set(weight) | {it for z in EG.values() for it in z['items']} | {it for r in rows_of.values() for it in L.items_under(r)}
	att_zones, when = read_att(every)
	lists, key_of, plain_of = {}, {}, {}
	by_content = {}
	for ar in sorted(rows_of):
		sig = tuple(sorted(rows_of[ar]))
		if sig not in by_content:
			plain, got = L.full(rows_of[ar])
			rr = refs(rows_of[ar])
			key = '%d' % rr[0] if rr else 'a%d' % ar
			extra = [x for x in rows_of[ar] if not (x[3] < 0 and -x[3] == (rr[0] if rr else 0)) and rr]
			if extra:
				key += '+' + '+'.join('season' if -x[3] == SEASON_LIST else str(x[0]) for x in sorted(extra))
			its = []
			for it, (p, kind) in sorted(got.items(), key=lambda kv: (-kv[1][0], kv[0])):
				o = {'id': it, 'name': item(it)[0], 'pct': round(p * 100, 2), 'src': 'cmangos'}
				if kind == 'quest':
					o['quest'] = True
				elif kind or it in when:
					o['when'] = kind or when[it].get('season') or when[it]['time']
				if kind == 'summer' and it in plain:
					o['pct_rest_of_year'] = round(plain[it] * 100, 2)
				if it in SEASON_FISH and list_water(ar) != 'sea':
					o['sea_only'] = True
				its.append(o)
			lists[key] = {'water': list_water(ar), 'items': its}
			known, held = 100 * sum(p for p in plain.values()), L.held(rows_of[ar])
			if held:
				lists[key]['quest_share'] = held
			if known + held < 95:
				lists[key]['gap'] = round(100 - known - held, 1)
			by_content[sig], plain_of[key] = key, got
		key_of[ar] = by_content[sig]

	def skills(ar):
		zone = root(ar)
		cont = areas[zone][2]
		cast = CAST_AREA.get(ar, CAST_ZONE.get(zone)) if cont in WORLD else CAST_INSTANCE.get(cont)
		if ar in skill:
			return skill_of(skill[ar], cast)
		if zone in skill:
			return skill_of(skill[zone], cast, 'zone' if zone != ar else None)
		return None

	# ---- Forever's own counts
	def forever(mp, lists_here, own):
		"""a zone's catches sorted into sea, fresh, schools, quest fish and the rest (`put`, all of them), and what open
		water alone gave (`open`: {water: {id: seen}}, `tries`: {water: casts}) from the counts no school shows up in"""
		z = EG.get(mp)
		if not z or not z['tries']:
			return None

		def sort(it):
			w = fish_water.get(it)
			if it in z['quest'] or (it in quest_of and w is None and it not in school):
				return 'quest'
			if it in school and (w is None or lists_here and not any(it in plain_of[k] for k in lists_here)):
				return 'school'
			if w == 'both':
				# a fish of both waters: with the list of this zone that has more of it, else the sea
				best = max(((plain_of[k].get(it, (0,))[0], lists[k]['water']) for k in lists_here), default=(0, 'sea'))
				return best[1] if best[0] else 'sea'
			return w if w in ('sea', 'fresh') else 'odd'
		F = {'z': z, 'put': {w: {} for w in ('sea', 'fresh', 'school', 'quest', 'odd')}, 'open': {w: collections.Counter() for w in ('sea', 'fresh')},
			'tries': collections.Counter(), 'mixed': collections.Counter(), 'mixed_tries': 0, 'pins': {}}
		for it, n in z['items'].items():
			F['put'][sort(it)][it] = n
		loose = set()                     # waters with a count that no quest fish pins to one part
		for key, windows, items in z['counts']:
			kind = {it: sort(it) for it in items}
			water = {it: n for it, n in items.items() if kind[it] in ('sea', 'fresh')}
			# schools were fished: something only they give, or nothing at all but fish that swim in them. With the
			# Luremaster talent a cast can bring an extra fish (client, Spell 1225455), so those do not compare either.
			if 'school' in kind.values() or water and all(it in school for it in water) or 'luremaster' in key:
				F['mixed_tries'] += windows
				F['mixed'].update(water)
				continue
			waters = {kind[it] for it in water}
			for w in waters:
				got = {it: n for it, n in water.items() if kind[it] == w}
				F['open'][w].update(got)
				F['tries'][w] += windows if len(waters) == 1 else sum(got.values())
				pins = [{ar for ar in own if plain_of[key_of[ar]].get(it, (0, None))[1] == 'quest'} for it in items if kind[it] == 'quest']
				if any(pins):
					F['pins'].setdefault(w, set()).update(*pins)
				else:
					loose.add(w)
		F['pins'] = {w: sorted(x) for w, x in F['pins'].items() if w not in loose}
		return F

	def catch(mp, lists_here, zone_list, own):
		"""{kind of water: every item with Forever's share where there are enough catches, else the main list's}. The main
		list is the zone's own when it is that kind, else the one most of its parts use."""
		F = forever(mp, lists_here, own)
		kinds = {lists[k]['water'] for k in lists_here}
		if F:
			kinds |= {w for w in ('sea', 'fresh') if F['put'][w]}
		out = {}
		for w in sorted(kinds):
			mine = [k for k in lists_here if lists[k]['water'] == w]
			used_by = collections.Counter(key_of[ar] for ar in own)
			mine.sort(key=lambda k: (k != zone_list, -used_by[k], k))
			seen = F['open'][w] if F and w in F['open'] else {}
			tries = F['tries'][w] if F else 0
			mixed = {it: n for it, n in F['mixed'].items() if it in F['put'].get(w, ())} if F else {}
			# every catch was made in these parts: they say nothing about the rest of the zone's water
			where = F['pins'].get(w, []) if F else []
			there = {key_of[ar] for ar in where}
			ids = set(seen) | set(mixed) | {o['id'] for k in mine for o in lists[k]['items'] if not o.get('sea_only')}
			its = []
			for it in ids:
				here = [(next((o for o in lists[k]['items'] if o['id'] == it), None)) for k in mine]
				olds = [o['pct'] if o else 0.0 for o in here]
				o = {'id': it, 'name': item(it)[0]}
				first = next((x for x in here if x), {})
				for f in ('quest', 'when'):
					if f in first:
						o[f] = first[f]
				if 'when' not in o and it in when:
					o['when'] = when[it].get('season') or when[it]['time']
				was = next((x for x in olds if x), None)     # the main list's, or the first part's that has it
				if was:
					o['old_pct'] = was
					if not olds[0]:
						o['only'] = [ar for ar in own if any(q['id'] == it for q in lists[key_of[ar]]['items'])]
				n = seen.get(it, 0)
				if o.get('quest'):
					if F and F['put']['quest'].get(it):
						o['seen'] = F['put']['quest'][it]    # nobody knows how many of the casts were made on the quest
				elif tries and w != 'lava':
					o['seen'], o['tries'] = n, tries
				if mixed.get(it):
					o['seen_mixed'] = mixed[it]
				if it in school:
					o['school'] = True
				if mp in att_zones.get(it, ()):
					o['att'] = True
				if tries >= ENOUGH and not o.get('quest'):
					near = [x for k, x in zip(mine, olds) if not there or k in there]
					lo, hi = wilson(n, tries)
					low, high = min(near, default=0) / 100, max(near, default=0) / 100
					timed = 'when' in o and n == 0     # not its hour or its season: says nothing
					# a fish with hours or a season comes up more than its all-day share while it bites: no news either
					more = lo > high and n - high * tries >= FEW and 'when' not in o
					differs = bool(mine) and not timed and (more or hi < low and low * tries - n >= FEW)
					# a main-list catch that should have come up a few times by now and never did is 0 so far
					missed = not n and not timed and 'only' not in o and was and was / 100 * tries >= FEW
					# made in other water than the main list's: what that list has keeps its old number
					elsewhere = there and mine[0] not in there and olds[0]
					if (n or differs or missed) and not elsewhere:
						o['pct'], o['src'] = round(100 * n / tries, 2), 'eglink'
						if differs:
							o['differs'] = True
					else:
						o['pct'], o['src'] = was, 'cmangos' if was else 'eglink'
				elif was:
					o['pct'], o['src'] = was, 'cmangos'
				else:
					o['pct'], o['src'] = None, 'eglink'     # seen, too few catches to say how often
				its.append(o)
			its.sort(key=lambda o: (bool(o.get('quest')), bool(o.get('only')) and not o.get('seen'), -(o['pct'] or 0), -(o.get('seen') or 0), o['id']))
			out[w] = {'lists': mine, 'items': its}
			if tries:
				out[w]['tries'] = tries
			if where:
				out[w]['where'] = where
		return out, F

	def closest(seen, w):
		"""the shared list a zone's catches look like most (half the summed gap between the shares), best first"""
		n = sum(seen.values())
		if n < ENOUGH:
			return None
		best = []
		for e, got in base_lists.items():
			if water_of[e] != w:
				continue
			g = {it: p for it, (p, k) in got.items() if k != 'quest'}
			tot = sum(g.values())
			key = str(e) if isinstance(e, int) else 'a%d' % e[1]
			best.append((round(sum(abs(seen.get(it, 0) / n - g.get(it, 0) / tot) for it in set(seen) | set(g)) / 2, 3), key, e))
		best.sort()
		return best

	zones, instances = {}, []
	zone_name = {**MAP_NAMES, **NEW_MAPS}
	for zar, mp in sorted(map_of.items(), key=lambda kv: kv[1]):
		own = sorted(ar for ar in rows_of if ar != zar and root(ar) == zar)
		o = {'name': zone_name.get(mp, areas[zar][0]), 'area': zar, 'kind': 'city' if mp in CITIES else 'zone'}
		if zar in key_of:
			o['list'] = key_of[zar]
			o['water'] = lists[key_of[zar]]['water']
		s = skills(zar)
		if s:
			o['skill'] = s
		here = []
		for k in ([o['list']] if 'list' in o else []) + [key_of[ar] for ar in own]:
			if k not in here:
				here.append(k)
		o['catch'], F = catch(mp, here, o.get('list'), own)
		parts = []
		for ar in own + sorted(x for x in skill if x in areas and x != zar and root(x) == zar and x not in own):
			p = {'area': ar, 'name': areas[ar][0]}
			if ar in key_of:
				p['list'], p['water'], p['from'] = key_of[ar], lists[key_of[ar]]['water'], came[ar]
				if came[ar] == 'guess':
					p['guess'] = 'only its season fish are listed; the rest is the list of The Forgotten Coast next to it'
			p['skill'] = skills(ar)
			if ar in boxes:
				p['at'] = boxes[ar]
			parts.append(p)
		if parts:
			o['parts'] = parts
		rest = sorted((areas[ar][0], ar) for ar in areas if ar != zar and root(ar) == zar and ar not in {p['area'] for p in parts})
		rest = [[ar, n] for n, ar in rest if n and '***' not in n and 'UNUSED' not in n.upper()]
		if rest:
			o['other_parts'] = rest
		if F:
			z = F['z']
			o['forever'] = {'tries': z['tries'], 'players': z['players'], 'builds': [z['builds'][0], z['builds'][-1]]}
			if F['mixed_tries']:
				o['forever']['mixed_tries'] = F['mixed_tries']
			for w, got in (('mixed', F['mixed']), *((w, F['put'][w]) for w in ('school', 'quest', 'odd'))):
				if got:
					o['forever'][w] = [{'id': it, 'name': item(it)[0], 'seen': n} for it, n in sorted(got.items(), key=lambda kv: (-kv[1], kv[0]))]
			for w in ('sea', 'fresh'):
				if w in o['catch'] and o['catch'][w]['lists']:
					b = closest(F['open'][w], w)
					if b:
						o['catch'][w]['off'] = min((x for x in b if x[1] in {k.split('+')[0] for k in o['catch'][w]['lists']}), default=(None,))[0]
			if not here:                      # Forever's own zone: no list to go by, so say which it looks like
				like = {}
				for w in ('sea', 'fresh'):
					b = closest(F['open'][w], w)
					if b:
						e = b[0][2]
						bases = sorted({skill[ar] if ar in skill else skill[root(ar)] for ar, x in named.items() if x == e and (ar in skill or root(ar) in skill)
							and areas[root(ar)][2] in WORLD})
						like[w] = {'list': b[0][1], 'off': b[0][0], 'next': [b[1][1], b[1][0]], 'bases': bases}
				if like:
					o['guess'] = {'like': like, 'why': 'no list for this zone; its catches look most like these lists of the original game (off: 0 the same, 1 nothing alike)'}
					for w, g in like.items():
						if len(g['bases']) == 1:
							g['skill'] = skill_of(g['bases'][0])
							g['skill']['src'] = 'guess'
		sp = merge_spots(EG[mp]['spots']) if mp in EG else []
		if sp:
			o['spots'] = []
			for x, y in sp:
				inside = [(boxes[ar][2] * boxes[ar][3], ar) for ar in boxes if ar in areas and ar != zar and root(ar) == zar
					and abs(boxes[ar][0] - x) <= boxes[ar][2] / 2 and abs(boxes[ar][1] - y) <= boxes[ar][3] / 2]
				o['spots'].append([x, y] + ([min(inside)[1]] if inside else []))
		only = sorted(it for it, ms in att_zones.items() if mp in ms and it in fish_water and not any(it in plain_of[k] for k in here)
			and not any(q['id'] == it for w in o['catch'].values() for q in w['items']))
		if only:
			o['att_only'] = [{'id': it, 'name': item(it)[0], **({'school': True} if it in school else {})} for it in only]
		if not here and not F:
			o['unknown'] = True
			del o['catch']
		zones[str(mp)] = o
	for ar in sorted((set(rows_of) | set(skill)) & set(areas), key=lambda x: areas[x][0]):
		cont = INSTANCE_AREA.get(ar, areas[ar][2])
		if cont in WORLD or ar in SAME_PLACE or root(ar) != ar and root(ar) in rows_of:
			continue
		o = {'instance': cont, 'name': inst_name.get(cont) or areas[ar][0], 'area': ar, 'area_name': areas[ar][0], 'kind': 'dungeon'}
		if ar in key_of:
			o['list'], o['water'], o['from'] = key_of[ar], lists[key_of[ar]]['water'], came[ar]
		else:
			o['unknown'] = True
		o['skill'] = skills(ar)
		also = [x for x, y in SAME_PLACE.items() if y == ar]
		if also:
			o['also_area'] = also
		instances.append(o)

	placed = {z['area'] for z in zones.values()} | {p['area'] for z in zones.values() for p in z.get('parts', ())} | {o['area'] for o in instances} | set(SAME_PLACE)
	no_map = []
	for ar in sorted((set(rows_of) | set(skill)) & set(areas) - placed):
		o = {'area': ar, 'name': areas[ar][0]}
		if ar in key_of:
			o['list'], o['water'], o['from'] = key_of[ar], lists[key_of[ar]]['water'], came[ar]
		if skills(ar):
			o['skill'] = skills(ar)
		no_map.append(o)

	used = {o['id'] for v in lists.values() for o in v['items']} | {q['id'] for z in zones.values() for w in z.get('catch', {}).values() for q in w['items']}
	used |= {q['id'] for z in zones.values() for w in ('mixed', 'school', 'quest', 'odd') for q in z.get('forever', {}).get(w, ())}
	fish = {}
	for it in sorted(used):
		n, q = item(it)
		o = {'name': n, 'quality': q}
		if old.get(it) and old[it][0] != n:
			o['old_name'] = old[it][0]
		if it in fish_water:
			o['water'] = fish_water[it]
		if it in when:
			o['when'] = when[it]
		if it in quest_of and any(x['id'] == it and x.get('quest') for v in lists.values() for x in v['items']):
			o['quest'] = quest_of[it]
		if it in school:
			o['schools'] = sorted(school[it])
		if it in att_zones:
			o['att_zones'] = sorted(att_zones[it])
		fish[str(it)] = o

	no_place = [{'id': it, 'name': item(it)[0]} for it in read_att_catches() if it not in used and it not in school]

	windows = sum(z['tries'] for z in EG.values())
	doc = {
		'what': 'What open water gives, by zone and named part. Made by route/fishing_waters.py; do not edit by hand.',
		'from': {
			'cmangos': f'cMaNGOS classic-db, {dump} and its Updates (GPL-3): the original game, not Forever',
			'eglink': f'Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0: {windows} catches players made in Forever',
			'allthethings': 'AllTheThings, db/Camelot (MIT): hours, seasons, zones named for a fish',
			'client': f'the game client\'s tables, build {BUILD} (wago.tools): names, areas, maps',
			'pfquest': 'pfQuest, db/zones.lua (MIT): where a named part lies on the map',
		},
		'read_me': {
			'lists': 'pct: chance one catch has the item. when: winter, summer, day or night (hours and dates under fish). quest: only while on its quest. quest_share: percent of casts that quest fish takes, and gives nothing to anybody not on the quest. pct_rest_of_year: what cMaNGOS gives outside the season, though AllTheThings says it does not bite then. sea_only: cMaNGOS has it on this whole list, AllTheThings says open sea only, so catch leaves it out of fresh water. gap: the list stops short of 100, and nobody knows the rest.',
			'catch': 'one block per kind of water. pct is the number to show and src says whose it is: eglink once open water has %d casts or more there, else cmangos. seen of tries are Forever casts of that kind of water in the whole zone, only from counts with no school or wreck in them (each build is counted apart, solo and in a group); seen_mixed is how many more came up in counts that had one, from open water or from the school, nobody can say. old_pct is the original game. only: the parts (areas) that have it, when the main list (lists[0]) does not. where: every one of these casts was made in these parts, so they say nothing about the rest of the zone. pct 0 from eglink: the lists have it, but it has not come up in that many casts. pct null: seen, but not often enough or only beside schools. off: how far these catches are from the zone\'s nearest list, 0 the same, 1 nothing alike. differs: Forever is off the original by more than chance (99 in 100). school: swims in schools too.' % ENOUGH,
			'parts': 'named parts with a list or a skill of their own; every one in other_parts uses the zone\'s list, water or not. from: row (cMaNGOS has it), list name (the row is missing, the list\'s own name says so), guess. at: middle x, y, width, height in map percent.',
			'spots': 'where players stood when they fished in Forever: x, y in map percent, and the part whose box holds it (a guess, boxes overlap)',
			'forever': 'every catch in the zone; players is the most seen in one build. mixed_tries: casts in counts with a school or wreck in them, left out of catch; mixed: the fish of open water in those. school: only a school or wreck gives it here. quest: a quest\'s fish, which comes on top of the usual catch. odd: no list knows it from water.',
			'no_map': 'places with a list or a skill, but no zone map of their own',
			'no_place': 'catches AllTheThings has on its fishing page with no place named, and no list here has them',
			'unknown': 'nobody has data for it yet',
		},
		'skill_rule': {
			'src': 'cmangos',
			'says': 'Below bite nothing takes the hook. At the base 5 casts in 100 land a fish, and one more for every point of skill, rod, gear and lure counted. From safe on no fish gets away.',
			'chance': 'min(100, skill - base + 5), 0 below base',
			'cast_other': 'mangos-classic refuses the cast itself below this skill, which is more than its base table asks here; we do not know which Forever uses',
			'forever': 'not measured. The client still has the lines "Your fish got away!" and "Requires Fishing %d", and none of the catches was junk from a failed cast, so the old rule looks unchanged (a guess).',
		},
		'fish': fish, 'lists': lists, 'zones': zones, 'instances': instances, 'no_map': no_map, 'no_place': no_place,
	}
	report(doc, windows, bobbers)
	if not a.check:
		os.makedirs(os.path.dirname(OUT), exist_ok=True)
		with open(OUT, 'w', encoding='utf-8') as fh:
			fh.write(dump_lines(doc))
		print(f'wrote {os.path.relpath(OUT, ROOT)} ({os.path.getsize(OUT) // 1024} KB)')


def dump_lines(doc):
	"""one zone, list or fish to a line, so a change is easy to read"""
	c = lambda v: json.dumps(v, ensure_ascii=False, separators=(',', ':'))  # noqa: E731
	out = []
	for k, v in doc.items():
		if k in ('fish', 'lists', 'zones', 'from', 'read_me', 'skill_rule'):
			out.append(c(k) + ':{\n' + ',\n'.join(f' {c(x)}:{c(y)}' for x, y in v.items()) + '\n}')
		elif isinstance(v, list):
			out.append(c(k) + ':[\n' + ',\n'.join(' ' + c(x) for x in v) + '\n]')
		else:
			out.append(c(k) + ':' + c(v))
	return '{\n' + ',\n'.join(out) + '\n}\n'


def report(doc, windows, bobbers):
	z = doc['zones']
	print(f"{len(z)} zones and cities, {sum(len(v.get('parts', ())) for v in z.values())} parts with their own list or skill, "
		f"{len(doc['instances'])} dungeons, {len(doc['lists'])} lists, {len(doc['fish'])} catches; Forever: {windows} catches, {bobbers} bobbers seen")
	for k, v in doc['lists'].items():
		tot = sum(o['pct'] for o in v['items'] if not o.get('quest') and o.get('when') not in ('winter',))
		if not 99 <= tot <= 112:
			print(f'  list {k} ({v["water"]}) adds up to {tot:.1f}%')
	print('no data at all:', ', '.join(v['name'] for v in z.values() if v.get('unknown')))
	for m, v in z.items():
		for w, c in v.get('catch', {}).items():
			d = [f"{o['name']} {o['seen']}/{o['tries']} ({o['pct']}% now, {o.get('old_pct', 0)}% before)" for o in c['items'] if o.get('differs')]
			if d:
				print(f"  {v['name']}, {w}: differs: " + '; '.join(d))
		if v.get('guess'):
			print(f"  {v['name']}: looks like {json.dumps(v['guess']['like'])}")


if __name__ == '__main__':
	main()
