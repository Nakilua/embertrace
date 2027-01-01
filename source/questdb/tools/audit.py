"""audit.py: how complete is the quest database, zone by zone?

Reads questdb/data/*.json (from build.py) and writes
  questdb/data/coverage.json   every number, every gap, by quest id
  questdb/COVERAGE.md          the same, short enough to skim

A quest is checked for what a leveling guide needs to send you to it and back:
  name, giver, giver position, turn-in, objectives we can point at, min level, faction.
  complete  every check passes from a real source
  partial   we can find the giver, something else is missing or only guessed
  stub      we can't place the giver yet
"""
import collections
import re
import json
import os
import sys

CHECKS = ['name', 'giver', 'giver_pos', 'turn_in', 'objectives', 'min_level', 'faction']
REFERENCE = 'reference/foreverchanges_counts.json'


def load(root, name):
	return json.load(open(os.path.join(root, 'data', name), encoding='utf-8'))


def locatable(tag, npcs, objects, items, depth=0):
	kind, i = tag.split(':')
	# a dungeon mob or object counts as found: the guide sends you into that dungeon
	if kind == 'npc':
		r = npcs.get(i) or {}
		return bool(r.get('pos') or r.get('instance'))
	if kind == 'object':
		r = objects.get(i) or {}
		return bool(r.get('pos') or r.get('instance'))
	if kind == 'item' and depth == 0:
		it = items.get(i) or {}
		return any(locatable(s.replace('vendor:', 'npc:'), npcs, objects, items, 1) for s in it.get('sources', {}))
	return False


def check(q, npcs, objects, items):
	"""-> {check: 'ok' | 'guess' | 'missing'} and the list of what is missing."""
	r = {}
	r['name'] = 'ok' if q.get('name') else 'missing'
	r['giver'] = 'ok' if q.get('start') else 'missing'
	if q.get('start_pos'):
		r['giver_pos'] = 'ok'
	elif any(locatable(t, npcs, objects, items) for t in q.get('start') or []):
		r['giver_pos'] = 'ok'
	elif q.get('instance') and q.get('start'):
		r['giver_pos'] = 'guess'  # filed inside a dungeon: the giver is most likely in there
	else:
		r['giver_pos'] = 'missing'
	if q.get('end_pos') or any(locatable(t, npcs, objects, items) for t in q.get('end') or []):
		r['turn_in'] = 'ok'
	elif q.get('end') and q.get('instance'):
		r['turn_in'] = 'guess'  # we know who, and they are in the dungeon
	elif q.get('end_guess') and any(locatable(t, npcs, objects, items) for t in q['end_guess']):
		r['turn_in'] = 'guess'
	else:
		r['turn_in'] = 'missing'
	objs = q.get('objectives') or []
	rec = q.get('recorded_objectives')
	if rec is not None and all(o.get('area') or o.get('instance_map') or q.get('instance') for o in rec):
		r['objectives'] = 'ok'  # the recorder saw where each one happens (or there are none)
	elif objs:
		bad = [o for o in objs if not (o.get('area') or o.get('seen') or o.get('extra') or o.get('have') or q.get('instance') or locatable(o['target'], npcs, objects, items)
		                                or any(locatable(f, npcs, objects, items) for f in o.get('from', [])))]
		r['objectives'] = 'ok' if not bad else 'missing'
	elif q.get('game_objectives') == []:
		r['objectives'] = 'ok'  # the server's own description lists no counters: a talk or delivery quest
	elif q.get('objective_text') or (q.get('end') and (q.get('sources') or {}).get('name') in ('pfquest', 'server')):
		r['objectives'] = 'ok'  # pfQuest knows the quest and lists no targets: a talk or delivery quest
	else:
		r['objectives'] = 'missing'  # Forever quest with no targets in any source: unknown
	r['min_level'] = 'ok' if q.get('min_level') else 'missing'
	r['faction'] = 'ok' if q.get('faction') else 'missing'
	return r


def status(r):
	if r['giver'] != 'ok' or r['giver_pos'] == 'missing':
		return 'stub'
	return 'complete' if all(v == 'ok' for v in r.values()) else 'partial'


def run(root):
	quests = load(root, 'quests.json')
	npcs, objects, items = load(root, 'npcs.json'), load(root, 'objects.json'), load(root, 'items.json')
	meta = load(root, 'meta.json')
	names = {int(k): v for k, v in meta['map_names'].items()}
	inst_names = {int(k): v for k, v in meta['instances'].items()}
	new_maps = {2521, 2548, 2652, 2482}
	# (quest counts per zone from another site, to check ours against; not passed on, so without them that column is empty)
	path = os.path.join(root, REFERENCE)
	ref = json.load(open(path, encoding='utf-8')) if os.path.exists(path) else {'zones': {}, 'what': None, 'site_says': None}

	def bucket(q):
		cat = q.get('category')
		if q.get('instance'):
			n = inst_names.get(q['instance'])
			return ('Dungeons and raids', n or f"New Forever instance #{q['instance']}")
		if cat in ('Holidays',):
			return ('Events', 'Holidays and events')
		if cat == 'PVP':
			return ('Other', 'PvP and battlegrounds')
		if cat in ('Character', 'Professions', 'ExpansionFeatures', 'Craftables', 'WorldDrops', 'Promotions', 'Secrets', 'Unsorted'):
			return ('Other', {'Character': 'Class quests', 'Professions': 'Profession quests',
			                  'ExpansionFeatures': 'Forever features (campaign, special)'}.get(cat, cat))
		z = q.get('zone')
		if z in new_maps:
			return ('New in Forever', names.get(z, str(z)))
		if z and z in names:
			cont = 'Eastern Kingdoms' if 1416 <= z <= 1437 or z in (1453, 1455, 1458) else 'Kalimdor'
			return (cont, names[z])
		return ('Other', 'No zone yet')

	zones = collections.defaultdict(lambda: {'quests': 0, 'complete': 0, 'partial': 0, 'stub': 0,
	                                         'vanilla_only': 0, 'new_in_forever': 0, 'repeatable_or_event': 0,
	                                         'missing': collections.Counter(), 'guessed': collections.Counter(), 'ids': collections.defaultdict(list)})
	totals = collections.Counter()
	per_quest = {}
	set_aside = {}
	for sid, q in quests.items():
		flags = q.get('flags') or []
		g, z = bucket(q)
		if 'vanilla_only' in flags:
			# in vanilla but not in AllTheThings' Forever data: removed, or a gap. Counted apart.
			zones[(g, z)]['vanilla_only'] += 1
			zones[(g, z)]['ids']['vanilla_only'].append(q['id'])
			totals['vanilla_only'] += 1
			why = q.get('set_aside') or 'check_in_game'
			if q.get('in_client') is False:
				why = 'gone_from_client'  # the recorder's scan asked the game: no such quest
			elif q.get('in_client') and why == 'check_in_game':
				why = 'still_in_client'   # the game knows it: a real gap in AllTheThings' data
			totals['set_aside_' + why] += 1
			set_aside.setdefault(why, []).append(q['id'])
			continue
		r = check(q, npcs, objects, items)
		st = status(r)
		per_quest[sid] = {'status': st, **{k: v for k, v in r.items() if v != 'ok'}}
		zz = zones[(g, z)]
		zz['quests'] += 1
		zz[st] += 1
		zz['ids'][st].append(q['id'])
		totals['quests'] += 1
		totals[st] += 1
		if 'new_in_forever' in flags:
			zz['new_in_forever'] += 1
			totals['new_in_forever'] += 1
		if {'repeatable', 'event', 'daily'} & set(flags):
			zz['repeatable_or_event'] += 1
		for k, v in r.items():
			if v == 'missing':
				zz['missing'][k] += 1
				totals['missing_' + k] += 1
			elif v == 'guess':
				zz['guessed'][k] += 1
				totals['guessed_' + k] += 1

	rows = []
	for (g, z), d in zones.items():
		refn = ref['zones'].get(z)
		rows.append({'group': g, 'zone': z, **{k: v for k, v in d.items() if k not in ('missing', 'guessed', 'ids')},
		             'missing': dict(d['missing']), 'guessed': dict(d['guessed']),
		             'reference_count': refn, 'ids': {k: sorted(v) for k, v in d['ids'].items()}})
	order = {'New in Forever': 0, 'Eastern Kingdoms': 1, 'Kalimdor': 2, 'Dungeons and raids': 3, 'Events': 4, 'Other': 5}
	rows.sort(key=lambda r: (order.get(r['group'], 9), r['zone']))

	xw = meta['crosswalk']
	moved = sorted((v['zone_name'], v['x'], v['y'], v['median_error'], v['inliers'], v['pairs'])
	               for v in xw.values() if v['x'] != [1.0, 0.0] or v['y'] != [1.0, 0.0] or v['inliers'] < 0.7 * v['pairs'])
	cov = {'totals': dict(totals), 'zones': rows, 'quests': per_quest,
	       'set_aside': {k: sorted(v) for k, v in sorted(set_aside.items())},
	       'map_changes': [{'zone': m[0], 'x': m[1], 'y': m[2], 'median_error': m[3], 'agree': f'{m[4]}/{m[5]}'} for m in moved],
	       'reference': {k: ref[k] for k in ('what', 'site_says')}}
	cov['trades'] = trades(root)
	with open(os.path.join(root, 'data', 'coverage.json'), 'w', encoding='utf-8', newline='\n') as fh:
		json.dump(cov, fh, ensure_ascii=False, indent=1)
		fh.write('\n')
	write_md(root, cov, meta)
	t = totals
	print(f"audit: {t['quests']} quests in Forever: {t['complete']} complete, {t['partial']} partial, "
	      f"{t['stub']} stub; {t['vanilla_only']} vanilla-only set aside")




def trades(root):
	"""Counts for recipes.json and flightpaths.json: what a profession stop can be planned from."""
	if not os.path.exists(os.path.join(root, 'data', 'recipes.json')):
		return None
	recipes, fps = load(root, 'recipes.json'), load(root, 'flightpaths.json')
	rows = {}
	for r in recipes.values():
		if r.get('removed') or r.get('rank') is not None:
			continue
		d = rows.setdefault(r['skill_name'], collections.Counter())
		d['recipes'] += 1
		d['new_in_forever'] += bool(r.get('new_in_forever'))
		d['learned_at'] += r.get('learned_at') is not None
		d['where_to_get'] += bool(r.get('trainer') or r.get('sources'))
		d['makes'] += bool(r.get('makes'))
		d['reagents'] += bool(r.get('reagents'))
		d['colours'] += bool(r.get('colours'))
		d['client_only'] += bool(r.get('client_only'))
	f = collections.Counter()
	for p in fps.values():
		f['flight_points'] += 1
		f['placed'] += bool(p.get('pos'))
		f['named'] += bool(p.get('name'))
		f['routes'] += bool(p.get('to'))
	return {'professions': [dict(v, profession=k) for k, v in sorted(rows.items())], 'flight': dict(f)}


def pct(a, b):
	return f'{round(100 * a / b)}%' if b else '-'


def write_md(root, cov, meta):
	t = cov['totals']
	L = []
	L.append('# Quest coverage, zone by zone')
	L.append('')
	L.append('_Made by `questdb/tools/build.py`; do not edit by hand. The plain-words summary is in [REPORT.md](REPORT.md)._')
	L.append('')
	src = ', '.join(f"{s['id']} @ {s['commit'][:7]}" for s in meta['built_from'])
	L.append(f'Built from {src}.')
	if meta.get('overlays_applied'):
		L.append('Overlays: ' + ', '.join(f"{o['file']} ({o['fields']} fields)" for o in meta['overlays_applied']) + '.')
	L.append('')
	L.append(f"**{t.get('quests', 0)} quests** are in Forever by AllTheThings' data: "
	         f"**{t.get('complete', 0)} complete** ({pct(t.get('complete', 0), t.get('quests', 0))}), "
	         f"**{t.get('partial', 0)} partial**, **{t.get('stub', 0)} stub**. "
	         f"{t.get('new_in_forever', 0)} of them are new in Forever. "
	         f"Another {t.get('vanilla_only', 0)} vanilla quests are set aside: pfQuest has them, Forever's data doesn't.")
	L.append('')
	L.append('What is missing, across all quests:')
	L.append('')
	for k in CHECKS:
		m, gu = t.get('missing_' + k, 0), t.get('guessed_' + k, 0)
		if m or gu:
			how = {'turn_in': 'guessed (from the quest chain, or placed in their dungeon)', 'giver_pos': 'placed in their dungeon'}.get(k, 'guessed')
		L.append(f"- **{k.replace('_', ' ')}:** {m} missing" + (f", {gu} {how}" if gu else ''))
	L.append('')
	L.append('Complete = name, giver and where they stand, turn-in, objectives we can point at, min level, faction. '
	         'Partial = we can find the giver but something else is missing or guessed. Stub = we cannot place the giver. '
	         'Reference = the count foreverchanges.pro shows for the zone (a cross-check only; their zones are drawn a bit differently).')
	group = None
	for r in cov['zones']:
		if r['group'] != group:
			group = r['group']
			L.append('')
			L.append(f'## {group}')
			L.append('')
			L.append('| Zone | Quests | Complete | Partial | Stub | New | Reference | Vanilla-only | Most missing |')
			L.append('|---|---:|---:|---:|---:|---:|---:|---:|---|')
		miss = ', '.join(f'{k.replace("_", " ")} {v}' for k, v in sorted(r['missing'].items(), key=lambda kv: -kv[1])[:3])
		L.append(f"| {r['zone']} | {r['quests']} | {r['complete']} | {r['partial']} | {r['stub']} | {r['new_in_forever']} | "
		         f"{r['reference_count'] if r['reference_count'] is not None else ''} | {r['vanilla_only'] or ''} | {miss} |")
	L.append('')
	L.append('## Vanilla quests set aside')
	L.append('')
	L.append('pfQuest has these, AllTheThings\' Forever data does not. Most were never in the live game or are not leveling quests. '
	         'Only "check in game" ones could matter for a leveling route; the recorder\'s quest scan says whether each still exists.')
	L.append('')
	labels = {'unused': 'Unused, test or never added', 'endgame': 'Level 58+ (raid, war effort, endgame)', 'event': 'Holiday or world event',
	          'pvp': 'PvP and battlegrounds', 'mount_or_promo': 'Mount swaps and promos', 'check_in_game': 'Check in game',
	          'gone_from_client': 'Checked in game: gone', 'still_in_client': 'Checked in game: still there (a real gap)'}
	for k, ids in cov['set_aside'].items():
		tail = ': ' + ', '.join(str(i) for i in ids) if k in ('check_in_game', 'still_in_client') else ''
		L.append(f'- **{labels.get(k, k)}:** {len(ids)}{tail}')
	L.append('')
	L.append('## Maps Forever redrew')
	L.append('')
	L.append('pfQuest positions are turned into Forever map positions with a fit learned from NPCs both sources place. '
	         'Zones not listed line up. A low agree count means many NPCs moved (or wander), so pfQuest positions there are a fallback only.')
	L.append('')
	L.append('| Zone | x\' = a·x + b | y\' = a·y + b | Median error | NPCs that agree |')
	L.append('|---|---|---|---:|---:|')
	for m in cov['map_changes']:
		L.append(f"| {m['zone']} | {m['x'][0]}·x + {m['x'][1]} | {m['y'][0]}·y + {m['y'][1]} | {m['median_error']} | {m['agree']} |")
	L.append('')
	tr = cov.get('trades')
	if tr:
		L.append('## Professions and flight points')
		L.append('')
		L.append('AllTheThings lists the recipes, the skill you learn each at and where you get it. What a recipe makes, '
		         'its reagents and its skill-up colours (yellow, green, grey) come from the game client\'s tables: '
		         'run `tools/client_tables.py` on a PC, see README.md. A profession stop cannot be planned until those three columns fill.')
		L.append('')
		L.append('| Profession | Recipes | New | Learned-at skill | Where to get it | What it makes | Reagents | Colours |')
		L.append('|---|---:|---:|---:|---:|---:|---:|---:|')
		for r in tr['professions']:
			L.append(f"| {r['profession']} | {r['recipes']} | {r.get('new_in_forever', 0)} | {r.get('learned_at', 0)} | "
			         f"{r.get('where_to_get', 0)} | {r.get('makes', 0)} | {r.get('reagents', 0)} | {r.get('colours', 0)} |")
		f = tr['flight']
		L.append('')
		L.append(f"**Flight points:** {f.get('flight_points', 0)} known, {f.get('placed', 0)} with the flight master's spot, "
		         f"{f.get('named', 0)} named, {f.get('routes', 0)} with their routes and fares.")
		L.append('')
	open(os.path.join(root, 'COVERAGE.md'), 'w', encoding='utf-8', newline='\n').write('\n'.join(L))


if __name__ == '__main__':
	run(sys.argv[1] if len(sys.argv) > 1 else os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
