"""taint: find what forever-db holds only because QuestieDB's generated delta-base says so, and take it out.

Nothing that rests on Wowhead stays in the quest data, and this is how we keep it out.
forever-db merges QuestieDB's Forever data, and QuestieDB's generated delta-base
(src/corrections/Forever/generated/foreverBase{Quest,Npc,Object,Item}.lua) was built by the Questie team
from Wowhead's Forever pages: every entry in those files carries a wowhead.com/forever comment.
forever-db keeps no per-row origin, so we cannot tell which of its values came from there. We take the
safe side: every (entity, field) the delta touches is treated as Wowhead-derived and is removed from what
forever-db gives us. List fields are cut by the ids the delta names (pair by pair), scalar fields are
emptied, spawn spots of a touched NPC or object are dropped whole. A clean source (AllTheThings, pfQuest,
EG Link, QuestieDB traces, cMaNGOS, VMaNGOS, recordings) that holds the same fact still gives it.

The delta files are read straight from the pinned QuestieDB checkout, so the cut is reproducible.
"""
import os
import re

FILES = {'quest': 'foreverBaseQuest.lua', 'npc': 'foreverBaseNpc.lua', 'object': 'foreverBaseObject.lua',
         'item': 'foreverBaseItem.lua'}
# forever-db's tables that hold facts the delta touches: whoever reads one of these calls apply() right after
CUT = ('quest', 'qg', 'qe', 'qx', 'qtext', 'npc', 'obj', 'nfac', 'spm', 'spz', 'spw', 'item', 'drop', 'odrop', 'idrop', 'gnode')
ENTRY = re.compile(r'^        \[(\d+)\] = \{')
FIELD = re.compile(r'^            \[(?:quest|npc|object|item)Keys\.(\w+)\] = (.*?),?\s*$')


def _lua_value(text):
	"""{{1, 2}, nil, {3}} -> [[1, 2], None, [3]]; anything that is not a plain number table -> None."""
	toks = re.findall(r'\{|\}|nil|-?\d+(?:\.\d+)?|,|[A-Za-z_][\w.]*|"[^"]*"|\S', text)
	pos = 0

	def val():
		nonlocal pos
		t = toks[pos]
		if t == '{':
			pos += 1
			out = []
			while toks[pos] != '}':
				if toks[pos] == ',':
					pos += 1
					continue
				out.append(val())
			pos += 1
			return out
		pos += 1
		if t == 'nil':
			return None
		if re.fullmatch(r'-?\d+', t):
			return int(t)
		return t
	try:
		return val()
	except IndexError:
		return None


def _ints(v):
	if isinstance(v, int):
		return [v]
	if isinstance(v, list):
		return [i for x in v for i in _ints(x)]
	return []


def load(src_root):
	"""{kind: {id: {field: parsed value}}} from the generated delta-base files, or None if absent."""
	base = os.path.join(src_root, 'src', 'corrections', 'Forever', 'generated')
	out = {}
	for kind, fn in FILES.items():
		path = os.path.join(base, fn)
		if not os.path.exists(path):
			return None
		cur = None
		d = out[kind] = {}
		with open(path, encoding='utf-8') as fh:
			for line in fh:
				m = ENTRY.match(line)
				if m:
					cur = d.setdefault(int(m.group(1)), {})
					continue
				m = FIELD.match(line)
				if m and cur is not None:
					cur[m.group(1)] = _lua_value(m.group(2))
	return out


def _cut_tags(table, qid, tags):
	v = table.get(qid)
	if not v or not isinstance(v, list):
		return 0
	keep = [t for t in v if t not in tags]
	n = len(v) - len(keep)
	if n:
		if keep:
			table[qid] = keep
		else:
			del table[qid]
	return n


def _cut_pairs(v, ids):
	"""forever-db drop lists, flat {id, chance, ...} or [[id, chance], ...], without the ids."""
	if not v:
		return v, 0
	if isinstance(v[0], list):
		keep = [x for x in v if x[0] not in ids]
		return keep, len(v) - len(keep)
	keep = []
	for i in range(0, len(v) - 1, 2):
		if v[i] not in ids:
			keep += [v[i], v[i + 1]]
	return keep, (len(v) - len(keep)) // 2


def apply(fdb, src_root, keep=False):
	"""Load the delta and purge it from `fdb`; the one call every reader of forever-db makes. Stops the build
	when the delta files are missing (a build that cannot tell what is Wowhead's must not go on), unless
	`keep`, which leaves the cut out to see what it takes. Returns (taint or None, counts or None)."""
	if keep:
		return None, None
	t = load(src_root)
	if t is None:
		raise SystemExit('taint: QuestieDB\'s generated delta-base files are missing under ' + str(src_root) +
		                 ': cannot take the Wowhead-derived rows out of forever-db. Fetch questiedb (build.py without --offline).')
	return t, purge(fdb, t)


def purge(fdb, taint):
	"""Remove the delta-base's facts from the forever-db tables in place. Returns counts per kind of cut."""
	st = {}
	for t in CUT:
		fdb.setdefault(t, {})

	def bump(k, n=1):
		st[k] = st.get(k, 0) + n

	tag = {'npc': 'c', 'object': 'o', 'item': 'i'}
	qx_i = {'races': 0, 'classes': 1, 'zone': 10, 'rep': 14, 'source_item': 17, 'min_rep': 18}

	def qx_clear(qid, idx):
		r = fdb['qx'].get(qid)
		if isinstance(r, list) and len(r) > idx and r[idx] is not None:
			r[idx] = None
			bump('quest_' + str(idx))

	for qid, fs in taint['quest'].items():
		row = fdb['quest'].get(qid)
		if isinstance(row, list):
			if 'name' in fs and row and row[0] is not None:
				row[0] = None
				bump('quest_name')
			if 'questLevel' in fs and len(row) > 1 and row[1] is not None:
				row[1] = None
				bump('quest_level')
			if 'requiredLevel' in fs and len(row) > 2 and row[2] is not None:
				row[2] = None
				bump('quest_min_level')
		for fld, table in (('startedBy', 'qg'), ('startedBy_add', 'qg'), ('finishedBy', 'qe'), ('finishedBy_add', 'qe')):
			v = fs.get(fld)
			if isinstance(v, list):
				tags = set()
				for k, group in zip('coi', v + [None] * 3):
					tags |= {f'{k}{i}' for i in _ints(group)}
				bump('quest_' + table, _cut_tags(fdb[table], qid, tags))
		if 'objectives' in fs and isinstance(fs['objectives'], list):
			r = fdb['qx'].get(qid)
			if isinstance(r, list):
				for group, idx in zip(fs['objectives'], (7, 8, 9)):
					ids = set(_ints(group))
					if ids and len(r) > idx and isinstance(r[idx], list):
						keep = [x for x in r[idx] if (x[0] if isinstance(x, list) else x) not in ids]
						bump('quest_objectives', len(r[idx]) - len(keep))
						r[idx] = keep or None
		if 'objectivesText' in fs:
			qt = fdb['qtext'].get(qid)
			if isinstance(qt, dict) and ('o' in qt or 'ot' in qt):
				qt.pop('o', None)
				qt.pop('ot', None)
				bump('quest_objective_text')
		if 'zoneOrSort' in fs:
			qx_clear(qid, qx_i['zone'])
		if 'requiredRaces' in fs:
			qx_clear(qid, qx_i['races'])
		if 'requiredClasses' in fs:
			qx_clear(qid, qx_i['classes'])
		if 'reputationReward' in fs or 'reputationReward_add' in fs:
			qx_clear(qid, qx_i['rep'])
		if 'sourceItemId' in fs:
			qx_clear(qid, qx_i['source_item'])

	for kind, tbl in (('npc', 'npc'), ('object', 'obj')):
		for i, fs in taint[kind].items():
			row = fdb[tbl].get(i)
			if isinstance(row, list):
				if 'name' in fs and row and row[0] is not None:
					row[0] = None
					bump(kind + '_name')
				if kind == 'npc':
					if 'minLevel' in fs and len(row) > 2 and row[2] is not None:
						row[2] = None
						bump('npc_level')
					if 'maxLevel' in fs and len(row) > 3 and row[3] is not None:
						row[3] = None
						bump('npc_max_level')
			if kind == 'npc' and 'friendlyToFaction' in fs and fdb['nfac'].pop(i, None) is not None:
				bump('npc_faction')
			if 'spawns' in fs:
				key = f'{tag[kind]}{i}'
				gone = [fdb[t].pop(key, None) for t in ('spm', 'spz', 'spw')]   # all three: spots fall back from spm to spz
				if any(x is not None for x in gone):
					bump(kind + '_spots')
			for fld, table in (('questStarts', 'qg'), ('questStarts_add', 'qg'), ('questEnds', 'qe'), ('questEnds_add', 'qe')):
				for qid in _ints(fs.get(fld)):
					bump('quest_' + table, _cut_tags(fdb[table], qid, {f'{tag[kind]}{i}'}))

	for i, fs in taint['item'].items():
		row = fdb['item'].get(i)
		if 'name' in fs and isinstance(row, list) and row and row[0] is not None:
			row[0] = None
			bump('item_name')
		for fld, table in (('npcDrops', 'drop'), ('npcDrops_add', 'drop'), ('objectDrops', 'odrop'), ('objectDrops_add', 'odrop'),
		                   ('itemDrops', 'idrop'), ('itemDrops_add', 'idrop')):
			ids = set(_ints(fs.get(fld)))
			if ids and fdb[table].get(i):
				keep, n = _cut_pairs(fdb[table][i], ids)
				if n:
					bump('item_' + table, n)
					if keep:
						fdb[table][i] = keep
					else:
						del fdb[table][i]
		for oid in set(_ints(fs.get('objectDrops')) + _ints(fs.get('objectDrops_add'))):      # the same fact, listed by the node
			holds = (fdb['gnode'].get(oid) or {}).get('i') or []
			if i in holds:
				fdb['gnode'][oid]['i'] = [x for x in holds if x != i]
				bump('item_gnode')
		sq = fs.get('startQuest')
		if isinstance(sq, int):
			bump('quest_qg', _cut_tags(fdb['qg'], sq, {f'i{i}'}))
	# a quest the delta touched and forever-db now knows nothing about is not a quest it has
	for qid in [k for k, r in fdb['quest'].items()
	            if k in taint['quest'] and not any(isinstance(x, (str, int)) and x not in (None, 0) for x in (r or []))]:
		if not fdb['qe'].get(qid) and not fdb['qg'].get(qid) and not fdb['qx'].get(qid):
			del fdb['quest'][qid]
			bump('quest_row_gone')
	return st


def pairs(taint):
	"""The delta's claims as {'start': {(quest, 'npc:12')}, 'end': {...}, 'obj': {...}}, to check other sources against."""
	kn = {'c': 'npc', 'o': 'object', 'i': 'item'}
	out = {'start': set(), 'end': set(), 'obj': set()}
	for qid, fs in taint['quest'].items():
		for fld, key in (('startedBy', 'start'), ('startedBy_add', 'start'), ('finishedBy', 'end'), ('finishedBy_add', 'end')):
			v = fs.get(fld)
			if isinstance(v, list):
				for k, group in zip('coi', v + [None] * 3):
					out[key] |= {(qid, f'{kn[k]}:{i}') for i in _ints(group)}
		v = fs.get('objectives')
		if isinstance(v, list):
			for k, group in zip('coi', v + [None] * 3):
				out['obj'] |= {(qid, f'{kn[k]}:{i}') for i in _ints(group)}
	for kind, tg in (('npc', 'npc'), ('object', 'object')):
		for i, fs in taint[kind].items():
			for fld, key in (('questStarts', 'start'), ('questStarts_add', 'start'), ('questEnds', 'end'), ('questEnds_add', 'end')):
				out[key] |= {(q, f'{tg}:{i}') for q in _ints(fs.get(fld))}
	for i, fs in taint['item'].items():
		if isinstance(fs.get('startQuest'), int):
			out['start'].add((fs['startQuest'], f'item:{i}'))
	return out
