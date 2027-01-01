"""fishing_pools.py: every fishing pool: wreckage, debris, oil spills, elemental water and the schools.

  python route/fishing_pools.py            writes questdb/data/fishing/pools.json and prints the totals
  python route/fishing_pools.py --check    reads everything and prints, writes nothing

What is known about a pool, and who says so:

  which pools there are   the live game's own object records (EG Link object_details, type 25): name, how many
                          catches one holds, its loot table's number, and that none of them has a skill lock.
  where they stand        cMaNGOS classic-db (`c`), pfQuest (`p`) and forever-db's world spawns (`d`). They are one witness,
                          not three: pfQuest and forever-db lean on VMaNGOS, and its spots and cMaNGOS' are the same to
                          the yard (1,420 of 1,470), so most likely one old list is behind them all. Players are the other one.
  what is up at once      cMaNGOS spawn groups: so many spots, at most so many up, which pools take turns there.
  what is in them         cMaNGOS loot tables. The live game's records name the same loot table numbers.
  what players met        EG Link loot: every catch in Forever with where the player stood. It never says which pool
                          a catch came from, so it is used five ways only:
                            * `stood`: how many places players fished from within 30 yards of a spot, in a zone and
                              build where something came up that only pools give. That is a live pool, or was.
                            * a catch table's seen / tries: only from a set of catches that holds nothing but pool
                              things, taken at spots where only that one pool stands.
                            * how many things one catch gave (`amounts`): Stonescale Eels come up to 3 at a time in
                              Forever, one at a time in the vanilla tables. Forever wins, so `most` is 3 there.
                            * trunks, Stranglekelp and rum of all these catches together (`forever_mix`).
                            * where no list has a spot (Riverglades, and the sea off Southshore, whose old spots lie
                              on dry land now): where players stood while such things came up (`g`). The pool
                              floats a short cast (10 to 20 yards) from there. Which pool it is, is a guess from
                              the catches, and its group says so.

A spot is placed by world yards: the zone from the live client's terrain (forever-db agrid), the percent from the
client's map boxes (umaa). Then the client's own terrain files say which sub-zone that yard belongs to (the name the
game shows there), whether there is water at that very yard in Forever, and whether it is sea or fresh:
  `gone`      spots of the old lists that are dry land in Forever (none within 15 yards of water)
  `doubted`   cMaNGOS lets blackmouth, sagefish and debris take turns at every spot in Silverpine; the other two lists
              keep the sagefish in Lordamere Lake and the blackmouth in the sea, and so does the water: these are left out

Not used: Wowhead, QuestieDB's import from it, foreverdata loot.json, forever-db's map spots (`spm`, `spz`). QuestieDB's
import is opened only to take the same facts out of forever-db (questdb/tools/taint.py).
Inputs (gitignored): questdb/.sources/{eglink,foreverdb,pfquest,allthethings,questiedb}, cMaNGOS classic-db (questdb/.sources/
cmangos, or CMANGOS_DB: your copy of cmangos/classic-db). About 120 terrain files of the client come from
wago.tools the first time and stay in FISH_WORK (the system's temporary folder, fish-pools/adt).
"""
import collections
import concurrent.futures
import csv
import glob
import gzip
import json
import math
import os
import re
import struct
import sys
import tempfile
import time
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SRC = os.path.join(ROOT, 'questdb', '.sources')
OUT = os.path.join(ROOT, 'questdb', 'data', 'fishing', 'pools.json')
sys.path.insert(0, os.path.join(ROOT, 'questdb', 'tools'))
sys.path.insert(0, HERE)
import farm_sources  # noqa: E402  (its reader of the dump's rows)
import read_cmangos as classic  # noqa: E402
import read_foreverdb  # noqa: E402
import read_pfquest  # noqa: E402
import taint  # noqa: E402
from build import MAP_NAMES, NEW_MAPS  # noqa: E402

ZONES = {**MAP_NAMES, **NEW_MAPS}
SAME = 10            # yards: rows this close are one spot (pfQuest rounds by up to 9; the next real neighbours are 13 apart, two pairs excepted)
STAND = 20           # yards: two places players stood this close are one
CAST = 30            # yards: a player standing this close to a spot was fishing it
FAR = 45             # yards: a pool-only catch farther than this from every known spot is worth telling
SHORE = 15           # yards: a listed spot must have water this near, or Forever has land there now
BUILD = '1.60.1.71619'   # the client whose terrain is asked
WORK = os.environ.get('FISH_WORK') or os.path.join(tempfile.gettempdir(), 'fish-pools', 'adt')
SURE = 95            # base + 95 = nothing gets away (cMaNGOS: chance = skill - base + 5)
TABLES = ('gameobject_template', 'gameobject', 'gameobject_loot_template', 'fishing_loot_template',
	'reference_loot_template', 'skill_fishing_base_level', 'spawn_group', 'spawn_group_spawn', 'spawn_group_entry',
	'gameobject_spawn_entry', 'item_template', 'game_event', 'conditions')
KIND = {'Floating Wreckage': 'wreck', 'Floating Debris': 'wreck', 'Oil Spill': 'other', 'Patch of Elemental Water': 'other',
	'Muddy Churning Waters': 'other'}      # everything else is a school
LEFT_OUT = {180184: 'a test object: one spot, on dry land in Elwynn Forest, and it gives Peacebloom',
	414658: 'type 25 in the game, but it is called Rubble and holds nothing'}
# forever-db gives wreckage a 10 in 100 chance of item 1015, 1016, 1017 or 1018: one number for each kind of wreckage, in
# order, and they are a wolf flank, a deprecated leg, a kabob and a test sword. Most likely the numbers of four shared
# loot lists (the Bloated fish) read as items. No player has fished one up.
JUNK = {1015, 1016, 1017, 1018}
TRUNKS, RUMS, KELP = {20708, 21113, 21150, 21228}, {20709, 21114, 21151}, 3820
ZUL = 1977                                 # Zul'Gurub's area id
WHIMSY = 572928                            # School of Whimsyfin, new in Forever: no source has a spot or a loot table
# Where only players' own catches say there are pools: (uiMap, water, the pools that may take turns there, where, why these).
GUESSES = (
	(2548, 'f', (180684, 180685), 'the lake and the rivers', 'Raw Greater Sagefish and Iron Bound Trunks came up: the pair that '
		"takes turns in Stranglethorn's rivers"),
	(2548, 's', (180712, 180750, 180751, 180752), 'the east coast', 'Mithril Bound Trunks and eels came up: the four that take '
		"turns on Tanaris' coast"),
	(1424, 's', (180657, 180662, 180664), 'off Southshore', 'Watertight Trunks came up: the three that stood at Southshore before; '
		'three of those four old spots are dry land in Forever'),
)


def dump_path():
	path = classic.newest(SRC)
	if not path:
		raise SystemExit(classic.NONE)
	return path


def read_dump(path):
	cols, rows, cur = {}, {t: [] for t in TABLES}, None
	with gzip.open(path, 'rt', encoding='utf-8', errors='replace') as fh:
		for line in fh:
			m = re.match(r'CREATE TABLE `(\w+)`', line)
			if m:
				cur = m.group(1) if m.group(1) in rows else None
				if cur:
					cols[cur] = []
			elif cur and line.startswith('  `'):
				cols[cur].append(line.split('`')[1])
			else:
				m = re.match(r'INSERT INTO `(\w+)`', line)
				if m and m.group(1) in rows:
					rows[m.group(1)].extend(farm_sources._tuples(line[line.index('VALUES') + 6:]))
	return {t: [dict(zip(cols[t], r)) for r in rows[t]] for t in rows}


# ---- the live client's ground -------------------------------------------------------------------

class Ground:
	"""which zone a yard is in, from the client's own terrain, and world yards to map percent and back"""
	def __init__(self, fdb):
		self.zone_of = {a: z['ui'] for a, z in fdb['zbord'].items() if z.get('ui')}
		self.boxes = {}
		for r in fdb['umaa'].values():
			if r[2] and r[0] in ZONES:
				self.boxes.setdefault(r[0], (r[1], r[7], r[8], r[10], r[11]))
		self.zones = {c: self._open(g, 'z') for c, g in fdb['agrid'].items()}
		self.names = {a: r[0] for a, r in fdb['area'].items() if r}

	@staticmethod
	def _open(g, key):
		rows = {}
		for k, s in g[key].items():
			row = []
			for part in s.split(','):
				v, n = part.split('*')
				row += [int(v)] * int(n)
			rows[k] = row
		return g['o'], g['c'], rows

	@staticmethod
	def _cell(g, x, y):
		o, size, rows = g
		row, k = rows.get(int((o - x) / size)), int((o - y) / size)
		return row[k] if row and 0 <= k < len(row) else None

	def zone(self, cont, x, y):
		"""(uiMap, the zone's area id) or None"""
		a = self._cell(self.zones[cont], x, y) if cont in self.zones else None
		return (self.zone_of[a], a) if a in self.zone_of else None

	def percent(self, ui, x, y):
		_c, x0, y0, x1, y1 = self.boxes[ui]
		return (y1 - y) / (y1 - y0) * 100, (x1 - x) / (x1 - x0) * 100

	def world(self, ui, px, py):
		c, x0, y0, x1, y1 = self.boxes[ui]
		return c, x1 - py / 100 * (x1 - x0), y1 - px / 100 * (y1 - y0)


def _chunks(b):
	i = 0
	while i + 8 <= len(b):
		n = struct.unpack_from('<I', b, i + 4)[0]
		yield b[i:i + 4][::-1].decode('latin1'), b[i + 8:i + 8 + n]
		i += 8 + n


class Water:
	"""the client's own terrain files: is there water at this very yard, and is it the sea"""
	EDGE, TILE = 32 * 1600 / 3, 1600 / 3

	def __init__(self):
		os.makedirs(WORK, exist_ok=True)
		self.sea = {int(r['ID']) for r in self._table('LiquidType') if 'Ocean' in r['Name']}
		wdt = {int(r['ID']): int(r['WdtFileDataID']) for r in self._table('Map') if r['ID'] in ('0', '1')}
		self.files = {m: dict(_chunks(self._get(f)))['MAID'] for m, f in wdt.items()}
		self.tiles = {}

	@staticmethod
	def _fetch(url, name):
		path = os.path.join(WORK, name)
		if not os.path.exists(path):
			for tries in range(4):
				try:
					data = urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'curl/8'}), timeout=120).read()
					break
				except OSError:
					if tries == 3:
						raise
					time.sleep(2 + 3 * tries)
			with open(path + '.part', 'wb') as fh:
				fh.write(data)
			os.replace(path + '.part', path)
		with open(path, 'rb') as fh:
			return fh.read()

	def _get(self, fid):
		return self._fetch(f'https://wago.tools/api/casc/{fid}?download&version={BUILD}', f'{fid}.bin')

	def _table(self, name):
		text = self._fetch(f'https://wago.tools/db2/{name}/csv?build={BUILD}', f'{name}.{BUILD}.csv').decode('utf-8-sig')
		return list(csv.DictReader(text.splitlines()))

	def _file(self, m, row, col):
		return struct.unpack_from('<I', self.files[m], (row * 64 + col) * 32)[0]

	def warm(self, spots):
		want = {(m, int((self.EDGE - x) / self.TILE), int((self.EDGE - y) / self.TILE)) for m, x, y in spots}
		with concurrent.futures.ThreadPoolExecutor(6) as pool:
			list(pool.map(self._get, sorted({self._file(*t) for t in want} - {0})))

	def _tile(self, m, row, col):
		k = (m, row, col)
		if k not in self.tiles:
			fid, high, wet, area = self._file(m, row, col), {}, collections.defaultdict(list), {}
			for tag, d in _chunks(self._get(fid)) if fid else ():
				if tag == 'MCNK':
					cx, cy = struct.unpack_from('<2I', d, 4)
					area[(cy, cx)] = struct.unpack_from('<I', d, 0x34)[0]
					z = struct.unpack_from('<f', d, 0x70)[0]
					for t, v in _chunks(d[128:]):
						if t == 'MCVT':
							high[(cy, cx)] = [z + h for h in struct.unpack_from('<145f', v)]
							break
				elif tag == 'MH2O':
					for c in range(256):
						off, layers, _ = struct.unpack_from('<3I', d, c * 12)
						for n in range(layers if off else 0):
							kind, _f, _lo, top, x0, y0, w, h, mask, _v = struct.unpack_from('<HHffBBBBII', d, off + n * 24)
							bits = int.from_bytes(d[mask:mask + (w * h + 7) // 8], 'little') if mask else None
							wet[divmod(c, 16)].append((kind, top, x0, y0, w, h, bits))
			self.tiles[k] = high, wet, area
		return self.tiles[k]

	def at(self, m, x, y):
		"""'s' sea, 'f' fresh water, None dry land"""
		r, c = (self.EDGE - x) / self.TILE, (self.EDGE - y) / self.TILE
		high, wet, _area = self._tile(m, int(r), int(c))
		r, c = r % 1 * 16, c % 1 * 16
		cell, i, k = (int(r), int(c)), int(r % 1 * 8), int(c % 1 * 8)
		if cell not in high:
			return None
		a, b, h = r % 1 * 8 - i, c % 1 * 8 - k, high[cell]
		ground = h[i * 17 + k] * (1 - a) * (1 - b) + h[i * 17 + 17 + k] * a * (1 - b) + h[i * 17 + k + 1] * (1 - a) * b + h[i * 17 + 18 + k] * a * b
		for kind, top, x0, y0, w, n, bits in wet.get(cell, ()):
			if 0 <= i - y0 < n and 0 <= k - x0 < w and (bits is None or bits >> ((i - y0) * w + k - x0) & 1) and top > ground:
				return 's' if kind in self.sea else 'f'
		return None

	def area(self, m, x, y):
		"""the game's own area id at this yard: the sub-zone, or the zone where no sub-zone has a name"""
		r, c = (self.EDGE - x) / self.TILE, (self.EDGE - y) / self.TILE
		return self._tile(m, int(r), int(c))[2].get((int(r % 1 * 16), int(c % 1 * 16)))

	def near(self, m, x, y, reach):
		"""the water at the spot, or the nearest within reach yards"""
		here = self.at(m, x, y)
		if here:
			return here
		ring = sorted((math.hypot(i, k), i, k) for i in range(-reach, reach + 1, 3) for k in range(-reach, reach + 1, 3))
		return next((w for d, i, k in ring if d <= reach for w in [self.at(m, x + i, y + k)] if w), None)


# ---- what is in a pool ---------------------------------------------------------------------------

def loot_tables(D):
	"""(pool loot table -> [(item, percent, least, most)], every item open water can give)"""
	refs, fish, holes = collections.defaultdict(list), [], collections.defaultdict(list)
	for r in D['reference_loot_template']:
		refs[int(r['entry'])].append(r)
	for r in D['gameobject_loot_template']:
		holes[int(r['entry'])].append(r)

	def items(rows, depth=0):
		out = set()
		for r in rows:
			n = int(r['mincountOrRef'])
			out |= {int(r['item'])} if n >= 0 else items(refs.get(-n, ()), depth + 1) if depth < 8 else set()
		return out
	open_water = items(D['fishing_loot_template'])

	def table(entry):
		out, groups = [], collections.defaultdict(list)
		for r in holes.get(entry, ()):
			groups[int(r['groupid'])].append(r)
		for g, rows in groups.items():
			said = sum(float(r['ChanceOrQuestChance']) for r in rows)
			blank = [r for r in rows if float(r['ChanceOrQuestChance']) == 0]
			for r in rows:                                # one of a group: the unpriced share what is left
				ch = float(r['ChanceOrQuestChance']) or (max(0.0, 100 - said) / len(blank) if g else 100.0)
				out.append((int(r['item']), round(ch, 2), int(r['mincountOrRef']), int(r['maxcount'])))
		return sorted(out, key=lambda t: (-t[1], t[0]))
	return table, open_water


# ---- the three spawn lists -------------------------------------------------------------------------

def server_spots(D, pools):
	"""{pool: [(map, x, y, spawn group or None)]}, groups {id: {...}} from cMaNGOS"""
	in_group = {int(r['Guid']): int(r['Id']) for r in D['spawn_group_spawn']}
	turns = collections.defaultdict(dict)
	for r in D['spawn_group_entry']:
		turns[int(r['Id'])][int(r['Entry'])] = float(r['Chance'])
	own = collections.defaultdict(list)
	for r in D['gameobject_spawn_entry']:
		own[int(r['guid'])].append(int(r['entry']))
	about = {int(r['Id']): r for r in D['spawn_group']}
	spots, groups = collections.defaultdict(list), {}
	for r in D['gameobject']:
		guid = int(r['guid'])
		gid = in_group.get(guid)
		if int(r['id']):
			share = {int(r['id']): 100.0}
		elif guid in own:
			share = {e: 100.0 / len(own[guid]) for e in own[guid]}
		else:                                             # a priced one is rolled first, the rest share what is left
			t = turns.get(gid) or {}
			blank = [e for e, ch in t.items() if ch == 0]
			share = {e: ch or (100 - sum(t.values())) / len(blank) for e, ch in t.items()}
		share = {e: ch for e, ch in share.items() if e in pools}
		if not share:
			continue
		g = groups.get(gid)
		if gid is not None and g is None:
			title = about[gid]['Name']
			m = re.search(r'\((.*)\)', re.sub(r'\s*\(\d+\)', '', title))
			g = groups[gid] = {'title': title, 'where': m.group(1) if m else None, 'up': int(about[gid]['MaxCount']),
				'event': int(about[gid]['WorldState']), 'spots': 0, 'respawn': [int(r['spawntimesecsmin']), int(r['spawntimesecsmax'])], 'types': collections.Counter()}
		if g:
			g['spots'] += 1
			for e, ch in share.items():
				g['types'][e] += ch
		for e in share:
			spots[e].append((int(r['map']), float(r['position_x']), float(r['position_y']), gid))
	for g in groups.values():
		g['types'] = {e: round(ch / g['spots'], 1) for e, ch in sorted(g['types'].items())}
	return spots, groups


def fdb_spots(fdb, pools):
	out = collections.defaultdict(list)
	for e in pools:
		for row in fdb['spw'].get(f'o{e}') or ():
			out[e] += [(row[0], row[i], row[i + 1]) for i in range(1, len(row), 2)]
	return out


def pf_spots(root, pools, ground):
	pf = read_pfquest.read(root)
	out = collections.defaultdict(list)
	for e in pools:
		for area, x, y in (pf['objects'].get(e) or {}).get('pos') or ():
			if area in ground.zone_of:                    # a pool's zones kept their old map frames: checked, 0.04 apart
				out[e].append(ground.world(ground.zone_of[area], x, y))
	return out


# ---- what players met ------------------------------------------------------------------------------

def eglink(root):
	"""the live game's pool records, and every set of catches with where the players stood"""
	kinds, casts = {}, []
	key = lambda d: [int(p) for p in os.path.basename(d.rstrip('/')).split('.')]
	folders = sorted(glob.glob(os.path.join(root, 'data', 'wow_classic_beta', '*', ''))) + \
		sorted(glob.glob(os.path.join(root, 'data', 'wowf', '*', '')), key=key)
	for d in folders:
		path = d + 'object_details.enUS.json'
		if os.path.exists(path):
			for part in json.load(open(path, encoding='utf-8')).values():
				for i, o in part.items() if isinstance(part, dict) else ():
					if isinstance(o, dict) and o.get('type') == 25:
						kinds[int(i)] = {'name': o['name'], 'table': o['data'][1], 'uses': o['data'][2:4], 'lock': o['data'][4]}
		path = d + 'loot.json'
		for k, s in (json.load(open(path, encoding='utf-8'))['sources'].items() if os.path.exists(path) else ()):
			if k.startswith('fishing:'):
				casts.append({'uiMap': int(k[8:].split('|')[0]), 'build': os.path.basename(d.rstrip('/')),
					'windows': s.get('windows') or 0, 'items': {int(i): x['drops'] for i, x in (s.get('items') or {}).items()},
					'things': {int(i): x['quantity'] for i, x in (s.get('items') or {}).items() if not x.get('shared')},
					'at': [(p['instance'], p['worldX'], p['worldY'], 100 * p['mapX'], 100 * p['mapY'])
						for p in s.get('positions') or () if p.get('mapX') is not None]})
	return kinds, casts


def att_zones(root):
	"""{pool name's ids: the zones AllTheThings' Forever file names}: a list by hand, most of it older than Forever"""
	path = os.path.join(root, '.contrib', '.db', 'forever', 'professions', 'fishing.lua')
	by_name = {re.sub(r"[^A-Z]+", '_', n.upper().replace("'", '')): m for m, n in ZONES.items()}
	out = collections.defaultdict(set)
	text = open(path, encoding='utf-8').read()
	for m in re.finditer(r'\n\t\to\((\d+), \{(.*?)\n\t\t\}\)', text, re.S):
		for z in re.findall(r'MAP\.([A-Z_]+)', m.group(2)):
			if z in by_name:
				out[int(m.group(1))].add(by_name[z])
	return out


# ---- putting it together ---------------------------------------------------------------------------

def build():
	D = read_dump(dump_path())
	fdb = read_foreverdb.read(os.path.join(SRC, 'foreverdb'), {'spw', 'umaa', 'agrid', 'zbord', 'area', 'odrop', 'item'})
	taint.apply(fdb, os.path.join(SRC, 'questiedb'))      # no Wowhead-derived rows, as in build.py
	ground = Ground(fdb)
	live, casts = eglink(os.path.join(SRC, 'eglink'))
	tpl = {int(r['entry']): r for r in D['gameobject_template'] if r['type'] == '25'}
	named = {int(r['entry']): r['name'] for r in D['item_template']}
	named.update({i: r[0] for i, r in fdb['item'].items() if isinstance(r, list) and r and r[0]})
	pools = {e for e in live if e not in LEFT_OUT} | {180369}       # Zul'Gurub's: nobody's game has shown it yet
	table, open_water = loot_tables(D)
	server, groups = server_spots(D, pools)
	lists = (('c', server), ('d', fdb_spots(fdb, pools)), ('p', pf_spots(os.path.join(SRC, 'pfquest'), pools, ground)))     # the rounded one last
	base = {int(r['entry']): int(r['skill']) for r in D['skill_fishing_base_level']}

	loot = {e: table(int(tpl[e]['data1'])) if e in tpl else [] for e in pools}
	for e in pools:
		assert e not in live or e not in tpl or live[e]['table'] == int(tpl[e]['data1']), (e, 'another loot table in Forever')
	only = {i for e in pools if e != 180248 for i, _ch, _a, _b in loot[e]} - open_water      # things only a pool gives
	pool_casts = [c for c in casts if any(i in only for i in c['items'])]
	stands = [(c, x, y, k['uiMap']) for k in pool_casts for c, x, y, _px, _py in k['at']]
	amounts, most = collections.defaultdict(lambda: [0, 0]), {}                    # item -> [catches, things], the most in one catch
	for k in casts:
		for i, n in k['things'].items():
			amounts[i][0] += k['items'][i]
			amounts[i][1] += n
			most[i] = max(most.get(i, 1), math.ceil(n / k['items'][i]))    # 10 eels in 4 catches: one of them gave 3

	water = Water()
	water.warm([(r[0], r[1], r[2]) for _t, rows in lists for v in rows.values() for r in v if r[0] in (0, 1)] +
		[(c, x, y) for c, x, y, _m in stands if c in (0, 1)])

	places, place_no = [], {}

	def place(c, x, y):
		a = water.area(c, x, y)
		name = None if a in ground.zone_of else ground.names.get(a)
		if name not in place_no:
			place_no[name] = len(places)
			places.append(name)
		return place_no[name]

	out, lone = {}, collections.Counter()
	holds = collections.defaultdict(set)                             # a spot in world yards -> the pools it can hold
	listed = collections.defaultdict(list)                           # map -> [(x, y, lists, pool)], to tell a doubt
	merged, kept = {}, collections.defaultdict(set)                  # kept: spawn group -> pools with a spot to show
	for e in sorted(pools):
		spots, inside = [], []
		for tag, rows in lists:
			for r in rows.get(e, ()):
				c, x, y, gid = r if len(r) == 4 else (*r, None)
				z = ground.zone(c, x, y)
				if not z:
					if tag == 'c':
						inside.append([c, round(x, 1), round(y, 1)])
					continue
				px, py = ground.percent(z[0], x, y)
				away = lambda s: math.hypot(s['at'][1] - x, s['at'][2] - y)
				near = [s for s in spots if s['at'][0] == c and away(s) <= SAME]
				if near:
					s = min(near, key=away)
					s['tags'].add(tag)
					s['group'] = s['group'] or gid
				else:
					spots.append({'ui': z[0], 'x': px, 'y': py, 'tags': {tag}, 'group': gid, 'at': (c, x, y), 'area': z[1]})
		merged[e] = spots
		out[e] = {'spots': [], 'gone': [], 'doubted': [], 'inside': inside}
		for s in spots:
			listed[s['at'][0]].append((s['at'][1], s['at'][2], s['tags'], e))
	for e, spots in merged.items():
		for s in spots:
			spot = [s['ui'], round(s['x'], 1), round(s['y'], 1)]
			wet = water.near(*s['at'], SHORE)
			if not wet:
				out[e]['gone'].append(spot)
				if s['group'] in groups:
					groups[s['group']].setdefault('gone', set()).add(tuple(spot))
				continue
			c, x, y = s['at']
			if s['tags'] == {'c'} and any(t & {'p', 'd'} and math.hypot(a - x, b - y) <= SAME for a, b, t, o in listed[c] if o != e):
				out[e]['doubted'].append(spot + [wet])
				groups[s['group']].setdefault('doubted', set()).add(e)
				continue
			by = sum(1 for a, b, d, _m in stands if a == c and math.hypot(b - x, d - y) <= CAST)
			holds[s['at']].add(e)
			tags = ''.join(sorted(s['tags'])) + ('g' if by else '')
			lone[tags] += 1
			witnesses = 2 if by else 1
			kept[s['group']].add(e)
			out[e]['spots'].append(spot + [witnesses, tags, wet, place(c, x, y), s['group'], by, base.get(water.area(c, x, y), base.get(s['area'])), s['at']])
	for i, g in groups.items():
		if 'gone' in g:
			g['gone'] = len(g['gone'])
		if 'doubted' in g:
			g['doubted'] = sorted(g['doubted'])
			assert not kept[i] & set(g['doubted']), (i, 'a pool that is doubted at only some of its spots')
			fish = [e for e in g['types'] if e not in g['doubted'] and KIND.get(live[e]['name']) != 'wreck']
			g['types'][fish[0]] = round(g['types'][fish[0]] + sum(g['types'].pop(e) for e in g['doubted']), 1)
			assert len(fish) == 1 and sum(g['types'].values()) == 100, (i, g)
			g['note'] = 'cMaNGOS shares the part of the schools between blackmouth and sagefish; only one of them lives in this water, so it has the whole part here: worked out, no list says it'
		g['event'] = g['event'] or None

	known = [(w, e) for w, es in holds.items() for e in es]

	def nearest(c, x, y):
		return min((math.hypot(x - w[1], y - w[2]) for w, _e in known if w[0] == c), default=None)

	# where only the players' catches say so
	guessed = {m for m, *_ in GUESSES}
	for no, (m, wet, ids, where, why) in enumerate(GUESSES, 1):
		lst = []
		for k in pool_casts:
			for c, x, y, px, py in k['at'] if k['uiMap'] == m else ():
				if nearest(c, x, y) > FAR and water.near(c, x, y, CAST) == wet and all(math.hypot(x - a[3], y - a[4]) > STAND for a in lst):
					lst.append((px, py, c, x, y))
		groups[-no] = {'title': f'{ZONES[m]}: {where}', 'where': where, 'up': None, 'event': None, 'spots': len(lst), 'respawn': None,
			'types': {e: None for e in ids}, 'guess': why}
		for px, py, c, x, y in lst:
			lone['g'] += len(ids)
			for e in ids:
				out[e]['spots'].append([m, round(px, 1), round(py, 1), 1, 'g', wet, place(c, x, y), -no, 1, None, (c, x, y)])

	# a set of catches with nothing but pool things in it, all at spots where one pool stands: that pool's own rate
	tries, seen, mixed = collections.Counter(), collections.defaultdict(collections.Counter), []
	for k in pool_casts:
		here = [(w, e) for w, e in known if any(w[0] == c and math.hypot(x - w[1], y - w[2]) <= CAST for c, x, y, *_ in k['at'])]
		can = sorted({e for _w, e in here if any(i in {t[0] for t in loot[e]} & only for i in k['items'])} - {180248})
		pure = all(i in only for i in k['items']) and k['at'] and all((nearest(c, x, y) or 1e9) <= CAST for c, x, y, *_ in k['at'])
		row = {'uiMap': k['uiMap'], 'build': k['build'], 'catches': k['windows'], 'only_pools': pure, 'could_be': can,
			'items': {str(i): n for i, n in sorted(k['items'].items(), key=lambda t: -t[1]) if i in only}}
		off = [[round(px, 1), round(py, 1)] for c, x, y, px, py in k['at'] if (nearest(c, x, y) or 1e9) > FAR]
		if off and k['uiMap'] not in guessed:
			row['no_known_spot_near'] = off
		mixed.append(row)
		if pure and len(can) == 1:
			tries[can[0]] += k['windows']
			seen[can[0]].update(k['items'])

	extra = collections.defaultdict(set)                            # forever-db names a few more, with no rate
	for i, r in fdb['odrop'].items():
		r = list(r.values()) if isinstance(r, dict) else r
		for a in range(0, len(r) - 1, 2):
			if r[a] in pools and i not in JUNK and i not in {t[0] for t in loot[r[a]]}:
				extra[r[a]].add(i)

	events = {int(r['entry']): r for r in D['game_event']}
	while_event = {int(r['condition_entry']): int(r['value1']) for r in D['conditions'] if r['type'] == '12'}     # 12: an event is on
	when = {}
	for g in groups.values():
		ev = events.get(while_event.get(g.pop('event')))
		if ev:
			g['event'] = {'name': ev['description'], 'every_minutes': int(ev['occurence']), 'lasts_minutes': int(ev['length'])}
			when.update({e: g['event'] for e in g['types']})
	att = att_zones(os.path.join(SRC, 'allthethings'))
	result = {}
	for e in sorted(pools):
		name = live[e]['name'] if e in live else tpl[e]['name']
		o = {'name': name, 'kind': KIND.get(name, 'school')}
		if e in live:
			o['holds'] = live[e]['uses']
			o['lock'] = live[e]['lock']
		else:
			o['holds'] = [int(tpl[e]['data2']), int(tpl[e]['data3'])]      # its lock is not known: Forever took the others' away
			o['not_seen_in_forever'] = True
		skill = collections.defaultdict(set)
		for s in out[e]['spots']:
			if s[9] is not None:
				skill[s[0]].add(s[9])
		o['skill'] = {str(m): [min(v), max(v), max(v) + SURE] for m, v in sorted(skill.items())}
		gs = [g for i, g in groups.items() if i > 0 and e in g['types']]
		if gs:
			o['respawn'] = [min(g['respawn'][0] for g in gs), max(g['respawn'][1] for g in gs)]
		elif server[e]:
			own = [r for r in D['gameobject'] if r['id'] == str(e)]
			o['respawn'] = [min(int(r['spawntimesecsmin']) for r in own), max(int(r['spawntimesecsmax']) for r in own)]
		if e in when:
			o['event'] = when[e]
		o['catch'] = [[i, named.get(i), ch, seen[e][i] if tries[e] else None, tries[e] or None, a, max(b, most.get(i, b))] for i, ch, a, b in loot[e]] + \
			[[i, named.get(i), None, None, None, None, None] for i in sorted(extra[e])]
		if e == WHIMSY:
			o['catch'] = [[251524, 'Whimsyfin', None, None, None, None, None]]
			o['guess'] = 'the fish is taken from the name; AllTheThings files Whimsyfin under fishing in Redridge Mountains'
			o['named_in'] = [1433]
		o['spots'] = sorted(out[e]['spots'], key=lambda s: (s[0], s[2], s[1]))
		for k in ('gone', 'doubted'):
			if out[e][k]:
				o[k] = sorted(out[e][k])
		if out[e]['inside']:
			o['inside'] = {'where': "Zul'Gurub", 'world': sorted(out[e]['inside']), 'skill': [base[ZUL], base[ZUL], base[ZUL] + SURE]}
		result[e] = o
	have = collections.defaultdict(set)
	for o in result.values():
		have[o['name']] |= {s[0] for s in o['spots']}
	for e, zs in att.items():
		if e in result and zs - have[result[e]['name']]:
			result[e]['named_in'] = sorted(zs - have[result[e]['name']])

	zones = {}
	for m in sorted({s[0] for o in result.values() for s in o['spots']}):
		here, by_name = [], collections.Counter()
		for o in result.values():
			for s in o['spots']:
				if s[0] != m:
					continue
				by_name[o['name']] += 1
				old = next((a for a in here if math.hypot(s[10][1] - a[0], s[10][2] - a[1]) <= SAME), None)
				if old:
					old[2] |= s[8] > 0
				else:
					here.append([s[10][1], s[10][2], s[8] > 0, s[5]])
		zones[str(m)] = {'name': ZONES[m], 'different_spots': len(here), 'sea': sum(a[3] == 's' for a in here),
			'fresh': sum(a[3] == 'f' for a in here), 'fished_in_forever': sum(a[2] for a in here), 'by_name': dict(by_name.most_common())}
	for o in result.values():
		o['spots'] = [s[:9] for s in o['spots']]                 # the skill and the yards were only needed here
	things = {t[0] for t in (t for rows in loot.values() for t in rows)} | {i for v in extra.values() for i in v}
	mix = collections.Counter()
	for k in casts:
		for i, n in k['items'].items():
			mix.update({'trunks': n * (i in TRUNKS), 'Stranglekelp': n * (i == KELP), 'rum': n * (i in RUMS)})
	data = {
		'about': 'Fishing pools of WoW: Forever. Written by route/fishing_pools.py; read its first lines before you use a number.',
		'credit': 'Data from Efficient Games (https://efficient.games), CC BY 4.0, changed: grouped and rounded. cMaNGOS classic-db '
			'(GPL-3). pfQuest (MIT). forever-db (GPL-3). AllTheThings (MIT).',
		'fields': {
			'holds': 'fewest and most catches in one pool',
			'lock': "0: the pool itself asks no fishing skill, only the zone's water does",
			'skill': 'uiMap: [lowest base, highest base, skill where nothing gets away]; vanilla server numbers, not seen in Forever',
			'respawn': 'seconds, shortest and longest, a vanilla server database says; not timed in Forever',
			'catch': '[item, name, chance % (vanilla server; null: named, no rate known), seen, tries (Forever; null: not known), '
				'least, most at once (null: not known; more than the vanilla number where players got more, see amounts)]',
			'amounts': 'item: [catches, things]: every time players in Forever fished one up, from pools or open water',
			'forever_mix': 'all trunks, Stranglekelp and rum fished up in Forever. The vanilla tables give Stranglekelp and rum the same '
				'chance in every pool; players got about twice as much Stranglekelp. Which pool gave what is not known, so the chances stay',
			'spots': '[uiMap, x, y, witnesses 1-2 (the old server lists, which all have the same points, count as one; players in '
				'Forever are the other), who (c cMaNGOS, p pfQuest, d forever-db, g players), water (s sea, f fresh), index in '
				'places (null there: no sub-zone name), group or null, how many times a player in Forever stood within 30 yards '
				'while pool things came up (the same place in two builds counts twice)]',
			'gone': '[uiMap, x, y] of old lists that are dry land in Forever',
			'doubted': '[uiMap, x, y, water] only cMaNGOS has for this pool, where the others put another one: do not show these',
			'named_in': "zones AllTheThings names for a pool of this name where no list has a spot: unconfirmed, much of it is later versions'",
			'groups': 'spots that share a limit: up = most at once, types = pool: chance % that a spot holds it when it comes up '
				'(cMaNGOS), gone = how many of its spots are dry land in Forever; below 0: judged from catches, see guess',
			'caught': 'every set of catches in Forever with something only pools give; could_be = pools at the spots they stood at',
			'zones': 'different_spots counts a place once, whatever can come up there; fished_in_forever = of those, how many '
				'players were seen fishing while pool things came up',
		},
		'places': places,
		'pools': {str(e): o for e, o in result.items()},
		'groups': {str(i): g for i, g in sorted(groups.items())},
		'caught': mixed,
		'amounts': {str(i): amounts[i] for i in sorted(things) if i in amounts},
		'forever_mix': dict(mix),
		'zones': zones,
		'left_out': {str(e): why for e, why in LEFT_OUT.items()},
		'checks': {'spots by who has them': dict(lone.most_common()), 'terrain': BUILD},
	}
	return data


def dump(data, path):
	"""JSON with one spot list, one catch row or one group a line, so a change can be read"""
	flat = lambda v: json.dumps(v, ensure_ascii=False, separators=(',', ':'))
	lines = ['{']
	for k, v in data.items():
		if isinstance(v, dict) and k in ('pools', 'groups', 'zones', 'fields', 'checks'):
			lines.append(f' {flat(k)}: {{')
			body = []
			for a, b in v.items():
				if k == 'pools':
					body.append(f'  {flat(a)}: {{\n' + ',\n'.join(f'   {flat(x)}: {flat(y)}' for x, y in b.items()) + '\n  }')
				else:
					body.append(f'  {flat(a)}: {flat(b)}')
			lines.append(',\n'.join(body))
			lines.append(' },')
		elif k == 'caught':
			lines.append(f' {flat(k)}: [\n' + ',\n'.join('  ' + flat(x) for x in v) + '\n ],')
		else:
			lines.append(f' {flat(k)}: {flat(v)},')
	lines[-1] = lines[-1].rstrip(',')
	lines.append('}')
	text = '\n'.join(lines) + '\n'
	assert json.loads(text) == json.loads(json.dumps(data))
	os.makedirs(os.path.dirname(path), exist_ok=True)
	with open(path, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write(text)


def report(data):
	print('pool types', len(data['pools']), ' groups', len(data['groups']))
	for e, o in data['pools'].items():
		z = collections.Counter(s[0] for s in o['spots'])
		print(f"{e} {o['name']:26} {o['kind']:6} spots {len(o['spots']):4}  met {sum(1 for s in o['spots'] if s[8]):3}  gone {len(o.get('gone', ())):2}  doubted {len(o.get('doubted', ())):2}  "
			+ ', '.join(f'{ZONES[m]} {n}' for m, n in z.most_common()))
	print()
	for m, z in data['zones'].items():
		print(m, z['name'], z['different_spots'], 'sea', z['sea'], 'fresh', z['fresh'], 'fished', z['fished_in_forever'], z['by_name'])
	print({k: sum(z[k] for z in data['zones'].values()) for k in ('different_spots', 'sea', 'fresh', 'fished_in_forever')})
	print(data['checks'])


if __name__ == '__main__':
	got = build()
	report(got)
	if '--check' not in sys.argv:
		dump(got, OUT)
		print('wrote', OUT, os.path.getsize(OUT))
