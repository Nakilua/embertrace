"""Ways in: where the cave mouths, doors and tower feet are, from Shortest Path Forever's walking maps.

Shortest Path Forever 1.61.0 (Cillian Berragan, GPL-3.0-or-later) bakes the walkable ground of the
game's own map files, with the roof or rock over every cell. For each quest spot (giver, hand-in,
objective) that stands under cover we walk to it from open ground all around and keep the place where
the cover begins: that is the way in. The result is a small table, addon/NakisEmber/Data/Ways.lua, with
the spots and their ways in. Nothing of Shortest Path Forever's maps or code is shipped, only the spots
found with them (credited in THIRD_PARTY).

A dungeon's door counts as a spot too (data/dungeons.json), so the way to every entrance is here.

Needs lupa and a copy of the Shortest Path Forever addon (SPF_ROOT).
Run: python3 questdb/tools/build_ways.py
"""
import json, math, os, sys, time

here = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, here)
import read_foreverdb
from spf_router import make

OUT = os.path.join(here, '..', '..', 'addon', 'NakisEmber', 'Data', 'Ways.lua')
GROUP = 40.0      # yards: covered spots this near one another are one place...
FLOOR = 20.0      # ...when they are also within this many yards of height (a cave under a hill is not the hilltop)
SAME = 35.0       # yards: two ways in nearer than this are one
REACH = 300.0     # yards: a way in farther than this from the place it leads to is a path artefact, not a door
MAX_WAYS = 4
STRIP, WIDEST = 1000, 90      # yards: the strips the places are written in, and the widest one may be (Ways.lua W.STRIP, W.WIDEST)


def sites():
	u = read_foreverdb.read(os.path.join(here, '..', '.sources', 'foreverdb'), {'umaa'})['umaa']
	boxes = {}
	for r in u.values():
		boxes.setdefault(r[0], r)
	d = os.path.join(here, '..', 'data')
	q = json.load(open(os.path.join(d, 'quests.json')))
	n = json.load(open(os.path.join(d, 'npcs.json')))
	o = json.load(open(os.path.join(d, 'objects.json')))
	seen = {}

	def add(p):
		m, x, y = p
		b = boxes.get(m)
		if not b or b[1] not in (0, 1):
			return
		x0, y0, z0, x1, y1, z1 = b[7:13]
		wx, wy = x1 - (y / 100) * (x1 - x0), y1 - (x / 100) * (y1 - y0)
		seen[(b[1], round(wx / 8), round(wy / 8))] = (b[1], wx, wy)

	def ent(ref):
		t, i = ref.split(':')
		dd = {'npc': n, 'object': o}.get(t)
		return (dd.get(i) or {}).get('pos') or [] if dd else []
	# a dungeon's door: many of them stand under rock or a roof (Shadowfang Keep, the Stockade, Blackrock
	# Mountain, Maraudon, Ragefire Chasm), so the way to the door is a way in like any other
	for d in (json.load(open(os.path.join(d, 'dungeons.json'))).get('instances') or {}).values():
		for p in d.get('doors') or []:
			add(p)
	for v in q.values():
		for p in (v.get('start_pos') or []) + (v.get('end_pos') or []):
			add(p)
		for r in (v.get('start') or []) + (v.get('end') or []):
			for p in ent(r):
				add(p)
		for ob in v.get('objectives') or []:
			if not isinstance(ob, dict):
				continue
			t = ob.get('target')
			if t:
				for p in ent(t):
					add(p)
			# an item to collect: where players saw it, its map area, and where what drops it stands
			for p in (ob.get('seen') or []) + (ob.get('area') or []):
				add(p)
			for r in ob.get('from') or []:
				for p in ent(r):
					add(p)
	return list(seen.values())


def main():
	t0 = time.time()
	L, ns = make((0, 1))
	L.execute(open(os.path.join(here, 'spf_cells.lua')).read())
	covered_zs, open_near, way_in = L.eval('coveredZs'), L.eval('openNear'), L.eval('wayIn')
	allsites = sites()
	print('quest spots:', len(allsites))
	under = {0: [], 1: []}
	for c, x, y in allsites:
		for z in covered_zs(c, x, y).values():
			under[c].append((x, y, z))
	print('under cover:', {c: len(v) for c, v in under.items()}, '%.0fs' % (time.time() - t0))
	out = {0: [], 1: []}
	stats = {'places': 0, 'no_way': 0}
	for c, pts in under.items():
		left = list(pts)
		while left:
			sx, sy, sz = left.pop(0)
			near = lambda p: math.hypot(p[0] - sx, p[1] - sy) <= GROUP and abs(p[2] - sz) <= FLOOR
			grp = [(sx, sy, sz)] + [p for p in left if near(p)]
			left = [p for p in left if not near(p)]
			cx = sum(p[0] for p in grp) / len(grp)
			cy = sum(p[1] for p in grp) / len(grp)
			r = max(math.hypot(p[0] - cx, p[1] - cy) for p in grp) + 12
			zs = sorted(p[2] for p in grp)
			ways = []
			for ring in (r + 70, r + 150):
				for k in range(8):
					a = k * math.pi / 4
					o = open_near(c, cx + ring * math.cos(a), cy + ring * math.sin(a), 40)
					if not o:
						continue
					ox, oy, oz = o
					tgt = min(grp, key=lambda p: math.hypot(p[0] - ox, p[1] - oy))
					res = way_in(c, ox, oy, oz, tgt[0], tgt[1], tgt[2])
					if not res or res[0] is None:
						continue
					mx, my, mz = res[0], res[1], res[2]
					if math.hypot(mx - cx, my - cy) > r + REACH:
						continue
					if all(math.hypot(mx - w[0], my - w[1]) > SAME for w in ways):
						ways.append((mx, my, mz))
				if ways:
					break
			stats['places'] += 1
			if not ways:
				stats['no_way'] += 1
				continue
			ways.sort(key=lambda w: math.hypot(w[0] - cx, w[1] - cy))
			out[c].append((cx, cy, r, zs[len(zs) // 2], ways[:MAX_WAYS]))
	print(stats, 'in %.0fs' % (time.time() - t0))
	write({c: [[round(v) for v in [cx, cy, r, z] + [v for w in ways for v in w]] for cx, cy, r, z, ways in sorted(out[c])] for c in (0, 1)})
	print('wrote', OUT, os.path.getsize(OUT), 'bytes')


def write(rows):
	"""{ continent: [[x, y, radius, height, mouthX, mouthY, mouthHeight, ...], ...] } -> Data/Ways.lua, as text: a
	table for each of the 2,600 places held 530 KB from the login on, and the arrow only ever needs the few near you."""
	lines = ['-- Made by questdb/tools/build_ways.py from the walking maps of Shortest Path Forever (Cillian Berragan,',
		'-- GPL-3.0-or-later). Do not edit by hand. [continent] = { [x / 1000 yards] = "place;place;..." }, a place being',
		'-- x,y,radius,height,mouthX,mouthY,mouthHeight,... in the game\'s world coordinates: somewhere under cover and the',
		'-- open spots where its cover begins. Ways.lua reads the strips around the spot it is asked about.',
		'local _, NR = ...', 'NR.wayData = {']
	for c in sorted(rows):
		strips = {}
		for p in rows[c]:
			assert p[2] <= WIDEST, p
			strips.setdefault(p[0] // STRIP, []).append(','.join('%d' % v for v in p))
		lines.append('\t[%d] = {' % c)
		lines += ['\t\t[%d] = "%s",' % (k, ';'.join(v)) for k, v in sorted(strips.items())]
		lines.append('\t},')
	lines.append('}')
	open(OUT, 'w', encoding='utf-8', newline='\n').write('\n'.join(lines) + '\n')


if __name__ == '__main__':
	main()
