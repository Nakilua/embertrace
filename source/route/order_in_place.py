"""order_in_place.py: straighten a shipped route's walk without moving, adding or taking out a step.

  python route/order_in_place.py            # say what route/flow.py fails and what would mend it
  python route/order_in_place.py --write    # and write the orders into addon/NakisEmber_Routes/Route_*.lua
  python route/order_in_place.py --far --against DIR   # lone far trips the routes of DIR did not have (all of them without --against)

A route's steps are known by their number (a player's saves hold it). What a pace walks is a list
of those numbers (`paces`, see Guide.lua G.applyPace), and that list may change. When a corrected
giver or hand-in, or a quest that came back on a pace, makes a route walk back to a place it had
just left, or when the data learns that a quest waits on another one, this looks for a better place
in the list for the steps in question:

  * first what the game asks: a pickup that stands before the hand-in it waits on, before the standing
    it needs, or at a level that is too low moves to the nearest place after it (or what it waits on
    moves up), with the least extra riding; and a quest's "use the X" waits for its own "get the X";
  * then the walk: the step moved to every place it could stand, between its quest's own steps, and the walk with
    the fewest faults kept (then the shortest), one step at a time;
  * the same from another pace's order of the route, when that one comes out better.

Completionist walks the steps as written, so a route that needs it there gets a third list.
"""
import argparse
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import flow as F   # noqa: E402
import ledger as L   # noqa: E402
import qa as Q   # noqa: E402

TRIES = 6      # steps moved for one route and pace, at most
FAR = 2000     # yards out of the way that make one step a far trip ...
FAR_SAVES = 1500   # ... worth moving when another place in the walk costs this much less


class Judge:
	def __init__(self, routes=None):
		self.quests, self.sizes, self.rules = L.Quests(), F.map_sizes(), F.near_rules()
		self.routes = routes or L.load_routes()

	def look(self, key, pace):
		return F.analyse(self.routes, self.quests, self.sizes, self.rules, [key], (pace,))[0]

	def paces(self, key):
		r = self.routes[key]
		p = r.get('paces') or {}
		if isinstance(p, list):
			p = {n + 1: v for n, v in enumerate(p)}
		p = {k: {'o': list(v['o']), 'lv': list(v['lv'])} for k, v in p.items()}
		if 3 not in p:
			p[3] = {'o': list(range(1, len(r['steps']) + 1)), 'lv': [s.get('lv') or 1 for s in r['steps']]}
		return p


def score(row):
	"""Fewest faults, then the shortest walk."""
	return (len(row['fails']), len(row['backtracks']) + len(row['returns']) + max(0, row.get('log', 0) - F.B.LOG_MAX), len(row['waits']), len(row['drops']), row['yards'])


def offenders(j, key, row):
	"""The steps the faults name, by number."""
	texts = {t for _, _, _, ts in row['backtracks'] for t in ts} | {t for _, t in row['returns']}
	return [i for i, s in enumerate(j.routes[key]['steps'], 1) if s.get('text') in texts and s['k'] in ('accept', 'turnin')]


def moved(order, i, n):
	"""The order with step i at place n; it takes the level of the step it now follows."""
	pairs = [(x, l) for x, l in zip(order['o'], order['lv']) if x != i]
	lv = pairs[n - 1][1] if n else pairs[0][1]
	pairs.insert(n, (i, lv))
	return {'o': [x for x, _ in pairs], 'lv': [l for _, l in pairs]}


class Rules:
	"""What the game asks of the pickups a pace shows: which step has to stand before each, and the level."""

	def __init__(self, steps, pace):
		self.steps = steps
		self.at = {}                    # quest -> {'accept': n, 'do': [n], 'turnin': n} (step numbers)
		for n, s in enumerate(steps, 1):
			if s.get('q') and s['k'] in ('accept', 'do', 'turnin'):
				slot = self.at.setdefault(s['q'], {'do': []})
				if s['k'] == 'do':
					slot['do'].append(n)
				else:
					slot[s['k']] = n
		here = {q for q, slot in self.at.items() if 'accept' in slot and 'turnin' in slot and (steps[slot['accept'] - 1].get('pace') or 1) <= pace}
		self.here = here
		stand = {}                      # faction -> [(standing it asks of you at the end, quest)], those that raise it
		for s in steps:
			if s.get('repgoal') and s.get('q') in here:
				own = steps[self.at[s['q']]['accept'] - 1].get('rep')
				if not own or own[0] != s['repgoal'][0] or own[1] < s['repgoal'][1]:
					stand.setdefault(s['repgoal'][0], []).append((s['repgoal'][1], s['q']))
		self.waits = {}                 # quest -> [the quests of which each (or any one) comes first]
		for q in here:
			a = steps[self.at[q]['accept'] - 1]
			pre = [p for p in a.get('pre') or [] if p in here and p != q]
			sets = [pre] if a.get('preAny') and pre else [[p] for p in pre]
			rep = a.get('rep')
			if rep:
				by = [x for pts, x in stand.get(rep[0], ()) if pts >= rep[1] and x != q]
				if by:
					sets.append(by)
			if sets:
				self.waits[q] = sets

	def floor(self, q):
		"""The lowest level the pickup may stand at."""
		s = self.steps[self.at[q]['accept'] - 1]
		high = (s.get('ql') or 0) - Q.REACH - Q.EARLY if (s.get('pace') or 1) == 1 else 0
		return max(s.get('min') or 1, high)

	def first(self, q, place):
		"""The place in the order after which q may be picked up (place: step number -> place)."""
		low = -1
		for ways in self.waits.get(q, ()):
			on = [place[self.at[p]['turnin']] for p in ways if self.at[p]['turnin'] in place]
			low = max(low, min(on) if on else -1)
		return low

	def broken(self, order):
		"""The quests picked up too soon, in the order they are walked."""
		place = {x: n for n, x in enumerate(order['o'])}
		out = []
		for q in self.here:
			n = place.get(self.at[q]['accept'])
			if n is None:                 # (a class's own errand the quicker paces leave out)
				continue
			if self.first(q, place) > n or order['lv'][n] < self.floor(q):
				out.append((n, q))
		return [q for _, q in sorted(out)]


def riding(walk, order, i, n):
	"""Extra yards that step i costs when it goes in at place n of an order it is not in."""
	def near(places):
		return next((order['o'][k] - 1 for k in places if order['o'][k] - 1 in walk.real), None)
	a, b, s = near(range(n - 1, -1, -1)), near(range(n, len(order['o']))), i - 1
	if not walk.steps[s].get('pos'):
		return 0
	return (walk.hop(a, s) if a is not None else 0) + (walk.hop(s, b) if b is not None else 0) - (walk.hop(a, b) if a is not None and b is not None else 0)


def carry(rules, walk, order, q, low, top):
	"""Quest q's steps moved so its pickup stands after place `low` and no later than `top` (places
	in the order), its work and hand-in after it. -> (order, extra yards) or None"""
	slot, cost = rules.at[q], 0
	place = {x: n for n, x in enumerate(order['o'])}
	mine = [slot['accept']] + sorted(slot['do'], key=place.get) + [slot['turnin']]
	keep = {x for x in order['o'][:low + 1]}
	last = order['o'][top] if top < len(order['o']) else None
	at = None                                   # the step of q's own just placed
	for i in mine:
		places_ = {x: n for n, x in enumerate(order['o'])}
		if at is not None and places_[i] > places_[at] and (last is None or places_[i] <= places_[last]):
			at = i
			continue                              # it already stands after the one before it
		rest = {'o': [x for x in order['o'] if x != i], 'lv': [l for x, l in zip(order['o'], order['lv']) if x != i]}
		lo = max([n + 1 for n, x in enumerate(rest['o']) if x in keep] or [0])
		if at is not None:
			lo = max(lo, rest['o'].index(at) + 1)
		hi = rest['o'].index(last) if last is not None and last in rest['o'] else len(rest['o'])
		best = None
		for n in range(lo, hi + 1):
			lv = rest['lv'][n - 1] if n else rest['lv'][0]
			if i == slot['accept'] and lv < rules.floor(q):
				continue
			if n > lo and not shown_at(walk.steps[rest['o'][n - 1] - 1], walk.pace):
				continue                            # (not among the notes a pace never shows, kept at the end)
			c = riding(walk, rest, i, n)
			if best is None or c < best[0] - 1:
				best = (c, n)
		if best is None:
			return None
		order, cost, at = moved(order, i, best[1]), cost + best[0], i
	return order, cost


def get_first(steps, order):
	"""[(use, get)]: a quest's step that uses a thing its own later step gets, by number, where the order has the
	use first (Meet at the Grave: the elixir is drunk in Tanaris and comes from Feralas)."""
	place = {x: n for n, x in enumerate(order['o'])}
	out = []
	for n, s in enumerate(steps, 1):
		if s['k'] == 'do' and s.get('work') == 'use' and s.get('q') and n in place:
			for m, t in enumerate(steps, 1):
				if t['k'] == 'do' and t.get('q') == s['q'] and t.get('items') and place.get(m, -1) > place[n]:
					thing = re.search(r': get \d+ (.+)$', t.get('text') or '')
					if thing and thing.group(1) in s['text']:
						out.append((n, m))
	return out


def use_after(steps, walk, order):
	"""Each of those uses moved behind the get, where it costs the least riding."""
	for use, get in get_first(steps, order):
		rest = {'o': [x for x in order['o'] if x != use], 'lv': [l for x, l in zip(order['o'], order['lv']) if x != use]}
		end = next((n for n, x in enumerate(rest['o']) if steps[x - 1]['k'] == 'turnin' and steps[x - 1].get('q') == steps[use - 1]['q']), len(rest['o']))
		spots = [n for n in range(rest['o'].index(get) + 1, end + 1) if n == end or shown_at(steps[rest['o'][n - 1] - 1], walk.pace)]
		order = moved(order, use, min(reversed(spots), key=lambda n: riding(walk, rest, use, n)))
	return order


def settle(j, key, pace):
	"""What the game asks, put right. -> (the quests that stood too soon, the ones still so, the order)"""
	r, order = j.routes[key], j.paces(key)[pace]
	rules = Rules(r['steps'], pace)
	first, tries = rules.broken(order), 0
	order = notes(r['steps'], order, pace)
	walk = F.Walk(r, pace, j.sizes)
	walk.real = set(walk.seq)
	seen = set()
	while tries < 80:
		bad = rules.broken(order)
		if not bad:
			break
		tries += 1
		q = bad[0]
		place = {x: n for n, x in enumerate(order['o'])}
		n, low = place[rules.at[q]['accept']], rules.first(q, place)
		ways = []
		got = carry(rules, walk, order, q, max(low, -1), len(order['o']))
		if got:
			ways.append((got[1], len(ways), got[0]))
		if low > n and order['lv'][n] >= rules.floor(q):     # or what it waits on comes up before it
			for sets in rules.waits[q]:
				sets = [p for p in sets if rules.at[p]['turnin'] in place]
				if sets and min(place[rules.at[p]['turnin']] for p in sets) == low:
					for p in sets:
						own = rules.first(p, place)
						if own < n:
							got = carry(rules, walk, order, p, own, n)
							if got and got[0]['o'].index(rules.at[p]['turnin']) < got[0]['o'].index(rules.at[q]['accept']):
								ways.append((got[1], len(ways), got[0]))
		ways = [w for w in ways if tuple(w[2]['o']) not in seen]
		if not ways:
			break
		order = min(ways, key=lambda w: w[:2])[2]
		seen.add(tuple(order['o']))
	return first, rules.broken(order), use_after(r['steps'], walk, order)


def levels(steps, order, own, pace):
	"""An order taken over from another pace, with the levels this pace has at each place of its own walk
	(Completionist gets further on the same ground)."""
	a = [l for x, l in zip(own['o'], own['lv']) if shown_at(steps[x - 1], pace)]
	b = [n for n, x in enumerate(order['o']) if shown_at(steps[x - 1], pace)]
	if len(a) != len(b):
		return order
	lv = list(order['lv'])
	for n, l in zip(b, sorted(a)):
		lv[n] = l
	return {'o': order['o'], 'lv': lv}


def shown_at(s, pace):
	only = s.get('only')
	if isinstance(only, list):             # keys 1, 2 and 3 read back as a list
		only = {n + 1: v for n, v in enumerate(only)}
	return not only or bool(only.get(pace))


def notes(steps, order, pace):
	"""A "nothing is open until level N" line this pace shows stands where that level begins (another
	pace's order keeps the ones it never shows at its end)."""
	pairs = list(zip(order['o'], order['lv']))
	top = 0
	for x, l in list(pairs):
		s = steps[x - 1]
		if s['k'] == 'note' and s.get('only') and shown_at(s, pace) and l < top:
			pairs.remove((x, l))
			n = next((n for n, (_, m) in enumerate(pairs) if m >= (s.get('lv') or l)), len(pairs))
			pairs.insert(n, (x, s.get('lv') or l))
		top = max(top, l)
	return {'o': [x for x, _ in pairs], 'lv': [l for _, l in pairs]}


def places(steps, o, i):
	"""Where step i may stand in the order: after its quest's earlier steps and before its later ones."""
	q, at = steps[i - 1].get('q'), o.index(i)
	mine = [n for n, x in enumerate(o) if steps[x - 1].get('q') == q]
	k = mine.index(at)
	lo = mine[k - 1] + 1 if k else 0
	hi = mine[k + 1] - 1 if k + 1 < len(mine) else len(o) - 1
	need = set(steps[i - 1].get('pre') or [])
	if steps[i - 1]['k'] == 'accept':      # never before what it needs is handed in, where this order hands it in
		for n, x in enumerate(o):
			s = steps[x - 1]
			if s['k'] == 'turnin' and s.get('q') in need and n < at:
				lo = max(lo, n + 1)
	else:                                  # nor after a pickup that needs it
		for n, x in enumerate(o):
			s = steps[x - 1]
			if s['k'] == 'accept' and q in (s.get('pre') or []) and n > at:
				hi = min(hi, n - 1)
	return range(lo, hi + 1)


def mend(j, key, pace):
	"""-> (row before, row after, the order or None)"""
	r, all_ = j.routes[key], j.paces(key)
	was, rules = r.get('paces'), Rules(j.routes[key]['steps'], pace)

	def put(orders):
		r['paces'] = orders
		return j.look(key, pace)
	first = put(all_)
	best, order = first, all_[pace]
	starts = [(first, all_[pace])]
	for p in (1, 2, 3):
		if p != pace and all_[p]['o'] != all_[pace]['o']:
			other = levels(r['steps'], notes(r['steps'], all_[p], pace), all_[pace], pace)
			if len(rules.broken(other)) <= len(rules.broken(all_[pace])):
				starts.append((put(all_ | {pace: other}), other))
	for row, o in starts:
		for _ in range(TRIES):
			if not row['fails']:
				break
			top = None
			blocks = [[i] for i in offenders(j, key, row)]
			for _, _, _, ts in row['backtracks']:        # one visit's pickups move together too
				one = [i for i in o['o'] if r['steps'][i - 1].get('text') in ts]
				if len(one) > 1 and all(r['steps'][i - 1]['k'] == 'accept' for i in one):
					blocks.append(one)
			for one in blocks:
				for n in places(r['steps'], o['o'], one[0]):
					if n == o['o'].index(one[0]):
						continue
					got = moved(o, one[0], n)
					for a, b in zip(one, one[1:]):       # the rest right behind the first
						got = moved(got, b, [x for x in got['o'] if x != b].index(a) + 1)
					if len(rules.broken(got)) > len(rules.broken(o)):
						continue
					new = put(all_ | {pace: got})
					if top is None or score(new) < score(top[0]):
						top = (new, got)
			if not top or score(top[0]) >= score(row):
				break
			row, o = top
		if score(row) < score(best):
			best, order = row, o
	r['paces'] = all_ | {pace: order} if best is not first else was
	return first, best, order if best is not first else None


def lone(j, key, pace, order=None):
	"""[(yards saved, step, place)]: a pickup or hand-in FAR yards out of the way by itself, with a place in this
	order that costs FAR_SAVES less, the most to save first. flow.py lets these pass: a walk may have one."""
	r, order = j.routes[key], order or j.paces(key)[pace]
	walk, rules = F.Walk(r, pace, j.sizes), Rules(r['steps'], pace)
	walk.real = set(walk.seq)
	out = []
	for n, i in enumerate(order['o']):
		if i - 1 not in walk.real or r['steps'][i - 1]['k'] not in ('accept', 'turnin'):
			continue
		rest = {'o': [x for x in order['o'] if x != i], 'lv': []}
		now = riding(walk, rest, i, n)
		if now < FAR:
			continue
		cost, at = min((riding(walk, rest, i, m), m) for m in places(r['steps'], order['o'], i))
		if now - cost > FAR_SAVES and len(rules.broken(moved(order, i, at))) <= len(rules.broken(order)):
			out.append((now - cost, i, at))
	return sorted(out, reverse=True)


def gather(j, key, pace, known=()):
	"""Those steps moved to where the walk passes anyway, as long as the walk gets no other fault and shorter.
	known: [(kind, quest)] to leave alone. -> (row before, row after, the order or None, [step])"""
	r, all_ = j.routes[key], j.paces(key)
	was, order, done, no = r.get('paces'), all_[pace], [], set()
	first = row = j.look(key, pace)
	while True:
		for _, i, at in lone(j, key, pace, order):
			s = r['steps'][i - 1]
			if (s['k'], s.get('q')) in known or i in no:
				continue
			got = moved(order, i, at)
			r['paces'] = all_ | {pace: got}
			new = j.look(key, pace)
			no.add(i)                  # one try each: no step wanders back and forth
			if score(new)[:4] <= score(row)[:4] and new['yards'] < row['yards']:
				row, order = new, got
				done.append(i)
				break
		else:
			break
	r['paces'] = all_ | {pace: order} if done else was
	return first, row, order if done else None, done


def write(key, file, orders):
	fn = os.path.join(L.DATA, file)
	with open(fn, encoding='utf-8', newline='') as fh:
		src = fh.read()
	at = src.index(f'NR.routes["{key}"] = ')
	end = src.find('\nNR.routes["', at + 1)
	end = len(src) if end < 0 else end
	body = src[at:end]
	for pace, order in sorted(orders.items()):
		new = '[%d] = { o = {%s}, lv = {%s} }' % (pace, ','.join(map(str, order['o'])), ','.join(map(str, order['lv'])))
		body, n = re.subn(r'\[%d\] = \{ o = \{[\d,]*\}, lv = \{[\d,.]*\} \}' % pace, lambda m: new, body)
		if not n:
			body, n = re.subn(r'(\[2\] = \{ o = \{[\d,]*\}, lv = \{[\d,.]*\} \})', lambda m: m.group(1) + ', ' + new, body)
		assert n == 1, (key, pace, n)
	with open(fn, 'w', encoding='utf-8', newline='') as fh:
		fh.write(src[:at] + body + src[end:])


def main():
	ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
	ap.add_argument('--write', action='store_true')
	ap.add_argument("--rules", action="store_true", help="only what the game asks (skip the walk)")
	ap.add_argument('--far', action='store_true', help='only the lone far trips')
	ap.add_argument('--only', metavar='KEY', nargs='+', help='with --far: only these routes')
	ap.add_argument('--against', metavar='DIR', help='with --far: leave the ones a checkout of the older routes has too')
	a = ap.parse_args()
	j = Judge()
	if a.far:
		old = None
		if a.against:
			here, L.DATA = L.DATA, L.routes_in(os.path.abspath(a.against))
			old, L.DATA = Judge(L.load_routes()), here
		for key in sorted(a.only or j.routes):
			for pace in sorted(j.paces(key)):
				theirs = old.routes[key]['steps'] if old and key in old.routes else ()
				known = {(theirs[i - 1]['k'], theirs[i - 1].get('q')) for _, i, _ in lone(old, key, pace)} if theirs else ()
				first, row, order, done = gather(j, key, pace, known)
				if done:
					names = ', '.join(j.routes[key]['steps'][i - 1]['text'] for i in done)
					print(f"{key} {L.PACE_NAME[pace]}: {first['yards'] / 1000:.1f} -> {row['yards'] / 1000:.1f} km: {names}")
					if a.write:
						write(key, j.routes[key]['file'], {pace: order})
		return 0
	for key in sorted(j.routes):
		p = j.routes[key].get('paces') or {}
		for pace in sorted(p if isinstance(p, dict) else range(1, len(p) + 1)) + ([3] if 3 not in p or isinstance(p, list) else []):
			first, left_, order = settle(j, key, pace)
			if order['o'] == j.paces(key)[pace]['o'] or not order:
				if left_:
					print(f'{key} {L.PACE_NAME[pace]}: still too soon: {left_}')
				continue
			print(f"{key} {L.PACE_NAME[pace]}: too soon {first} -> {left_ or 'none'}")
			j.routes[key]['paces'] = j.paces(key) | {pace: order}
			if a.write:
				write(key, j.routes[key]['file'], {pace: order})
	if a.rules:
		return 0
	bad = [(r['key'], r['pace']) for r in F.analyse(j.routes, j.quests, j.sizes, j.rules) if r['fails']]
	left = 0
	for key, pace in bad:
		first, best, order = mend(j, key, pace)
		print(f"{key} {L.PACE_NAME[pace]}: {', '.join(first['fails'])} -> {', '.join(best['fails']) or 'clean'}, "
		      f"{first['yards'] / 1000:.1f} -> {best['yards'] / 1000:.1f} km")
		left += bool(best['fails'])
		if a.write and order:
			write(key, j.routes[key]['file'], {pace: order})
	return 1 if left else 0


if __name__ == '__main__':
	sys.exit(main())
