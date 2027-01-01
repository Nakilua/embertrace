"""givers_in_place.py: put a shipped route's pickups and hand-ins where the quest data now knows people stand.

  python route/givers_in_place.py --against DIR            # say which steps would move on the map
  python route/givers_in_place.py --against DIR --write    # and write it into addon/NakisEmber_Routes/Route_*.lua

Only the place on the map is touched, never where a step stands in the list. A step moves when it had the
place DIR's data gave it and our data has nobody there any more. A place a hand fix (route/fixes) gave, or
one that is still one of several good ones, stays. DIR is a checkout with the quest data the route last had.
"""
import argparse
import glob
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_route as br   # noqa: E402
from facts_in_place import DATA, QUEST, older   # noqa: E402

SAME = 0.6        # map % a known spot may lie off a step's place and still be the same place
ROW = re.compile(r'^\t\{ k = "(accept|turnin)"')
POS = re.compile(r'pos = \{(\d+),([\d.]+),([\d.]+)\}')
FIELDS = {'accept': 'start_pos', 'turnin': 'end_pos'}


def by(p, spots, within=SAME):
	return any(p[0] == s[0] and abs(p[1] - s[1]) <= within and abs(p[2] - s[2]) <= within for s in spots)


def moved(line, new, old):
	"""(the step's new place, its old one), or None when it stays."""
	kind, q, at = ROW.match(line), QUEST.search(line), POS.search(line)
	if not (kind and q and at) or int(q.group(1)) not in new.quests or int(q.group(1)) not in old.quests:
		return None
	f, q = FIELDS[kind.group(1)], int(q.group(1))
	p = [int(at.group(1)), float(at.group(2)), float(at.group(3))]
	if old.quests[q].get(f) == new.quests[q].get(f):
		return None                               # somebody who walks about: the route's place is the middle of it
	was, now = old.quests[q].get(f) or [], [s for s in new.quests[q].get(f) or [] if s[0] == p[0]]
	mid = br.centre([s for s in was if s[0] == p[0]], p[0]) if len(was) > 1 else None
	if not now or by(p, now) or not (by(p, was, 0.15) or (mid and by(p, [mid], 0.15))):
		return None
	return min(now, key=lambda s: br.yards_apart(p, s) or 0), p


def main():
	ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
	ap.add_argument('--against', required=True)
	ap.add_argument('--write', action='store_true')
	a = ap.parse_args()
	new, old, total = br.Db(), older(a.against), 0
	for fn in sorted(glob.glob(os.path.join(DATA, 'Route_*.lua'))):
		with open(fn, encoding='utf-8', newline='') as fh:
			lines = fh.read().split('\n')
		for i, line in enumerate(lines):
			got = moved(line, new, old)
			if got:
				(s, p), total = got, total + 1
				print(f'{os.path.basename(fn)[6:-4]} {re.search("text = .([^\"]+)", line).group(1)}: {p} -> {s}, {br.yards_apart(p, s):.0f} yd')
				lines[i] = POS.sub(f'pos = {{{s[0]},{s[1]},{s[2]}}}', line, count=1)
		if a.write:
			with open(fn, 'w', encoding='utf-8', newline='') as fh:
				fh.write('\n'.join(lines))
	print(total, 'steps', 'moved' if a.write else 'would move')


if __name__ == '__main__':
	main()
