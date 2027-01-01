"""Work out how pfQuest's zone coordinates map onto Forever's uiMap coordinates.

pfQuest stores positions per AreaTable zone id (Durotar = 14); the Forever
client and AllTheThings use uiMap ids (Durotar = 1411). Some Forever zones also
redrew their maps (Redridge's map grew to the west, for example), so the same
spot can have different numbers.

We learn both from the data itself: every NPC or quest giver that both sources
place gives one pair of positions. For each pfQuest zone we pick the uiMap most
pairs agree on, then fit x' = ax*x + bx and y' = ay*y + by on the pairs. The fit
is robust (RANSAC: try fits from random pairs, keep the one most points agree with
within 1 map unit, refit on those), so npcs that moved don't drag it. The fit, its
error and how many npcs agree are kept in the output so anyone can check it.
"""
import collections
import statistics


def _pairs(pf, att):
	"""Yield (npc_or_object_tag, pf_positions, att_positions)."""
	for nid, a in att['npcs'].items():
		p = pf['npcs'].get(nid)
		if p and p['pos'] and a['pos']:
			yield f'npc:{nid}', p['pos'], a['pos']
	for oid, a in att['objects'].items():
		p = pf['objects'].get(oid)
		if p and p['pos'] and a['pos']:
			yield f'object:{oid}', p['pos'], a['pos']
	for q in att['quests'].values():
		if len(q['givers']) != 1 or not q['giver_pos']:
			continue
		kind, i = q['givers'][0].split(':')
		p = (pf['npcs'] if kind == 'npc' else pf['objects']).get(int(i))
		if p and p['pos']:
			yield q['givers'][0], p['pos'], q['giver_pos']


def _fit(xs, ys):
	"""least squares y = a*x + b"""
	n = len(xs)
	mx, my = sum(xs) / n, sum(ys) / n
	vx = sum((x - mx) ** 2 for x in xs)
	if vx < 1e-9:
		return 1.0, my - mx
	a = sum((x - mx) * (y - my) for x, y in zip(xs, ys)) / vx
	return a, my - a * mx


def _ransac(s, tol=1.0, tries=400):
	"""Robust per-axis scale+shift: try transforms from random pairs of samples,
	keep the one most samples agree with (within tol map units), refit on those."""
	import random
	rnd = random.Random(1)  # fixed seed: same data, same answer
	best = (1.0, 0.0, 1.0, 0.0)
	best_inl = [t for t in s if abs(t[2] - t[0]) < tol and abs(t[3] - t[1]) < tol]
	cands = [(1.0, statistics.median(t[2] - t[0] for t in s), 1.0, statistics.median(t[3] - t[1] for t in s))]
	for _ in range(tries if len(s) > 2 else 0):
		a, b = rnd.sample(s, 2)
		if abs(a[0] - b[0]) < 3 or abs(a[1] - b[1]) < 3:
			continue
		sx = (a[2] - b[2]) / (a[0] - b[0]); sy = (a[3] - b[3]) / (a[1] - b[1])
		if not (0.5 < sx < 2 and 0.5 < sy < 2):
			continue
		cands.append((sx, a[2] - sx * a[0], sy, a[3] - sy * a[1]))
	for c in cands:
		inl = [t for t in s if abs(c[0] * t[0] + c[1] - t[2]) < tol and abs(c[2] * t[1] + c[3] - t[3]) < tol]
		if len(inl) > len(best_inl):
			best, best_inl = c, inl
	if len(best_inl) >= 8:
		axa, axb = _fit([t[0] for t in best_inl], [t[2] for t in best_inl])
		aya, ayb = _fit([t[1] for t in best_inl], [t[3] for t in best_inl])
		return axa, axb, aya, ayb, best_inl
	return best + (best_inl,)


def _truth_pairs(pf, truth):
	"""Pairs against spots known to be in Forever's own frame (seen in game, or forever-db's):
	only things that stand in one place in both, so a pair is the same spot twice."""
	for coll, k in (('npcs', 'npc'), ('objects', 'object')):
		for i, tpos in (truth.get(coll) or {}).items():
			p = pf[coll].get(i)
			if p and p['pos'] and tpos and len(p['pos']) <= 2 and len(tpos) <= 2:
				yield f'{k}:{i}', p['pos'], tpos


def build(pf, att, truth=None, min_votes=5):
	"""`truth` = {'npcs': {id: [[uiMap, x, y], ...]}, 'objects': {...}}: spots in Forever's own
	frame. Where a zone has 8 or more such pairs they alone make its fit: AllTheThings still
	carries old-frame spots in the zones Forever redrew (Mulgore, Eastern Plaguelands), and
	enough of them agree with pfQuest to win the vote for "nothing changed"."""
	votes = collections.defaultdict(collections.Counter)
	samples = collections.defaultdict(list)  # (zone, map) -> [(x,y,ax,ay)]
	true_samples = collections.defaultdict(list)
	seen = set()
	for tag, ppos, tpos in _truth_pairs(pf, truth or {}):
		pz = {z for z, _, _ in ppos}
		tm = {m for m, _, _ in tpos}
		if len(pz) == 1 and len(tm) == 1:
			z, m = next(iter(pz)), next(iter(tm))
			votes[z][m] += 1
			for _, x, y in ppos:
				best = min(tpos, key=lambda c: (c[1] - x) ** 2 + (c[2] - y) ** 2)
				true_samples[(z, m)].append((x, y, best[1], best[2]))
	for tag, ppos, apos in _pairs(pf, att):
		pz = {z for z, _, _ in ppos}
		am = {m for m, _, _ in apos}
		# only single-zone, single-map things vote on which map a zone is
		if len(pz) == 1 and len(am) == 1:
			z, m = next(iter(pz)), next(iter(am))
			key = (tag, z, m)
			if key in seen:
				continue
			seen.add(key)
			votes[z][m] += 1
			# a stationary thing: nearest pairs of its positions
			for _, x, y in ppos:
				best = min(apos, key=lambda c: (c[1] - x) ** 2 + (c[2] - y) ** 2)
				samples[(z, m)].append((x, y, best[1], best[2]))
	out = {}
	for z, c in votes.items():
		m, n = c.most_common(1)[0]
		if n < min_votes:
			continue
		s = samples[(z, m)]
		by_truth = len(true_samples[(z, m)]) >= 8
		if by_truth:
			s = true_samples[(z, m)]
		axa, axb, aya, ayb, inl = _ransac(s)
		# snap to identity when the fit is within noise of it
		if abs(axa - 1) < 0.01 and abs(axb) < 0.3 and abs(aya - 1) < 0.01 and abs(ayb) < 0.3:
			axa, axb, aya, ayb = 1.0, 0.0, 1.0, 0.0
		err = [((axa * x + axb - ax) ** 2 + (aya * y + ayb - ay) ** 2) ** .5 for x, y, ax, ay in inl] or [0]
		out[z] = {'map': m, 'votes': n, 'other_maps': dict(c.most_common()[1:3]),
		          'x': [round(axa, 4), round(axb, 3)], 'y': [round(aya, 4), round(ayb, 3)],
		          'pairs': len(s), 'inliers': len(inl), 'median_error': round(statistics.median(err), 2)}
		if by_truth:
			out[z]['fit_on'] = 'spots seen in game or in forever-db'
	return out


def convert(xw, zone, x, y):
	t = xw.get(zone)
	if not t:
		return None
	return [t['map'], round(t['x'][0] * x + t['x'][1], 1), round(t['y'][0] * y + t['y'][1], 1)]
