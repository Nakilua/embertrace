"""dungeons.py: which dungeon or raid a quest belongs to, and who stands inside one.

  python3 questdb/tools/dungeons.py     (build.py runs it too; alone it refreshes data/dungeons.json
                                         and the `dungeons` field of data/quests.json)

A quest's dungeon used to be whatever AllTheThings filed it under. That misses the quests the game
itself types as dungeon or raid work, and it cannot say why. Here every link is a reason:

  kill / loot / object   an objective's creature, item or object exists only inside that instance
  start / end / drop     its giver or taker stands only in there, or it starts from an item that
                         only drops in there
  filed                  the game types it dungeon or raid work (EG Link's server description) and
                         files it under that dungeon's area (EG Link, QuestieDB)
  att                    AllTheThings lists it under that instance

"Inside" comes from what the game world holds, never from a guide:
  forever-db `spw`       world spawns per map; an instance's map id is the instance (GPL)
  EG Link                combat-log positions on an instance map, boss fights by encounter (CC BY 4.0)
  QuestieDB              NPCs and objects its Forever corrections file under a dungeon's area, and
                         its table of dungeon areas, instance ids and entrances (GPL)

Which instances Forever has (and which are raids) is Forever Dungeon Routes' list (GPL v3 or later, Data/ only).

Writes data/dungeons.json:
  instances  {instance id: {name, raid, lo, hi, journal, wings: [{key, name, lo, hi}], areas, doors}}
             journal = the id our quest data's `instance` field and Data/Side.lua use
             doors   = QuestieDB's entrances [[uiMap, x, y], ...] in 0-100 map units
  inside     {"npc:ID" | "object:ID": {instance id: {src: [...], pts: [[world x, world y], ...]}}}
             only things never seen outdoors; pts are world yards (x north, y west), may be empty
  bosses     {encounter id: {name, map, npcs, kills, runs, same_run, pts}} as players fought them
  names      {"npc:ID" | "object:ID": name} for everything in `inside`
  quests     {quest id: {instance id: [reasons]}}
and sets on every quest: dungeons = [instance ids, the surest first], and `instance` (the journal id)
where it was empty or where the evidence names another instance than AllTheThings did. Also sets
open = True / False where the live server was asked about the quest (server_says).
"""
import collections
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SRC = os.path.join(ROOT, '.sources')
DATA = os.path.join(ROOT, 'data')
KEEP = False      # what the Wowhead import touches is always cut out (taint.py says how)
FDR = os.path.join(SRC, 'dungeonroutes', 'ForeverDungeonRoutes', 'Data', 'Dungeons.lua')

# The game's instance id -> the adventure journal's id, where the two differ (the old world).
JOURNAL = {389: 226, 36: 63, 43: 240, 33: 64, 48: 227, 34: 238, 47: 234, 90: 231, 129: 233, 70: 239,
           209: 241, 349: 232, 109: 237, 230: 228, 229: 229, 289: 246, 329: 236, 429: 230, 189: 316, 249: 760}
# One instance, several wings: the name of the whole.
WHOLE = {189: 'Scarlet Monastery', 429: 'Dire Maul', 229: 'Blackrock Spire'}
DUNGEON, RAID = 81, 62      # the game's quest types (QuestInfo)
STRONG = ('kill', 'loot', 'object', 'start', 'end', 'drop')

_ENTRY = re.compile(r'\{\s*key\s*=\s*"(\w+)",\s*instanceID\s*=\s*(\d+),\s*floors\s*=\s*\{([^}]*)\},\s*'
                    r'levels\s*=\s*\{\s*(\d+),\s*(\d+)\s*\},(\s*raid\s*=\s*true,)?\s*name\s*=\s*"([^"]+)"')


def plain(name):
	return re.sub(r'[^a-z]', '', re.sub(r'^the ', '', (name or '').lower()))


def instances(path=FDR, names=None):
	"""Forever's dungeons and raids: {instance id: {name, raid, lo, hi, journal, wings}}. `names`
	are our own names by journal id (meta.json's instances): they win, so a page keeps its title."""
	with open(path, encoding='utf-8') as fh:
		found = _ENTRY.findall(fh.read())
	if len(found) < 30:
		raise ValueError(f'{path}: only {len(found)} dungeons read; has the file changed shape?')
	out = {}
	for key, iid, floors, lo, hi, raid, name in found:
		iid, lo, hi = int(iid), int(lo), int(hi)
		d = out.setdefault(iid, {'name': name, 'raid': bool(raid), 'lo': lo, 'hi': hi,
		                         'journal': JOURNAL.get(iid, iid), 'wings': []})
		d['lo'], d['hi'] = min(d['lo'], lo), max(d['hi'], hi)
		d['wings'].append({'key': key, 'name': name, 'lo': lo, 'hi': hi, 'floors': [int(f) for f in re.findall(r'\d+', floors)]})
	for iid, d in out.items():
		ours = (names or {}).get(str(d['journal'])) or (names or {}).get(d['journal'])
		d['name'] = WHOLE.get(iid) or ours or d['name']
	return out


def areas(dz, inst):
	"""QuestieDB's dungeon table joined to Forever's instances: ({area id: instance id},
	{instance id: [[uiMap, x, y], ...] entrances}). An area joins by its instance id, else by name."""
	by_name = {plain(d['name']): iid for iid, d in inst.items()}
	for iid, d in inst.items():
		for w in d['wings']:
			by_name.setdefault(plain(w['name']), iid)
	of, doors = {}, collections.defaultdict(list)
	for iid, area in (dz.get('instance_area') or {}).items():
		if int(iid) in inst:
			of[int(area)] = int(iid)
	for area, d in sorted((dz.get('dungeons') or {}).items()):
		iid = of.get(int(area)) or by_name.get(plain(d.get('name')))
		if not iid:
			continue
		of[int(area)] = iid
		for a in d.get('alt') or []:
			of.setdefault(int(a), iid)
		for p in d.get('doors') or []:
			if p not in doors[iid]:
				doors[iid].append(p)
	return of, dict(doors)


def _pairs(row):
	return [[row[i], row[i + 1]] for i in range(1, len(row) - 1, 2)]


def who_is_inside(fdb, qdb, eg, inst, area_of, npcs, objects, extra=None):
	"""{'npc:ID' | 'object:ID': {instance id: {'src': [...], 'pts': [[wx, wy], ...]}}} for what is
	only ever inside: something with a spawn outdoors as well is left out (it proves nothing)."""
	found = collections.defaultdict(dict)
	outdoors = set()
	floor_of = {f: iid for iid, d in inst.items() for w in d['wings'] for f in w.get('floors') or []}

	def add(tag, iid, src, pts=()):
		r = found[tag].setdefault(iid, {'src': [], 'pts': []})
		if src not in r['src']:
			r['src'].append(src)
		for p in pts:
			if p not in r['pts'] and len(r['pts']) < 40:
				r['pts'].append(p)

	for key, rows in ((fdb or {}).get('spw') or {}).items():
		tag = ('npc:' if key[0] == 'c' else 'object:') + key[1:]
		for row in rows or []:
			if not isinstance(row, list) or not row:
				continue
			if row[0] in inst:
				add(tag, row[0], 'foreverdb', _pairs(row))
			elif row[0] in (0, 1):
				outdoors.add(tag)
	for i, m in ((eg or {}).get('mobs') or {}).items():
		for mp, pts in (m.get('log') or {}).items():
			if mp in inst:
				add(f'npc:{i}', mp, 'eglink', pts)
		if m.get('pos'):
			outdoors.add(f'npc:{i}')
	for e in ((eg or {}).get('encounters') or {}).values():
		if e.get('map') in inst:
			for b in e.get('bosses') or []:
				add(f'npc:{b}', e['map'], 'eglink')
	# cMaNGOS spawns (inside_spawns.py): what the Wowhead cut took out of forever-db
	# comes back from sources that never had it from Wowhead
	spawns, spawn_outdoors, spawn_src = (extra or ({}, set(), {}))[:3]
	for tag, by in spawns.items():
		for mp, pts in by.items():
			if mp in inst:
				for s_ in spawn_src.get(tag, {}).get(mp) or ['cmangos']:
					add(tag, mp, s_, pts)
	outdoors |= spawn_outdoors
	for coll, kind in (('npcs', 'npc'), ('objects', 'object')):
		for i, area in (((qdb or {}).get('inside') or {}).get(coll) or {}).items():
			if area_of.get(area):
				add(f'{kind}:{i}', area_of[area], 'questiedb')
		# a spot of our own on an outdoor map (not the door standing in for it) is outdoors;
		# a spot on one of a dungeon's own floor maps is inside
		for i, r in (npcs if coll == 'npcs' else objects).items():
			if r.get('inside') or r.get('pos_source') == 'foreverdb-door':
				continue
			for p in r.get('pos') or []:
				if p[0] in floor_of:
					add(f'{kind}:{i}', floor_of[p[0]], str(r.get('pos_source') or 'ours'))
				else:
					outdoors.add(f'{kind}:{i}')
	names = {}
	for t in found:
		kind, _, i = t.partition(':')
		rec = ((fdb or {}).get('npc' if kind == 'npc' else 'obj') or {}).get(int(i))
		ours = (npcs if kind == 'npc' else objects).get(int(i)) or (npcs if kind == 'npc' else objects).get(i) or {}
		names[t] = ours.get('name') or (rec[0] if isinstance(rec, list) and rec else None) \
			or (((eg or {}).get('mobs') or {}).get(int(i)) or {}).get('name') if kind == 'npc' else (ours.get('name') or (rec[0] if isinstance(rec, list) and rec else None))
	return {t: v for t, v in found.items() if t not in outdoors}, names


def server_says(quests, eg):
	"""open = True / False on a quest the live server was asked about (EG Link's quest scan):
	it describes only quests that are open. Left off where nobody asked. Returns (open, closed)."""
	scan = (eg or {}).get('scan') or {}
	n = [0, 0]
	for qid, q in quests.items():
		q.pop('open', None)
		if int(qid) in (scan.get('open') or ()):
			q['open'] = True
			if q.get('in_client') is False:   # what our own client answered once, on an older build: the live server
				q['in_client'] = None           # handing it out since says otherwise (five came back this way)
			n[0] += 1
		elif int(qid) in (scan.get('closed') or ()):
			q['open'] = False
			n[1] += 1
	return tuple(n)


def bosses(eg, inst):
	out = {}
	for enc, e in sorted(((eg or {}).get('encounters') or {}).items()):
		if e.get('map') in inst:
			out[int(enc)] = {'name': e.get('name'), 'map': e['map'], 'npcs': e.get('bosses') or [],
			                 'kills': e.get('kills') or 0, 'runs': e.get('runs') or 0,
			                 'same_run': {int(k): v for k, v in (e.get('same_run') or {}).items()},
			                 'pts': [[round(p[1], 1), round(p[2], 1)] for p in e.get('world') or [] if p[0] == e['map']][:30]}
	return out


def _only(tags, inside):
	"""The one instance every one of these things is inside, or None."""
	seen = None
	for t in tags:
		at = set(inside.get(t) or ())
		if not at:
			return None
		seen = at if seen is None else seen & at
	return next(iter(seen)) if seen and len(seen) == 1 else None


def sources_of(item, items, eg):
	rec = items.get(int(item)) or items.get(str(item)) or {}
	out = set(rec.get('sources') or ())
	out |= set(((eg or {}).get('drops') or {}).get(int(item)) or ())
	return {t for t in out if str(t).startswith(('npc:', 'object:'))}


def settle(quests, items, inside, inst, area_of, eg=None, qdb=None, crafted=()):
	"""{quest id: {instance id: [reasons]}} for every quest with a link to an instance. `crafted`:
	items a recipe makes; a stray drop of one of those inside a dungeon proves nothing."""
	by_journal = {d['journal']: iid for iid, d in inst.items()}
	fixes = ((qdb or {}).get('fixes') or {}).get('quests') or {}
	traces = (qdb or {}).get('quests') or {}
	out = {}
	for qid, q in quests.items():
		why = collections.defaultdict(list)

		def add(iid, reason):
			if iid and reason not in why[iid]:
				why[iid].append(reason)

		for o in q.get('objectives') or []:
			t = str(o.get('target') or '')
			if o.get('extra'):
				continue        # a second source's guess at the same work, never the only proof
			if t.startswith('npc:'):
				add(_only([t], inside), f'kill:{t}')
			elif t.startswith('object:'):
				add(_only([t], inside), f'object:{t}')
			elif t.startswith('item:') and int(t[5:]) not in crafted:
				srcs = sources_of(t[5:], items, eg) | {s for s in o.get('from') or [] if str(s).startswith(('npc:', 'object:'))}
				if srcs:
					add(_only(sorted(srcs), inside), f'loot:{t}')
		for field, reason in (('start', 'start'), ('end', 'end')):
			tags = [t for t in q.get(field) or [] if str(t).startswith(('npc:', 'object:'))]
			if tags:
				add(_only(tags, inside), f'{reason}:{tags[0]}')
			for t in q.get(field) or []:
				if field == 'start' and str(t).startswith('item:'):
					srcs = sources_of(t[5:], items, eg)
					if srcs:
						add(_only(sorted(srcs), inside), f'drop:{t}')
		typed = q.get('info') in (DUNGEON, RAID)
		filed = {area_of.get(q.get('zone_area')): 'filed:eglink'}
		for rec, name in ((fixes.get(int(qid)) or fixes.get(str(qid)) or {}, 'zoneOrSort'), (traces.get(int(qid)) or {}, 'zone')):
			z = rec.get(name)
			if isinstance(z, int) and area_of.get(z):
				filed.setdefault(area_of[z], 'filed:questiedb')
		for iid, reason in filed.items():
			if iid and (typed or q.get('instance')):
				add(iid, reason)
		att = by_journal.get(q.get('instance')) if q.get('instance') and not (q.get('sources') or {}).get('instance') else None
		if att:
			add(att, 'att')     # even when the work is elsewhere: it is part of that dungeon's quest line
		if why:
			out[int(qid)] = {i: r for i, r in why.items()}
	return out


def order(why):
	"""Instance ids, the surest first: the most strong reasons, then filed, then AllTheThings alone."""
	def rank(i):
		r = why[i]
		return (-sum(1 for x in r if x.startswith(STRONG)), -sum(1 for x in r if x.startswith('filed')), i)
	return sorted(why, key=rank)


def apply(quests, npcs, objects, items, fdb, qdb, eg, meta=None, recipes=None, fdr=FDR, extra=None):
	"""Works it all out, marks the quests and returns data/dungeons.json's content."""
	inst = instances(fdr, (meta or {}).get('instances'))
	area_of, doors = areas((qdb or {}).get('dungeons') or {}, inst)
	inside, names = who_is_inside(fdb, qdb, eg, inst, area_of, npcs, objects, extra)
	opened = server_says(quests, eg)
	crafted = {m[0] for r in (recipes or {}).values() for m in r.get('makes') or [] if m}
	links = settle(quests, items, inside, inst, area_of, eg, qdb, crafted)
	by_journal = {d['journal']: iid for iid, d in inst.items()}
	moved = filled = 0
	for qid, q in quests.items():
		why = links.get(int(qid))
		ids = order(why) if why else []
		q.pop('dungeons', None)
		if ids:
			q['dungeons'] = ids
		if ids and not isinstance(q.get('sources'), dict):
			q['sources'] = {}
		src = q.get('sources') if isinstance(q.get('sources'), dict) else {}
		was = q.get('instance')
		if ids:
			j = inst[ids[0]]['journal']
			strong = any(x.startswith(STRONG) for x in why[ids[0]])
			# `instance` takes a quest off the leveling road, so it is filled only where something of
			# the quest is inside for sure. One merely filed under a dungeon (a lead-in, a walk to its
			# door) keeps its place on the road and is on the dungeon's page through `dungeons`.
			if not was and strong:
				q['instance'], src['instance'] = j, 'evidence'
				filled += 1
			elif was and was != j and why.get(by_journal.get(was)) == ['att'] and strong:
				q['instance'], src['instance'], src['instance_att'] = j, 'evidence', was
				moved += 1
	for iid, d in inst.items():
		d['areas'] = sorted(a for a, i in area_of.items() if i == iid)
		d['doors'] = doors.get(iid) or []
	return {
		'instances': {str(i): d for i, d in sorted(inst.items())},
		'inside': {t: {str(i): r for i, r in sorted(v.items())} for t, v in sorted(inside.items())},
		'names': {t: names[t] for t in sorted(inside) if names.get(t)},
		'bosses': {str(k): v for k, v in bosses(eg, inst).items()},
		'quests': {str(q): {str(i): r for i, r in sorted(w.items())} for q, w in sorted(links.items())},
		'report': {'instances': len(inst), 'inside': len(inside), 'quests': len(links), 'filled': filled, 'moved': moved,
		           'server_open': opened[0], 'server_closed': opened[1]},
	}


def main():
	sys.path.insert(0, HERE)
	import read_eglink
	import read_foreverdb
	import read_questiedb
	import taint

	def load(name):
		with open(os.path.join(DATA, name), encoding='utf-8') as fh:
			return json.load(fh)

	quests, npcs, objects, items, meta, recipes = (load(n) for n in ('quests.json', 'npcs.json', 'objects.json', 'items.json', 'meta.json', 'recipes.json'))
	fdb = read_foreverdb.read(os.path.join(SRC, 'foreverdb'))
	taint.apply(fdb, os.path.join(SRC, 'questiedb'), KEEP)   # the same cut build.py makes
	qdb = read_questiedb.read(os.path.join(SRC, 'questiedb'), read_questiedb.area_map(fdb))
	eg = read_eglink.read(os.path.join(SRC, 'eglink'))
	# a rerun starts from what AllTheThings said, not from our own last answer
	for q in quests.values():
		if (q.get('sources') or {}).get('instance') == 'evidence':
			q['sources'].pop('instance')
			q['instance'] = q['sources'].pop('instance_att', None)
	import inside_spawns
	extra = inside_spawns.read(SRC, {int(i) for i in instances(FDR, (meta or {}).get('instances'))})
	out = apply(quests, npcs, objects, items, fdb, qdb, eg, meta, recipes, extra=extra)
	import build
	build.dump('dungeons.json', out)
	build.dump('quests.json', {int(k): v for k, v in quests.items()})
	print('dungeons:', out['report'])
	return out


if __name__ == '__main__':
	main()
