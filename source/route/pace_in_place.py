"""pace_in_place.py: weigh the quests of the shipped routes again when the quest facts change,
without planning a route again.

  python route/pace_in_place.py --against DIR            # say what would change
  python route/pace_in_place.py --against DIR --write    # and write it into the route files
  python route/pace_in_place.py --write --repair         # bring back what a dry level needs

A route's steps are known by their number (a player's saves hold it), so a route that ships is not
planned again for new facts: its steps are corrected where they stand. What a quest pays, and so
which pace leaves it out (route/pace.py), is one of those facts.

  * every pickup's `w` (its XP, kills and seconds of work) is written from the facts as they are now;
  * DIR is a checkout with the facts and the routes from before (a git worktree). A pickup keeps the pace it has
    there, hand choices and all, unless the same steps weigh in differently on the new facts, on a route whose XP
    really moved (MOVED, a guess that became a number included). Then one that pays better than we thought comes
    back to its quicker pace. One that pays worse leaves its pace only above level DEEP: hiding a quest people have
    seen all along, or a starting zone's whole story with it, is for a new plan of that zone to decide;
  * --repair runs route/pace_repair.py's own rounds (and route/chains.py's cuts after them, until
    both are content), and only moves what they pick.

Speed's and Balanced's own orders hold every step already (a quest the pace leaves out waits there,
hidden), so they stay as they are.

(forever-db had read the gold a level 60 gets as XP, up to ten times too much from level 51
up. The paces of those zones were weighed on it, and the ledger saw no dry level where there were some.)
"""
import argparse
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_route as B   # noqa: E402
import ledger as L   # noqa: E402
import pace as P   # noqa: E402

W = re.compile(r', w = \d+(?=[, ])')
TAGS = re.compile(r', (?:pace = \d|cut = "(?:[^"\\]|\\.)*"|cutby = \d+)(?=[, ])')
ROW = re.compile(r'^\t\{ k = "accept", q = (\d+),[^\n]* \},$', re.M)
ROUNDS = 8
CRAFTERS = {164: 'blacksmiths', 165: 'leatherworkers', 171: 'alchemists', 182: 'herbalists', 185: 'cooks', 186: 'miners',
            197: 'tailors', 202: 'engineers', 333: 'enchanters', 393: 'skinners'}
MOVED = 0.12     # a quest's XP is another number, not another rounding
DEEP = 50        # above this level forever-db's XP was up to ten times too high: those quests go either way


def home():
	"""{route key: (zone key, start key)}"""
	return {f'{zk}-{race}': (zk, race) for zk, z in B.ZONES.items() for race in z['starts']}


def weigh(db, key, route):
	"""-> {quest: {'worth', 'pace', 'cut', 'cutby'}} for the steps as they ship."""
	zk, race = home()[key]
	zone = B.ZONES[zk]
	st = zone['starts'][race]
	db.side = st.get('faction', zone['faction'])
	fkey = st.get('fixes', zk)
	fx = dict(B.load_fixes(fkey), repair=B.load_repair(fkey), chain=B.load_chain_cuts(fkey))
	# (a class's or a race's own errand beside the road is no pace's to leave out: the planner puts them
	# in after it has weighed the road)
	steps = [{'kind': s['k'], 'quest': s.get('q'), 'pos': s.get('pos'), 'level': s.get('lv') or 1}
	         for s in route['steps'] if (not s.get('q') or s['q'] in db.quests) and not L.extra(s)]
	here = {s['quest'] for s in steps if s['quest']}
	fx['pace'] = {q: v for q, v in (fx.get('pace') or {}).items() if int(q) in here}
	out = B.mark_pace(db, B.zone_for(zone, st), steps, fx)[0]
	# one only a crafter is given: no pace sends you there, and it is guided once it is in your log
	# (build_route.py leaves such a quest out; a row that ships stays, see above)
	kept = B.load_fixes(fkey).get('add') or {}
	for q, p in out.items():
		if (db.quests[q].get('skill') or {}).get('id') in CRAFTERS:
			p.update(pace=B.ELSEWHERE, cut=f"only for {CRAFTERS[db.quests[q]['skill']['id']]}", cutby=None)
		if db.quests[q].get('instance') and str(q) not in kept and p.get('pace') != B.ELSEWHERE:
			p.update(pace=B.ELSEWHERE, cut='done inside a dungeon', cutby=None)     # its dungeon's page has it
		if db.gone(q):                          # a later phase's (the war effort, Naxxramas): nobody gives it today
			p.update(pace=B.ELSEWHERE, cut='not in the game yet', cutby=None)
	return out


def tag(p):
	return (p.get('pace') or 1, p.get('cut'), p.get('cutby'))


def tag_text(pace, cut, by):
	if pace <= 1:
		return ''
	return f', pace = {pace}, cut = {B.lua_str(cut)}' + (f', cutby = {by}' if by else '')


def rewrite(key, file, worth=None, tags=None):
	"""Write w and the pace of this route's pickups. worth: {quest: (xp, kills, seconds)};
	tags: {quest: (pace, cut, cutby)}. -> [quest] whose pace changed"""
	fn = os.path.join(L.DATA, file)
	with open(fn, encoding='utf-8', newline='') as fh:
		src = fh.read()
	at = src.index(f'NR.routes["{key}"] = ')
	end = src.find('\nNR.routes["', at + 1)
	end = len(src) if end < 0 else end
	changed = []

	def row(m):
		line, q = m.group(0), int(m.group(1))
		if worth and q in worth and W.search(line):
			a, b, c = worth[q]
			line = W.sub(f', w = {a * 10 ** 8 + b * 10 ** 5 + c}', line, count=1)
		if tags and q in tags and ', pace = 4, cut = "picked up in ' not in line:      # (that one's other row, in another zone, is the pickup)
			new = tag_text(*tags[q])
			if ''.join(TAGS.findall(line)) != new:
				changed.append(q)
				line = TAGS.sub('', line)[:-len(' },')] + new + ' },'
		return line
	new = src[:at] + ROW.sub(row, src[at:end]) + src[end:]
	if new != src:
		with open(fn, 'w', encoding='utf-8', newline='') as fh:
			fh.write(new)
	return changed


def against(old_root):
	"""{route key: {quest: new tag}}: where the facts of old_root and ours weigh the same steps differently."""
	ours, theirs = B.Db(), B.Db()
	with open(os.path.join(old_root, 'questdb', 'data', 'quests.json'), encoding='utf-8') as fh:
		theirs.quests = {int(k): v for k, v in json.load(fh).items()}
	here, L.DATA = L.DATA, L.routes_in(old_root)
	before, L.DATA = L.load_routes(), here
	worth, tags = {}, {}

	def pays(db, q):
		rec = db.quests.get(q) or ours.quests[q]
		return rec.get('xp') or P.reward(rec.get('level') or 1)
	for key, route in L.load_routes().items():
		new, old = weigh(ours, key, route), weigh(theirs, key, route)
		had = {s['q']: (s.get('pace') or 1, s.get('cut'), s.get('cutby')) for s in (before.get(key) or {'steps': ()})['steps'] if s['k'] == 'accept' and s.get('q')}
		moved = any(abs(pays(ours, q) / pays(theirs, q) - 1) > MOVED for q in new)
		worth[key] = {q: p['worth'] for q, p in new.items()}
		tags[key] = out = {s['q']: (B.ELSEWHERE, 'not in the game yet', None) if ours.gone(s['q']) else (1, None, None)
		                   for s in route['steps'] if s['k'] == 'accept' and s.get('q') and L.extra(s)}
		for q, p in new.items():
			now, was = tag(p), had.get(q)
			out[q] = now
			if was and now[0] != B.ELSEWHERE and was[0] != B.ELSEWHERE:
				shifted = moved and q in old and now[0] != tag(old[q])[0] and not ours.quests[q].get('set_aside')
				if not shifted or now[0] >= was[0] and (ours.quests[q].get('level') or 0) <= DEEP:
					out[q] = was
	return worth, tags


def main():
	ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
	ap.add_argument('--against', metavar='DIR')
	ap.add_argument('--write', action='store_true')
	ap.add_argument('--repair', action='store_true')
	a = ap.parse_args()
	files = {k: r['file'] for k, r in L.load_routes().items()}
	if a.against:
		worth, tags = against(os.path.abspath(a.against))
		routes = L.load_routes()
		for key in sorted(files):
			now = {s['q']: s.get('pace') or 1 for s in routes[key]['steps'] if s['k'] == 'accept' and s.get('q')}
			new = {q: t for q, t in tags[key].items() if t[0] != now[q] and now[q] != B.ELSEWHERE}
			if new:
				print(f"{key}: " + ', '.join(f'{q} to {L.PACE_NAME.get(t[0], t[1])}' for q, t in sorted(new.items())))
			if a.write:
				rewrite(key, files[key], worth[key], tags[key])
	if a.write and a.repair:
		import pace_repair as R
		put_repairs(files)          # what is written down already, before looking for more
		R.build = lambda: put_repairs(files)
		for _ in range(ROUNDS):
			sys.argv = sys.argv[:1]
			R.main()
			if not put_chain_cuts(files):
				return 0
		print('still not settled: look at route/chains.py --check')
		return 1
	return 0


def put_repairs(files):
	"""What route/pace_repair.json brings back, on the pickups as they stand."""
	import pace_repair as R
	rep, names = R.load(), R.fix_keys()
	for key, route in L.load_routes().items():
		want = {int(q): int(p) for q, p in (rep.get(names[key]) or {}).items()}
		now = {s['q']: s for s in route['steps'] if s['k'] == 'accept' and s.get('q')}
		rewrite(key, files[key], None, {
			q: (p, now[q].get('cut') or 'opens another quest', now[q].get('cutby'))
			for q, p in want.items() if q in now and q not in R.HELD and p < (now[q].get('pace') or 1) < B.ELSEWHERE})


def put_chain_cuts(files):
	"""route/chains.py's cuts (a way in that another route hides at a pace), on the pickups as they
	stand, and what follows them on the same route. -> how many"""
	import chains as C
	import pace_repair as R
	quests, names = L.Quests(), R.fix_keys()
	total = 0
	for _ in range(ROUNDS):
		found = C.cuts(L.load_routes(), quests)
		n = sum(len(v) for v in found.values())
		if not n:
			return total
		total += n
		print(f'{n} pickups shown at a pace that hides their way in')
		data, _changed = C.merge(found, names)
		C.save(data)
		for key, qs in found.items():
			rewrite(key, files[key], None, {
				q: (p, f"follows {(quests.q.get(by) or {}).get('name') or by}", by) for q, (p, by) in qs.items()})
	return total


if __name__ == '__main__':
	sys.exit(main())
