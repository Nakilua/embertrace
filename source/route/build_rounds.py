#!/usr/bin/env python3
"""Rounds: pickups that can be at one of several places.


Every route's pickups are swept. One that starts from an item a mob drops or a thing holds, or
from a thing you click, is given every place its source can be on the step's map, when there
are 2 to MOST of them and they are far enough apart to matter. The arrow then walks you round
them (addon/NakisEmber/Rounds.lua). Kill steps need no table: the spawn data answers at run time.

Reads the routes as built and questdb/data; writes addon/NakisEmber/Data/Rounds.lua. Run after
build_route.py (it changes no route).

	python3 route/build_rounds.py            write the file
	python3 route/build_rounds.py --check    exit 1 when the file on disk is stale
	python3 route/build_rounds.py -v         list every round
"""
import argparse
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import flow as F      # noqa: E402
import ledger as L    # noqa: E402

MOST = 12         # more places than this is a field, not a round
SAME = 1.0        # map units: places closer than this are one place
APART = 80        # yards: a round needs two places at least this far apart
QDATA = os.path.join(HERE, '..', 'questdb', 'data')
OUT = os.path.join(L.ROOT, 'addon', 'NakisEmber', 'Data', 'Rounds.lua')


def load(name):
	with open(os.path.join(QDATA, name), encoding='utf-8') as fh:
		return {int(k): v for k, v in json.load(fh).items()}


def walks():
	"""questdb/data/walks.json (questdb/tools/read_walks.py): a walking mob's road, as places."""
	p = os.path.join(QDATA, 'walks.json')
	if not os.path.exists(p):
		return {}
	with open(p, encoding='utf-8') as fh:
		return {int(k): v['path'] for k, v in json.load(fh).items()}


def places(rec, mapid, walk=None):
	"""Its spawns on that map; a mob with one spawn that walks a road gives places along it instead.
"""
	if walk and len([p for p in (rec or {}).get('pos') or [] if p[0] == mapid]) < 2:
		got = [(round(p[1], 1), round(p[2], 1)) for p in walk if p[0] == mapid]
		if len(got) >= 2:
			return got
	out = []
	for p in (rec or {}).get('pos') or []:
		if p[0] == mapid and not any(abs(p[1] - o[0]) < SAME and abs(p[2] - o[1]) < SAME for o in out):
			out.append((round(p[1], 1), round(p[2], 1)))
	return out


def sweep():
	quests, items, npcs, objects = load('quests.json'), load('items.json'), load('npcs.json'), load('objects.json')
	sizes = F.map_sizes()
	walk = walks()
	rounds, rows = {}, []
	for key, r in sorted(L.load_routes().items()):
		for s in r.get('steps') or []:
			if not isinstance(s, dict) or s.get('k') != 'accept' or not s.get('pos') or not (s.get('use') or s.get('obj')):
				continue
			q, mapid = s['q'], s['pos'][0]
			srcs = []
			if s.get('use'):
				srcs = list(((items.get(s['use']) or {}).get('sources') or {}))
			else:
				# (a poster hangs where it hangs: the arrow stays at the one the route names)
				srcs = [t for t in (quests.get(q) or {}).get('start') or [] if t.startswith('object:')
				        and not re.match('wanted', (objects.get(int(t[7:])) or {}).get('name') or '', re.I)]
			pts = []
			for src in srcs:
				kind, _, i = src.partition(':')
				if i.isdigit():
					for p in places((npcs if kind == 'npc' else objects).get(int(i)), mapid, walk.get(int(i)) if kind == 'npc' else None):
						if not any(abs(p[0] - o[0]) < SAME and abs(p[1] - o[1]) < SAME for o in pts):
							pts.append(p)
			if not (2 <= len(pts) <= MOST):
				continue
			size = sizes.get(mapid)
			w, h = (size[0], size[1]) if size else (0, 0)
			far = max(((a[0] - b[0]) * w / 100) ** 2 + ((a[1] - b[1]) * h / 100) ** 2 for a in pts for b in pts) ** 0.5 if w else APART
			if far < APART:
				continue
			val = '%d:%s' % (mapid, ';'.join('%g,%g' % p for p in pts))
			if rounds.get(q, val) != val:
				continue                         # two maps for one quest: the first road's wins
			if q not in rounds:
				rows.append((q, (quests.get(q) or {}).get('name', '?'), key, len(pts), round(far)))
			rounds[q] = val
	return rounds, rows


def sweep_walkers():
	"""Kill steps whose one named foe walks a road and has a single spawn: the arrow walks the road.
	[quest] = "npc@map:x,y;..." (the spawn data already answers for foes with several spawns)."""
	quests, npcs = load('quests.json'), load('npcs.json')
	walk = walks()
	out = {}
	for key, r in sorted(L.load_routes().items()):
		for s in r.get('steps') or []:
			if not isinstance(s, dict) or s.get('k') != 'do' or not s.get('pos') or s.get('work') != 'kill':
				continue
			q, mapid = s['q'], s['pos'][0]
			for o in (quests.get(q) or {}).get('objectives') or []:
				t = str(o.get('target', ''))
				if not t.startswith('npc:'):
					continue
				n = int(t[4:])
				if n in walk and (npcs.get(n) or {}).get('name', '~') in s.get('text', ''):
					pts = places(npcs.get(n), mapid, walk[n])
					if len(pts) >= 2 and q not in out:
						out[q] = '%d@%d:%s' % (n, mapid, ';'.join('%g,%g' % p for p in pts))
	# an item nothing drops that you are handed by someone found at a few places, seen by players;
	# one group
	# per such step, the addon picks the group around the step's own place
	items = load('items.json')
	groups = {}
	for key, r in sorted(L.load_routes().items()):
		for s in r.get('steps') or []:
			if not isinstance(s, dict) or s.get('k') != 'do' or not s.get('pos'):
				continue
			q, mapid = s['q'], s['pos'][0]
			for o in (quests.get(q) or {}).get('objectives') or []:
				t = str(o.get('target', ''))
				if not t.startswith('item:') or (items.get(int(t[5:])) or {}).get('sources'):
					continue
				name = (items.get(int(t[5:])) or {}).get('name') or '~'
				pts = []
				for p in o.get('seen') or []:
					if p[0] == mapid and not any(abs(p[1] - a) < SAME and abs(p[2] - b) < SAME for a, b in pts):
						pts.append((round(p[1], 1), round(p[2], 1)))
				if name in s.get('text', '') and 2 <= len(pts) <= MOST:
					g = '0@%d:%s' % (mapid, ';'.join('%g,%g' % p for p in pts))
					if g not in groups.setdefault(q, []):
						groups[q].append(g)
	for q, gs in groups.items():
		out[q] = '|'.join(([out[q]] if q in out else []) + gs)
	return out


def text(rounds, walkers=None):
	lines = ['-- Made by route/build_rounds.py from the routes and questdb. Do not edit by hand.',
	         '-- A pickup that can be at one of several places: [quest] = "map:x,y;x,y;..." (0-100 map units).',
	         'local _, NR = ...', 'NR.rounds = {']
	lines += ['\t[%d] = "%s",' % (q, v) for q, v in sorted(rounds.items())]
	lines += ['}']
	lines += ['-- A foe with one spawn who walks a road: [quest] = "npc@map:x,y;..." (questdb/tools/read_walks.py).',
	          'NR.walkRounds = {']
	lines += ['\t[%d] = "%s",' % (q, v) for q, v in sorted((walkers or {}).items())]
	lines += ['}', '']
	return '\n'.join(lines)


def main():
	ap = argparse.ArgumentParser()
	ap.add_argument('--check', action='store_true')
	ap.add_argument('-v', action='store_true')
	a = ap.parse_args()
	rounds, rows = sweep()
	walkers = sweep_walkers()
	out = text(rounds, walkers)
	if a.v:
		for q, name, key, n, far in rows:
			print(f'{q:6d} {name[:40]:40s} {key:28s} {n:2d} places, {far} yd apart')
	print(f'{len(rounds)} pickups with a round, {len(walkers)} kills of a walker')
	if a.check:
		with open(OUT, encoding='utf-8') as fh:
			return 0 if fh.read() == out else 1
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write(out)
	return 0


if __name__ == '__main__':
	sys.exit(main())
