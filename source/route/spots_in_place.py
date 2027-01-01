"""spots_in_place.py: give a shipped route's work steps the places the quest data has learned since.

  python route/spots_in_place.py --against DIR            # say which steps would get a place, or a better one
  python route/spots_in_place.py --against DIR --write    # and write it into addon/NakisEmber_Routes/Route_*.lua

Two kinds of step are touched, and only their place and words, never where they stand in the list:
  found    the guide had no place for the work ("where?") and the data now has one
  strayed  DIR's data had a known spot by the step's place, and ours has none anywhere near it any more

DIR is a checkout with the quest data the route last had. A place that is still one of several good ones stays:
the route was planned around it. So does a place a hand fix (route/fixes) gave. route/order_in_place.py then
says if a step that got its place should come sooner or later.
"""
import argparse
import math
import os
import re
import sys
from collections import defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_route as B      # noqa: E402
import ledger as L           # noqa: E402
import pace_repair as R      # noqa: E402
from facts_in_place import older   # noqa: E402

NEAR = 3          # map % a known spot may lie off a step's place and still be the same place


def works(db, q, home):
	"""The planner's own work steps for a quest."""
	return [t for t in B.tasks_for(db.quests[q], db, home) if t['kind'] == 'do'] if q in db.quests else []


def known(db, q):
	"""Every spot the data has for what the quest asks."""
	out, quest = [], db.quests.get(q) or {}
	for ob in quest.get('objectives') or []:
		out += (ob.get('area') or []) + (ob.get('seen') or [])
		for tag in [ob['target']] + (ob.get('from') or []):
			if tag.split(':')[0] in ('npc', 'object', 'item'):
				out += db.where(tag, None)
	for kind, i, _ in quest.get('turn_in_items') or []:
		if kind == 'i':
			out += db.where(f'item:{i}', None)
	return [p for p in out if p]


def near(spots, pos):
	return any(p[0] == pos[0] and math.dist(p[1:3], pos[1:3]) <= NEAR for p in spots)


def better(old, new, q, steps, home, pinned):
	"""[(nth work step, 'found' or 'strayed', the planner's step now)] for one quest's work steps on a route."""
	was, now = works(old, q, home), works(new, q, home)
	out = []
	if len(now) != len(steps):
		return out
	for n, (step, task) in enumerate(zip(steps, now)):
		pos = step.get('pos')
		if f'{q}:do:{n + 1}' in pinned or not task['pos'] or task['guess'] or task.get('items') or task.get('inside'):
			continue           # (things to bring are bought or made: no place of theirs is work)
		if not pos:
			# (a step with no place that never said so is a thing you make or already carry; `first` is one that waits)
			if (step.get('guess') or step.get('first')) and not (n < len(was) and was[n]['pos'] and not was[n]['guess']):
				out.append((n, 'found', task))
		elif not near(known(new, q), pos) and near(known(old, q), pos):
			out.append((n, 'strayed', task))
	return out


def put(line, task, kind):
	"""One row with the place written in, and the planner's words when it had none."""
	line = re.sub(r'pos = (nil|\{[^}]*\})', 'pos = {%d,%s,%s}' % tuple(task['pos'][:3]), line, count=1)
	if kind == 'found':
		line = line.replace(', guess = true', '', 1)
		if 'not recorded yet' in line:
			line = re.sub(r'text = "(?:[^"\\]|\\.)*"', lambda _: 'text = ' + B.lua_str(task['text']), line, count=1)
	return line


def main():
	ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
	ap.add_argument('--against', required=True)
	ap.add_argument('--write', action='store_true')
	a = ap.parse_args()
	new, old, names = B.Db(), older(a.against), R.fix_keys()
	total = 0
	for key, route in L.load_routes().items():
		pinned = {k for k, v in (B.load_fixes(names[key]).get('steps') or {}).items() if 'pos' in v}
		steps = defaultdict(list)
		for i, s in enumerate(route['steps']):
			if s['k'] == 'do' and s.get('q') in new.quests and not new.gone(s['q']):
				steps[s['q']].append((i, s))
		todo = {}
		for q, rows in steps.items():
			placed = [s['pos'][0] for _, s in rows if s.get('pos')]
			home = placed[0] if placed else route.get('map')
			for n, kind, task in better(old, new, q, [s for _, s in rows], home, pinned):
				todo[rows[n][0]] = (kind, task)
				total += 1
				print(f"{key} {q} {kind}: {rows[n][1].get('pos')} -> {task['pos']}  {rows[n][1]['text'][:70]}")
		if a.write and todo:
			fn = os.path.join(L.DATA, route['file'])
			with open(fn, encoding='utf-8', newline='') as fh:
				src = fh.read()
			at = src.index(f'NR.routes["{key}"] = ')
			lines, nth = src[at:].split('\n'), -1
			for i, line in enumerate(lines):
				if line.startswith('\t{ k = "'):
					nth += 1
					if nth in todo:
						assert line.startswith('\t{ k = "do"'), line[:60]
						lines[i] = put(line, todo[nth][1], todo[nth][0])
			with open(fn, 'w', encoding='utf-8', newline='') as fh:
				fh.write(src[:at] + '\n'.join(lines))
	print(total, 'work steps', 'written' if a.write else 'would change')


if __name__ == '__main__':
	main()
