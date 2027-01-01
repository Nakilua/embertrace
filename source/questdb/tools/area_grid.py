"""area_grid.py: the name the game itself gives to every patch of ground (The Crossroads, Camp Taurajo, Ratchet).

  python questdb/tools/area_grid.py --fetch     asks for the ground of the maps below, once per client build (5 minutes)
  python questdb/tools/area_grid.py --cities    the quarters of the capitals, after --fetch or when people moved (2 minutes)

The Forever client's terrain says, for every 33 by 33 yards, which area it belongs to: it is what the game writes
over the minimap. A capital is one great building
instead, and its rooms say it (The Drag, the Mage Quarter): --cities asks what is over and under each person of
questdb/data/npcs.json who stands in one. Only the numbers and names are kept (facts, no art): questdb/client/area-grid.json.gz, with the names from
the client's AreaTable and the box of every zone map from its UiMapAssignment, all by way of wago.tools.

Used by route/build_places.py:
  grid = AreaGrid()
  grid.at(1413, 52.6, 29.9)       -> "The Crossroads", or None where the ground has only the zone's own name
  grid.phrase(1413, 52.6, 29.9)   -> "The Crossroads", or "north of The Crossroads" close by, or ""
"""
import base64
import concurrent.futures
import csv
import gzip
import io
import json
import math
import os
import struct
import sys
import time
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(HERE), 'client', 'area-grid.json.gz')
BUILD = '1.60.1.71619'
TILE, CHUNK = 1600 / 3, 1600 / 48
# cities that are one building over or under the ground: the ground there says something else
CITIES = (1453, 1454, 1455, 1457, 1458)          # (Thunder Bluff's rises are plain ground)
WHOLE = {'Stormwind City', 'Orgrimmar', 'Ironforge', 'City of Ironforge', 'Darnassus', 'Undercity', 'Ruins of Lordaeron', 'Command Center', 'Sewers'}
# names nobody uses for a place to go
NOT_A_PLACE = {'Unused', '***On Map Dungeon***', 'Programmer Isle', 'Designer Island', 'The Veiled Sea', 'The Great Sea', 'The Forbidding Sea', 'South Seas'}
WAYS = ('north', 'northeast', 'east', 'southeast', 'south', 'southwest', 'west', 'northwest')


def _get(url):
	for k in range(4):
		try:
			return urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'}), timeout=60).read()
		except Exception:
			if k == 3:
				raise
			time.sleep(2 ** k)


def _chunks(b):
	p = 0
	while p + 8 <= len(b):
		n = struct.unpack_from('<I', b, p + 4)[0]
		yield b[p:p + 4][::-1], b[p + 8:p + 8 + n]
		p += 8 + n


def _table(name):
	return list(csv.DictReader(io.StringIO(_get(f'https://wago.tools/db2/{name}/csv?build={BUILD}').decode('utf-8'))))


def fetch():
	areas = {int(r['ID']): [r['AreaName_lang'], int(r['ParentAreaID'])] for r in _table('AreaTable')}
	boxes, worlds = {}, {}
	for r in _table('UiMapAssignment'):
		if r['OrderIndex'] == '0':
			boxes[int(r['UiMapID'])] = [int(r['MapID']), int(r['AreaID'])] + [round(float(r[f'Region_{k}']), 1) for k in (0, 1, 3, 4)]
	wdt = {int(r['ID']): int(r['WdtFileDataID']) for r in _table('Map')}
	used = set()
	for m in sorted({b[0] for b in boxes.values() if b[1]}):
		if not wdt.get(m):
			continue
		tiles = {}
		for t, d in _chunks(_get(f'https://wago.tools/api/casc/{wdt[m]}?build={BUILD}')):
			if t == b'MAID':
				for i in range(4096):
					f = struct.unpack_from('<I', d, i * 32)[0]
					if f:
						tiles[i] = f

		def one(it):
			i, f = it
			row = [0] * 256
			for t, d in _chunks(_get(f'https://wago.tools/api/casc/{f}?build={BUILD}')):
				if t == b'MCNK':
					x, y = struct.unpack_from('<II', d, 4)
					row[y * 16 + x] = struct.unpack_from('<I', d, 0x34)[0]
			return i, row
		world = {}
		with concurrent.futures.ThreadPoolExecutor(6) as ex:
			for i, row in ex.map(one, sorted(tiles.items())):
				used.update(row)
				if any(row):
					world[i] = base64.b64encode(struct.pack('<256H', *(a if a < 65536 else 0 for a in row))).decode()
		worlds[m] = world
		print(m, len(tiles), 'tiles')
	keep = {}
	for a in used:
		while a and a in areas and a not in keep:
			keep[a] = areas[a]
			a = areas[a][1]
	data = json.dumps({'build': BUILD, 'boxes': boxes, 'areas': keep, 'worlds': worlds}, separators=(',', ':'), sort_keys=True).encode()
	with open(OUT, 'wb') as fh:
		fh.write(gzip.compress(data, 9, mtime=0))
	print(len(keep), 'areas,', os.path.getsize(OUT) // 1024, 'KB')


def cities():
	"""{"map:x:y": the quarter's name} for everybody who stands in a capital"""
	grid = AreaGrid()
	rows, areas = _table('WMOAreaTable'), {int(r['ID']): r['AreaName_lang'] for r in _table('AreaTable')}
	wdt = {int(r['ID']): int(r['WdtFileDataID']) for r in _table('Map')}
	with open(os.path.join(os.path.dirname(HERE), 'data', 'npcs.json'), encoding='utf-8') as fh:
		people = {tuple(p) for o in json.load(fh).values() for p in o.get('pos') or [] if p}
	objs = {}                                 # the tile's second file: what is built on it
	for m in (0, 1):
		for t, d in _chunks(_get(f'https://wago.tools/api/casc/{wdt[m]}?build={BUILD}')):
			if t == b'MAID':
				objs.update({(m, i): struct.unpack_from('<I', d, i * 32 + 4)[0] for i in range(4096)})

	def raw(f):
		return _get(f'https://wago.tools/api/casc/{f}?build={BUILD}')
	out = {}
	for c in CITIES:
		m, x0, y0 = grid.world(c, 0, 0)
		_, x1, y1 = grid.world(c, 100, 100)
		tiles = {(int((32 * TILE - x) // TILE), int((32 * TILE - y) // TILE)) for x in (x0, (x0 + x1) / 2, x1) for y in (y0, (y0 + y1) / 2, y1)}
		big = None
		with concurrent.futures.ThreadPoolExecutor(6) as ex:
			for b in ex.map(raw, [objs[m, a * 64 + b] for a, b in sorted(tiles) if objs.get((m, a * 64 + b))]):
				for t, d in _chunks(b):
					for k in range(0, len(d) if t == b'MODF' else 0, 64):
						v = struct.unpack_from('<II3f3f6f4H', d, k)
						size = (v[11] - v[8]) * (v[13] - v[10])
						if not big or size > big[0]:
							big = (size, v)
		v = big[1]
		root = dict(_chunks(raw(v[0])))
		groups = struct.unpack_from('<I', root[b'MOHD'], 4)[0]
		wid = struct.unpack_from('<I', root[b'MOHD'], 32)[0]
		names = {}
		for r in rows:
			n = r['AreaName_lang'] or areas.get(int(r['AreaTableID']))
			if int(r['WMOID']) == wid and n and (r['NameSetID'] == str(v[16]) or int(r['WMOGroupID']) not in names):
				names[int(r['WMOGroupID'])] = n
		half = 32 * TILE
		turn = math.radians(v[6] + 180)
		cs, sn, px, py = math.cos(turn), math.sin(turn), half - v[4], half - v[2]
		rooms = []
		with concurrent.futures.ThreadPoolExecutor(6) as ex:
			for b in ex.map(raw, struct.unpack_from(f'<{groups}I', root[b'GFID'])):
				d = dict(_chunks(b))[b'MOGP']
				parts = {}
				for t, x in _chunks(d[68:]):
					parts.setdefault(t, x)
				pts = [struct.unpack_from('<2f', parts[b'MOVT'], k) for k in range(0, len(parts.get(b'MOVT', b'')) - 11, 12)]
				idx = struct.unpack(f"<{len(parts.get(b'MOVI', b'')) // 2}H", parts.get(b'MOVI', b''))
				if pts and idx:
					xs, ys = [p[0] for p in pts], [p[1] for p in pts]
					rooms.append((names.get(struct.unpack_from('<I', d, 56)[0]), min(xs), max(xs), min(ys), max(ys), pts, idx))
		for ui, x, y in sorted(p for p in people if p[0] == c):
			_, wx, wy = grid.world(ui, x, y)
			lx, ly = (wx - px) * cs + (wy - py) * sn, -(wx - px) * sn + (wy - py) * cs
			got = {}
			for n, xa, xb, ya, yb, pts, idx in rooms:
				if n and xa <= lx <= xb and ya <= ly <= yb:
					k = sum(1 for i in range(0, len(idx) - 2, 3) if _over(lx, ly, pts[idx[i]], pts[idx[i + 1]], pts[idx[i + 2]]))
					if k:
						got[n] = got.get(n, 0) + 1
			own = [n for n in got if n not in WHOLE] or []
			if own:
				out[f'{ui}:{x}:{y}'] = max(own, key=lambda n: (got[n], n))
		print(c, len([1 for k in out if k.startswith(str(c))]), 'people in a quarter')
	with gzip.open(OUT, 'rt', encoding='utf-8') as fh:
		d = json.load(fh)
	d['quarters'] = out
	with open(OUT, 'wb') as fh:
		fh.write(gzip.compress(json.dumps(d, separators=(',', ':'), sort_keys=True).encode(), 9, mtime=0))


def _over(x, y, a, b, c):
	d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
	if abs(d) < 1e-6:
		return False
	u = ((b[1] - c[1]) * (x - c[0]) + (c[0] - b[0]) * (y - c[1])) / d
	v = ((c[1] - a[1]) * (x - c[0]) + (a[0] - c[0]) * (y - c[1])) / d
	return u >= 0 and v >= 0 and u + v <= 1


class AreaGrid:
	NEAR = 300             # yards: how far off a named place still says where you are

	def __init__(self):
		if not os.path.exists(OUT):
			raise SystemExit('no questdb/client/area-grid.json.gz: run python3 questdb/tools/area_grid.py --fetch first')
		with gzip.open(OUT, 'rt', encoding='utf-8') as fh:
			d = json.load(fh)
		self.zones, self.quarters = {}, d.get('quarters') or {}
		self.boxes = {int(k): v for k, v in d['boxes'].items()}
		self.areas = {int(k): v for k, v in d['areas'].items()}
		self.worlds = {int(m): {int(i): struct.unpack('<256H', base64.b64decode(t)) for i, t in w.items()} for m, w in d['worlds'].items()}

	def world(self, ui, x, y):
		b = self.boxes.get(ui)
		if b:
			return b[0], b[4] - y / 100 * (b[4] - b[2]), b[5] - x / 100 * (b[5] - b[3])

	def _area(self, m, wx, wy):
		cy, cx = math.floor((32 * TILE - wx) / CHUNK), math.floor((32 * TILE - wy) / CHUNK)
		t = self.worlds.get(m, {}).get((cy // 16) * 64 + cx // 16)
		return t[(cy % 16) * 16 + cx % 16] if t else 0

	def _name(self, a, ui):
		"""the place's own name, None for the zone itself"""
		if a not in self.areas or a == self.boxes[ui][1]:
			return None
		name, parent = self.areas[a]
		return None if not parent or name in NOT_A_PLACE else name.strip()

	def at(self, ui, x, y):
		if ui in CITIES:
			return self.quarters.get(f'{ui}:{x}:{y}')
		w = self.world(ui, x, y)
		return self._name(self._area(*w), ui) if w else None

	def zone_of(self, m, wx, wy):
		"""the zone map a spot of the world lies on, and its own name there: (1413, "The Crossroads") or (None, None)"""
		if not self.zones:
			self.zones.update({b[1]: ui for ui, b in self.boxes.items() if b[1]})
		a = top = self._area(m, wx, wy)
		while top in self.areas and top not in self.zones:
			top = self.areas[top][1]
		ui = self.zones.get(top)
		return (ui, self._name(a, ui)) if ui else (None, None)

	def home(self, ui, x, y):
		"""a spot noted on a continent's map or a neighbour's, on the map of the zone it really lies in"""
		w = None if ui in CITIES or ui == 1456 else self.world(ui, x, y)
		z = w and self.zone_of(*w)[0]
		if not z or z == ui or z in CITIES or z == 1456:
			return ui, x, y
		wx, wy = w[1], w[2]
		b = self.boxes[z]
		return z, round((b[5] - wy) / (b[5] - b[3]) * 100, 1), round((b[4] - wx) / (b[4] - b[2]) * 100, 1)

	def mine(self, ui, pts):
		"""only the spots that really lie in this zone (the maps overlap: Echo Isles is on the Barrens' map too)"""
		return [p for p in pts if self.home(*p)[0] == ui]

	def phrase(self, ui, x, y):
		name = self.at(ui, x, y)
		if name:
			return name
		w = self.world(ui, x, y)
		if not w or ui in CITIES or ui == 1456:
			return ''
		m, wx, wy = w
		best = None
		n = int(self.NEAR // CHUNK) + 1
		for i in range(-n, n + 1):
			for j in range(-n, n + 1):
				d = math.hypot(i, j) * CHUNK
				if d <= self.NEAR and (not best or d < best[0]):
					a = self._area(m, wx + i * CHUNK, wy + j * CHUNK)
					nm = self._name(a, ui)
					if nm:
						best = (d, nm, i, j)
		if not best:
			return ''
		# the place lies (i north, j west) of the spot, so the spot lies the other way from it
		turn = math.degrees(math.atan2(best[3], -best[2])) % 360
		return f'{WAYS[int((turn + 22.5) // 45) % 8]} of {best[1]}'


if __name__ == '__main__':
	if '--fetch' in sys.argv:
		fetch()
	if '--cities' in sys.argv:
		cities()
	if len(sys.argv) < 2:
		sys.exit(__doc__)
