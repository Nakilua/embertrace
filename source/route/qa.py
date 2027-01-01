"""qa.py: check every route we ship against the quest database.

  python route/qa.py            # all routes, a summary and the findings
  python route/qa.py -v         # every finding
  python route/qa.py desolace   # one route file (matches the Route_<name>.lua file name)
  python route/qa.py --pace     # what Speed and Balanced leave out of each route, and why

Reads the route files the addon loads (addon/NakisEmber_Routes/Route_*.lua) and questdb/data.
It finds things a player would hit as "the guide says X but the game says no":

  ERROR  the guide asks for something the game will refuse
    order       a quest is accepted before a quest it needs is handed in
    level       accepted below the quest's minimum level
    race        the quest is closed to the route's race
    class       the quest is closed to some classes (shown, the route is class-blind)
    skill       needs a profession skill
    missing     a step is missing (hand-in without a pickup, pickup without a hand-in)
    sequence    the steps of one quest are out of order
    rep         needs reputation (the addon passes over it until your rep is high enough)
    exclusive   two quests that exclude each other are both in the route
    gate        a quest it needs from outside the route is closed to the race, a class or a skill
    cycle       the quest's prerequisites loop back to it, so it never opens
    levels      a step is planned at a lower level than the road has already reached
    span        a step far below the zone's own levels (it would stretch the zone's span in the picker)
  WARN   the guide may mislead
    giver       the pickup is an item or object, not a person, and the route has no spot for it
    turnin-npc  the hand-in names a different person than the data's
    turnin-where the hand-in sits far from where the data puts the taker
    guess       a step the data could not confirm
    outside     needs a quest from another zone, so the route cannot start it
    items       the hand-in needs items (turn_in_items) that no objective or "get" step counts
    repspot     a reputation goal shown as a place to go instead of a counter
    nolevel     the data has no level for the quest; the addon learns it in game
    sameName    several quests share a name (the card says which part)
  and, for the whole set, the route-flow gate (route/flow.py: Road to 1.0, section 3): every
  road at every pace without a wild "while you're here" detour, an unplanned return, too much
  walking between hubs, a stranded quest or an emptied hub. A failing road-pace is an ERROR
  (flow); `--no-flow` skips it.
"""
import json
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
DATA = os.path.join(ROOT, 'questdb', 'data')
ROUTES = os.path.join(ROOT, 'addon', 'NakisEmber_Routes')

RACE_ID = {'orc': 2, 'troll': 8, 'scourge': 5, 'tauren': 6, 'horde': None,
           'human': 1, 'dwarf': 3, 'nightelf': 4, 'gnome': 7, 'alliance': None}
REP_LINE = re.compile(r':\s*(Hated|Hostile|Unfriendly|Neutral|Friendly|Honored|Revered|Exalted)\s*/\s*\w+\s')
FAR = 12.0     # map units between a hand-in and where the data puts the taker


def load(name):
	with open(os.path.join(DATA, name), encoding='utf-8') as fh:
		raw = json.load(fh)
	return {int(k): v for k, v in raw.items()} if isinstance(raw, dict) else {x['id']: x for x in raw}


STEP = re.compile(r'^\s*\{\s*k = "(\w+)"(.*)\},\s*$')
HEAD = re.compile(r'NR\.routes\["([^"]+)"\] = \{ zone = (\d+), name = "([^"]+)", faction = "(\w)"(?:, race = "(\w+)")?')


def table(s, key):
	m = re.search(r'\b' + key + r' = \{([^}]*)\}', s)
	return [float(x) for x in m.group(1).replace('nil', '').split(',') if x.strip()] if m else None


def parse(path):
	"""-> list of routes: { key, zone, name, steps = [ {k, q, pos, lv, text, guess, ...} ] }"""
	routes = []
	with open(path, encoding='utf-8') as fh:
		for line in fh:
			h = HEAD.search(line)
			if h:
				routes.append({'key': h.group(1), 'zone': int(h.group(2)), 'name': h.group(3), 'faction': h.group(4),
				               'race': h.group(5), 'steps': []})
				continue
			if routes and line.startswith('}') and 'paces = ' in line:
				for p, o, lv in re.findall(r'\[(\d)\] = \{ o = \{([^}]*)\}, lv = \{([^}]*)\} \}', line):
					routes[-1].setdefault('paces', {})[int(p)] = ([int(x) for x in o.split(',')], [int(x) for x in lv.split(',')])
				continue
			m = STEP.match(line)
			if not m or not routes:
				continue
			rest = m.group(2)
			s = {'k': m.group(1), 'raw': rest}
			q = re.search(r'\bq = (\d+)', rest)
			s['q'] = int(q.group(1)) if q else None
			s['pos'] = table(rest, 'pos')
			lv = re.search(r'\blv = (\d+)', rest)
			s['lv'] = int(lv.group(1)) if lv else None
			t = re.search(r'text = "((?:[^"\\]|\\.)*)"', rest)
			s['text'] = t.group(1) if t else ''
			s['guess'] = 'guess = true' in rest
			mn = re.search(r'\bmin = (\d+)', rest)
			s['min'] = int(mn.group(1)) if mn else None
			s['pre'] = [int(x) for x in table(rest, 'pre') or []]
			s['excl'] = [int(x) for x in table(rest, 'excl') or []]
			u = re.search(r'\buse = (\d+)', rest)
			s['use'] = int(u.group(1)) if u else None
			s['items'] = [int(x) for x in re.findall(r'\{(\d+),\d+\}', rest.split('items = {', 1)[1])] if 'items = {' in rest else []
			s['repgoal'] = 'repgoal = {' in rest
			s['made'] = 'made = true' in rest
			pc = re.search(r'\bpace = (\d)', rest)
			s['pace'] = int(pc.group(1)) if pc else 1
			c = re.search(r'cut = "((?:[^"\\]|\\.)*)"', rest)
			s['cut'] = c.group(1) if c else None
			cl = re.search(r'\bcls = \{([^}]*)\}', rest)
			s['cls'] = {int(x) for x in cl.group(1).split(',')} if cl else None
			s['opt'] = bool(re.search(r'\bopt = true', rest))
			on = re.search(r'\bonly = \{([^}]*)\}', rest)
			s['only'] = {int(x) for x in re.findall(r'\[(\d)\]', on.group(1))} if on else None
			routes[-1]['steps'].append(s)
	return routes


REACH = 4    # Guide.lua G.REACH
EARLY = 1    # Guide.lua G.EARLY

PACE_NAME = {1: 'speed', 2: 'balanced', 3: 'completionist'}


def views(route):
	"""The road each pace walks: Completionist the steps as written (unless the file gives it an order
	of its own), Speed and Balanced their own order with their own levels. -> [(pace, route view, quests that pace hides)]"""
	steps = route['steps']
	full = [x for x in steps if not x['only'] or 3 in x['only']]
	# quests picked up in another zone ride along at pace 4: shown only if in your log
	out = [(3, dict(route, steps=full), {x['q'] for x in full if x['k'] == 'accept' and x['pace'] > 3})]
	if 3 in (route.get('paces') or {}):
		out = []
	for p, (o, lv) in sorted((route.get('paces') or {}).items()):
		road = [dict(steps[i - 1], lv=l) for i, l in zip(o, lv)]
		road = [x for x in road if not x['only'] or p in x['only']]
		hidden = {x['q'] for x in road if x['k'] == 'accept' and x['pace'] > p}
		hidden |= {x['q'] for x in road if x['q'] and x['cut'] and x['cut'].startswith('follows ') and x['pace'] > p}
		out.append((p, dict(route, key=f"{route['key']} ({PACE_NAME[p]})", steps=road), hidden))
	return out


def names(db_tab, tags):
	out = []
	for t in tags or []:
		kind, i = t.split(':')
		rec = db_tab.get(kind, {}).get(int(i)) or {}
		out.append(rec.get('name') or t)
	return out


def chained(quests, a, b):
	"""True when one of the two quests needs the other first, however far down its chain."""
	def needs(x, y, seen):
		for p in quests.get(x, {}).get('pre') or []:
			if p == x:
				continue   # the data lists a few quests as their own prerequisite: no loop
			if p == y or (p not in seen and needs(p, y, seen | {p})):
				return True
		return False
	return needs(a, b, {a}) or needs(b, a, {b})


def either(quests, rec):
	"""Its prerequisites shut each other (one Call of Fire a race): you can only ever do one, so one is
	enough. The planner reads them the same way (build_route.py Db)."""
	pre = [p for p in rec.get('pre') or [] if p != rec.get('id')]
	return len(pre) > 1 and all(b in ((quests.get(a) or {}).get('exclusive') or []) or a in ((quests.get(b) or {}).get('exclusive') or [])
	                            for i, a in enumerate(pre) for b in pre[i + 1:])


def gated(quests, p, race_id, seen=None, classes=True):
	"""Why quest p (a prerequisite from outside the route), or something it needs first,
	is closed to this route's race, to some classes, or to anyone without a skill; else None."""
	seen = seen or set()
	if p in seen or p not in quests:
		return None
	seen.add(p)
	rec = quests[p]
	if rec.get('races') and race_id and race_id not in rec['races']:
		return f"{rec.get('name') or p} ({p}) is closed to this race"
	if rec.get('classes') and classes:
		return f"{rec.get('name') or p} ({p}) is only for classes {rec['classes']}"
	if rec.get('skill'):
		return f"{rec.get('name') or p} ({p}) needs a skill"
	need = rec.get('pre_required') or (1 if either(quests, rec) else len(rec.get('pre') or []))
	why = [gated(quests, x, race_id, seen, classes) for x in rec.get('pre') or [] if x != p]
	blocked = [w for w in why if w]
	if blocked and len(why) - len(blocked) < need:
		return blocked[0]
	return None


def check(route, quests, npcs, objects, items):
	"""-> list of (severity, kind, quest, message)"""
	out = []
	tab = {'npc': npcs, 'object': objects, 'item': items}
	steps = route['steps']
	at = {}      # q -> { 'accept': i, 'do': [i], 'turnin': i }
	for i, s in enumerate(steps):
		if s['q'] is None:
			continue
		slot = at.setdefault(s['q'], {'accept': None, 'do': [], 'turnin': None})
		if s['k'] == 'do':
			slot['do'].append(i)
		elif s['k'] in ('accept', 'turnin'):
			if slot[s['k']] is not None:
				out.append(('ERROR', 'sequence', s['q'], f"two {s['k']} steps ({quests.get(s['q'], {}).get('name')})"))
			slot[s['k']] = i
	race_id = RACE_ID.get(route['race'])

	def add(sev, kind, q, msg):
		out.append((sev, kind, q, f"{quests.get(q, {}).get('name') or q}: {msg}"))

	byname = {}
	for q in at:
		byname.setdefault(quests.get(q, {}).get('name'), []).append(q)
	for q, slot in at.items():
		rec = quests.get(q)
		if not rec:
			add('WARN', 'unknown', q, 'not in the quest database')
			continue
		a, t, dos = slot['accept'], slot['turnin'], slot['do']
		if a is None:
			add('ERROR', 'missing', q, 'a hand-in or objective with no pickup step')
		if t is None:
			add('ERROR', 'missing', q, 'no hand-in step')
		if a is not None and t is not None and a > t:
			add('ERROR', 'sequence', q, 'handed in before it is picked up')
		lvl = rec.get('level') or 0
		# the road may take a quest one level past the reach on the spot (build_route PICKUP_HERE):
		# the addon shows a pickup from one level short of where the road plans it (G.EARLY)
		if a is not None and steps[a]['lv'] and lvl > steps[a]['lv'] + REACH + EARLY and steps[a]['pace'] == 1:
			add('ERROR', 'reach', q, f"picked up at level {steps[a]['lv']}, but the addon holds a level {lvl} quest back until {lvl - REACH - EARLY}")
		for d in dos:
			if a is not None and d < a:
				add('ERROR', 'sequence', q, 'an objective comes before the pickup')
			if t is not None and d > t:
				add('ERROR', 'sequence', q, 'an objective comes after the hand-in')
		# prerequisites: each one in this route must be handed in before this quest is picked up
		pre = [p for p in rec.get('pre') or [] if p != q]
		need = rec.get('pre_required') or len(pre)
		# a quest picked up in another zone rides along hidden (pace 4): not one the route walks
		elsewhere = {s['q'] for s in steps if s['k'] == 'accept' and s['pace'] > 3}
		inroute = [p for p in pre if p in at and p not in elsewhere]
		if a is not None:
			late = [p for p in inroute if at[p]['turnin'] is not None and at[p]['turnin'] > a]
			# a quest that asks for one of several (pre_required) is open once enough are in
			ok = [p for p in pre if p in inroute and at[p]['turnin'] is not None and at[p]['turnin'] <= a]
			if late and len(ok) < min(need, len(inroute)):
				add('ERROR', 'order', q, 'picked up before it needs ' + ', '.join(quests[p].get('name') or str(p) for p in late) + ' is handed in')
			outside = [p for p in pre if p not in inroute]
			if outside and len(inroute) < need:
				blocked = [gated(quests, p, race_id, None, len(outside) == 1 and not steps[a].get('cls')) for p in outside]   # siblings split by class (Vile Familiars) are one door per class
				# same-name siblings are one quest in two versions (race, class): one open version is enough
				openNames = {quests[p].get('name') for p, w in zip(outside, blocked) if not w and p in quests} | {quests[p].get('name') for p in inroute if p in quests}   # ...or one this road walks
				blocked = [w for p, w in zip(outside, blocked) if w and not (p in quests and quests[p].get('name') in openNames)]
				if blocked and len(inroute) + len(outside) - len(blocked) < need:
					add('ERROR', 'gate', q, 'its chain starts with a quest this character cannot take: ' + blocked[0])
				add('WARN', 'outside', q, 'needs ' + ', '.join(f"{quests.get(p, {}).get('name') or p} ({p})" for p in outside) + ' from outside this route')
			lv = steps[a]['lv'] or 1
			if not rec.get('level'):
				add('WARN', 'nolevel', q, f"no quest level in the data (planned at {lv}); the addon learns it in game")
			if (rec.get('min_level') or 1) > lv:
				add('ERROR', 'level', q, f"needs level {rec['min_level']}, the route has you at {lv}")
			if rec.get('races') and race_id and race_id not in rec['races']:
				add('ERROR', 'race', q, f"closed to {route['race']}")
			if rec.get('classes') and not steps[a].get('cls'):   # a step tagged cls is shown to that class only
				add('WARN', 'class', q, f"only for classes {rec['classes']}")
			if rec.get('skill'):
				add('ERROR', 'skill', q, f"needs a skill: {rec['skill']}")
			if rec.get('min_rep'):
				add('WARN', 'rep', q, f"needs reputation {rec['min_rep']}")
			if rec.get('faction') not in (None, 'B', route.get('faction') or 'H') and route['name']:
				add('ERROR', 'race', q, f"faction {rec['faction']}")
			start_tags = rec.get('start') or []
			kinds = {x.split(':')[0] for x in start_tags}
			if start_tags and 'npc' not in kinds and not steps[a]['use'] and not steps[a]['pos']:
				add('WARN', 'giver', q, 'starts from ' + ', '.join(f"{k} {n}" for k, n in zip([x.split(':')[0] for x in start_tags], names(tab, start_tags)))
				    + ': the guide cannot point you at it')
		for e in rec.get('exclusive') or []:
			# a quest "excluding" one that needs it first is a breadcrumb closing behind you, no clash
			if e in at and e not in elsewhere and e != q and not chained(quests, q, e):
				add('ERROR', 'exclusive', q, f"excludes {quests.get(e, {}).get('name')} ({e}), which is also in the route")
		if t is not None:
			s = steps[t]
			end_tags = rec.get('end') or []
			ends = names(tab, end_tags)
			m = re.search(r'^.*\sto\s(.+)$', s['text'])
			taker = m.group(1).replace('\\"', '"') if m else None
			if taker and ends and taker not in ends:
				add('WARN', 'turnin-npc', q, f"route says {taker}, data says {', '.join(ends)}")
			if rec.get('end_guess') and not end_tags:
				add('WARN', 'guess', q, 'the hand-in spot is a guess (the data has no taker)')
			elif not end_tags and not rec.get('end_guess'):
				add('WARN', 'guess', q, 'no hand-in taker in the data: the route assumes the giver')
			ep = rec.get('end_pos') or []
			if not ep:
				for tag in end_tags:
					kind, i = tag.split(':')
					ep += (tab.get(kind, {}).get(int(i)) or {}).get('pos') or []
			if s['pos'] and ep:
				near = min((math.dist(s['pos'][1:3], p[1:3]) for p in ep if p[0] == s['pos'][0]), default=None)
				if near is not None and near > FAR:
					add('WARN', 'turnin-where', q, f"the route's hand-in is {near:.0f} map units from where the data puts the taker")
			counted = {o['target'] for o in rec.get('objectives') or []} | {f'item:{i}' for d in dos for i in steps[d]['items']}
			loose = [t for t in rec.get('turn_in_items') or [] if t[0] == 'i' and f'item:{t[1]}' not in counted]
			if loose:
				add('WARN', 'items', q, 'hand-in needs items no step counts: ' + json.dumps(loose))
		same = byname.get(rec.get('name')) or []
		if len(same) > 1 and q == min(same):
			add('WARN', 'sameName', q, f"{len(same)} quests share this name: {sorted(same)}")
		for d in dos:
			s = steps[d]
			if REP_LINE.search(s['text']) or (s['repgoal'] and s['pos']):
				add('ERROR', 'repspot', q, f"reputation shown as a place to go: {s['text']}")
		if any(steps[i]['guess'] for i in dos):
			add('WARN', 'guess', q, 'objective unconfirmed (where or what is a guess)')
		if chained(quests, q, q):
			add('ERROR', 'cycle', q, 'its chain of prerequisites comes back to itself, so it can never open')
	# the levels a road expects only go up: a step planned lower than the one before it is out
	# of place (a quest the road walked back for, or a level set wrong)
	floor = min((s['lv'] for s in steps if s['lv'] and not (s['q'] and s['pace'] > 3)), default=0)
	for s in steps:
		# the card and the guide picker read a zone's span ("Western Plaguelands 1 to 56") off the
		# lowest and highest level of its steps: one step planned at 1 drags the whole zone down
		if s['lv'] and s['lv'] < floor - 1:
			add('ERROR', 'span', s['q'], f"planned at level {s['lv']}, below the zone's own {floor}: {s['text']}")
	if floor and max((s['lv'] or 0 for s in steps), default=0) - floor > 30:
		out.append(('ERROR', 'span', None, f"the road spans levels {floor} to {max(s['lv'] or 0 for s in steps)}"))
	top = 0
	for s in steps:
		if s['q'] and s['pace'] > 3:
			continue   # rides along from another zone: shown where it costs least, at that level
		if s['lv'] and s['lv'] < top - 1:
			add('ERROR', 'levels', s['q'], f"planned at level {s['lv']} after the road reached {top}: {s['text']}")
		top = max(top, s['lv'] or 0)
	return out


def class_views(route):
	"""One road per class the route carries steps for (steps tagged cls = {..} are shown to those
	classes only), plus the classless road. -> [(label, route view)]"""
	classes = sorted({c for s in route['steps'] for c in s.get('cls') or ()})
	if not classes:
		return [('', route)]
	# the classless road keeps a main-road step open to nearly every class (cls without opt)
	return [('', dict(route, steps=[s for s in route['steps'] if not s.get('opt')]))] + [
		(f"class {c}", dict(route, steps=[s for s in route['steps'] if not s.get('cls') or c in s['cls']])) for c in classes]


def findings(pace, route, hidden, quests, npcs, objects, items):
	"""check() for one pace's road, less what that road doesn't walk. A road with class steps is
	judged once per class (a Warlock never sees the Shaman's steps), the findings merged."""
	found, seen = [], set()
	for label, view in class_views(route):
		for f in check(view, quests, npcs, objects, items):
			k = (f[0], f[1], f[2], f[3])
			if k not in seen:
				seen.add(k)
				found.append(f if not label else (f[0], f[1], f[2], f"{f[3]} [{label}]"))
	return _filter(pace, hidden, found)


def _filter(pace, hidden, found):
	if hidden:
		# a quest this road hides unless you took it anyway (a pace cut, or picked up in another
		# zone): only its own step order matters
		found = [f for f in found if f[2] not in hidden or f[1] in ('sequence', 'missing', 'span')]
	if pace < 3:
		# the pace's findings are about what it walks
		found = [f for f in found if f[0] == 'ERROR']
		# a pick-one pair can both sit on a pace's road when that pace took the other
		# one first; the guide's excl facts hold back whichever you didn't pick
		found = [f for f in found if f[1] != 'exclusive']
	return found


def kind_of(cut):
	"""The reason a pace leaves a quest out, as one word for the summary."""
	for word, kind in (('follows', 'chain'), ('rep grind', 'rep grind'), ('elite', 'elite'), ('escort', 'escort'), ('pays', 'low XP')):
		if word in (cut or ''):
			return kind
	return 'other'


def pace_report(routes, verbose):
	"""Speed leaves out pace 2 and 3, Balanced pace 3. Completionist keeps every quest."""
	print('\n== paces: quests each pace leaves out (Completionist keeps all)')
	print(f"  {'route':28} {'quests':>6} {'Speed':>6} {'Balanced':>9}   why (Speed's cuts)")
	for route in routes:
		picks = [s for s in route['steps'] if s['k'] == 'accept' and s['q']]
		speed = [s for s in picks if s['pace'] > 1]
		balanced = [s for s in picks if s['pace'] > 2]
		kinds = {}
		for s in speed:
			kinds[kind_of(s['cut'])] = kinds.get(kind_of(s['cut']), 0) + 1
		why = ', '.join(f"{n} {k}" for k, n in sorted(kinds.items(), key=lambda x: -x[1]))
		print(f"  {route['key']:28} {len(picks):6} {len(speed):6} {len(balanced):9}   {why}")
		if verbose:
			for s in speed:
				name = re.sub(r'^Accept | from .*$', '', s['text'])
				print(f"        {'Speed+Balanced' if s['pace'] > 2 else 'Speed only':14} [{s['q']}] {name}: {s['cut']}")


def flow_gate(args, verbose):
	"""route/flow.py on the roads asked for (all when none): -> how many road-paces fail."""
	sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
	import flow as F
	routes = F.L.load_routes()
	# the roads of the files qa checks (it picks Route_<name>.lua by file name), or a road key
	keys = [k for k, r in routes.items() if any(a.lower() in k.lower() or a.lower() in (r.get('file') or '').lower() for a in args)] if args else None
	if args and not keys:
		print('\n== route flow (route/flow.py): no road matches ' + ', '.join(args))
		return 0
	rows = F.analyse(routes, F.L.Quests(), F.map_sizes(), F.near_rules(), keys)
	bad = [r for r in rows if r['fails']]
	print(f"\n== route flow (route/flow.py): {len(rows)} road-paces, {len(bad)} failing a gate")
	for r in bad:
		print('  ' + F.line(r))
		for ln in F.detail(r)[:(None if verbose else 3)]:
			print('  ' + ln)
	return len(bad)


def main():
	args = [a for a in sys.argv[1:] if not a.startswith('-')]
	verbose = '-v' in sys.argv
	if '--pace' in sys.argv:
		routes = []
		for fn in sorted(os.listdir(ROUTES)):
			if fn.startswith('Route_') and fn.endswith('.lua') and (not args or any(a.lower() in fn.lower() for a in args)):
				routes += parse(os.path.join(ROUTES, fn))
		pace_report(routes, verbose or bool(args))
		return 0
	quests, npcs, objects, items = load('quests.json'), load('npcs.json'), load('objects.json'), load('items.json')
	total = {}
	for fn in sorted(os.listdir(ROUTES)):
		if not (fn.startswith('Route_') and fn.endswith('.lua')):
			continue
		if args and not any(a.lower() in fn.lower() for a in args):
			continue
		for whole in parse(os.path.join(ROUTES, fn)):
			for pace, route, hidden in views(whole):
				found = findings(pace, route, hidden, quests, npcs, objects, items)
				n = len({s['q'] for s in route['steps'] if s['q']})
				by = {}
				for sev, kind, q, msg in found:
					by.setdefault((sev, kind), []).append((q, msg))
					total[(sev, kind)] = total.get((sev, kind), 0) + 1
				print(f"\n== {route['key']}: {n} quests, {len(route['steps'])} steps")
				for (sev, kind), lst in sorted(by.items()):
					print(f"  {sev:5} {kind:13} x{len(lst)}")
					for q, msg in lst[:(len(lst) if verbose else 3)]:
						print(f"        [{q}] {msg}")
					if not verbose and len(lst) > 3:
						print(f"        ... {len(lst) - 3} more (-v)")
	if '--no-flow' not in sys.argv:
		bad = flow_gate(args, verbose)
		if bad:
			total[('ERROR', 'flow')] = bad
	print('\n== totals')
	for (sev, kind), c in sorted(total.items()):
		print(f"  {sev:5} {kind:13} {c}")
	return 1 if any(sev == 'ERROR' for sev, _ in total) else 0


if __name__ == '__main__':
	sys.exit(main())
