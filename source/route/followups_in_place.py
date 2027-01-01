"""followups_in_place.py: take a follow-up quest on the spot when the person you hand in to offers it.

  python route/followups_in_place.py            # say which, and what each adds to the walk
  python route/followups_in_place.py --write    # and write their pace into the route files

A route leaves a quest out (pace 4, "picked up in <zone>") when another zone's route picks it up. Where this
route hands in the quest before it to the very person who offers it, that means walking away from an offer.
Each such pickup gets the pace the other route gives it, when what is
left of the quest lies on this route's way: at most EACH yards more riding a quest and ALL for a chain, and no
new fault (route/flow.py). The rest stay with their own zone's guide. Only the pace changes: no row is moved.
"""
import argparse
import copy
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import append_in_place as A   # noqa: E402
import ledger as L   # noqa: E402
import order_in_place as O   # noqa: E402

EACH, ALL, SAME = 1500, 2300, 0.6      # yards, yards, map per cent: the same person
# These routes give their XP at 58 and 59, where a level runs short: taken here, the pickups left the ledger's
# level 59 drier for the Horde (test_route.XpLedger), and The Battle of Darrowshire waits on a hand-in anyway.
LEAVE = ('hyjal-horde', 'easternplaguelands-horde', 'easternplaguelands-alliance')
CUT = "its own zone's guide picks it up"


def main():
	ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
	ap.add_argument('--write', action='store_true')
	a = ap.parse_args()
	j = O.Judge()
	R = j.routes
	others = {}
	for r in R.values():
		for s in r['steps']:
			if s['k'] == 'accept' and (s.get('pace') or 1) < 4:
				others.setdefault(s['q'], []).append((r['faction'], s.get('pace') or 1))
	n = 0
	for k, r in sorted(R.items()):
		if k in LEAVE:
			continue
		steps = r['steps']
		acc = {s['q']: i for i, s in enumerate(steps) if s['k'] == 'accept'}
		ends = {s['q']: s for s in steps if s['k'] == 'turnin'}
		after = {}
		for q, i in acc.items():
			s = steps[i]
			if any((steps[acc[x]].get('pace') or 1) < 4 for x in s.get('excl') or [] if x in acc):
				continue          # one or the other, and this route has the other
			if s.get('pace') != 4 or 'picked up in' not in (s.get('cut') or '') or not s.get('pos'):
				continue
			for p in s.get('pre') or []:
				b = ends.get(p) and ends[p].get('pos')
				if b and p in acc and b[0] == s['pos'][0] and abs(b[1] - s['pos'][1]) < SAME and abs(b[2] - s['pos'][2]) < SAME:
					after[q] = p
		take = {}
		for q, p in after.items():
			if p in after:
				continue
			chain = [q]
			while True:
				more = [x for x, y in after.items() if y == chain[-1]]
				if not more:
					break
				chain.append(more[0])
			best = None
			for m in range(1, len(chain) + 1):
				paces = [min([pc for f, pc in others.get(x, []) if f in (r['faction'], 'B') or r['faction'] == 'B'] or [9]) for x in chain[:m]]
				low = max(paces + [steps[acc[p]].get('pace') or 1])
				for np in range(low, 4):
					look = {}
					for on in (True, False):
						r['steps'] = copy.deepcopy(steps)
						for x in list(take) + (chain[:m] if on else []):
							s = r['steps'][acc[x]]
							s['pace'] = take.get(x, np)
							s.pop('cut', None)
						look[on] = {pc: j.look(k, pc) for pc in range(np, 4)}
					r['steps'] = steps
					more = {pc: look[True][pc]['yards'] - look[False][pc]['yards'] for pc in look[True]}
					if all(y <= min(EACH * m, ALL) for y in more.values()) and all(len(look[True][pc]['fails']) <= len(look[False][pc]['fails']) for pc in more):
						best = (chain[:m], np, more)
						break
			if best:
				for x in best[0]:
					take[x] = best[1]
				n += len(best[0])
				print(k, best[1], [steps[acc[x]]['text'] for x in best[0]], {pc: round(y) for pc, y in best[2].items()})
		if a.write and take:
			fn, src, at, end = A.block(k)
			body = src[at:end].split('\n')
			for i, l in enumerate(body):
				m = re.match(r'^\t\{ k = "accept", q = (\d+),', l)
				if m and int(m.group(1)) in take:
					np = take[int(m.group(1))]
					new, c = re.subn(r', pace = 4, cut = "[^"]*"', '' if np == 1 else f', pace = {np}, cut = "{CUT}"', l)
					assert c == 1, l
					body[i] = new
			with open(os.path.join(L.DATA, fn), 'w', encoding='utf-8', newline='') as fh:
				fh.write(src[:at] + '\n'.join(body) + src[end:])
	print(n, 'follow-ups')


if __name__ == '__main__':
	main()
