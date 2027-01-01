"""flow.py: how each road walks, zone by zone and pace by pace.

  python route/flow.py                          # one row per road and pace, failures marked
  python route/flow.py --key durotar-orc --pace 1 -v   # one road: every hub visit, leg and prompt
  python route/flow.py --report FILE            # Markdown, one row per zone (route-flow-<version>.md)
  python route/flow.py --check                  # exit 1 if any road fails a gate (qa.py runs this)

every zone a very fluid route from beginning to end, "while you're here" never
sending you off somewhere wild, efficient on Speed, Balanced and Completionist alike, Speed the
fastest but still making sense. The gates (Road to 1.0, section 3, "Route-flow gate"):

  detour     the worst "while you're here" prompt (Near.lua) adds at most DETOUR_CAP yards,
             on the zone's own ground, for a quest in your level band
  backtrack  no unplanned return: going back to a hub you already left (AWAY yards or more)
             only to do what you could have done there the first time; and, hubs or no hubs,
             no pickup that costs AWAY yards more than taking it when you stood at its giver
  overhead   the road walks at most OVERHEAD_MAX more than the shortest way through the same
             places between one quest hub and the next
  stranded   no quest the pace shows whose way in no road of the side shows (it would sit shut)
  emptied    Speed never cuts every quest of a hub that Completionist sends you to for four or
             more (the place drops off the road and the zone stops making sense)

A hub is where quests are handed out or in: the givers and takers, linked when HUB yards
apart or less. What the road does between two hubs is an excursion (the kills and finds on the
way). Yards come from route/map_sizes.json (the client's map boxes, route/map_sizes.py): every
spot stands in its continent's world yards, the way Near.lua measures through the game's world
positions, so a capital, a hub over a zone border and the zone itself are one ground (measured
per map, a road that went Darnassus, Ironforge, Darnassus a dozen times, or back
to Thunder Bluff for Magatha's payment, walked "0 yards"). A trip to another continent counts
HOP yards.
"""
import argparse
import json
import math
import os
import re
import sys
from collections import defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ledger as L   # noqa: E402
import chains as C   # noqa: E402
import build_route as B   # noqa: E402

ADDON = os.path.join(os.path.dirname(HERE), 'addon', 'NakisEmber')
HUB = 120            # yards: givers and takers this close are one hub
AWAY = 250           # yards: a return to a hub counts once the road went this far from it
DETOUR_CAP = 150     # yards a "while you're here" prompt may add (there and back)
OVERHEAD_MAX = 0.40  # the walk between hubs over the shortest way through the same places
OVERHEAD_YARDS = 1000  # ... and only when that is a real walk: 61% of a 2 km road is no detour
EMPTIED = 4          # a hub with this many quests at Completionist must keep one on Speed
BAND_LOW = 6         # a quest this many levels below you is not worth a detour (it pays little)
HOP = 1500           # yards a trip to another continent counts for (a boat, a zeppelin, a portal)
PACE_NAME = {1: 'Speed', 2: 'Balanced', 3: 'Completionist'}


def near_rules():
	"""Near.lua's own reaches and look-ahead, read from the file so the check and the addon agree."""
	src = open(os.path.join(ADDON, 'Near.lua'), encoding='utf-8').read()
	m = re.search(r'N\.HANDIN,\s*N\.FIGHT,\s*N\.PICKUP\s*=\s*(\d+),\s*(\d+),\s*(\d+)', src)
	s = re.search(r'N\.SOON\s*=\s*(\d+)', src)
	b = re.search(r'N\.BAND\s*=\s*(\d+)', src)
	a = re.search(r'N\.ABOVE\s*=\s*(\d+)', src)
	return {'handin': int(m.group(1)), 'fight': int(m.group(2)), 'pickup': int(m.group(3)),
	        'soon': int(s.group(1)), 'band': int(b.group(1)) if b else None, 'above': int(a.group(1)) if a else None}


def map_sizes():
	with open(os.path.join(HERE, 'map_sizes.json'), encoding='utf-8') as fh:
		return {int(k): v for k, v in json.load(fh)['maps'].items()}


def nested_maps(home, sizes):
	"""The zone's map and every map whose box lies inside it on the same continent."""
	box = sizes.get(int(home)) if home else None
	if not box or len(box) < 7:
		return set()
	cont, x0, y0, x1, y1 = box[2:7]
	out = {int(home)}
	for m, b in sizes.items():
		if len(b) >= 7 and b[2] == cont and min(x0, x1) <= min(b[3], b[5]) and max(b[3], b[5]) <= max(x0, x1) \
				and min(y0, y1) <= min(b[4], b[6]) and max(b[4], b[6]) <= max(y0, y1):
			out.add(m)
	return out


class Walk:
	"""One road at one pace, as places in yards."""

	def __init__(self, route, pace, sizes):
		self.route, self.pace = route, pace
		self.road = L.Road(route, pace)
		self.steps = route['steps']
		self.sizes = sizes
		self.nested = nested_maps(route.get('zone'), sizes)
		# the work and hand-in of a quest this pace does not pick up are not walked either (the
		# guide passes them over unless the quest is in your log)
		taken = {s['q'] for i, s in enumerate(self.steps) if s['k'] == 'accept' and s.get('q') and i in set(self.road.visible)}
		offered = {s['q'] for s in self.steps if s['k'] == 'accept' and s.get('q')}
		self.seq = [i for i in self.road.visible if self.steps[i].get('pos')
		            and not (self.steps[i].get('q') in offered and self.steps[i]['q'] not in taken)]
		self.lv = self.road.lv

	def xy(self, i):
		"""A step's spot in yards: (place, x, y, map). A map with a box on record stands in its
		continent's world yards (one place per continent, a number no map id takes); a map with
		no box is a place of its own."""
		p = self.steps[i]['pos']
		m = int(p[0])
		row = self.sizes.get(m)
		if row and len(row) >= 7:
			cont, x0, y0, x1, y1 = row[2:7]
			return -1 - cont, x1 - p[2] / 100 * (x1 - x0), y1 - p[1] / 100 * (y1 - y0), m
		w, h = (row or (1000.0, 1000.0))[:2]
		return m, p[1] / 100 * w, p[2] / 100 * h, m

	def dist(self, a, b):
		"""Yards from a to b (step indices or xy spots); None on two continents. On the zone's
		ground (its map and the maps inside its box) the world yards; from one map to another
		off it, the world yards when that is a walk over the border, a trip of HOP yards when
		it is farther (a flight to a capital is no 9 km of walking)."""
		ma, xa, ya, pa = self.xy(a) if isinstance(a, int) else a
		mb, xb, yb, pb = self.xy(b) if isinstance(b, int) else b
		if ma != mb:
			return None
		d = math.hypot(xa - xb, ya - yb)
		if pa != pb and not (pa in self.nested and pb in self.nested):
			d = min(d, HOP)
		return d

	def hop(self, a, b):
		"""dist, with a trip to another continent counted as HOP yards."""
		d = self.dist(a, b)
		return HOP if d is None else d


def hubs_of(w):
	"""Givers and takers on this road, gathered into hubs no wider than HUB yards from their
	centre -> {step index: hub id}, hub centres. (Linking any two within HUB of each other made
	Kharanos and Steelgrill's Depot, 250 yards apart, one hub through the spots between.)"""
	pts = sorted({i for i in w.seq if w.steps[i]['k'] in ('accept', 'turnin')}, key=lambda i: (w.steps[i]['pos'], i))
	hubs = []          # [place, sum x, sum y, n, members]
	hub = {}
	for i in pts:
		m, x, y, _ = w.xy(i)
		best = None
		for k, (hm, sx, sy, n, _) in enumerate(hubs):
			if hm == m:
				d = math.hypot(sx / n - x, sy / n - y)
				if d <= HUB and (best is None or d < best[0]):
					best = (d, k)
		if best is None:
			hubs.append([m, x, y, 1, [i]])
			hub[i] = len(hubs) - 1
		else:
			hb = hubs[best[1]]
			hb[1] += x
			hb[2] += y
			hb[3] += 1
			hb[4].append(i)
			hub[i] = best[1]
	centre = {k: (hm, sx / n, sy / n, w.xy(members[0])[3]) for k, (hm, sx, sy, n, members) in enumerate(hubs)}
	return hub, centre


def visits_of(w, hub):
	"""The road as hub visits: [(hub, [step indices at it], [excursion step indices after it])]."""
	out = []
	for i in w.seq:
		h = hub.get(i)
		if h is not None:
			if out and out[-1][0] == h and not out[-1][2]:
				out[-1][1].append(i)
			else:
				out.append((h, [i], []))
		elif out:
			out[-1][2].append(i)
	return out


def excursions(w, visits, centre):
	"""Walked and shortest yards between one hub and the next, over every excursion of the road.
	The shortest way from hub A to hub B that reaches every place the road does on the way is at
	least A -> the farthest of them -> B; walking more than that is zigzag."""
	walked = short = 0.0
	worst = []
	for k in range(len(visits) - 1):
		h, here, ex = visits[k]
		nh, nxt, _ = visits[k + 1]
		path = [here[-1]] + ex + [nxt[0]]
		wk = sum(w.hop(a, b) for a, b in zip(path, path[1:]))
		a, b = w.xy(here[-1]), w.xy(nxt[0])
		lb = max([w.hop(a, b)] + [w.hop(a, p) + w.hop(p, b) for p in ex])
		walked += wk
		short += lb
		if wk - lb > 150:
			worst.append((wk - lb, k, h, nh))
	worst.sort(reverse=True)
	return walked, short, worst


def handed_before(w, upto):
	"""Quests handed in on this road before step position `upto` in w.seq."""
	return {w.steps[i]['q'] for i in w.seq[:upto] if w.steps[i]['k'] == 'turnin' and w.steps[i].get('q')}


def backtracks(w, visits, centre, quests):
	"""Returns to a hub that do nothing the first visit could not have done.
	-> [(yards away, visit index, hub, [step texts])]"""
	pos_in_seq = {i: n for n, i in enumerate(w.seq)}
	last = {}
	sizes = log_sizes(w)
	out = []
	for k, (h, here, ex) in enumerate(visits):
		if h in last:
			j = last[h]
			# how far the road went from this hub in between
			away = 0.0       # (another continent: as far as it gets)
			for kk in range(j + 1, k):
				for i in visits[kk][1] + visits[kk][2]:
					d = w.dist(i, centre[h])
					away = max(away, math.inf if d is None else d)
			for i in visits[j][2]:
				d = w.dist(i, centre[h])
				away = max(away, math.inf if d is None else d)
			# what going there costs: from the step before this visit to the step after it, against
			# walking straight on (a hub the road passes through anyway is no backtrack)
			n0, n1 = pos_in_seq[here[0]], pos_in_seq[here[-1]]
			before = w.seq[n0 - 1] if n0 > 0 else None
			after = w.seq[n1 + 1] if n1 + 1 < len(w.seq) else None
			cost = away
			if before is not None and after is not None:
				cost = w.hop(before, here[0]) + w.hop(here[-1], after) - w.hop(before, after)
			elif before is not None:
				cost = w.hop(before, here[0])
			if away >= AWAY and cost >= AWAY:
				then = pos_in_seq[visits[j][1][-1]] + 1        # everything up to the end of that visit
				lvl = max(w.lv[i] or 1 for i in visits[j][1])
				handed = handed_before(w, then)
				done_then = {w.steps[i]['q'] for i in w.seq[:then] if w.steps[i].get('q')}
				need = False
				log = set()      # the log at the end of that visit: a full one takes no more (PICKUP_LOG)
				for x in w.seq[:then]:
					if w.steps[x].get('q') and w.steps[x]['k'] == 'accept':
						log.add(w.steps[x]['q'])
					elif w.steps[x].get('q') and w.steps[x]['k'] == 'turnin':
						log.discard(w.steps[x]['q'])
				room = B.PICKUP_LOG - len(log)
				for i in here:
					s = w.steps[i]
					q = s.get('q')
					if s['k'] == 'turnin':
						# the work for it happened since the last visit: this is the quest's loop
						work = [x for x in w.seq[then:pos_in_seq[i]] if w.steps[x].get('q') == q and w.steps[x]['k'] == 'do']
						acc = [x for x in w.seq[then:pos_in_seq[i]] if w.steps[x].get('q') == q and w.steps[x]['k'] == 'accept']
						if work or acc or q not in done_then:
							need = True
						# work the data does not place (Morrowgrain, grown from seeds over days) is not
						# done where the road happens to list it: the hand-in is the quest's own loop
						elif any(x.get('q') == q and x['k'] == 'do' and not x.get('pos')
						         for x in (w.steps.values() if isinstance(w.steps, dict) else w.steps)):
							need = True
					elif s['k'] == 'accept':
						ok, why = w.road.opens(i, lvl, handed, quests)
						if not ok or (s.get('ql') or 0) > lvl + L.REACH + 1 or (s.get('min') or 1) > lvl:
							need = True       # not open then, or too far above you to take on the spot (build_route PICKUP_HERE)
						room -= 1
						if room < 0 or not rides(sizes, then - 1, pos_in_seq[i]):
							need = True       # no room for it then, or on the way from there to here
				if not need:
					out.append((cost, k, h, [w.steps[i]['text'] for i in here]))
		last[h] = k
	return out


def pickup_returns(w, quests):
	"""Pickups walked back for, hubs or no hubs: the road stood within HUB yards of the giver
	before, with the quest open to you and room in the log (build_route PICKUP_LOG), and going
	for it now costs AWAY yards more than slipping it in then would have.
	-> [(yards, text)]"""
	seq = w.seq
	out = []
	sizes = log_sizes(w)
	for n, i in enumerate(seq):
		s = w.steps[i]
		if s['k'] != 'accept' or not s.get('q') or n == 0 or n + 1 >= len(seq):
			continue
		a, b, c = w.hop(seq[n - 1], i), w.hop(i, seq[n + 1]), w.hop(seq[n - 1], seq[n + 1])
		if a + b - c < AWAY:
			continue
		now = a + b - c
		handed, log, best = set(), set(), None
		for m in range(n - 1):
			st = w.steps[seq[m]]
			if st['k'] == 'accept' and st.get('q'):
				log.add(st['q'])
			elif st['k'] == 'turnin' and st.get('q'):
				log.discard(st['q'])
				handed.add(st['q'])
			d = w.dist(seq[m], i)
			if d is None or d > HUB or len(log) >= B.PICKUP_LOG:
				continue
			lvl = w.lv[seq[m]] or 1
			ok, _ = w.road.opens(i, lvl, handed, quests)
			if not ok or (s.get('ql') or 0) > lvl + L.REACH + 1 or not rides(sizes, m, n):
				continue
			then = d + w.hop(i, seq[m + 1]) - w.hop(seq[m], seq[m + 1])
			best = then if best is None else min(best, then)
		if best is not None and now - best >= AWAY:
			out.append((now - best, s['text']))
	return out


def while_here(w, quests, rules):
	"""Walk the road and see what Near.lua would offer at each step.
	-> {'prompts': n, 'worst': (yards added, text), 'wild': [(why, text)]}"""
	reach = {'handin': rules['handin'], 'fight': rules['fight'], 'pickup': rules['pickup']}
	soon = rules['soon']
	seq = w.seq
	pos = {i: n for n, i in enumerate(seq)}
	accepted_at, done_at, turned_at = {}, {}, {}
	for n, i in enumerate(seq):
		s = w.steps[i]
		q = s.get('q')
		if not q:
			continue
		if s['k'] == 'accept':
			accepted_at.setdefault(q, n)
		elif s['k'] == 'do':
			done_at[q] = n
		elif s['k'] == 'turnin':
			turned_at.setdefault(q, n)
	prompts, worst, wild = 0, (0.0, None), []
	shown = set()
	for n, at in enumerate(seq):
		lvl = w.lv[at] or 1
		ahead = {w.steps[i].get('q') for i in seq[n:n + 1 + soon]}
		handed = {q for q, t in turned_at.items() if t < n}
		best = None
		for m in range(n + 1, len(seq)):
			i = seq[m]
			s = w.steps[i]
			q = s.get('q')
			if not q or q in ahead:
				continue
			kind = None
			if s['k'] == 'turnin' and accepted_at.get(q, 1e9) < n and done_at.get(q, -1) < n and turned_at.get(q) == m:
				kind = 'handin'
			elif s['k'] == 'do' and accepted_at.get(q, 1e9) < n and turned_at.get(q, 1e9) > n:
				kind = 'fight'
			elif s['k'] == 'accept' and accepted_at.get(q) == m and not s.get('use'):
				if w.road.opens(i, lvl, handed, quests)[0]:
					kind = 'pickup'
			if not kind:
				continue
			ql = (w.steps[w.road.accepts[q]].get('ql') if q in w.road.accepts else None)
			if kind != 'handin' and ql and rules['band'] is not None and ql < lvl - rules['band']:
				continue        # gone grey: Near.lua passes it over
			if kind == 'fight' and ql and rules['above'] is not None and ql > lvl + rules['above']:
				continue        # taken early, above you: Near.lua waits until you catch up
			d = w.dist(at, i)
			if d is None or d > reach[kind]:
				continue
			if best is None or d < best[0]:
				best = (d, kind, i)
		if best:
			d, kind, i = best
			s = w.steps[i]
			key = (kind, s.get('q'))
			if key not in shown:
				shown.add(key)
				prompts += 1
				ql = (w.steps[w.road.accepts[s['q']]].get('ql') if s.get('q') in w.road.accepts else None) or lvl
				if 2 * d > worst[0]:
					worst = (2 * d, s.get('text'))
				if kind != 'handin' and ql < lvl - BAND_LOW:
					wild.append((f'{lvl - ql} levels below you', s.get('text')))
				# (a spot over a zone border counts by its real yards, as Near.lua measures it: the
				# granite for A King's Tribute sits on Hillsbrad's map 55 yards from an Alterac giver)
				if 2 * d > DETOUR_CAP:
					wild.append((f'{2 * d:.0f} yards there and back', s.get('text')))
	return {'prompts': prompts, 'worst': worst, 'wild': wild}


def level_order(w):
	"""Pickups the road plans more than two levels below one it already planned: the road went back down."""
	top, drops = 0, []
	for i in w.seq:
		s = w.steps[i]
		if s['k'] != 'accept' or not s.get('q'):
			continue
		lv = w.lv[i] or 1
		if lv < top - 2:
			drops.append((top - lv, s['text']))
		top = max(top, lv)
	return drops


def waits(w, side, waived, quests):
	"""Pickups this road shows that open only once you hold a quest no road offers (from a drop,
	in a dungeon, from a giver the data does not place): the guide shows them once you have it.
	-> [(why, text)], for the report; not a gate."""
	out = []
	for i in w.road.visible:
		s = w.steps[i]
		if s['k'] != 'accept' or not s.get('q'):
			continue
		pre = s.get('pre') or []
		if s.get('preAny') and any(p not in waived[side] for p in pre):
			continue        # another way in is offered
		for p in pre:
			if p in waived[side]:
				rec = quests.q.get(p) or {}
				if rec.get('instance'):
					why = f"{rec.get('name') or p}, a dungeon quest"
				elif set(rec.get('flags') or []) & {'vanilla_only'}:
					why = f"{rec.get('name') or p}, which the data says left the game"
				elif not rec.get('start'):
					why = f"{rec.get('name') or p}, whose giver the data does not place"
				elif all(t.startswith('item:') for t in rec['start']):
					why = f"{rec.get('name') or p}, started from a drop"
				else:
					why = f"{rec.get('name') or p}, offered on no road"
				out.append((why, s['text']))
				break
	return out


def stranded(w, side, have, waived):
	"""Pickups this road shows at its pace whose way in that pace hides (chains.py cuts those):
	-> [text]. A gate: a road must never plan a quest it can never open."""
	r = w.route
	out = []
	for i in w.road.visible:
		s = w.steps[i]
		if s['k'] != 'accept' or not s.get('q'):
			continue
		if not C.is_open(C.ways_in(r, s, waived[side]), s.get('preAny'), have):
			out.append(s['text'])
	return out


def emptied(full, speed, hub_full):
	"""Hubs Completionist sends you to for EMPTIED quests or more that Speed shows none of.
	-> [(n, [texts], own)]: own is True when Speed judged the hub's own quests (poor pay, a rep
	grind, an elite): the pace doing its job. False when every one of them is out only because
	a quest somewhere else is (follows ...): a hub cut off, the gate."""
	quests = defaultdict(set)
	for i, h in hub_full.items():
		q = full.steps[i].get('q')
		if q and full.steps[i]['k'] == 'accept':
			quests[h].add(q)
	shown = {speed.steps[i].get('q') for i in speed.road.visible if speed.steps[i]['k'] == 'accept'}
	out = []
	for h, qs in quests.items():
		if len(qs) >= EMPTIED and not (qs & shown):
			steps = [full.steps[full.road.accepts[q]] for q in qs]
			own = any(not (st.get('cut') or '').startswith('follows') or st.get('cutby') in qs for st in steps)
			out.append((len(qs), sorted(st['text'] for st in steps)[:3], own))
	return out


def analyse(routes, quests, sizes, rules, keys=None, paces=(1, 2, 3)):
	offer = C.offered_anywhere(routes)
	waived = {side: {p for r in routes.values() for s in r['steps'] for p in s.get('pre') or []} - offer[side] for side in ('H', 'A')}
	have = {(side, p): C.reachable(routes, side, p, waived) for side in ('H', 'A') for p in paces}
	rows = []
	for key in sorted(routes):
		if keys and key not in keys:
			continue
		r = routes[key]
		full = Walk(r, 3, sizes)
		hub_full, _ = hubs_of(full)
		for p in paces:
			w = full if p == 3 else Walk(r, p, sizes)
			hub, centre = hubs_of(w)
			vis = visits_of(w, hub)
			walked, short, worst = excursions(w, vis, centre)
			back = backtracks(w, vis, centre, quests)
			returns = pickup_returns(w, quests)
			wyh = while_here(w, quests, rules)
			drops = level_order(w)
			sides = ('H', 'A') if r['faction'] == 'B' else (r['faction'],)
			dead = sorted({t for side in sides for t in stranded(w, side, have[(side, p)], waived)})
			wait = sorted({x for side in sides for x in waits(w, side, waived, quests)}, key=lambda x: x[1])
			empt = emptied(full, w, hub_full) if p == 1 else []
			shown = sum(1 for i in w.road.visible if w.steps[i]['k'] == 'accept' and w.steps[i].get('q'))
			allq = sum(1 for s in r['steps'] if s['k'] == 'accept' and s.get('q') and not L.extra(s) and (s.get('pace') or 1) < 4)
			row = {'key': key, 'name': r['name'], 'side': r['faction'], 'pace': p,
			       'yards': walked, 'short': short, 'overhead': (walked / short - 1) if short else 0.0, 'worst_legs': worst[:3],
			       'backtracks': back, 'returns': returns, 'wyh': wyh, 'drops': drops, 'stranded': dead, 'waits': wait, 'emptied': empt,
			       'shown': shown, 'all': allq, 'hubs': len(set(hub.values())), 'visits': len(vis), 'log': biggest_log(w)}
			row['fails'] = fails(row)
			rows.append(row)
	return rows


def log_sizes(w):
	"""Quests held after each step of the road, by its place in w.seq."""
	log, out = set(), []
	for i in w.seq:
		s = w.steps[i]
		if s.get('q') and s['k'] == 'accept':
			log.add(s['q'])
		elif s.get('q') and s['k'] == 'turnin':
			log.discard(s['q'])
		out.append(len(log))
	return out


def rides(sizes, a, b):
	"""Could one more quest ride in the log from seq place a up to b? (build_route LOG_RIDE)"""
	return max(sizes[a:b] or [0]) + 1 <= B.LOG_RIDE


def biggest_log(w):
	"""The most quests this road ever has you hold at once."""
	log, most = set(), 0
	for i in w.seq:
		s = w.steps[i]
		if s.get('q') and s['k'] == 'accept':
			log.add(s['q'])
		elif s.get('q') and s['k'] == 'turnin':
			log.discard(s['q'])
		most = max(most, len(log))
	return most


def fails(row):
	out = []
	if row.get('log', 0) > B.LOG_MAX:
		out.append('log full')
	if row['wyh']['wild']:
		out.append('detour')
	if row['backtracks'] or row['returns']:
		out.append('backtrack')
	if row['overhead'] > OVERHEAD_MAX and row['yards'] - row['short'] > OVERHEAD_YARDS:
		out.append('overhead')
	if row['stranded']:
		out.append('stranded')
	if any(not own for _, _, own in row['emptied']):
		out.append('emptied')
	return out


def line(row):
	w = row['wyh']
	return (f"{row['key']:<26} {PACE_NAME[row['pace']]:<13} {row['shown']:>3}/{row['all']:<3} quests  "
	        f"{row['yards'] / 1000:>5.1f} km  overhead {row['overhead']:>4.0%}  back {len(row['backtracks']) + len(row['returns'])}  "
	        f"prompts {w['prompts']:>2} worst {w['worst'][0]:>3.0f} yd  wild {len(w['wild'])}  "
	        f"level back {len(row['drops'])}  stranded {len(row['stranded'])}  waits {len(row['waits'])}  emptied {sum(1 for e in row['emptied'] if not e[2])}+{sum(1 for e in row['emptied'] if e[2])}passed"
	        + f"  log {row.get('log', 0):>2}"
	        + (f"   FAIL: {', '.join(row['fails'])}" if row['fails'] else ''))


def detail(row):
	out = []
	for away, k, h, texts in row['backtracks']:
		out.append(f"    back to a hub, {away:.0f} yd out of the way (visit {k}), for what the last visit could do: " + '; '.join(texts[:3]))
	for extra, text in row['returns']:
		out.append(f"    walked back for a pickup, {extra:.0f} yd more than taking it when you stood there: {text}")
	for extra, k, a, b in row['worst_legs']:
		out.append(f"    zigzag: {extra:.0f} yd more than needed after visit {k}")
	for why, text in row['wyh']['wild']:
		out.append(f"    while you're here: {text} ({why})")
	for n, text in row['drops'][:5]:
		out.append(f"    level back {n}: {text}")
	for text in row['stranded'][:12]:
		out.append(f"    stranded: {text} (its way in is hidden at this pace)")
	for why, text in row['waits'][:12]:
		out.append(f"    opens once you hold {why}: {text}")
	for n, texts, own in row['emptied']:
		out.append(f"    {'Speed passes a hub by' if own else 'emptied hub'} ({n} quests{', none of them worth Speed' if own else ', all out for a quest elsewhere'}): " + '; '.join(texts))
	return out


def report(path, rows, version):
	by = defaultdict(dict)
	for r in rows:
		by[r['key']][r['pace']] = r
	md = [f'# Route flow, {version}', '',
	      '_Made by `route/flow.py`. One row per road; each pace is checked on its own. Gates: worst "while you\'re here" detour '
	      f'at most {DETOUR_CAP} yards there and back, on the zone\'s ground, in your level band; no unplanned return to a hub; '
	      f'walking between hubs at most {OVERHEAD_MAX:.0%} over the shortest way through the same places; no quest shown whose way in '
	      'is shown nowhere; Speed never empties a hub of four or more quests._', '',
	      '| Pace | Quests shown | Share | Walk km | Returns | Worst detour yd | Failing roads |', '|---|---|---|---|---|---|---|']
	allq = sum(r['all'] for r in rows if r['pace'] == 3)
	for pc in (1, 2, 3):
		rs = [r for r in rows if r['pace'] == pc]
		if rs:
			md.append(f"| {PACE_NAME[pc]} | {sum(r['shown'] for r in rs)} | {sum(r['shown'] for r in rs) / max(1, allq):.1%} | "
			          f"{sum(r['yards'] for r in rs) / 1000:.0f} | {sum(len(r['backtracks']) + len(r['returns']) for r in rs)} | "
			          f"{max(r['wyh']['worst'][0] for r in rs):.0f} | {sum(1 for r in rs if r['fails'])} |")
	md += ['', f'Thresholds: detour {DETOUR_CAP} yd; a return counts from {AWAY} yd out of the way; overhead {OVERHEAD_MAX:.0%} '
	       f'and {OVERHEAD_YARDS} yd; a hub is {HUB} yd from its centre; an emptied hub has {EMPTIED} quests or more.', '',
	       '| Road | Side | Quests S / B / C | Walk km S / B / C | Overhead S / B / C | Backtracks | Worst detour yd | Level back | Stranded | Emptied (Speed) | Result |',
	      '|---|---|---|---|---|---|---|---|---|---|---|']
	bad = 0
	for key in sorted(by):
		p = by[key]
		one = next(iter(p.values()))
		allf = sorted({f for r in p.values() for f in r['fails']})
		bad += bool(allf)

		def each(fmt):
			# the three paces, a dash for one not asked for (--pace)
			return ' / '.join(fmt(p[pc]) if pc in p else '-' for pc in (1, 2, 3))
		sp = p.get(1)
		shown = each(lambda r: str(r['shown']))
		km = each(lambda r: '%.1f' % (r['yards'] / 1000))
		over = each(lambda r: '%.0f%%' % (100 * r['overhead']))
		md.append(f"| {one['name']} ({key}) | {one['side']} | {shown} | {km} | {over} | "
		          f"{sum(len(r['backtracks']) + len(r['returns']) for r in p.values())} | {max(r['wyh']['worst'][0] for r in p.values()):.0f} | "
		          f"{sum(len(r['drops']) for r in p.values())} | {sum(len(r['stranded']) for r in p.values())} | "
		          + (f"{sum(1 for e in sp['emptied'] if not e[2])} cut off, {sum(1 for e in sp['emptied'] if e[2])} passed by | " if sp else '- | ')
		          + f"{'ok' if not allf else 'FAIL: ' + ', '.join(allf)} |")
	md += ['', f'{len(by) - bad} of {len(by)} roads pass every gate on every pace.', '']
	for key in sorted(by):
		lines = [ln for pc in (1, 2, 3) if pc in by[key] for ln in ([f'- {PACE_NAME[pc]}:'] + detail(by[key][pc]) if detail(by[key][pc]) else [])]
		if lines:
			md += [f'### {key}', ''] + lines + ['']
	with open(path, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('\n'.join(md) + '\n')


def main():
	ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
	ap.add_argument('--key', action='append')
	ap.add_argument('--pace', type=int, choices=[1, 2, 3], action='append')
	ap.add_argument('-v', '--verbose', action='store_true')
	ap.add_argument('--report')
	ap.add_argument('--version', default='')
	ap.add_argument('--check', action='store_true')
	a = ap.parse_args()
	rows = analyse(L.load_routes(), L.Quests(), map_sizes(), near_rules(), a.key, tuple(a.pace or (1, 2, 3)))
	for row in rows:
		if a.check and not row['fails']:
			continue
		print(line(row))
		if a.verbose:
			for ln in detail(row):
				print(ln)
	bad = [r for r in rows if r['fails']]
	print(f"\n{len(rows)} road-paces, {len(bad)} failing a gate")
	if a.report:
		report(a.report, rows, a.version)
	return 1 if (a.check and bad) else 0


if __name__ == '__main__':
	sys.exit(main())
