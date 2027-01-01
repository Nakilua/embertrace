"""Gates between zones, seeded from the walking maps: the passes, tunnels, bridges and city gates where
you walk from one zone into the next (for the trip planner, Travel.lua).

How: every zone is the ground nearest to its own quest givers, mobs and objects (our npcs.json and
objects.json). Between neighbouring zones we walk with Shortest Path Forever's router (Cillian Berragan,
GPL-3.0-or-later) and keep the spot where the walk leaves one zone for the next: a is the last spot on
the old side, b the first on the new. Many walks through the same pass agree, so the spot is kept once
for each pair of zones. Nothing of Shortest Path Forever is shipped, only the spots found with it.

Written as one flat string ("map,x,y,map,x,y;"), read only for the two zones you walk between, so
the addon holds next to nothing for it. A seed only one walk found is too thin and is left out.
Good both ways; play proves them (Gates_Learned.lua).

Needs lupa and a copy of the Shortest Path Forever addon (SPF_ROOT).
Run: python3 questdb/tools/build_gate_seeds.py
"""
import json, math, os, sys, time

here = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, here)
import read_foreverdb

OUT = os.path.join(here, '..', '..', 'addon', 'NakisEmber', 'Data', 'Gates.lua')
CELL = 60.0        # yards: the zone-lookup grid
NEIGHBOUR = 250.0  # yards: two zones whose things come this near may share a border
HUBS = 8           # spread-out spots per zone to walk from
PAIRS = 12         # walks per pair of neighbouring zones (4 missed the bridge from Elwynn to Westfall when the spots moved a little)
STEADY = 40.0      # yards: a crossing counts when the walk stays in the old zone this long before and the new after
SAME = 220.0       # yards: crossings of one pair nearer than this are one gate
WHOLE = (947, 1414, 1415)      # the maps of a whole continent, and of the world: no zone to walk into
# passes the first walks agreed on that today's spots no longer happen to walk (the ground is the same): kept while the
# pair has no other. Redridge to Duskwood by the river, Feralas to Desolace.
KEPT = ('1433,4.9,90.0,1431,97.1,9.2', '1444,46.1,3.9,1443,44.3,99.9')
STEP = 4.0         # yards between samples along a walk


def on_ground(row):
	"""Is there ground to stand on by both sides of this gate, on the ground we ship (Ground_0, Ground_1)? A line of the
	walking maps can clip a cliff (Mulgore's rim, the drop into Desolace). Where we have no map sheet: taken as it is."""
	sys.path.insert(0, os.path.join(here, '..', 'tests'))
	from ground_land import Land
	from build_doors import MAPS, world
	v = [float(n) for n in row.split(',')]
	for m, x, y in ((int(v[0]), v[1], v[2]), (int(v[3]), v[4], v[5])):
		if m not in MAPS:
			continue
		c, wx, wy = world(m, x, y)
		land = Land.get(c)
		gx, gy = land.square(wx, wy)
		if not any(land.levels(gx + a, gy + b) for a in range(-3, 4) for b in range(-3, 4)):
			return False
	return True


def boxes():
	u = read_foreverdb.read(os.path.join(here, '..', '.sources', 'foreverdb'), {'umaa'})['umaa']
	out = {}
	for r in u.values():
		if r[1] in (0, 1) and r[0] not in out and r[0] not in WHOLE:
			out[r[0]] = r
	return out


def names():
	z = {}
	from spf_router import need
	for line in open(os.path.join(need(), 'Data', 'Zones.lua'), encoding='utf-8'):
		if line.strip().startswith('[') and '--' in line:
			i = int(line.split(']')[0].strip().strip('['))
			z[i] = line.rsplit('--', 1)[1].strip()
	return z


def to_world(b, x, y):
	x0, y0, _, x1, y1, _ = b[7:13]
	return x1 - (y / 100) * (x1 - x0), y1 - (x / 100) * (y1 - y0)


def to_map(b, wx, wy):
	x0, y0, _, x1, y1, _ = b[7:13]
	return (y1 - wy) / (y1 - y0) * 100, (x1 - wx) / (x1 - x0) * 100


def spots(bx):
	"""continent -> [(wx, wy, map)]: every thing we know stands somewhere, in world yards."""
	d = os.path.join(here, '..', 'data')
	out = {0: [], 1: []}
	seen = set()
	for f in ('npcs.json', 'objects.json'):
		for r in json.load(open(os.path.join(d, f))).values():
			for m, x, y in r.get('pos') or []:
				b = bx.get(m)
				if not b or not (0 < x < 100 and 0 < y < 100):
					continue
				wx, wy = to_world(b, x, y)
				k = (m, round(wx / 8), round(wy / 8))
				if k not in seen:
					seen.add(k)
					out[b[1]].append((wx, wy, m))
	return out


class Where:
	"""Which zone a world spot is in: the zone of the nearest known thing (a grid of CELL yards)."""

	def __init__(self, pts):
		self.g = {}
		for p in pts:
			self.g.setdefault((int(p[0] // CELL), int(p[1] // CELL)), []).append(p)

	def __call__(self, x, y):
		cx, cy = int(x // CELL), int(y // CELL)
		for r in range(0, 6):
			best, bd = None, None
			for i in range(cx - r, cx + r + 1):
				for j in range(cy - r, cy + r + 1):
					for p in self.g.get((i, j), ()):
						d = (p[0] - x) ** 2 + (p[1] - y) ** 2
						if bd is None or d < bd:
							best, bd = p, d
			if best and math.sqrt(bd) <= (r + 0.5) * CELL:
				return best[2]
		return None


def hubs(pts):
	"""HUBS spread-out spots of one zone (farthest-point sampling from the middle)."""
	cx = sum(p[0] for p in pts) / len(pts)
	cy = sum(p[1] for p in pts) / len(pts)
	first = min(pts, key=lambda p: (p[0] - cx) ** 2 + (p[1] - cy) ** 2)
	out = [first]
	dist = [(p[0] - first[0]) ** 2 + (p[1] - first[1]) ** 2 for p in pts]
	while len(out) < min(HUBS, len(pts)):
		i = max(range(len(pts)), key=lambda k: dist[k])
		out.append(pts[i])
		dist = [min(dist[k], (pts[k][0] - pts[i][0]) ** 2 + (pts[k][1] - pts[i][1]) ** 2) for k in range(len(pts))]
	return out


def main():
	from spf_router import make
	t0 = time.time()
	bx, nm = boxes(), names()
	L, ns = make((0, 1))
	L.execute(open(os.path.join(here, 'spf_cells.lua')).read())
	L.execute('''function walkPts(map, sx, sy, tx, ty)
		local a, b = layersAt(map, sx, sy), layersAt(map, tx, ty)
		if not a or not a[1] or not b or not b[1] then return nil end
		local pts = NS.Path.FindSync(map, { map = map, x = sx, y = sy, z = a[1].z }, { map = map, x = tx, y = ty, z = b[1].z })
		if not pts or #pts < 2 then return nil end
		local out = {}
		for i, p in ipairs(pts) do out[#out + 1] = p.x out[#out + 1] = p.y end
		return out
	end''')
	walk = L.eval('walkPts')
	allspots = spots(bx)
	found = {}   # (zoneA, zoneB) sorted -> [(ax, ay, bx, by, from, to)]
	walks = 0
	for c, pts in allspots.items():
		where = Where(pts)
		by = {}
		for p in pts:
			by.setdefault(p[2], []).append(p)
		by = {m: v for m, v in by.items() if len(v) >= 8}
		near = set()
		grid = {}
		for m, v in by.items():
			for p in v:
				grid.setdefault((int(p[0] // NEIGHBOUR), int(p[1] // NEIGHBOUR)), set()).add(m)
		for (i, j), ms in grid.items():
			around = set()
			for di in (-1, 0, 1):
				for dj in (-1, 0, 1):
					around |= grid.get((i + di, j + dj), set())
			for a in ms:
				for b in around:
					if a < b:
						near.add((a, b))
		hub = {m: hubs(v) for m, v in by.items()}
		for a, b in sorted(near):
			pairs = sorted(((ha, hb) for ha in hub[a] for hb in hub[b]),
			               key=lambda h: (h[0][0] - h[1][0]) ** 2 + (h[0][1] - h[1][1]) ** 2)[:PAIRS]
			for ha, hb in pairs:
				flat = walk(c, ha[0], ha[1], hb[0], hb[1])
				walks += 1
				if not flat:
					continue
				flat = [flat[k] for k in range(1, len(flat) + 1)]
				samples = []
				for k in range(0, len(flat) - 2, 2):
					x0, y0, x1, y1 = flat[k], flat[k + 1], flat[k + 2], flat[k + 3]
					n = max(1, int(math.hypot(x1 - x0, y1 - y0) / STEP))
					for s in range(n):
						u = s / n
						samples.append((x0 + (x1 - x0) * u, y0 + (y1 - y0) * u))
				zs = [where(x, y) for x, y in samples]
				keep = int(STEADY / STEP)
				for k in range(keep, len(samples) - keep):
					za, zb = zs[k - 1], zs[k]
					if za is None or zb is None or za == zb:
						continue
					if all(z == za for z in zs[k - keep:k]) and all(z == zb for z in zs[k:k + keep]):
						key = tuple(sorted((za, zb)))
						found.setdefault(key, []).append((c,) + samples[k - 1] + samples[k] + (za, zb))
		print('continent', c, 'zones', len(by), 'neighbour pairs', len(near), '%.0fs' % (time.time() - t0), flush=True)
	gates = []
	for key, hits in found.items():
		groups = []
		for h in hits:
			for g in groups:
				if math.hypot(g[0][1] - h[1], g[0][2] - h[2]) <= SAME:
					g.append(h)
					break
			else:
				groups.append([h])
		for g in groups:
			mid = sorted(g, key=lambda h: h[1])[len(g) // 2]
			c, ax, ay, bx_, by_, za, zb = mid
			pa, pb = to_map(bx[za], ax, ay), to_map(bx[zb], bx_, by_)
			if not all(0 <= v <= 100 for v in pa + pb):
				continue   # off the zone's own map sheet (a city's walls): not a place the arrow can show
			gates.append((za, pa, zb, pb, len(g), nm.get(za, str(za)) + ' / ' + nm.get(zb, str(zb))))
	gates.sort()
	lines = ['-- Made by questdb/tools/build_gate_seeds.py from the walking maps of Shortest Path Forever (Cillian', '-- Berragan, GPL-3.0-or-later) and our own spawn data. Do not edit by hand.', '-- Gates between zones, before play has proven them, good both ways: "map,x,y,map,x,y;" = the last spot on', "-- one side and the first on the other (x, y in that map's 0-100). One string, read only for the two zones", '-- you walk between, so it costs next to nothing to hold. Only gates two walks or more agreed on are kept.', 'local _, NR = ...']
	rows = ['%d,%.1f,%.1f,%d,%.1f,%.1f' % (za, pa[0], pa[1], zb, pb[0], pb[1]) for za, pa, zb, pb, hits, label in gates if hits >= 2]
	rows = [r for r in rows if on_ground(r)]
	have = {frozenset(r.split(',')[::3]) for r in rows}
	rows += [r for r in KEPT if frozenset(r.split(',')[::3]) not in have]
	lines.append('NR.gateSeeds = "' + ';'.join(rows) + ';"')
	open(OUT, 'w').write('\n'.join(lines) + '\n')
	print('walks', walks, 'gates', len(gates), 'wrote', OUT, os.path.getsize(OUT), 'bytes', '%.0fs' % (time.time() - t0))


if __name__ == '__main__':
	main()
