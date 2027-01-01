"""fill_polestar: fill the gaps still left after forever-db, from Polestar's open quest data.

Polestar (https://github.com/fitzforge/polestar) publishes its quest database as plain tables in
forever-db/data/*.jsonl; the tables read here are GPL-3.0-only (quest, quest_start, quest_end,
quest_objective). We take quest givers, hand-ins and objectives from them, what a quest pays, and that
it can be done again (the crafting writs: AllTheThings stopped saying it), and only where the sources
before left a field empty. Not read: its spawn points (world yards: turning them into the right zone
map needs zone borders, a box around Elwynn also holds Stormwind, and a review found 4% on the wrong
map), its prerequisite table (it flags breadcrumbs; forever-db's chains stay), its own layer
(mechanic, step, note: CC BY 4.0) and its guide routes. Spots come from the npc and object records
the other sources already placed. Every field filled is marked `polestar` in `sources`.
Input: questdb/.sources/polestar/data/ (fetch_polestar.py puts it there, pinned in sources.json).
"""
import json
import os
from collections import defaultdict


FOREVER = 20000     # quests Forever added are numbered above this; for the old ones our own sources' word stands


def _rows(path):
	out = []
	if os.path.exists(path):
		for line in open(path, encoding='utf-8'):
			line = line.strip()
			if line:
				out.append(json.loads(line))
	return out


def read(root):
	d = os.path.join(root, 'data')
	if not os.path.exists(os.path.join(d, 'quest.jsonl')):
		return None
	p = {'start': defaultdict(list), 'end': defaultdict(list), 'obj': defaultdict(list),
	     'quest': {r['id']: r for r in _rows(os.path.join(d, 'quest.jsonl'))}}
	for r in _rows(os.path.join(d, 'quest_start.jsonl')):
		p['start'][r['quest']].append(f"{r['kind']}:{r['id']}")
	for r in _rows(os.path.join(d, 'quest_end.jsonl')):
		p['end'][r['quest']].append(f"{r['kind']}:{r['id']}")
	for r in sorted(_rows(os.path.join(d, 'quest_objective.jsonl')), key=lambda r: (r['quest'], r.get('n', 0))):
		if r.get('target') is not None and (r['kind'] == 'kill' or (r['kind'] == 'talk' and r.get('count', 1) <= 1)):
			p['obj'][r['quest']].append(f"npc:{r['target']}")
		elif r.get('target') is not None and r['kind'] in ('item', 'object'):
			p['obj'][r['quest']].append(f"{r['kind']}:{r['target']}")
	return p


def fill(quests, npc, obj, p, thin, wh=None):
	"""`wh` = taint.pairs(): claims QuestieDB's Wowhead-built delta-base makes. Polestar merges QuestieDB,
	so a start, hand-in or objective that only that delta names is left out."""
	wh = wh or {'start': set(), 'end': set(), 'obj': set()}
	st = {'start': 0, 'end': 0, 'objectives': 0, 'start_pos': 0, 'end_pos': 0, 'zone': 0, 'xp': 0, 'repeatable': 0, 'dropped_wowhead': 0}

	def put(q, field, value):
		q[field] = value
		q.setdefault('sources', {})[field] = 'polestar'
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
		if n not in p['quest']:
			continue
		q.setdefault('sources', {})
		def clean(key, tags):
			keep = [t for t in tags if (n, t) not in wh[key]]
			st['dropped_wowhead'] += len(tags) - len(keep)
			return keep
		if n > FOREVER and p['quest'][n].get('repeatable') and not {'repeatable', 'daily'} & set(q.get('flags') or []):
			q['flags'] = sorted(set(q.get('flags') or []) | {'repeatable'})
			q['sources']['repeatable'] = 'polestar'
			st['repeatable'] += 1
		if not q.get('xp') and p['quest'][n].get('xp'):
			put(q, 'xp', p['quest'][n]['xp'])
		if not q.get('start') and p['start'].get(n):
			if clean('start', p['start'][n]):
				put(q, 'start', clean('start', p['start'][n]))
		if not q.get('end') and p['end'].get(n):
			if clean('end', p['end'][n]):
				put(q, 'end', clean('end', p['end'][n]))
			q.pop('end_guess', None)
			q['sources'].pop('end_guess', None)
		if not q.get('objectives') and p['obj'].get(n):
			keep = clean('obj', p['obj'][n])
			if keep:
				put(q, 'objectives', [{'target': t, 'source': 'polestar'} for t in keep])
		if not q.get('start_pos'):
			for t in q.get('start', []):
				r = place(t)
				if r and r.get('pos'):
					put(q, 'start_pos', r['pos'][:3])
					break
		if not q.get('end_pos'):
			for t in q.get('end', []):
				r = place(t)
				if r and r.get('pos'):
					put(q, 'end_pos', r['pos'][:3])
					break
		if not q.get('zone') and q.get('start_pos') and q['sources'].get('start_pos') == 'polestar':
			put(q, 'zone', q['start_pos'][0][0])
	return st
