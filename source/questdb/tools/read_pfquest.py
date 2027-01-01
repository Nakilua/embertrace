"""Read pfQuest's vanilla database (MIT, (c) 2017-2021 Eric Mauser (Shagu)).

Positions in pfQuest are [x, y, zoneID, respawn] where zoneID is the game's
AreaTable id of the zone (Durotar = 14). build.py turns those into uiMap ids.
"""
import os

import lualit

RACE_BITS = {1: 1, 2: 2, 4: 3, 8: 4, 16: 5, 32: 6, 64: 7, 128: 8}
CLASS_BITS = {1: 1, 2: 2, 4: 3, 8: 4, 16: 5, 64: 7, 128: 8, 256: 9, 1024: 11}
ALLIANCE_RACES, HORDE_RACES = {1, 3, 4, 7}, {2, 5, 6, 8}


def _mask(v, bits):
	if not isinstance(v, int) or v <= 0:
		return None
	ids = sorted(i for b, i in bits.items() if v & b)
	return ids or None


def _load(path):
	d = lualit.parse_assignments(open(path, encoding='utf-8').read())
	return next(iter(d.values()))


def _refs(v):
	"""{"U"={..},"O"={..},"I"={..},"A"={..}} -> ['npc:1', 'object:2', 'item:3', 'area:4']"""
	out = []
	if isinstance(v, dict):
		for k, kind in (('U', 'npc'), ('O', 'object'), ('I', 'item'), ('A', 'area')):
			for x in v.get(k) or []:
				if isinstance(x, int):
					tag = f'{kind}:{x}'
					if tag not in out:
						out.append(tag)
	return out


def _pos(coords):
	out = []
	for c in coords or []:
		if isinstance(c, list) and len(c) >= 3 and c[0] is not None and c[0] >= 0:
			out.append([c[2], round(float(c[0]), 1), round(float(c[1]), 1)])
	return out


def read(pf_root):
	db = os.path.join(pf_root, 'db')
	q, qn = _load(os.path.join(db, 'quests.lua')), _load(os.path.join(db, 'enUS', 'quests.lua'))
	u, un = _load(os.path.join(db, 'units.lua')), _load(os.path.join(db, 'enUS', 'units.lua'))
	o, on = _load(os.path.join(db, 'objects.lua')), _load(os.path.join(db, 'enUS', 'objects.lua'))
	it, itn = _load(os.path.join(db, 'items.lua')), _load(os.path.join(db, 'enUS', 'items.lua'))
	zn = _load(os.path.join(db, 'enUS', 'zones.lua'))
	zd = _load(os.path.join(db, 'zones.lua'))
	at = _load(os.path.join(db, 'areatrigger.lua'))
	reflo = _load(os.path.join(db, 'refloot.lua'))

	quests = {}
	for qid, r in q.items():
		if not isinstance(r, dict):
			continue
		names = qn.get(qid) or {}
		races = _mask(r.get('race'), RACE_BITS)
		fac = None
		if races:
			s = set(races)
			fac = 'A' if s <= ALLIANCE_RACES else 'H' if s <= HORDE_RACES else None
			if s in (ALLIANCE_RACES, HORDE_RACES):
				races = None  # the whole faction: say it with faction alone
		quests[qid] = {
			'id': qid,
			'name': names.get('T'),
			'objective_text': names.get('O'),
			'level': r.get('lvl'),
			'min_level': r.get('min'),
			'faction': fac,
			'races': races,
			'classes': _mask(r.get('class'), CLASS_BITS),
			'start': _refs(r.get('start')),
			'end': _refs(r.get('end')),
			'objectives': _refs(r.get('obj')),
			'pre': [x for x in (r.get('pre') or []) if isinstance(x, int)],
			'next': r.get('next') if isinstance(r.get('next'), int) else None,
			'exclusive': [x for x in (r.get('close') or []) if isinstance(x, int)],
			'skill': r.get('skill') if isinstance(r.get('skill'), int) else None,
			'event': r.get('event'),
		}

	npcs = {}
	for nid, r in u.items():
		if isinstance(r, dict):
			npcs[nid] = {'name': un.get(nid), 'level': r.get('lvl'), 'rank': r.get('rnk'),
			             'faction': r.get('fac'), 'pos': _pos(r.get('coords'))}
	objects = {}
	for oid, r in o.items():
		if isinstance(r, dict):
			objects[oid] = {'name': on.get(oid), 'faction': r.get('fac'), 'pos': _pos(r.get('coords'))}
	items = {}
	for iid, r in it.items():
		if not isinstance(r, dict):
			r = {}
		drops = {}
		for k, kind in (('U', 'npc'), ('O', 'object'), ('V', 'vendor')):
			for src, chance in (r.get(k) or {}).items():
				drops[f'{kind}:{src}'] = chance
		for ref in (r.get('R') or {}):
			for k, kind in (('U', 'npc'), ('O', 'object')):
				for src, chance in ((reflo.get(ref) or {}).get(k) or {}).items():
					drops.setdefault(f'{kind}:{src}', chance)
		items[iid] = {'name': itn.get(iid), 'sources': drops}
	areas = {}
	for aid, r in at.items():
		if isinstance(r, dict):
			areas[aid] = {'pos': _pos(r.get('coords'))}
	zones = {zid: {'name': zn.get(zid), 'continent': (zd.get(zid) or [None])[0]} for zid in zn}
	return {'quests': quests, 'npcs': npcs, 'objects': objects, 'items': items, 'areas': areas, 'zones': zones}


if __name__ == '__main__':
	import sys
	d = read(sys.argv[1])
	print({k: len(v) for k, v in d.items()})
