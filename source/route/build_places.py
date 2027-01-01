"""build_places.py: exactly where to get every part the crafting professions use, for the Professions page.

  python route/build_places.py            writes addon/NakisEmber_Pages/ProfParts.lua
  python route/build_places.py --check    says what has no place, writes nothing
  python route/build_places.py --in-place the last step alone (nearer_home), on the made file as it stands: needs no downloaded source

For every reagent of every recipe (addon/NakisEmber_Trades/Prof_*.lua): the vendors who sell it, the mobs that drop it or
are skinned for it, the spots a herb or a vein grows in (names only: no nodes, no marks), the waters it is fished in, the
gear it is disenchanted from, the profession that makes it, the quest that gives it. Each with the name the game itself
writes over the minimap there (questdb/tools/area_grid.py: The Crossroads, Camp Taurajo) and where to walk to.

Sources: addon/NakisEmber_Farm/FarmDrops.lua (our own build: see THIRD_PARTY.md there), cMaNGOS classic-db (GPL-3) for the
full list of vendors, skins, waters and disenchanting, questdb/data/npcs.json, the client's own terrain and tables.
No Wowhead, no Polestar, no guide routes.
"""
import collections
import glob
import json
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SRC = os.path.join(ROOT, 'questdb', '.sources')
OUT = os.path.join(ROOT, 'addon', 'NakisEmber_Pages', 'ProfParts.lua')
sys.path[:0] = [os.path.join(ROOT, 'questdb', 'tools'), HERE]
from area_grid import CITIES, AreaGrid  # noqa: E402
from build import MAP_NAMES, NEW_MAPS  # noqa: E402

ZONES = {m: n for m, n in {**MAP_NAMES, **NEW_MAPS}.items() if m not in (1459, 1460, 1461)}          # (no battlegrounds)
DIGITS = {c: i for i, c in enumerate('0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz()')}
SKILL = {164: 'Blacksmithing', 165: 'Leatherworking', 171: 'Alchemy', 197: 'Tailoring', 202: 'Engineering', 333: 'Enchanting', 185: 'Cooking', 129: 'First Aid', 186: 'Mining'}
KALIMDOR = {1411, 1412, 1413, 1438, 1439, 1440, 1441, 1442, 1443, 1444, 1445, 1446, 1447, 1448, 1449, 1450, 1451, 1452, 1454, 1456, 1457, 2482, 2652}
MORE = os.path.join(ROOT, 'questdb', 'client', 'people-more.json')
CHEST = re.compile(r'chest|crate|box|barrel|footlocker|cache|coffer|sack|basket|suppl|bag|bundle|locker', re.I)
SIDES = {256730: 'A'}          # nobody wrote his side down: six sellers beside him are Alliance, and his Horde twin stands at the Crossroads
MOBS = 12              # places kept for something mobs drop
TOWNS = {1453, 1454, 1455, 1456, 1457, 1458}
BY_MOB = 2             # and this many kinds of mob for one zone


EGLINK = os.path.join(ROOT, 'questdb', '.sources', 'eglink', 'data', 'wowf')
# sellers who are not simply there, in words a player can use. (The ghost: 1.12's Spectral Essence, from the quests at Caer Darrow.)
WHEN = {11278: 'Ghost, needs the Spectral Essence', 3537: 'Walks between Tarren Mill and Southshore'}
WALKS = {3537: (1424, 55.6, 34.8)}          # half way, on the road: the arrow must not end in the other side's town
FEASTS = {'Feast of Winter Veil': 'Winter Veil only', 'Darkmoon Faire': 'Darkmoon Faire only', 'Lunar Festival': 'Lunar Festival only',
	"Hallow's End": "Hallow's End only", 'Harvest Festival': 'Harvest Festival only', "Children's Week": "Children's Week only"}


def seen_windows():
	"""({item: {vendor: only a few}}, {spell: {trainer: copper}}, {everybody whose window was seen}) from the windows
	players had open in this version (EG Link, CC BY 4.0). The newest build that saw someone has the last word on the stock."""
	sells, teaches, met = collections.defaultdict(dict), collections.defaultdict(dict), set()
	for d in sorted(glob.glob(os.path.join(EGLINK, '*'))):
		p = os.path.join(d, 'vendors.json')
		if os.path.exists(p):
			with open(p, encoding='utf-8') as fh:
				for n, v in json.load(fh)['vendors'].items():
					if v.get('entries'):
						met.add(int(n))
					for e in (v.get('entries') or {}).values():
						if e.get('itemId'):
							sells[int(e['itemId'])][int(n)] = bool(e.get('limited'))
		p = os.path.join(d, 'trainers.json')
		if os.path.exists(p):
			with open(p, encoding='utf-8') as fh:
				for n, v in json.load(fh)['trainers'].items():
					met.add(int(n))
					for s, e in (v.get('services') or {}).items():
						teaches[int(s)][int(n)] = (e.get('costs') or {}).get('6') or 0
	return sells, teaches, met


def feasts():
	"""{creature: when it is there} for those only a world event brings, and the set of them (needs DUMP)"""
	name = {r['entry']: r['description'] or '' for r in DUMP['game_event']}
	when = {r['guid']: r['event'] for r in DUMP['game_event_creature'] if int(r['event']) > 0}
	born = collections.defaultdict(list)
	for r in DUMP['creature']:
		born[int(r['id'])].append(when.get(r['guid']))
	guests = {n: v for n, v in born.items() if all(v)}
	words = {n: next((w for k, w in FEASTS.items() if k in name.get(v[0], '')), None) for n, v in guests.items()}
	return {n: w for n, w in words.items() if w}, set(guests), born


class Where:
	"""the grid, and the one spot of a creature worth walking to"""

	def __init__(self):
		self.grid = AreaGrid()
		with open(os.path.join(ROOT, 'questdb', 'data', 'npcs.json'), encoding='utf-8') as fh:
			self.npcs = json.load(fh)
		self.born = collections.defaultdict(list)
		self.more = {}                          # what only the server's tables know of people: {id: [side, dungeon]}
		if os.path.exists(MORE):
			with open(MORE, encoding='utf-8') as fh:
				self.more = json.load(fh)

	def side(self, npc):
		if int(npc) in SIDES:
			return SIDES[int(npc)]
		got = (self.npcs.get(str(npc)) or {}).get('faction') or (self.more.get(str(npc)) or [''])[0]
		return got if got in ('A', 'H') else 'B'

	def dungeon(self, npc):
		"""the dungeon this one is met in, or "" (the spot on the map is then its door)"""
		o, more = self.npcs.get(str(npc)) or {}, (self.more.get(str(npc)) or ['', ''])[1]
		return (o.get('inside') if o.get('at_door') or more else '') or more

	def phrase(self, m, x, y):
		return self.grid.phrase(int(m), float(x), float(y)) if m else ''

	def thick(self, pts):
		"""[(map, x, y)] -> the point with most of the others within 100 yards, and how many"""
		ws = [self.grid.world(*p) for p in pts]
		best = None
		for i, a in enumerate(ws):
			if not a:
				continue
			near = [math.hypot(a[1] - b[1], a[2] - b[2]) for b in ws if b and b[0] == a[0]]
			n, d = sum(1 for v in near if v <= 100), sum(v for v in near if v <= 100)
			if not best or (n, -d) > best[:2]:
				best = (n, -d, i)
		return (pts[best[2]], best[0]) if best else (None, 0)

	def spawned(self, npc):
		"""where 1.12's own tables put somebody our lists have no spot for (needs DUMP)"""
		if not self.born:
			for r in DUMP.get('creature', ()):
				if r['map'] in ('0', '1') and int(r['id']):
					self.born[int(r['id'])].append((int(r['map']), float(r['position_x']), float(r['position_y']), float(r['position_z'])))
		out = []
		for m, wx, wy, high in self.born.get(int(npc), ()):
			z = self.grid.zone_of(m, wx, wy)[0]
			u = self.grid.boxes.get(1458)
			if m == 0 and high < -30 and u and u[2] <= wx <= u[4] and u[3] <= wy <= u[5]:          # (the Undercity lies under Tirisfal)
				z = 1458
			if z:
				b = self.grid.boxes[z]
				out.append((z, round((b[5] - wy) / (b[5] - b[3]) * 100, 1), round((b[4] - wx) / (b[4] - b[2]) * 100, 1)))
		return out

	def of(self, npc):
		"""where to meet this one: (map, x, y, the place's name)"""
		if int(npc) in WALKS:
			return (*WALKS[int(npc)], self.phrase(*WALKS[int(npc)]))
		pos = [tuple(p) for p in (self.npcs.get(str(npc)) or {}).get('pos') or [] if p]
		if not pos and not self.dungeon(npc) and not INST.get(('u', int(npc))):
			pos = self.spawned(npc)
		if not pos:
			return None
		p, _ = self.thick(pos) if len(pos) > 1 else (pos[0], 1)
		p = self.grid.home(*(p or pos[0]))
		return p[0], p[1], p[2], '' if self.dungeon(npc) else self.phrase(*p)


# the few no table tells: {item: how/more}
TOLD = {19774: "Hakkari Thorium Veins inside Zul'Gurub/No other thorium vein has it", 19726: "Herbs inside Zul'Gurub/You need a Blood Scythe in your bags", 15409: 'Made with a Salt Shaker/From Deeprock Salt', 13180: 'Supply crates/Inside Stratholme'}


def farm():
	"""our own FarmDrops.lua, read back"""
	with open(os.path.join(ROOT, 'addon', 'NakisEmber_Farm', 'FarmDrops.lua'), encoding='utf-8') as fh:
		text = fh.read()
	out = {}
	for part in ('items', 'units', 'objects', 'foes', 'quests', 'places', 'spots'):
		m = re.search(r'(?:^|\s)' + part + r' = \{(.*?)\n\t?\}', text, re.S)
		out[part] = {int(k): v for k, v in re.findall(r'\[(\d+)\] = "((?:[^"\\]|\\.)*)"', m.group(1))}
	spots = collections.defaultdict(lambda: collections.defaultdict(list))
	for m, row in out['spots'].items():
		for bit in row.split('|'):
			ref, _, pts = bit.partition(':')
			for i in range(0, len(pts) - 3, 4):
				a, b, c, d = (DIGITS[ch] for ch in pts[i:i + 4])
				spots[ref][m].append((m, (a * 64 + b) / 10, (c * 64 + d) / 10))
	out['spots'] = spots
	for part in ('items', 'units', 'objects', 'foes', 'quests', 'places'):
		out[part] = {k: v.replace('\\"', '"') for k, v in out[part].items()}
	return out


def gather():
	"""{a herb's or a vein's name: {zone: how many}}, the counts the Professions page goes by (Data/Gather.lua)"""
	with open(os.path.join(ROOT, 'addon', 'NakisEmber', 'Data', 'Gather.lua'), encoding='utf-8') as fh:
		text = fh.read()
	out = {}
	for name, row in re.findall(r'^N\|\d+\|\d+\|([^|]+)\|(.*)$', text, re.M):
		out[name] = {int(m): int(n) for m, n in re.findall(r'(\d{4}):(\d+)', row)}
	return out


def people(W, dump, cre, inst):
	"""writes MORE: the side of people our own list lacks (as the others of their faction), and dungeons only the server knows"""
	kin, has = collections.defaultdict(collections.Counter), {}
	for r in dump['creature_template']:
		has[int(r['Entry'])] = r['Faction'] if int(r.get('NpcFlags') or 0) else ''
		o = W.npcs.get(r['Entry'])
		if o:
			kin[r['Faction']][W.side(r['Entry'])] += 1
	out = {}
	for n, f in has.items():
		side, c = '', kin[f]
		if str(n) not in W.npcs and sum(c.values()) >= 5:
			top, k = c.most_common(1)[0]
			side = top if top != 'B' and k >= 0.9 * sum(c.values()) else ''
		inside = inst.get(('u', n)) or ''
		if inside == 'an instance':
			inside = ''
		if side or inside:
			out[str(n)] = [side, inside]
	with open(MORE, 'w', encoding='utf-8', newline='\n') as fh:
		json.dump(out, fh, separators=(',', ':'), sort_keys=True)
	W.more = out


def reagents():
	"""{item: name} of every reagent, {item: (recipe, skill line, learned at)} of what a profession makes"""
	items, made = {}, {}
	with open(os.path.join(ROOT, 'questdb', 'data', 'recipes.json'), encoding='utf-8') as fh:
		raw = json.load(fh)
	for f in sorted(glob.glob(os.path.join(ROOT, 'addon', 'NakisEmber_Trades', 'Prof_*.lua'))):
		with open(f, encoding='utf-8') as fh:
			text = fh.read()
		line = int(re.search(r'profData\[(\d+)\]', text).group(1))
		for i, n in re.findall(r'^I\|(\d+)=(.*)$', text, re.M):
			items[int(i)] = n
		for row in re.findall(r'^C\|(.*)$', text, re.M):
			c = row.split('|')
			if int(c[6]) and (int(c[6]) not in made or made[int(c[6])][2] > int(c[2])):
				made[int(c[6])] = (int(c[0]), line, int(c[2]))
	return items, made, raw


def trainers(W):
	"""adds the place's name to every trainer of Data/ProfTrainers.lua (its own build knows only the map)"""
	path = os.path.join(ROOT, 'addon', 'NakisEmber', 'Data', 'ProfTrainers.lua')
	with open(path, encoding='utf-8') as fh:
		text = fh.read()

	def one(m):
		row, inside = m.group(1), (m.group(5) or 'nil').replace('nil', '')
		if not inside and int(m.group(2)) not in CITIES:                    # on the map of the zone they really stand in
			ui, x, y = W.grid.home(int(m.group(2)), float(m.group(3)), float(m.group(4)))
			if ui != int(m.group(2)):
				row = re.sub(r'"(\w)", \d+, [\d.]+, [\d.]+, (\d+)$', rf'"\1", {ui}, {x}, {y}, \2', row)
		side = (W.npcs.get(re.match(r'\d+', row).group()) or {}).get('faction')
		if side in ('A', 'H'):                                              # (somebody met since, whose side is known now)
			row = re.sub(r'", "\w", ', f'", "{side}", ', row)
		spot = '' if inside else W.phrase(*re.search(r'"\w", (\d+), ([\d.]+), ([\d.]+), \d+$', row).groups())
		return f'\t\t{{ {row}' + (f', {inside}' if inside else f', nil, "{spot}"' if spot else '') + ' },'
	text, n = re.subn(r'\t\t\{ (\d+, "[^"]*", "\w", (\d+), ([\d.]+), ([\d.]+), \d+)(?:, (nil|"[^"]*"))?(?:, "[^"]*")? \},', one, text)
	text = text.replace('how far they teach, dungeon}, ... }', 'how far they teach, dungeon, the name of the place (build_places.py)}, ... }')
	with open(path, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write(text)
	print(n, 'trainers')


DUMP, INST = {}, {}


def sources():
	"""farm_sources.sources, with its raw tables kept in DUMP and what stands inside an instance in INST"""
	import farm_sources
	read = farm_sources.read_dump
	farm_sources.read_dump = lambda d: DUMP.update(read(d)) or DUMP          # (its tables are wanted here too, once)
	try:
		out = farm_sources.sources(SRC)
	finally:
		farm_sources.read_dump = read
	INST.update(farm_sources.sources.instances)
	return out


# whose low lands these are; None: a low zone of nobody's. (The same as NR.landOf in addon/NakisEmber/Shop.lua.)
LANDS = {1426: 'A', 1429: 'A', 1438: 'A', 1432: 'A', 1436: 'A', 1439: 'A', 1411: 'H', 1412: 'H', 1420: 'H', 1413: 'H', 1421: 'H'}
STARTS = (1411, 1412, 1420, 1426, 1429, 1438)
BANDS = (5, 7, 10, 14, 18, 23, 28, 33, 38, 43, 48, 53, 58)          # the levels somebody comes by for it, about one place for each
GROWS = {2835: 'Copper', 2836: 'Tin', 2838: 'Iron', 7912: 'Mithril', 12365: 'Thorium', 2770: 'Copper', 2771: 'Tin', 2772: 'Iron', 2775: 'Silver', 2776: 'Gold', 3858: 'Mithril', 7911: 'Truesilver', 10620: 'Thorium'}
GEMS = {774: 'Copper', 818: 'Copper', 1210: 'Tin', 1206: 'Silver', 1705: 'Tin', 1529: 'Iron', 3864: 'Gold', 7909: 'Truesilver', 7910: 'Truesilver'}          # a gem: the vein it turns up in
# what comes out of more than one kind of vein; the rest by GROWS, GEMS or the herb's own name
VEINS_OF = {1529: ('Tin', 'Iron', 'Gold'), 249391: ('Copper', 'Iron'), 249426: ('Rich Thorium',),
	**{i: ('Thorium', 'Rich Thorium') for i in (10620, 12361, 12363, 12364, 12365, 12799, 12800)}}
# Things that share a name and not what is in them (Horde cooks were sent to the Barrens for the clams of the Vile Reef).
# {item: the only zones where the thing by that name holds it}. The three Giant Clams: 2744 in Stranglethorn has the pearl and the
# big meat, 19017 in Darkshore plain clam meat, 19018 in the Wetlands the tangy one (the objects' own loot and spots, FarmDrops.lua).
# Which of the two lies off Westfall, the Barrens and Ashenvale nothing here tells, so those stay out.
ONLY_IN = {4611: (1434,), 4655: (1434,), 5503: (1439,), 5504: (1437,), 19774: ()}


def nearer_home(text, F, W):
	"""The made text -> the same with, for each land, the easiest mobs too (only the twelve best chances were kept, so a
	level 5 was sent over the sea for the linen that drops outside the city's door), gems with their veins, and every seller
	of what a craft makes or dust gives marked as having few once one of them was seen with few. Goes by files that are in the
	repository only, and changes nothing when run again."""
	units = {m[0]: m[1] for m in re.findall(r'^U\|(\d+)\|(.*)$', text, re.M)}
	names = {tuple(v.split('|')[i] for i in (0, 4)): k for k, v in reversed(units.items())}
	rows = {int(i): v.split(';') for i, v in re.findall(r'^I\|(\d+)\|(.*)$', text, re.M)}
	with open(os.path.join(ROOT, 'questdb', 'data', 'items.json'), encoding='utf-8') as fh:
		items = json.load(fh)
	foes = collections.defaultdict(dict)
	for n, v in F['foes'].items():
		for i, c in re.findall(r'(?:\||,)(\d+):([\d.]+)', v):
			foes[int(i)][n] = float(c)
	with open(os.path.join(ROOT, 'addon', 'NakisEmber_Tips', 'Facts.lua'), encoding='utf-8') as fh:          # (who can be skinned: only the numbers)
		step, skinned = 0, set()
		for d in re.search(r'\n\thides = "([\d,]+)"', fh.read()).group(1).split(','):
			step += int(d)
			skinned.add(step)
	new = {}

	def levels(n):
		lv = re.findall(r'\d+', str((W.npcs.get(str(n)) or {}).get('level') or ''))
		return (int(lv[0]), int(lv[-1])) if lv else None

	def places_of(n):
		"""{zone: spots} of an ordinary mob out in the world"""
		o = W.npcs.get(str(n)) or {}
		if not o.get('name') or o.get('rank') or o.get('inside') or W.dungeon(n) or not levels(n) or re.search(r'\[|\(|<|Bruiser|Guard|Watcher$|Sentinel|^Unseen$', o['name']):
			return {}
		out = collections.defaultdict(set)
		for p in o.get('pos') or []:
			if p and p[0] in ZONES and p[0] not in TOWNS and not (p[0] in STARTS and levels(n)[1] > 13):          # (no lone giant at a beginner's door)
				out[p[0]].add(tuple(p))
		return {m: pts for m, pts in ((m, W.grid.mine(m, sorted(pts))) for m, pts in out.items()) if len(pts) >= 5}

	def key(n, m, pts):
		o = W.npcs[str(n)]
		if (o['name'], str(m)) in names:
			return names[o['name'], str(m)]
		p = W.grid.home(*(W.thick(pts)[0] or pts[0]))
		if (o['name'], str(p[0])) in names:
			return names[o['name'], str(p[0])]
		k = str(max(map(int, units)) + 1)
		lo, hi = levels(n)
		x, y = (f'{v:.1f}'.rstrip('0').rstrip('.') for v in p[1:3])
		units[k] = new[k] = f"{o['name']}|{W.side(n)}|{lo}|{hi}|{p[0]}|{x}|{y}|{W.phrase(*p)}"
		names[o['name'], str(p[0])] = k
		return k

	def band(lo):
		return next((i for i, b in enumerate(BANDS) if lo <= b), len(BANDS))

	def land(m):          # (at level 5 the next zone is as good as over the sea: a home counts by itself)
		return str(m) if m in STARTS else LANDS.get(m, '') + ('K' if m in KALIMDOR else 'E')

	where, levels_of, counted = {}, {}, gather()
	items_name = {i: v.split('|')[3] for i, v in F['items'].items() if v.count('|') >= 3}
	for i, ways in sorted(rows.items()):
		if any(w[0] in 'em' for w in ways) and any(w[0] == 'v' and 'l' in w for w in ways):
			ways[:] = ['v' + ','.join(u.rstrip('l') + 'l' for u in w[1:].split(',')) if w[0] == 'v' else w for w in ways]
		pull = (F['items'].get(i) or '||||').split('|')
		leather = re.search(r'(?:^|,)S(\d+)-(\d+):', pull[4] if len(pull) > 4 else '') if any(w[0] in 'sz' for w in ways) else None
		# a zone with twenty and more is worth naming too: only the six fullest of each continent were (no Westfall for a level 10)
		word = GROWS.get(i) or GEMS.get(i) or next((n for n in counted if n == items_name.get(i)), None)
		if word in counted and i not in ONLY_IN and (i in GEMS or any(w[0] == 'n' for w in ways)):
			here = {int(w[1:].split(':')[0]) for w in ways if w[0] == 'n'}
			last = max((k for k, w in enumerate(ways) if w[0] == 'n'), default=-1) + 1
			things = [n for n, v in F['objects'].items() if word in v.split('|')[0]]
			for m, c in sorted(counted[word].items(), key=lambda v: (-v[1], v[0])):
				if c >= 20 and m not in here and m in ZONES:
					near = collections.Counter(W.grid.at(*p) for n in things for p in W.grid.mine(m, F['spots'].get(f'o{n}', {}).get(m) or []))
					near.pop(None, None)
					ways.insert(last, f'n{m}:{c}:' + '/'.join(a for a, _ in near.most_common(3)))
					last += 1
		# how many there really are (LIES in build_gathering.py), and only the zones where it is really in there
		veins = VEINS_OF.get(i) or [k for k in (GROWS.get(i) or GEMS.get(i) or items_name.get(i),) if k in counted]
		for w in [w for w in ways if w[0] == 'n']:
			m, _, spots = w[1:].split(':', 2)
			n = sum(counted[k].get(int(m), 0) for k in veins)
			if int(m) not in ONLY_IN.get(i, (int(m),)) or veins and not n:
				ways.remove(w)
			elif veins:
				ways[ways.index(w)] = f'n{m}:{n}:{spots}'
		if i in TOLD and 'x' + TOLD[i] not in ways:
			ways.append('x' + TOLD[i])
		wide = re.search(r'(?:^|,)W(\d+)-(\d+):', pull[4] if len(pull) > 4 else '')
		kinds = []
		if any(w[0] == 'd' for w in ways) and i not in GEMS and not any(w[0] == 'n' or w[0] == 'v' and re.search(r'\d(,|$)', w) for w in ways) and not leather:
			got = {int(k[4:]): c for k, c in ((items.get(str(i)) or {}).get('sources') or {}).items() if k.startswith('npc:') and isinstance(c, (int, float))}
			got.update(foes[i])
			for n in list(got):          # what players saw nothing of on enough bodies is gone (as above)
				seen = re.search(r'(?:^|,)B(\d+)', F['foes'].get(n, ''))
				if i < 25000 and seen and int(seen.group(1)) * got[n] / 100 >= 7 and n not in foes[i]:
					del got[n]
			kinds.append(('d', got))
		if leather and pull[0] == 'leather' and int(leather.group(2)) - int(leather.group(1)) >= 6:
			lo, hi = int(leather.group(1)) + (2 if int(leather.group(1)) >= 10 else 0), int(leather.group(2)) - 2
			kinds.append(('s', {n: 0 for n in skinned if (levels(n) or (0, 0))[0] >= lo and levels(n)[1] <= hi}))
		for kind, got in kinds:
			kept = [w for w in ways if w[0] == kind]
			top = max([float(w.split(':')[1]) for w in kept if units[w[1:].split(':')[0]].split('|')[3].isdigit()] or [0])
			have = set()
			for w in kept:
				u = units[w[1:].split(':')[0]].split('|')
				if u[3].isdigit() and u[4] and not u[7].startswith('@'):          # (an elite is nobody's easy one)
					have.add((land(int(u[4])), band(int(u[2]))))
			best = {}
			for n, c in got.items():
				if kind == 'd' and c < max(2, top * 0.4):
					continue
				if n not in where:
					where[n], levels_of[n] = places_of(n), levels(n) or (0, 0)
				if wide and kind == 'd' and not int(wide.group(1)) - 4 <= levels_of[n][0] <= int(wide.group(2)) + 3:          # (a lone number out of place)
					continue
				for m, pts in where[n].items():
					side, at = W.side(n), (land(m), band(levels(n)[0]))
					if at in have or side != 'B' and (LANDS.get(m) in (None, side)):          # (soldiers: only those who stand in the other side's land)
						continue
					score = (max(c, 1) * min(len(pts), 25), -n)
					if at not in best or score > best[at][0]:
						best[at] = (score, n, m, pts, c)
			for at in sorted(best):
				_, n, m, pts, c = best[at]
				k = key(n, m, pts)
				if not any(w[0] == kind and w[1:].split(':')[0] == k for w in ways):
					ways.append(f'{kind}{k}:{c:.3g}')
	text = re.sub(r'^I\|(\d+)\|.*$', lambda m: f'I|{m.group(1)}|' + ';'.join(rows[int(m.group(1))]), text, flags=re.M)
	more = ''.join(f'\nU|{k}|{v}' for k, v in new.items())
	at = text.index('\nI|')
	return text[:at] + more + text[at:]


def in_place():
	with open(OUT, encoding='utf-8', newline='') as fh:
		old = fh.read()
	new = nearer_home(old, farm(), Where())
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write(new)
	print(len(new) - len(old), 'bytes more')


def main():
	import farm_sources
	W, F = Where(), farm()
	items, made, raw = reagents()
	src, cre, obj, its = sources()
	extra = farm_sources.sources.extra
	inst = INST
	units, rows, blank = {}, [], []
	people(W, DUMP, cre, inst)
	counted = gather()
	# creatures that are there only while a world event is on: nobody to send you to
	when, guests, born = feasts()
	when.update(WHEN)
	windows, _, met = seen_windows()
	stock = {(int(r['entry']), int(r['item'])) for r in DUMP['npc_vendor'] if int(r['maxcount'] or 0) > 0}
	# creatures nobody can see: an invisibility of their own (their template's auras)
	hides = {r['Id'] for r in DUMP['spell_template'] if any(r.get('EffectApplyAuraName' + k) == '18' for k in '123')}
	unseen = {int(r['entry']) for r in DUMP['creature_template_addon'] if set((r['auras'] or '').split()) & hides}
	# a spawn that is one of several things (a copper or a tin vein) has no kind of its own in the table of spawns
	kinds_of = collections.defaultdict(set)
	for r in DUMP['gameobject_spawn_entry']:
		kinds_of[r['guid']].add(int(r['entry']))
	group = collections.defaultdict(set)
	things = {r['Id'] for r in DUMP['spawn_group'] if r['Type'] == '1'}
	for r in DUMP['spawn_group_entry']:
		if r['Id'] in things:
			group[r['Id']].add(int(r['Entry']))
	for r in DUMP['spawn_group_spawn']:
		if r['Id'] in things:
			kinds_of[r['Guid']] |= group[r['Id']]
	# every herb, vein and school of the classic world where it stands, by the ground under it: {name: {zone: {spot: places}}}
	stand = collections.defaultdict(lambda: collections.defaultdict(lambda: collections.defaultdict(set)))
	for r in DUMP['gameobject']:
		ones = [obj[i] for i in ([int(r['id'])] if int(r['id']) else kinds_of.get(r['guid'], ())) if i in obj]
		ones = {o[0] for o in ones if o[1] in (3, 25)}
		if ones and int(r['map']) in (0, 1):
			x, y = float(r['position_x']), float(r['position_y'])
			m, spot = W.grid.zone_of(int(r['map']), x, y)
			if m in ZONES:
				for name in ones:
					stand[name][m][spot].add((round(x / 5), round(y / 5)))

	def num(v):
		return f'{v:.1f}'.rstrip('0').rstrip('.')

	def level(n):
		o = W.npcs.get(str(n)) or {}
		lv = re.findall(r'\d+', str(o.get('level') or ''))
		if lv:
			return int(lv[0]), int(lv[-1])
		return (cre[n][1], cre[n][2]) if n in cre else (0, 0)

	def unit(n, m=None):
		"""keeps creature n (standing in zone m) and gives back its key"""
		key = n if m is None else (n, m)
		if key in units:
			return units[key] and units[key][0]
		o, f = W.npcs.get(str(n)) or {}, F['units'].get(n, '').split('|')
		name = o.get('name') or f[0] or (cre.get(n) or ('',))[0]
		pts = F['spots'].get(f'n{n}', {}).get(m) or F['spots'].get(f'f{n}', {}).get(m) or [tuple(p) for p in o.get('pos') or [] if p and (m is None or p[0] == m)]
		units[key] = None
		if not name:
			return None
		if m is not None and not W.dungeon(n):
			pts = W.grid.mine(m, pts)
			if not pts:                          # seen from the map next door only: its own zone's line tells it
				return None
		lo, hi = level(n)
		side, door, rank = W.side(n), W.dungeon(n), cre[n][3] if n in cre else 0
		hi = f'{hi}r' if rank in (2, 4) else f'{hi}e' if rank else hi          # a rare, an elite
		late = '|' + when[n] if n in when else ''
		if door and o.get('pos'):               # the way in, by the dungeon's own name
			p = W.grid.home(*o['pos'][0])
			row = f'{name}|{side}|{lo}|{hi}|{p[0]}|{num(p[1])}|{num(p[2])}|@{door}{late}'
		elif pts:
			p, _ = W.thick(pts)
			p = W.grid.home(*(p or pts[0]))
			p = WALKS.get(n, p)
			row = f'{name}|{side}|{lo}|{hi}|{p[0]}|{num(p[1])}|{num(p[2])}|{W.phrase(*p)}{late}'
		else:
			inside = inst.get(('u', n)) or (f[1] if len(f) > 1 and f[1] and not f[1].isdigit() else '')
			if not inside:
				return None
			row = f'{name}|{side}|{lo}|{hi}||||{inside}{late}'
		units[key] = (len([1 for v in units.values() if v]) + 1, row)
		return units[key][0]

	def mobs(pairs, made=False):
		"""{(creature): chance} -> the best of them, spread over the zones"""
		cand, seen = [], {}
		rare = lambda n: n in cre and cre[n][3] in (2, 4)
		lone = lambda n: n in cre and cre[n][3] and len(born.get(n, ())) <= 1          # an elite of whom there is one
		plain = any(not rare(n) and not lone(n) and c >= 1 and W.side(n) == 'B' and n not in unseen for n, c in pairs.items())
		for n, c in pairs.items():
			if n in guests or n in unseen or (rare(n) or lone(n)) and (plain or made):          # (a rare is no place to gather anything)
				continue
			rank = cre[n][3] if n in cre else 0
			o = W.npcs.get(str(n)) or {}
			zones = collections.Counter(p[0] for p in o.get('pos') or [] if p)
			for m, pts in list(F['spots'].get(f'n{n}', {}).items()) + list(F['spots'].get(f'f{n}', {}).items()):
				zones[m] = max(zones[m], len(pts))
			if zones and n not in seen:
				seen[n] = collections.Counter()
				every = collections.defaultdict(set)
				for p in o.get('pos') or []:
					if p:
						every[p[0]].add(tuple(p))
				for ref in ('n', 'f'):
					for m, pts in F['spots'].get(f'{ref}{n}', {}).items():
						every[m] |= set(pts)
				own = {m: len(W.grid.mine(m, pts)) for m, pts in every.items()}
				seen[n].update({m: min(k, own[m]) for m, k in zones.items() if own.get(m)})
			zones = seen.get(n, zones)
			side = W.side(n)
			if W.dungeon(n):
				zones = collections.Counter({o['pos'][0][0]: len(born.get(n, ())) or 1} if o.get('pos') else {})
			for m, k in zones.items():
				if m in ZONES and not (side != 'B' and m in TOWNS):          # (never a city's own guards; somebody's soldiers only after the rest)
					k = 1 if rare(n) else k
					cand.append((max(c, 0.01) * min(k, 25) * (0.25 if rank or W.dungeon(n) else 1) * (0.1 if side != 'B' else 1), n, m, c, k))
			if not zones and (inst.get(('u', n)) or n not in cre):
				cand.append((max(c, 0.01) * 0.5, n, None, c, 1))
		cand.sort(key=lambda v: (-v[0], v[1], v[2] or 0))
		out, per = [], collections.Counter()
		for score, n, m, c, k in cand:
			if len(out) >= MOBS or per[m] >= BY_MOB:
				continue
			if out and score < cand[0][0] * 0.02:
				break
			u = unit(n, m)
			if u:
				per[m] += 1
				out.append((u, c))
		return out

	# what a clam holds: our own short list of places keeps only the three best, and those are often rare sacks
	clams = collections.defaultdict(dict)
	for r in DUMP['item_loot_template']:
		if F['items'].get(int(r['entry']), '|||').split('|')[3].endswith('Clam'):
			clams[int(r['item'])][int(r['entry'])] = abs(float(r['ChanceOrQuestChance']))

	smelts = {}
	for r in raw.values():
		if r.get('skill') == 186:
			for x in r.get('makes') or ():
				x = x[0]
				if x:
					smelts[int(x)] = r.get('learned_at') or 1

	for i in sorted(items):
		got = []
		pull = F['items'].get(i, '|||||').split('|')
		words = pull[4] if len(pull) > 4 else ''
		sell = {n for how, n, _ in src.get(i, ()) if how == 'v'} | {int(n) for n in re.findall(r'(?:^|,)v(\d+)', words)} | set(windows.get(i, ()))
		stay = {n for n in sell if n not in met or n in windows.get(i, ()) or (n, i) in stock}          # (whose window was seen without it has it no more; but a few run out)
		sell = stay or sell
		few = {n for n in sell if (windows[i][n] if n in windows.get(i, ()) else (n, i) in stock)}
		ids = {unit(n): n in few for n in sorted(sell) if (W.npcs.get(str(n)) or {}).get('pos')}
		ids = [f'{u}l' if ids[u] else str(u) for u in sorted(u for u in ids if u)]
		if ids:
			got.append('v' + ','.join(ids))
		# herbs, veins and schools of fish: the spots by name, zone by zone
		def growing(least):
			nodes = {n for how, n, c in src.get(i, ()) if how == 'o' and c >= least} | {int(n) for n, c in re.findall(r'(?:^|,)o(\d+)(?::([\d.]+))?', words) if not c or float(c) >= least}
			nodes = {n for n in nodes if not inst.get(('o', n))}
			names = {F['objects'].get(n, '').split('|')[0] or obj.get(n, ('',))[0] for n in nodes} - {''}
			names = {n for n in names if not CHEST.search(n)}
			zones = collections.defaultdict(collections.Counter)
			for name in names:
				for m, spots in stand.get(name, {}).items():
					for spot, at in spots.items():
						zones[m][spot] += len(at)
			for n in {n for n, v in F['objects'].items() if v.split('|')[0] in names}:
				for m, pts in F['spots'].get(f'o{n}', {}).items():
					if m in ZONES and (m in NEW_MAPS or not any(m in stand.get(k, {}) for k in names)):
						zones[m].update(W.grid.at(*p) for p in pts)
			# how many there are: by the page's own counts, where it has them
			kinds = {next((k for k in sorted(counted, key=len, reverse=True) if k in name), None) for name in names} - {None}
			if kinds:
				total = collections.Counter()
				for k in kinds:
					total.update({m: c for m, c in counted[k].items() if m in ZONES})
				ranked = sorted(((n, m) for m, n in total.items()), reverse=True)
			else:
				ranked = None
			ranked = ranked or sorted(((sum(c.values()), m) for m, c in zones.items()), reverse=True)
			if pull[0] not in ('herb', 'ore', 'fish') and not school and least and sum(g[0] for g in ranked) < 20:          # (a handful of boxes is no way to gather it)
				return
			# a spot from over the border lies on this zone's map too, but nothing grows here
			grown = {m for name in names for m in stand.get(name, ())}
			ranked = [g for g in ranked if g[1] in NEW_MAPS or g[1] in grown or not grown]
			top = [g for k in (True, False) for g in [v for v in ranked if (v[1] in KALIMDOR) == k][:6] if g[0] >= 3 or len(ranked) < 3]
			for n, m in sorted(top, reverse=True):
				near = zones[m]
				near.pop(None, None)
				got.append(f'n{m}:{n}:' + '/'.join(a for a, _ in near.most_common(3)))
		school = any(obj.get(n, ('', 0))[1] == 25 for how, n, c in src.get(i, ()) if how == 'o')
		if pull[0] in ('herb', 'ore') or school or any(how == 'o' and c >= 20 and obj.get(n, ('', 0))[1] == 3 for how, n, c in src.get(i, ())):
			growing(20)
		# mobs: what they drop, what their skin gives
		drop, skin = {}, {}
		for how, n, c in src.get(i, ()):
			if how == 'u' and c >= 0.5:
				drop[n] = c
			elif how == 's':
				skin[n] = c
		for how, n, c in re.findall(r'(?:^|,)([Fus])(\d+)(?::([\d.]+))?', words):
			(skin if how == 's' else drop)[int(n)] = float(c or 0)
		for n, v in F['foes'].items():
			m = re.search(rf'(?:\||,){i}:([\d.]+)', v)
			if m:
				(drop if n not in skin else skin)[n] = float(m.group(1))
		# what players saw nothing of on enough bodies in this version is gone, whatever 1.12's tables say
		for n in list(drop):
			seen = re.search(r'(?:^|,)B(\d+)', F['foes'].get(n, ''))
			if i < 25000 and seen and int(seen.group(1)) * drop[n] / 100 >= 7 and not re.search(rf'(?:\||,){i}:', F['foes'][n]):
				del drop[n]
		if pull[0] != 'leather' and max(drop.values(), default=0) >= 5:          # (cloth from a sheep is no way to gather it)
			skin = {}
		many = re.search(r'(?:^|,)W(\d+)-(\d+):(\d+)', words)
		if many and int(many.group(3)) > 60 and max(drop.values(), default=0) < 5:
			got.append(f'w{many.group(1)}-{many.group(2)}')
		# a gem is likelier in a vein than on the few that carry it
		best = mobs(drop, i in made or 'M186' in words)
		veins = max((c for how, n, c in src.get(i, ()) if how == 'o' and n in obj and re.search('Vein|Deposit', obj[n][0])), default=0)
		if veins > max((c for _, c in best), default=0) and not any(g[0] == 'n' for g in got):
			growing(0)
		many = re.search(r'(?:^|,)S(\d+)-(\d+):(\d+)', words)
		if many and int(many.group(3)) > 5:
			got.append(f'z{many.group(1)}-{many.group(2)}')
		for u, c in mobs(skin):
			got.append(f's{u}:{c:.3g}')
		for u, c in best:
			got.append(f'd{u}:{c:.3g}')
		# inside something a mob drops, as a pearl is in a clam: the mobs that carry it
		inside = {int(box): float(c) for box, c in re.findall(r'(?:^|,)C(\d+):([\d.]+)', words)}
		inside.update({box: c for box, c in clams.get(i, {}).items() if box not in inside})
		for box, c in inside.items():
			if c < 1:
				continue
			row = F['items'].get(box, '').split('|')
			carry = {n: v for how, n, v in src.get(box, ()) if how == 'u' and v >= 5}
			carry.update({int(n): float(v) for n, v in re.findall(r'(?:^|,)[Fu](\d+):([\d.]+)', row[4] if len(row) > 4 else '') if float(v) >= 5})
			if len(row) > 3 and row[3] and not CHEST.search(row[3]):
				for u, v in mobs(carry)[:6]:
					got.append(f'b{u}:{v * c / 100:.3g}:{row[3]}')
		# fished
		water = []
		for a, c in sorted(extra['fish'].get(i, ()), key=lambda v: -v[1]):
			ar = W.grid.areas.get(a)
			if not ar:
				continue
			top = a
			while W.grid.areas.get(top) and W.grid.areas[top][1]:
				top = W.grid.areas[top][1]
			m = next((k for k, b in W.grid.boxes.items() if b[1] == top), None)
			if m:
				water.append((m, c, ar[0] if a != top else ''))
		pools = {}
		for m, c, name in water:
			pools.setdefault(m, (c, []))
			if name and name not in pools[m][1]:
				pools[m][1].append(name)
		for m, (c, names) in list(pools.items())[:10]:
			got.append(f'f{m}:{c:.3g}:' + '/'.join(names[:3]))
		if i in extra['disenchant']:
			de = extra['disenchant'][i]
			got.append(f'e{de[0]}-{de[1]}')
		if i in made and 'M186' not in words:
			got.append(f'm{made[i][1]}:{made[i][2]}')
		elif 'M186' in words:
			at = int(re.search(r'M186:(\d+)', words).group(1))
			got.append(f'm186:{at or smelts.get(i, 1)}')
		if i in TOLD:
			got.append('x' + TOLD[i])
		if not got:                              # only now and then in something else: a vein's odd stone
			growing(0)
		if not got:
			q = re.search(r'(?:^|,)[QG](\d+)', words)
			if q and int(q.group(1)) in F['quests']:
				title, lv, giver = F['quests'][int(q.group(1))].split('|')
				u = unit(int(giver[1:])) if giver[:1] == 'n' else None
				got.append(f'q{u or ""}:{title}')
			box = re.search(r'(?:^|,)C(\d+):([\d.]+)', words)
			if not got and box:
				got.append('c' + F['items'].get(int(box.group(1)), '|||?').split('|')[3])
			if not got:
				blank.append((i, items[i], words))
		if got:
			rows.append(f'I|{i}|' + ';'.join(got))
	U = [f'U|{k}|{row}' for k, row in sorted(v for v in units.values() if v)]
	with open(os.path.join(ROOT, 'questdb', 'client', 'bound-mats.json'), encoding='utf-8') as fh:
		bound = [i for i in json.load(fh)['bound'] if i in items]
	U.insert(0, 'B|bound|,' + ','.join(map(str, bound)) + ',')
	text = nearer_home('\n'.join(['', ''] + U + rows + ['']), F, W)
	print(len(items), 'parts,', len(rows), 'with a place,', len(U) - 1, 'people and mobs,', len(text) // 1024, 'KB')
	print('no way known:', '; '.join(f'{i} {n} ({w})' for i, n, w in blank))
	if '--check' in sys.argv:
		return
	trainers(W)
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('-- Made by route/build_places.py. Do not edit by hand. Where to get every part a recipe takes (ProfWhere.lua reads one line at a time).\n'
			'-- From our Farming page\'s data (FarmDrops.lua), cMaNGOS classic-db (GPL-3) and the client\'s own terrain and tables; see THIRD_PARTY.md.\n'
			'--   U|key|name|side|from level|to level|map|x|y|place   I|item|ways: v<keys> sold by, n<map>:<how many>:<spots> grows or lies there,\n'
			'--   w<lo>-<hi> many mobs of those levels, s<key>:<%> skinned, d<key>:<%> dropped, f<map>:<%>:<spots> fished, e<lo>-<hi> disenchanted from gear,\n'
			'--   m<skill line>:<learned at> made, q<key>:<title> a quest gives it, c<name> found inside that, x<how>/<more> in words,\n'
			'--   b<key>:<%>:<name> inside that, which a mob drops. A place that starts with @ is a dungeon, and the spot is its door\n'
			'--   B|bound|,<items that can\'t be traded>,\n'
			'local NR = EmbertracePagesHost\nif not NR then return end\n'
			f'NR.profParts = [==[{text}]==]\n')


if __name__ == '__main__':
	in_place() if '--in-place' in sys.argv else main()
