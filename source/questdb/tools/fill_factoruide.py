"""fill_factoruide: fill the gaps still left after the other sources, from Factoruide's quest database.

Factoruide (https://github.com/brouznouf/factoruide, by brouznouf; commit pinned in sources.json) ships
data/forever.sqlite.zst, a compiled Forever quest database under GPL-3.0 (data/LICENSE; the code is MIT),
with the sources of every row in its `sources` columns. We take quest givers and hand-ins, quest and
NPC/object names and levels, and objective text, only where a field is still empty, and only from rows
that pass two checks:
  1. the row does not cite Wowhead;
  2. a row that cites QuestieDB without another independent source is dropped where QuestieDB's
     Wowhead-built delta-base (taint.py) touches that very fact.
What stays: rows from the game client's caches, players' collector sightings, VMaNGOS, cMaNGOS, pfQuest,
AllTheThings, EG Link, hand-made rows, and QuestieDB's own base data. Every field filled is marked
`factoruide` in `sources`. Not read: its spawn spots (zone areas, not Forever map frames) and its guide data.
Input: questdb/.sources/factoruide/forever.sqlite (fetch_factoruide.py puts it there).
"""
import os
import sqlite3

INDEP = {'client_cache', 'player_cache', 'collector', 'collector_seen', 'vmangos', 'pfquest', 'att', 'eg_link',
         'manual', 'cmangos'}


def _ok(sources, touched):
	s = {x for x in (sources or '').split(',') if x}
	if not s:                                  # nothing says where it came from: not taken
		return False
	if any(x.startswith('wowhead') for x in s):
		return False
	if touched and 'questie' in s and not (s & INDEP):
		return False
	return True


def read(root, wh=None, wh_pairs=None):
	"""Clean rows as {'rel': {(quest, role): [tags]}, 'quest': {id: row}, 'npc': {id: row}, 'object': {id: row}}."""
	path = os.path.join(root, 'forever.sqlite')
	if not os.path.exists(path):
		return None
	wh = wh or {'quest': {}, 'npc': {}, 'object': {}, 'item': {}}
	wh_pairs = wh_pairs or {'start': set(), 'end': set(), 'obj': set()}
	c = sqlite3.connect(path)
	out = {'rel': {}, 'quest': {}, 'npc': {}, 'object': {}, 'dropped': 0}
	att_start = {(q, f'{et}:{eid}') for q, et, eid in c.execute(
		"select quest_id, entity_type, entity_id from m_quest_relation where role = 'start' and sources = 'att'")}
	for q, role, et, eid, src in c.execute('select quest_id, role, entity_type, entity_id, sources from m_quest_relation'):
		if role not in ('start', 'end') or et not in ('npc', 'object', 'item'):
			continue
		tag = f'{et}:{eid}'
		if role == 'end' and src == 'att' and (q, tag) in att_start:
			out['dropped'] += 1                # AllTheThings lists a giver only: its "end" is a copy of its start, no evidence
			continue
		if _ok(src, (q, tag) in wh_pairs[role]):
			lst = out['rel'].setdefault((q, role), [])
			if tag not in lst:
				lst.append(tag)
		else:
			out['dropped'] += 1
	for qid, name, level, minlv, otext, src in c.execute(
			'select id, name, level, min_level, objectives_text, sources from m_quest'):
		t = wh['quest'].get(qid, {})
		if _ok(src, bool(t)):
			out['quest'][qid] = {'name': name if 'name' not in t else None,
			                     'level': level if 'questLevel' not in t else None,
			                     'min_level': minlv if 'requiredLevel' not in t else None,
			                     'objective_text': otext if 'objectivesText' not in t else None}
		else:
			out['dropped'] += 1
	for table, kind in (('m_npc', 'npc'), ('m_object', 'object')):
		for row in c.execute(f'select id, name, {"min_level, max_level, " if kind == "npc" else ""}sources from {table}'):
			i, name, src = row[0], row[1], row[-1]
			t = wh[kind].get(i, {})
			if _ok(src, bool(t)):
				r = {'name': name if 'name' not in t else None}
				if kind == 'npc' and 'minLevel' not in t and 'maxLevel' not in t:
					r['level'] = (row[2], row[3])
				out[kind][i] = r
			else:
				out['dropped'] += 1
	c.close()
	return out


def fill(quests, npc, obj, f, thin):
	st = {'start': 0, 'end': 0, 'name': 0, 'level': 0, 'min_level': 0, 'objective_text': 0, 'start_pos': 0, 'end_pos': 0,
	      'npc_name': 0, 'object_name': 0, 'npc_level': 0, 'dropped_wowhead': f['dropped']}

	def put(q, field, value):
		q[field] = value
		q.setdefault('sources', {})[field] = 'factoruide'
		st[field] += 1

	def place(tag):
		kind, i = tag.split(':')
		if kind == 'npc':
			return npc(int(i))
		if kind == 'object':
			return obj(int(i))
		return None

	for qid, q in quests.items():
		n = int(qid)
		for role, field in (('start', 'start'), ('end', 'end')):
			tags = f['rel'].get((n, role))
			if tags and not q.get(field):
				put(q, field, tags)
				if field == 'end':
					q.pop('end_guess', None)
					q.get('sources', {}).pop('end_guess', None)
		r = f['quest'].get(n)
		if r:
			if r['name'] and not q.get('name'):
				put(q, 'name', r['name'])
			if r['level'] and r['level'] > 0 and not q.get('level'):
				put(q, 'level', r['level'])
			if r['min_level'] and r['min_level'] > 0 and not q.get('min_level'):
				put(q, 'min_level', r['min_level'])
			if r['objective_text'] and not q.get('objective_text'):
				put(q, 'objective_text', r['objective_text'])
		if not q.get('start_pos'):
			for t in q.get('start', []):
				p = place(t)
				if p and p.get('pos'):
					put(q, 'start_pos', p['pos'][:3])
					break
		if not q.get('end_pos'):
			for t in q.get('end', []):
				p = place(t)
				if p and p.get('pos'):
					put(q, 'end_pos', p['pos'][:3])
					break
	for kind, getter in (('npc', npc), ('object', obj)):
		used = _used(quests, kind)
		for i, r in f[kind].items():
			if i not in used:
				continue
			rec = getter(i)
			if r.get('name') and not rec.get('name'):
				rec['name'] = r['name']
				st[kind + '_name'] += 1
			if kind == 'npc' and rec.get('level') is None and r.get('level') and r['level'][0]:
				lo, hi = r['level']
				rec['level'] = lo if lo == hi or not hi else [lo, hi]
				st['npc_level'] += 1
	return st


def _used(quests, kind):
	"""Ids of NPCs/objects the quests point at (as giver, taker or objective): only those get a record from here."""
	s = set()
	for q in quests.values():
		tags = list(q.get('start') or []) + list(q.get('end') or []) + [o['target'] for o in q.get('objectives') or []]
		s |= {int(t.split(':')[1]) for t in tags if t.startswith(kind + ':') and t.split(':')[1].isdigit()}
	return s
