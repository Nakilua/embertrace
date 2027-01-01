"""pace_repair.py: bring back the fewest quests Speed and Balanced cut, so no level runs dry.

  python route/pace_repair.py            # repair Balanced, then Speed, until the ledger is dry-free
  python route/pace_repair.py --check    # only say what the ledger finds, change nothing
  python route/pace_repair.py --reset    # forget every repair (route/pace_repair.json)

route/pace.py cuts the quests that pay poorly for their time, zone by zone. That is right where
there is plenty else to do, and wrong where the road would run out: the rule is that
a dry spot is a fail. The ledger (route/ledger.py) finds the levels where no quest is open
anywhere the road would send you. For each one this takes back, from the quests the pace cut,
the few that fill it: the best-paying for their time first, a chain with the quests it needs,
never a rep grind, an elite or an escort while another will do. What it chooses is written to
route/pace_repair.json, which build_route.py reads (a quest only ever moves to a quicker pace).

It rebuilds the routes between rounds, so run it on a clean tree you mean to keep.
"""
import argparse
import json
import os
import re
import subprocess
import sys
from collections import defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ledger as L   # noqa: E402
import build_route as B   # noqa: E402

KILLS = (0.5, 1.0)   # how many of a quest's kills pay: players level at their own speed, and a road that is dry
                           # only at one speed is still dry for someone (the ledger's default is 0.5)
ROUNDS = 20
MARGIN = 1.6      # bring back this much more XP than the dry spot needs: a rescue that only just covers it
                  # moves the road, and the dry spot moves to the next level (the ledger is greedy, not smooth)
ELSEWHERE = B.ELSEWHERE


def fix_keys():
	"""route key -> the fixes key whose pace repair its zone reads."""
	out = {}
	for zk, z in B.ZONES.items():
		for race, st in z['starts'].items():
			out[f'{zk}-{race}'] = st.get('fixes', zk)
	return out


def share_of(cut):
	"""How well the quest pays for its time, from the words pace.py gave for cutting it
	(1.0 = the zone's usual). An elite or an escort counts for less than its pay says."""
	if not cut:
		return 0.6
	m = re.search(r'pays about (a quarter|a third|half|(\d+)%)', cut)
	if m:
		w = m.group(1)
		s = {'a quarter': 0.25, 'a third': 0.33, 'half': 0.5}.get(w) or int(m.group(2)) / 100
	elif cut.startswith('elite'):
		s = 0.4
	elif 'escort' in cut:
		s = 0.35
	else:
		s = 0.4    # "follows ...": the chain's own head sets it
	if cut.startswith('elite') or 'escort' in cut:
		s *= 0.6
	return s


HELD = {int(q) for fn in os.listdir(B.FIXES) if fn.endswith('.json') for q in (B.load_fixes(fn[:-5]).get('pace') or {})}
"""quests a hand fix keeps on a pace (route/fixes): the build gives it the last word, so it is no use bringing one back"""


def chain_of(r, q, level, handed, quests, pace, seen=()):
	"""The hidden quests that must come back for q to open at this level: its own prerequisites
	this road also cuts, then q. None when q cannot open (a prerequisite from another road, a
	rep grind, a quest the pace carries hidden for another zone)."""
	i = r.accepts.get(q)
	if i is None or q in seen or q in HELD:
		return None
	s = r.steps[i]
	if L.extra(s) or (s.get('pace') or 1) == ELSEWHERE:
		return None
	if 'rep grind' in (s.get('cut') or ''):
		return None
	ok, why = r.opens(i, level, handed, quests)
	if not ok and why != 'pre':
		return None
	out = []
	for p in s.get('pre') or []:
		if p in handed:
			continue
		j = r.accepts.get(p)
		if j is None or (r.steps[j].get('pace') or 1) <= pace:
			return None            # from another road, or one the pace keeps that is not open: nothing to bring back
		sub = chain_of(r, p, level, handed, quests, pace, seen + (q,))
		if sub is None:
			return None
		out += [x for x in sub if x not in out]
	return out + [q]


def gain(quests, q, level, ql, kinds):
	g = quests.xp(q, level) * L.trivial(level, ql)
	if any(k in ('kill', 'collect', 'use', 'escort') for k in kinds):
		g += 0.5 * L.rough(ql or level) * L.trivial(level, ql)
	return g


def plan(roads, quests, runs, pace, picked):
	"""For each dry spot in the runs, which quests to bring back. picked: {road key: {quest}} so far."""
	spots = {}
	for res in runs:
		for d in res['dry']:
			spots.setdefault((res['side'], d['from']), (res, d))
	new = 0
	for (side, l0), (res, d) in sorted(spots.items(), key=lambda kv: (kv[0][1], kv[0][0])):
		mine = [k for k, r in roads.items() if r.route['faction'] in (side, 'B') and (not r.route.get('race') or k == res['start'])]
		handed = d['handed']
		top = d['to']
		best = None
		for key in mine:
			r = roads[key]
			lo, hi = r.span
			if not (l0 <= r.top + 1 and lo <= l0 + L.TOO_HIGH + 2):
				continue
			got = picked.get(key, set())
			cands = []
			for q, i in r.accepts.items():
				s = r.steps[i]
				if q in handed or (s.get('pace') or 1) <= pace or q in got:
					continue
				ch = chain_of(r, q, l0, handed | got, quests, pace)
				if not ch:
					continue
				ql = s.get('ql') or (quests.q.get(q) or {}).get('level') or l0
				g = sum(gain(quests, c, l0, (r.steps[r.accepts[c]].get('ql') or ql), r.work.get(c, [])) for c in ch)
				head = share_of(s.get('cut') if not (s.get('cut') or '').startswith('follows') else next(
					(r.steps[r.accepts[c]].get('cut') for c in ch if not (r.steps[r.accepts[c]].get('cut') or '').startswith('follows')), None))
				cands.append((g / len(ch) * head, g, ch))
			cands.sort(key=lambda c: (-c[0], len(c[2])))
			have, take = 0.0, []
			for rank, g, ch in cands:
				if have >= d['xp'] * MARGIN:
					break
				fresh = [c for c in ch if c not in take]
				take += fresh
				have += g
			if have >= d['xp'] * MARGIN * 0.999 and (best is None or len(take) < len(best[1])):
				best = (key, take, have)
			elif best is None and take and have > 0:
				pass
		if best is None:
			# no single zone covers it: take what each can give, richest first
			parts = []
			for key in mine:
				r = roads[key]
				lo, hi = r.span
				if not (l0 <= r.top + 1 and lo <= l0 + L.TOO_HIGH + 2):
					continue
				got = picked.get(key, set())
				for q, i in r.accepts.items():
					s = r.steps[i]
					if q in handed or (s.get('pace') or 1) <= pace or q in got:
						continue
					ch = chain_of(r, q, l0, handed | got, quests, pace)
					if ch:
						g = sum(gain(quests, c, l0, r.steps[r.accepts[c]].get('ql') or l0, r.work.get(c, [])) for c in ch)
						parts.append((g / len(ch) * share_of(s.get('cut')), key, ch, g))
			parts.sort(key=lambda p: -p[0])
			have = 0.0
			for _, key, ch, g in parts:
				if have >= d['xp'] * MARGIN:
					break
				for c in ch:
					if c not in picked.setdefault(key, set()):
						picked[key].add(c)
						new += 1
				have += g
			continue
		key, take, have = best
		for c in take:
			if c not in picked.setdefault(key, set()):
				picked[key].add(c)
				new += 1
	return new


def build():
	r = subprocess.run([sys.executable, os.path.join(HERE, 'build_route.py'), 'all'], capture_output=True, text=True)
	if r.returncode:
		sys.exit('build failed:\n' + (r.stderr or r.stdout)[-2000:])


def run_ledger(paces):
	quests = L.Quests()
	routes = L.load_routes()
	out = {}
	for pace in paces:
		roads = {k: L.Road(r, pace) for k, r in routes.items()}
		runs = []
		for kill in KILLS:
			for side in ('H', 'A'):
				for start in L.STARTS[side]:
					if start in roads:
						res = L.simulate(roads, quests, side, start, pace, kill)
						res['kill'] = kill
						runs.append(res)
		out[pace] = (roads, runs)
	return quests, out


def load():
	if os.path.exists(B.REPAIR):
		with open(B.REPAIR, encoding='utf-8') as fh:
			return json.load(fh)
	return {}


def save(rep):
	with open(B.REPAIR, 'w', encoding='utf-8', newline='\n') as fh:
		json.dump({k: dict(sorted(v.items(), key=lambda kv: int(kv[0]))) for k, v in sorted(rep.items())}, fh, indent=1)
		fh.write('\n')


def main():
	ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
	ap.add_argument('--check', action='store_true')
	ap.add_argument('--reset', action='store_true')
	ap.add_argument('--rounds', type=int, default=ROUNDS)
	a = ap.parse_args()
	if a.reset:
		if os.path.exists(B.REPAIR):
			os.remove(B.REPAIR)
		build()
		return 0
	fk = fix_keys()
	rep = load()
	for pace in (2, 1):
		for rnd in range(1, a.rounds + 1):
			quests, got = run_ledger([pace])
			roads, runs = got[pace]
			dry = [r for r in runs if r['dry']]
			bit = sum(d['xp'] for r in runs for d in r['dry'])
			stuck = [r for r in runs if r['stuck']]
			print(f"{L.PACE_NAME[pace]} round {rnd}: {len(dry)} of {len(runs)} runs dry, {bit:,.0f} XP of grinding in all"
			      + (f", {len(stuck)} STUCK short of 60 ({', '.join(r['start'] + '@' + format(r['kill'], 'g') for r in stuck)})" if stuck else ''))
			if not dry or a.check:
				break
			picked = {}
			new = plan(roads, quests, runs, pace, picked)
			if not new:
				print('  nothing left to bring back for the levels that remain dry')
				break
			added = 0
			for key, qs in picked.items():
				bucket = rep.setdefault(fk[key], {})
				for q in qs:
					# the quicker pace it goes to: Speed's repair is pace 1, Balanced's is pace 2
					if int(bucket.get(str(q), 9)) > pace:
						bucket[str(q)] = pace
						added += 1
			print(f'  bringing back {added} quest{"s" if added != 1 else ""} on {len(picked)} roads')
			if not added:
				break
			save(rep)
			build()
	if a.check:
		return 0
	quests, got = run_ledger([1, 2])
	for pace in (2, 1):
		runs = got[pace][1]
		print(f"{L.PACE_NAME[pace]}: " + ', '.join(f"{r['start']}@{r['kill']:g} dry {L.bands(r['dry'])}" for r in runs if r['dry']) or 'no dry spots')
	return 0


if __name__ == '__main__':
	sys.exit(main())
