"""observed.py: lay what players' games actually saw over the merged database.

Two open sources record the live game rather than describe it from old tables:

  EG Link (CC BY 4.0)         read_eglink.py     where players stood at an NPC's window, the
                                                 quests it gave and took, where a quest's count
                                                 went up, and the server's own quest description
  QuestieDB Forever (GPLv3)   read_questiedb.py  QuestieTrace spawns, quest starts and ends, drops,
                                                 which quest followed which, and hand fixes

A thing seen in the game outranks a thing copied from a table, so this pass runs after
AllTheThings, pfQuest and forever-db have filled the database, and before our own recorder
and hand corrections.

What it settles, in order:

  1. Where NPCs and objects stand. Seen spots first; then forever-db's Forever-frame spots;
     AllTheThings and the pfQuest fit only when nothing better exists. Forever redrew some
     maps (Mulgore, Eastern Plaguelands, Redridge, Stormwind), and both older sources carry
     spots in the old frame there.
  2. Who gives and takes each quest, and where: the giver's and turn-in's spot follow (1).
  3. Each quest's counters, in the order the game lists them (`game_objectives`), with where
     players made progress on each (`seen` on the objective).
  4. Names, levels and the level you can take it at, as the server says them.
  5. What drops a quest item.
  6. Prerequisites the traces saw, where we had none, and ones the game disproved.

Every change is counted in the report this returns, which build.py keeps in meta.json.
"""
import collections
import math

SAME = 1.5      # map units: a spot this close to a seen one is the same spot
FEW = 4         # this few spots = someone standing somewhere, not a cloud of mobs
GHOST = 150     # yards: a spot nobody backs, this far from where someone was seen, is not theirs
# Really in more places than players' games have told us so far: Rexxar walks from Stonetalon to Feralas, and an
# Alliance Brigadier General stands at every battlefield.
WANDERS = {10182, 15351}
KEEP = 6        # at most this many spots for someone who stands somewhere

GAME_TYPE = {'monster': 'npc', 'talkTo': 'npc', 'item': 'item', 'gameObject': 'object'}
# what the quest log calls each of the server's objective types (as our recorder writes them)
LOG_TYPE = {'monster': 'monster', 'talkTo': 'monster', 'item': 'item', 'gameObject': 'object',
            'areaTrigger': 'event', 'areaTriggerEnter': 'event', 'criteriaTree': 'event'}


def gap(a, b):
	return math.hypot(a[1] - b[1], a[2] - b[2]) if a[0] == b[0] else None


def near(p, pts, within=SAME):
	return any((gap(p, o) or 0) <= within for o in pts if o[0] == p[0])


def merge_spots(*lists, within=0.8):
	"""Union of spot lists; a later spot within `within` of an earlier one is dropped."""
	out = []
	for pts in lists:
		for p in pts or []:
			if not near(p, out, within):
				out.append([p[0], round(p[1], 1), round(p[2], 1)])
	return out


def seen_spots(coll, i, eg, qdb):
	"""Where the game showed this NPC or object: (spots, how we know).
	A Questie hand fix that sets `spawns` is their team's checked answer and stands alone."""
	fix = (qdb['fixes'].get(coll) or {}).get(i) or {}
	trace = (qdb[coll].get(i) or {}).get('pos') or []
	egp = (eg[coll].get(i) or {}).get('pos') or []
	if fix.get('spawns'):
		return merge_spots(fix['spawns'], fix.get('spawns_add')), 'questie-fix'
	pts = merge_spots(egp, trace, fix.get('spawns_add'))
	gone = fix.get('spawns_remove') or []
	if gone:
		pts = [p for p in pts if not near(p, gone, 0.5)]
	return pts, ('seen' if pts else None)


_ROUTE = None


def yards(a, b):
	"""Yards between two spots, whichever maps name them (route/build_route.py). None when a map has no
	place in the world on record; a hundred thousand when they are on two continents."""
	global _ROUTE
	if _ROUTE is None:
		import os
		import sys
		sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'route'))
		import build_route
		_ROUTE = build_route
	d = _ROUTE.yards_apart(a, b)
	if d is None and _ROUTE.world_of(a) and _ROUTE.world_of(b):
		return 100000
	return d


def _world(p):
	"""(continent, x, y) of a spot in squares of a thousand yards, or None."""
	yards(p, p)
	w = _ROUTE.world_of(p)
	return w and (w[0], round(w[1] / 1000), round(w[2] / 1000))


def ghost(p, truth, others):
	"""A spot on another map than the ones somebody was seen on, that no second table has either and that
	is really somewhere else in the world. A table may write a quest's spots on everybody who gives it, so
	Priestess Alathea of Darnassus also "stood" in seven other towns (Kharanos took her hand-in)."""
	if near(p, others, 3.0):
		return False
	away = [yards(p, t) for t in truth]
	return all(d is not None and d > GHOST for d in away)


def settle_spots(rec, seen, how, fdb_pts, thin, st, what, person=True, pf_pts=()):
	"""One NPC's or object's spots, best evidence first (see the module note). Returns True
	when its first spot moved by more than SAME (someone who was standing in the wrong place)."""
	old = [p for p in rec.get('pos') or []]
	src = rec.get('pos_source')
	if src == 'foreverdb-door' and not seen:
		return False   # stands inside a dungeon: its spot is the door, set elsewhere
	truth = seen or []
	moved = False
	was = old
	if truth and what == 'npc' and person and rec.get('id') not in WANDERS:
		maps = {p[0] for p in truth}
		n = len(old) + len(fdb_pts)
		old, fdb_pts = ([p for p in old if p[0] in maps or not ghost(p, truth, fdb_pts)],
		                [p for p in fdb_pts if p[0] in maps or not ghost(p, truth, was + list(pf_pts))])
		if len(old) + len(fdb_pts) < n:
			st[f'{what}: spots dropped, only a shared quest said so'] += n - len(old) - len(fdb_pts)
	if truth:
		few = len(truth) <= FEW and len(old) <= FEW and len(fdb_pts) <= FEW
		if few:
			# Someone who stands somewhere: the seen spots, most-seen first. A spot the tables
			# have on the same map but somewhere else is dropped: the game has spoken. Spots
			# on other maps stay as later choices: a city and the zone around it both show the
			# same person, and so do two zone maps that overlap.
			maps = {p[0] for p in truth}
			other = [p for p in merge_spots(fdb_pts, old, within=SAME) if p[0] not in maps]
			new = (merge_spots(truth, within=SAME) + other)[:KEEP]
			moved = bool(old) and not near(old[0], truth)
		else:
			# a cloud of spawns: keep what we had and add every seen spot it lacks. Only when
			# the game's spots miss our cloud and hit forever-db's (an old-frame cloud in a zone
			# Forever redrew) does forever-db's take its place.
			base = old
			hit_old = sum(1 for p in truth if near(p, old, 3.0))
			if fdb_pts and hit_old < len(truth) / 2 and sum(1 for p in truth if near(p, fdb_pts, 3.0)) >= len(truth) / 2:
				base, moved = fdb_pts, bool(old)
			new = thin(merge_spots(base, truth, within=SAME))
		if new != was:
			rec['pos'] = new
			st[f'{what}: spots set from the game'] += 1
			if not was:
				st[f'{what}: had no spot, now has one'] += 1
			elif moved:
				st[f'{what}: was in the wrong place'] += 1
		else:
			st[f'{what}: spot confirmed by the game'] += 1
		rec['pos_source'] = how
		rec['seen'] = True
		if src == 'foreverdb-door':
			rec.pop('inside', None)
	elif person and fdb_pts and src in ('att', 'pfquest') and len(old) <= FEW and len(fdb_pts) <= FEW:
		# Someone who gives or takes a quest, and nobody has opened their window yet. forever-db's
		# spots are Forever-frame and agree with the game 97 times in 100 where both exist;
		# the older sources miss far more often. (A cloud of mobs stays as it is: forever-db
		# keeps a few coarse points per mob, the older sources every spawn.)
		if not any(near(p, fdb_pts, 3.0) for p in old):
			moved = bool(old)
			rec['pos'] = merge_spots(fdb_pts, within=SAME)[:KEEP]
			rec['pos_source'] = 'foreverdb'
			st[f'{what}: old-frame spot replaced by forever-db'] += 1
	return moved


def redrawn_maps(xw):
	"""{uiMap: (ax, bx, ay, by)} for the maps Forever redrew: the zones whose fit from the old
	coordinates is not "nothing changed" (Redridge, Stormwind, Mulgore, Eastern Plaguelands)."""
	out = {}
	for t in xw.values():
		ax, bx = t['x']
		ay, by = t['y']
		if abs(ax - 1) > 0.02 or abs(ay - 1) > 0.02 or abs(bx) > 1 or abs(by) > 1:
			out[t['map']] = (ax, bx, ay, by)
	return out


ON_IT = 1.0       # map units: a spot this close to somebody is theirs


def old_frame(quests, npcs, objects, pf_spots, fits, st):
	"""AllTheThings types its spots by hand, and on the maps Forever redrew many of them are
	still the old map's numbers (Stormwind's Flame at 38.9, 62.3 is 49.8, 72.6 on Forever's
	Stormwind). A spot is called old-frame only on proof: it misses the thing it is about, and
	the same numbers pushed through that map's old-to-new fit land on it."""
	def reframe(p):
		f = fits.get(p[0])
		return [p[0], round(f[0] * p[1] + f[1], 1), round(f[2] * p[2] + f[3], 1)] if f else None

	def fix(pts, truth, within):
		out, n = [], 0
		for p in pts:
			r = reframe(p)
			# Mulgore moved by only three or four of its hundred parts: Bloodhoof's people stood near enough
			# to where they really are to pass, 145 yards off. So a spot that is merely near moves as well,
			# when the fit puts it right on the thing.
			if r and truth and (not near(p, truth, within) and near(r, truth, within)
			                    or not near(p, truth, ON_IT) and near(r, truth, ON_IT)):
				out.append(r)
				n += 1
			else:
				out.append(p)
		return out, n

	for table, k in ((npcs, 'npc'), (objects, 'object')):
		for i, rec in table.items():
			if rec.get('pos_source') != 'att' or not rec.get('pos'):
				continue
			new, n = fix(rec['pos'], pf_spots(k, i), 3.0)
			if n:
				rec['pos'], rec['pos_source'] = new, 'att-reframed'
				st[f'{k}: old-map spot moved onto Forever\'s map'] += 1

	def where(tags):
		out = []
		for t in tags or []:
			k, _, i = str(t).partition(':')
			rec = {'npc': npcs, 'object': objects}.get(k, {}).get(int(i)) if i.isdigit() else None
			if rec and rec.get('pos_source') != 'foreverdb-door':
				out += rec.get('pos') or []
		return out

	for q in quests.values():
		if q.get('start_pos') and q.get('sources', {}).get('start_pos') == 'att':
			new, n = fix(q['start_pos'], where(q.get('start')), 4.0)
			if n:
				q['start_pos'] = new
				q['sources']['start_pos'] = 'att-reframed'
				st['giver spot: old-map spot moved onto Forever\'s map'] += 1
		for ob in q.get('objectives') or []:
			if ob.get('area') and not str(ob['target']).startswith('area:'):
				new, n = fix(ob['area'], where([ob['target']] + list(ob.get('from') or [])), 3.0)
				if n:
					ob['area'] = new
					ob['area_source'] = 'att-reframed'
					st['objective spot: old-map spot moved onto Forever\'s map'] += 1


def align_objectives(q, npcs, objects, items):
	"""Put a quest's objectives in the order the game's log lists them (`game_objectives`),
	one for one, so "objective 2" means the same thing to the game and to us. The map marks
	ask for an objective by the game's number: with our own order, finishing one objective
	could hide another's marks.

	Each of the game's objectives takes the one of ours about the same thing; one of ours that
	names what drops the item the game counts becomes that item, dropped by it; a counter of the
	game's we know nothing of gets a place-holder so the numbers still line up. Ours that the
	game does not count come last, marked `extra`. Returns what changed, or None."""
	game = q.get('game_objectives') or []
	ours = list(q.get('objectives') or [])
	if not game:
		return None
	names = {'npc': npcs, 'object': objects, 'item': items}

	def name(tag):
		k, _, i = str(tag).partition(':')
		return ((names.get(k) or {}).get(int(i)) or {}).get('name') if i.isdigit() else None

	def drops(item_tag, src_tag):
		rec = items.get(int(item_tag.split(':')[1])) or {}
		return src_tag in (rec.get('sources') or {})

	used, rows = set(), []

	def take(pred):
		for n, o in enumerate(ours):
			if n not in used and pred(o):
				used.add(n)
				return dict(o)
		return None

	for g in game:
		tag = g.get('tag')
		ob = None
		if tag:
			ob = take(lambda o: o['target'] == tag)
			if not ob and tag.startswith('item:'):
				src = take(lambda o: o['target'].split(':')[0] in ('npc', 'object') and drops(tag, o['target']))
				if src:
					ob = {k: v for k, v in src.items() if k != 'target'}
					ob['target'] = tag
					ob['from'] = list(dict.fromkeys([src['target']] + list(src.get('from') or [])))
			if not ob and tag.startswith('npc:') and name(tag):
				ob = take(lambda o: o['target'].startswith('npc:') and name(o['target']) == name(tag))
			if not ob:
				ob = {'target': tag, 'source': 'server'}
		else:
			ob = take(lambda o: o['target'].startswith('area:')) or {'target': 'area:0', 'source': 'server', 'placeholder': True}
		rows.append((g, ob))
	# A counter of the game's that we cannot put anywhere (no name for it, or an unseen "credit"
	# creature with no spawn) and one of ours left over are each other when they pair up one
	# for one: "Speak with Katherine and Learn More" counts on a hidden creature, and ours is
	# Katherine herself.
	def placed(tag):
		k, _, i = str(tag).partition(':')
		if k == 'item':
			return bool(((items.get(int(i)) or {}).get('sources')))
		return bool(((names.get(k) or {}).get(int(i)) or {}).get('pos'))
	left = [n for n in range(len(ours)) if n not in used]
	blank = [i for i, (g, ob) in enumerate(rows)
	         if ob.get('placeholder') or (ob.get('source') == 'server' and not ob.get('from') and not placed(ob['target']))]
	if left and len(left) == len(blank):
		for i, n in zip(blank, left):
			mine = dict(ours[n])
			if rows[i][0].get('tag'):
				mine['counts_as'] = rows[i][0]['tag']   # the game's own id for this counter
			rows[i] = (rows[i][0], mine)
			used.add(n)
		left = []
	out = []
	for g, ob in rows:
		if g.get('need'):
			ob['need'] = g['need']
		if g.get('text'):
			ob['said'] = g['text']
		if g.get('type'):
			ob['log'] = g['type']
		if g.get('talk'):
			ob['kind'] = 'talk'
		if g.get('seen'):
			ob['seen'] = g['seen']
		if ob.get('placeholder') and (g.get('seen') or q.get('completed_pos')) and not ob.get('area'):
			ob['area'] = list(g.get('seen') or q['completed_pos'])
		out.append(ob)
	# trailing counters we know nothing about (no place, no name) add nothing: drop them
	while out and out[-1].get('placeholder') and not out[-1].get('area') and not out[-1].get('said'):
		out.pop()
	for n in left:
		ob = dict(ours[n])
		ob['extra'] = True
		out.append(ob)
	if out == ours:
		return None
	before = [o['target'] for o in ours]
	q['objectives'] = out
	after = [o['target'] for o in out]
	if before == after:
		return 'facts added'
	if sorted(before) == sorted(after):
		return 'reordered'
	return 'changed'


SNAP = 3.0   # as route/build_route.py: a quest's own spot this close to the real thing is about it


COUNTER = 45     # yards: this near a mailbox, a banker or an auctioneer, a count went up at their counter
# Nothing on record says where these are from, and the counter may well be the place: an errand in Thunder Bluff,
# one in Bloodhoof, and a shipping label by Orgrimmar's bank.
AT_COUNTER = {76160, 76240, 98248}
BESIDE = 60      # yards: a source this near a seen spot is what the count was about


def counters(quests, npcs, objects, items, st):
	"""A quest item's count also goes up when you take it out of the mail, the bank or the auction house, so
	players' spots put a mark on Stormwind's bank for goretusk livers. Such a spot goes, unless something
	that has the item stands right there. Returns what was dropped: [(quest, objective, item, spots, left)]."""
	desks = [p for r in objects.values() if (r.get('name') or '').strip().lower() == 'mailbox' for p in r.get('pos') or []]
	desks += [p for r in npcs.values() if set(r.get('jobs') or []) & {'Auctioneer', 'Banker', 'CharacterBanker'} for p in r.get('pos') or []]
	at = collections.defaultdict(list)
	for d in desks:
		at[_world(d)].append(d)

	def desk(p):
		w = _world(p)
		return w and any(yards(p, d) < COUNTER for k, ds in at.items() if k and k[0] == w[0]
		                 and abs(k[1] - w[1]) < 1 and abs(k[2] - w[2]) < 1 for d in ds)
	out = []
	for q in quests.values():
		for n, o in enumerate([] if q['id'] in AT_COUNTER else q.get('objectives') or []):
			kind, _, i = str(o['target']).partition(':')
			if kind != 'item' or not o.get('seen') or not i.isdigit():
				continue
			src = []
			for t in list(o.get('from') or []) + list((items.get(int(i)) or {}).get('sources') or {}):
				k, _, j = t.partition(':')
				rec = {'npc': npcs, 'vendor': npcs, 'object': objects}.get(k, {}).get(int(j) if j.isdigit() else 0) or {}
				if rec.get('pos_source') != 'foreverdb-door':
					src += rec.get('pos') or []
			src += o.get('area') or []
			gone = [p for p in o['seen'] if desk(p) and not any(near(p, [s], 8) and (yards(p, s) or 0) < BESIDE for s in src)]
			if not gone:
				continue
			o['seen'] = [p for p in o['seen'] if p not in gone]
			st['spots at a mailbox, a bank or an auction house, taken off a quest item'] += len(gone)
			out.append((q['id'], n + 1, int(i), gone, bool(o['seen'] or src)))
			if not o['seen']:
				del o['seen']
		# the quest's own list of spots is made of the same sightings
		mine = [p for d in out if d[0] == q['id'] for p in d[3]]
		if mine and (q.get('sources') or {}).get('progress_pos') == 'seen':
			good = [p for o in q['objectives'] for p in o.get('seen') or []]
			q['progress_pos'] = [p for p in q['progress_pos'] if any(near(p, [g], 1) for g in good) or not any(near(p, [d], 1) for d in mine)]
			if not q['progress_pos']:
				del q['progress_pos'], q['sources']['progress_pos']
	return out


def settle_areas(quests, npcs, objects, items, st):
	"""A quest's own hand-placed objective spots (AllTheThings) that sit far from everything the
	objective is about. Each is settled on evidence, and marked so the audit can say how:

	  seen        players' counts went up for this objective somewhere: that leads, the spot is moot
	  shared      the spot is about another objective of the same quest (AllTheThings gives one
	              list to all of them): dropped from this one
	  confirmed   players made progress on the quest right at the spot (something an event spawns)
	  stale       players made progress where the spawns are and not at the spot: dropped
	Anything else stays as it is, unsettled, for someone to walk."""
	def where(tag):
		k, _, i = str(tag).partition(':')
		if not i.isdigit():
			return []
		if k == 'item':
			out = []
			for src in ((items.get(int(i)) or {}).get('sources') or {}):
				out += where(src.replace('vendor:', 'npc:'))
			return out
		rec = {'npc': npcs, 'object': objects}.get(k, {}).get(int(i)) or {}
		return [] if rec.get('pos_source') == 'foreverdb-door' else (rec.get('pos') or [])

	for q in quests.values():
		if q.get('set_aside'):
			continue
		obs = [o for o in q.get('objectives') or [] if not str(o['target']).startswith('area:')]
		spawns = {}
		for n, o in enumerate(obs):
			pts = list(where(o['target']))
			for f in o.get('from') or []:
				pts += where(f)
			spawns[n] = pts
		prog = q.get('progress_pos') or []
		for n, o in enumerate(obs):
			if not o.get('area') or not spawns[n]:
				continue
			keep, how = [], {}
			for a in o['area']:
				if near(a, spawns[n], SNAP) or not any(p[0] == a[0] for p in spawns[n]):
					keep.append(a)
				elif o.get('seen'):
					keep.append(a)
					how['seen'] = True
				elif any(near(a, spawns[m], SNAP) for m in spawns if m != n):
					how['shared'] = True
				elif near(a, prog, SNAP):
					keep.append(a)
					how['confirmed'] = True
				elif prog and any(near(p, spawns[n], SNAP) for p in prog):
					how['stale'] = True
				else:
					keep.append(a)
					how['unsettled'] = True
			for h in how:
				st[f'far objective spot: {h}'] += 1
			if how:
				o['area_check'] = sorted(how)
			if keep != o['area']:
				if keep:
					o['area'] = keep
				else:
					del o['area']


def loot_starts(quests, items, item, touch, eg, st):
	"""A quest nobody gives that starts from loot, like The Unsent Letter. The server names the
	item a quest starts with (start_item: the thing it hands you, or the thing that begins it).
	Where no source at all has a giver for the quest and players saw that very item in a loot
	window, the item is what starts the quest: a thing an NPC hands you is in no loot window.
	Two weaker cases are marked start_guess, and the addon says "most likely": the item is only
	in the old drop tables (nobody saw it drop on Forever), or it is the twin for the other side
	(the same quest name, an item of the same name that nobody has seen drop yet)."""
	sure = {}
	for qid, s in sorted(eg['quests'].items()):
		q, si = quests.get(qid), s.get('start_item')
		if not q or not si or q.get('start'):
			continue
		src = dict(eg['drops'].get(si) or {})
		table = (items.get(si) or {}).get('sources') or {}
		if not src and not table:
			continue
		rec = item(si)
		for tag, chance in src.items():
			if rec['sources'].get(tag) is None:
				rec['sources'][tag] = round(chance * 100, 1) if chance else None
			touch(tag)
		q['start'], q['sources']['start'] = [f'item:{si}'], 'server-loot' if src else 'server-table'
		q.pop('start_item', None)
		if src:
			sure.setdefault(q.get('name'), []).append(rec)
			st['giver: none on record, the quest starts from loot'] += 1
		else:
			q['start_guess'] = True
			st['giver: none on record, the quest may start from an item in the drop tables'] += 1
	for qid, s in sorted(eg['quests'].items()):
		q, si = quests.get(qid), s.get('start_item')
		if not q or not si or q.get('start') or q.get('name') not in sure:
			continue
		new = si not in items
		rec = item(si)
		twin = next((t for t in sure[q['name']] if t.get('name') and t.get('name') == rec.get('name')), None)
		if not twin:
			if new:
				items.pop(si, None)
			continue
		for tag in twin['sources']:
			rec['sources'].setdefault(tag, None)
		q['start'], q['sources']['start'], q['start_guess'] = [f'item:{si}'], 'server-loot-twin', True
		q.pop('start_item', None)
		st['giver: none on record, its twin for the other side starts from loot'] += 1


ALL_ALLIANCE, ALL_HORDE = 0x55155555b1354c4d, 0xaa2aaaaa4e0ab3b2   # the game's own "every race of this side" masks


def server_sides(quests, eg, st):
	"""The live server's race mask says who may take a quest. Where every race it names is on one
	side and our sources said both sides or nothing, the quest is that side's."""
	for qid, s in sorted(eg['quests'].items()):
		q, m = quests.get(qid), s.get('races')
		if not q or not m:
			continue
		m = int(m, 16)
		side = 'A' if (m & ALL_ALLIANCE and not m & ALL_HORDE) else 'H' if (m & ALL_HORDE and not m & ALL_ALLIANCE) else None
		if side and q.get('faction') in (None, 'B'):
			q['faction'] = side
			q['sources']['faction'] = 'server'
			st['side: both or none on record, the server\'s race mask names one'] += 1


def copies(quests, st):
	"""The server keeps some class quests twice: the old one, and a later copy under a new id with
	no class on record (the level 58 dungeon set chain, the paladin's horse feed). A copy asks for
	the very items one class's version asks for, and only that class's, so that is its class.
	(A quest of that name with no such item is marked class_unknown and stays off the pages.)
	Where the old one for the same side is there too, the copy is marked copy_of it and the two
	count as one quest; a copy for a side the old game never gave that class (Alliance shamans,
	Horde paladins) stands by itself and takes the chain of its class's quest on the other side.
	Where a source does name the copy's class (AllTheThings does now), the pair is told by
	name, side, class and items, and the one Forever gives out is the one that counts: the old one,
	set aside, is then the copy."""
	def things(q):
		"""The items a quest asks for: the server's list, else what our sources say it takes."""
		got = {o['tag'] for o in q.get('game_objectives') or [] if str(o.get('tag') or '').startswith('item:')}
		if not got:
			got = {f'item:{x[1]}' for x in q.get('turn_in_items') or [] if x and x[0] == 'i'}
			got |= {o['target'] for o in q.get('objectives') or [] if str(o.get('target') or '').startswith('item:')}
		return frozenset(got)
	by_name = collections.defaultdict(list)
	for q in quests.values():
		by_name[q.get('name')].append(q)
	found = []
	for name, group in sorted(by_name.items(), key=lambda kv: str(kv[0])):
		limited = [q for q in group if q.get('classes')]
		loose = [q for q in group if not q.get('classes') and things(q)]
		if not name or not limited or not loose:
			continue
		owners = collections.defaultdict(set)
		for q in limited:
			for t in things(q):
				owners[t].add(tuple(sorted(q['classes'])))
		for q in loose:
			mine = [owners[t] for t in things(q) if t in owners]
			cls = {next(iter(o)) for o in mine if len(o) == 1}
			if len(cls) != 1:
				continue
			found.append((q, list(cls.pop()), limited, group))
	for q, cls, limited, group in found:
		q['classes'] = cls
		q['sources']['classes'] = 'copy'
		st['class: a copy of a class quest, told by the items it asks for'] += 1
	# a quest named like three or more classes' own quests, with nothing to tell whose it is:
	# some class's, we can't say which, so no page shows it to everybody
	for name, group in by_name.items():
		kinds = {tuple(sorted(q['classes'])) for q in group if q.get('classes')}
		if name and len(kinds) >= 3:
			for q in group:
				if not q.get('classes'):
					q['class_unknown'] = True
					st['class: named like a class quest, class not known'] += 1
	for q, cls, limited, group in found:
		same = [o for o in limited if sorted(o['classes']) == cls and o['sources'].get('classes') != 'copy']
		here = [o for o in same if o.get('faction') == q.get('faction')]
		if len(here) == 1:
			q['copy_of'] = here[0]['id']
			here[0]['copies'] = sorted(set(here[0].get('copies') or []) | {q['id']})
			st['class: a copy of a class quest, the old one is there too'] += 1
			for k in ('start', 'start_pos', 'end', 'end_pos'):      # who gives and takes it, where the copy has nobody
				if not q.get(k) and here[0].get(k):
					q[k] = list(here[0][k])
					q['sources'][k] = 'copy'
		# the chain is a side's: another class's quest of this side shows its shape, its class's
		# own steps swapped in by name
		side = [o for o in limited if o.get('faction') == q.get('faction') and o['sources'].get('classes') != 'copy']
		model = (here or side or [None])[0]
		if not model or q.get('pre'):
			continue

		def rel(p):
			"""That earlier quest, as this copy's class and side know it."""
			r = quests.get(p)
			if not r:
				return None
			if not r.get('classes') and r.get('faction') in (None, 'B', q.get('faction')):
				return p
			cands = [x for x in by_name.get(r.get('name')) or []
			         if x.get('faction') in (None, 'B', q.get('faction')) and (not x.get('classes') or sorted(x['classes']) == cls)]
			cands.sort(key=lambda x: (x['sources'].get('classes') == 'copy', not x.get('classes'), x['id']))
			return cands[0]['id'] if cands else None
		pre = [rel(p) for p in model.get('pre') or []]
		if pre and None not in pre:      # a step nobody knows for this side: say nothing rather than guess
			pre = list(dict.fromkeys(pre))
			q['pre'], q['sources']['pre'] = pre, 'copy'
			if model.get('pre_required'):
				q['pre_required'] = model['pre_required']
	pairs = collections.defaultdict(list)
	for q in quests.values():
		if q.get('name') and q.get('classes') and q['sources'].get('classes') != 'copy' and things(q):
			pairs[q['name'], q.get('faction'), tuple(sorted(q['classes'])), things(q)].append(q)
	for group in pairs.values():
		if len(group) != 2 or bool(group[0].get('set_aside')) == bool(group[1].get('set_aside')):
			continue
		live, old = sorted(group, key=lambda q: bool(q.get('set_aside')))
		if live.get('copy_of') or live.get('copies') or old.get('copy_of') or old.get('copies'):
			continue
		old['copy_of'], live['copies'] = live['id'], [old['id']]
		if old.get('xp') and not live.get('xp'):
			live['xp'], live['sources']['xp'] = old['xp'], 'copy'
		st['class: an old class quest whose later copy is the one Forever gives'] += 1


def apply(quests, npcs, objects, items, npc, obj, item, eg, qdb, fdb_spots, thin, pf_spots=None, fits=None):
	"""See the module note. `npc`, `obj`, `item` are build.py's record makers; `fdb_spots(kind,
	id)` gives forever-db's Forever map spots for an NPC or object ([] when it has none)."""
	st = collections.Counter()
	moved_ids = {'npcs': [], 'objects': []}
	if pf_spots and fits:
		old_frame(quests, npcs, objects, pf_spots, fits, st)

	# ---- 0. what a hand-in pays, as players' games paid it ----------------------
	for qid, xp in qdb.get('xp', {}).items():
		q = quests.get(qid)
		if q:
			if q.get('xp') != xp:
				st['quest XP put right' if q.get('xp') else 'quest XP added'] += 1
			q['xp'], q['sources']['xp'] = xp, 'seen'

	# ---- 1. where NPCs and objects stand ---------------------------------------
	people = set()   # who gives or takes a quest: they stand somewhere, they are not a mob cloud
	for q in quests.values():
		people.update(q.get('start') or [])
		people.update(q.get('end') or [])
	for coll, make, table, k in (('npcs', npc, npcs, 'npc'), ('objects', obj, objects, 'object')):
		ids = set(table) | set(eg[coll]) | set(qdb[coll]) | set(qdb['fixes'][coll])
		for i in sorted(ids):
			seen, how = seen_spots(coll, i, eg, qdb)
			known = i in table
			if not known and not seen:
				continue
			rec = make(i)
			if not known:
				st[f'{k}: added (seen in game, not in the database)'] += 1
			e, t = eg[coll].get(i) or {}, qdb[coll].get(i) or {}
			name = (qdb['fixes'][coll].get(i) or {}).get('name') or t.get('name') or e.get('name')
			if name and not rec.get('name'):
				rec['name'] = name
			if k == 'npc':
				if t.get('sub') and not rec.get('title'):
					rec['title'] = t['sub']
				if rec.get('level') is None and t.get('level'):
					rec['level'] = t['level']
				side = t.get('side') or {('Alliance',): 'A', ('Horde',): 'H', ('Alliance', 'Horde'): 'AH'}.get(tuple(e.get('side') or []))
				if side and not rec.get('faction'):
					rec['faction'] = side
				jobs = sorted(set(e.get('kinds') or []) - {'Gossip', 'QuestGiver'})
				if jobs:
					rec['jobs'] = jobs
			if settle_spots(rec, seen, how, fdb_spots(k, i), thin, st, k, f'{k}:{i}' in people, pf_spots(k, i) if pf_spots else ()):
				moved_ids[coll].append(i)

	# ---- 2. who gives and takes each quest ---------------------------------------
	starts, ends = collections.defaultdict(list), collections.defaultdict(list)
	start_set, end_set = {}, {}
	not_start, not_end = collections.defaultdict(set), collections.defaultdict(set)

	def add(d, q, tag):
		if tag not in d[q]:
			d[q].append(tag)

	for coll, k in (('npcs', 'npc'), ('objects', 'object')):
		for i, e in eg[coll].items():
			for q in e['offers']:
				add(starts, q, f'{k}:{i}')
			for q in e['takes']:
				add(ends, q, f'{k}:{i}')
		for i, t in qdb[coll].items():
			for q in t['starts']:
				add(starts, q, f'{k}:{i}')
			for q in t['ends']:
				add(ends, q, f'{k}:{i}')
		for i, f in qdb['fixes'][coll].items():
			for q in f.get('questStarts_add') or []:
				add(starts, q, f'{k}:{i}')
			for q in f.get('questEnds_add') or []:
				add(ends, q, f'{k}:{i}')
			for q in f.get('questStarts') or []:
				add(starts, q, f'{k}:{i}')
			for q in f.get('questEnds') or []:
				add(ends, q, f'{k}:{i}')
			for q in f.get('questStarts_remove') or []:
				not_start[q].add(f'{k}:{i}')
			for q in f.get('questEnds_remove') or []:
				not_end[q].add(f'{k}:{i}')
	for q, t in qdb['quests'].items():
		for tag in t['starts']:
			add(starts, q, tag)
		for tag in t['ends']:
			add(ends, q, tag)
	for q, f in qdb['fixes']['quests'].items():
		for tag in f.get('startedBy_add') or []:
			add(starts, q, tag)
		for tag in f.get('finishedBy_add') or []:
			add(ends, q, tag)
		if f.get('startedBy'):
			start_set[q] = f['startedBy']
		if f.get('finishedBy'):
			end_set[q] = f['finishedBy']

	def touch(tag):
		"""The record for a tag; one made here gets its name and spots like any other."""
		k, _, i = tag.partition(':')
		i = int(i)
		if k == 'item':
			return item(i)
		coll, make, table = ('npcs', npc, npcs) if k == 'npc' else ('objects', obj, objects)
		new = i not in table
		rec = make(i)
		if new:
			e, t = eg[coll].get(i) or {}, qdb[coll].get(i) or {}
			if not rec.get('name'):
				rec['name'] = t.get('name') or e.get('name') or (eg['mobs'].get(i) or {}).get('name') if k == 'npc' else (t.get('name') or e.get('name'))
			seen, how = seen_spots(coll, i, eg, qdb)
			settle_spots(rec, seen, how, fdb_spots(k, i), thin, collections.Counter(), k, True, pf_spots(k, i) if pf_spots else ())
			if k == 'npc' and not rec.get('pos') and (eg['mobs'].get(i) or {}).get('pos'):
				rec['pos'], rec['pos_source'] = thin(eg['mobs'][i]['pos']), 'seen-kills'
		return rec

	def who(q, field, seen, exact, gone):
		old = list(q.get(field) or [])
		if exact:
			new = list(exact)
		else:
			seen = [t for t in seen if t not in gone]
			new = seen + [t for t in old if t not in seen and t not in gone]
		if new and new != old:
			q[field] = new
			q['sources'][field] = 'seen'
			what = 'giver' if field == 'start' else 'turn-in'
			if not old:
				st[f'{what}: had none, now known'] += 1
			elif not set(old) & set(new[:len(seen) or len(new)]):
				st[f'{what}: a different one than the tables said'] += 1
			else:
				st[f'{what}: confirmed or reordered'] += 1
			for t in new:
				touch(t)
		return bool(seen or exact)

	def spots_of(tags):
		"""The first giver (or taker) we can place: (its spots, whether the game showed them)."""
		for t in tags:
			k, _, i = t.partition(':')
			rec = {'npc': npcs, 'object': objects}.get(k, {}).get(int(i))
			if rec and rec.get('pos') and rec.get('pos_source') != 'foreverdb-door':
				return rec['pos'][:3], rec.get('pos_source')
		return None, None

	for qid, q in quests.items():
		q.setdefault('sources', {})
		who(q, 'start', starts.get(qid) or [], start_set.get(qid), not_start.get(qid) or ())
		if who(q, 'end', ends.get(qid) or [], end_set.get(qid), not_end.get(qid) or ()):
			if q.pop('end_guess', None):
				q['sources'].pop('end_guess', None)
				st['turn-in: a guess replaced by what the game showed'] += 1
		# where the giver stands: the game's word, then forever-db's, over the tables' own spot
		pos, how = spots_of(q.get('start') or [])
		old = q.get('start_pos') or []
		if pos and how in ('seen', 'questie-fix', 'foreverdb'):
			# seen in the game: the tables' own spot has to be right there, not only in the neighbourhood
			far = [p for p in old if not near(p, pos, 4.0 if how == 'foreverdb' else ON_IT)]
			if not old:
				q['start_pos'] = pos
				q['sources']['start_pos'] = how
				st['giver spot: had none, now known'] += 1
			elif far and how != 'foreverdb':
				q['start_pos'] = pos
				q['sources']['start_pos'] = how
				st['giver spot: moved to where the game showed the giver'] += 1
			elif far:
				# forever-db against AllTheThings' own giver spot, nobody has stood there yet.
				# A giver who walks a long road has many spots in both: leave those alone.
				if len(old) <= 2 and len(pos) <= 2:
					q['start_pos'] = pos
					q['sources']['start_pos'] = how
					st['giver spot: moved to forever-db\'s Forever-frame spot'] += 1
			elif how != 'foreverdb' and q['sources'].get('start_pos') not in ('recorded',):
				q['sources']['start_pos_seen'] = True
		elif pos and old and q['sources'].get('start_pos') == 'att' and len(pos) <= 2 and len(old) <= 2 \
				and any(p[0] == o[0] for p in pos for o in old) and not any(near(p, pos, 4.0) for p in old):
			# Nobody has stood there yet, and the two tables disagree about someone who stands
			# still. Where the game has settled such a disagreement, the giver's own spawn was
			# right about two times in three (and every time on a redrawn map), so it leads.
			# It stays marked unsure until someone walks it.
			q['start_pos'] = pos
			q['sources']['start_pos'] = 'spawn'
			q['start_pos_unsure'] = True
			st['giver spot: tables disagree, the giver\'s own spawn leads (unsure)'] += 1
		# the turn-in's spot is the taker's own spot, unless our recorder stood there
		pos, how = spots_of(q.get('end') or [])
		if pos and q.get('end_pos') and q['sources'].get('end_pos') != 'recorded':
			if any(not near(p, pos, 4.0) for p in q['end_pos']):
				st['turn-in spot: moved to where the taker stands'] += 1
			q['end_pos'] = pos
			q['sources']['end_pos'] = how

	# ---- 3 and 4. the server's description, and where progress happened -----------
	for qid, s in eg['quests'].items():
		q = quests.get(qid)
		if not q:
			continue
		for field, val in (('name', s.get('name')), ('level', s.get('level')), ('min_level', s.get('min_level'))):
			if val and (not isinstance(val, int) or val > 0) and q.get(field) != val:
				st[f'{field}: corrected to the server\'s' if q.get(field) else f'{field}: filled from the server'] += 1
				q[field] = val
				q['sources'][field] = 'server'
		if s.get('info'):
			q['info'] = s['info']   # the game's own quest type: 81 dungeon, 62 raid, 1 group, 41 PvP
		if s.get('zone_area'):
			q['zone_area'] = s['zone_area']
		game = []
		for n, o in enumerate(s.get('objectives') or [], 1):
			if o.get('type') == 'item' and o.get('id') and o['id'] == s.get('start_item'):
				continue   # the thing the quest hands you: the log does not count it
			if o.get('type') is None:
				continue   # money the hand-in takes, and kinds EG Link cannot name yet: not a log line
			k = GAME_TYPE.get(o.get('type'))
			g = {'tag': f"{k}:{o['id']}" if k and o.get('id') else None, 'type': LOG_TYPE.get(o.get('type')),
			     'need': o.get('need'), 'text': o.get('text')}
			if o.get('type') == 'talkTo':
				g['talk'] = True
			game.append(g)
			if g['tag']:
				touch(g['tag'])
		if s.get('objectives') is not None and (game or not q.get('objectives')):
			q['game_objectives'] = game
			q['sources']['game_objectives'] = 'server'
			st['quests with the game\'s own objective list'] += 1
		if s.get('start_item') and f"item:{s['start_item']}" not in (q.get('start') or []):
			q['start_item'] = s['start_item']
	for qid, prog in eg['progress'].items():
		q = quests.get(qid)
		if not q:
			continue
		game = q.get('game_objectives')
		for idx, p in sorted(prog.items()):
			if not p.get('pos'):
				continue
			if game and 1 <= idx <= len(game):
				game[idx - 1]['seen'] = p['pos'][:20]
				st['objectives with spots where players made progress'] += 1
		pts = merge_spots(*[p.get('pos') for _, p in sorted(prog.items())], within=1.0)
		if pts and not q.get('progress_pos'):
			q['progress_pos'] = pts[:12]
			q['sources']['progress_pos'] = 'seen'
	for qid, pts in eg['completed'].items():
		q = quests.get(qid)
		if q and pts:
			q['completed_pos'] = pts[:6]   # where a count-less quest (an escort, an event) became complete
			st['quests with the spot where they became complete'] += 1
	for qid, t in qdb['quests'].items():
		q = quests.get(qid)
		te = t.get('trigger_end') or (qdb['fixes']['quests'].get(qid) or {}).get('triggerEnd')
		if q and te and te.get('pos') and not q.get('completed_pos'):
			q['completed_pos'] = merge_spots(te['pos'])[:6]
			q['completed_text'] = te.get('text')
			st['quests with the spot where they became complete'] += 1
	for qid, f in qdb['fixes']['quests'].items():
		q = quests.get(qid)
		te = f.get('triggerEnd')
		if q and te and te.get('pos') and not q.get('completed_pos'):
			q['completed_pos'] = merge_spots(te['pos'])[:6]
			q['completed_text'] = te.get('text')
			st['quests with the spot where they became complete'] += 1

	# ---- 5. what drops a quest item ----------------------------------------------
	# (before the objectives are put in the game's order: that needs to know what drops what)
	for iid, t in qdb['items'].items():
		tags = [f'npc:{n}' for n in t['npcs']] + [f'object:{o}' for o in t['objects']]
		if not tags or iid not in items:
			continue
		rec = item(iid)
		if t.get('name') and not rec.get('name'):
			rec['name'] = t['name']
		for tag in tags:
			if tag not in rec['sources']:
				rec['sources'][tag] = None
				touch(tag)
				st['item sources added (seen dropping it)'] += 1
	for iid, src in eg['drops'].items():
		if iid not in items:
			continue
		rec = item(iid)
		for tag, chance in src.items():
			pct = round(chance * 100, 1) if chance else None
			if tag not in rec['sources']:
				touch(tag)
				st['item sources added (seen dropping it)'] += 1
				rec['sources'][tag] = pct
			elif rec['sources'][tag] is None and pct:
				rec['sources'][tag] = pct
			# players saw it drop from this one on Forever: the route sends you here first
			#
			seen = rec.setdefault('seen_drop', [])
			if tag not in seen:
				seen.append(tag)

	loot_starts(quests, items, item, touch, eg, st)

	for qid, q in quests.items():
		if q.get('recorded_objectives') is not None and q['sources'].get('recorded_objectives') == 'recorded':
			pass   # our recorder's list stays beside it; both are in the game's order
		how = align_objectives(q, npcs, objects, items)
		if how:
			st[f'objectives put in the game\'s order: {how}'] += 1
			for ob in q['objectives']:
				if not ob['target'].startswith('area:'):
					touch(ob['target'])

	desks = counters(quests, npcs, objects, items, st)
	settle_areas(quests, npcs, objects, items, st)

	# ---- 6. prerequisites ---------------------------------------------------------
	disproved = []
	for qid, r in qdb['relations'].items():
		q = quests.get(qid)
		if not q:
			continue
		sure = [(v, s) for v, s in r.get('pre') or [] if s in ('very high', 'high')]
		group = [(v, s) for v, s in r.get('pre_group') or [] if s in ('very high', 'high')]
		if not q.get('pre') and (sure or group):
			pre = [p for v, _ in (group or sure) for p in (v if isinstance(v, list) else [v])
			       if isinstance(p, int) and p in quests and p != qid]
			pre = list(dict.fromkeys(pre))
			if pre:
				q['pre'] = pre
				q['pre_required'] = None if group or len(pre) < 2 else 1
				q['sources']['pre'] = 'seen'
				st['prerequisites: had none, the traces saw one'] += 1
		if not q.get('next'):
			nx = [v for v, s in r.get('next') or [] if s in ('very high', 'high') and isinstance(v, int) and v in quests]
			if nx:
				q['next'] = nx[:1]
				q['sources']['next'] = 'seen'
	for qid, before in eg['before'].items():
		q = quests.get(qid)
		if not q or not q.get('pre'):
			continue
		done = set(before)
		miss = [p for p in q['pre'] if p not in done]
		if not miss:
			q['sources']['pre_seen'] = True
			continue
		if q.get('pre_required') or q['sources'].get('pre') in ('recorded', 'corrections'):
			continue   # "any of these" lists and our own word are left alone
		if (eg.get('before_n') or {}).get(qid, 0) < 3:
			continue   # too few characters to call it
		# Characters took this quest without that one done, so it is not required. Only said of
		# a prerequisite everyone who can take this quest could have done: a faction's or a
		# class's own lead-in is missing from the other side's log for a different reason.
		def open_to_all(p):
			r = quests.get(p) or {}
			return (r.get('faction') in ('B', q.get('faction')) and not r.get('classes') and not r.get('races')
			        and not r.get('exclusive'))
		gone = [p for p in miss if open_to_all(p)]
		if not gone:
			continue
		disproved.append([qid, gone])
		q['pre'] = [p for p in q['pre'] if p not in gone]
		# still worth doing first when you have it (a lead-in sends you to this quest's giver):
		# the route keeps the order, the game does not demand it
		q['lead_in'] = sorted(set(q.get('lead_in') or []) | set(gone))
		st['prerequisites: one the game disproved, removed'] += 1

	# a quest only forever-db knew was sided by its givers' factions before anyone had been seen; the
	# NPCs' sides now include what players' games showed (forever-db's own are gone with the Wowhead
	# cut), so sort them out again. This also keeps the copies of class quests findable.
	for q in quests.values():
		if 'foreverdb_only' in (q.get('flags') or []) and q.get('faction') is None:
			sides = set()
			for t in (q.get('start') or []) + (q.get('end') or []):
				if t.startswith('npc:') and int(t.split(':')[1]) in npcs:
					sides.add({'A': 'A', 'H': 'H', 'AH': 'B'}.get(npcs[int(t.split(':')[1])].get('faction')))
			sides.discard(None)
			if sides:
				q['faction'] = next(iter(sides)) if len(sides) == 1 else 'B'

	server_sides(quests, eg, st)
	copies(quests, st)

	return {'counts': dict(sorted(st.items())),
	        'moved': {k: v[:400] for k, v in moved_ids.items()},
	        'only_seen_at_a_counter': [[q, n, i, gone] for q, n, i, gone, left in desks if not left],
	        'disproved_prerequisites': disproved[:200],
	        'eglink_builds': eg.get('builds'),
	        'questiedb_zones_without_a_map': qdb.get('unmapped_zones')}
