"""ledger.py: the 1 to 60 XP ledger, per side, start and pace.

  python route/ledger.py                 # both sides, every start, Speed and Balanced: a summary
  python route/ledger.py -v              # also each zone visit and every dry spot
  python route/ledger.py --side A --start elwynn-human --pace 2 -v
  python route/ledger.py --report FILE   # the whole ledger as Markdown

It walks a character down the road the way the addon would, from the route files the addon
loads (addon/NakisEmber_Routes/Route_*.lua) and questdb/data:

  * in a zone it takes the first quest the road offers that is open to it (Guide.lua: the
    quest's minimum level, held back when more than REACH above you unless the road plans it
    within EARLY of you, every prerequisite handed in, not the other half of an exclusive pair),
    in the pace's own order (Speed, Balanced) with the pace's own cuts;
  * it leaves a zone when nothing there is open, or at its top level plus two (Road.lua:
    R.OUTGROWN), and picks the next zone by Road.lua's own rule (R.pick: the levels fit,
    ten or more quest steps left, the lowest score);
  * quest XP is forever-db's real reward where it has one, else the median real reward of quests
    of that level; kill XP is an assumption (--kill, a share of a quest-level's rough
    kill reward, for quests that ask for kills, drops or items to be used; none for hand-ins and visits).

A DRY SPOT is the road running out: no quest open to the character in any zone it may enter,
so it would have to grind. The ledger grinds to the next level that opens something and
reports the XP that took. A dry spot is a fail.
Class quests (cls) are left out: they are an optional extra, never what carries a level.
"""
import argparse
import glob
import json
import os
import re
import sys
from collections import defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import build_route as B   # noqa: E402  (XP_TO_NEXT, REACH, the data path)

try:
	from lupa import LuaRuntime
except ImportError:   # pragma: no cover
	sys.exit('ledger.py needs lupa (pip install lupa)')

DATA = os.path.join(ROOT, 'addon', 'NakisEmber_Routes')


def routes_in(root):
	"""Where a checkout keeps its route files (an older one: with the other data)."""
	new = os.path.join(root, 'addon', 'NakisEmber_Routes')
	return new if os.path.isdir(new) else os.path.join(root, 'addon', 'NakisEmber', 'Data')
REACH = 4            # Guide.lua G.REACH
REACH_EXPLORE = 10   # Guide.lua G.REACH_EXPLORE (a quest that only asks you to find a place)
EARLY = 1            # Guide.lua G.EARLY
ENOUGH = 10          # Road.lua R.ENOUGH
OUTGROWN = 2         # Road.lua R.OUTGROWN
TOO_HIGH = 5         # Road.lua R.TOO_HIGH
TRIM = 0.05          # Guide.lua G.ODD
XP_TO_NEXT = B.XP_TO_NEXT
PACE_NAME = {1: 'Speed', 2: 'Balanced', 3: 'Completionist'}

# The route a character of each race starts on, per side (route keys, as the Route files name them)
STARTS = {
	'H': ['durotar-orc', 'durotar-troll', 'mulgore-tauren', 'tirisfal-scourge', 'zephras-horde'],
	'A': ['elwynn-human', 'dunmorogh-dwarf', 'dunmorogh-gnome', 'teldrassil-nightelf', 'zephras-alliance'],
}


def lua_to_py(v):
	"""A lupa value as plain Python: tables with 1..n keys become lists, the rest dicts."""
	if v is None or isinstance(v, (bool, int, float, str)):
		return v
	items = list(v.items())
	if items and all(isinstance(k, int) for k, _ in items) and sorted(k for k, _ in items) == list(range(1, len(items) + 1)):
		return [lua_to_py(x) for _, x in sorted(items)]
	return {k: lua_to_py(x) for k, x in items}


# The race each start's character is (the ids a step's races = {...} lists)
START_RACE = {'durotar-orc': 2, 'durotar-troll': 8, 'mulgore-tauren': 6, 'tirisfal-scourge': 5, 'zephras-horde': 96,
              'elwynn-human': 1, 'dunmorogh-dwarf': 3, 'dunmorogh-gnome': 7, 'teldrassil-nightelf': 4, 'zephras-alliance': 95}


def foreign(s, race):
	"""A step only some races see (races = {...}) and this character's is not among them: the
	addon skips it (G.classCut), whether it stands beside the road or on it."""
	return bool(s.get('races')) and race is not None and race not in s['races']


def extra(s):
	"""A class quest beside the road (cls and opt): never what carries a level. A step tagged
	cls without opt is a main-road quest for nearly every class (Vile Familiars) and counts."""
	return bool(s.get('cls') or s.get('races')) and bool(s.get('opt'))   # (and a race's own errand beside the road)


def load_routes():
	"""Every route the addon ships -> {key: route dict}, steps and pace roads as Python."""
	out = {}
	for fn in sorted(glob.glob(os.path.join(DATA, 'Route_*.lua'))):
		with open(fn, encoding='utf-8') as fh:
			src = fh.read()
		lua = LuaRuntime(unpack_returned_tuples=True)
		lua.execute('UnitFactionGroup = function() return "Neutral" end')
		NR = lua.eval('{}')
		lua.eval('function(src, NR) local f = assert(load(src, "r")) return f("x", NR) end')(src, NR)
		for key, r in NR.routes.items():
			route = lua_to_py(r)
			for st in route.get('steps') or []:          # w is packed in the file (build_route.py); the tools read three numbers
				if isinstance(st, dict) and isinstance(st.get('w'), (int, float)):
					n = int(st['w'])
					st['w'] = [n // 10 ** 8, n // 10 ** 5 % 1000, n % 10 ** 5]
			route['key'] = key
			route['file'] = os.path.basename(fn)
			out[key] = route
	return out


class Quests:
	"""questdb quest facts the road needs: level, XP, prerequisites."""

	def __init__(self):
		raw = json.load(open(os.path.join(B.DATA, 'quests.json'), encoding='utf-8'))
		self.q = {int(k): v for k, v in raw.items()}
		by = defaultdict(list)
		for x in self.q.values():
			if x.get('xp') and x.get('level') and x.get('category') == 'Zones' and 'vanilla_only' not in (x.get('flags') or []):
				by[x['level']].append(x['xp'])
		self.median = {}
		for lv in range(1, 61):
			near = sorted(xp for l in (lv - 1, lv, lv + 1) for xp in by.get(l, []))
			self.median[lv] = near[len(near) // 2] if near else 40 + 55 * lv

	def xp(self, q, level):
		rec = self.q.get(q) or {}
		return rec.get('xp') or self.median[max(1, min(60, rec.get('level') or level))]


def rough(level):
	return 40 + 55 * max(1, level)   # build_route.quest_xp's rough kill reward at that level


def trivial(level, ql):
	"""Quests pay less once you are well above them: a level of falloff for each level past five."""
	over = level - (ql or level) - 5
	return 1.0 if over <= 0 else max(0.1, 1.0 - 0.2 * over)


class Road:
	"""One route at one pace: the steps in the pace's order with the pace's levels."""

	def __init__(self, route, pace, race=None):
		self.route, self.pace, self.race = route, pace, race
		steps = route['steps']
		self._views = {}
		self.steps = steps
		paces = route.get('paces') or {}
		if isinstance(paces, list):          # keys 1 and 2 read back as a list
			paces = {n + 1: v for n, v in enumerate(paces)}
		road = paces.get(pace)
		self.order = list(range(len(steps)))
		self.lv = [s.get('lv') for s in steps]
		if road:          # Completionist walks the steps as written, unless the file gives it an order of its own
			self.order = [i - 1 for i in road['o']]
			for k, i in enumerate(road['o']):
				self.lv[i - 1] = road['lv'][k]
		# the picker's span: the road's own levels, the lowest and highest twentieth dropped
		lv = sorted(x for x in self.lv if isinstance(x, (int, float)) and x > 0)
		n = len(lv)
		if n == 0:
			self.span = (1, 1)
		else:
			cut = int(n * TRIM)
			self.span = (lv[cut], lv[n - 1 - cut])
		# Road.lua R.span's third answer: how high its quests really go (the level a step is
		# planned at can sit well below the quest's own), trimmed the same way. A zone stays
		# a candidate while you are within one level of that, not only of the planned top.
		hi = sorted(s.get('ql') for s in steps if s['k'] == 'accept' and s.get('ql'))
		self.top = max(self.span[1], hi[len(hi) - 1 - int(len(hi) * TRIM)] if hi else 0)
		self.accepts = {}
		self.work = defaultdict(list)       # quest -> the kinds of its objectives
		for i, s in enumerate(steps):
			if s.get('q') and s['k'] == 'accept':
				self.accepts[s['q']] = i
			if s.get('q') and s['k'] == 'do':
				self.work[s['q']].append(s.get('work') or 'go')
		self.raises = defaultdict(list)     # faction -> [(standing its work asks for, quest)]
		for s in steps:
			if s.get('repgoal') and s.get('q'):
				self.raises[s['repgoal'][0]].append((s['repgoal'][1], s['q']))
		self.visible = [i for i in self.order if self._shown(steps[i])]

	def for_race(self, race):
		"""This road as a character of that race sees it (itself where no step is for some races only)."""
		if race is None or race == self.race or not any(st.get('races') for st in self.steps):
			return self
		if race not in self._views:
			self._views[race] = Road(self.route, self.pace, race)
		return self._views[race]

	def out(self, s):
		"""Not a step that carries this character: beside the road, or another race's."""
		return extra(s) or foreign(s, self.race)

	def _shown(self, s):
		if self.out(s):
			return False
		return (s.get('pace') or 1) <= self.pace

	def left(self, handed):
		"""Road.lua R.left: accept and hand-in steps of quests not handed in (every step counts)."""
		return sum(1 for s in self.steps if s.get('q') and s['k'] in ('accept', 'turnin') and s['q'] not in handed
		           and not foreign(s, self.race))   # (another race's errand is never left for you)

	def left_shown(self, handed):
		return sum(1 for i in self.visible for s in [self.steps[i]] if s.get('q') and s['k'] in ('accept', 'turnin') and s['q'] not in handed)

	def opens(self, i, level, handed, quests):
		"""Is the pickup step i open to a character of this level who has handed in `handed`?
		Returns (True, level it opened at) or (False, why)."""
		s = self.steps[i]
		q = s['q']
		if q in handed:
			return False, 'done'
		if (s.get('min') or 1) > level:
			return False, 'min'
		ql = s.get('ql') or (quests.q.get(q) or {}).get('level')
		planned = self.lv[i] or 1
		reach = REACH_EXPLORE if s.get('explore') else REACH
		if ql and ql > level + reach and not level >= planned - EARLY:
			return False, 'high'
		if s.get('rep') and not any(pts >= s['rep'][1] and x in handed for pts, x in self.raises.get(s['rep'][0], ())):
			return False, 'rep'               # (a quest handed in for that standing is proof of it: Barkskin Beginnings)
		pre = s.get('pre') or []
		if pre and (not any(p in handed for p in pre) if s.get('preAny') else any(p not in handed for p in pre)):
			return False, 'pre'
		for e in s.get('excl') or []:
			if e in handed:
				return False, 'excl'
		return True, None


def next_open(roads, level, handed, quests, mine, skip=None):
	"""Every (road, step index) open at this level, roads limited to the keys in `mine`."""
	for key in mine:
		road = roads[key]
		if key == skip:
			continue
		for i in road.visible:
			s = road.steps[i]
			if s['k'] == 'accept' and s.get('q'):
				ok, why = road.opens(i, level, handed, quests)
				if ok:
					yield road, i


def pick_zone(roads, mine, cur, level, handed, quests):
	"""Road.lua R.pick: among the zones whose levels fit and that have ENOUGH steps left, the
	lowest score; only one with a quest open to you now (else the card would name a zone that
	offers nothing). None when no zone qualifies."""
	cand = []
	for key in mine:
		r = roads[key]
		if key == cur:
			continue
		rlo, rhi = r.span
		left = r.left(handed)
		if left >= ENOUGH and level <= r.top + 1 and rlo <= level + TOO_HIGH:
			gap = (rlo - level) * 2 if level < rlo else (level - rhi if level > rhi else 0)
			cand.append((gap * 10 + 30 * 0.5 - min(left, 150) / 50, key))
	import level_sim                    # (these import this module: fetched here, when all exist)
	import flow
	import journey_sim
	# Road.lua R.pick: a pickup you have grown past is no reason to go there, and of the zones
	# left the one whose next stretch pays the most an hour is named (R.rate)
	best = None
	for score, key in sorted(cand):
		r = roads[key]
		if not any(not level_sim.low(road.steps[i], level) for road, i in next_open({key: r}, level, handed, quests, [key])):
			continue
		w = getattr(r, 'walk', None)        # kept on the road itself: a rebuilt route is a new road
		if w is None:
			w = r.walk = flow.Walk(r.route, r.pace, _SIZES[0] if _SIZES else _SIZES.append(flow.map_sizes()) or _SIZES[0])
		rate = journey_sim.walk_rate(w, level, handed, quests, journey_sim.TRIP_S)[0]
		rank = (0, -rate) if rate > 0 else (1, score)
		if best is None or rank < best[0]:
			best = (rank, key)
	return best[1] if best else None


_SIZES = []


def level_up(level, xp, gain):
	xp += gain
	while level < 60 and xp >= XP_TO_NEXT[level]:
		xp -= XP_TO_NEXT[level]
		level += 1
	if level >= 60:
		xp = 0
	return level, xp


def simulate(roads, quests, side, start, pace, kill, log=False):
	"""One character down the road. Returns a dict with the visits, the dry spots and what it never did."""
	mine = [k for k, r in roads.items() if r.route['faction'] in (side, 'B') and (not r.route.get('race') or k == start)]
	race = START_RACE.get(start)
	roads = {k: roads[k].for_race(race) for k in mine}     # what this race is shown of each road
	level, xp, handed = 1, 0, set()
	cur = start
	visits, dry = [], []
	earned = defaultdict(lambda: {'quest': 0, 'kill': 0})    # per level at which it was earned
	guard = 0
	visit = None

	def enter(key):
		nonlocal visit
		visit = {'zone': key, 'name': roads[key].route['name'], 'in': level, 'quests': 0, 'qxp': 0, 'kxp': 0, 'phantom': False}
		visits.append(visit)

	enter(cur)
	while level < 60 and guard < 4000:
		guard += 1
		road = roads[cur]
		# the first quest the road offers here that is open
		pick = next(((road, i) for i in road.visible if road.steps[i]['k'] == 'accept' and road.steps[i].get('q')
		             and road.opens(i, level, handed, quests)[0]), None)
		lo, hi = road.span

		def take(i):
			nonlocal level, xp
			s = road.steps[i]
			q = s['q']
			ql = s.get('ql') or (quests.q.get(q) or {}).get('level') or level
			qxp = quests.xp(q, level) * trivial(level, ql)
			kinds = road.work.get(q, [])
			kxp = kill * rough(ql) * trivial(level, ql) if any(k in ('kill', 'collect', 'use', 'escort') for k in kinds) else 0
			earned[level]['quest'] += qxp
			earned[level]['kill'] += kxp
			visit['quests'] += 1
			visit['qxp'] += qxp
			visit['kxp'] += kxp
			handed.add(q)
			level, xp = level_up(level, xp, qxp + kxp)
		# Arriving in a zone the road named, the guide hands out its steps even when you have
		# outgrown it (G.current); the card's hand-off only suggests. Without this the walk
		# bounces between two outgrown zones and never gets anywhere.
		if pick and (level < hi + OUTGROWN or visit['quests'] == 0):
			take(pick[1])
			continue
		# nothing open here, or outgrown: the road's next pick (Road.lua R.pick)
		visit['out'] = level
		chosen = pick_zone(roads, mine, cur, level, handed, quests)
		if chosen is None and pick:
			# outgrown but with quests still open and no other zone to name: the card's foot line
			# has nothing to say and the guide keeps handing out this zone's steps (Road.lua
			# R.next only suggests; G.current goes on). Not a dry spot.
			take(pick[1])
			continue
		if chosen is None:
			# DRY: no zone the road would send you to has anything open. Grind until one does.
			l0, need = level, 0
			while level < 60 and chosen is None:
				need += XP_TO_NEXT[level] - xp
				level, xp = level + 1, 0
				chosen = pick_zone(roads, mine, cur, level, handed, quests)
			why = defaultdict(int)       # what holds back the quests of the zones that fit, at the level it ran out
			for key in mine:
				r = roads[key]
				if r.span[1] + 1 < l0 or r.span[0] > l0 + TOO_HIGH + 3:
					continue
				for q, i in r.accepts.items():
					st = r.steps[i]
					if q in handed or r.out(st) or (st.get('pace') or 1) > pace:
						continue
					ok, w = r.opens(i, l0, handed, quests)
					why[w if not ok else 'open (zone not picked)'] += 1
			dry.append({'from': l0, 'to': level, 'xp': need, 'zone': roads[cur].route['name'], 'why': dict(why), 'handed': frozenset(handed)})
			earned[l0]['grind'] = earned[l0].get('grind', 0) + need
			if chosen is None:
				break
		cur = chosen
		enter(cur)
		r = roads[cur]
		if r.left_shown(handed) < ENOUGH <= r.left(handed):
			visit['phantom'] = True    # picked for steps its pace never shows
	if visit and 'out' not in visit:
		visit['out'] = level
	# what the road shows and the character never did, and why
	undone = []
	for key in mine:
		r = roads[key]
		for q, i in r.accepts.items():
			s = r.steps[i]
			if q in handed or r.out(s) or (s.get('pace') or 1) > pace:
				continue
			ok, why = r.opens(i, 60, handed, quests)
			undone.append((key, q, s.get('text'), why if not ok else 'zone left'))
	return {'start': start, 'side': side, 'pace': pace, 'level': level, 'visits': visits, 'dry': dry,
	        'earned': dict(earned), 'undone': undone, 'done': len(handed), 'stuck': level < 60}


def bands(dry):
	"""'23-30, 34' from the levels the road ran dry at."""
	lv = sorted({d['from'] for d in dry})
	out, i = [], 0
	while i < len(lv):
		j = i
		while j + 1 < len(lv) and lv[j + 1] == lv[j] + 1:
			j += 1
		out.append(str(lv[i]) if i == j else f'{lv[i]}-{lv[j]}')
		i = j + 1
	return ', '.join(out) or 'none'


def render(res, v):
	lines = []
	dry_xp = sum(d['xp'] for d in res['dry'])
	lines.append(f"{res['start']:<20} {PACE_NAME[res['pace']]:<13} level {res['level']}, {res['done']:>3} quests, "
	             f"{len(res['dry'])} dry spot{'s' if len(res['dry']) != 1 else ''}, {dry_xp:>8,.0f} XP of grinding; dry levels: {bands(res['dry'])}"
	             + ('   STUCK: the walk never reached 60' if res['stuck'] else ''))
	if v:
		for z in res['visits']:
			lines.append(f"    {z['name']:<24} {z['in']:>2} -> {z.get('out', '?'):>2}   {z['quests']:>3} quests  "
			             f"{z['qxp']:>9,.0f} quest XP  {z['kxp']:>9,.0f} kill XP{'   (zone picked by steps the pace hides)' if z['phantom'] else ''}")
		for d in res['dry']:
			lines.append(f"    DRY after {d['zone']}: level {d['from']} -> {d['to']}, {d['xp']:,.0f} XP of grinding; zones that fit hold back: "
			             + ', '.join(f'{n} {w}' for w, n in sorted(d.get('why', {}).items(), key=lambda t: -t[1])))
	return lines


def main():
	ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
	ap.add_argument('--side', choices=['H', 'A'])
	ap.add_argument('--start')
	ap.add_argument('--pace', type=int, choices=[1, 2, 3], action='append')
	ap.add_argument('--kill', type=float, default=0.5, help='kill XP as a share of the rough kill reward (default 0.5)')
	ap.add_argument('-v', '--verbose', action='store_true')
	ap.add_argument('--report', help='write the whole ledger as Markdown to this file')
	ap.add_argument('--undone', action='store_true', help='list what each road shows and never does')
	a = ap.parse_args()
	quests = Quests()
	routes = load_routes()
	paces = a.pace or [1, 2]
	runs = []
	for pace in paces:
		roads = {k: Road(r, pace) for k, r in routes.items()}
		for side in ([a.side] if a.side else ['H', 'A']):
			for start in STARTS[side]:
				if a.start and a.start != start:
					continue
				if start not in roads:
					continue
				res = simulate(roads, quests, side, start, pace, a.kill)
				runs.append(res)
				for ln in render(res, a.verbose):
					print(ln)
				if a.undone:
					byw = defaultdict(list)
					for key, q, text, why in res['undone']:
						byw[why].append((key, q, text))
					for why, rows in sorted(byw.items()):
						print(f"    never done, {why}: {len(rows)}")
	bad = [r for r in runs if r['dry'] or r['level'] < 60]
	print(f"\n{len(runs)} runs, {len(bad)} with a dry spot or short of 60 (kill share {a.kill})")
	if a.report:
		write_report(a.report, runs, a.kill)
	return 1 if bad else 0


def write_report(path, runs, kill):
	md = ['# XP ledger, 1 to 60', '',
	      f'_Made by `route/ledger.py`; kill XP at {kill:g} of the rough kill reward for quests that ask for kills, drops or items to use. '
	      'A character walks the road the addon would give it. Dry = no quest open anywhere the road would send it._', '']
	for res in runs:
		md += [f"## {res['start']}, {PACE_NAME[res['pace']]}", ''] + render(res, True)
		md.append('')
	with open(path, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('\n'.join(md) + '\n')


if __name__ == '__main__':
	sys.exit(main())
