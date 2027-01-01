"""facts_in_place.py: bring what a shipped route's pickups know up to date, with every step where it is.

  python route/facts_in_place.py --against DIR            # say what the quest data changed since DIR
  python route/facts_in_place.py --against DIR --write    # and write it into addon/NakisEmber_Routes/Route_*.lua

A pickup carries what the addon needs to hold it back or skip it: the level it opens at, the quests
it waits on (`pre`), the ones that prove it done (`after`), the ones it shuts (`excl`), a standing it
asks for (`rep`), and who gives it. A quest only some classes or races can take says so on every one
of its steps (`cls`, `races`). route/build_route.py writes those when it plans a route; when the
quest data learns better, this writes the same words onto the row that stands, and nothing else moves.

DIR is a checkout with the quest data the route last had. Only what differs between the two is
touched, so a word a route carries for a reason of its own stays.
"""
import argparse
import glob
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_route as br   # noqa: E402
import pace_in_place as PIP   # noqa: E402

DATA = os.path.join(HERE, '..', 'addon', 'NakisEmber_Routes')
WORDS = ('npc', 'min', 'ql', 'rep', 'after', 'excl', 'pre', 'preAny', 'bc')      # in the order the planner writes them
FIELD = re.compile(r', (npc|min|ql|rep|after|excl|pre|preAny|bc) = (\{[\d,]*\}|true|\d+)')
QUEST = re.compile(r', q = (\d+)')


def older(root):
	"""The planner's own reading of the quest data in another checkout."""
	kept = br.load
	import json
	br.load = lambda name: {int(k): v for k, v in json.load(open(os.path.join(root, 'questdb', 'data', name), encoding='utf-8')).items()}
	try:
		return br.Db()
	finally:
		br.load = kept


WHO = re.compile(r', (cls|opt|stop|races) = (\{[\d,]*\}|true|"[^"]*")')


def closed(db, zone, steps, side):
	"""{quest: (cls, races)} as the planner would tag these steps: the classes that can take the quest, and the
	races on a road the whole side walks (build_route.tag_races; a race's own start has only its own on it)."""
	steps = [dict(s) for s in steps]
	if zone:
		br.tag_races(db, steps, side)
	races = {s['quest']: s.get('races') for s in steps}
	return {q: (sorted(db.quests[q].get('classes') or []) or None, r) for q, r in races.items() if q in db.quests}


def tag_who(line, was, now):
	"""One row with its cls and races put right where the data says another thing than before."""
	have = dict(WHO.findall(line))
	ids = lambda v: '{' + ','.join(map(str, v)) + '}' if v else None
	new = dict(have)
	if was[0] != now[0] and have.get('cls') in (ids(was[0]), None):
		if now[0]:                              # one class's quest is an extra beside the road, like any other
			new.update(cls=ids(now[0]), opt='true')
		else:
			new = {k: v for k, v in new.items() if k == 'races'}
	if was[1] != now[1] and have.get('races') in (ids(was[1]), None):
		new['races'] = ids(now[1])
	if new == have:
		return line
	text = ''.join(f', {k} = {new[k]}' for k in ('cls', 'opt', 'stop', 'races') if new.get(k))
	line = WHO.sub('', line)
	at = re.search(r', (?:explore = true|w = \d+|pace = \d)|(?: \},$)', line).start()      # where the planner writes them
	return line[:at] + text + line[at:]


def words(db, q, here, side):
	return dict(f.split(' = ', 1) for f in db.facts(q, here, side))


def rewrite(line, want):
	"""One row with the changed words put in (None takes the word out), in the planner's order."""
	have = dict(FIELD.findall(line))
	have.update(want)
	at = FIELD.search(line)
	bare = FIELD.sub('', line)
	new = ''.join(f', {k} = {have[k]}' for k in WORDS if have.get(k))
	if at:
		n = at.start()
	else:                                       # right after the text, where the planner puts them
		n = re.search(r', text = "(?:[^"\\]|\\.)*"', bare).end()
	return bare[:n] + new + bare[n:]


def main():
	ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
	ap.add_argument('--against', required=True)
	ap.add_argument('--write', action='store_true')
	a = ap.parse_args()
	new, old = br.Db(), older(a.against)
	total = 0
	for fn in sorted(glob.glob(os.path.join(DATA, 'Route_*.lua'))):
		with open(fn, encoding='utf-8', newline='') as fh:
			src = fh.read()
		parts = re.split(r'(?=\nNR\.routes\[")', src)
		for n, part in enumerate(parts):
			key = re.search(r'NR\.routes\["([^"]+)"\]', part)
			if not key:
				continue
			key, lines = key.group(1), part.split('\n')
			here = {int(m.group(1)) for l in lines if l.startswith('\t{ k = "') for m in [QUEST.search(l)] if m}
			side = 'A' if '_Alliance' in fn or (not key.endswith('horde') and key.split('-')[-1] in ('human', 'dwarf', 'gnome', 'nightelf')) else 'H'
			zk, start = PIP.home()[key]
			whole = not br.start_races(br.ZONES[zk]['starts'][start])
			rows = [{'quest': int(m.group(1))} for l in lines if l.startswith('\t{ k = "') for m in [QUEST.search(l)] if m]
			then, today = closed(old, whole, rows, side), closed(new, whole, rows, side)
			for i, line in enumerate(lines):
				m = QUEST.search(line) if line.startswith('\t{ k = "') else None
				q = int(m.group(1)) if m else None
				if q in then and q in today and not new.gone(q):
					got = tag_who(line, then[q], today[q])
					if got != line:
						if line.startswith('\t{ k = "accept"'):
							total += 1
							print(f'{key} {q} {new.quests[q]["name"]}: class {then[q][0]} -> {today[q][0]}, races {then[q][1]} -> {today[q][1]}')
						line = lines[i] = got
				if not line.startswith('\t{ k = "accept"'):
					continue
				q = int(QUEST.search(line).group(1))
				if q not in new.quests or new.gone(q):
					continue                      # set aside: the row stays as it was
				was, now = words(old, q, here, side), words(new, q, here, side)
				have = dict(FIELD.findall(line))
				if f"npc:{have.get('npc')}" in (new.quests[q].get('start') or []):
					was['npc'] = now['npc'] = None        # one of several givers, and the row stands at that one
				diff = {k: now.get(k) for k in WORDS if was.get(k) != now.get(k) and have.get(k) != now.get(k)}
				if diff:
					total += 1
					print(f'{key} {q} {new.quests[q]["name"]}: ' + ', '.join(f'{k} {have.get(k) or "none"} -> {v or "none"}' for k, v in diff.items()))
					lines[i] = rewrite(line, diff)
			parts[n] = '\n'.join(lines)
		if a.write and ''.join(parts) != src:
			with open(fn, 'w', encoding='utf-8', newline='') as fh:
				fh.write(''.join(parts))
	print(total, 'pickups', 'written' if a.write else 'would change')


if __name__ == '__main__':
	main()
