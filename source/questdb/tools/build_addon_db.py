"""build_addon_db.py: ship the whole quest database inside the addon.

  python3 questdb/tools/build_addon_db.py      (after build.py)

Writes addon/NakisEmber_QuestDB/, a LoadOnDemand addon the guide loads the first time it
needs a quest no route carries (NR.qdb in addon/NakisEmber/QuestDB.lua). Every quest in
questdb/data/quests.json goes in, live or set aside, with:

  Q[id] = { name, level, min_level, faction, zone, giver, taker, objective text, pre, flags,
           classes, races, skill }   (the last three only when the quest is limited: class ids,
           race ids, the profession's skill line; false where not)
  giver / taker = { "n" (npc) | "o" (object) | "i" (item), id, name, map, x, y }  (or false)

Positions are the first known spot, in the Forever client's uiMap and 0-100 map units. Somebody who
stands in a city is put on the city's own map, not the zone's around it.

Open.lua holds what else a quest waits for (NakisRoadQuestOpen: any of its lead-ups, rivals, standing,
skill, the dungeon its giver is in) and who else hands it out or takes it (NakisRoadQuestAlso: a trainer
in every city). NR.qdb.ready and NR.qdb.also in addon/NakisEmber/QuestDB.lua read them.
The data is GPL v3 like the rest (see LICENSE and questdb/THIRD_PARTY.md, shipped with it).
"""
import json
import os
import re
import shutil

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
REPO = os.path.dirname(ROOT)
OUT = os.path.join(REPO, 'addon', 'NakisEmber_QuestDB')
PER_FILE = 1500
FLAGS = ('new_in_forever', 'vanilla_only', 'foreverdb_only', 'breadcrumb', 'repeatable', 'daily', 'event')


# a dungeon has one name on every page (the source's full one was a second for the same place)
CALLED = {"The Temple of Atal'Hakkar": 'Sunken Temple'}


def lua_str(s):
	return '"' + str(s).replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n').replace('\r', '') + '"'


def load(name):
	with open(os.path.join(ROOT, 'data', name), encoding='utf-8') as fh:
		return {int(k): v for k, v in json.load(fh).items()}


def who(tags, pos, npcs, objects, items):
	for t in tags or []:
		kind, i = t.split(':')
		i = int(i)
		rec = {'npc': npcs, 'object': objects, 'item': items}.get(kind, {}).get(i) or {}
		p = (pos or [None])[0] or ((rec.get('pos') or [None])[0])
		where = ',%d,%s,%s' % (p[0], p[1], p[2]) if p else ''
		return '{%s,%d,%s%s}' % (lua_str(kind[0]), i, lua_str(rec.get('name') or ''), where)
	return 'false'


def who_for(side, tags, pos, npcs, objects, items):
	"""Who one side sees: the first of `tags` that is not the other side's person, at their own spot."""
	other = 'A' if side == 'H' else 'H'
	mine = [t for t in tags or [] if not (t.startswith('npc:') and (npcs.get(int(t[4:])) or {}).get('faction') == other)]
	if not mine or mine[0] == tags[0]:
		return who(tags, pos, npcs, objects, items)
	kind, i = mine[0].split(':')
	own = ({'npc': npcs, 'object': objects}.get(kind, {}).get(int(i)) or {}).get('pos') or []
	near = [p for p in pos or [] if any(p[0] == o[0] and abs(p[1] - o[1]) < 5 and abs(p[2] - o[2]) < 5 for o in own)]
	return who(mine[:1], near or own, npcs, objects, items)


def first(side, tags, pos, npcs, objects, items):
	"""Who the row names for one side, and where they stand: the first of `places`, else the first of all."""
	if tags and not tags[0].startswith('item:'):
		got = places(tags, pos, npcs, objects, side)
		if got:
			t, p = got[0]
			return who([t], [p], npcs, objects, items)
	return who_for(side, tags, pos, npcs, objects, items)


def split(tags, npcs):
	"""Do people of both sides stand in this list?"""
	return {'A', 'H'} <= {(npcs.get(int(t[4:])) or {}).get('faction') for t in tags or [] if t.startswith('npc:')}


CITIES = (1453, 1454, 1455, 1456, 1457, 1458)
UNDERCITY = 1458
CAPITALS = {'A': (1453, 1455, 1457), 'H': (1454, 1456, 1458)}
SAME_YARDS = 60      # two spots this near in the world are one place, whichever map names it
# Class trainers players were seen beside while they took the same quest from another trainer, in every city:
# their own city (Swart in Razor Hill, Beram Skychaser in Thunder Bluff, Priestess Alathea in Darnassus).
HOME = {3173: 1411, 3032: 1456, 3048: 1456, 5892: 1454, 11401: 1457}
# The city's map is a square and reaches past its walls: these stand on the open land beside it (Jordan Stilwell
# before Ironforge's gate, Seer Wiserunner in a cave below Thunder Bluff, the two at the house in Elwynn).
OUTSIDE = {6181, 2984, 1215, 1218}
OBJECTS = 4          # a thing that lies about in many places: this many of its spots on a map at most


def _world():
	import sys
	sys.path.insert(0, os.path.join(REPO, 'route'))
	import build_route
	return build_route


def in_city(p, own=()):
	"""A spot on a zone's map that is really inside a city, as the city's own map has it (Torm Ragetotem
	at 41.6, 42.1 of Mulgore stands in Thunder Bluff): the city's map is the one you look at there.
	The Undercity lies under Tirisfal's ground, so there only somebody known to be down there moves."""
	R = _world()
	if p[0] in CITIES:
		return p
	w = R.world_of(p)
	for c in CITIES if w else ():
		cont, x0, y0, x1, y1 = R.map_row(c)[2:7]
		if cont == w[0] and min(x0, x1) < w[1] < max(x0, x1) and min(y0, y1) < w[2] < max(y0, y1):
			there = [q for q in own if q[0] == c]
			if there:
				return there[0]
			if c != UNDERCITY or p[0] != 1420:
				return [c, round((y1 - w[2]) / (y1 - y0) * 100, 1), round((x1 - w[1]) / (x1 - x0) * 100, 1)]
	return p


def places(tags, pos, npcs, objects, side):
	"""Everybody of `tags` one side can go to, each where they stand: [(tag, [map, x, y])], best first.
	One spot a map for a person (somebody who walks about is still one person), a few for a thing."""
	R, other, out, named = _world(), 'A' if side == 'H' else 'H', [], set()

	def far(a, b):
		d = R.yards_apart(a, b)
		return d is None or d > SAME_YARDS

	def spots(tag):
		k, i = tag.split(':')
		return ({'npc': npcs, 'object': objects}[k].get(int(i)) or {}).get('pos') or []

	def hers(p, own):
		"""How far (map %) a quest's spot is from where somebody is known to stand."""
		return min((max(abs(p[1] - o[1]), abs(p[2] - o[2])) for o in own if o[0] == p[0]), default=999)

	placed = [t for t in tags or [] if t.split(':')[0] in ('npc', 'object')]
	for t in placed:
		kind, i = t.split(':')
		rec = {'npc': npcs, 'object': objects}[kind].get(int(i)) or {}
		if kind == 'npc' and rec.get('faction') == other:
			continue
		own = rec.get('pos') or []
		if kind == 'object':
			# a thing that lies in both sides' capitals: only your own (the Horde's testing equipment is in the
			# Undercity, the same box in Ironforge is the Alliance's)
			own = [p for p in own if p[0] not in CAPITALS[other]] or own
		if kind == 'npc' and int(i) in HOME:
			own = [p for p in own if p[0] == HOME[int(i)]]
			pos = [p for p in pos or [] if p[0] == HOME[int(i)]]
		# the quest's own spots that are this one's, else where this one is known to stand
		# (whoever stands nearest: two trainers side by side each keep their own)
		mine = [p for p in pos or [] if len(placed) == 1 or hers(p, own) < 5 and hers(p, own) <= min(hers(p, spots(u)) for u in placed)]
		if mine:
			named.add(t)
		if rec.get('pos_source') == 'foreverdb-door':
			mine = (mine or own)[:1]                             # inside a dungeon: its door, once
		n = {}
		for p in mine + own:
			p = p if kind == 'npc' and int(i) in OUTSIDE else in_city(p, own)
			# things that lie in a heap (seven venom bottles on one table) are one spot, whichever of them you click
			if any(not far(p, q) for u, q in out if u == t or kind == 'object' and u.startswith('object:')) or n.get(p[0], 0) >= (OBJECTS if kind == 'object' else 1):
				continue
			n[p[0]] = n.get(p[0], 0) + 1
			out.append((t, p))
	return sorted(out, key=lambda x: x[0] not in named)          # who stands where the quest itself says comes first


def also(quests, npcs, objects):
	"""{quest: "g~A~n~5480~Ilsa Corbin~1453~80.4~59.8|..."}: whoever hands it out or takes it besides the row's own."""
	def text(use, side, t, p):
		kind, i = t.split(':')
		rec = {'npc': npcs, 'object': objects}[kind].get(int(i)) or {}
		return '~'.join((use, side, kind[0], i, re.sub(r'[~|]', '', rec.get('name') or ''), str(p[0]), str(p[1]), str(p[2])))
	out = {}
	for qid, q in quests.items():
		if q.get('set_aside') or 'event' in (q.get('flags') or []):
			continue
		bits = []
		for use, k in (('g', 'start'), ('t', 'end')):
			if not (q.get(k) or []) or q[k][0].startswith('item:'):
				continue                                              # an item starts it: no one stands there
			sides = {}
			for side in ('A', 'H') if q.get('faction') not in ('A', 'H') else (q['faction'],):
				rest = places(q[k], q.get(k + '_pos'), npcs, objects, side)[1:]
				# the route's own things of many spots (a cloud you search) are work, not givers
				for t, p in rest:
					sides.setdefault((t, tuple(p)), []).append(side)
			for (t, p), who in sides.items():
				bits.append(text(use, 'B' if len(who) == 2 else who[0], t, p))
		if bits:
			out[qid] = '|'.join(bits)
	return out


# Offered only while a faction likes you less than this (points from Neutral): the ways back for those it hates, the
# Bloodsail's, Darkmoon's small trades. Facts of cMaNGOS classic-db's quest_template (RequiredMaxRepFaction, GPL-3).
MAX_REP = {'1036': (21, 1), '4621': (21, 1), '9259': (21, 0), '9266': (577, 0), '9267': (470, 0), '9268': (369, 0), '6701': (349, 2999)}
MAX_REP.update({str(q): (909, v) for v, qs in ((500, (7881, 7889, 7894, 7899)), (1100, (7882, 7890, 7895, 7900)),
	(1700, (7883, 7891, 7896, 7901)), (2500, (7884, 7892, 7897, 7902)), (5500, (7885, 7893, 7898, 7903, 8222))) for q in qs})


def opens(quests, npcs, objects):
	"""{quest: "n1;x526;f95;r92,3000;s165,90;iUldaman"}: what else it waits for (see QuestDB.lua)."""
	out = {}
	for qid, q in quests.items():
		if q.get('set_aside'):
			continue
		bits, pre = [], q.get('pre') or []
		need = q.get('pre_required')
		if pre and need and need < len(pre):
			bits.append(f'n{need}')
		rivals = [x for x in q.get('exclusive') or [] if x != qid and x not in pre]
		if rivals:
			bits.append('x' + ','.join(map(str, rivals)))
		if 'breadcrumb' in (q.get('flags') or []) and q.get('next'):
			bits.append('f' + ','.join(map(str, q['next'])))
		if q.get('min_rep') and q['min_rep'][1] != 0:
			bits.append('r%d,%d' % tuple(q['min_rep']))
		if str(qid) in MAX_REP:
			bits.append('m%d,%d' % MAX_REP[str(qid)])
		skill = q.get('skill') or {}
		if (skill.get('level') or 0) > 1:
			bits.append('s%d,%d' % (skill['id'], skill['level']))
		for t in (q.get('start') or [])[:1]:
			kind, _, i = t.partition(':')
			rec = {'npc': npcs, 'object': objects}.get(kind, {}).get(int(i)) or {}
			if rec.get('pos_source') == 'foreverdb-door' and isinstance(rec.get('inside'), str):
				bits.append('i' + CALLED.get(rec['inside'], rec['inside']).replace(';', ''))
		if bits:
			out[qid] = ';'.join(bits)
	return out


PER_MAP = 2     # droppers kept for each map: the line shows the best two where you are


def pct_lua(c):
	return ('%.1f' % c).rstrip('0').rstrip('.') if c < 10 else str(int(round(c)))


def lua_q(t):
	return '"' + t.replace('\\', '\\\\').replace('"', '\\"') + '"'


# The watch of a town: nobody is sent to fight them for cloth, whatever is in their pockets
WATCH = re.compile(r'Bruiser$|^Orgrimmar Grunt$|Bluffwatcher$|Deathguard|^Undercity Guardian$|^(Stormwind City|Ironforge|Theramore) Guard$|^Darnassus Sentinel$|Bootlegger Guard')


def drop_rows(uses, npcs, objects, items):
	"""item -> [(map, percent, name)] for items a quest needs: the best droppers on each map, best first.
	Only sources with a known chance; vendors and unknown chances stay out (the line stays silent)."""
	out = {}
	for i, roles in uses.items():
		if not any(',n,' in r for r in roles):
			continue
		srcs = (items.get(i) or {}).get('sources') or {}
		per, far = {}, {}     # far: what is only known by its dungeon's door, for items nothing outdoors drops
		for tag, c in srcs.items():
			kind, _, sid = tag.partition(':')
			if not isinstance(c, (int, float)) or c <= 0 or not sid.isdigit():
				continue
			rec = (npcs if kind == 'npc' else objects if kind == 'object' else {}).get(int(sid))
			if not rec or not rec.get('name') or kind == 'npc' and WATCH.search(rec['name']):
				continue
			for m in {p[0] for p in rec.get('pos') or []}:
				at = (far if rec.get('at_door') else per).setdefault(m, {})
				old = at.get(rec['name'])
				if old is None or c > old:
					at[rec['name']] = float(c)
		rows = []
		for m, who in (per or far).items():
			for nm, c in sorted(who.items(), key=lambda kv: -kv[1])[:PER_MAP]:
				rows.append((m, c, nm))
		rows.sort(key=lambda r: -r[1])
		if rows:
			out[i] = rows
	return out


# a list inside a row: a person ({"n",288,"Jitters",1431,18.2,56.3}), flags, classes, races or the quests before it
LIST = re.compile(r'(?<=[,{])\{(?:"(?:[^"\\\\]|\\\\.)*"|[^{}"])*\}')


def shared(rows):
	"""The same rows, with every list that turns up more than once written once, as T[n], and pointed at: the game
	then holds one table for it, not one a quest (about 1.4 MB less while you play). Nothing writes into a row's lists."""
	count = {}
	for r in rows:
		for t in LIST.findall(r):
			count[t] = count.get(t, 0) + 1
	many = {t: i + 1 for i, t in enumerate(t for t, c in count.items() if c > 1)}
	out = ['local T = {}'] + [f'T[{i}]={t}' for t, i in many.items()]
	return out + [LIST.sub(lambda m: f'T[{many[m[0]]}]' if m[0] in many else m[0], r) for r in rows]


def main():
	quests, npcs = load('quests.json'), load('npcs.json')
	objects, items = load('objects.json'), load('items.json')
	with open(os.path.join(REPO, 'addon', 'NakisEmber', 'Core.lua'), encoding='utf-8') as fh:
		version = re.search(r'NR\.version = "([^"]+)"', fh.read()).group(1)
	if os.path.isdir(OUT):
		shutil.rmtree(OUT)
	os.makedirs(OUT)
	rows, horde = [], []
	for qid in sorted(quests):
		q = quests[qid]
		people = [(q.get('start'), q.get('start_pos')), (q.get('end'), q.get('end_pos'))]
		if q.get('faction') == 'H':
			shown = [first('H', t, p, npcs, objects, items) for t, p in people]
		else:
			# a quest with a person for each side (the library's books: Garion Wendell in Stormwind, Owen Thadd in the
			# Undercity): the row holds the Alliance's, Horde.lua puts the Horde's in for them
			shown = [first('A', t, p, npcs, objects, items) for t, p in people]
			theirs = [first('H', t, p, npcs, objects, items) if split(t, npcs) else 'false' for t, p in people]
			if q.get('faction') != 'A' and theirs != ['false', 'false']:
				horde.append(f'S({qid},{theirs[0]},{theirs[1]})')
		flags = [f for f in FLAGS if f in (q.get('flags') or [])]
		if q.get('set_aside'):
			flags.append('set_aside:' + q['set_aside'])
		if q.get('in_client') is not None:
			flags.append('in_client' if q['in_client'] else 'not_in_client')
		if q.get('open') is False:
			flags.append('closed')                               # the live server keeps it shut: no mark on the map
		pre = q.get('pre') or []
		row = '{%s,%s,%s,%s,%s,%s,%s,%s,%s,%s}' % (
			lua_str(q.get('name') or ''), q.get('level') or 0, q.get('min_level') or 0,
			lua_str(q.get('faction') or ''), q.get('zone') or 0,
			shown[0], shown[1],
			lua_str(q.get('objective_text') or ''),
			'{' + ','.join(map(str, pre)) + '}' if pre else 'false',
			'{' + ','.join(lua_str(f) for f in flags) + '}' if flags else 'false')
		cls, races, skill = q.get('classes') or [], q.get('races') or [], (q.get('skill') or {}).get('id')
		if cls or races or skill:
			row = row[:-1] + ',%s,%s,%s}' % (
				'{' + ','.join(map(str, cls)) + '}' if cls else 'false',
				'{' + ','.join(map(str, races)) + '}' if races else 'false',
				skill or 'false')
		rows.append(f'Q[{qid}]={row}')
	files = []
	for n in range(0, len(rows), PER_FILE):
		name = f'Quests_{n // PER_FILE + 1}.lua'
		files.append(name)
		with open(os.path.join(OUT, name), 'w', encoding='utf-8', newline='\n') as fh:
			fh.write('-- Made by questdb/tools/build_addon_db.py from questdb. Do not edit by hand. GPL v3, see LICENSE.txt.\n')
			fh.write('NakisRoadQuestDB = NakisRoadQuestDB or {}\nlocal Q = NakisRoadQuestDB\n')
			fh.write('\n'.join(shared(rows[n:n + PER_FILE])) + '\n')
	files.append('Horde.lua')
	with open(os.path.join(OUT, 'Horde.lua'), 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('-- Made by questdb/tools/build_addon_db.py from questdb. Do not edit by hand. GPL v3, see LICENSE.txt.\n'
		         '-- Quests with a person for each side: the rows name the Alliance\'s, a Horde character gets these.\n'
		         'if UnitFactionGroup("player") ~= "Horde" then return end\n'
		         'local Q = NakisRoadQuestDB\n'
		         'local function S(q, giver, taker) local r = Q[q]; r[6], r[7] = giver or r[6], taker or r[7] end\n')
		fh.write('\n'.join(horde) + '\n')
	files.append('Open.lua')
	waits, others = opens(quests, npcs, objects), also(quests, npcs, objects)
	with open(os.path.join(OUT, 'Open.lua'), 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('-- Made by questdb/tools/build_addon_db.py from questdb. Do not edit by hand. GPL v3, see LICENSE.txt.\n'
		         '-- O[quest]: what else it waits for. W[quest]: who else hands it out (g) or takes it (t). Read by QuestDB.lua.\n')
		fh.write('NakisRoadQuestOpen = NakisRoadQuestOpen or {}\nlocal O = NakisRoadQuestOpen\n')
		fh.write('\n'.join(f'O[{i}]={lua_q(v)}' for i, v in sorted(waits.items())) + '\n')
		fh.write('NakisRoadQuestAlso = NakisRoadQuestAlso or {}\nlocal W = NakisRoadQuestAlso\n')
		fh.write('\n'.join(f'W[{i}]={lua_q(v)}' for i, v in sorted(others.items())) + '\n')
	# quest items:
	#   I[item] = "quest,role,count;..."  role n = the quest needs it (count of them), u = the quest gives
	#   it to you to use, s = it starts the quest. Live quests only.
	uses = {}
	for qid in sorted(quests):
		q = quests[qid]
		if 'vanilla_only' in (q.get('flags') or []) or q.get('open') is False or q.get('in_client') is False:
			continue
		got = {}
		for o in q.get('objectives') or []:
			kind, _, i = (o.get('target') or '').partition(':')
			if kind != 'item' or not i.isdigit():
				continue
			if not o.get('extra'):
				got[int(i)] = ('n', o.get('need') or 1)
			elif o.get('have') and int(i) not in got:
				got[int(i)] = ('u', 0)
		if q.get('start_item') and q['start_item'] not in got:
			got[q['start_item']] = ('u', 0)
		for t in q.get('start') or []:
			kind, _, i = t.partition(':')
			if kind == 'item' and i.isdigit():
				got[int(i)] = ('s', 0)
		for i, (role, n) in got.items():
			uses.setdefault(i, []).append(f'{qid},{role},{n}')
	files.append('Items.lua')
	with open(os.path.join(OUT, 'Items.lua'), 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('-- Made by questdb/tools/build_addon_db.py from questdb. Do not edit by hand. GPL v3, see LICENSE.txt.\n'
		         '-- I[item] = "quest,role,count;...": role n = the quest needs it, u = the quest gives it to you to use, s = it starts the quest\n')
		fh.write('NakisRoadQuestItems = NakisRoadQuestItems or {}\nlocal I = NakisRoadQuestItems\n')
		fh.write('\n'.join(f'I[{i}]="{";".join(v)}"' for i, v in sorted(uses.items())) + '\n')
	files.append('Drops.lua')
	drops = drop_rows(uses, npcs, objects, items)
	with open(os.path.join(OUT, 'Drops.lua'), 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('-- Made by questdb/tools/build_addon_db.py from questdb. Do not edit by hand. GPL v3, see LICENSE.txt.\n'
		         '-- R[item] = { {map, percent, "who drops it"}, ... }: the best droppers on each map, best first\n'
		         '-- percent is the chance that one kill gives it\n')
		fh.write('NakisRoadItemDrops = NakisRoadItemDrops or {}\nlocal R = NakisRoadItemDrops\n')
		fh.write('\n'.join(shared([f'R[{i}]={{' + ','.join('{%d,%s,%s}' % (m, pct_lua(c), lua_q(nm)) for m, c, nm in v) + '}'
		                           for i, v in sorted(drops.items())])) + '\n')
	with open(os.path.join(OUT, 'NakisEmber_QuestDB.toc'), 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('## Interface: 16001, 16002\n## Title: Embertrace Quest Database\n'
		         f'## Notes: Part of Embertrace, so keep it ticked. Every WoW: Forever quest the guide knows ({len(rows)}), loaded only when the guide asks for it.\n'
		         '## Author: Naki\n## Version: ' + version + '\n'
		         '## X-License: GPL-3.0 (see LICENSE.txt and THIRD_PARTY.md)\n## LoadOnDemand: 1\n\n'
		         + '\n'.join(files) + '\n')
	shutil.copy(os.path.join(REPO, 'LICENSE'), os.path.join(OUT, 'LICENSE.txt'))
	shutil.copy(os.path.join(ROOT, 'THIRD_PARTY.md'), os.path.join(OUT, 'THIRD_PARTY.md'))
	size = sum(os.path.getsize(os.path.join(OUT, f)) for f in files)
	print(f'wrote {len(rows)} quests and {len(uses)} quest items to addon/NakisEmber_QuestDB ({len(files)} files, {size // 1024} KB)')


if __name__ == '__main__':
	main()
