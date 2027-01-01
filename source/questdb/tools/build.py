"""build.py: make Embertrace's quest database for WoW: Forever.

  python questdb/tools/build.py            fetch the pinned sources, build, audit
  python questdb/tools/build.py --offline  use questdb/.sources as it is
  --without-foreverdb                      leave forever-db out, to see what it adds

Inputs (all permissive, pinned in questdb/sources.json):
  AllTheThings (MIT)  what exists in Forever: quests, givers, positions, levels,
                      prerequisites, objectives, new zones
  pfQuest (MIT)       vanilla detail: names, objective text, turn-ins, mob and
                      object spawns, item drop sources
  forever-db (GPL-3.0) fills only what the two above leave empty: Forever quest levels,
                      turn-ins, objectives, names, spots (QuestieDB Forever + MaNGOS merge)
  questdb/client/     facts from the game client's own tables (tools/client_tables.py):
                      what recipes make, reagents, skill-up colours, flight routes
  recorded play       what our own play saw in game (ours; not part of this copy)
  questdb/corrections/ hand fixes (ours), applied last

Output (our own format, see questdb/FORMAT.md): questdb/data/*.json, then the
coverage audit in questdb/COVERAGE.md and questdb/data/coverage.json.
"""
import collections
import glob
import json
import math
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)

import crosswalk  # noqa: E402
import read_att  # noqa: E402
import read_att_trades  # noqa: E402
import fill_foreverdb  # noqa: E402
import fill_polestar  # noqa: E402
import fill_factoruide  # noqa: E402
import inside_spawns  # noqa: E402
import item_starts  # noqa: E402
import taint  # noqa: E402
import read_foreverdb  # noqa: E402
import read_pfquest  # noqa: E402
import dungeons  # noqa: E402
import read_eglink  # noqa: E402
import read_questiedb  # noqa: E402
import observed  # noqa: E402

SRC = os.path.join(ROOT, '.sources')
OUT = os.path.join(ROOT, 'data')
KEEP = False      # what the Wowhead import touches is always cut out (taint.py says how)

# uiMaps that are new in Forever. Names are from Blizzard's announcements; the
# map ids are where AllTheThings files each zone's quests (checked by quest
# counts and lore text, Nov 25 2026).
NEW_MAPS = {2521: "Zephras Isle", 2548: "Riverglades", 2652: "Shen'dralas", 2482: "Mount Hyjal"}
# Vanilla zone names by uiMap id (the ids the Forever client uses).
MAP_NAMES = {
	1411: 'Durotar', 1412: 'Mulgore', 1413: 'The Barrens', 1416: 'Alterac Mountains', 1417: 'Arathi Highlands',
	1418: 'Badlands', 1419: 'Blasted Lands', 1420: 'Tirisfal Glades', 1421: 'Silverpine Forest', 1422: 'Western Plaguelands',
	1423: 'Eastern Plaguelands', 1424: 'Hillsbrad Foothills', 1425: 'The Hinterlands', 1426: 'Dun Morogh', 1427: 'Searing Gorge',
	1428: 'Burning Steppes', 1429: 'Elwynn Forest', 1430: 'Deadwind Pass', 1431: 'Duskwood', 1432: 'Loch Modan',
	1433: 'Redridge Mountains', 1434: 'Stranglethorn Vale', 1435: 'Swamp of Sorrows', 1436: 'Westfall', 1437: 'Wetlands',
	1438: 'Teldrassil', 1439: 'Darkshore', 1440: 'Ashenvale', 1441: 'Thousand Needles', 1442: 'Stonetalon Mountains',
	1443: 'Desolace', 1444: 'Feralas', 1445: 'Dustwallow Marsh', 1446: 'Tanaris', 1447: 'Azshara',
	1448: 'Felwood', 1449: "Un'Goro Crater", 1450: 'Moonglade', 1451: 'Silithus', 1452: 'Winterspring',
	1453: 'Stormwind City', 1454: 'Orgrimmar', 1455: 'Ironforge', 1456: 'Thunder Bluff', 1457: 'Darnassus',
	1458: 'Undercity', 1459: 'Alterac Valley', 1460: 'Warsong Gulch', 1461: 'Arathi Basin',
}
# Containers that are not zones a quest belongs to.
ALLIANCE, HORDE = {1, 3, 4, 7, 95}, {2, 5, 6, 8, 96}     # race ids, with Forever's Skyborne (95 and 96)
CONTINENTS = {1414: 'Kalimdor', 1415: 'Eastern Kingdoms'}
# Vanilla dungeons and raids by AllTheThings instance id (the Encounter Journal id).
INSTANCES = {
	63: 'The Deadmines', 64: 'Shadowfang Keep', 226: 'Ragefire Chasm', 227: 'Blackfathom Deeps',
	228: 'Blackrock Depths', 229: 'Blackrock Spire', 230: 'Dire Maul', 231: 'Gnomeregan', 232: 'Maraudon',
	233: 'Razorfen Downs', 234: 'Razorfen Kraul', 236: 'Stratholme', 237: 'The Temple of Atal\'Hakkar',
	238: 'The Stockade', 239: 'Uldaman', 240: 'Wailing Caverns', 241: "Zul'Farrak", 246: 'Scholomance',
	316: 'Scarlet Monastery', 760: "Onyxia's Lair",
}


def forever_instances(att_root):
	"""Forever's own dungeons (City of Dalaran, The Drowned City, ...), named from the
	AllTheThings source: instanceroot(2959, {	-- City of Dalaran"""
	out = {}
	d = os.path.join(att_root, '.contrib', '.db', 'forever', 'dungeons & raids')
	for fn in sorted(os.listdir(d)) if os.path.isdir(d) else []:
		with open(os.path.join(d, fn), encoding='utf-8') as fh:
			for m in re.finditer(r'instanceroot\((\d+),\s*\{\s*--\s*([^\n]+)', fh.read()):
				out.setdefault(int(m.group(1)), m.group(2).strip())
	return out


# Starting sub-zones AllTheThings files separately; they count under their parent zone.
SUBZONE_PARENT = {461: 1411, 462: 1412, 460: 1438, 427: 1426, 425: 1429, 465: 1420}


def sh(*args, cwd=None):
	subprocess.run(args, cwd=cwd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def fetch(sources):
	os.makedirs(SRC, exist_ok=True)
	for s in sources:
		if s.get('manual'):
			continue                      # a single file you put there by hand (cMaNGOS heights)
		d = os.path.join(SRC, s['id'])
		if not os.path.isdir(os.path.join(d, '.git')):
			os.makedirs(d, exist_ok=True)
			sh('git', 'init', '-q', cwd=d)
			sh('git', 'remote', 'add', 'origin', s['repo'], cwd=d)
		head = subprocess.run(['git', 'rev-parse', 'HEAD'], cwd=d, capture_output=True, text=True).stdout.strip()
		if head != s['commit']:
			print(f"fetching {s['id']} @ {s['commit'][:7]}")
			sh('git', 'fetch', '-q', '--depth', '1', 'origin', s['commit'], cwd=d)
			sh('git', 'checkout', '-q', '--force', 'FETCH_HEAD', cwd=d)


def thin(pos, cap=40):
	"""Drop near-duplicate spawn points (same map, within 1 unit) and cap the count
	so a mob with 300 spawns stays a small cloud. Keeps the spread, not the first N."""
	seen, out = set(), []
	for p in pos:
		key = (p[0], round(p[1]), round(p[2]))
		if key not in seen:
			seen.add(key)
			out.append(p)
	if len(out) > cap:
		step = len(out) / cap
		out = [out[int(i * step)] for i in range(cap)]
	return out


def main():
	offline = '--offline' in sys.argv
	# --without-pfquest: Forever data only, to see what pfQuest adds (see REPORT.md)
	use_pf = '--without-pfquest' not in sys.argv
	sources = json.load(open(os.path.join(ROOT, 'sources.json'), encoding='utf-8'))['sources']
	if not offline:
		fetch(sources)
	print('reading AllTheThings (Forever)...')
	att = read_att.read(os.path.join(SRC, 'allthethings'))
	print('reading pfQuest (vanilla)...')
	pf = read_pfquest.read(os.path.join(SRC, 'pfquest')) if use_pf else \
		{'quests': {}, 'npcs': {}, 'objects': {}, 'items': {}, 'areas': {}, 'zones': {}}
	use_fdb = '--without-foreverdb' not in sys.argv
	fdb = None
	wh_taint = wh_cut = None
	if use_fdb:
		print('reading forever-db (GPL)...')
		fdb = read_foreverdb.read(os.path.join(SRC, 'foreverdb'), read_foreverdb.TABLES | {'drop', 'odrop'})
		# what the Wowhead import touches goes out of the quest data (taint.py says how)
		wh_taint, wh_cut = taint.apply(fdb, os.path.join(SRC, 'questiedb'), KEEP)
		if wh_cut:
			print('Wowhead-derived rows cut from forever-db:', ', '.join(f'{k} {v}' for k, v in sorted(wh_cut.items())))
	if wh_taint is None and not KEEP:    # --without-foreverdb: the other fillers still check it
		wh_taint = taint.load(os.path.join(SRC, 'questiedb'))
		if wh_taint is None:
			raise SystemExit('taint: QuestieDB delta-base files missing; cannot check the fillers for Wowhead-derived rows')
	# what players' games saw: EG Link (CC BY 4.0) and QuestieDB's Forever traces (GPLv3)
	use_seen = '--without-observed' not in sys.argv and fdb is not None
	eg = qdb = None
	if use_seen:
		print('reading EG Link (CC BY 4.0) and QuestieDB Forever traces (GPL)...')
		eg = read_eglink.read(os.path.join(SRC, 'eglink'))
		qdb = read_questiedb.read(os.path.join(SRC, 'questiedb'), read_questiedb.area_map(fdb))

	def fdb_spots(kind, i):
		return fill_foreverdb._spots(fdb, ('c' if kind == 'npc' else 'o') + str(i)) if fdb else []

	# spots known to be in Forever's own map frame, to fit pfQuest's zones against
	truth = {'npcs': {}, 'objects': {}}
	if use_seen:
		for coll, k in (('npcs', 'npc'), ('objects', 'object')):
			for i in set(pf[coll]) if use_pf else ():
				pts = observed.seen_spots(coll, i, eg, qdb)[0] or fdb_spots(k, i)
				if pts:
					truth[coll][i] = pts
	xw = crosswalk.build(pf, att, truth)

	map_names = dict(MAP_NAMES)
	map_names.update(NEW_MAPS)
	map_names.update(CONTINENTS)

	def conv(pos):
		out = []
		for z, x, y in pos:
			c = crosswalk.convert(xw, z, x, y)
			if c:
				out.append(c)
		return out

	# ---- NPCs, objects, items: everything quests point at ------------------------
	npcs, objects, items = {}, {}, {}

	def npc(nid):
		if nid not in npcs:
			p = pf['npcs'].get(nid) or {}
			a = att['npcs'].get(nid) or {}
			apos, ppos = a.get('pos') or [], conv(p.get('pos') or [])
			npcs[nid] = {'id': nid, 'name': p.get('name'), 'level': p.get('level'), 'rank': p.get('rank'),
			             'faction': p.get('faction'),
			             'pos': thin(apos or ppos), 'pos_source': 'att' if apos else ('pfquest' if ppos else None)}
		return npcs[nid]

	def obj(oid):
		if oid not in objects:
			p = pf['objects'].get(oid) or {}
			a = att['objects'].get(oid) or {}
			apos, ppos = a.get('pos') or [], conv(p.get('pos') or [])
			objects[oid] = {'id': oid, 'name': p.get('name'),
			                'pos': thin(apos or ppos), 'pos_source': 'att' if apos else ('pfquest' if ppos else None)}
			if a.get('instance'):
				objects[oid]['instance'] = a['instance']
		return objects[oid]

	def item(iid):
		if iid not in items:
			p = pf['items'].get(iid) or {}
			src = {}
			for tag, chance in (p.get('sources') or {}).items():
				kind, i = tag.split(':')
				if kind in ('npc', 'vendor'):
					npc(int(i))
				elif kind == 'object':
					obj(int(i))
				src[tag] = chance
			for tag in (att['items'].get(iid) or {}).get('sources', []):
				# AllTheThings lists the item under this npc or object; no drop rate known
				kind, i = tag.split(':')
				(npc if kind == 'npc' else obj)(int(i))
				src.setdefault(tag, None)
			items[iid] = {'id': iid, 'name': p.get('name'), 'sources': src}
		return items[iid]

	def touch(tag):
		kind, i = tag.split(':')
		i = int(i)
		if kind == 'npc':
			return npc(i)
		if kind == 'object':
			return obj(i)
		if kind == 'item':
			return item(i)
		return None

	# ---- quests ---------------------------------------------------------------
	quests = {}
	att_q, pf_q = att['quests'], pf['quests']
	reward_of = {}
	for x in att_q.values():
		for i in x.get('rewards') or []:
			reward_of.setdefault(i, []).append(x['id'])
	for qid in sorted(set(att_q) | set(pf_q)):
		a, p = att_q.get(qid), pf_q.get(qid)
		if a and a['removed']:
			continue  # AllTheThings says it is not in the game
		src = {}

		def pick(field, av, pv):
			if av not in (None, [], {}):
				src[field] = 'att'
				return av
			if pv not in (None, [], {}):
				src[field] = 'pfquest'
				return pv
			return None

		q = {'id': qid}
		q['name'] = p and p['name']
		if q['name']:
			src['name'] = 'pfquest'
		q['level'] = p and p['level']
		if q['level']:
			src['level'] = 'pfquest'
		q['min_level'] = pick('min_level', a and a['min_level'], p and p['min_level'])
		q['races'] = pick('races', a and a['races'], p and p['races'])
		q['classes'] = pick('classes', a and a['classes'], p and p['classes'])
		# start: Forever's givers first; pfQuest adds item starts and anything ATT lacks
		start = list(a['givers']) if a else []
		for t in (a['start_items'] if a else []):
			if t not in start:
				start.append(t)
		if p:
			for t in p['start']:
				if not start:
					start.append(t)
				elif t.startswith('item:') and t not in start:
					start.append(t)
		q['start'] = start
		src['start'] = 'att' if a and a['givers'] else ('pfquest' if start else None)
		q['start_pos'] = (a and a['giver_pos']) or []
		if not q['start_pos'] and start:
			for t in start:
				r = touch(t)
				if r and r.get('pos'):
					q['start_pos'] = r['pos'][:3]
					src['start_pos'] = r['pos_source']
					break
		elif q['start_pos']:
			src['start_pos'] = 'att'
		q['end'] = (p and p['end']) or []
		if q['end']:
			src['end'] = 'pfquest'
		for t in start + q['end']:
			touch(t)  # givers and turn-ins get their own npc/object/item records
		# objectives: one list of targets; positions are on the npc/object/item records
		obj_list = []
		if p:
			for t in p['objectives']:
				obj_list.append({'target': t, 'source': 'pfquest'})
		if a:
			for o in a['objectives']:
				for t in o['targets']:
					if t.startswith('npc:') and t.split(':')[1] in [x.split(':')[1] for x in q['start']] and len(o['targets']) == 1 and not o['creatures']:
						tgt = {'target': t, 'kind': 'talk'}
					else:
						tgt = {'target': t}
					if o['creatures']:
						tgt['from'] = ['npc:%d' % c for c in o['creatures']]
					if o['pos']:
						tgt['area'] = o['pos']
					tgt['source'] = 'att'
					hit = next((x for x in obj_list if x['target'] == t), None)
					if hit:
						hit.update({k: v for k, v in tgt.items() if k != 'source'})
						hit['source'] = 'both'
					else:
						obj_list.append(tgt)
			for c in a['creatures']:
				t = 'npc:%d' % c
				if not any(x['target'] == t or t in x.get('from', []) for x in obj_list):
					obj_list.append({'target': t, 'source': 'att'})
		for o in obj_list:
			if o['target'].startswith('area:'):
				ar = pf['areas'].get(int(o['target'].split(':')[1]))
				if ar and ar['pos']:
					o['area'] = conv(ar['pos'])
				continue
			touch(o['target'])
			for f in o.get('from', []):
				touch(f)
		# an item you need that the quest hands you, or an earlier quest rewards, is not a hunt
		given = set(q['start']) | {'item:%d' % i for i in ((a and a['quest_items']) or [])}
		for o in obj_list:
			t = o['target']
			if t.startswith('item:'):
				iid = int(t.split(':')[1])
				if t in given:
					o['have'] = 'given_by_quest'
				elif reward_of.get(iid):
					o['have'] = ['quest:%d' % x for x in reward_of[iid][:5]]
		q['objectives'] = obj_list
		q['objective_text'] = p and p['objective_text']
		q['pre'] = pick('pre', a and a['pre'], p and p['pre']) or []
		q['pre_required'] = a and a['pre_required']
		q['exclusive'] = sorted(set((a and a['alt']) or []) | set((p and p['exclusive']) or []))
		q['next'] = pick('next', a and a['next'], p and p['next'] and [p['next']]) or []
		sk = (a and a['skill']) or (p and p['skill'] and {'id': p['skill'], 'level': None})
		q['skill'] = sk or None
		q['min_rep'] = a and a['min_rep']
		q['turn_in_items'] = a and a['turn_in_items']
		q['flags'] = sorted(k for k, v in {
			'breadcrumb': a and a['breadcrumb'], 'repeatable': a and a['repeatable'], 'daily': a and a['daily'],
			'event': (a and a['event']) or bool(p and p['event']), 'new_in_forever': a and a['added_in_forever'],
			'vanilla_only': not a,
		}.items() if v)
		# faction: AllTheThings, then pfQuest's race mask, then the giver's side
		fac = (a and a['faction']) or (p and p['faction'])
		if fac:
			src['faction'] = 'att' if a and a['faction'] else 'pfquest'
		if not fac and q['races']:
			s = set(q['races'])
			fac = 'A' if s <= ALLIANCE else 'H' if s <= HORDE else None
		if not fac and a and a['races'] and set(a['races']) & ALLIANCE and set(a['races']) & HORDE:
			fac = 'B'      # some races of each side (Lifted by Legacy in Hyjal)
			src['faction'] = 'att'
		if not fac:
			sides = set()
			for t in q['start'] + q['end']:
				if t.startswith('npc:'):
					f = npc(int(t.split(':')[1])).get('faction')
					if f in ('A', 'H'):
						sides.add(f)
					elif f == 'AH':
						sides.add('B')
			if sides in ({'A'}, {'H'}):
				fac = next(iter(sides))
				src['faction'] = 'giver'
			elif sides:
				fac = 'B'
				src['faction'] = 'giver'
		if not fac and a and not a['races'] and not a['classes']:
			# AllTheThings leaves 'r' off when both factions can take a quest
			fac = 'B'
			src['faction'] = 'att'
		q['faction'] = fac
		if not a:
			q['set_aside'] = set_aside_reason(q, p)
		# where it lives: the zone AllTheThings files it under, else where it starts
		zone = a and a['map']
		zone = SUBZONE_PARENT.get(zone, zone)
		if zone in CONTINENTS:
			zone = None
		if not zone and q['start_pos']:
			zone = q['start_pos'][0][0]
		q['zone'] = zone
		q['instance'] = a and a['instance']
		q['category'] = (a and a['category']) or 'pfquest'
		q['sources'] = src
		quests[qid] = q

	# ---- forever-db fills what is still empty (never overwrites) ---------------
	fdb_report = None
	if fdb:
		only = fill_foreverdb.add_missing(quests, fdb)
		fdb_report = fill_foreverdb.fill(quests, npc, obj, item, fdb, thin, read_foreverdb.QX)
		fdb_report['added'] = len(only)
		for qid in only:
			q = quests[qid]
			sides = set()
			for t in q['start'] + q['end']:
				if t.startswith('npc:'):
					f = npc(int(t.split(':')[1])).get('faction')
					sides.add({'A': 'A', 'H': 'H', 'AH': 'B'}.get(f))
			sides.discard(None)
			q['faction'] = next(iter(sides)) if len(sides) == 1 else ('B' if sides else None)
			q['set_aside'] = set_aside_reason(q, None)
		print('forever-db filled:', ', '.join(f'{k} {v}' for k, v in fdb_report['filled'].items() if v))

	def npc_f(i):
		"""npc(), and for one made only now, forever-db's name, level, side and spots."""
		new = i not in npcs
		r = npc(i)
		if new and fdb:
			f = fdb['npc'].get(i)
			if not r.get('name') and f and f[0]:
				r['name'] = f[0]
			if r.get('level') is None and f and len(f) > 3 and f[2]:
				r['level'] = f[2] if f[2] == f[3] else [f[2], f[3]]
			if not r.get('faction') and fdb['nfac'].get(i):
				r['faction'] = fdb['nfac'][i]
			if not r.get('pos') and fdb_spots('npc', i):
				r['pos'], r['pos_source'] = thin(fdb_spots('npc', i)), 'foreverdb'
		return r

	def obj_f(i):
		new = i not in objects
		r = obj(i)
		if new and fdb:
			f = fdb['obj'].get(i)
			if not r.get('name') and f and f[0]:
				r['name'] = f[0]
			if not r.get('pos') and fdb_spots('object', i):
				r['pos'], r['pos_source'] = thin(fdb_spots('object', i)), 'foreverdb'
		return r

	def item_f(i):
		new = i not in items
		r = item(i)
		if new and fdb:
			f = fdb['item'].get(i)
			if not r.get('name') and f and f[0]:
				r['name'] = f[0]
			if not r.get('sources'):
				for table, k, make in (('drop', 'npc', npc_f), ('odrop', 'object', obj_f)):
					for n, ch in fill_foreverdb._pairs(fdb[table].get(i))[:20]:
						r['sources'][f'{k}:{n}'] = round(ch / 100, 2) if ch else None
						make(n)
		return r

	# ---- what players' games saw goes over the tables (never over our own recorder) ----
	seen_report = None
	if use_seen:
		def pf_spots(kind, i):
			return conv((pf['npcs' if kind == 'npc' else 'objects'].get(i) or {}).get('pos') or [])
		seen_report = observed.apply(quests, npcs, objects, items, npc_f, obj_f, item_f, eg, qdb, fdb_spots, thin,
		                             pf_spots, observed.redrawn_maps(xw))
		# a quest only forever-db knew was set aside by its name and level at the time; the server has told us since
		for q in quests.values():
			if 'foreverdb_only' in (q.get('flags') or []) and q.get('set_aside'):
				q['set_aside'] = set_aside_reason(q, None)
		print('seen in game:', ', '.join(f'{k} {v}' for k, v in seen_report['counts'].items()))

	# ---- turn-ins no source knows: infer from the chain -------------------------
	# If quest A has exactly one follow-up B, and B is started by one NPC, that NPC is
	# very often A's turn-in. Kept apart as 'end_guess' so it never passes for a fact.
	followups = {}
	for q in quests.values():
		for pre in q['pre']:
			followups.setdefault(pre, []).append(q['id'])
	for q in quests.values():
		if q['end']:
			continue
		fl = followups.get(q['id'], [])
		if len(fl) == 1:
			b = quests[fl[0]]
			if len(b['start']) == 1 and b['start'][0].startswith('npc:'):
				q['end_guess'] = b['start']
				q['sources']['end_guess'] = 'chain'

	# ---- the item a quest begins with, by the client's own item table ----------
	began = collections.Counter()
	item_starts.lay(quests, items, item, item_starts.load(), began,
	                lambda qid: [t for t in ((pf_q.get(qid) or {}).get('start') or []) if not t.startswith('item:')])

	# ---- recorder data and hand fixes, applied on top -------------------------
	applied = apply_overlays(quests, npcs, objects, items)

	# Polestar's open quest tables (GPL-3.0) fill what is still empty after everything else,
	# recorded data and hand fixes included, so they never override those
	pol_report = fac_report = None
	pol = fill_polestar.read(os.path.join(SRC, 'polestar'))
	if not pol:
		print('no Polestar tables, so its gaps stay empty (python3 questdb/tools/fetch_polestar.py gets them)')
	if pol:
		pol_report = fill_polestar.fill(quests, npc, obj, pol, thin, taint.pairs(wh_taint) if wh_taint else None)
		print('Polestar filled:', ', '.join(f'{k} {v}' for k, v in pol_report.items() if v))

	# the quest's objective line as the game's own cache holds it (EG Link, CC BY 4.0): fills what is empty
	if eg:
		n_eg = 0
		for qid, q in quests.items():
			t = ((eg.get('quests') or {}).get(int(qid)) or {}).get('text')
			if t and not q.get('objective_text'):
				q['objective_text'] = t
				q.setdefault('sources', {})['objective_text'] = 'eglink'
				n_eg += 1
		print('objective text from EG Link:', n_eg)
		cn = read_eglink.creature_names(os.path.join(SRC, 'eglink'))
		n_nm = 0
		for i in sorted(npcs):
			if not npcs[i].get('name') and cn.get(i):
				npcs[i]['name'] = cn[i]
				n_nm += 1
		print('npc names from EG Link creature cache:', n_nm)

	# Factoruide's clean rows (GPL-3.0): the same gap filling,
	# after Polestar, so what any of them gives never overrides a recorded or hand-made value
	fac = fill_factoruide.read(os.path.join(SRC, 'factoruide'), wh_taint, taint.pairs(wh_taint) if wh_taint else None)
	if not fac:
		print('no Factoruide database, so its gaps stay empty (python3 questdb/tools/fetch_factoruide.py gets it)')
	if fac:
		fac_report = fill_factoruide.fill(quests, npc, obj, fac, thin)
		print('Factoruide filled:', ', '.join(f'{k} {v}' for k, v in fac_report.items() if v))

	began['its start spot was only the taker\'s, taken out'], began['begins where the quest before is handed in'] = \
		item_starts.spots(quests, reward_of.get, lambda i: bool((items.get(i) or {}).get('sources')))
	print('begins with an item:', ', '.join(f'{k} {v}' for k, v in began.items()))

	# ---- a name the English client never shows (another language's cache) is no name ----
	for table in (npcs, objects, items):
		for rec in table.values():
			if FOREIGN.search(rec.get('name') or ''):
				rec['name'] = None

	# ---- professions and flight points ----------------------------------------
	recipes, flightpaths, client_build = trades(os.path.join(SRC, 'allthethings'))
	hand_fp = correct_flights(flightpaths)
	# A flight point is where its flight master stands, and the flight master is an NPC like any
	# other: the same evidence places both (Light's Hope's Horde master was 13 off, on the old map).
	moved_fp = []
	for fid, f in flightpaths.items():
		if fid in hand_fp:
			continue
		for i in f.get('npcs') or []:
			known = i in npcs
			r = npc_f(i)
			if not known and use_seen:
				seen, how = observed.seen_spots('npcs', i, eg, qdb)
				observed.settle_spots(r, seen, how, fdb_spots('npc', i), thin, __import__('collections').Counter(), 'npc')
			pos = [p for p in r.get('pos') or [] if r.get('pos_source') != 'foreverdb-door']
			if not pos:
				continue
			if not f.get('pos'):
				f['pos'] = pos[:1]
				f.setdefault('sources_of', {})['pos'] = r.get('pos_source')
				moved_fp.append(fid)
			elif r.get('pos_source') in ('seen', 'questie-fix', 'foreverdb', 'att-reframed') or \
					(use_seen and f['pos'][0][0] in observed.redrawn_maps(xw) and r.get('pos_source') == 'pfquest'):
				same = [p for p in pos if p[0] == f['pos'][0][0]]
				if same and not observed.near(f['pos'][0], same, observed.SAME):
					f['pos'] = same[:1]
					f.setdefault('sources_of', {})['pos'] = r.get('pos_source')
					moved_fp.append(fid)
			break
	if moved_fp:
		print('flight points moved to where the flight master stands:', ', '.join(str(flightpaths[i].get('name')) for i in moved_fp))

	os.makedirs(OUT, exist_ok=True)
	meta = {
		'built_from': [{k: s.get(k) or s.get('file') for k in ('id', 'repo', 'commit', 'licence')} for s in sources
		               if (use_pf or s['id'] != 'pfquest') and (use_fdb or s['id'] != 'foreverdb')],
		# Code and data are GPL-3.0 now, so pfQuest's VMaNGOS-derived data and
		# forever-db may ship.
		'licence': 'GPL-3.0 (data); see questdb/THIRD_PARTY.md',
		'overlays_applied': applied,
		'foreverdb': fdb_report,
		'wowhead_cut': wh_cut,
		'polestar': pol_report,
		'factoruide': fac_report,
		'observed': seen_report,
		'flight_points_moved': moved_fp,
		'coordinate_frame': 'uiMap ids, 0-100 map units, as the Forever client and C_Map use them',
		'crosswalk': {str(z): dict(t, zone_name=pf['zones'][z]['name']) for z, t in sorted(xw.items())},
		'map_names': {str(k): v for k, v in sorted(map_names.items())},
		'instances': {str(k): v for k, v in sorted({**forever_instances(os.path.join(SRC, 'allthethings')), **INSTANCES}.items())},
	}
	# a quest no source describes any more is one nothing can wait on (Thwarting Kolkar Aggression still
	# named A Strategic Alliance, gone since vanilla, and stayed shut)
	lost = drop_unknown(quests)
	if lost:
		print('named a quest nobody knows, let go:', ', '.join(f'{q} {f} {p}' for q, f, p in lost))
	print('open after any one of several, since nobody can do two of them:', len(any_one(quests)))
	for q in quests.values():      # somebody of each side gives it, so it is both sides' (Research Access)
		given = {(npcs.get(int(t[4:])) or {}).get('faction') for t in q.get('start') or [] if t.startswith('npc:')}
		if {'A', 'H'} <= given and q.get('faction') != 'B' and q['sources'].get('faction') in (None, 'giver'):
			q['faction'], q['sources']['faction'] = 'B', 'giver'
	# which dungeon or raid each quest belongs to, with the reasons (dungeons.py)
	# who stands inside a dungeon: cMaNGOS (GPL v3) gives back what the
	# Wowhead cut took out of forever-db's own inside spots
	if not os.path.exists(os.path.join(SRC, 'cmangos', 'ClassicDB_1_12_1_z2815.sql.gz')):
		print('no cMaNGOS database in questdb/.sources/cmangos: some dungeons list fewer people (questdb/sources.json says where)')
	extra = inside_spawns.read(SRC, {int(i) for i in dungeons.instances(dungeons.FDR, meta.get('instances'))})
	print('inside spawns:', extra[3])
	game_names(items)
	known = dungeons.apply(quests, npcs, objects, items, fdb, qdb, eg, meta, recipes, extra=extra)
	dump('dungeons.json', known)
	print('inside a dungeon, no spot of their own, so its door:', at_the_door(npcs, objects, known, fill_foreverdb.wings()))
	dump('meta.json', meta)
	dump('quests.json', quests)
	dump('npcs.json', npcs)
	dump('objects.json', objects)
	dump('items.json', items)
	print(f'wrote {len(quests)} quests, {len(npcs)} npcs, {len(objects)} objects, {len(items)} items')

	dump('recipes.json', recipes)
	dump('flightpaths.json', flightpaths)
	print(f'wrote {len(recipes)} recipes, {len(flightpaths)} flight points'
	      + (f' (client tables: build {client_build})' if client_build else ' (no client tables yet)'))

	import audit
	audit.run(ROOT)


def game_names(items, path=os.path.join(ROOT, 'client', 'item-names.json')):
	"""An item goes by the name the game gives it (tools/client_item_names.py), not by the old world's."""
	if not os.path.exists(path):
		print('no questdb/client/item-names.json: items keep their older names (questdb/tools/client_item_names.py makes it)')
		return
	with open(path, encoding='utf-8') as fh:
		for i, name in json.load(fh)['names'].items():
			if int(i) in items:
				items[int(i)]['name'] = name


# (the quest data calls this one by its other name wherever somebody already stands in it)
AT_DOOR = {"Ahn'Qiraj Temple": "Temple of Ahn'Qiraj"}


def at_the_door(npcs, objects, known, wings):
	"""Whoever or whatever is only ever found inside one dungeon and has no spot gets that dungeon's door (its own
	wing's, where the wings have doors of their own), the way the ones forever-db places inside already do: the quest
	that needs them then has a mark and an arrow. Somebody with a spot outdoors keeps it. `at_door` says the door is all we know of them:
	a thing that is also found outdoors is still looked for there, not at the door. -> how many."""
	n = 0
	for ref, at in (known.get('inside') or {}).items():
		kind, _, i = ref.partition(':')
		rec = (npcs if kind == 'npc' else objects).get(int(i))
		if rec is None or rec.get('pos') or len(at) != 1:
			continue
		d = known['instances'].get(str(next(iter(at)))) or {}
		name = AT_DOOR.get(d.get('name'), d.get('name'))
		inside, door = wings.get(('c' if kind == 'npc' else 'o') + i) or (None, None)
		if inside != name:
			door = (d.get('doors') or [None])[0]
		if door:
			rec['pos'], rec['pos_source'], rec['inside'] = [list(door)], 'foreverdb-door', name
			rec['at_door'] = True
			n += 1
	return n


UNUSED = re.compile(r'<|\[|\b(?:test|unused|nyi|deprecated|zzold|old|reuse|placeholder)\b|\(\d+\)', re.I)
PVP = re.compile(r'Warsong|Arathi|Alterac|Silverwing|Talismans of Merit|Mark of Honor|Resource Crates|Arathor|Past (?:Victories|Efforts)|Battle of|Invaders', re.I)
MOUNT = re.compile(r'Replacement|Exchange|New Kodo|Ripper|Prize Voucher|Darkmoon .* Deck', re.I)


def trades(att_root):
	"""Recipes and flight points: AllTheThings says which exist and where you get them;
	client/tables.json (tools/client_tables.py) adds what they make, reagents, skill-up
	colours, names and flight routes. Every field's source is in `sources`."""
	att = read_att_trades.read(att_root)
	recipes = {k: dict(v, skill_name=read_att_trades.SKILLS[v['skill']],
	                   sources_of={f: 'att' for f in ('skill', 'learned_at', 'recipe_item', 'sources') if v.get(f)})
	           for k, v in att['recipes'].items()}
	flightpaths = {k: dict(v, sources_of={'pos': 'att'} if v['pos'] else {}) for k, v in att['flightpaths'].items()}
	path = os.path.join(ROOT, 'client', 'tables.json')
	if not os.path.exists(path):
		return recipes, flightpaths, None
	ct = json.load(open(path, encoding='utf-8'))
	names = {int(k): v for k, v in ct.get('item_names', {}).items()}
	for sid, c in ct.get('recipes', {}).items():
		sid = int(sid)
		rec = recipes.get(sid)
		if rec is None:
			if c.get('skill') not in read_att_trades.SKILLS:
				continue
			# the client has a recipe AllTheThings does not list: keep it, flagged
			rec = recipes[sid] = {'id': sid, 'skill': c['skill'], 'skill_name': read_att_trades.SKILLS[c['skill']],
			                      'learned_at': None, 'recipe_item': None, 'trainer': False, 'sources': [],
			                      'faction': None, 'min_rep': None, 'limited': False, 'new_in_forever': False,
			                      'removed': False, 'client_only': True, 'sources_of': {'skill': 'client'}}
		if rec['learned_at'] is None and c.get('learned_at'):
			rec['learned_at'] = c['learned_at']
			rec['sources_of']['learned_at'] = 'client'
		for f in ('name', 'colours', 'skillups', 'reagents', 'makes'):
			if c.get(f):
				rec[f] = c[f]
				rec['sources_of'][f] = 'client'
		if rec.get('colours'):
			# the client's own "skill needed" is 1 for most recipes, so orange starts
			# where the recipe is learned whenever we know that
			rec['colours'] = dict(rec['colours'], orange=rec['learned_at'] or rec['colours']['orange'])
		if rec.get('client_only') and rec.get('name') == rec['skill_name']:
			rec['rank'] = 0  # the profession's own spell, not a craft
		ids = [i for i, _ in rec.get('reagents', []) + rec.get('makes', [])]
		if any(i in names for i in ids):
			rec['item_names'] = {str(i): names[i] for i in ids if i in names}
	for fid, c in ct.get('flightpaths', {}).items():
		rec = flightpaths.get(int(fid))
		if rec is None:
			continue  # a taxi node no player can use (transports, quest flights)
		if c.get('name'):
			rec['name'] = c['name']
			rec['sources_of']['name'] = 'client'
		to = {k: v for k, v in c.get('to', {}).items() if int(k) in flightpaths}
		if to:
			rec['to'] = to
			rec['sources_of']['to'] = 'client'
	return recipes, flightpaths, ct.get('build')


def correct_flights(flightpaths):
	"""The hand fixes for flight points (corrections/flight-points.json) laid on top. Returns their ids."""
	done = set()
	path = os.path.join(ROOT, 'corrections', 'flight-points.json')
	if not os.path.exists(path):
		return done
	for fid, fields in json.load(open(path, encoding='utf-8'))['flightpaths'].items():
		rec = flightpaths.get(int(fid))
		if rec is None:
			continue
		rec.update(fields)
		rec.setdefault('sources_of', {}).update({k: 'corrections' for k in fields})
		done.add(int(fid))
	return done


def set_aside_reason(q, p):
	"""Why a vanilla quest is not in AllTheThings' Forever data. 'check_in_game' is the
	only kind a leveling guide might still need; the recorder settles those."""
	name = q['name'] or ''
	if not name or UNUSED.search(name):
		return 'unused'
	if 'event' in q['flags'] or (p and p.get('event')):
		return 'event'
	if PVP.search(name):
		return 'pvp'
	if MOUNT.search(name):
		return 'mount_or_promo'
	if (q['level'] or 0) >= 58 or (q['min_level'] or 0) >= 55:
		return 'endgame'
	return 'check_in_game'


LEAD_FAR = 4.0
FOREIGN = re.compile('[\u0370-\u1fff\u3040-\ud7ff]')   # Greek to Hangul: letters no English name is written in


def recorded_text(old, new):
	"""The objective lines the recorder read, counted from nothing: it reads the log while you play, so a line
	can stand at 1/1. A reading with fewer lines than we have (one was done already, or not loaded yet) is no better."""
	new = re.sub(r'(?m)^\d+/(\d+)', r'0/\1', new or '')
	return old if old and len(new.splitlines()) < len(old.splitlines()) else new


def recorded_lead(old, new, old_is_recorded=False):
	"""Recorded spots first. An older spot stays when it is on a map the recorder did not see
	there, or within LEAD_FAR of a recorded spot; a second recorded file (a tester's) only adds."""
	if old_is_recorded:
		return old + [x for x in new if x not in old]
	maps = {p[0] for p in new}
	keep = [p for p in old if p not in new and (p[0] not in maps or any(
		p[0] == q[0] and math.dist(p[1:3], q[1:3]) <= LEAD_FAR for q in new))]
	return list(new) + keep


def apply_overlays(quests, npcs, objects, items):
	"""recorded/*.json (from import_recorder.py) then corrections/*.json.
	Each file: {"quests": {id: {field: value}}, "npcs": {...}, "objects": {...}, "items": {...}}.
	An item's `sources_add` = {tag: percent} joins its drop table instead of replacing it.
	A value replaces the field; positions are appended (deduped).

	What the recorder saw beats what a database guessed:
a quest's recorded giver spot (only when the recorder saw who gave it: a
	shared quest or one started from an item records where you stood, not the giver), and the spot of an npc or object the
	recorder saw giving or taking a quest ('stands'), go first, and older spots on the same map
	farther than LEAD_FAR from every recorded one are dropped. Mobs keep all their spawns. A spot taken
	with no giver seen is kept only when it is all the quest has, or within LEAD_FAR of a spot it has."""
	applied = []
	tables = {'quests': quests, 'npcs': npcs, 'objects': objects, 'items': items}
	for layer in ('recorded', 'corrections'):
		for f in sorted(glob.glob(os.path.join(ROOT, layer, '*.json'))):
			data = json.load(open(f, encoding='utf-8'))
			n = 0
			for kind, recs in data.items():
				t = tables.get(kind)
				if t is None:
					continue
				for sid, fields in recs.items():
					rid = int(sid)
					rec = t.setdefault(rid, {'id': rid})
					rec.setdefault('sources', {})
					for k, v in fields.items():
						if k in ('stands', 'only'):
							continue
						if k == 'sources_add':      # who else drops an item, or a better counted chance: joins its drop table
							rec['sources'].update(v)
							n += 1
							continue
						lead = layer == 'recorded' and isinstance(v, list) and (
							(k == 'start_pos' and fields.get('start')) or (k == 'pos' and fields.get('stands')))
						if layer == 'recorded' and k in ('start', 'end') and set(v) & set(rec.get(k) or []):
							# one of its givers, seen: first in line, the others still give it too
							rec[k] = v + [t for t in rec[k] if t not in v]
						elif layer == 'recorded' and k == 'objective_text':
							rec[k] = recorded_text(rec.get(k), v)
						elif lead:
							rec[k] = recorded_lead(rec.get(k) or [], v, rec['sources'].get(k) == 'recorded')
						elif layer == 'corrections' and v == []:
							rec[k] = []          # a hand fix that clears a list (a spot that is wrong, not missing)
						elif layer == 'corrections' and k == 'pos' and (fields.get('inside') or fields.get('only')):
							rec[k] = v           # a hand fix that puts somebody inside a dungeon (its door), or says these spots and no others
						elif layer == 'corrections' and k == 'start_pos' and fields.get('start'):
							rec[k] = v           # a hand fix that names the right giver: their spot, not the wrong one's
						elif layer == 'recorded' and k == 'start_pos' and isinstance(v, list) and rec.get('start') and rec.get(k):
							# Taken with no giver in sight (shared by a friend, or started from an item), so this is where
							# you stood. Against a giver we know and spots we have, it can sharpen one, never add a second
							# far from them (A Vengeful Fate got a Durotar spot 5,000 yards from Auld Stonespire).
							add = [x for x in v if x not in rec[k] and observed.near(x, rec[k], LEAD_FAR)]
							if not add:
								continue         # nothing recorded was used, so nothing is marked recorded
							rec[k] = rec[k] + add
						elif (k in ('pos', 'start_pos') or (k in ('progress_pos', 'end_pos') and layer == 'recorded'
								and rec['sources'].get(k) == 'recorded')) and isinstance(v, list):
							# positions add up, and a second player's file (a tester's) never overwrites the first
							old = rec.get(k) or []
							rec[k] = old + [x for x in v if x not in old]
						elif k == 'recorded_objectives' and layer == 'recorded' and isinstance(v, list) \
								and isinstance(rec.get(k), list) and len(rec[k]) == len(v) \
								and rec['sources'].get(k) == 'recorded':
							# the same quest from a second file: keep each objective, add its places
							for mine, theirs in zip(rec[k], v):
								for fld in ('area', 'from'):
									extra = [x for x in theirs.get(fld) or [] if x not in (mine.get(fld) or [])]
									if extra:
										mine[fld] = (mine.get(fld) or []) + extra
								for fld, val in theirs.items():
									if mine.get(fld) in (None, '') and val not in (None, ''):
										mine[fld] = val
						else:
							rec[k] = v
						if isinstance(rec.get('sources'), dict) and kind != 'items':
							rec['sources'][k] = layer      # (an item's sources are its drop table, not who said what)
						n += 1
			applied.append({'file': os.path.relpath(f, ROOT).replace(os.sep, '/'), 'fields': n})
		if layer == 'recorded':
			follow_stands(quests, npcs, objects)
			recorded_drops(quests, npcs, objects, items)
	return applied


DROP_SEEN = 2   # times the recorder must see a mob give a quest item before it counts as a dropper


def recorded_drops(quests, npcs, objects, items):
	"""A quest item the recorder saw come off a mob our sources do not list: the mob joins the
	item's sources and its seen_drop, the way EG Link's drops do, so the route sends you there
	(Small Egg off Hippogryph Protector, Strider Meat off Galestrider).
	Only for an item some mob already drops, and a mob seen giving it DROP_SEEN times or more: the
	recorder credits a looted object, a made item or one from the mailbox to the last mob hit
	(Earthroot off an auctioneer). Not the quest's own giver or taker either.
	Returns how many sources it added."""
	sys.path.insert(0, os.path.join(os.path.dirname(ROOT), 'route'))
	from build_route import pair_recorded
	tables = {'npc': npcs, 'object': objects, 'item': items}

	class Names:
		@staticmethod
		def name(tag):
			kind, _, i = str(tag).partition(':')
			t = tables.get(kind)
			return ((t or {}).get(int(i)) or {}).get('name') if i.isdigit() else None

	added = 0
	for q in quests.values():
		recs = [o for o in q.get('recorded_objectives') or [] if o.get('type') != 'reputation']
		obs = q.get('objectives') or []
		if not recs or not obs or q.get('set_aside'):
			continue
		people = set(q.get('start') or []) | set(q.get('end') or [])
		for ob, ro in zip(obs, pair_recorded(Names, obs, recs)):
			tag = str(ob.get('target') or '')
			if ro is None or not tag.startswith('item:'):
				continue
			it = items.get(int(tag.split(':')[1]))
			if it is None:
				continue
			src = it.get('sources')
			if not isinstance(src, dict):
				src = it['sources'] = {}
			known = [k for k in src if ':' in str(k)]
			if not any(k.startswith('npc:') for k in known):
				continue        # from objects only, made, or handed over: no mob drops it
			times = ro.get('from_n') or {}
			for f in ro.get('from') or []:
				if not f.startswith('npc:') or f in people or times.get(f, 0) < DROP_SEEN:
					continue    # seen once can be the last mob hit before an object or a mailbox
				if f not in src:
					src[f] = None
					added += 1
				seen = it.setdefault('seen_drop', [])
				if f not in seen:
					seen.append(f)
	return added


def follow_stands(quests, npcs, objects):
	"""A giver or taker the recorder saw standing somewhere new: the quests they give or take
	were placed (by observed.py) before that was known, so they move with them. Only spots
	nobody recorded or fixed by hand, and only when every old spot on that map is far from
	where they stand now (the Horde Warbringer in the Barrens
	stands at 64.8,35.1, the hand-in still pointed at 46.7,8.7)."""
	tables = {'npc': npcs, 'object': objects}
	for q in quests.values():
		src = q.get('sources') or {}
		for who, k in (('start', 'start_pos'), ('end', 'end_pos')):
			if src.get(k) == 'corrections' or not q.get(k):
				continue
			if src.get(k) == 'recorded':
				# where you stood when the log took it (a shared quest, a second player's file) is no
				# second giver spot: on the giver's own map, keep only spots by the giver (the overnight
				# tester: Kebok in Booty Bay also had a spot 24 units up the coast)
				kind, _, i = str((q.get(who) or [''])[0]).partition(':')
				rec = tables.get(kind, {}).get(int(i)) if i.isdigit() else None
				if rec and (rec.get('sources') or {}).get('pos') == 'recorded' and len(q.get(who) or []) == 1:
					stand = rec.get('pos') or []
					kept = [p for p in q[k] if p[0] not in {s[0] for s in stand} or observed.near(p, stand, 4.0)]
					if kept and any(p[0] in {s[0] for s in stand} for p in kept):
						q[k] = kept
				continue
			# the first giver only: that is whose spot observed.py used (Rackmore's Log gives,
			# the Chest only sits beside it in the list)
			kind, _, i = str((q.get(who) or [''])[0]).partition(':')
			rec = tables.get(kind, {}).get(int(i)) if i.isdigit() else None
			if not rec or (rec.get('sources') or {}).get('pos') != 'recorded' or not rec.get('pos'):
				continue
			lead = rec['pos'][0]
			old = [p for p in q[k] if p[0] == lead[0]]
			if old and not any(observed.near(p, [lead], 4.0) for p in old):
				q[k] = [list(lead)] + [p for p in q[k] if p[0] != lead[0]]
				src[k] = 'stands'


def any_one(quests):
	"""A quest that waits on several of which no character can do two (each shuts the others, or they are the two
	sides', or different classes' or races') opens after any one of them. AllTheThings lists them all and leaves it
	at that, and a list read as "all of these" is a quest that never opens (Vejrek, after whichever trainer sent
	you). -> [quest]"""
	def apart(a, b):
		if b['id'] in (a.get('exclusive') or []) or a['id'] in (b.get('exclusive') or []) or {a.get('faction'), b.get('faction')} == {'A', 'H'}:
			return True
		return any(a.get(f) and b.get(f) and not set(a[f]) & set(b[f]) for f in ('classes', 'races'))
	out = []
	for qid, q in quests.items():
		pre = [quests[p] for p in q.get('pre') or [] if p != qid and p in quests]
		pre = [p for p in pre if 'vanilla_only' not in (p.get('flags') or []) and p.get('in_client') is not False]
		if len(pre) > 1 and not q.get('pre_required') and all(apart(a, b) for n, a in enumerate(pre) for b in pre[n + 1:]):
			q['pre_required'] = 1
			q.setdefault('sources', {})['pre_required'] = 'one-of'
			out.append(qid)
	return out


def drop_unknown(quests):
	"""Take out of every quest's links the quests the data has no record of. -> [(quest, field, id)]"""
	out = []
	for qid, q in sorted(quests.items()):
		for field in ('pre', 'next', 'exclusive'):
			gone = [p for p in q.get(field) or [] if p not in quests]
			if gone:
				q[field] = [p for p in q[field] if p in quests]
				if field == 'pre' and (q.get('pre_required') or 0) > len(q['pre']):
					q['pre_required'] = None
				if not q[field]:
					(q.get('sources') or {}).pop(field, None)
				out += [(qid, field, p) for p in gone]
	return out


def dump(name, obj):
	# one record per line: diffs stay readable and git stays small
	path = os.path.join(OUT, name)
	with open(path, 'w', encoding='utf-8', newline='\n') as fh:
		if isinstance(obj, dict) and all(isinstance(k, int) for k in obj):
			fh.write('{\n')
			keys = sorted(obj)
			for i, k in enumerate(keys):
				fh.write(f'"{k}":' + json.dumps(obj[k], ensure_ascii=False, separators=(',', ':')))
				fh.write(',\n' if i < len(keys) - 1 else '\n')
			fh.write('}\n')
		else:
			json.dump(obj, fh, ensure_ascii=False, indent=1)
			fh.write('\n')


if __name__ == '__main__':
	main()
