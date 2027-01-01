"""map_sizes.py: write route/map_sizes.json, the size and place in the world of each map a road uses.

  python route/map_sizes.py

Each map is [yards across, yards down, continent, world x0, world y0, world x1, world y1], from the
client's map boxes (UiMapAssignment, forever-db umaa). A spot (x, y) on a map, in 0-100, stands in
the world at x1 - y/100 * (x1 - x0), y1 - x/100 * (y1 - y0) (route/build_dungeons.py _world_of), so
two spots on maps of one continent (Darnassus and Teldrassil, Stormwind and Elwynn) are a real
number of yards apart. route/build_route.py and route/flow.py read it.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(REPO, 'questdb', 'tools'))
sys.path.insert(0, HERE)
FILE = os.path.join(HERE, 'map_sizes.json')
ABOUT = ('yards across (x) and down (y) of each map the roads use, its continent, and its box in '
         'world yards (x0, y0, x1, y1); from the client UiMapAssignment rows in ForeverDB (umaa). '
         'route/map_sizes.py writes it; route/build_route.py and route/flow.py read it.')


def boxes():
	import read_foreverdb
	u = read_foreverdb.read(os.path.join(REPO, 'questdb', '.sources', 'foreverdb'), {'umaa'})['umaa']
	out = {}
	for r in u.values():
		out.setdefault(r[0], r)
	return out


def used_maps():
	"""Every map a road step stands on, and each zone's own map and hub maps."""
	import ledger as L
	import build_route as B
	maps = {int(s['pos'][0]) for r in L.load_routes().values() for s in r['steps'] if s.get('pos')}
	for z in B.ZONES.values():
		if z.get('map'):
			maps.add(int(z['map']))
		maps |= {int(h['map']) for h in z.get('hubs') or []}
	if os.path.exists(FILE):
		with open(FILE, encoding='utf-8') as fh:
			maps |= {int(k) for k in json.load(fh)['maps']}
	return maps


def main():
	b = boxes()
	out = {}
	for m in sorted(used_maps()):
		r = b.get(m)
		if not r:
			continue
		x0, y0, _z0, x1, y1, _z1 = r[7:13]
		out[str(m)] = [round(y1 - y0, 1), round(x1 - x0, 1), r[1], round(x0, 2), round(y0, 2), round(x1, 2), round(y1, 2)]
	with open(FILE, 'w', encoding='utf-8', newline='\n') as fh:
		json.dump({'about': ABOUT, 'maps': out}, fh, indent=0)
		fh.write('\n')
	print(f'{len(out)} maps')


def world(size, x, y):
	"""A spot on a map with this map_sizes.json row -> (continent, world x, world y), or None."""
	if not size or len(size) < 7:
		return None
	cont, x0, y0, x1, y1 = size[2:7]
	return cont, x1 - y / 100 * (x1 - x0), y1 - x / 100 * (y1 - y0)


if __name__ == '__main__':
	main()
