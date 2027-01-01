"""read_walks.py: the roads that walking quest mobs follow (cMaNGOS waypoints), as places on the
mob's own zone map, so the arrow can walk you along them.


Only mobs with one spawn that walk a waypoint path (MovementType 2) and that drop a quest item or
are a quest's target. Up to POINTS places along the path, evenly spread.
Reads questdb/.sources/cmangos (GPL) and questdb/data; writes questdb/data/walks.json.
	python3 questdb/tools/read_walks.py
"""
import gzip
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(ROOT, '..', 'route'))
SQL = os.path.join(ROOT, '.sources', 'cmangos', 'ClassicDB_1_12_1_z2815.sql.gz')
POINTS = 8
NUM = r'-?[\d.]+(?:e-?\d+)?'


def blocks(sql, table):
	key = 'INSERT INTO `%s` VALUES ' % table
	i = sql.find(key)
	while i >= 0:
		e = sql.find(';\n', i)
		yield sql[i + len(key):e]
		i = sql.find(key, e)


def main():
	import build_dungeons as BD
	BD._world_of(1413, 50, 50)          # loads the map boxes
	boxes = BD._BOXES
	data = os.path.join(ROOT, 'data')
	npcs = json.load(open(os.path.join(data, 'npcs.json'), encoding='utf-8'))
	items = json.load(open(os.path.join(data, 'items.json'), encoding='utf-8'))
	quests = json.load(open(os.path.join(data, 'quests.json'), encoding='utf-8'))
	want = set()
	for it in items.values():
		want |= {int(t[4:]) for t in (it.get('sources') or {}) if t.startswith('npc:')}
	for q in quests.values():
		want |= {int(o['target'][4:]) for o in q.get('objectives') or [] if str(o.get('target', '')).startswith('npc:')}
	sql = gzip.open(SQL, 'rt', encoding='utf-8', errors='ignore').read()
	spawns = {}
	for b in blocks(sql, 'creature'):
		for g, ent, mp, x, y, mv in re.findall(r'\((\d+),(\d+),(\d+),\d+,(%s),(%s),%s,%s,\d+,\d+,%s,(\d+)\)' % (NUM, NUM, NUM, NUM, NUM), b):
			spawns.setdefault(int(ent), []).append((int(g), int(mp), float(x), float(y), int(mv)))
	walkers = {e: s[0] for e, s in spawns.items() if e in want and len(s) == 1 and s[0][4] == 2}
	by_guid = {s[0]: e for e, s in walkers.items()}
	paths = {}
	for b in blocks(sql, 'creature_movement'):
		for g, pt, x, y in re.findall(r'\((\d+),(\d+),(%s),(%s),' % (NUM, NUM), b):
			if int(g) in by_guid:
				paths.setdefault(by_guid[int(g)], []).append((int(pt), float(x), float(y)))
	for b in blocks(sql, 'creature_movement_template'):
		for e, _pid, pt, x, y in re.findall(r'\((\d+),(\d+),(\d+),(%s),(%s),' % (NUM, NUM), b):
			if int(e) in walkers and int(e) not in paths or (int(e) in paths and paths[int(e)][0][0] == -1):
				paths.setdefault(int(e), []).append((int(pt), float(x), float(y)))
	out = {}
	for e, path in sorted(paths.items()):
		home = (npcs.get(str(e)) or {}).get('pos') or []
		bx = boxes.get(home[0][0]) if home else None
		if not bx:
			continue
		cont = walkers[e][1]
		if bx[1] != cont:
			continue
		x0, y0, _z0, x1, y1, _z1 = bx[7:13]
		pts = []
		for _, wx, wy in sorted(path):
			mx, my = (y1 - wy) / (y1 - y0) * 100, (x1 - wx) / (x1 - x0) * 100
			if 0 <= mx <= 100 and 0 <= my <= 100:
				pts.append([home[0][0], round(mx, 1), round(my, 1)])
		if len(pts) < 2:
			continue
		step = max(1, len(pts) // POINTS)
		keep = pts[::step][:POINTS]
		out[str(e)] = {'name': npcs[str(e)].get('name'), 'path': keep}
	with open(os.path.join(data, 'walks.json'), 'w', encoding='utf-8', newline='\n') as fh:
		json.dump(out, fh, ensure_ascii=False, indent=0)
		fh.write('\n')
	print(f'{len(out)} walking quest mobs with a path')


if __name__ == '__main__':
	main()
