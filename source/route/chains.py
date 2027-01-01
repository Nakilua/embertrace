"""chains.py: no road shows a quest at a pace that hides its way in, in any zone.

  python route/chains.py            # work out the cuts, write route/chain_cuts.json, rebuild, until stable
  python route/chains.py --check    # only say what it finds, change nothing (exit 1 when a cut is missing)

pace.py cuts a quest wherever the one it follows is cut, but only inside one route. A chain
that crosses zones lost that: Reception from Tyrande in Ashenvale stayed on Speed while Devils
in Westfall, three quests up its chain, is a Completionist quest in Westfall, so a Speed road
planned a quest it could never open (route flow check: 84 Speed pickups like that).
This reads every built route, works out for each side and pace which pickups a character can
reach at all (a least fixpoint over every road of the side, the way Guide.lua opens them),
and cuts each shown pickup whose way in that pace hides to the first pace that has it. What it
decides goes to route/chain_cuts.json, which build_route.py reads like pace_repair.json.

A way in that no road offers at any pace (a quest picked up from a drop, in a dungeon, from a
giver the data does not place) is not a reason to cut: the guide shows what follows once you
have it, whatever the pace. Those are listed by route/flow.py instead.
"""
import argparse
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ledger as L   # noqa: E402
import pace_repair as R   # noqa: E402

FILE = os.path.join(HERE, 'chain_cuts.json')
ROUNDS = 6


def sides_of(route):
	return ('H', 'A') if route['faction'] == 'B' else (route['faction'],)


def offered_anywhere(routes):
	"""side -> the quests some road of the side offers at Completionist or quicker."""
	out = {'H': set(), 'A': set()}
	for r in routes.values():
		for side in sides_of(r):
			out[side] |= {s['q'] for s in r['steps'] if s['k'] == 'accept' and s.get('q') and not L.extra(s) and (s.get('pace') or 1) <= 3}
	return out


def ways_in(r, s, waived):
	"""The prerequisites of pickup s on road r that hold it back: lead-ins on the same road
	(bc, the guide offers what follows without them) and ways in no road offers are waived."""
	lead = {x['q'] for x in r['steps'] if x['k'] == 'accept' and x.get('q') and x.get('bc')}
	return [p for p in s.get('pre') or [] if p not in lead and p not in waived and p != s.get('q')]


def is_open(pre, any_, have):
	if not pre:
		return True
	return any(p in have for p in pre) if any_ else all(p in have for p in pre)


def reachable(routes, side, pace, waived):
	"""Quests a character of this side can pick up at this pace somewhere."""
	mine = [r for r in routes.values() if side in sides_of(r)]
	have, grew = set(), True
	while grew:
		grew = False
		for r in mine:
			for s in r['steps']:
				q = s.get('q')
				if s['k'] != 'accept' or not q or q in have or L.extra(s) or (s.get('pace') or 1) > pace:
					continue
				if is_open(ways_in(r, s, waived[side]), s.get('preAny'), have):
					have.add(q)
					grew = True
	return have


def cuts(routes, quests):
	"""-> {route key: {quest: (pace, the way in that holds it back)}} for pickups shown at a pace
	whose way in that pace hides."""
	offer = offered_anywhere(routes)
	waived = {side: {p for r in routes.values() for s in r['steps'] for p in s.get('pre') or []} - offer[side] for side in ('H', 'A')}
	have = {(side, p): reachable(routes, side, p, waived) for side in ('H', 'A') for p in (1, 2, 3)}
	out = {}
	for key, r in routes.items():
		for s in r['steps']:
			q = s.get('q')
			if s['k'] != 'accept' or not q or L.extra(s):
				continue
			shown = s.get('pace') or 1
			if shown >= 3:
				continue
			for side in sides_of(r):
				pre = ways_in(r, s, waived[side])
				for p in range(shown, 3):
					if is_open(pre, s.get('preAny'), have[(side, p)]):
						break
				else:
					p = 3
				if p > shown:
					by = next((x for x in pre if x not in have[(side, p - 1)]), pre[0])
					old = out.setdefault(key, {}).get(q)
					if not old or old[0] < p:
						out[key][q] = (p, by)
	return out


def load():
	if not os.path.exists(FILE):
		return {}
	with open(FILE, encoding='utf-8') as fh:
		return json.load(fh)


def save(data):
	data = {k: v for k, v in sorted(data.items()) if v}
	with open(FILE, 'w', encoding='utf-8', newline='\n') as fh:
		json.dump(data, fh, indent='\t', sort_keys=True)
		fh.write('\n')


def prune(data, routes, quests, keys):
	"""Loosen the cuts whose way in a round finds open at a quicker pace now (a quest pace_repair
	brought back opened it): a cut is never kept where nothing holds the quest back."""
	offer = offered_anywhere(routes)
	waived = {side: {p for r in routes.values() for s in r['steps'] for p in s.get('pre') or []} - offer[side] for side in ('H', 'A')}
	have = {(side, p): reachable(routes, side, p, waived) for side in ('H', 'A') for p in (1, 2)}
	loosened = 0
	for key, r in routes.items():
		mine = data.get(keys.get(key, key)) or {}
		for s in r['steps']:
			q = s.get('q')
			if s['k'] != 'accept' or not q or str(q) not in mine:
				continue
			for p in (1, 2):
				if p < mine[str(q)][0] and all(is_open(ways_in(r, s, waived[side]), s.get('preAny'), have[(side, p)]) for side in sides_of(r)):
					if p == 1:
						del mine[str(q)]
					else:
						mine[str(q)][0] = p
					loosened += 1
					break
	return loosened


def merge(found, keys):
	"""Fold one round's cuts (by route key) into the file's (by fixes key). A cut stays until a
	round finds its way in open at a quicker pace: the cut itself never opens anything."""
	data = load()
	changed = 0
	for key, qs in found.items():
		fk = keys.get(key, key)
		mine = data.setdefault(fk, {})
		for q, (p, by) in qs.items():
			cur = mine.get(str(q))
			if not cur or cur[0] < p:
				mine[str(q)] = [p, by]
				changed += 1
	return data, changed


def main():
	ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
	ap.add_argument('--check', action='store_true')
	ap.add_argument('--reset', action='store_true')
	a = ap.parse_args()
	keys = R.fix_keys()
	quests = L.Quests()
	if a.reset:
		save({})
		R.build()
	for n in range(ROUNDS):
		found = cuts(L.load_routes(), quests)
		total = sum(len(v) for v in found.values())
		print(f'round {n + 1}: {total} pickups shown at a pace that hides their way in')
		if a.check:
			for key in sorted(found):
				for q, (p, by) in sorted(found[key].items()):
					print(f'  {key}: {q} {(quests.q.get(q) or {}).get("name")} -> pace {p}, waits on {by} {(quests.q.get(by) or {}).get("name")}')
			return 1 if total else 0
		data, changed = merge(found, keys)
		changed += prune(data, L.load_routes(), quests, keys)
		save(data)
		if not total and not changed:
			return 0
		if not changed:
			print('nothing new to cut; the rest is beyond what a cut can fix')
			return 1
		R.build()
	return 1


if __name__ == '__main__':
	sys.exit(main())
