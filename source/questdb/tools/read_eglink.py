"""Read EG Link's published data (CC BY 4.0, https://github.com/JIVESCORP/eg-link-output-wowf).

  Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0.

EG Link is an addon whose players upload what their own game showed them: which window an NPC
opened and where they stood, which quests it offered and took, where a quest's count went up,
where a creature died, which boss fights happened in one run, and the server's own description
of every quest. It publishes one folder per client build. We read every build, oldest first,
so a newer build's facts replace an older one's and positions add up.

What comes out (ids are the game's own, positions are ours: [uiMap, x, y] in 0-100 map units):

  npcs / objects [id] = {name, pos, seen, offers, takes, kinds, side}
        pos    where players stood with its window open: within a few yards of it. Clustered,
               most-seen spot first.
        offers / takes   quest ids it gave / ended, as the game showed them.
  quests [id]  = the server's description: {name, level, min_level, info, next, start_item,
               objectives: [{type, id, need, text}], drops: [item ids], races}
  progress [quest] = {objective number: {type, pos}}   where the count went up
  completed [quest] = pos                              where a count-less quest became complete
  mobs [id]    = {name, pos, levels, log}              where players stood when it died; log =
               {instance map: [[world x, world y], ...]} from combat logs inside an instance
  encounters [id] = {name, map, bosses, kills, same_run}
  before [quest] = quests every character had finished before taking it (an upper bound on its
               prerequisites: a real prerequisite is always in this list, the list holds more);
               before_n [quest] = how many characters that rests on
  uses [quest] = {item id: {targets, pos}}             items used for a quest, and on what
  drops [item] = {'npc:123': chance}                   quest items seen in loot windows: the share of all the
               windows players opened on it, every build together; None under ENOUGH windows (one lucky
               look is not a 100% drop)
  scan         = {open, closed}                        EG Link asks the live server about every quest
               the client lists, and the server describes only quests that are open: open = it
               answered, closed = asked and never answered (an event that is over, or content
               not switched on yet)
"""
import collections
import glob
import json
import math
import os

CREDIT = 'Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0.'
PRODUCTS = ('wow_classic_beta', 'wowf')  # the beta first, the live game on top
# Builds from the live game's launch (4 November 2026) on. A position seen on one of these
# outranks a beta position for the same thing: the beta moved people around.
LIVE_FROM = 70790
ENOUGH = 10  # loot windows before a share of them says anything
NEAR = 0.8  # map units: stand spots closer than this are one spot


def _build_no(path):
	return int(os.path.basename(path).rsplit('.', 1)[-1])


def _pos(p):
	"""EG Link position -> [uiMap, x, y] in 0-100, or None when the game had no map there."""
	if not isinstance(p, dict) or not p.get('uiMap') or p.get('mapX') is None or p.get('mapY') is None:
		return None
	return [int(p['uiMap']), round(p['mapX'] * 100, 2), round(p['mapY'] * 100, 2)]


def cluster(points, near=NEAR):
	"""Group points on the same map that sit within `near` of a group's centre. Returns the
	centres as [uiMap, x, y] (one decimal), the group with the most points first."""
	groups = []
	for m, x, y in points:
		for g in groups:
			if g[0] == m and math.hypot(g[1] / g[3] - x, g[2] / g[3] - y) <= near:
				g[1] += x
				g[2] += y
				g[3] += 1
				break
		else:
			groups.append([m, x, y, 1])
	groups.sort(key=lambda g: -g[3])
	return [[g[0], round(g[1] / g[3], 1), round(g[2] / g[3], 1)] for g in groups]


def _load(path):
	try:
		with open(path, encoding='utf-8') as fh:
			return json.load(fh)
	except (OSError, ValueError):
		return {}


def builds(root):
	out = []
	for prod in PRODUCTS:
		out += sorted(glob.glob(os.path.join(root, 'data', prod, '*')), key=_build_no)
	return [b for b in out if os.path.isdir(b)]


def creature_names(root):
	"""{creature id: name} from the game client's English creature cache (creature_details.enUS.json) in every
	build, the newest build's name winning. creatures.json carries other locales' names: not read."""
	out = {}
	for b in builds(root):
		d = _load(os.path.join(b, 'creature_details.enUS.json'))
		for cid, r in (d.get('creatures') or {}).items():
			if isinstance(r, dict) and r.get('name') and cid.isdigit():
				out[int(cid)] = r['name']
	return out


def read(root):
	who = {'npcs': {}, 'objects': {}}
	spots = {'npcs': collections.defaultdict(lambda: [[], []]), 'objects': collections.defaultdict(lambda: [[], []])}
	quests, before, encounters, uses = {}, {}, {}, {}
	described, no_data = set(), set()
	before_n = collections.Counter()
	progress = collections.defaultdict(dict)
	prog_pts = collections.defaultdict(lambda: [[], []])
	done_pts = collections.defaultdict(lambda: [[], []])
	mobs, mob_pts = {}, collections.defaultdict(lambda: [[], []])
	drops = collections.defaultdict(dict)
	opened = collections.Counter()   # loot windows players opened on each thing
	found = builds(root)
	if not found:
		raise FileNotFoundError(f'no EG Link builds under {root}')
	for b in found:
		live = 1 if (os.path.basename(os.path.dirname(b)) == 'wowf' and _build_no(b) >= LIVE_FROM) else 0

		# ---- who stands where, and which quests they give and take ----
		d = _load(os.path.join(b, 'npcs.json'))
		for coll in ('npcs', 'objects'):
			for sid, r in (d.get(coll) or {}).items():
				i = int(sid)
				rec = who[coll].setdefault(i, {'name': None, 'seen': 0, 'offers': set(), 'takes': set(), 'kinds': set(), 'side': set()})
				rec['name'] = r.get('name') or rec['name']
				rec['seen'] += r.get('windows') or 0
				rec['offers'] |= {int(q) for q in (r.get('offers') or {})}
				rec['takes'] |= {int(q) for q in (r.get('takes') or {})}
				rec['kinds'] |= set(r.get('interactions') or [])
				if r.get('side'):
					rec['side'].add(r['side'])
				for p in r.get('positions') or []:
					p = _pos(p)
					if p:
						spots[coll][i][live].append(p)
		# trainers and vendors are windows too; their own files carry positions as well
		for name in ('trainers', 'vendors'):
			d = _load(os.path.join(b, name + '.json'))
			for sid, r in (d.get(name) or {}).items():
				if not sid.isdigit():
					continue
				i = int(sid)
				rec = who['npcs'].setdefault(i, {'name': None, 'seen': 0, 'offers': set(), 'takes': set(), 'kinds': set(), 'side': set()})
				rec['name'] = r.get('name') or rec['name']
				rec['kinds'].add('Trainer' if name == 'trainers' else 'Merchant')
				for p in r.get('positions') or []:
					p = _pos(p)
					if p:
						spots['npcs'][i][live].append(p)

		# ---- the server's description of each quest ----
		d = _load(os.path.join(b, 'quests.enUS.json'))
		for sid, r in (d.get('quests') or {}).items():
			quests[int(sid)] = {
				'name': r.get('title'), 'level': r.get('level'), 'min_level': r.get('minLevel'),
				'info': r.get('questInfoId'), 'next': r.get('nextQuestId'), 'start_item': r.get('startItemId'),
				'races': r.get('raceMask'), 'zone_area': r.get('zoneAreaId'), 'sort': r.get('categoryId'),
				'flags': r.get('flags'),
				'objectives': [{'type': o.get('type'), 'id': o.get('objectId'), 'need': o.get('amount'), 'text': o.get('text')}
				               for o in r.get('objectives') or []],
				'drops': [x['itemId'] for x in r.get('itemDrops') or [] if x.get('itemId')],
				'text': r.get('objectivesText'),
			}

		# ---- where quests moved ----
		d = _load(os.path.join(b, 'objectives.json'))
		for sid, objs in (d.get('quests') or {}).items():
			for idx, r in objs.items():
				if not str(idx).isdigit():
					continue
				progress[int(sid)].setdefault(int(idx), {})['type'] = r.get('type')
				for p in r.get('positions') or []:
					p = _pos(p)
					if p:
						prog_pts[(int(sid), int(idx))][live].append(p)
		for sid, r in (d.get('completed') or {}).items():
			for p in r.get('positions') or []:
				p = _pos(p)
				if p:
					done_pts[int(sid)][live].append(p)

		d = _load(os.path.join(b, 'item_uses.json'))
		for sid, items in (d.get('quests') or {}).items():
			for iid, r in items.items():
				u = uses.setdefault(int(sid), {}).setdefault(int(iid), {'targets': set(), 'pos': []})
				u['targets'] |= {t for t in (r.get('targets') or {}) if t.startswith(('npc:', 'object:'))}
				u['pos'] += [p for p in map(_pos, r.get('positions') or []) if p]

		d = _load(os.path.join(b, 'quest_prerequisites.json'))
		for sid, r in (d.get('quests') or {}).items():
			seen = set(r.get('before') or [])
			# every build is its own sample of characters: a real prerequisite is in all of them
			before[int(sid)] = (before[int(sid)] & seen) if int(sid) in before else seen
			before_n[int(sid)] += r.get('characters') or 0

		# ---- creatures: where they died ----
		d = _load(os.path.join(b, 'creatures.json'))
		for sid, r in (d.get('creatures') or {}).items():
			i = int(sid)
			m = mobs.setdefault(i, {'name': None, 'levels': set(), 'boss': False})
			m['name'] = r.get('name') or (r.get('combatLog') or {}).get('name') or m['name']
			m['levels'] |= {int(x) for x in (r.get('levels') or {}) if str(x).isdigit()}
			m['boss'] = m['boss'] or bool(r.get('questBoss'))
			# the combat log's own positions: world yards, and the only ones there are inside an
			# instance (the game has no map in there). Kept per instance map, outdoors left out.
			for p in (r.get('combatLog') or {}).get('positions') or []:
				if p.get('map') not in (None, 0, 1) and p.get('x') is not None and p.get('y') is not None:
					m.setdefault('log', {}).setdefault(int(p['map']), []).append([round(p['x'], 1), round(p['y'], 1)])
			for p in r.get('positions') or []:
				p = _pos(p)
				if p:
					mob_pts[i][live].append(p)

		d = _load(os.path.join(b, 'encounters.json'))
		for sid, r in (d.get('encounters') or {}).items():
			e = encounters.setdefault(int(sid), {'name': None, 'map': None, 'bosses': set(), 'kills': 0, 'runs': 0,
			                                     'same_run': collections.Counter(), 'world': []})
			e['name'] = r.get('name') or e['name']
			e['map'] = r.get('map', e['map'])
			e['bosses'] |= set(r.get('bosses') or [])
			e['kills'] += r.get('kills') or 0
			e['runs'] += r.get('runs') or 0
			for k, n in (r.get('sameRun') or {}).items():
				e['same_run'][int(k)] += n
			e['world'] += [[p.get('map'), p.get('x'), p.get('y')] for p in r.get('positions') or [] if p.get('x') is not None]

		# ---- the server's own answer: is this quest open? (the live game only) ----
		if live:
			d = _load(os.path.join(b, 'quest_scan.json'))
			described |= {int(k) for k in (d.get('described') or {}) if str(k).isdigit()}
			no_data |= {int(k) for k in (d.get('noData') or []) if str(k).isdigit()}

		# ---- quest items: who dropped them while the quest was on ----
		d = _load(os.path.join(b, 'loot.json'))
		for key, r in (d.get('sources') or {}).items():
			parts = key.split('|')
			if not parts[0].startswith(('npc:', 'object:')):
				continue
			tag = parts[0]
			opened[tag] += r.get('windows') or 0
			for iid, it in (r.get('items') or {}).items():
				if it.get('quest') and str(iid).isdigit():
					drops[int(iid)][tag] = drops[int(iid)].get(tag, 0) + (it.get('drops') or 0)

	def best(pair, near=NEAR):
		"""Live-game positions when there are any, else the beta's."""
		return cluster(pair[1] or pair[0], near)

	out = {'npcs': {}, 'objects': {}}
	for coll in ('npcs', 'objects'):
		for i, rec in who[coll].items():
			out[coll][i] = {'name': rec['name'], 'seen': rec['seen'], 'offers': sorted(rec['offers']),
			                'takes': sorted(rec['takes']), 'kinds': sorted(rec['kinds']),
			                'side': sorted(rec['side']), 'pos': best(spots[coll][i])}
	for (q, idx), pair in prog_pts.items():
		progress[q][idx]['pos'] = best(pair, 1.5)
	for q in progress:
		for idx in progress[q]:
			progress[q][idx].setdefault('pos', [])
	for i, m in mobs.items():
		m['levels'] = sorted(m['levels'])
		m['pos'] = best(mob_pts[i], 1.5)
	for e in encounters.values():
		e['bosses'] = sorted(e['bosses'])
		e['same_run'] = dict(e['same_run'])
	for q in uses.values():
		for u in q.values():
			u['targets'] = sorted(u['targets'])
			u['pos'] = cluster(u['pos'], 1.5)
	out.update({
		'quests': quests, 'progress': dict(progress),
		'completed': {q: best(pair, 1.5) for q, pair in done_pts.items()},
		'mobs': mobs, 'encounters': encounters, 'before': {q: sorted(v) for q, v in before.items()}, 'before_n': dict(before_n),
		'uses': uses,
		'drops': {i: {t: (min(n / opened[t], 1.0) or None) if opened[t] >= ENOUGH else None for t, n in d.items()}
		          for i, d in drops.items()}, 'builds': [os.path.basename(b) for b in found],
		'scan': {'open': described, 'closed': no_data - described},
	})
	return out


if __name__ == '__main__':
	import sys
	d = read(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '.sources', 'eglink'))
	print({k: len(v) for k, v in d.items()})
