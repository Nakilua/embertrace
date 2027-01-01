"""append_in_place.py: give a shipped route quests its twin on the other side already walks.

  python route/append_in_place.py KEY QUEST...            # say what would be added
  python route/append_in_place.py KEY QUEST... --write

When the quest data learns that a quest one side was thought to own is open to both (The Legashi
Threat: a whole Azshara chain waits on it), the other side's route has no step for it. Its
steps are the same ones the twin route has, so they are copied: at the END of the step list, where
no number a player's saves hold changes, and then given their place in every pace's order
(route/order_in_place.py's rules: after what they wait on, where they cost the least riding).
Completionist gets an order of its own for it. Run order_in_place.py afterwards for the walk.

  python route/append_in_place.py KEY QUEST... --fresh --pace 3 --cut "why the quicker paces leave it out"

--fresh: no route has the quest yet (an opener whose item we can place at last), so its steps are the
planner's own (build_route.tasks_for), and they go in before the quest that waits on it.
"""
import argparse
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_route as br   # noqa: E402
import facts_in_place as FI   # noqa: E402
import flow as F   # noqa: E402
import ledger as L   # noqa: E402
import order_in_place as O   # noqa: E402

STEP = re.compile(r'^\t\{ k = "(accept|do|turnin)", q = (\d+),')


def block(key):
	"""(file, text, start, end) of one route in its file."""
	for fn in sorted(os.listdir(L.DATA)):
		if fn.startswith('Route_') and fn.endswith('.lua'):
			with open(os.path.join(L.DATA, fn), encoding='utf-8', newline='') as fh:
				src = fh.read()
			at = src.find(f'NR.routes["{key}"] = ')
			if at >= 0:
				end = src.find('\nNR.routes["', at + 1)
				return fn, src, at, len(src) if end < 0 else end
	raise SystemExit(f'no route {key}')


def fresh(a, body, side):
	"""The planner's steps for quests no route has, as rows; each at the level of the quest that waits on it."""
	import pace_in_place as PIP
	db = br.Db()
	here = {int(q) for _, q in re.findall(r'\{ k = "(accept|turnin)", q = (\d+)', body)} | set(a.quests)
	out, tasks = [], {}
	for q in a.quests:
		rec = db.quests[q]
		lv = [int(m) for n in rec.get('next') or [] for m in re.findall(r'\{ k = "accept", q = %d,.*? lv = (\d+)' % n, body)]
		tasks[q] = [dict(t, quest=q, level=min(lv) if lv else rec['min_level']) for t in br.tasks_for(rec, db, rec['zone'])]
	route = L.load_routes()[a.key]
	route['steps'] = route['steps'] + [{'k': t['kind'], 'q': q, 'pos': t['pos'], 'lv': t['level']} for q in a.quests for t in tasks[q]]
	weighed = PIP.weigh(db, a.key, route)
	for q in a.quests:
		rec = db.quests[q]
		print(q, 'on its own weight:', {k: weighed[q].get(k) for k in ('pace', 'cut', 'cutby', 'worth', 'rate')})
		for t in tasks[q]:
			if t['kind'] == 'accept':
				t.update(worth=weighed[q].get('worth'), pace=a.pace, cut=a.cut)
			words = db.facts(q, here, side) if t['kind'] == 'accept' else []
			if t['kind'] == 'turnin':
				words = [f"tnpc = {e.split(':')[1]}" for e in rec['end'] if e.startswith('npc:')][:1]
			out.append(f"\t{{ k = {br.lua_str(t['kind'])}, q = {q}, pos = {{%d,%s,%s}}, lv = {t['level']}, text = {br.lua_str(t['text'])}" % tuple(t['pos'])
			           + ''.join(', ' + w for w in words + br.step_fields(t)) + ' },')
	return out


def main():
	ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
	ap.add_argument('key')
	ap.add_argument('quests', nargs='+', type=int)
	ap.add_argument('--write', action='store_true')
	ap.add_argument('--fresh', action='store_true')
	ap.add_argument('--from', dest='other', help='another route of the same side that walks them: they come here as quests picked up there (pace 4), and followups_in_place.py says which this route takes on the spot')
	ap.add_argument('--pace', type=int, default=1)
	ap.add_argument('--cut')
	a = ap.parse_args()
	zone, side = a.key.rsplit('-', 1)
	fn, src, at, end = block(a.key)
	body = src[at:end]
	if a.fresh:
		assert a.pace == 1 or a.cut, 'say why the quicker paces leave it out'
		theirs = fresh(a, body, 'A' if '_Alliance' in fn else 'H')
		side = 'alliance' if '_Alliance' in fn else 'horde'
	elif a.other:
		side = 'alliance' if '_Alliance' in fn else 'horde'
		_, tsrc, tat, tend = block(a.other)
		theirs = [re.sub(r', part = \{\d,\d\}', '', re.sub(r', (?:pace = \d|cut = "[^"]*"|cutby = \d+)', '', l)) for l in tsrc[tat:tend].split('\n')]
	else:
		_, tsrc, tat, tend = block(f"{zone}-{'alliance' if side == 'horde' else 'horde'}")
		theirs = tsrc[tat:tend].split('\n')
	mine = {int(m.group(2)) for l in body.split('\n') for m in [STEP.match(l)] if m}
	new = [l for l in theirs for m in [STEP.match(l)] if m and int(m.group(2)) in a.quests]
	assert {int(STEP.match(l).group(2)) for l in new} == set(a.quests), 'the twin route has no steps for some of these'
	assert not mine & set(a.quests), f'already on {a.key}: {mine & set(a.quests)}'
	db = br.Db()
	here, s = mine | set(a.quests), side[0].upper()
	for i, l in enumerate(new):
		kind, q = STEP.match(l).group(1), int(STEP.match(l).group(2))
		assert db.quests[q].get('faction') in ('B', s), f'{q} is not open to the {side}'
		if kind == 'accept':
			now = FI.words(db, q, here, s)
			now['npc'] = dict(FI.FIELD.findall(l)).get('npc')
			new[i] = FI.rewrite(l, {k: now.get(k) for k in FI.WORDS})
			if a.other:      # shown while it is given its place, set to pace 4 at the end
				new[i] = new[i][:-len(' },')] + f', pace = 3, cut = "picked up in {br.ZONES[a.other.rsplit("-", 1)[0]]["name"]}" }},'
	if a.other:              # each at the level you hand in what opens it here
		done = {int(q): lv for q, lv in re.findall(r'\{ k = "turnin", q = (\d+),.*? lv = (\d+)', body)}
		for i, l in enumerate(new):
			lv = [int(done[p]) for p in db.quests[int(STEP.match(l).group(2))].get('pre') or [] if p in done]
			if lv:
				new[i] = re.sub(r', lv = \d+', f', lv = {max(lv)}', l, count=1)
	print('\n'.join(new))
	if not a.write:
		return
	cut = re.search(r'\n\}, paces = ', body) or re.search(r'\n\t?\}(?=[^\n]*paces = )', body)
	assert cut, 'no end of the step list'
	j = O.Judge()
	was = j.paces(a.key)
	first = len(j.routes[a.key]['steps'])
	with open(os.path.join(L.DATA, fn), 'w', encoding='utf-8', newline='') as fh:
		fh.write(src[:at] + body[:cut.start()] + '\n' + '\n'.join(new) + body[cut.start():] + src[end:])
	j = O.Judge()
	r = j.routes[a.key]
	assert len(r['steps']) == first + len(new)
	r['paces'] = {p: dict(v) for p, v in was.items()}
	orders = {}
	for pace, order in sorted(was.items()):
		rules = O.Rules(r['steps'], 3)
		walk = F.Walk(r, pace, j.sizes)
		walk.real = set(walk.seq)
		todo = list(dict.fromkeys(int(STEP.match(l).group(2)) for l in new))
		while todo:                               # a chain in its own order
			q = next((q for q in todo if not any(p in todo for ways in rules.waits.get(q, ()) for p in ways)), todo[0])
			todo.remove(q)
			slot = rules.at[q]
			place = {x: n for n, x in enumerate(order['o'])}
			low = max([place[rules.at[p]['turnin']] for ways in rules.waits.get(q, ()) for p in ways if rules.at[p]['turnin'] in place], default=-1)
			steps = [slot['accept']] + sorted(slot['do']) + [slot['turnin']]
			then = [rules.at[f]['accept'] for f, ways in rules.waits.items() if any(q in w for w in ways) and f not in todo]     # what waits on it
			order = {'o': order['o'] + steps, 'lv': order['lv'] + [max(order['lv'])] * len(steps)}
			for i in steps:
				rest = {'o': [x for x in order['o'] if x != i], 'lv': order['lv'][:-1]}
				lo = low + 1
				hi = len(rest['o']) - (len(steps) - 1 - steps.index(i))
				gate = [n for n, x in enumerate(rest['o']) if x in then]
				if gate and min(gate) - (len(steps) - 1 - steps.index(i)) >= lo:
					hi = min(gate)
				ok = [n for n in range(lo, hi + 1) if i != slot['accept'] or (rest['lv'][n - 1] if n else rest['lv'][0]) >= rules.floor(q)] or [hi]
				n = min(ok, key=lambda n: (O.riding(walk, rest, i, n), n))
				order = O.moved(order, i, n)
				low = n
		orders[pace] = order
	O.write(a.key, fn, orders)
	if a.other:
		fn, src, at, end = block(a.key)
		part = src[at:end]
		for q in a.quests:
			part = re.sub(r'(\n\t\{ k = "accept", q = %d,[^\n]*), pace = 3, cut = "picked up in ' % q, r'\1, pace = 4, cut = "picked up in ', part)
		with open(os.path.join(L.DATA, fn), 'w', encoding='utf-8', newline='') as fh:
			fh.write(src[:at] + part + src[end:])


if __name__ == '__main__':
	main()
