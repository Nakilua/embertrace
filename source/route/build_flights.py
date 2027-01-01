"""build_flights.py: write the flight network for the addon.

  python route/build_flights.py

Reads questdb/data/flightpaths.json (ATT places + client routes and fares), plus the
seconds each path really flies from questdb/client/tables.json (client_tables.py, from the
game's own flight lines), and writes addon/NakisEmber/Data/Flights.lua. Points the client gives no routes for are left out:
the addon only plans flights it can be sure exist.
"""
import json
import os

# a flight point only one class is offered: the class by the number the sources use -> the game's own word for it
CLASS = {11: 'DRUID'}

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)


def lua_str(s):
	return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'


def main():
	with open(os.path.join(ROOT, 'questdb', 'data', 'flightpaths.json'), encoding='utf-8') as fh:
		fps = json.load(fh)
	keep = {}
	for k, f in fps.items():
		if f.get('removed') or not f.get('pos') or not f.get('name'):
			continue
		keep[int(k)] = f
	secs = {}
	tables = os.path.join(ROOT, 'questdb', 'client', 'tables.json')
	if os.path.exists(tables):
		with open(tables, encoding='utf-8') as fh:
			for k, f in json.load(fh).get('flightpaths', {}).items():
				secs[int(k)] = {int(t): s for t, s in (f.get('secs') or {}).items()}
	else:
		print('no questdb/client/tables.json: the flights get no times (run questdb/tools/client_tables.py first)')
	links = {i: {int(t): c for t, c in (f.get('to') or {}).items() if int(t) in keep} for i, f in keep.items()}
	# a route either way is a route: the client lists some only from one end. Not from a point of one class
	# only: the druids of Nighthaven fly to Thunder Bluff and Rut'theran Village and nobody flies them back.
	for i, to in list(links.items()):
		for t, c in to.items():
			if not keep[i].get('classes'):
				links[t].setdefault(i, c)
	lines = ['-- Made by route/build_flights.py from questdb. Do not edit by hand.',
	         '-- [node] = { map, x, y, faction, name, to = { [node] = fare in copper } }; class = "DRUID": only that class is flown',
	         'local _, NR = ...', 'NR.flights = {']
	n, air = 0, []
	for i in sorted(keep):
		if not links[i]:
			continue
		f = keep[i]
		m, x, y = f['pos'][0]
		to = ', '.join(f'[{t}] = {c}' for t, c in sorted(links[i].items()))
		air += [f'{i}>{t}:{s}' for t, s in sorted(secs.get(i, {}).items()) if t in links[i]]
		own = ''
		if f.get('classes'):
			own = ', class = ' + lua_str(CLASS[f['classes'][0]])
		lines.append(f'\t[{i}] = {{ {m}, {x}, {y}, {lua_str(f.get("faction") or "B")}, {lua_str(f["name"])}, to = {{ {to} }}{own} }},')
		n += 1
	lines.append('}')
	# seconds in the air on each path, from the game's own flight lines: one string
	# ",from>to:secs," read with a match when a flight is timed, so no table is held. It
	# names the network it belongs to: a stand-in network (tests) must not read its seconds.
	lines.append('NR.flightAir = "' + (',' + ','.join(air) + ',' if air else '') + '"')
	lines.append('NR.flightAirOf = NR.flights')
	path = os.path.join(ROOT, 'addon', 'NakisEmber', 'Data', 'Flights.lua')
	with open(path, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('\n'.join(lines) + '\n')
	print(f'{n} flight points with routes, of {len(fps)}')


if __name__ == '__main__':
	main()
