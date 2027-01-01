#!/usr/bin/env python3
"""The whole journey, level 1 to 60, with a clock.


One character per start and pace walks the roads the way the addon hands them out: each road's
own places in world yards (flow.Walk), each quest's own seconds of work (`w`), the game's XP
rules at the level you are then (level_sim.pay). When a road has nothing more for you the next
one is picked the way Road.lua picks it. Three guides are compared:

	old    every step as written; move on when the zone is done or two levels outgrown (0.50.129)
	skip   0.50.130: quests that pay less at your level are skipped
	fit    skip, and move on as soon as a zone that fits you pays clearly better than what is
	       left here (Road.lua R.better)

	python3 route/journey_sim.py            hours to 60, every start and pace
	python3 route/journey_sim.py --sweep    try other bars for "clearly better"
	python3 route/journey_sim.py --report FILE --version V
"""
import argparse
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import flow as F        # noqa: E402
import ledger as L      # noqa: E402
import level_sim as S   # noqa: E402

STAY = 0.85       # Road.lua R.STAY: what is left here pays under this share of its own-level pay ...
MARGIN = 0.10     # Road.lua R.MARGIN: ... and a zone that fits pays this much more of its own
WORTH = 6         # Road.lua R.WORTH: ... with at least this many pickups open to you
EVERY = 4         # hand-ins between looks
TRIP_S = 300      # a trip whose ends are not known
FLY = 30.0        # yards a second on a flight path
TALK_S = 60       # to the flight master and off again
SEA_S = 900       # another continent: the boat or the zeppelin, and the wait for it
KILL_S = 30       # pace.py: one kill, when there is nothing left but grinding
POLICIES = ('old', 'skip', 'pick')
RATE_PICK = ('pick', 'both', 'corner', 'top')
TOP_AT = [0]      # levels past the zone's top where moving on early is weighed (policy 'top')
CORNER = 0.5      # a corner is skipped when it pays under this share of what the zone pays an hour
NEAR = 250        # yards: places closer than this are one corner


class World:
	def __init__(self):
		self.routes = L.load_routes()
		self.quests = L.Quests()
		self.sizes = F.map_sizes()
		self.walks = {}

	def walk(self, key, pace):
		w = self.walks.get((key, pace))
		if not w:
			w = self.walks[(key, pace)] = F.Walk(self.routes[key], pace, self.sizes)
		return w


def open_steps(w, level, handed, quests):
	road = w.road
	for i in road.visible:
		s = road.steps[i]
		if s['k'] == 'accept' and s.get('q') and road.opens(i, level, handed, quests)[0]:
			yield s


def share(w, level, handed, quests):
	"""-> (what the open pickups pay now over what they paid at their own level, how many are
	worth picking up). Road.lua R.share."""
	now = full = 0.0
	n = 0
	for s in open_steps(w, level, handed, quests):
		p = S.pay(s, level)
		if p:
			now, full = now + p[0], full + p[1]
			if not S.low(s, level):
				n += 1
	return (now / full if full else 0.0), n


def pick(world, mine, pace, cur, level, handed, policy, here=None):
	"""Road.lua R.pick. old: any open pickup names a zone. skip/fit: one worth picking up."""
	cand = []
	for key in mine:
		if key == cur:
			continue
		w = world.walk(key, pace)
		r = w.road
		lo, hi = r.span
		left = r.left(handed)
		if left >= L.ENOUGH and level <= r.top + 1 and lo <= level + L.TOO_HIGH:
			gap = (lo - level) * 2 if level < lo else (level - hi if level > hi else 0)
			cand.append((gap * 10 + 15 - min(left, 150) / 50, key, gap))
	if policy in RATE_PICK:
		# by what the next stretch there pays an hour, the trip counted (Road.lua R.pick)
		best = None
		for _, key, gap in cand:
			rate, n = ahead_rate(world, key, pace, level, handed, trip_secs(world, pace, here, key, level))
			if n > 0 and (best is None or rate > best[0]):
				best = (rate, key, gap)
		return (best[1], best[2]) if best else (None, None)
	for _, key, gap in sorted(cand):
		w = world.walk(key, pace)
		if policy == 'old':
			if any(True for _ in open_steps(w, level, handed, world.quests)):
				return key, gap
		elif share(w, level, handed, world.quests)[1] > 0:
			return key, gap
	return None, None


def better(world, mine, pace, cur, level, handed, stay, margin):
	"""Road.lua R.better: a zone that fits your level and pays clearly more of its own than what
	is left here does. -> key or None."""
	here, _ = share(world.walk(cur, pace), level, handed, world.quests)
	if here >= stay:
		return None
	best = None
	for key in mine:
		if key == cur:
			continue
		w = world.walk(key, pace)
		lo, hi = w.road.span
		if not (lo <= level <= hi) or w.road.left(handed) < L.ENOUGH:
			continue
		sh, n = share(w, level, handed, world.quests)
		if n >= WORTH and sh >= here + margin and (best is None or sh > best[0]):
			best = (sh, key)
	return best and best[1]


def trip_secs(world, pace, here, key, level):
	"""From where you stand (a flow.Walk spot, or None) to the first place of a road: the run when
	it is close, a flight when it is not, the boat when it is on another continent."""
	w = world.walk(key, pace)
	if here is None or not w.seq:
		return TRIP_S
	there = w.xy(w.seq[0])
	if here[0] != there[0]:
		return SEA_S
	d = ((here[1] - there[1]) ** 2 + (here[2] - there[2]) ** 2) ** 0.5
	run = d / (11.2 if level >= 40 else 7.0)
	return min(run, TALK_S + d / FLY)


AHEAD = 12        # Road.lua R.AHEAD: quests the look ahead walks
GAIN = 0.15       # Road.lua R.GAIN: a zone must pay this much more an hour to be worth the trip


def ahead_rate(world, key, pace, level, handed, trip=0.0, n=AHEAD):
	"""XP a second over the next n quests of a road, walked the way the guide would hand them out
	at this level (low ones skipped), the trip there included. -> (rate, quests found)."""
	return walk_rate(world.walk(key, pace), level, handed, world.quests, trip, n)


def walk_rate(w, level, handed, quests, trip=0.0, n=AHEAD):
	road, steps = w.road, w.steps
	held, got, at = set(), 0, None
	xp, secs = 0.0, trip
	speed = 11.2 if level >= 40 else 7.0
	for i in w.seq:
		s = steps[i]
		q = s.get('q')
		if not q or q in handed:
			continue
		if s['k'] == 'accept':
			if len(held) + got >= n or S.low(s, level) or not road.opens(i, level, handed, quests)[0]:
				continue
			held.add(q)
		elif q not in held:
			continue
		if at is not None:
			secs += w.hop(at, i) / speed
		at = i
		secs += S.STOP_S if s['k'] in ('accept', 'turnin') else 0
		if s['k'] == 'turnin':
			held.discard(q)
			a = steps[road.accepts[q]]
			p = S.pay(a, level)
			secs += (a.get('w') or (0, 0, 0))[2]
			xp += p[0] if p else 0
			got += 1
			if got >= n:
				break
	return (xp / secs if secs > 0 else 0.0), got


def faster(world, mine, pace, cur, level, handed, gain):
	"""Road.lua R.faster: the zone whose next stretch pays clearly more an hour than this one's,
	the trip counted. -> key or None."""
	here, n_here = ahead_rate(world, cur, pace, level, handed)
	best = None
	for key in mine:
		if key == cur:
			continue
		r = world.walk(key, pace).road
		lo, hi = r.span
		if level < lo - 1 or level > r.top + 1 or r.left(handed) < L.ENOUGH:
			continue
		rate, n = ahead_rate(world, key, pace, level, handed, TRIP_S)
		if n >= WORTH and rate > here * (1 + gain) and (best is None or rate > best[0]):
			best = (rate, key)
	return best and best[1]


def corners(w, level, handed, bar=CORNER, near=NEAR, log=None):
	"""Quests of a road worth skipping because their corner of the zone pays poorly for the time it
	adds. A corner: the places within `near` yards of each other; its quests: every quest with a
	step there, and all that follow them (a chain is never cut in the middle; class quests never).
	What it adds: the road's time with it minus the road's time without it. Skipped when its XP
	over that time is under `bar` of the whole road's. One corner at a time, worst first. -> set."""
	road, steps = w.road, w.steps
	accepts = {steps[i]['q']: steps[i] for i in road.visible if steps[i]['k'] == 'accept' and steps[i].get('q') and steps[i]['q'] not in handed}
	kids = {}
	for q, a in accepts.items():
		for p in a.get('pre') or []:
			if p in accepts:
				kids.setdefault(p, []).append(q)

	def family(q, seen):
		for k in kids.get(q, []):
			if k not in seen:
				seen.add(k)
				family(k, seen)
		return seen
	speed = 11.2 if level >= 40 else 7.0

	def cost(out):
		xp = secs = 0.0
		at = None
		for i in w.seq:
			st = steps[i]
			q = st.get('q')
			if not q or q not in accepts or q in out:
				continue
			if at is not None:
				secs += w.hop(at, i) / speed
			at = i
			if st['k'] in ('accept', 'turnin'):
				secs += S.STOP_S
			if st['k'] == 'turnin':
				a = accepts[q]
				pp = S.pay(a, level)
				secs += (a.get('w') or (0, 0, 0))[2]
				xp += pp[0] if pp else 0
		return xp, secs
	out = set()
	while True:
		xp0, t0 = cost(out)
		if xp0 <= 0 or t0 <= 0:
			break
		idx = [i for i in w.seq if steps[i].get('q') in accepts and steps[i]['q'] not in out]
		# single linkage over the places
		group = {i: i for i in idx}

		def find(i):
			while group[i] != i:
				group[i] = group[group[i]]
				i = group[i]
			return i
		pos = {i: w.xy(i) for i in idx}
		for a_ in range(len(idx)):
			pa = pos[idx[a_]]
			for b_ in range(a_ + 1, len(idx)):
				pb = pos[idx[b_]]
				if pa and pb and pa[0] == pb[0] and (pa[1] - pb[1]) ** 2 + (pa[2] - pb[2]) ** 2 <= near * near:
					group[find(idx[a_])] = find(idx[b_])
		sets = {}
		for i in idx:
			sets.setdefault(find(i), set()).add(steps[i]['q'])
		worst = None
		for qs in sets.values():
			drop = set(qs)
			for q in qs:
				family(q, drop)
			drop -= out
			if not drop or len(drop) >= len(accepts) - len(out) or any(accepts[q].get('cls') for q in drop):
				continue
			xp1, t1 = cost(out | drop)
			dx, dt = xp0 - xp1, t0 - t1
			if dt <= 60:
				continue
			r = (dx / dt) / (xp0 / t0)
			if r < bar and (worst is None or r < worst[0]):
				worst = (r, drop, dx, dt)
		if not worst:
			break
		out |= worst[1]
		if log is not None:
			log.append((w.road.key if hasattr(w.road, 'key') else '', len(worst[1]), worst[2], worst[3], worst[0]))
	return out


CORNER_BAR = [CORNER]
CORNER_LOG = []


def journey(world, side, start, pace, policy, stay=STAY, margin=MARGIN, boost=1.0):
	"""boost: XP from outside the road (rested, dungeons, a group) as a factor on every gain: the
	character who runs ahead of the road, which is the one the level-aware guide is for."""
	routes = world.routes
	mine = [k for k, r in routes.items() if r['faction'] in (side, 'B') and (not r.get('race') or k == start)]
	level, xp, handed = 1, 0, set()
	secs = walked = grind = 0.0
	low_done = quests_done = trips = 0
	by_level = {1: 0.0}
	cur = start
	spot = None
	guard = 0
	stale = 0                         # zones in a row that gave nothing
	while level < 60 and guard < 600:
		guard += 1
		w = world.walk(cur, pace)
		road, steps = w.road, w.steps
		accepts = {steps[i]['q']: (i, steps[i]) for i in road.visible if steps[i]['k'] == 'accept' and steps[i].get('q')}
		kids = {}
		for q, (_, a) in accepts.items():
			for p in a.get('pre') or []:
				if p in accepts:
					kids.setdefault(p, []).append(q)

		def family(q, seen):
			for k in kids.get(q, []):
				if k not in seen:
					seen.add(k)
					family(k, seen)
			return seen

		def chain_low(q):
			a = accepts[q][1]
			if a.get('cls') or not S.low(a, level):
				return False
			fam = family(q, {q})
			if any(accepts[k][1].get('cls') for k in fam):
				return False
			now = full = 0.0
			for k in fam:
				if k in handed:
					continue
				p = S.pay(accepts[k][1], level)
				if p:
					now, full = now + p[0], full + p[1]
			return len(fam) == 1 or now < S.LOW * full

		held, left, at, got, asked = set(), set(), None, 0, -1
		if policy == 'corner':
			left = corners(w, level, handed, CORNER_BAR[0], log=CORNER_LOG)
		leave = None
		lo, hi = road.span
		for i in w.seq:
			s = steps[i]
			q = s.get('q')
			if q in handed or q in left:
				continue
			if s['k'] == 'accept' and q:
				if q not in accepts or not road.opens(i, level, handed, world.quests)[0]:
					continue
				if policy != 'old' and chain_low(q):
					left.add(q)
					continue
				# moving on is decided between quests, with nothing half done in the log
				if not held and got:
					if level >= hi + L.OUTGROWN:
						leave = pick(world, mine, pace, cur, level, handed, policy, spot)[0]
					elif policy == 'fit':
						leave = better(world, mine, pace, cur, level, handed, stay, margin)
					elif policy in ('rate', 'both') and got % EVERY == 0 and asked != got:
						asked = got
						leave = faster(world, mine, pace, cur, level, handed, margin)
					elif policy == 'top' and level >= hi + TOP_AT[0] and got % EVERY == 0 and asked != got:
						# at the zone's top end:
						# move on when another zone's next stretch pays clearly more
						asked = got
						leave = faster(world, mine, pace, cur, level, handed, margin)
					if leave:
						break
			elif q and q in accepts and q not in held:
				continue
			if at is not None:
				d = w.hop(at, i)
				walked += d
				secs += d / (11.2 if level >= 40 else 7.0)
			at = i
			spot = w.xy(i)
			if s['k'] == 'accept' and q:
				held.add(q)
				secs += S.STOP_S
			elif s['k'] == 'turnin' and q in held:
				held.discard(q)
				a = accepts[q][1]
				p = S.pay(a, level)
				secs += S.STOP_S + (a.get('w') or (0, 0, 0))[2]
				handed.add(q)
				got += 1
				quests_done += 1
				if p:
					if S.low(a, level):
						low_done += 1
					was = level
					level, xp = L.level_up(level, xp, p[0] * boost)
					if level != was:
						for lv in range(was + 1, level + 1):
							by_level[lv] = secs
					if level >= 60:
						break
		if level >= 60:
			break
		stale = 0 if got else stale + 1
		nxt = leave or pick(world, mine, pace, cur, level, handed, policy, spot)[0]
		if nxt is None or stale >= 3:
			# nothing anywhere: grind this level out (the ledger's dry spot), then look again
			need = L.XP_TO_NEXT[level] - xp
			t = need / S.pay({'w': [0, 1, 0], 'ql': level}, level)[0] * KILL_S
			secs += t
			grind += t
			level, xp = level + 1, 0
			by_level[level] = secs
			stale = 0
			nxt = pick(world, mine, pace, cur, level, handed, policy, spot)[0] or cur
		if nxt != cur:
			secs += trip_secs(world, pace, spot, nxt, level)
			trips += 1
			spot = world.walk(nxt, pace).xy(world.walk(nxt, pace).seq[0]) if world.walk(nxt, pace).seq else None
		cur = nxt
	return {'start': start, 'side': side, 'pace': pace, 'policy': policy, 'level': level, 'hours': secs / 3600, 'grind': grind / 3600,
	        'km': walked * 0.9144 / 1000, 'quests': quests_done, 'low': low_done, 'trips': trips, 'by_level': by_level}


def all_runs(world, policies=POLICIES, stay=STAY, margin=MARGIN, paces=(1, 2, 3), boost=1.0):
	rows = []
	for side, starts in L.STARTS.items() if isinstance(L.STARTS, dict) else ():
		for start in starts:
			for pace in paces:
				row = {p: journey(world, side, start, pace, p, stay, margin, boost) for p in policies}
				rows.append((side, start, pace, row))
	return rows


def show(rows):
	print(f"{'start':20s} {'pace':14s} " + '  '.join(f'{p:>26s}' for p in rows[0][3]))
	tot = {}
	for side, start, pace, row in rows:
		cells = []
		for p, r in row.items():
			tot.setdefault(p, []).append(r)
			cells.append(f"{r['hours']:6.1f} h {r['quests']:4d} q {r['low']:3d} low {r['grind']:4.1f} g")
		print(f"{start:20s} {L.PACE_NAME[pace]:14s} " + '  '.join(f'{c:>26s}' for c in cells))
	base = sum(r['hours'] for r in tot[next(iter(tot))])
	for p, rs in tot.items():
		h = sum(r['hours'] for r in rs)
		print(f"{p:5s} total {h:8.1f} h  ({(base - h) / base * 100:+.1f}% faster than {next(iter(tot))}), short of 60: {sum(1 for r in rs if r['level'] < 60)}, "
		      f"low quests done {sum(r['low'] for r in rs)}, grinding {sum(r['grind'] for r in rs):.1f} h")
	return tot


def report(path, rows, version):
	tot = {}
	lines = [f'# The whole journey, 1 to 60: simulation ({version})', '',
	         'One character per start and pace, walking the roads the way the addon hands them out, with a clock.',
	         'old: every step as written (0.50.129). skip: quests that pay less at your level are skipped (0.50.130).',
	         'pick: skip, and the next zone is the one that pays most XP an hour from where you stand (0.50.131).',
	         'Leaving a zone early for a better one was tried too and did not help reliably, so it is not in the addon.', '',
	         '| Start | Pace | Hours old | skip | pick | Low quests done old | skip | pick |', '|---|---|---|---|---|---|---|---|']
	for side, start, pace, row in rows:
		for p, r in row.items():
			tot.setdefault(p, []).append(r)
		lines.append(f"| {start} | {L.PACE_NAME[pace]} | " + ' | '.join(f"{row[p]['hours']:.1f}" for p in row) + ' | ' + ' | '.join(str(row[p]['low']) for p in row) + ' |')
	base = sum(r['hours'] for r in tot['old'])
	lines += ['', '## Totals', '', '| Guide | Hours, all runs | Faster than old | Runs short of 60 | Hours of grinding |', '|---|---|---|---|---|']
	for p, rs in tot.items():
		h = sum(r['hours'] for r in rs)
		lines.append(f"| {p} | {h:.0f} | {(base - h) / base * 100:.1f}% | {sum(1 for r in rs if r['level'] < 60)} | {sum(r['grind'] for r in rs):.1f} |")
	with open(path, 'w', encoding='utf-8') as fh:
		fh.write('\n'.join(lines) + '\n')


CLOCK_TOP = 50    # above it the quest XP on record runs high (the ledger's open item): no clock


def clock(world):
	"""Seconds a steady player takes for each level, per side and pace, on the roads as they are
	handed out now: the mean of that side's starts, smoothed over three levels. The addon measures
	your own levels against it (Splits.lua S.runningSlow), so a level 12 and a level 40 compare."""
	out = {}
	for side, starts in L.STARTS.items():
		out[side] = {}
		for pace in (1, 2, 3):
			runs = [journey(world, side, start, pace, 'pick')['by_level'] for start in starts]
			raw = {}
			for lv in range(1, CLOCK_TOP + 1):
				ds = [b[lv + 1] - b[lv] for b in runs if lv in b and lv + 1 in b and b[lv + 1] > b[lv]]
				if ds:
					raw[lv] = sum(ds) / len(ds)
			out[side][pace] = {}
			for lv in range(1, CLOCK_TOP + 1):
				near = [raw[x] / L.XP_TO_NEXT[x] for x in (lv - 1, lv, lv + 1) if x in raw]
				if near:
					out[side][pace][lv] = round(sum(near) / len(near) * L.XP_TO_NEXT[lv])
	return out


def write_clock(world, path):
	c = clock(world)
	lines = ['-- Made by route/journey_sim.py --clock from the roads themselves. Do not edit by hand.',
	         '-- Seconds a steady player takes for each level: [side][pace][level], levels 1 to %d.' % CLOCK_TOP,
	         'local _, NR = ...', 'NR.paceClock = {']
	for side in sorted(c):
		lines.append(f'\t{side} = {{')
		for pace in (1, 2, 3):
			row = c[side][pace]
			lines.append('\t\t{ ' + ', '.join(str(row.get(lv, 0)) for lv in range(1, CLOCK_TOP + 1)) + ' },')
		lines.append('\t},')
	lines.append('}')
	with open(path, 'w', encoding='utf-8') as fh:
		fh.write('\n'.join(lines) + '\n')
	return c


def main():
	ap = argparse.ArgumentParser()
	ap.add_argument('--sweep', action='store_true')
	ap.add_argument('--report')
	ap.add_argument('--version', default='dev')
	ap.add_argument('--clock', action='store_true', help='write addon/NakisEmber/Data/PaceClock.lua')
	a = ap.parse_args()
	world = World()
	if a.clock:
		write_clock(world, os.path.join(L.DATA, '..', 'NakisEmber', 'Data', 'PaceClock.lua'))
		return 0
	if a.sweep:
		for stay, margin in ((0.75, 0.1), (0.85, 0.1), (0.9, 0.05), (0.95, 0.05), (0.85, 0.2)):
			print(f'\nSTAY {stay} MARGIN {margin}')
			show(all_runs(world, ('old', 'fit'), stay, margin, paces=(2,)))
		return 0
	rows = all_runs(world)
	show(rows)
	if a.report:
		report(a.report, rows, a.version)
	return 0


if __name__ == '__main__':
	sys.exit(main())
