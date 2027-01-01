"""fill_foreverdb: fill the gaps AllTheThings and pfQuest leave, from forever-db (GPL-3.0).

Only empty fields are filled. A field AllTheThings, pfQuest or the game client already
gave keeps its value, with one exception: on a quest that is new in Forever, a value that
came from pfQuest (vanilla 1.12) is replaced, because Forever reused some vanilla quest ids
for new quests (490 was "<UNUSED>" in vanilla, "Bounty: Gnarlpine Furbolg" in Forever).
Recorded/ and corrections/ are laid on top afterwards, so our own and recorded/ and corrections/ are laid on top afterwards, so our own
scans and hand fixes always win. Where forever-db disagrees with a value we already hold,
the disagreement is counted (not applied) so the report can show it.

Every field it fills is marked `foreverdb` in the record's `sources`.
"""
import json
import os

KIND = {'c': 'npc', 'o': 'object', 'i': 'item'}


def _tags(v):
	out = []
	for t in v or []:
		if isinstance(t, str) and t[:1] in KIND and t[1:].isdigit():
			tag = f'{KIND[t[0]]}:{int(t[1:])}'
			if tag not in out:
				out.append(tag)
	return out


def _spots(fdb, key):
	"""Forever map spots for 'c123' / 'o45': [[uiMap, x, y], ...] in 0-100 map units."""
	out = []
	for table in ('spm', 'spz'):
		for ui, xy in (fdb[table].get(key) or {}).items():
			if not isinstance(xy, list):
				continue
			for i in range(0, len(xy) - 1, 2):
				p = [int(ui), round(xy[i] / 10, 1), round(xy[i + 1] / 10, 1)]
				if p not in out:
					out.append(p)
		if out:
			return out
	return out


# Vanilla dungeons whose zone sits on a continent in the area table, so the area cannot name
# their own map: the game's instance map ids (stable since 1.x), by the name forever-db's
# entrance table uses.
INSTANCE_MAPS = {33: 'Shadowfang Keep', 34: 'The Stockade', 36: 'The Deadmines', 43: 'Wailing Caverns',
                 47: 'Razorfen Kraul', 48: 'Blackfathom Deeps', 70: 'Uldaman', 90: 'Gnomeregan',
                 109: 'The Temple of Atal\'Hakkar', 129: 'Razorfen Downs', 189: 'Scarlet Monastery',
                 209: "Zul'Farrak", 229: 'Blackrock Spire', 230: 'Blackrock Depths', 289: 'Scholomance',
                 329: 'Stratholme', 349: 'Maraudon', 389: 'Ragefire Chasm', 429: 'Dire Maul'}


def dungeon_doors(fdb):
	"""{dungeon map id: (name, [uiMap, x, y] entrance in 0-100)} from forever-db's area and
	dng tables (QuestieDB entrances). Open-world maps (those with UI map placements) are left
	out, and a map two dungeons share (Caverns of Time) is left out as unclear."""
	world = {r[1] for r in (fdb.get('umaa') or {}).values() if isinstance(r, list) and len(r) > 2}
	entrance = {}
	for aid, v in (fdb.get('dng') or {}).items():
		if isinstance(v, list) and len(v) >= 3 and isinstance(v[2], list) and len(v[2]) >= 3:
			entrance.setdefault(v[0], (v[0], [int(v[2][0]), round(v[2][1] / 10, 1), round(v[2][2] / 10, 1)]))
	by_map = {}
	for aid, v in (fdb.get('dng') or {}).items():
		a = (fdb.get('area') or {}).get(aid)
		if a and len(a) > 1 and a[1] not in world and v[0] in entrance:
			by_map.setdefault(a[1], set()).add(v[0])
	out = {m: entrance[next(iter(names))] for m, names in by_map.items() if len(names) == 1}
	for m, name in INSTANCE_MAPS.items():
		if m not in out and name in entrance:
			out[m] = entrance[name]
	return out


def wings():
	"""{spawn key: its own wing's (dungeon name, door)}, for a dungeon with a door per wing."""
	with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'hints', 'wings.json'), encoding='utf-8') as f:
		rows = json.load(f)['wings']
	return {f'{kind}{i}': (w['inside'], w['door']) for w in rows
	        for kind, field in (('c', 'npcs'), ('o', 'objects')) for i in w[field]}


def _door(fdb, key, doors):
	"""A giver or taker that stands only inside a dungeon: (dungeon name, its entrance)."""
	maps = {s[0] for s in (fdb.get('spw') or {}).get(key) or [] if isinstance(s, list) and s}
	if not maps or not all(m in doors for m in maps):
		return None
	names = {doors[m][0] for m in maps}
	return doors[next(iter(maps))] if len(names) == 1 else None


def _pairs(v):
	"""forever-db drop lists: flat {id, chance, id, chance} or [[id, chance], ...]."""
	if not v:
		return []
	if isinstance(v[0], list):
		return [tuple(x[:2]) for x in v if len(x) >= 2]
	return [(v[i], v[i + 1]) for i in range(0, len(v) - 1, 2)]


def _qx(r, field, idx):
	return r[idx[field]] if isinstance(r, list) and len(r) > idx[field] else None


def fill_xp(q, fdb, put=None):
	"""The quest's real experience reward (full, before the grey cut) where forever-db has it:
	route/pace.py and the route builder use it instead of their estimate."""
	r = (fdb.get('qrw') or {}).get(q['id'])
	xp = r[1] if isinstance(r, list) and len(r) > 1 and isinstance(r[1], int) else None
	if xp and xp > 0 and not q.get('xp'):
		if put:
			put(q, 'xp', xp)
		else:
			q['xp'] = xp
			q['sources']['xp'] = 'foreverdb'
		return True
	return False


def fill(quests, npc, obj, item, fdb, thin, qx_index):
	st = {'level': 0, 'pre_while_in_log': 0, 'min_level': 0, 'name': 0, 'end': 0, 'start': 0, 'start_pos': 0,
	      'objectives': 0, 'objective_text': 0, 'pre': 0, 'next': 0, 'exclusive': 0, 'zone': 0,
	      'npc_name': 0, 'npc_pos': 0, 'npc_faction': 0, 'object_name': 0, 'object_pos': 0,
	      'item_name': 0, 'item_sources': 0, 'replaced_vanilla': 0, 'pre_replaced': 0, 'progress_pos': 0, 'xp': 0,
	      'inside_dungeon': 0}
	doors, own = dungeon_doors(fdb), wings()
	disagree = {'level': [], 'end': []}

	def empty(q, field):
		# empty, or a vanilla guess on a quest Forever made new
		if not q.get(field):
			return True
		if q['sources'].get(field) == 'pfquest' and 'new_in_forever' in (q.get('flags') or []):
			st['replaced_vanilla'] += 1
			return True
		return False

	def put(q, field, value):
		q[field] = value
		q['sources'][field] = 'foreverdb'
		st[field] += 1

	def fill_npc(i):
		r = npc(i)
		f = fdb['npc'].get(i)
		if not r.get('name') and f and f[0]:
			r['name'] = f[0]
			st['npc_name'] += 1
		if r.get('level') is None and f and len(f) > 3 and f[2]:
			r['level'] = f[2] if f[2] == f[3] else [f[2], f[3]]
		if not r.get('faction') and fdb['nfac'].get(i):
			r['faction'] = fdb['nfac'][i]
			st['npc_faction'] += 1
		if not r.get('pos'):
			pos = _spots(fdb, f'c{i}')
			if pos:
				r['pos'], r['pos_source'] = thin(pos), 'foreverdb'
				st['npc_pos'] += 1
			else:   # stands inside a dungeon: its spot is the way in (the arrow leads to the door)
				d = _door(fdb, f'c{i}', doors) and (own.get(f'c{i}') or _door(fdb, f'c{i}', doors))
				if d:
					r['pos'], r['pos_source'], r['inside'] = [list(d[1])], 'foreverdb-door', d[0]
					st['inside_dungeon'] += 1
		return r

	def fill_obj(i):
		r = obj(i)
		f = fdb['obj'].get(i)
		if not r.get('name') and f and f[0]:
			r['name'] = f[0]
			st['object_name'] += 1
		if not r.get('pos'):
			pos = _spots(fdb, f'o{i}')
			if pos:
				r['pos'], r['pos_source'] = thin(pos), 'foreverdb'
				st['object_pos'] += 1
			else:   # stands inside a dungeon: its spot is the way in (the arrow leads to the door)
				d = _door(fdb, f'o{i}', doors) and (own.get(f'o{i}') or _door(fdb, f'o{i}', doors))
				if d:
					r['pos'], r['pos_source'], r['inside'] = [list(d[1])], 'foreverdb-door', d[0]
					st['inside_dungeon'] += 1
		return r

	def fill_item(i):
		r = item(i)
		f = fdb['item'].get(i)
		if not r.get('name') and f and f[0]:
			r['name'] = f[0]
			st['item_name'] += 1
		if not r.get('sources'):
			src = {}
			for n, ch in _pairs(fdb['drop'].get(i))[:20]:
				src[f'npc:{n}'] = round(ch / 100, 2) if ch else None
				fill_npc(n)
			for o, ch in _pairs(fdb['odrop'].get(i))[:20]:
				src[f'object:{o}'] = round(ch / 100, 2) if ch else None
				fill_obj(o)
			if src:
				r['sources'] = src
				st['item_sources'] += 1
		return r

	def fill_tag(tag):
		kind, i = tag.split(':')
		i = int(i)
		return {'npc': fill_npc, 'object': fill_obj, 'item': fill_item}.get(kind, lambda _: None)(i)

	for qid, q in quests.items():
		f = fdb['quest'].get(qid)
		x = fdb['qx'].get(qid)
		q.setdefault('sources', {})
		if f:
			name, level, minlv = (list(f) + [None, None, None])[:3]
			if name and q.get('name') != name and empty(q, 'name'):
				put(q, 'name', name)
			if level and level > 0:
				if q.get('level') != level and empty(q, 'level'):
					put(q, 'level', level)
				elif q['level'] != level:
					disagree['level'].append(qid)
			if not q.get('min_level') and minlv and minlv > 0:
				put(q, 'min_level', minlv)
		ends = _tags(fdb['qe'].get(qid))
		if ends:
			if set(ends) != set(q.get('end') or []) and empty(q, 'end'):
				put(q, 'end', ends)
				q.pop('end_guess', None)
				q['sources'].pop('end_guess', None)
			elif not set(ends) & set(q['end']):
				disagree['end'].append(qid)
		if not q.get('start'):
			gs = _tags(fdb['qg'].get(qid))
			if gs:
				put(q, 'start', gs)
		for t in q.get('start', []) + q.get('end', []):
			fill_tag(t)
		if not q.get('start_pos'):
			for t in q.get('start', []):
				r = fill_tag(t)
				if r and r.get('pos'):
					put(q, 'start_pos', r['pos'][:3])
					break
		if not q.get('end_pos'):
			for t in q.get('end', []):
				r = fill_tag(t)
				if r and r.get('pos'):
					q['end_pos'] = r['pos'][:3]
					q['sources']['end_pos'] = 'foreverdb'
					break
		# where players made progress on its objectives (Questicus recordings, 0-1000 map spots): the
		# fallback for an objective whose target we can't place
		sp = fdb.get('qsp', {}).get(qid)
		if sp and isinstance(sp, dict) and not q.get('progress_pos'):
			pts = []
			for ui, xy in sp.items():
				xy = list(xy) if isinstance(xy, (list, tuple)) else []
				for k in range(0, len(xy) - 1, 2):
					pts.append([int(ui), round(xy[k] / 10, 1), round(xy[k + 1] / 10, 1)])
			if pts:
				put(q, 'progress_pos', thin(pts, 12))
		qt = fdb['qtext'].get(qid) or {}
		if qt.get('o') and qt['o'] != q.get('objective_text') and empty(q, 'objective_text'):
			put(q, 'objective_text', qt['o'])
		if x is not None:
			vanilla_objs = q.get('objectives') and 'new_in_forever' in (q.get('flags') or []) and \
				all(o.get('source') == 'pfquest' for o in q['objectives'])
			# AllTheThings names the one you walk with as an escort's only goal (for the old ones too).
			# Where the walk leads, or who comes at you on it, says more: forever-db's answer takes its spot then.
			starts = q.get('start') or []
			escorted = q.get('objectives') and any(o['target'] in starts for o in q['objectives']) and all(
				o.get('source') == 'att' and (o['target'] in starts or o.get('have') == 'given_by_quest') for o in q['objectives'])
			if not q.get('objectives') or vanilla_objs or escorted:
				objs = []
				for field, kind in (('creatures', 'npc'), ('objects', 'object'), ('items', 'item')):
					for i in _qx(x, field, qx_index) or []:
						i = i[0] if isinstance(i, list) else i
						if isinstance(i, int):
							objs.append({'target': f'{kind}:{i}', 'source': 'foreverdb'})
				for ui, xy in (_qx(x, 'explore', qx_index) or {}).items() if isinstance(_qx(x, 'explore', qx_index), dict) else []:
					if isinstance(xy, list) and len(xy) >= 2:
						objs.append({'target': 'area:0', 'area': [[int(ui), round(xy[0] / 10, 1), round(xy[1] / 10, 1)]],
						             'source': 'foreverdb'})
				if escorted and not any(o['target'] not in starts and not (o.get('area') and any(
						a[0] == p[0] and abs(a[1] - p[1]) < 1 and abs(a[2] - p[2]) < 1 for a in o['area'] for p in (q.get('start_pos') or [])[:1])) for o in objs):
					objs = []                   # it only says where you meet them: nothing new
				if objs:
					if vanilla_objs:
						st['replaced_vanilla'] += 1
					put(q, 'objectives', objs)
			# QuestieDB: preQuestSingle = any one of them, preQuestGroup = all of them.
			# Its Forever flavour knows Forever's chains: where AllTheThings or pfQuest list other
			# prerequisites (older vanilla ones, or a loop: The Purple Ones needed Might Makes Right,
			# which needed it back), forever-db's wins. Where it lists none, theirs stay.
			sp, gp = _qx(x, 'pre_single', qx_index), _qx(x, 'pre_group', qx_index)
			single = [p for p in (sp if isinstance(sp, list) else [sp]) if isinstance(p, int) and p in quests and p != qid]
			group = [p for p in (gp if isinstance(gp, list) else [gp]) if isinstance(p, int) and p in quests and p != qid]
			fpre = group or single
			if fpre and set(fpre) != set(q.get('pre') or []):
				if q.get('pre'):
					st['pre_replaced'] += 1
				put(q, 'pre', fpre)
				if group or len(single) < 2:
					q['pre_required'] = None
					q['sources'].pop('pre_required', None)
				else:
					q['pre_required'] = 1
					q['sources']['pre_required'] = 'foreverdb'
			# an errand you may do again while another quest is in your log (The Dormant Shade, for Proving
			# Allegiance) waits on what that one waits on, never on handing that one in
			up = _qx(x, 'parent', qx_index)
			if 'repeatable' in (q.get('flags') or []) and isinstance(up, int) and up in quests and up in (q.get('pre') or []):
				put(q, 'pre', [p for p in q['pre'] if p != up] or [p for p in quests[up].get('pre') or [] if p != qid])
				st['pre_while_in_log'] += 1
			if not q.get('next'):
				nx = _qx(x, 'next', qx_index)
				if isinstance(nx, int) and nx in quests:
					put(q, 'next', [nx])
			if not q.get('exclusive'):
				ex = [p for p in (_qx(x, 'exclusive', qx_index) or []) if isinstance(p, int) and p in quests]
				if ex:
					put(q, 'exclusive', sorted(ex))
		# every objective's target and listed sources, whoever named it: an item AllTheThings
		# lists with no drop source, or a mob pfQuest knows with no Forever spot, gets
		# forever-db's (empty fields only, as everywhere). The map areas need them.
		for o in q.get('objectives') or []:
			if not o['target'].startswith('area:'):
				fill_tag(o['target'])
			for t in o.get('from') or []:
				if t.split(':')[0] in ('npc', 'object', 'item'):
					fill_tag(t)
		if not q.get('zone') and q.get('start_pos'):
			put(q, 'zone', q['start_pos'][0][0])
		fill_xp(q, fdb, put)
	only = sorted(k for k in fdb['quest'] if k not in quests)
	return {'filled': st, 'disagree': {k: len(v) for k, v in disagree.items()},
	        'disagree_examples': {k: v[:10] for k, v in disagree.items()}, 'only_in_foreverdb': len(only)}


def add_missing(quests, fdb):
	"""Quests forever-db has and AllTheThings and pfQuest don't (287 when first counted: many are
	Season of Discovery leftovers from QuestieDB, some are Forever's own). They go in set aside,
	like vanilla-only quests, so no route uses them until the recorder's scan says the game
	has them; fill() then gives them what forever-db knows. Returns the ids added."""
	added = []
	for qid in sorted(fdb['quest']):
		if qid in quests:
			continue
		quests[qid] = {'id': qid, 'name': None, 'level': None, 'min_level': None, 'races': None, 'classes': None,
		               'start': [], 'start_pos': [], 'end': [], 'objectives': [], 'objective_text': None,
		               'pre': [], 'pre_required': None, 'exclusive': [], 'next': [], 'skill': None, 'min_rep': None,
		               'turn_in_items': None, 'flags': ['foreverdb_only', 'vanilla_only'], 'faction': None,
		               'zone': None, 'instance': None, 'category': 'foreverdb', 'sources': {}}
		added.append(qid)
	return added
