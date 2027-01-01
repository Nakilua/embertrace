"""Guarded towns of each side, for the card's quiet "enemy town ahead" line.

  python3 questdb/tools/build_towns.py

Our own data only (npcs.json, quests.json, flightpaths.json): quest givers, innkeepers and flight
masters of one side that stand together (4 or more within 90 yards of one another) make a town;
its name comes from the flight path beside it or the small table below, and a cluster with no
name is left out (a lone camp must never raise a false alarm). Capitals and neutral towns
(their people are both sides') stay out. Map boxes from the client, as build_gate_seeds.py reads them.
Writes addon/NakisEmber/Data/Towns.lua: NR.towns = "map,x,y,r,side,name;..." (x, y on the zone
map 0-100, r in yards, side = who owns it).
"""
import json, math, os, sys
here = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, here)
from build_gate_seeds import boxes, to_world

DATA = os.path.join(here, '..', 'data')
OUT = os.path.join(here, '..', '..', 'addon', 'NakisEmber', 'Data', 'Towns.lua')
CAPITALS = {1453, 1454, 1455, 1456, 1457, 1458, 1947, 1954}
SKIP_MAPS = {1451}        # Silithus: Cenarion Hold's war-effort people are both sides' guests
LINK, MIN_PEOPLE, NAME_REACH = 90.0, 4, 400.0
# towns with no flight master of their own (map, x, y, name); the nearest cluster within 6 map units takes it
NAMED = [(1411, 52.5, 42.5, 'Razor Hill'), (1411, 56.0, 74.5, "Sen'jin Village"), (1412, 46.5, 62.0, 'Bloodhoof Village'),
         (1420, 61.0, 52.0, 'Brill'), (1426, 47.0, 52.0, 'Kharanos'), (1429, 43.5, 65.5, 'Goldshire'),
         (1438, 56.0, 59.0, 'Dolanaar')]


def main():
	npcs = json.load(open(os.path.join(DATA, 'npcs.json')))
	quests = json.load(open(os.path.join(DATA, 'quests.json')))
	fp = json.load(open(os.path.join(DATA, 'flightpaths.json')))
	bx = boxes()
	people = {k for k, v in npcs.items() if (v.get('name') or '').startswith('Innkeeper')}
	for v in quests.values():
		if not v.get('set_aside'):
			people |= {t[4:] for t in (v.get('start') or []) + (v.get('end') or []) if t.startswith('npc:')}
	for f in fp.values():
		people |= {str(n) for n in f.get('npcs') or []}
	pts = {}
	for k in people:
		v = npcs.get(k)
		if not v or v.get('faction') not in ('A', 'H') or len(v.get('pos') or []) > 3:
			continue
		for m, x, y in v['pos']:
			if m not in CAPITALS and m not in SKIP_MAPS and m in bx:
				pts.setdefault((m, v['faction']), []).append((to_world(bx[m], x, y), x, y))
	flights = {}
	for f in fp.values():
		for m, x, y in f.get('pos') or []:
			if m in bx and f.get('faction') in ('A', 'H'):
				flights.setdefault((m, f['faction']), []).append((to_world(bx[m], x, y), f['name'].split(',')[0]))
	towns = {}
	for (m, side), ps in sorted(pts.items()):
		left = list(range(len(ps)))
		while left:
			grp, todo = [], [left.pop()]
			while todo:
				i = todo.pop(); grp.append(i)
				near = [j for j in left if math.dist(ps[i][0], ps[j][0]) <= LINK]
				for j in near: left.remove(j)
				todo += near
			if len(grp) < MIN_PEOPLE:
				continue
			w = [ps[i][0] for i in grp]
			c = (sum(p[0] for p in w) / len(w), sum(p[1] for p in w) / len(w))
			x, y = sum(ps[i][1] for i in grp) / len(grp), sum(ps[i][2] for i in grp) / len(grp)
			near = sorted((math.dist(c, p), n) for p, n in flights.get((m, side), []))
			name = near[0][1] if near and near[0][0] <= NAME_REACH else None
			if not name:
				hand = sorted((math.hypot(x - hx, y - hy), n) for hm, hx, hy, n in NAMED if hm == m)
				name = hand[0][1] if hand and hand[0][0] <= 6 else None
			if name:
				towns.setdefault((m, side, name), []).extend(w)
	rows = []
	for (m, side, name), w in sorted(towns.items()):
		c = (sum(p[0] for p in w) / len(w), sum(p[1] for p in w) / len(w))
		r = max(100, int(round((max(math.dist(c, p) for p in w) + 60) / 20.0)) * 20)
		x0, y0, _, x1, y1, _ = bx[m][7:13]
		x, y = (y1 - c[1]) / (y1 - y0) * 100, (x1 - c[0]) / (x1 - x0) * 100
		rows.append('%d,%d,%d,%d,%s,%s' % (m, round(x), round(y), r, side, name))
	body = ';'.join(rows)
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('-- Guarded towns of each side: map,x,y,radius in yards,owner,name; (questdb/tools/build_towns.py, our own data)\n')
		fh.write('local _, NR = ...\nNR.towns = "%s"\n' % body.replace('"', '\\"'))
	print('%d towns, %d bytes' % (len(rows), os.path.getsize(OUT)))


if __name__ == '__main__':
	main()
