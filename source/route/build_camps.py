"""build_camps.py: good places to fight for XP, for the notes that say nothing is open until a level.

  python route/build_camps.py            # writes addon/NakisEmber/Data/Camps.lua
  python route/build_camps.py --check    # says whether the file is up to date, writes nothing

A camp is the place of a quest's own work on one of our routes (so your side may fight there): a foe
that is no elite, with MANY or more of its kind standing in that zone (questdb/data/npcs.json, with
its levels). One line per foe and zone, packed as text: read only when a note asks (Guide.lua G.gapSpot).
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import ledger   # noqa: E402

MANY = 8        # fewer of them and you would wait for them to come back
NEAR = 14       # map per cent: the others of its kind that count as the same camp
OUT = os.path.join(ROOT, 'addon', 'NakisEmber', 'Data', 'Camps.lua')


def load(name):
	d = json.load(open(os.path.join(ROOT, 'questdb', 'data', name), encoding='utf-8'))
	return {x['id']: x for x in (d if isinstance(d, list) else d.values())}


def plain(s):
	return re.sub(r'[^a-z]', '', s.lower())


def camps():
	npcs, quests = load('npcs.json'), load('quests.json')
	out = {}
	for key, route in ledger.load_routes().items():
		for s in route['steps']:
			if s.get('k') != 'do' or not s.get('pos') or s.get('work') not in ('kill', 'collect') or s.get('elite') or s.get('danger') or s.get('cls'):
				continue
			q = quests.get(s['q']) or {}
			ids = set()
			for o in (q.get('objectives') or []):
				t = str(o.get('target') or '')
				if t.startswith('npc:') and o.get('log', 'monster') == 'monster':
					ids.add(int(t[4:]))
			for o in (q.get('recorded_objectives') or []):
				ids.update(int(t[4:]) for t in o.get('from') or [] if t.startswith('npc:'))
			m, x, y = s['pos'][0], s['pos'][1], s['pos'][2]
			words = plain(s.get('text') or '')
			best = None
			for i in ids:
				n = npcs.get(i)
				if not n or n.get('rank') or not n.get('level') or not n.get('name'):
					continue
				near = sum(1 for p in n.get('pos') or [] if p[0] == m and abs(p[1] - x) < NEAR and abs(p[2] - y) < NEAR)
				if near < MANY:
					continue
				lv = [int(v) for v in re.findall(r'\d+', str(n['level']))]
				if not lv or max(lv) > 60:
					continue
				rank = (plain(n['name']) in words, near)
				if best is None or rank > best[0]:
					best = (rank, n['name'], round(sum(lv) / len(lv)))
			if best:
				_, name, lv = best
				c = out.setdefault((m, name), {'pos': (x, y), 'lv': lv, 'side': set()})
				c['side'].update('AH' if route['faction'] == 'B' else route['faction'])
	return out


def render(c):
	lines = []
	for (m, name), v in sorted(c.items(), key=lambda e: (e[0][0], e[1]['lv'], e[0][1])):
		side = 'B' if len(v['side']) == 2 else next(iter(v['side']))
		lines.append(f"{side},{v['lv']},{m},{v['pos'][0]:g},{v['pos'][1]:g},{name}")
	return ('-- Made by route/build_camps.py: do not edit by hand.\n'
	        '-- Foes worth fighting for XP: side, level, map, x, y, name. One text, read only when it is asked for.\n'
	        'local _, NR = ...\nNR.camps = [[\n' + '\n'.join(lines) + '\n]]\n'), len(lines)


if __name__ == '__main__':
	text, n = render(camps())
	old = open(OUT, encoding='utf-8').read() if os.path.exists(OUT) else ''
	if '--check' in sys.argv:
		print(f'{n} camps, ' + ('up to date' if old == text else 'OUT OF DATE: run build_camps.py'))
		sys.exit(old != text)
	open(OUT, 'w', encoding='utf-8', newline='\n').write(text)
	print(f'{n} camps, {len(text)} bytes')
