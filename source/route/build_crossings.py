#!/usr/bin/env python3
"""Crossings: the boats, zeppelins and the tram between the lands.


Each end used to be read off the people who stand near it, and some of those piers were the
wrong ones. Now every end is the dock the game itself stops the ship at, with the dry spot to board from:
Shortest Path Forever's Data/Routes.lua and Data/Portals.lua (Cillian Berragan, GPL-3.0-or-later; credited in
THIRD_PARTY), which read them, and the timetables, from the client's own tables. The numbers used here are
copied below, so nothing else is needed to build the file.

Writes addon/NakisEmber/Data/Crossings.lua, one row each way.

	python3 route/build_crossings.py            write the file
	python3 route/build_crossings.py --check    exit 1 when the file on disk is stale
"""
import argparse
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', 'addon', 'NakisEmber', 'Data', 'Crossings.lua')
SIZES = os.path.join(HERE, 'map_sizes.json')

# dock: (zone map it is told on, world x, world y of the spot to board from, its place's name)
DOCKS = {
	1: (1413, -999.0, -3832.8, 'Ratchet'),
	2: (1434, -14276.6, 569.2, 'Booty Bay'),
	3: (1434, -12452.0, 220.0, "Grom'gol"),          # (this ship hangs seventeen yards off its tower: the floor nearest to it)
	4: (1411, 1360.9, -4631.3, 'Orgrimmar'),
	5: (1437, -3896.5, -593.0, 'Menethil Harbor'),
	6: (1445, -4008.0, -4732.3, 'Theramore'),
	7: (1438, 8545.3, 1022.9, "Rut'theran Village"),
	8: (1439, 6587.1, 768.2, 'Auberdine'),
	9: (1437, -3721.4, -577.1, 'Menethil Harbor'),
	10: (1439, 6419.9, 823.9, 'Auberdine'),
	11: (1434, -12406.9, 211.8, "Grom'gol"),
	12: (1420, 2062.6, 235.3, 'Undercity'),
	13: (1411, 1318.1, -4658.0, 'Orgrimmar'),
	14: (1420, 2062.4, 293.0, 'Undercity'),
	15: (1444, -4207.0, 3283.6, 'Feathermoon Stronghold'),
	16: (1444, -4350.2, 2431.8, 'the Forgotten Coast'),
	17: (1424, -1086.6, -553.2, 'Southshore'),
	18: (1446, -6929.4, -4939.3, 'Steamwheedle Port'),
	19: (2548, -8226.9, -5791.0, 'Riverglades'),
	20: (1416, 537.3, 425.9, 'Alterac'),
	21: (2521, 1858.7, 569.2, 'Zephras Isle'),
	22: (1412, -792.0, 370.1, 'Mulgore'),
	23: (2521, 1962.2, 1014.9, 'Zephras Isle'),
	24: (1439, 6539.3, 935.3, 'Auberdine'),
	25: (1453, -8656.7, 1333.3, 'Stormwind'),
}
# (side, kind, round trip in ms, stops: (dock, arrives, leaves) in ms)
ROUTES = [
	('Both', 'boat', 350818, [(1, 66861, 126887), (2, 233741, 293768)]),
	('Horde', 'zeppelin', 303463, [(3, 38573, 98603), (4, 203559, 263589)]),
	('Alliance', 'boat', 329313, [(5, 54297, 114325), (6, 217967, 277995)]),
	('Alliance', 'boat', 316251, [(7, 42039, 102080), (8, 206368, 266410)]),
	('Alliance', 'boat', 295579, [(9, 43526, 103544), (10, 199629, 259647)]),
	('Horde', 'zeppelin', 333044, [(11, 53810, 113840), (12, 230877, 290907)]),
	('Horde', 'zeppelin', 356284, [(13, 49775, 109793), (14, 240706, 300725)]),
	('Alliance', 'boat', 317038, [(15, 287026, 30012), (16, 90127, 150150)]),
	('Alliance', 'boat', 486183, [(9, 43533, 103560), (17, 245612, 305639), (10, 390219, 450246)]),
	('Both', 'boat', 271107, [(18, 37915, 97942), (19, 174425, 234452)]),
	('Alliance', 'zeppelin', 358693, [(20, 85107, 145134), (21, 252651, 312678)]),
	('Horde', 'zeppelin', 352332, [(22, 78417, 138444), (23, 222131, 282157)]),
	('Alliance', 'boat', 247096, [(24, 34804, 94831), (25, 162089, 222116)]),
]
TRAM = ('Alliance', 'tram', (1453, -8346.5, 514.0, 'Stormwind'), (1455, -4840.3, -1330.5, 'Ironforge'), 150)      # a train is in more often than not, and the ride is about a minute


def trips():
	"""[(side, kind, from dock, to dock, seconds: the wait for the ship on the average, and the ride)]"""
	best = {}
	for side, kind, period, stops in ROUTES:
		for i, (a, _, leaves) in enumerate(stops):
			for j, (b, arrives, _) in enumerate(stops):
				if i == j:
					continue
				ride = (arrives - leaves) % period
				away = period - (leaves - stops[i][1]) % period       # the ship lies in for the rest of the round
				secs = round((away * away / 2 / period + ride) / 1000)
				k = (side, DOCKS[a][3], DOCKS[b][3])
				if k not in best or secs < best[k][4]:
					best[k] = (side, kind, DOCKS[a], DOCKS[b], secs)
	out = list(best.values())
	side, kind, a, b, secs = TRAM
	return out + [(side, kind, a, b, secs), (side, kind, b, a, secs)]


def build():
	with open(SIZES, encoding='utf-8') as fh:
		maps = json.load(fh)['maps']

	def at(d):
		_, _, c, x0, y0, x1, y1 = maps[str(d[0])][:7]
		return c, '{ %d, %.2f, %.2f }' % (d[0], (y1 - d[2]) / (y1 - y0) * 100, (x1 - d[1]) / (x1 - x0) * 100)
	rows = []
	for side, kind, a, b, secs in trips():
		(ca, pa), (cb, pb) = at(a), at(b)
		name = b[3].replace('"', '\\"')
		rows.append('\t{ side = "%s", kind = "%s", at = %s, land = %s, to = "%s", name = "%s to %s", secs = %d, dock = true%s },'
			% (side, kind, pa, pb, name, kind, name, secs, ', same = true' if ca == cb and 1438 not in (a[0], b[0]) else ''))
	return ('-- Made by route/build_crossings.py from the client\'s own docks and timetables, as read by Shortest Path Forever\n'
		'-- (Cillian Berragan, GPL-3.0-or-later; see THIRD_PARTY.md). Do not edit by hand.\n'
		'-- { side, kind, at = where you board { map, x, y }, land = where you get off, to, name, secs = wait and ride,\n'
		'--   dock = the game\'s own pier, same = both ends on one land (a ride that only saves the walk) }\n'
		'local _, NR = ...\nNR.crossings = {\n' + '\n'.join(rows) + '\n}\n')


def main():
	ap = argparse.ArgumentParser()
	ap.add_argument('--check', action='store_true')
	a = ap.parse_args()
	text = build()
	if a.check:
		old = open(OUT, encoding='utf-8').read() if os.path.exists(OUT) else ''
		if old != text:
			print('Crossings.lua is stale: run python3 route/build_crossings.py')
			return 1
		return 0
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write(text)
	print('wrote %s: %d crossings' % (os.path.relpath(OUT), len(trips())))
	return 0


if __name__ == '__main__':
	sys.exit(main())
