#!/usr/bin/env python3
"""Path simulation for the level-aware guide.


Every road at every pace is walked by characters who arrive on level, and 3, 5 and 7 levels
high, twice: the old way (every step as written) and the new way (the guide offers to leave
quests that pay under LOW of what they paid at their own level, and the character says yes).
The walk is the road's own places in world yards (flow.Walk); the work is each quest's own
seconds (`w` on its pickup, from pace.py); the XP is the game's rule at the level you are then
(pay(), the same arithmetic as Guide.lua G.pay; a test holds the two together).

A character who leaves quests earns less in this zone and moves on sooner. To compare like with
like, the XP the old way earned and the new way did not is earned afterwards in a zone that
fits, at this road's own on-level rate (the trip there is made either way). "Wins" means: the
same XP in less time.

	python3 route/level_sim.py                 the table
	python3 route/level_sim.py --sweep         try other thresholds
	python3 route/level_sim.py --report FILE   write the report
"""
import argparse
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import flow as F      # noqa: E402
import ledger as L    # noqa: E402

LOW = 0.75            # Guide.lua G.LOW
STOP_S = 15           # pace.py: talking to someone
MOVE_S = 0            # the trip to the next zone: both ways make it, sooner or later
OFFSETS = (0, 3, 5, 7)
CHAIN, CHAIN_BAR = 'sum', LOW


def grey_at(level):
	if level <= 5:
		return 0
	if level <= 39:
		return level - level // 10 - 5
	if level <= 59:
		return level - level // 5 - 1
	return level - 9


def fade(level):
	for top, v in ((7, 5), (9, 6), (11, 7), (15, 8), (19, 9), (29, 11), (39, 12), (44, 13), (49, 14), (54, 15)):
		if level <= top:
			return v
	return 16


def pay(a, level):
	"""-> (XP now, XP at the quest's own level), or None when the step carries no worth."""
	w, ql = a.get('w'), a.get('ql')
	if not (w and ql):
		return None
	d = level - ql
	cut = 1.0 if d <= 5 else {6: 0.8, 7: 0.6, 8: 0.4, 9: 0.2}.get(d, 0.1)
	each = 45 + 5 * ql
	kill = 0.0
	if ql > grey_at(level):
		kill = each * max(0.0, 1 - d / fade(level)) if d > 0 else each
	return w[0] * cut + w[1] * kill, w[0] + w[1] * each


def low(a, level, bar=LOW):
	if a.get('ql') and a['ql'] <= grey_at(level):
		return True
	p = pay(a, level)
	return p is not None and p[0] < bar * p[1]


def run(walk, start, bar):
	"""One character down one road. bar None: the old way. -> dict."""
	steps = walk.steps
	seq = walk.seq
	accepts = {steps[i]['q']: steps[i] for i in seq if steps[i]['k'] == 'accept' and steps[i].get('q')}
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

	def chain_low(q, level, seen):
		"""Low, and so is everything it opens: by each quest (CHAIN 'each'), or the chain's pay as
		one sum (CHAIN 'sum': three grey quests are not worth one green one at the end)."""
		a = accepts[q]
		if a.get('cls') or not low(a, level, bar):
			return False
		fam = family(q, {q})
		if any(accepts[k].get('cls') for k in fam):
			return False
		if CHAIN == 'each':
			return all(low(accepts[k], level, bar) for k in fam)
		now = full = 0.0
		for k in fam:
			p = pay(accepts[k], level)
			if p:
				now, full = now + p[0], full + p[1]
		return len(fam) == 1 or now < (bar if bar is not None else CHAIN_BAR) * full

	level, xp = start, 0
	secs = yards = total = 0.0
	done = grey = 0
	left, held, at = set(), set(), None
	for i in seq:
		s = steps[i]
		q = s.get('q')
		if q in left:
			continue
		if s['k'] == 'accept' and q and bar is not None and chain_low(q, level, {q}):
			left.add(q)
			continue
		if q and q in accepts and s['k'] != 'accept' and q not in held:
			continue                       # its pickup was not walked (another pace's quest)
		if at is not None:
			d = walk.hop(at, i)
			yards += d
			secs += d / (11.2 if level >= 40 else 7.0)
		at = i
		if s['k'] == 'accept' and q:
			held.add(q)
			secs += STOP_S
		elif s['k'] == 'turnin' and q in held:
			held.discard(q)
			a = accepts[q]
			p = pay(a, level)
			secs += STOP_S + (a.get('w') or (0, 0, 0))[2]
			if p:
				if low(a, level, LOW):
					grey += 1
				done += 1
				total += p[0]
				level, xp = L.level_up(level, xp, p[0])
	return {'xp': total, 'secs': secs, 'yards': yards, 'done': done, 'low': grey, 'left': len(left), 'end': level}


def table(bar=LOW, keys=None):
	routes = L.load_routes()
	sizes = F.map_sizes()
	rows = []
	for key in sorted(routes):
		if keys and key not in keys:
			continue
		r = routes[key]
		for pace in (1, 2, 3):
			w = F.Walk(r, pace, sizes)
			lo = int(w.road.span[0])
			base = run(w, lo, None)
			fit = base['xp'] / max(1.0, base['secs'])           # XP a second, on level, on this road
			for off in OFFSETS:
				start = min(60, lo + off)
				old, new = run(w, start, None), run(w, start, bar)
				owed = max(0.0, old['xp'] - new['xp'])
				same = new['secs'] + (MOVE_S + owed / fit if owed > 0 and fit > 0 else 0)
				rows.append({'key': key, 'name': r['name'], 'pace': pace, 'off': off, 'start': start, 'old': old, 'new': new,
				             'old_rate': old['xp'] / max(1.0, old['secs']) * 3600, 'new_rate': old['xp'] / max(1.0, same) * 3600,
				             'saved': old['secs'] - same})
	return rows


def summary(rows):
	out = []
	for off in OFFSETS:
		rs = [r for r in rows if r['off'] == off]
		hit = [r for r in rs if r['new']['left']]
		t_old = sum(r['old']['secs'] for r in rs)
		saved = sum(r['saved'] for r in rs)
		out.append({'off': off, 'runs': len(rs), 'changed': len(hit), 'wins': sum(1 for r in hit if r['saved'] > 0),
		            'loses': sum(1 for r in hit if r['saved'] < 0), 'low_old': sum(r['old']['low'] for r in rs),
		            'low_new': sum(r['new']['low'] for r in rs), 'left': sum(r['new']['left'] for r in rs),
		            'hours_old': t_old / 3600, 'hours_saved': saved / 3600, 'gain': saved / max(1.0, t_old - saved),
		            'worst': min(hit, key=lambda r: r['saved']) if hit else None})
	return out


def show(rows):
	print('arrive   runs changed  wins loses  low quests done (old -> new)  hours old  saved   faster')
	for s in summary(rows):
		print(f"+{s['off']:<7d} {s['runs']:4d} {s['changed']:7d} {s['wins']:5d} {s['loses']:5d}   {s['low_old']:6d} -> {s['low_new']:<6d}"
		      f"           {s['hours_old']:8.0f} {s['hours_saved']:6.1f}   {s['gain'] * 100:5.1f}%")
		w = s['worst']
		if w and w['saved'] < 0:
			print(f"         worst: {w['name']} {L.PACE_NAME[w['pace']]} {w['saved'] / 60:.1f} min")


def report(path, rows, version):
	lines = [f'# Level-aware guide: path simulation ({version})', '',
	         'Every road at every pace, walked by characters who arrive on level and 3, 5 and 7 levels high.',
	         'Old: every step as written. New: the guide offers to leave quests that pay under half of what',
	         'they paid at their own level, and the character says yes. The XP not earned here is earned in a',
	         'zone that fits, at this road\'s own on-level rate.', '',
	         '| Arrive | Runs | Changed | New wins | New loses | Low quests done, old | new | Hours, old | Hours saved | Faster |',
	         '|---|---|---|---|---|---|---|---|---|---|']
	for s in summary(rows):
		lines.append(f"| +{s['off']} | {s['runs']} | {s['changed']} | {s['wins']} | {s['loses']} | {s['low_old']} | {s['low_new']} | "
		             f"{s['hours_old']:.0f} | {s['hours_saved']:.1f} | {s['gain'] * 100:.1f}% |")
	lines += ['', '## Every run the new way changes', '', '| Road | Pace | Arrive | Quests left | Old XP/h | New XP/h | Minutes saved |', '|---|---|---|---|---|---|---|']
	for r in rows:
		if r['new']['left']:
			lines.append(f"| {r['name']} ({r['key']}) | {L.PACE_NAME[r['pace']]} | {r['start']} (+{r['off']}) | {r['new']['left']} | "
			             f"{r['old_rate']:.0f} | {r['new_rate']:.0f} | {r['saved'] / 60:.1f} |")
	with open(path, 'w', encoding='utf-8') as fh:
		fh.write('\n'.join(lines) + '\n')


def main():
	ap = argparse.ArgumentParser()
	ap.add_argument('--sweep', action='store_true')
	ap.add_argument('--report')
	ap.add_argument('--version', default='dev')
	ap.add_argument('keys', nargs='*')
	a = ap.parse_args()
	if a.sweep:
		for bar in (0.3, 0.4, 0.5, 0.6, 0.7, 0.8):
			print(f'\nLOW = {bar}')
			show(table(bar, a.keys))
		return
	rows = table(LOW, a.keys)
	show(rows)
	if a.report:
		report(a.report, rows, a.version)
	bad = [r for r in rows if r['off'] == 0 and r['new']['left'] and r['saved'] < 0]
	return 1 if math.isnan(sum(r['saved'] for r in rows)) or bad else 0


if __name__ == '__main__':
	sys.exit(main())
