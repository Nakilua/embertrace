"""Read QuestieDB's WoW: Forever corrections (https://github.com/Questie/QuestieDB, GPLv3 terms).

Two kinds of file are read, both under src/corrections/Forever/:

  traces/        what players' games recorded (QuestieTrace): where NPCs and objects stand, the
                 quests they start and end, what a quest asks for, what drops a quest item,
                 and which quest followed which. Observed in the Forever client.
  forever*Fixes.lua   hand corrections by the Questie team.

generated/ is never read: it is a bulk import from Wowhead, which we do not use. A hand fix
whose own comment leans on Wowhead is skipped for the same reason.

The files are Lua with symbolic keys ([npcKeys.spawns], zoneIDs.WETLANDS). We do not run them:
each entry's wanted fields are cut out by brace matching and read as literals. A field we
cannot read is skipped, never guessed.

What comes out (positions are [uiMap, x, y] in 0-100 map units; `area_map` turns the zone's
area id into the Forever map, and spawns in a zone with no open-world map are dropped):

  npcs / objects [id] = {name, sub, pos, starts, ends}              from traces
  quests [id] = {name, level, text, starts, ends, objectives, trigger_end}   from traces
  items [id] = {name, npcs, objects}                                 what drops it
  relations [quest] = {pre, pre_group, next, exclusive, breadcrumb_for, breadcrumbs}
        each value a list of (quest id or list, certainty) where certainty is the file's own
        word: 'very high', 'high', 'medium', 'low' (or None when the entry does not say).
  fixes = {'npcs': {...}, 'objects': {...}, 'quests': {...}}   hand corrections, as
        {field: value} with the file's own operation in the field name (spawns, spawns_add,
        questStarts_remove ...), already turned into our shapes.
"""
import os
import re

import lualit

ENTRY = re.compile(r'^        \[(\d+)\] = \{', re.M)
FIELD = re.compile(r'\[(?:npc|object|quest|item)Keys\.(\w+)\]\s*=\s*')
ZONE = re.compile(r'zoneIDs\.([A-Z0-9_]+)')
WOWHEAD = re.compile(r'wowhead', re.I)


def _strip_comment(line):
	"""Cut a trailing -- comment that is not inside a string. Returns (code, comment)."""
	q = None
	i = 0
	while i < len(line):
		c = line[i]
		if q:
			if c == '\\':
				i += 1
			elif c == q:
				q = None
		elif c in '"\'':
			q = c
		elif c == '-' and line.startswith('--', i):
			return line[:i], line[i:]
		i += 1
	return line, ''


def _balanced(text, start):
	"""text[start] is '{': return the index just past its matching '}'."""
	depth, i, q = 0, start, None
	while i < len(text):
		c = text[i]
		if q:
			if c == '\\':
				i += 1
			elif c == q:
				q = None
		elif c in '"\'':
			q = c
		elif c == '{':
			depth += 1
		elif c == '}':
			depth -= 1
			if depth == 0:
				return i + 1
		i += 1
	return len(text)


def zone_ids(root):
	"""QuestieDB's zone names -> area ids, from its shared enum."""
	path = os.path.join(root, 'src', 'corrections', 'enum', 'zones.lua')
	out = {}
	with open(path, encoding='utf-8') as fh:
		for m in re.finditer(r'^\s*([A-Z0-9_]+)\s*=\s*(\d+)\s*,', fh.read(), re.M):
			out.setdefault(m.group(1), int(m.group(2)))
	return out


def entries(path, zones, skip_wowhead=False, part=None):
	"""Yield (id, {field: python value}) for each top-level entry of a corrections file, or of the `part`
	(a slice of its text) of it."""
	with open(path, encoding='utf-8') as fh:
		raw = fh.read()
	if part:
		raw = raw[part]
	lines, leaning = [], set()
	for n, line in enumerate(raw.split('\n')):
		code, comment = _strip_comment(line)
		if skip_wowhead and comment and WOWHEAD.search(comment) and FIELD.search(code):
			continue  # this one value rests on Wowhead: leave it out
		lines.append(code)
	text = '\n'.join(lines)
	for m in ENTRY.finditer(text):
		end = _balanced(text, m.end() - 1)
		body = text[m.end():end - 1]
		out, pos = {}, 0
		while True:
			f = FIELD.search(body, pos)
			if not f:
				break
			i = f.end()
			if i < len(body) and body[i] == '{':
				j = _balanced(body, i)
			else:
				j = i
				q = None
				while j < len(body) and (q or body[j] not in ',\n'):
					if q and body[j] == q:
						q = None
					elif not q and body[j] in '"\'':
						q = body[j]
					j += 1
			val = ZONE.sub(lambda z: str(zones.get(z.group(1), -1)), body[i:j]).strip()
			pos = j
			try:
				p = lualit.Parser(lualit.tokenize(val))
				v = p.expr()
				if p.peek()[0] != 'eof':
					continue  # an expression (a + b, a symbol): not a plain value
			except Exception:
				continue
			if isinstance(v, lualit.Name) or isinstance(v, lualit.Call):
				continue
			out[f.group(1)] = v
		yield int(m.group(1)), out


def _items(v):
	"""A Lua table read by lualit -> its positional values, nil holes kept as None."""
	if v is None:
		return []
	if isinstance(v, list):
		return v
	if isinstance(v, dict):
		n = max((k for k in v if isinstance(k, int)), default=0)
		return [v.get(i) for i in range(1, n + 1)]
	return [v]


def by_area(v):
	"""A spawns table keyed by area. The reader turns {[1]={...}} into a plain list, so a mob that
	stands only in area 1 (Dun Morogh) or in areas 1 and 2 reads as a list: list place n is area n."""
	if isinstance(v, list):
		return {i + 1: x for i, x in enumerate(v) if x is not None}
	return v


def spawns(v, area_map):
	"""{[area] = {{x, y}, ...}} -> [[uiMap, x, y], ...]; zones with no open-world map dropped."""
	out = []
	v = by_area(v)
	if not isinstance(v, dict):
		return out
	for area, pts in v.items():
		ui = area_map.get(area)
		if not ui:
			continue
		for p in _items(pts):
			p = _items(p)
			if len(p) >= 2 and isinstance(p[0], (int, float)) and isinstance(p[1], (int, float)) and p[0] >= 0:
				out.append([ui, round(float(p[0]), 2), round(float(p[1]), 2)])
	return out


def who(v):
	"""startedBy / finishedBy {npcs, objects, items} -> ['npc:1', 'object:2', 'item:3']."""
	out = []
	for kind, ids in zip(('npc', 'object', 'item'), _items(v)):
		for i in _items(ids):
			if isinstance(i, int):
				out.append(f'{kind}:{i}')
	return out


def objectives(v):
	"""QuestieDB objectives {creatures, objects, items, rep, killCredit, spells} -> our tags.
	Returns [{'target': tag, 'text': str or None, 'credit': [npc ids]?}]."""
	out = []
	parts = _items(v)
	for kind, part in zip(('npc', 'object', 'item'), parts[:3]):
		for o in _items(part):
			o = _items(o)
			if o and isinstance(o[0], int):
				out.append({'target': f'{kind}:{o[0]}', 'text': o[1] if len(o) > 1 and isinstance(o[1], str) else None})
	if len(parts) > 4:
		for o in _items(parts[4]):
			o = _items(o)
			if len(o) >= 2 and isinstance(o[1], int):
				out.append({'target': f'npc:{o[1]}', 'credit': [i for i in _items(o[0]) if isinstance(i, int)],
				            'text': o[2] if len(o) > 2 and isinstance(o[2], str) else None})
	return out


REL_ENTRY = re.compile(r'^\s*(?:-- )?\[(\d+)\] = \{')
REL_FIELD = re.compile(r'^\s*(?:-- )?\[questKeys\.(\w+)\] = (.+?),?\s*$')
REL_SURE = re.compile(r'\((?:[^()]*; )?(very high|high|medium|low)(?:;[^()]*)?\)')
REL_NAMES = {'preQuestSingle': 'pre', 'preQuestGroup': 'pre_group', 'nextQuestInChain': 'next',
             'exclusiveTo': 'exclusive', 'breadcrumbForQuestId': 'breadcrumb_for', 'breadcrumbs': 'breadcrumbs'}


def relations(path):
	"""The quest relation traces. Entries the file comments out ('already in QuestieDB') are
	read too: the trace evidence in the comment is what we are after."""
	out, cur, sure = {}, None, None
	with open(path, encoding='utf-8') as fh:
		for line in fh:
			m = REL_ENTRY.match(line)
			if m:
				cur = out.setdefault(int(m.group(1)), {})
				sure = None
				continue
			if cur is None:
				continue
			s = REL_SURE.search(line)
			if s and 'Assumption' in line:
				sure = s.group(1)
				continue
			f = REL_FIELD.match(line)
			if f and f.group(1) in REL_NAMES:
				val = f.group(2).split('--')[0].strip().rstrip(',')
				try:
					v = lualit.Parser(lualit.tokenize(val)).expr()
				except Exception:
					continue
				cur.setdefault(REL_NAMES[f.group(1)], []).append((v, sure))
				sure = None
	return {q: r for q, r in out.items() if r}


def read(root, area_map):
	base = os.path.join(root, 'src', 'corrections', 'Forever')
	zones = zone_ids(root)
	out = {'npcs': {}, 'objects': {}, 'quests': {}, 'items': {}, 'unmapped_zones': set()}
	# who stands inside a dungeon or raid (QuestieDB files them under the dungeon's area, with
	# no spot: {-1, -1}): inside[coll][id] = the dungeon's main area. A hand fix outranks a trace.
	dz = dungeon_zones(root)
	inside = {'npcs': {}, 'objects': {}}
	out['inside'], out['dungeons'] = inside, dz

	def note_zones(v, coll=None, i=None):
		v = by_area(v)
		if isinstance(v, dict):
			out['unmapped_zones'] |= {a for a in v if a not in area_map}
			if coll:
				for a in v:
					if a in dz['area_of']:
						inside[coll][i] = dz['area_of'][a]

	for coll, name in (('npcs', 'foreverNpcTraces.lua'), ('objects', 'foreverObjectTraces.lua')):
		for i, f in entries(os.path.join(base, 'traces', name), zones):
			note_zones(f.get('spawns'), coll, i)
			out[coll][i] = {'name': f.get('name'), 'sub': f.get('subName'), 'pos': spawns(f.get('spawns'), area_map),
			                'starts': [q for q in _items(f.get('questStarts_add')) if isinstance(q, int)],
			                'ends': [q for q in _items(f.get('questEnds_add')) if isinstance(q, int)],
			                'level': f.get('minLevel'), 'side': f.get('friendlyToFaction'), 'zone_area': f.get('zoneID')}
	for i, f in entries(os.path.join(base, 'traces', 'foreverQuestTraces.lua'), zones):
		te = _items(f.get('triggerEnd'))
		out['quests'][i] = {'name': f.get('name'), 'level': f.get('questLevel'), 'text': ' '.join(x for x in _items(f.get('objectivesText')) if isinstance(x, str)) or None,
		                    'starts': who(f.get('startedBy_add')), 'ends': who(f.get('finishedBy_add')),
		                    'objectives': objectives(f.get('objectives')) if 'objectives' in f else None,
		                    'zone': f.get('zoneOrSort') if isinstance(f.get('zoneOrSort'), int) else None,
		                    'trigger_end': {'text': te[0], 'pos': spawns(te[1], area_map)} if len(te) >= 2 and isinstance(te[0], str) else None}
	for i, f in entries(os.path.join(base, 'traces', 'foreverItemTraces.lua'), zones):
		out['items'][i] = {'name': f.get('name'), 'npcs': [x for x in _items(f.get('npcDrops_add')) if isinstance(x, int)],
		                   'objects': [x for x in _items(f.get('objectDrops_add')) if isinstance(x, int)]}
	out['xp'] = rewards(os.path.join(root, 'support', 'Forever', 'QuestXP', 'xpDB-traces.lua'))
	out['relations'] = relations(os.path.join(base, 'traces', 'foreverQuestRelationTraces.lua'))

	fixes = {'npcs': {}, 'objects': {}, 'quests': {}}
	for coll, name in (('npcs', 'foreverNPCFixes.lua'), ('objects', 'foreverObjectFixes.lua')):
		for i, f in entries(os.path.join(base, name), zones, skip_wowhead=True):
			r = {}
			for k in ('spawns', 'spawns_add', 'spawns_remove'):
				if k in f:
					note_zones(f[k], coll if k != 'spawns_remove' else None, i)
					r[k] = spawns(f[k], area_map)
					if k == 'spawns' and isinstance(by_area(f[k]), dict) and f[k] and not r[k]:
						del r[k]  # it stands somewhere with no open-world map: nothing to say
			for k in ('questStarts', 'questStarts_add', 'questStarts_remove', 'questEnds', 'questEnds_add', 'questEnds_remove'):
				if k in f:
					r[k] = [q for q in _items(f[k]) if isinstance(q, int)]
			if isinstance(f.get('name'), str):
				r['name'] = f['name']
			if r:
				fixes[coll][i] = r
	# the file holds what is so for everyone, then a table for each side (LoadDynamic): a quest both have keeps the
	# givers and takers of both
	quest_fixes = os.path.join(base, 'foreverQuestFixes.lua')
	rows = {None: {}, 'A': {}, 'H': {}}
	for side, part in side_parts(quest_fixes):
		for i, f in entries(quest_fixes, zones, skip_wowhead=True, part=part):
			r = {}
			for k in ('startedBy', 'startedBy_add', 'finishedBy', 'finishedBy_add'):
				if k in f:
					r[k] = who(f[k])
			for k in ('preQuestSingle', 'preQuestGroup', 'exclusiveTo'):
				if k in f:
					r[k] = [q for q in _items(f[k]) if isinstance(q, int)]
			for k in ('nextQuestInChain', 'requiredLevel', 'questLevel', 'breadcrumbForQuestId', 'zoneOrSort'):
				if isinstance(f.get(k), int):
					r[k] = f[k]
			if 'objectives' in f:
				r['objectives'] = objectives(f['objectives'])
			te = _items(f.get('triggerEnd'))
			if len(te) >= 2 and isinstance(te[0], str):
				r['triggerEnd'] = {'text': te[0], 'pos': spawns(te[1], area_map)}
			if isinstance(f.get('name'), str):
				r['name'] = f['name']
			if r:
				rows[side][i] = r
	fixes['quests'] = join_sides(rows)
	out['fixes'] = fixes
	out['unmapped_zones'] = sorted(a for a in out['unmapped_zones'] if isinstance(a, int))
	return out


def rewards(path):
	"""{quest: the XP its hand-in pays at the quest's own level}, as players' games paid it (QuestieTrace).
	Its neighbour xpDB-classic.lua, vanilla's numbers, is not read."""
	try:
		with open(path, encoding='utf-8') as fh:
			return {int(q): int(xp) for q, xp in re.findall(r'^QuestXP\.db\[(\d+)\] = \{\d+, ?(\d+)\}', fh.read(), re.M) if int(xp)}
	except FileNotFoundError:
		return {}


def side_parts(path):
	"""[(None, 'A' or 'H'; slice)]: where the quest fixes for everyone, the Alliance and the Horde stand in the file."""
	with open(path, encoding='utf-8') as fh:
		raw = fh.read()
	marks = sorted((raw.find(f'local questFixes{name} = {{'), side) for name, side in (('Alliance', 'A'), ('Horde', 'H')))
	marks = [(n, side) for n, side in marks if n >= 0]
	ends = [n for n, _ in marks] + [len(raw)]
	parts = [(None, slice(0, ends[0]))] + [(side, slice(n, ends[k + 1])) for k, (n, side) in enumerate(marks)]
	return sorted(parts, key=lambda x: x[0] or '')      # everyone, the Alliance, the Horde


def join_sides(rows):
	"""rows: {None: {quest: fields for everyone}, 'A': {...}, 'H': {...}} -> {quest: fields}. A side's own giver or
	taker joins the others; one that only a side's table names, with nothing for everyone else, is one more
	(`startedBy_add`), not the only one. Anything else is what stands for everyone, or what the first side says."""
	out = {i: dict(r) for i, r in rows[None].items()}
	for side, other in (('A', 'H'), ('H', 'A')):
		for i, r in rows[side].items():
			had = out.setdefault(i, {})
			for k, v in r.items():
				if k in ('startedBy', 'finishedBy') and k not in had and k not in (rows[other].get(i) or {}):
					k += '_add'
				if k in had and isinstance(v, list) and k != 'objectives':
					had[k] = had[k] + [x for x in v if x not in had[k]]
				else:
					had.setdefault(k, v)
	return out


_DUNGEON = re.compile(r'^\s*\[(\d+)\]\s*=\s*\{"([^"]+)",\s*(nil|\{[\d,\s]*\}),\s*(\d+),\s*\{(.*)\}\s*\},?')
_POINT = re.compile(r'\{\s*(\d+),\s*([\d.]+),\s*([\d.]+)\s*\}')
_PAIR = re.compile(r'^\s*\[(\d+)\]\s*=\s*(?:(\d+)|ZoneDB\.zoneIDs\.([A-Z0-9_]+))\s*,')


def dungeon_zones(root):
	"""QuestieDB's own table of Forever's dungeons and raids (support/Forever/Zones, kept by
	hand from the client's tables; GPL v3): which area each is, the areas its quests and people
	are filed under, the zone its door is in and where the door is.

	  dungeons [area] = {name, alt: [areas], parent: area, doors: [[uiMap, x, y], ...]}
	  area_of [any area or alt] = the dungeon's main area
	  instance_area [the game's instance id] = area
	  ui_map [area] = uiMap

	A door whose zone has no map of its own here is left out. Commented-out rows are not read."""
	base = os.path.join(root, 'support', 'Forever', 'Zones')
	zones = zone_ids(root)
	ui_map, instance_area = {}, {}
	for name, into in (('areaIdToUiMapId.lua', ui_map), ('instanceIdToAreaId.lua', instance_area)):
		try:
			with open(os.path.join(base, name), encoding='utf-8') as fh:
				for line in fh:
					m = _PAIR.match(_strip_comment(line)[0] + ",")
					if m:
						v = int(m.group(2)) if m.group(2) else zones.get(m.group(3))
						if v:
							into[int(m.group(1))] = v
		except OSError:
			pass
	dungeons, area_of = {}, {}
	try:
		with open(os.path.join(base, 'dungeons.lua'), encoding='utf-8') as fh:
			for line in fh:
				m = _DUNGEON.match(_strip_comment(line)[0])
				if not m:
					continue
				area = int(m.group(1))
				alt = [int(x) for x in re.findall(r'\d+', m.group(3))] if m.group(3) != 'nil' else []
				doors = []
				for z, x, y in _POINT.findall(m.group(5)):
					ui = ui_map.get(int(z))
					if ui:
						doors.append([ui, round(float(x), 1), round(float(y), 1)])
				dungeons[area] = {'name': m.group(2), 'alt': alt, 'parent': int(m.group(4)), 'doors': doors}
				for a in [area] + alt:
					area_of.setdefault(a, area)
	except OSError:
		pass
	return {'dungeons': dungeons, 'area_of': area_of, 'instance_area': instance_area, 'ui_map': ui_map}


def area_map(fdb):
	"""Area id -> the Forever open-world map, from forever-db's UI map placements."""
	out = {}
	for r in (fdb.get('umaa') or {}).values():
		if isinstance(r, list) and len(r) > 2 and r[2]:
			out.setdefault(r[2], r[0])
	return out


if __name__ == '__main__':
	import sys
	import read_foreverdb
	here = os.path.dirname(os.path.abspath(__file__))
	fdb = read_foreverdb.read(os.path.join(here, '..', '.sources', 'foreverdb'), {'umaa'})
	d = read(os.path.join(here, '..', '.sources', 'questiedb'), area_map(fdb))
	print({k: len(v) for k, v in d.items() if k != 'fixes'}, {k: len(v) for k, v in d['fixes'].items()})
	print('unmapped zones:', d['unmapped_zones'])
