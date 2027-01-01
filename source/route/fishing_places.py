"""fishing_places.py: the bodies of water themselves, zone by zone: questdb/data/fishing/places.json.

  python3 route/fishing_places.py            builds it (about a minute) and prints a check
  python3 route/fishing_places.py --list     prints what is in it

For every zone map: its lakes, rivers, ponds, coasts and harbours, each with a middle spot, dry ground to fish from, a
rough size, fresh or sea, and the game's area numbers that belong to it. at(map, x, y) names any spot on a map the same
way the addon should in the game, so pools and catches from other files can be put with their water.

Where it comes from:
  * where there is water: forever-db's tgrid (GPL-3; deep water from the Forever client's own terrain, squares of 16.7
    yards) and the squares you swim in from our own ground files (addon/NakisEmber_GroundEast and West, from Shortest Path
    Forever's walking maps, GPL-3; squares of 8 yards, only what can be reached)
  * which zone and which part of it a square is in: forever-db's agrid and abord (the client's map chunks, 33 yards)
  * the names: the client's AreaTable (wago.tools, BUILD below)
  * fresh or sea: the lie of the water (joined to the ocean, or not). What the old server gave out there
    (cMaNGOS fishing_loot_template, GPL-3) is kept beside it as `catch`; where the two differ both are kept
  * how often players fished there: EG Link (CC BY 4.0, data from Efficient Games)
Nothing from Wowhead, no guide, no picture of a map.

Water nobody swims in (lava, tar, green slime) is told apart by the walking maps, which leave it out: `not_water`.
"""
import base64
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
import zlib

try:
	import numpy as np
except ImportError:            # at() needs none of it
	np = None

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SRC = os.path.join(ROOT, 'questdb', '.sources')
OUT = os.path.join(ROOT, 'questdb', 'data', 'fishing', 'places.json')
BUILD = '1.60.1.71619'
sys.path[:0] = [os.path.join(ROOT, 'questdb', 'tools'), HERE]
import read_cmangos as classic  # noqa: E402

MIDDLE = 32 * 1600 / 3         # yards from a continent's corner to its middle (as in forever-db's grids)
CHUNK = 1600 / 3 / 16          # a map chunk's side, yards: the game knows zones and their parts by these
CELL = CHUNK / 4               # our own squares, 8.33 yards
N = 4096                       # of them along a continent
GROUND = {0: 'NakisEmber_GroundEast', 2991: 'NakisEmber_GroundEast', 1: 'NakisEmber_GroundWest'}
CITY = {1453, 1454, 1455, 1456, 1457, 1458}

SMALL = 6                      # squares: less water than this in one place is a puddle
OPEN = 8                       # squares from the shore: an arm narrower than twice this is a river, not the sea
POND = 150                     # squares: up to here a pond
SHORE = 3                      # squares: ground this close to the water is its shore

# The game's own word for a water, by its name. The first that fits.
WORDS = [(k, re.compile(w)) for k, w in (
	('harbour', r"\b(Harbor|Port|Booty Bay)\b"),
	('lake', r'\b(Lake|Loch)\b(?! Orchard)'),
	('river', r'\b(River|Stream|Bank)\b(?! Mine)'),
	('falls', r'\bFalls\b'),
	('oasis', r'\bOasis\b'),
	('spring', r'\b(Hot Springs|Wellspring)\b'),
	('pond', r'\b(Ponds?|Pools?)\b'),
	('sea', r'\bSeas?\b'),
	('bay', r'\b(Bay|Cove)\b'),
	('coast', r"\b(Coast|Strand|Shore|Longshore|Beach|Reef|Tide's Run|Mist's Edge|Long Wash|Ruined Reaches|Overlook Cliffs)\b"),
	('island', r'\b(Isles?|Island)\b'),
	('swamp', r'\b(Marsh|Marshlands|Fen|Mire|Quagmire|Sorrowmurk|Dragonmurk|Wyrmbog)\b'),
)]
NOT = {'The Sea of Cinders', 'Gold Coast Quarry', 'Stonewatch Falls'}         # names that only sound wet
FRESH = {'lake', 'river', 'falls', 'oasis', 'spring', 'pond', 'swamp'}
SALTY = {'sea', 'bay', 'coast', 'harbour', 'island'}      # ... when its water is joined to the ocean
OURS = {(1437, 881): 'The water under Thandol Span', (1417, 880): 'The water under Thandol Span'}
# Towns with a jetty on the sea: the part of the zone has the town's name, no word for water in it. (Ours, by eye.)
HARBOUR = {'Ratchet', 'Southshore', 'Auberdine', 'Theramore Isle', "Rut'theran Village", 'Feathermoon Stronghold',
           "Zoram'gar Outpost", 'Revantusk Village', 'Shadowprey Village', "Grom'gol Base Camp", 'Northwatch Hold'}
# Water the terrain cannot show: it lies inside the city's own building. The spot is where the city's fishing teacher
# stands (questdb npcs.json): the name is ours, the size is not known.
INSIDE = {1455: ('The pool in the Forlorn Cavern', 'pond', 5161), 1458: ('The canals of the Undercity', 'canal', 4573)}
CITYNAME = {1453: ('The canals of Stormwind', 'canal'), 1454: ('The pools of Orgrimmar', 'pond'), 1456: ('The pond of Thunder Bluff', 'pond'),
            1457: ('The waters of Darnassus', 'canal')}
SALT = {6303, 6358, 6359, 6361, 6362, 4603, 13422, 13754, 13755, 13756, 13888, 6351, 6353}       # sea fish and sea chests
SWEET = {6289, 6291, 6308, 6317, 8365, 13758, 13759, 13760, 13889, 13757, 6522, 6299}            # river and lake fish


# --- reading ------------------------------------------------------------------------------------------------------
def tables():
	import read_foreverdb as F
	want = {'umaa', 'area', 'abord', 'agrid', 'tgrid'}
	F.TABLES |= want
	return F.read(os.path.join(SRC, 'foreverdb'), want)


def area_table():
	p = os.path.join(os.environ.get('FISH_WORK') or os.path.join(SRC, 'wago'), 'AreaTable-%s.csv' % BUILD)
	if not os.path.exists(p):
		os.makedirs(os.path.dirname(p), exist_ok=True)
		r = urllib.request.Request('https://wago.tools/db2/AreaTable/csv?build=' + BUILD, headers={'User-Agent': 'questdb-fetch/1.0'})
		with urllib.request.urlopen(r, timeout=120) as q, open(p, 'wb') as fh:
			fh.write(q.read())
	with open(p, encoding='utf-8-sig', newline='') as fh:
		return {int(r['ID']): (r['AreaName_lang'].strip(), int(r['ParentAreaID'])) for r in csv.DictReader(fh)}


def runs(rows, n):
	"""'value*count,...' lines by row -> a grid"""
	g = np.zeros((n, n), np.int32)
	for r, line in rows.items():
		c = 0
		for run in line.split(','):
			v, k = run.split('*')
			g[int(r), c:c + int(k)] = int(v)
			c += int(k)
	return g


def inside(loops, n=1024):
	"""the map chunks inside a set of outlines and holes (world yards)"""
	g = np.zeros((n, n), bool)
	for lp in loops:
		pts = [((MIDDLE - lp[i]) / CHUNK, (MIDDLE - lp[i + 1]) / CHUNK) for i in range(0, len(lp), 2)]
		rs = [p[0] for p in pts]
		for r in range(max(0, int(min(rs))), min(n, int(max(rs)) + 1)):
			y = r + 0.5
			xs = sorted(c1 + (y - r1) / (r2 - r1) * (c2 - c1) for (r1, c1), (r2, c2) in zip(pts, pts[1:] + pts[:1]) if (r1 <= y) != (r2 <= y))
			for a, b in zip(xs[::2], xs[1::2]):
				g[r, max(0, math.ceil(a - 0.5)):math.ceil(b - 0.5)] ^= True
	return g


def ground(c):
	"""our ground file of a continent on this grid: 0 nothing you can reach, 1 ground, 2 road, 3 water you can swim in"""
	with open(os.path.join(ROOT, 'addon', GROUND[c], 'Ground_%d.lua' % c), encoding='latin-1') as fh:
		s = fh.read()
	side, nx, ny = (int(x) for x in re.search(r'side = (\d+), nx = (\d+), ny = (\d+)', s).groups())
	x0, y0, cs = (float(x) for x in re.search(r'x0 = ([-\d.]+), y0 = ([-\d.]+), cs = ([-\d.]+)', s).groups())
	part = lambda k: base64.b64decode(re.search(r'\t%s = "([^"]*)"' % k, s).group(1))
	where, blob, full = zlib.decompress(part('dir')), part('tiles'), np.zeros((nx * side, ny * side), np.uint8)
	for i in range(nx):
		for j in range(ny):
			o = (i * ny + j) * 7
			at, size = int.from_bytes(where[o:o + 3], 'big'), int.from_bytes(where[o + 3:o + 5], 'big')
			if size:
				z = zlib.decompress(blob[at:at + size])
				full[i * side:(i + 1) * side, j * side:(j + 1) * side] = np.frombuffer(z[side * side:2 * side * side], np.uint8).reshape(side, side)
	mid = MIDDLE - (np.arange(N) + 0.5) * CELL
	gi, gj = np.floor((mid - x0) / cs).astype(int), np.floor((mid - y0) / cs).astype(int)
	oi, oj = (gi >= 0) & (gi < full.shape[0]), (gj >= 0) & (gj < full.shape[1])
	out = np.zeros((N, N), np.uint8)
	out[np.ix_(oi, oj)] = full[np.ix_(gi[oi], gj[oj])]
	return out


def old_server():
	"""{area: 'sea' | 'fresh' | 'both'}: what cMaNGOS lets you catch there, for the areas with a list of their own"""
	path = classic.newest(SRC)
	if not path:
		print(classic.NONE + '. `catch` is left out.')
		return {}
	with gzip.open(path, 'rt', encoding='utf-8', errors='ignore') as fh:
		sql = fh.read()
	rows = lambda t: re.findall(r"\((\d+),(\d+),[\d.]+,\d+,(-?\d+),", ''.join(re.findall(r'INSERT INTO `%s` VALUES (.*?);\n' % t, sql, re.S)))
	ref, got = collections.defaultdict(set), collections.defaultdict(set)
	for e, i, n in rows('reference_loot_template'):
		ref[int(e)].add(int(i))
	for e, i, n in rows('fishing_loot_template'):
		got[int(e)] |= ref[-int(n)] if int(n) < 0 else {int(i)}
	out = {}
	for a, items in got.items():
		s, f = len(items & SALT), len(items & SWEET)
		if s or f:
			out[a] = 'both' if s and f and min(s, f) > 1 else 'sea' if s > f else 'fresh'
	return out


def fished():
	"""{map: [(x, y)]}: where players stood when they fished something up (EG Link)"""
	out = collections.defaultdict(list)
	for p in sorted(glob.glob(os.path.join(SRC, 'eglink', 'data', 'wowf', '*', 'loot.json'))):
		with open(p, encoding='utf-8') as fh:
			for key, s in (json.load(fh).get('sources') or {}).items():
				if key.startswith('fishing:'):
					out[int(key.split('|')[0][8:])] += [(q['mapX'] * 100, q['mapY'] * 100) for q in s.get('positions') or [] if q.get('mapX') and q.get('uiMap') == int(key.split('|')[0][8:])]
	return out


# --- shapes on the grid -------------------------------------------------------------------------------------------
def pieces(m):
	"""joined pieces of a mask, corners count: (number of its piece for every square, from 1; squares in each)"""
	p = np.zeros((m.shape[0], m.shape[1] + 2), np.int8)
	p[:, 1:-1] = m
	d = np.diff(p, axis=1)
	r, s = np.nonzero(d == 1)
	e = np.nonzero(d == -1)[1]
	up = list(range(len(r)))

	def top(a):
		while up[a] != a:
			up[a] = up[up[a]]
			a = up[a]
		return a
	at = np.searchsorted(r, np.arange(m.shape[0] + 1))
	for y in range(1, m.shape[0]):
		i, j = at[y - 1], at[y]
		while i < at[y] and j < at[y + 1]:
			if s[i] <= e[j] and s[j] <= e[i]:
				a, b = top(i), top(j)
				up[max(a, b)] = min(a, b)
			if e[i] < e[j]:
				i += 1
			else:
				j += 1
	_, no = np.unique(np.array([top(a) for a in range(len(r))], int), return_inverse=True)
	out = np.zeros(m.shape, np.int32)
	for k in range(len(r)):
		out[r[k], s[k]:e[k]] = no[k] + 1
	return out, np.bincount(out.ravel(), minlength=(no.max() + 2) if len(r) else 1)


SIDES = ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (1, -1), (-1, 1), (-1, -1))


def depth(m, most):
	"""squares to the shore, up to `most`"""
	d = np.where(m, np.float32(1e3), np.float32(0))
	for _ in range(most):
		q = d.copy()
		for s in SIDES:
			np.minimum(q, np.roll(d, s, (0, 1)) + (1.0 if 0 in s else 1.41), out=q)
		q[~m] = 0
		d = q
	return np.minimum(d, most)


def grow(m, within, steps):
	for _ in range(steps):
		q = m.copy()
		for s in SIDES:
			q |= np.roll(m, s, (0, 1))
		m = q & within
	return m


def kind_of(name):
	if name in NOT:
		return None
	return next((k for k, w in WORDS if w.search(name)), None)


# --- one continent ------------------------------------------------------------------------------------------------
class Land:
	def __init__(self, c, T, names, server):
		self.c, self.names, self.server = c, names, server
		self.G = ground(c)
		deep = np.kron(runs(T['tgrid'][c]['t'], 2048), np.ones((2, 2), np.int8)) == 2
		zone = runs(T['agrid'][c]['z'], 1024)
		part = np.zeros((1024, 1024), np.int32)
		for n, a in sorted(((v['n'], a) for a, v in T['abord'].items() if v['c'] == c), reverse=True):      # the smallest last
			part[inside(T['abord'][a]['w']) & (zone == T['abord'][a]['z'])] = a
		big = np.ones((4, 4), np.int32)
		self.Z, self.A = np.kron(zone, big), np.kron(part, big)
		self.ui, self.box = {}, {}
		for r in T['umaa'].values():
			if r[1] == c and r[2]:
				self.ui.setdefault(r[2], r[0])
				self.box.setdefault(r[0], (r[7], r[8], r[10], r[11]))
		swim = self.G == 3
		L, n = pieces(deep | swim)
		share = np.bincount(L.ravel(), swim.ravel(), len(n)) / np.maximum(n, 1)
		ok = (share > 0.1) | (n > 50000)            # (the ocean: far out nobody swims)
		ok[0] = False
		self.wet, self.not_water = ok[L], (L > 0) & ~ok[L]
		self.L = np.where(self.wet, L, 0)
		self._sea()
		self._name()

	def _sea(self):
		"""the ocean: the great pieces of open water, and what lies along them; a narrow arm off it is a river"""
		self.deep = depth(self.wet, 14)
		core, n = pieces(self.deep >= OPEN)
		ocean = np.nonzero(n > 20000)[0]
		sea = np.isin(core, ocean[ocean > 0])
		sea = grow(sea, self.wet, OPEN + 4)
		rest, n = pieces(self.wet & ~sea & np.isin(self.L, np.unique(self.L[sea & (self.L > 0)])))
		self.sea = sea | ((n < 60)[rest] & (rest > 0))
		self.arm = rest > 0                             # joined to the ocean, but narrow
		arm, n = pieces(self.wet & ~self.sea)           # every fresh water by itself now, without the sea between
		self.L = arm

	def _name(self):
		"""every wet square of a zone we have a map for gets its water: (zone, 'a', area), (zone, 'p', piece) or
		(zone, 'q', the part of the zone a few small pieces lie in)"""
		wet, Z, A, L = self.wet, self.Z, self.A, self.L
		r, c = np.nonzero(wet & np.isin(Z, list(self.ui)))
		z = Z[r, c]
		x, y = self.on_map(z, r, c)
		keep = (x >= 0) & (x <= 100) & (y >= 0) & (y <= 100)
		r, c, z, x, y = (v[keep] for v in (r, c, z, x, y))
		a, p, s, arm = A[r, c], L[r, c], self.sea[r, c].copy(), self.arm[r, c]
		self.kinds = {int(q): kind_of(self.names[q][0]) for q in np.unique(a) if q}
		word = np.array([self.kinds.get(int(q)) in SALTY for q in np.unique(a)])[np.searchsorted(np.unique(a), a)]
		says = np.array([self.server.get(int(q)) == 'sea' for q in np.unique(a)])[np.searchsorted(np.unique(a), a)]
		open_ = np.array([self.kinds.get(int(q)) == 'sea' for q in np.unique(a)])[np.searchsorted(np.unique(a), a)]
		size = np.bincount(p)
		most = lambda m: np.bincount(p, m & (p > 0), len(size)) > 0.5 * np.maximum(size, 1)
		# a bay full of islands is narrow everywhere: its name, or the old server, says it is the sea
		s |= arm & word
		s |= (p > 0) & (most(word & arm)[p] | (most(word & says) & (size >= POND))[p] | most(open_)[p])
		sweet = np.array([self.kinds.get(int(q)) in FRESH for q in np.unique(a)])[np.searchsorted(np.unique(a), a)]
		s &= ~sweet
		p = np.where(s, 0, p)
		salt = {int(q): bool(s[a == q].mean() > 0.5) for q in np.unique(a) if q}
		key = [None] * len(r)
		rest, lost = collections.defaultdict(list), collections.defaultdict(list)
		for i, (zi, ai, pi, si) in enumerate(zip(z.tolist(), a.tolist(), p.tolist(), s.tolist())):
			k = self.kinds.get(ai)
			if ai and (k in FRESH and k != 'swamp' or si):
				key[i] = (zi, 'a', ai)
			elif si:
				lost[zi].append(i)
			else:
				rest[(zi, pi)].append(i)
		self.r, self.col, self.a, self.p, self.x, self.y, self.key, self.salt = r, c, a, p, x, y, key, s
		for zi, idx in lost.items():
			self._to_sea(zi, np.array(idx), z, salt)
		self._rest(rest, key, z, a, p, r, c)

	def _to_sea(self, zi, idx, z, salt):
		"""sea that lies in no part of its zone goes with the nearest coast that has a name"""
		has = [q for q in np.unique(self.a[z == zi]).tolist() if q and salt[q] and self.kinds.get(q) not in FRESH]
		pts = []
		for q in has:
			j = np.nonzero((self.a == q) & (z == zi) & self.salt)[0]
			if len(j) >= 40:
				j = j[::max(1, len(j) // 400)]
				pts.append((q, self.r[j], self.col[j]))
		if not pts:
			for i in idx:
				self.key[i] = (zi, 's', 0)
			return
		who = np.concatenate([np.full(len(p[1]), p[0]) for p in pts])
		pr, pc = np.concatenate([p[1] for p in pts]).astype(np.float32), np.concatenate([p[2] for p in pts]).astype(np.float32)
		for k in range(0, len(idx), 2000):
			j = idx[k:k + 2000]
			near = who[((self.r[j][:, None] - pr) ** 2 + (self.col[j][:, None] - pc) ** 2).argmin(1)]
			for i, q in zip(j.tolist(), near.tolist()):
				self.key[i] = (zi, 'a', q)

	def _rest(self, rest, key, z, a, p, r, c):
		"""fresh water with no name of its own: a little of it goes with the named water it runs into, big pieces stand
		alone, small ones are put together by the part of the zone they lie in"""
		named = collections.defaultdict(collections.Counter)
		for k, pi in zip(key, p.tolist()):
			if k and k[1] == 'a' and pi:
				named[(k[0], pi)][k] += 1
		self.whole = {}
		for (zi, pi), idx in rest.items():
			own = named.get((zi, pi))
			parts = collections.Counter(a[idx].tolist())
			if own:
				best, n = own.most_common(1)[0]
				lakes = [q for q in own if self.kinds.get(q[2]) in ('lake', 'pond', 'oasis', 'spring')]
				if len(idx) < 0.5 * sum(own.values()) or len(idx) < 60:
					for i in idx:
						key[i] = best if len(own) == 1 else min(own, key=lambda q: self._far(q, r[i], c[i], zi))
					continue
				if len(lakes) == 1 and len(own) == 1 and self._round(zi, pi):          # one lake, its shores called after other places
					for i in idx:
						key[i] = lakes[0]
					continue
			if len(idx) >= POND:
				k = (zi, 'p', pi)
			else:
				k = (zi, 'q', parts.most_common(1)[0][0] or self._part_near(zi, r[idx], c[idx])[0])
			if not parts[0] == 0 and parts[0] == len(idx):         # beside a lake with a name, in no part of the zone itself: more of that lake
				q, far = self._part_near(zi, r[idx], c[idx])
				if self.kinds.get(q) in ('lake', 'pond', 'oasis', 'spring') and far <= 14:
					k = (zi, 'a', q)
				elif self.kinds.get(q) == 'sea':                         # cut off by a reef or a root: still the sea
					k = (zi, 'a', q)
					self.salt[idx] = True
			for i in idx:
				key[i] = k

	def _round(self, zi, pi):
		"""a lake rather than a river: as much water as a third of a round one of its depth's width would hold"""
		m = (self.L == pi) & (self.Z == zi)
		rr, cc = np.nonzero(m)
		return m.sum() > 0.3 * (np.ptp(rr) + 1) * (np.ptp(cc) + 1)

	def _far(self, k, r, c, zi):
		if not hasattr(self, 'mids'):
			self.mids = {}
		if k not in self.mids:
			rr, cc = np.nonzero((self.A == k[2]) & self.wet & (self.Z == zi))
			step = max(1, len(rr) // 60)
			self.mids[k] = rr[::step], cc[::step]
		rr, cc = self.mids[k]
		return float(((rr - r) ** 2 + (cc - c) ** 2).min()) if len(rr) else 1e18

	def _part_near(self, zi, r, c, reach=36):
		"""the part of the zone nearest to some squares that lie in none, within 300 yards; and how many squares away"""
		r0, c0 = int(np.median(r)), int(np.median(c))
		s = np.s_[max(0, r0 - reach):r0 + reach, max(0, c0 - reach):c0 + reach]
		A, Z = self.A[s], self.Z[s]
		rr, cc = np.nonzero((A > 0) & (Z == zi))
		if not len(rr):
			return 0, 99
		f = (rr + s[0].start - r0) ** 2 + (cc + s[1].start - c0) ** 2
		k = f.argmin()
		return int(A[rr[k], cc[k]]), math.sqrt(f[k])

	def on_map(self, z, r, c):
		x, y = np.zeros(len(r)), np.zeros(len(r))
		wx, wy = MIDDLE - (r + 0.5) * CELL, MIDDLE - (c + 0.5) * CELL
		for q in np.unique(z):
			x0, y0, x1, y1 = self.box[self.ui[int(q)]]
			m = z == q
			x[m], y[m] = (y1 - wy[m]) / (y1 - y0) * 100, (x1 - wx[m]) / (x1 - x0) * 100
		return x, y

	def waters(self):
		"""{map: [water]}"""
		by = collections.defaultdict(list)
		for i, k in enumerate(self.key):
			by[k].append(i)
		self.dry = (self.G == 1) | (self.G == 2)
		self.WID, self.list = np.zeros((N, N), np.int32), [None]
		out, self.puddles = collections.defaultdict(list), collections.Counter()
		zones = collections.defaultdict(list)
		for k, idx in by.items():
			zones[k[0]].append((k, np.array(idx)))
		for zi, ks in zones.items():
			ui, ws = self.ui[zi], []
			if ui in CITYNAME:                     # a city's canals are one thing
				loose = [q for q in ks if q[0][1] in 'pq']
				if loose:
					ks = [q for q in ks if q[0][1] not in 'pq'] + [((zi, 'c', 0), np.concatenate([q[1] for q in loose]))]
			for k, idx in ks:
				if len(idx) < SMALL:
					self.puddles[ui] += len(idx)
				else:
					w = self._water(k, idx)
					if w['stand'] or w['water'] == 'sea':
						ws.append([w, k, idx])
			for w, k, idx in sorted(self._apart(ws), key=lambda q: -len(q[2])):
				self.list.append(w)
				self.WID[self.r[idx], self.col[idx]] = len(self.list) - 1
				out[ui].append(w)
		return out

	def _apart(self, ws):
		"""no two waters of a zone with one name: stretches of one river are put together, two lakes get a side each"""
		by = collections.defaultdict(list)
		for q in ws:
			by[q[0]['name']].append(q)
		out = []
		for name, g in by.items():
			if len(g) > 1 and g[0][0]['kind'] == 'river':
				g = [self._joined(g)]
			elif len(g) > 1:
				mx, my = (sum(q[0][v] for q in g) / len(g) for v in 'xy')
				side = collections.defaultdict(list)
				for q in g:
					dx, dy = q[0]['x'] - mx, (q[0]['y'] - my) * 0.67
					side[('eastern' if dx > 0 else 'western') if abs(dx) > abs(dy) else 'southern' if dy > 0 else 'northern'].append(q)
				g = []
				for s, q in side.items():
					q = q[0] if len(q) == 1 else self._joined(q)
					q[0]['name'] = name if len(side) == 1 else name.replace('The ', 'The %s ' % s, 1)
					g.append(q)
			out += g
		return out

	def _joined(self, g):
		g.sort(key=lambda q: -len(q[2]))
		idx = np.concatenate([q[2] for q in g])
		w = self._water(g[0][1], idx)
		w['name'], w['kind'], w['id'] = g[0][0]['name'], g[0][0]['kind'], g[0][0]['id']
		return [w, g[0][1], idx]

	def _water(self, k, idx):
		zi, how, q = k
		ui, zone = self.ui[zi], self.names[zi][0]
		r, c, a = self.r[idx], self.col[idx], self.a[idx]
		parts = collections.Counter(a.tolist())
		parts.pop(0, None)
		d = self.deep[r, c]
		swim = self.G[r, c] == 3
		kind, sea = self.kinds.get(q) if how == 'a' else None, bool(self.salt[idx].mean() > 0.5)
		n, wide = len(idx), max(float(d.max()), 1)
		thin = n / (math.pi * wide ** 2)
		own = 1 if how == 'a' else 0
		if own:
			name = self.names[q][0]
			kind = 'harbour' if name in HARBOUR and sea else kind or ('coast' if sea else 'pond')
		elif how == 's':
			name, kind = 'The sea off %s' % zone, 'sea'
		elif how == 'c':
			name, kind = CITYNAME[ui]
		else:
			kind = 'river' if n >= POND and thin > 5 else 'lake' if n >= POND else 'pond'
			if how == 'p':
				q = max(parts, key=parts.get) if parts else self._part_near(zi, r, c)[0]
			other = self._border(zi, r, c) if kind == 'river' else None
			if (ui, q) in OURS and n >= POND:
				name = OURS[(ui, q)]
			elif other:
				name = 'The river on the %s border' % other
			else:
				lots = kind == 'pond' and len(np.unique(self.p[idx])) > 1
				name = 'The %s %s' % ('pools' if lots else kind, '%s %s' % ('by' if kind == 'river' else 'at' if parts else 'near', the(self.names[q][0])) if q else 'of %s' % zone)
		# the middle: open water near the middle of what can be reached from the land
		near = swim if swim.any() else np.ones(n, bool)
		mr, mc = np.median(r[near]), np.median(c[near])
		good = near & (d >= min(3.0, 0.6 * float(d[near].max())))
		i = np.where(good, (r - mr) ** 2 + (c - mc) ** 2, 1e18).argmin()
		stand, shore = self._stand(r, c, r[i], c[i], zi)
		b = self.box[ui]
		pt = lambda rr, cc: [round((b[3] - (MIDDLE - (cc + 0.5) * CELL)) / (b[3] - b[1]) * 100, 1), round((b[2] - (MIDDLE - (rr + 0.5) * CELL)) / (b[2] - b[0]) * 100, 1)]
		x, y = self.x[idx], self.y[idx]
		aid = q if own else None
		w = {'id': '%d.%s' % (ui, {'a': q, 's': 'sea', 'c': 'city', 'p': 'p%d' % self._corner(r, c), 'q': 'q%d' % q}[how]), 'name': name, 'own': own, 'kind': kind,
		     'water': 'sea' if sea else 'fresh', 'x': pt(r[i], c[i])[0], 'y': pt(r[i], c[i])[1], 'stand': stand and pt(*stand),
		     'box': [round(float(v), 1) for v in (x.min(), y.min(), x.max(), y.max())], 'sqyards': int(round(n * CELL * CELL, -2)), 'size': size_of(n),
		     'aids': [int(v) for v, m in parts.most_common() if m >= 3 or v == aid], 'shore': [v for v in shore if v not in parts],
		     'dots': pt(r[i], c[i]) + [v for rr, cc in self._dots(r, c, d) if (rr - r[i]) ** 2 + (cc - c[i]) ** 2 > 16 for v in pt(rr, cc)]}
		if aid:
			w['aid'] = aid
			if aid not in w['aids']:
				w['aids'].insert(0, aid)
		# the old server asks the part of the zone the bobber lies in first, then the zone
		by = collections.Counter()
		for v, m in list(parts.items()) + [(0, n - sum(parts.values()))]:
			by[v if v in self.server else zi] += m
		v = by.most_common(1)[0][0]
		if v in self.server:
			w['catch'], w['catch_from'] = self.server[v], int(v)
		return w

	def _corner(self, r, c):
		"""a number for a nameless water that stays the same from build to build: where it lies"""
		return int(np.median(r)) // 16 * 256 + int(np.median(c)) // 16

	def _border(self, zi, r, c):
		"""the zone across the river, when a quarter of it or more runs along the line between the two"""
		hit = collections.Counter()
		for dr, dc in ((0, 6), (0, -6), (6, 0), (-6, 0)):
			o = self.Z[np.clip(r + dr, 0, N - 1), np.clip(c + dc, 0, N - 1)]
			for v, m in zip(*np.unique(o[(o != zi) & (o > 0)], return_counts=True)):
				hit[int(v)] += int(m)
		if not hit:
			return None
		v, m = hit.most_common(1)[0]
		return self.names[v][0] if m >= 0.25 * len(r) and v in self.ui else None

	def _stand(self, r, c, r0, c0, zi):
		"""dry ground you can walk to at the water's edge, as near the middle as there is; and the parts of the zone along the shore"""
		best, parts = None, collections.Counter()
		for dr in range(-SHORE, SHORE + 1):
			for dc in range(-SHORE, SHORE + 1):
				rr, cc = np.clip(r + dr, 0, N - 1), np.clip(c + dc, 0, N - 1)
				m = self.dry[rr, cc] & (self.Z[rr, cc] == zi)
				if not m.any():
					continue
				for v, n in zip(*np.unique(self.A[rr[m], cc[m]], return_counts=True)):
					if v:
						parts[int(v)] += int(n)
				if max(abs(dr), abs(dc)) <= 2:
					f = np.where(m, (rr - r0) ** 2 + (cc - c0) ** 2, 1 << 40)
					i = f.argmin()
					if best is None or f[i] < best[0]:
						best = (f[i], int(rr[i]), int(cc[i]))
		return best and best[1:], [v for v, n in parts.most_common() if n >= 30]

	def _dots(self, r, c, d, most=16, step=8):
		"""spots spread over the water near its shore, each as far from the others as can be (at least `step` squares)"""
		m = (d <= 4) & (self.G[r, c] == 3)
		if not m.any():
			m = np.ones(len(r), bool)
		r, c = r[m].astype(float), c[m].astype(float)
		most = min(60, max(most, int(len(r) / 40)))
		i = ((r - np.median(r)) ** 2 + (c - np.median(c)) ** 2).argmin()
		out, far = [], np.full(len(r), 1e18)
		while len(out) < most:
			out.append((r[i], c[i]))
			far = np.minimum(far, (r - r[i]) ** 2 + (c - c[i]) ** 2)
			i = far.argmax()
			if far[i] < step * step:
				break
		return out


def the(name):
	"""a part of a zone as it reads inside a sentence"""
	name = name.replace('Excavation Site: Wetlands', 'Excavation Site')
	return re.sub('^The ', 'the ', name) if name.startswith('The ') else 'the ' + name if re.match(r"(Ruins|Shrine|Summit|Cradle|Grove|Southern (Savage|Barrens)|Excavation|[A-Z]\w+'?s? (Bank|Highlands|Lowlands|Hills|Canyons|Gold Road)$|Gold Road)", name) else name


def size_of(n):
	"""a word for it, by the square yards: up to a pond of 100 yards, a lake of 200, one of 400, more"""
	sq = n * CELL * CELL
	return 'small' if sq < 10000 else 'middling' if sq < 40000 else 'large' if sq < 160000 else 'huge'


# --- naming a spot (the addon does it the same way) ---------------------------------------------------------------
_read = None


def at(ui, x, y, area=None, places=None):
	"""The water at a spot on a map: (water, yards to the nearest of its dots), or (None, None) when the zone has none.
	`area` (the number of the part of the zone you stand in) first leaves only the waters that touch it."""
	global _read
	if places is None:
		if _read is None:
			with open(OUT, encoding='utf-8') as fh:
				_read = json.load(fh)
		places = _read
	z = places['zones'].get(str(ui))
	if not z or not z['waters']:
		return None, None
	ws = z['waters']
	if area:
		ws = [w for w in ws if area in w['aids'] or area in w['shore']] or ws
	kx, ky = z['yards'][0] / 100, z['yards'][1] / 100
	best = (1e18, None)
	for w in ws:
		for i in range(0, len(w['dots']), 2):
			best = min(best, (((w['dots'][i] - x) * kx) ** 2 + ((w['dots'][i + 1] - y) * ky) ** 2, w['id']))
	return next(w for w in ws if w['id'] == best[1]), round(math.sqrt(best[0]))


# --- the file -----------------------------------------------------------------------------------------------------
def check(land, places, tries=20000):
	"""stand on random shores: is the water named the one in front of you (any within 20 yards)?"""
	rng = np.random.default_rng(7)
	near = grow(land.WID > 0, np.ones((N, N), bool), 1) & ((land.G == 1) | (land.G == 2)) & np.isin(land.Z, list(land.ui))
	r, c = np.nonzero(near)
	pick = rng.choice(len(r), min(tries // 4, len(r)), replace=False)
	hit, miss = 0, collections.Counter()
	zz = land.Z[r[pick], c[pick]]
	xs, ys = land.on_map(zz, r[pick], c[pick])
	for i, z, x, y in zip(pick, zz.tolist(), xs, ys):
		s = np.s_[max(0, r[i] - 2):r[i] + 3, max(0, c[i] - 2):c[i] + 3]
		true = {land.list[v]['id'] for v in np.unique(land.WID[s]) if v}
		if not any(t.split('.')[0] == str(land.ui[z]) for t in true) or not (0 <= x <= 100 and 0 <= y <= 100):
			continue
		w, _ = at(land.ui[z], x, y, int(land.A[r[i], c[i]]) or None, places)
		if w['id'] in true:
			hit += 1
		else:
			miss[(land.names[z][0], sorted(true)[0], w['id'])] += 1
	n = hit + sum(miss.values())
	print('  on %d random shores of continent %d the right water is named %.1f%% of the time' % (n, land.c, 100 * hit / max(n, 1)))
	for k, v in miss.most_common(6):
		print('     ', v, k)


def main():
	T, names, server, seen = tables(), area_table(), old_server(), fished()
	places, lands = {}, []
	for c in (0, 1, 2991):
		land = Land(c, T, names, server)
		lands.append(land)
		got = land.waters()
		for z, ui in land.ui.items():
			b = land.box[ui]
			rec = {'name': names[z][0], 'area': z, 'yards': [round(b[3] - b[1]), round(b[2] - b[0])], 'waters': got.get(ui, [])}
			mine = land.Z == z
			bad, good = (collections.Counter(land.A[m & mine].tolist()) for m in (land.not_water, land.wet))
			bad = [int(a) for a, n in bad.most_common() if a and n >= 20 and n > good[a] and land.kinds.get(a) not in SALTY]
			if bad:
				rec['not_water'] = bad
			if land.puddles.get(ui):
				rec['puddles'] = land.puddles[ui]
			places[ui] = rec
	with open(os.path.join(ROOT, 'questdb', 'data', 'npcs.json'), encoding='utf-8') as fh:
		npcs = json.load(fh)
	for ui, (name, kind, npc) in INSIDE.items():
		z = next(r[2] for r in T['umaa'].values() if r[0] == ui)
		pos = [p for p in (npcs.get(str(npc)) or {}).get('pos') or [] if p[0] == ui]
		b = next(r for r in T['umaa'].values() if r[0] == ui)
		w = {'id': '%d.in' % ui, 'name': name, 'own': 0, 'kind': kind, 'water': 'fresh', 'x': pos[0][1] if pos else None, 'y': pos[0][2] if pos else None,
		     'stand': pos[0][1:3] if pos else None, 'guess': 'the spot is where the fishing teacher stands (npc %d)' % npc, 'aids': [], 'shore': [],
		     'dots': pos[0][1:3] if pos else []}
		if z in server:
			w['catch'], w['catch_from'] = server[z], z
		places[ui] = {'name': names[z][0], 'area': z, 'yards': [round(b[11] - b[8]), round(b[10] - b[7])], 'waters': [w]}
	doc = {'about': ABOUT, 'build': BUILD, 'zones': {str(u): places[u] for u in sorted(places)}}
	for ui, spots in sorted(seen.items()):
		for x, y in spots:
			w, d = at(ui, x, y, None, doc)
			if w and d <= 90:
				w['seen'] = w.get('seen', 0) + 1
			else:
				print('  fished far from any water here:', ui, round(x, 1), round(y, 1), w and w['name'], d)
	index = collections.defaultdict(list)
	for ui, z in doc['zones'].items():
		for w in z['waters']:
			for a in w['aids'] + w['shore']:
				index[a].append(w['id'])
	doc['areas'] = {str(a): v for a, v in sorted(index.items())}
	for land in lands:
		check(land, doc)
	os.makedirs(os.path.dirname(OUT), exist_ok=True)
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write(text(doc))
	n = sum(len(z['waters']) for z in doc['zones'].values())
	print('%d waters in %d zones, %d of them with a name of their own; %d KB' % (
		n, sum(1 for z in doc['zones'].values() if z['waters']), sum(w['own'] for z in doc['zones'].values() for w in z['waters']), os.path.getsize(OUT) // 1024))


ABOUT = ('The waters of each zone map. x, y, stand, box and dots are map percent. own 1: the name is the game\'s own (AreaTable, area `aid`; '
         'C_Map.GetAreaInfo(aid) says it in the player\'s language), 0: ours. aids: parts of the zone with some of this water in them; shore: parts it only '
         'touches. water: fresh or sea, by the lie of the land; catch: what the old server gave out there (area `catch_from`). sqyards: water inside the map\'s '
         'frame. seen: times players fished there (EG Link, CC BY 4.0, Efficient Games). not_water: parts with lava, tar or slime. puddles: squares of water too '
         'small to list. areas: from a part of a zone to its waters. Made by route/fishing_places.py from forever-db (GPL-3), Shortest Path Forever (GPL-3), '
         'the client\'s AreaTable (wago.tools), cMaNGOS (GPL-3) and EG Link.')


def text(doc):
	"""one water a line"""
	j = lambda v: json.dumps(v, ensure_ascii=False, separators=(',', ':'))
	out = ['{"about":%s,"build":%s,"zones":{' % (j(doc['about']), j(doc['build']))]
	zs = list(doc['zones'].items())
	for i, (u, z) in enumerate(zs):
		head = {k: v for k, v in z.items() if k != 'waters'}
		out.append('%s:%s,"waters":[' % (j(u), j(head)[:-1]))
		out += [j(w) + (',' if k < len(z['waters']) - 1 else '') for k, w in enumerate(z['waters'])]
		out.append(']}' + (',' if i < len(zs) - 1 else ''))
	out.append('},"areas":%s}' % j(doc['areas']))
	return '\n'.join(out) + '\n'


def show():
	with open(OUT, encoding='utf-8') as fh:
		doc = json.load(fh)
	for u, z in doc['zones'].items():
		print(u, z['name'], '' if z['waters'] else '(no water)', z.get('not_water') or '')
		for w in z['waters']:
			print('   %-44s %-8s %-6s %-8s %5s,%-5s stand %-14s seen %-3s catch %-6s %s' % (w['name'], w['kind'], w['water'], w.get('size', '?'), w['x'], w['y'], w['stand'], w.get('seen', 0), w.get('catch', '-'), len(w['aids'])))


if __name__ == '__main__':
	if '--list' in sys.argv:
		show()
	else:
		main()
