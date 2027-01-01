"""pace.py: which quests of a route are worth their time, for the three paces the addon offers.

  Speed          only quests that pay well for the time they take; no elites, no rep grinds
  Balanced       (default) drops the poor ones and the rep grinds; elites stay as optional
                 side steps when they pay or open a chain
  Completionist  every quest the route has

Speed and Balanced each get a road of their own (build_route.pace_roads): the route is
ordered again with only the quests that pace wants, so it walks a different line, levels at
its own speed and reaches the next zone sooner. Every quest stays in the route file. Each pickup carries `pace` (the slowest pace that still
wants it: 1 Speed, 2 Balanced, 3 Completionist only) and, when some pace leaves it out, `cut`
(why, for the card) and `cutby` (the quest it follows, when it is only out because that one is).
The addon holds back what the chosen pace leaves out; a quest already in your log stays.

How a quest is valued: experience per minute. Experience is the quest's reward plus the kills
it asks for, cut for quests grey to you by then; minutes are the extra walking the route does
for it (measured on the route's own order: how much shorter the route would be without its
steps) plus the time its objectives take. A quest that opens a chain is valued with the chain.
The numbers are estimates from data alone, made to rank quests within a zone, not to promise
a time. Nothing here comes from another guide.
"""
import math
import re

# Factions a character is born liked by: a rep need with one of them is never a grind.
HOME = {'H': {76, 68, 81, 530, 911}, 'A': {72, 47, 54, 69, 930}}
STANDING_NAME = {3000: 'Friendly', 9000: 'Honored', 21000: 'Revered', 42000: 'Exalted'}

ESCORT = re.compile(r'\b(escort|protect|accompany|safely|guide \w+ (back|to|out))\b', re.I)

KILL_S = 30        # one kill, with the walk to the next mob and a little rest
CLICK_S = 15       # one object or item to pick up
EVENT_S = 120      # "use the thing here", "listen to the story", an event to trigger
ESCORT_S = 300     # walking someone home, and a share of the times it fails
ESCORT_PACE = 2.5  # yards a second: the one you escort walks
RUN_PACE = 7.0     # ... and you run
ESCORT_WAIT_S = 60 # the talk before it starts, an ambush on the way, a share of the times it fails
# An escort is judged like any quest, by what it pays for its time, with its real length in that
# time.
# One the data can't measure
# counts ESCORT_S.
ELITE_S = 240      # an elite: the fight, the drink after it, the wait for help
STOP_S = 15        # talking to someone: pickup, hand-in
UNKNOWN_S = 60     # an objective the data could not describe
OTHER_MAP_S = 240  # a step on another map: a flight or a hearth there and back
UNPLACED_S = 30
# A quest that costs about two minutes all told (a word with someone on the way, a hand-in in a
# town the road stops in anyway) is never cut for its rate: dropping it saves almost nothing,
# and a player standing next to the giver rightly asks why it is missing.
# Elites, escorts and rep grinds are still judged as before.
ON_THE_WAY_S = 120

# Speed keeps quests paying at least this share of the zone's usual rate. Tuned so the
# paces really differ: over the 31 Horde routes Speed keeps about 64% of the quests and
# Balanced about 87% (was 82% and 93%, which felt the same in game).
SPEED_KEEP = 0.85
BALANCED_KEEP = 0.6
# A starting zone has nothing else to level on at that level, so it keeps more
START_SPEED_KEEP, START_BALANCED_KEEP = 0.7, 0.45

# Factions the quest data names by id only
FACTION = {609: 'Cenarion Circle', 529: 'Argent Dawn', 93: 'Magram Clan Centaur', 92: 'Gelkis Clan Centaur',
           21: 'Booty Bay', 369: 'Gadgetzan', 470: 'Ratchet', 577: 'Everlook', 576: 'Timbermaw Hold',
           87: 'Bloodsail Buccaneers', 270: 'Zandalar Tribe', 749: 'Hydraxian Waterlords',
           59: 'Thorium Brotherhood', 910: 'Brood of Nozdormu', 471: 'Wildhammer Clan', 169: 'Steamwheedle Cartel'}


def seconds_per_unit(level):
	"""Running one map unit (a hundredth of the zone map) takes ~4 s; faster on a mount."""
	return 2.7 if level >= 40 else 4.3


def reward(level):
	"""A quest's experience reward at its level, roughly, for quests forever-db has no reward for."""
	return round(level * (level + 60))


def level_xp(level):
	"""Experience from this level to the next (the same table build_route.py uses)."""
	level = max(1, min(59, level))
	hump = 0 if level <= 28 else {29: 1, 30: 3, 31: 6}.get(level, 5 * (level - 30))
	return int(round((8 * level + hump) * (45 + 5 * level), -2))


def kill_xp(level):
	return 45 + 5 * level


def grey_cut(qlevel, plevel):
	"""Share of a quest's reward you get when you are above it (the game's own steps)."""
	d = plevel - qlevel
	return 1.0 if d <= 5 else {6: 0.8, 7: 0.6, 8: 0.4, 9: 0.2}.get(d, 0.1)


def best_rate(db, item):
	"""Best drop chance (0-1) of an item from what drops it, None when unknown."""
	rates = [r for r in ((db.items.get(item) or {}).get('sources') or {}).values() if r]
	return min(1.0, max(rates) / 100) if rates else None


def objective_cost(db, q):
	"""-> (seconds, kills, elite name or None, escort?) for what the quest asks you to do."""
	secs, kills = 0.0, 0.0
	rec = [r for r in q.get('recorded_objectives') or [] if r.get('type') not in ('reputation', 'log')]
	obs = q.get('objectives') or []
	for n, ob in enumerate(obs):
		need = (rec[n].get('need') if n < len(rec) else None) or 1
		kind, i = ob['target'].split(':')
		if kind == 'npc' and (ob.get('kind') == 'talk' or ob['target'] in (q.get('start') or [])):
			secs += UNKNOWN_S            # the one you walk with or listen to is no kill
		elif kind == 'npc':
			secs += need * KILL_S
			kills += need
		elif kind == 'item':
			rate = best_rate(db, int(i))
			from_npc = any(t.startswith(('npc:', 'vendor:')) for t in (db.items.get(int(i)) or {}).get('sources') or {})
			from_obj = any(t.startswith('object:') for t in (db.items.get(int(i)) or {}).get('sources') or {})
			if from_obj and not from_npc:
				secs += need * CLICK_S
			else:
				k = need / max(0.05, rate or 0.5)
				secs += k * KILL_S
				kills += k
		elif kind == 'object':
			secs += need * CLICK_S
		else:
			secs += UNKNOWN_S
	if not obs:
		for r in rec:
			secs += {'monster': KILL_S * (r.get('need') or 1), 'item': CLICK_S * 2 * (r.get('need') or 1),
			         'object': CLICK_S * (r.get('need') or 1)}.get(r.get('type'), EVENT_S)
		if not rec and not q.get('turn_in_items'):
			secs += 0   # a letter to carry: talking only
	for t in q.get('turn_in_items') or []:
		if t and t[0] == 'i' and not any(ob['target'] == f'item:{t[1]}' for ob in obs):
			rate = best_rate(db, t[1])
			k = (t[2] if len(t) > 2 else 1) / max(0.05, rate or 0.5)
			secs += k * KILL_S
			kills += k
	elite = None
	for ob in obs:
		elite = elite or db.elite(ob, q.get('faction'))
	if elite:
		secs += ELITE_S
	escort = bool(ESCORT.search(q.get('objective_text') or '')) or any(r.get('type') == 'event' and ESCORT.search(r.get('text') or '') for r in rec)
	if escort:
		secs += ESCORT_S
	return secs, kills, elite, escort


def grind(db, q, side):
	"""A reputation the quest needs (or asks you to reach) that the character doesn't start with."""
	home = HOME.get(side, set())
	if q.get('min_rep') and q['min_rep'][1] > 0 and q['min_rep'][0] not in home:
		name = next((g['name'] for g in db.rep_goals(q) if g['faction'] == q['min_rep'][0]), None) or FACTION.get(q['min_rep'][0])
		return f"needs {STANDING_NAME.get(q['min_rep'][1], 'more')} with {name or 'a faction you have to grind'}"
	for g in db.rep_goals(q):
		if g['points'] > 0 and g['faction'] not in home:
			return f"asks you to grind to {g['standing']} with {g['name']}"
	return None


def place(pos, zone):
	"""A spot in one of the zone's hubs (a capital, the Bulwark) as the spot on the zone's map it
	stands for; any other spot as it is."""
	for h in zone.get('hubs') or []:
		if pos and pos[0] == h['map'] and math.dist(pos[1:], h['at']) <= h['radius']:
			return [zone['map']] + list(h['as'])
	return pos


def walk_cost(steps, zone):
	"""{quest: seconds of extra walking}: how much shorter the route is without each of its steps."""
	home = zone['map']
	placed = [(i, place(s['pos'], zone)) for i, s in enumerate(steps) if s.get('pos')]
	out = {}
	for n, (i, pos) in enumerate(placed):
		s = steps[i]
		q = s.get('quest')
		if not q:
			continue
		spu = seconds_per_unit(s.get('level') or 1)
		if pos[0] != home:
			out[q] = out.get(q, 0) + OTHER_MAP_S
			continue
		prev = placed[n - 1][1] if n else None
		nxt = placed[n + 1][1] if n + 1 < len(placed) else None

		def d(a, b):
			if not a or not b:
				return 0.0
			return math.dist(a[1:], b[1:]) if a[0] == b[0] else 0.0
		extra = d(prev, pos) + d(pos, nxt) - (d(prev, nxt) if prev and nxt and prev[0] == nxt[0] else 0.0)
		out[q] = out.get(q, 0) + max(0.0, extra) * spu
	for s in steps:
		if s.get('quest') and not s.get('pos'):
			out[s['quest']] = out.get(s['quest'], 0) + UNPLACED_S
	return out


_SIZES = None


def escort_secs(steps, qid):
	"""Seconds an escort takes: the walk from where you pick it up to where it ends (the step
	for its work), at the pace of the one you escort, plus ESCORT_WAIT_S. None when the data
	does not place both ends, apart, on one map with a size on record."""
	global _SIZES
	if _SIZES is None:
		import json
		import os
		try:
			with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'map_sizes.json'), encoding='utf-8') as fh:
				_SIZES = {int(k): v for k, v in json.load(fh)['maps'].items()}
		except OSError:
			_SIZES = {}
	a = next((s['pos'] for s in steps if s.get('quest') == qid and s['kind'] == 'accept' and s.get('pos')), None)
	b = next((s['pos'] for s in steps if s.get('quest') == qid and s['kind'] == 'do' and s.get('pos')), None)
	if not a or not b or a[0] != b[0] or not _SIZES.get(a[0]):
		return None
	w, h = _SIZES[a[0]][:2]
	yd = math.hypot((a[1] - b[1]) * w / 100, (a[2] - b[2]) * h / 100)
	if yd < 30:
		return None     # the work marked where you pick it up: where it ends is not on record
	                    # (The Sleeper Has Awakened, Kerlonian's long walk, read as one minute)
	# (less what the same yards cost on your own feet: the walk to the step is already counted)
	return yd / ESCORT_PACE - yd / RUN_PACE + ESCORT_WAIT_S


def share(rate, middle):
	"""'a third', 'half', '60%': how a quest's pay compares to the zone's middle one."""
	r = rate / middle if middle else 1
	return 'a quarter' if r < 0.3 else 'a third' if r < 0.4 else 'half' if r < 0.55 else f"{int(round(r * 10)) * 10}%"


def score(db, zone, steps, keep=()):
	"""-> {quest: {'pace', 'cut', 'cutby', 'rate', 'xp', 'secs'}} for every quest in the route.
	keep: quests a hand fix added, kept at every pace."""
	side = zone.get('faction')
	qids = list(dict.fromkeys(s['quest'] for s in steps if s.get('quest')))
	ids = set(qids)
	walk = walk_cost(steps, zone)
	done_at = {s['quest']: s.get('level') or 1 for s in steps if s.get('quest') and s['kind'] == 'turnin'}
	info = {}
	for qid in qids:
		q = db.quests[qid]
		ql = q.get('level') or q.get('min_level') or done_at.get(qid, 1)
		secs, kills, elite, escort = objective_cost(db, q)
		if escort:      # by its real length where the data tells
			run = escort_secs(steps, qid)
			if run is not None:
				secs += run - ESCORT_S
		# a quest of the next zone handed out here (Hints of a New Plague? from Southshore to Arathi)
		# sends you where the road goes on to anyway: its steps there cost no trip (priced as
		# one, the lead-in went to Completionist and took its whole chain in Arathi off Speed)
		# (only the steps walk_cost charged a trip for: one in a hub of this zone, Darnassus for
		# Teldrassil, was charged its walk and no trip, and the waiver wiped that walk out, so Speed
		# went into the capital for quests paying a quarter of the zone's rate)
		ahead = sum(1 for s in steps if s.get('quest') == qid and s.get('pos') and q.get('zone') and q['zone'] != zone.get('map')
		            and s['pos'][0] == q['zone'] and place(s['pos'], zone)[0] != zone.get('map'))
		secs += max(0, walk.get(qid, 0) - ahead * OTHER_MAP_S) + 2 * STOP_S
		# forever-db's real reward where it has one (about 7 in 10 route quests), else the estimate
		xp = (q.get('xp') or reward(ql)) * grey_cut(ql, done_at.get(qid, ql)) + kills * kill_xp(ql)
		# valued as a share of the level you are on, so a level 3 quest and a level 12 one compare
		work = secs - max(0, walk.get(qid, 0) - ahead * OTHER_MAP_S) - 2 * STOP_S   # the quest's own work, no walking
		info[qid] = {'xp': xp, 'value': xp / level_xp(done_at.get(qid, ql)), 'secs': secs, 'elite': elite, 'escort': escort, 'grind': grind(db, q, side),
		             'raw': q.get('xp') or reward(ql), 'kills': kills, 'work': work,
		             'name': q.get('name') or str(qid)}
	# what each quest opens on this route: the quests that need it, and theirs in turn
	kids = {i: [] for i in ids}
	for qid in qids:
		for p in db.quests[qid].get('pre') or []:
			if p in ids and p != qid:
				kids[p].append(qid)

	def chain(qid, seen):
		xp, secs = info[qid]['value'], info[qid]['secs']
		for k in kids[qid]:
			if k not in seen:
				seen.add(k)
				x, s = chain(k, seen)
				xp, secs = xp + x, secs + s
		return xp, secs
	for qid in qids:
		own = info[qid]['value'] / max(1.0, info[qid]['secs']) * 3600
		x, s = chain(qid, {qid})
		info[qid]['rate'] = max(own, x / max(1.0, s) * 3600)   # levels an hour, if every quest were this one
		info[qid]['opens'] = bool(kids[qid])
	# the zone's usual pay: all of its quests together, experience over time (a median would let
	# a crowd of short talk-to-him quests set the bar)
	middle = (sum(v['value'] for v in info.values()) / max(1.0, sum(v['secs'] for v in info.values())) * 3600) if info else 1

	start_zone = zone.get('max_level', 60) <= 14
	speed_keep = START_SPEED_KEEP if start_zone else SPEED_KEEP
	balanced_keep = START_BALANCED_KEEP if start_zone else BALANCED_KEEP
	out = {}
	for qid in qids:
		v = info[qid]
		pace, cut = 1, None
		if v['grind']:
			pace, cut = 3, f"{v['grind']}: a rep grind for one quest"
		elif v['elite']:
			worth = v['rate'] >= middle or v['opens']
			pace = 2 if worth else 3
			cut = f"elite ({v['elite']}), a group fight" if worth else f"elite ({v['elite']}), and little XP for the fight"
		elif v['secs'] <= ON_THE_WAY_S and not v['escort']:
			pass
		elif v['rate'] < balanced_keep * middle:
			pace, cut = 3, ('an escort that ' if v['escort'] else '') + f"pays about {share(v['rate'], middle)} of this zone's usual XP for its time"
		elif v['rate'] < speed_keep * middle:
			pace, cut = 2, (('an escort that ' if v['escort'] else '') + f"pays about {share(v['rate'], middle)} of this zone's usual XP for its time")
		if qid in keep:
			pace, cut = 1, None
		out[qid] = {'pace': pace, 'cut': cut, 'cutby': None, 'rate': round(v['rate'], 2), 'xp': round(v['xp']), 'secs': round(v['secs']),
		            'worth': (round(v['raw']), round(v['kills']), round(max(0, v['work'])))}
	# a quest is out wherever the one it follows is out (of several that each open it, wherever
	# the quickest of them is out: Burning Blade Medallion follows whichever Vile Familiars is yours)
	grew = True
	while grew:
		grew = False
		for qid in qids:
			rec = db.quests[qid]
			pre = [p for p in rec.get('pre') or [] if p in out and p != qid]
			if not pre or qid in keep:
				continue
			if (rec.get('pre_required') or len(rec.get('pre') or [])) < len(rec.get('pre') or []) or (hasattr(db, 'alternatives') and db.alternatives(rec.get('pre'))):
				pre = [min(pre, key=lambda p: (out[p]['pace'], p))]
			for p in pre:
				if out[p]['pace'] > out[qid]['pace']:
					out[qid].update(pace=out[p]['pace'], cut=f"follows {'the part before it' if info[p]['name'] == info[qid]['name'] else info[p]['name']}", cutby=p)
					grew = True
	return out, middle
