"""build_prof_trainers.py: where profession trainers stand, for the card's foot line (Shop.lua).

  python route/build_prof_trainers.py            everything
  python route/build_prof_trainers.py --ranks    only how far each one teaches

Writes addon/NakisEmber/Data/ProfTrainers.lua and route/out/prof_trainers.json.
Each also says how far they can teach (75, 150, 225 or 300), so the card never sends you to someone who can't
train your next rank: what players' trainer windows showed (EG Link), else their 2004 title (classic-db).
Who trains what: Shortest Path Forever's ProfessionTrainers (GPL-3.0-or-later; npc -> skill line).
Where they stand: our own npcs.json first, then EG Link positions (CC BY 4.0), then classic-db
spawns (GPL-3.0) laid onto the client's map boxes. Which side: the NPC's faction, from the
client's FactionTemplate. Same method as build_class_training.py, whose readers it uses.
"""
import glob
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_class_training as C            # noqa: E402

ROOT, QDB, SRC = C.ROOT, C.QDB, C.SRC
OUT = os.path.join(ROOT, 'addon', 'NakisEmber', 'Data', 'ProfTrainers.lua')
REPORT = os.path.join(HERE, 'out', 'prof_trainers.json')
LINES = {164: 'Blacksmithing', 165: 'Leatherworking', 171: 'Alchemy', 182: 'Herbalism', 185: 'Cooking', 186: 'Mining',
         197: 'Tailoring', 202: 'Engineering', 333: 'Enchanting', 356: 'Fishing', 393: 'Skinning', 129: 'First Aid', 633: 'Lockpicking'}


GATHER, SECOND = {182, 186, 393}, {185, 129, 356}
RANK = {'Apprentice': 75, 'Journeyman': 150, 'Expert': 225, 'Artisan': 300}
# A 2004 title names the rank above what its owner teaches: a Journeyman Alchemist takes you to 75, a Master to 300.
TITLE = {'Journeyman': 75, 'Expert': 150, 'Artisan': 225, 'Master': 300}
# Seen since, or (Annora) standing inside a dungeon: her place is its door.
EXTRA = {259585: 171, 11073: 333}
DOOR = {11073: ([1418, 44.2, 12.2], 'Uldaman')}
FAR = {2482}                                   # Mount Hyjal: a level 60 place, no stop on the way up
# Our creature list has no side for them, and no side reads as "both": they stand in the dwarves' and the night elves' own
# starting valleys (the Horde was sent to Coldridge Valley to learn Skinning).
SIDES = {267335: 'A', 267336: 'A', 267337: 'A', 267338: 'A'}


def every_window():
	"""EG Link's trainer windows of every build, the names of what each trainer listed: {npc: {name}}"""
	out = {}
	for path in sorted(glob.glob(os.path.join(SRC, 'eglink', 'data', 'wowf', '*', 'trainers.json'))):
		for e, t in json.load(open(path, encoding='utf-8'))['trainers'].items():
			out.setdefault(int(e), set()).update(s.get('name', '') for s in (t.get('services') or {}).values())
	return out


def top_rank(e, line, seen_names, ct):
	names = {s.split(' ')[0] for s in seen_names.get(e, ())}
	seen = max((v for k, v in RANK.items() if k in names), default=0)
	if seen:
		return seen
	c = ct.get(e)
	if line in SECOND:
		return 300 if e in (12939, 12920) else 150
	if line in GATHER:
		return 300 if c else 75                  # the new ones players met teach the first rank only
	title = (c or {}).get('SubName') or ''
	if re.search('Dragonscale|Elemental|Tribal|Goblin|Gnome', title):
		return 0                                 # teaches a speciality, no rank
	return TITLE.get(title.split(' ')[0], 75)


def spf_profession_trainers():
	p = C.services()
	if not p:
		raise SystemExit(C.NO_SERVICES)
	s = open(p, encoding='utf-8').read()
	m = re.search(r'ns\.ProfessionTrainers = \{(.*?)\n\}', s, re.S)
	return {int(k): int(v) for k, v in re.findall(r'\[(\d+)\]\s*=\s*(\d+)', m.group(1))} if m else {}


def write(out):
	# the zone maps overlap: a spot noted on a neighbour's map goes on the map of the zone it really lies in
	from build_places import Where
	where = Where()
	for t in (t for rows in out.values() for t in rows if not t['inside']):
		t['at'] = where.grid.home(*t['at'])
	L = ['-- Made by route/build_prof_trainers.py. Do not edit by hand.',
		'-- Where profession trainers stand (Shop.lua): [skill line] = { {npc, "Name", "A"|"H"|"B", uiMap, x, y, how far they teach, dungeon}, ... }',
		'-- Who trains what: Shortest Path Forever ProfessionTrainers (GPL-3.0-or-later). Places: our own quest data,',
		'-- EG Link (CC BY 4.0, efficient.games), cMaNGOS classic-db spawns (GPL-3.0) on the client\'s map boxes.',
		'local _, NR = ...', 'NR.profTrainers = {']
	for line in sorted(out):
		if not out[line]:
			continue
		L.append(f'\t[{line}] = {{  -- {LINES[line]}')
		for t in out[line]:
			L.append(f'\t\t{{ {t["npc"]}, {C.lua_str(t["name"])}, "{t["side"]}", {t["at"][0]}, {t["at"][1]}, {t["at"][2]}, {t["top"]}{", " + C.lua_str(t["inside"]) if t["inside"] else ""} }},')
		L.append('\t},')
	L.append('}')
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('\n'.join(L) + '\n')


def ranks_only():
	"""`--ranks`: the places as they stand in the file, with how far each one teaches read again. Needs only the
	EG Link and classic-db sources."""
	ct = {int(r['Entry']): r for r in C.classicdb(os.path.join(SRC, 'cmangos', 'ClassicDB_1_12_1_z2815.sql.gz'))['creature_template']}
	eg = every_window()
	npcs = json.load(open(os.path.join(QDB, 'data', 'npcs.json'), encoding='utf-8'))
	out, line = {line: [] for line in LINES}, None
	for l in open(OUT, encoding='utf-8'):
		m = re.match(r'\t\[(\d+)\] = \{', l)
		line = int(m.group(1)) if m else line
		m = re.match(r'\t\t\{ (\d+), "([^"]+)", "(\w)", (\d+), ([\d.]+), ([\d.]+)', l)
		if m and int(m.group(1)) not in EXTRA:
			out[line].append({'npc': int(m[1]), 'name': m[2], 'side': SIDES.get(int(m[1]), m[3]), 'at': ((npcs.get(m[1]) or {}).get('pos') or [[int(m[4]), float(m[5]), float(m[6])]])[0]})
	for e, line in EXTRA.items():
		n = npcs.get(str(e)) or {}
		out[line].append({'npc': e, 'name': n.get('name') or ct[e]['Name'], 'side': n.get('faction') if n.get('faction') in ('A', 'H') else 'B',
			'at': DOOR[e][0] if e in DOOR else n['pos'][0]})
	for line, rows in out.items():
		for t in rows:
			t.update(top=top_rank(t['npc'], line, eg, ct), inside=(DOOR.get(t['npc']) or [0, ''])[1])
	write(out)


def build():
	db = C.classicdb(os.path.join(SRC, 'cmangos', 'ClassicDB_1_12_1_z2815.sql.gz'))
	ct = {int(r['Entry']): r for r in db['creature_template']}
	eg, _ = C.eglink_trainers()
	spf = {**spf_profession_trainers(), **EXTRA}
	npcs = json.load(open(os.path.join(QDB, 'data', 'npcs.json'), encoding='utf-8'))
	meta = json.load(open(os.path.join(QDB, 'data', 'meta.json'), encoding='utf-8'))
	names = meta.get('map_names') or {}
	boxes, sides = C.map_boxes(), C.faction_sides()
	spawns = {}
	for r in db['creature']:
		e = int(r['id'])
		if e in spf and r['map'] in ('0', '1'):
			spawns.setdefault(e, (int(r['map']), float(r['position_x']), float(r['position_y'])))
	windows = every_window()
	out = {line: [] for line in LINES}
	nospot, skipped = [], 0
	for e, line in sorted(spf.items()):
		if line not in LINES:
			skipped += 1
			continue
		n = npcs.get(str(e)) or {}
		at, how = None, None
		if n.get('pos'):
			at, how = n['pos'][0], 'questdb'
		else:
			p = ((eg.get(str(e)) or {}).get('positions') or [None])[0]
			if p and p.get('uiMap') and p.get('mapX') is not None:
				at, how = [p['uiMap'], round(p['mapX'] * 100, 1), round(p['mapY'] * 100, 1)], 'eglink'
			elif e in spawns:
				at = C.to_map(boxes, *spawns[e])
				how = 'classicdb' if at else None
		if e in DOOR:
			at, how = DOOR[e][0], 'door'
		if at and at[0] in FAR:
			continue
		name = n.get('name') or (ct.get(e) or {}).get('Name') or (eg.get(str(e)) or {}).get('name')
		side = SIDES.get(e) or n.get('faction')
		if side not in ('A', 'H'):
			side = sides.get(int((ct.get(e) or {}).get('Faction') or 0))
		if not name or '[' in name or 'UNUSED' in name or name.startswith(('World ', 'Undead ')):
			continue
		if not at:
			nospot.append({'npc': e, 'name': name, 'line': LINES[line]})
			continue
		out[line].append({'npc': e, 'name': name, 'side': side if side in ('A', 'H') else 'B', 'at': at, 'how': how,
			'top': top_rank(e, line, windows, ct), 'inside': (DOOR.get(e) or [0, ''])[1],
			'zone': names.get(str(at[0])) or ''})
	write(out)
	rep = {'trainers': {LINES[k]: len(v) for k, v in out.items()}, 'no_spot': nospot, 'skipped_lines': skipped,
		'spot_from': {k: sum(1 for v in out.values() for t in v if t['how'] == k) for k in ('questdb', 'eglink', 'classicdb')},
		'sides': {k: sum(1 for v in out.values() for t in v if t['side'] == k) for k in ('A', 'H', 'B')}}
	os.makedirs(os.path.dirname(REPORT), exist_ok=True)
	json.dump(rep, open(REPORT, 'w'), indent=1)
	return rep


if __name__ == '__main__':
	if '--ranks' in sys.argv:
		ranks_only()
		sys.exit()
	r = build()
	print(json.dumps({k: r[k] for k in ('trainers', 'spot_from', 'sides')}))
	print('no spot:', len(r['no_spot']), [t['name'] for t in r['no_spot'][:12]])
