"""read_cmangos: who gives and takes a quest, what it asks for and where the creatures stand, from cMaNGOS Classic-DB.

Source: https://github.com/cmangos/classic-db, Full_DB/ClassicDB_1_12_1_z2815.sql.gz (GPL v3; its COPYRIGHT.md says
the game's content stays Blizzard's). It is the emulator database of the original game, built from the game's own
data and long-standing server work, not from Wowhead or QuestieDB: it never held the Forever-only quests, but for
the vanilla ones it is an independent reading, which is why it can stand in for facts the Wowhead-derived delta-base
used to give (an item that starts a quest, a quest giver's name, who stands inside a dungeon).

Put the file at questdb/.sources/cmangos/ClassicDB_1_12_1_z2815.sql.gz (gitignored; pinned in sources.json). The
fishing scripts also take CMANGOS_DB, your copy of cmangos/classic-db or its Full_DB folder.

Read here: the four quest-relation tables, item_template.startquest, quest_template (required creatures, objects
and items, the item a quest hands you), and the creature and gameobject spawns. Nothing is guessed.
"""
import glob
import gzip
import os
import re

NAME = 'ClassicDB_1_12_1_z2815.sql.gz'
TABLES = ('creature_questrelation', 'creature_involvedrelation', 'gameobject_questrelation',
          'gameobject_involvedrelation', 'item_template', 'quest_template', 'creature', 'gameobject')


def path(root):
	return os.path.join(root, NAME)


NONE = ('no cMaNGOS database here: put ClassicDB_1_12_1_z2815.sql.gz in questdb/.sources/cmangos, or set CMANGOS_DB to '
        'your copy of https://github.com/cmangos/classic-db (questdb/sources.json says which one)')


def newest(src):
	"""The ClassicDB_*.sql.gz to read, or None: in CMANGOS_DB (a clone, or its Full_DB folder), else in src/cmangos."""
	own = os.environ.get('CMANGOS_DB')
	for d in ([os.path.join(own, 'Full_DB'), own] if own else []) + [os.path.join(src, 'cmangos')]:
		got = sorted(glob.glob(os.path.join(d, 'ClassicDB_*.sql.gz')))
		if got:
			return got[-1]


def _tuples(text, start):
	"""Yield every (...) row of one INSERT ... VALUES statement as a list of ints, floats, strings and None."""
	n = len(text)
	i = start
	while i < n:
		c = text[i]
		if c == '(':
			row, i = _row(text, i + 1)
			yield row
		elif c == ';':
			return
		else:
			i += 1


_NUM = re.compile(r'-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?')


def _row(text, i):
	row = []
	n = len(text)
	while i < n:
		c = text[i]
		if c == ')':
			return row, i + 1
		if c in ', ':
			i += 1
		elif c == "'":
			j = i + 1
			buf = []
			while j < n:
				d = text[j]
				if d == '\\' and j + 1 < n:
					buf.append(text[j + 1])
					j += 2
				elif d == "'":
					if j + 1 < n and text[j + 1] == "'":
						buf.append("'")
						j += 2
					else:
						break
				else:
					buf.append(d)
					j += 1
			row.append(''.join(buf))
			i = j + 1
		elif text.startswith('NULL', i):
			row.append(None)
			i += 4
		else:
			m = _NUM.match(text, i)
			if not m:
				i += 1
				continue
			s = m.group(0)
			row.append(float(s) if ('.' in s or 'e' in s or 'E' in s) else int(s))
			i = m.end()
	return row, i


def read(root):
	"""{'cstart','cend','ostart','oend': {id: [quest]}, 'istart': {item: [quest]}, 'req': {quest: {...}},
	'creature': {id: [(map, x, y, z)]}, 'object': {id: [(map, x, y, z)]}, 'title': {quest: name}} or None."""
	p = path(root)
	if not os.path.exists(p):
		return None
	cols, cur = {}, None
	out = {'cstart': {}, 'cend': {}, 'ostart': {}, 'oend': {}, 'istart': {}, 'req': {}, 'creature': {}, 'object': {}, 'title': {}}
	rel = {'creature_questrelation': 'cstart', 'creature_involvedrelation': 'cend',
	       'gameobject_questrelation': 'ostart', 'gameobject_involvedrelation': 'oend'}
	with gzip.open(p, 'rt', encoding='utf-8', errors='replace') as f:
		for line in f:
			if line.startswith('CREATE TABLE `'):
				cur = line.split('`')[1]
				if cur in TABLES:
					cols[cur] = []
				continue
			if cur and line.startswith('  `') and cur in cols:
				cols[cur].append(line.split('`')[1])
				continue
			if line.startswith(')'):
				cur = None
				continue
			if not line.startswith('INSERT INTO `'):
				continue
			table = line.split('`')[1]
			if table not in cols:
				continue
			start = line.index('VALUES') + 6
			if table in rel:
				for r in _tuples(line, start):
					out[rel[table]].setdefault(r[0], []).append(r[1])
			elif table == 'item_template':
				c = cols[table]
				ie, iq = c.index('entry'), c.index('startquest')
				for r in _tuples(line, start):
					if r[iq]:
						out['istart'].setdefault(r[ie], []).append(r[iq])
			elif table == 'quest_template':
				c = cols[table]
				ix = {k: c.index(k) for k in c}
				for r in _tuples(line, start):
					q = r[ix['entry']]
					rq = {'creature': [], 'object': [], 'item': [], 'src_item': r[ix['SrcItemId']] or None}
					for k in range(1, 5):
						t = r[ix[f'ReqCreatureOrGOId{k}']]
						if t and t > 0:
							rq['creature'].append(t)
						elif t and t < 0:
							rq['object'].append(-t)
						it = r[ix[f'ReqItemId{k}']]
						if it:
							rq['item'].append(it)
					out['req'][q] = rq
					out['title'][q] = r[ix['Title']]
			elif table in ('creature', 'gameobject'):
				c = cols[table]
				ii, im = c.index('id'), c.index('map')
				ix_, iy, iz = c.index('position_x'), c.index('position_y'), c.index('position_z')
				d = out['creature' if table == 'creature' else 'object']
				for r in _tuples(line, start):
					d.setdefault(r[ii], []).append((r[im], round(r[ix_], 1), round(r[iy], 1), round(r[iz], 1)))
	return out
