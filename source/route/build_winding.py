"""build_winding.py: how much farther than the straight line each zone's real walks run.

  python route/build_winding.py

The arrow
walks the ground itself (Ground.lua); the trip planner, the card's times and the zone picker add up
many walks at once and can't work out each one. They take the straight line times this zone's
winding: for each map, the median of yards run over straight yards between many pairs of places 250
to 1500 yards apart in the middle of its box, over the ways between places that ship with the ground
(addon/NakisRoad_Ground*). Writes addon/NakisEmber/Data/Winding.lua: NR.winding[map] = factor (1.00 to
1.50: past that the zone's box holds too much of its neighbours to trust).

And how much farther still when a mountain or water is in between (from Stonard to Uldaman the
plan landed at Flame Crest, 1,700 yards off in a straight line and 4,800 on foot): NR.farWalk[map], for
each quarter of the map and each flight point of its continent, and NR.farZone[map], from each zone of
its continent, as one letter: 0 = no farther than the winding says, and eight letters on = twice as far.
The median over the places our quests send you to.
"""
import heapq
import json
import math
import os
import random
import re
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(ROOT, 'questdb', 'tests'))
from ground_land import Land

OUT = os.path.join(ROOT, 'addon', 'NakisEmber', 'Data', 'Winding.lua')
PAIRS, LO, HI, LEAST = 400, 250, 1500, 12          # (60 pairs moved a zone by a sixth from one look to the next)
GRID = 1.05                      # a way over squares is this much longer than the line you really run


def web(land):
	"""The places and the ways into each: [(x, y, level)], [[(from, cost, yards)]]"""
	n = len(land.pts) // 7 - 1
	at, start = [], []
	for i in range(n + 1):
		gx, gy, level, s = struct.unpack_from('>HHBH', land.pts, i * 7)
		at.append((*land.middle(gx, gy), level))
		start.append(s)
	into = []
	for i in range(n):
		row = []
		for j in range(start[i], start[i + 1]):
			v = struct.unpack_from('>I', land.lines, j * 7)[0]
			row.append((v >> 19, v >> 8 & 2047, (v & 255) * 8))
		into.append(row)
	return at[:n], into


def yards_to(into, goal, limit):
	"""Yards of the cheapest way from every place to `goal`."""
	D, Y, q = {goal: 0}, {goal: 0}, [(0, goal)]
	while q:
		d, u = heapq.heappop(q)
		if d > D[u]: continue
		if Y[u] > limit: break
		for v, c, y in into[u]:
			if c < 2047 and d + c < D.get(v, 1e18):          # (a lift or a portal is no walk)
				D[v], Y[v] = d + c, Y[u] + y
				heapq.heappush(q, (D[v], v))
	return Y


SPOT, FAR, ON_FOOT, MOST = 4, 12000, 25000, 12      # quest spots closer than SPOT hundredths of a map count once; yards; at most so many times as far
ISLES = {1438: 1, 1457: 1}                          # (Travel.lua T.ISLE: no walk joins these to the rest)


def world(size, x, y):
	w, h, c, x0, y0, x1, y1 = size
	return x1 - y / 100 * (x1 - x0), y1 - x / 100 * (y1 - y0)


def flight_points():
	with open(os.path.join(ROOT, 'addon', 'NakisEmber', 'Data', 'Flights.lua'), encoding='utf-8') as fh: text = fh.read()
	return {int(n): (int(m), float(x), float(y)) for n, m, x, y in re.findall(r'\n\t\[(\d+)\] = \{ (\d+), ([\d.]+), ([\d.]+), "', text)}


def quest_spots(maps):
	"""{map: [(x, y)]}: where quests begin and end and what they send you to, one of those that share a spot."""
	seen = {}
	def add(p):
		if p and len(p) > 2 and p[0] in maps: seen.setdefault((p[0], round(p[1] / SPOT), round(p[2] / SPOT)), (p[1], p[2]))
	with open(os.path.join(ROOT, 'questdb', 'data', 'quests.json'), encoding='utf-8') as fh: quests = json.load(fh)
	for _, q in sorted(quests.items(), key=lambda kv: int(kv[0])):
		for p in (q.get('start_pos') or []) + (q.get('end_pos') or []): add(p)
		for o in q.get('objectives') or []:
			for p in (o.get('area') or [])[:3]: add(p)
	out = {}
	for (m, _, _), p in sorted(seen.items()): out.setdefault(m, []).append(p)
	return out


def dungeon_doors():
	with open(os.path.join(ROOT, 'addon', 'NakisEmber', 'Data', 'Dungeons.lua'), encoding='utf-8') as fh:
		return sorted({(int(m), float(x), float(y)) for m, x, y in re.findall(r'door=\{map=(\d+),x=([\d.]+),y=([\d.]+)', fh.read())})


class Walks:
	"""Yards on foot over the ways between places, lifts and the Teldrassil portal too."""
	def __init__(self, at, into):
		self.at, self.out, self.cells = at, [[] for _ in into], {}
		for u, row in enumerate(into):
			for v, c, y in row: self.out[v].append((u, c, y) if c < 2047 else (u, 100, 200))
		for i, (x, y, level) in enumerate(at):
			if level == 0: self.cells.setdefault((int(x // 150), int(y // 150)), []).append(i)

	def near(self, x, y, n=4):
		cx, cy = int(x // 150), int(y // 150)
		all_ = [i for dx in range(-2, 3) for dy in range(-2, 3) for i in self.cells.get((cx + dx, cy + dy), ())]
		return sorted((math.hypot(self.at[i][0] - x, self.at[i][1] - y), i) for i in all_)[:n]

	def start(self, x, y):
		n = self.near(x, y, 1)
		return yards_to(self.out, n[0][1], ON_FOOT) if n else None

	@staticmethod
	def to(Y, near):
		return min((Y[i] / GRID + d for d, i in near if i in Y), default=None)


def letter(ratios):
	ratios.sort()
	r = min(MOST, max(1, ratios[len(ratios) // 2])) if ratios else 1
	return chr(48 + round(8 * math.log2(r)))


def farther(maps, winding, webs):
	"""-> the flight points' and the zones' order, {map: letters} for each"""
	spots, points = quest_spots(maps), flight_points()
	nodes, zones, walk, zone, door = {}, {}, {}, {}, {}
	for c, (at, into) in webs.items():
		W = Walks(at, into)
		mine = {m: [(*p, *world(maps[m], *p)) for p in ps] for m, ps in spots.items() if maps[m][2] == c and m in winding}
		mine = {m: [(*p, W.near(p[2], p[3])) for p in ps] for m, ps in sorted(mine.items())}
		nodes[c] = [n for n, p in sorted(points.items()) if maps[p[0]][2] == c]
		zones[c] = list(mine)
		def times(m, p, x, y, Y):
			s = math.hypot(p[2] - x, p[3] - y)
			if s > FAR or s < 1: return None
			on = W.to(Y, p[4]) if Y else None
			return on / (s * (1 + (winding[m] - 1) * min(1, s / 300))) if on else MOST
		cells = {}
		doors = [(m, (x, y, *world(maps[m], x, y), W.near(*world(maps[m], x, y)))) for m, x, y in dungeon_doors() if m in winding and maps[m][2] == c]
		for n in nodes[c]:
			at_ = points[n]
			x, y = world(maps[at_[0]], at_[1], at_[2])
			Y = W.start(x, y)
			for m, ps in mine.items():
				if ISLES.get(m) != ISLES.get(at_[0]): continue
				for p in ps:
					r = times(m, p, x, y, Y)
					if r: cells.setdefault((m, p[0] >= 50, p[1] >= 50, n), []).append(r); cells.setdefault((m, n), []).append(r)
			for m, p in doors:
				same = ISLES.get(m) == ISLES.get(at_[0])             # (nobody walks to another island: a letter all the same, they are counted)
				door.setdefault((m, p[0], p[1]), []).append(letter([(times(m, p, x, y, Y) or 1) if same else MOST]))
		for m in mine:
			walk[m] = ''.join(letter(cells.get((m, right, low, n)) or cells.get((m, n)) or []) for low in (False, True) for right in (False, True) for n in nodes[c])
		pairs, rng = {}, random.Random(30)
		for a, ps in mine.items():
			for p in rng.sample(ps, min(12, len(ps))):
				Y = W.start(p[2], p[3])
				for m, qs in mine.items():
					if ISLES.get(m) != ISLES.get(a) or m == a: continue
					for q in qs:
						r = times(m, q, p[2], p[3], Y)
						if r: pairs.setdefault((m, a), []).append(r)
		for m in mine: zone[m] = ''.join(letter(pairs.get((m, a)) or []) for a in zones[c])
	return nodes, zones, walk, zone, {k: ''.join(v) for k, v in sorted(door.items())}


def main(out_path=None):
	maps = {int(k): v for k, v in json.load(open(os.path.join(ROOT, 'route', 'map_sizes.json'), encoding='utf-8'))['maps'].items() if len(v) >= 7}
	rng, out, webs = random.Random(20), {}, {}
	for c in (0, 1, 2991):
		at, into = webs[c] = web(Land(c))
		for m, (w, h, mc, x0, y0, x1, y1) in sorted(maps.items()):
			if mc != c or w > 15000: continue                   # a continent's own map is no zone
			# the middle of the map's box only: its corners are often another zone (Felwood's box holds a
			# corner of Winterspring's mountains)
			ax0, ax1, ay0, ay1 = min(x0, x1), max(x0, x1), min(y0, y1), max(y0, y1)
			mx, my = (ax1 - ax0) * 0.2, (ay1 - ay0) * 0.2
			inside = [i for i, p in enumerate(at) if p[2] == 0 and ax0 + mx <= p[0] <= ax1 - mx and ay0 + my <= p[1] <= ay1 - my]
			if len(inside) < 8: continue
			ratios = []
			for _ in range(20):
				goal = rng.choice(inside)
				Y = yards_to(into, goal, HI * 2)
				far = [(math.hypot(at[i][0] - at[goal][0], at[i][1] - at[goal][1]), i) for i in inside if i in Y]
				far = [(d, i) for d, i in far if LO <= d <= HI]
				for d, i in rng.sample(far, min(PAIRS // 10, len(far))): ratios.append(Y[i] / GRID / d)
			if len(ratios) >= LEAST:
				ratios.sort()
				out[m] = round(min(1.5, max(1.0, ratios[len(ratios) // 2])), 2)
	lines = ['-- Made by route/build_winding.py from the ground (addon/NakisRoad_Ground*). Do not edit by hand. How much',
		'-- farther than the straight line a walk in each zone really runs (the median over many walks), for the',
		'-- times the guide adds up without working out each walk: [map] = factor.',
		'local _, NR = ...', 'NR.winding = {']
	row = []
	for m in sorted(out):
		row.append(f'[{m}]={out[m]},')
		if len(row) == 8:
			lines.append('\t' + ' '.join(row))
			row = []
	if row: lines.append('\t' + ' '.join(row))
	lines.append('}')
	nodes, zones, walk, zone, door = farther(maps, out, webs)
	lines += ['-- And how much farther still where a mountain or water is in between, a letter each: 0 = no more than that,',
		'-- eight letters on = twice as far. farNodes, farZones: the order of the letters, a line for each continent.',
		'-- farWalk[map]: from each flight point to the map\'s upper left, upper right, lower left and lower right quarter.',
		'-- farZone[map]: from each other zone. farDoor[map]: { x, y, from each flight point } for a dungeon\'s own door.']
	lines.append('NR.farNodes = { ' + ', '.join('[%d] = ",%s,"' % (c, ','.join(map(str, v))) for c, v in nodes.items()) + ' }')
	lines.append('NR.farZones = { ' + ', '.join('[%d] = ",%s,"' % (c, ','.join(map(str, v))) for c, v in zones.items()) + ' }')
	for name, t in (('farWalk', walk), ('farZone', zone)):
		lines.append('NR.%s = {' % name)
		lines += ['\t[%d] = "%s",' % (m, t[m]) for m in sorted(t)]
		lines.append('}')
	lines.append('NR.farDoor = {')
	for m in sorted({k[0] for k in door}):
		lines.append('\t[%d] = { %s },' % (m, ', '.join('{ %g, %g, "%s" }' % (x, y, v) for (mm, x, y), v in door.items() if mm == m)))
	lines.append('}')
	with open(out_path or OUT, 'w', encoding='utf-8', newline='\n') as fh: fh.write('\n'.join(lines) + '\n')
	vals = sorted(out.values())
	print(f'wrote {out_path or OUT}: {len(out)} zones, median {vals[len(vals) // 2]}, from {vals[0]} to {vals[-1]}')


if __name__ == '__main__':
	main()
