"""build_side.py: the road's optional side steps, class quests and dungeon quests.

  python route/build_side.py

Reads questdb/data (quests, npcs, meta, dungeons) and writes addon/NakisEmber/Data/Side.lua. Only
quests Forever has (no vanilla-only ones), and only those we can place: a class quest
needs a giver with a spot on the map; a dungeon quest is kept even when its giver can't
be placed, since the dungeon page lists it by name. The addon decides what is open to you.

A dungeon quest's line says everything the page needs, each fact from questdb with its source
(route/build_dungeons.py's facts, questdb/tools/dungeons.py's reasons):

  { q, name, lv, min, f, at, zone, giver, races, cls, pre, preN, excl,
    chain = {earlier quests, the first one first}, chainH = the same for the Horde where it differs,
    src = "inside" | "drop" (it starts in there, or from an item), item, drops = "who has the item",
    srcIn = "Other Dungeon" when that is inside another dungeon, not this one, srcGuess = that start
    is our own inference (nobody gives it, and its item is known to drop there),
    st = {"wing:n", ...} the stops its work is at, inn = work inside at no one boss, out = work outdoors, porch = all of it is out here, before the portal,
    more = {"Other Dungeon", ...}, to = who takes it, toAt, toZone, toIn = they stand inside (true, or
    the other dungeon's name),
    lead = {quests that lead you to its giver: a way in, never a requirement},
    rep = it can be done again, unsure = only the server vouches for it }

(hint = a short how-to note from questdb/hints/dungeon-hints.json, `giver` there renames the giver)
NR.sideData.pre[quest] = { name, min, lv, at, zone, giver, to, toAt, toZone, task } names the earlier quests in those chains
(who gives each and who takes it, so a quest of a chain you carry has a place to be handed in).
NR.sideData.after[dungeon quest] = { quests that go on from it out in the world, in order }
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
DATA = os.path.join(ROOT, 'questdb', 'data')
OUT = os.path.join(ROOT, 'addon', 'NakisEmber', 'Data', 'Side.lua')
sys.path.insert(0, HERE)


def lua_str(s):
	return '"' + str(s).replace('\\', '\\\\').replace('"', '\\"').replace('\n', ' ') + '"'


def load(name):
	with open(os.path.join(DATA, name), encoding='utf-8') as fh:
		data = json.load(fh)
	if name == 'quests.json':
		for q in data.values():
			if q.get('exclusive'):
				q['exclusive'] = shuts(q, data)
	return data


def shuts(q, quests):
	"""The quests that can really shut this one for a character who may take it: not one the game no longer
	gives, nor another class's or the other side's version (forever-db now lists all seventeen
	An Earnest Propositions on each of them)."""
	def yours(x):
		o = quests.get(str(x))
		if not o or 'vanilla_only' in (o.get('flags') or []) or o.get('in_client') is False:
			return False
		if q.get('classes') and o.get('classes') and not set(q['classes']) & set(o['classes']):
			return False
		return {q.get('faction'), o.get('faction')} != {'A', 'H'}
	return [x for x in q['exclusive'] if yours(x)]


def giver(q, npcs):
	for s in q.get('start') or []:
		kind, _, ident = s.partition(':')
		if kind == 'npc' and ident in npcs:
			return npcs[ident].get('name')
	return None


# A quest with no faction on record that starts in one side's city or starting zone is
# that side's: nobody should be sent to pick up a quest inside an enemy capital.
HOME = {'A': {'Stormwind City', 'Ironforge', 'Darnassus', 'Elwynn Forest', 'Dun Morogh', 'Teldrassil', 'Westfall', 'Darkshore', 'Loch Modan'},
	'H': {'Orgrimmar', 'Thunder Bluff', 'Undercity', 'Durotar', 'Mulgore', 'Tirisfal Glades', 'Silverpine Forest'}}
CAPITAL = {'Stormwind City': 'A', 'Ironforge': 'A', 'Darnassus': 'A', 'Orgrimmar': 'H', 'Thunder Bluff': 'H', 'Undercity': 'H'}


def side_of(q, pos, names):
	side = q.get('faction')
	if not side and pos:
		zone = names.get(str(pos[0]))
		side = next((f for f, zones in HOME.items() if zone in zones), None)
	elif side == 'B' and pos:   # marked for both sides, but handed out inside one side's capital
		# (by the giver's spot, or the quest's own start spot when the giver's is out in the zone)
		for p in (pos, (q.get('start_pos') or [None])[0]):
			cap = CAPITAL.get(names.get(str(p[0]))) if p else None
			if cap:
				return cap
	return side or 'B'


def rivals(cands, quests):
	"""Do these quests exclude one another (three copies of one quest, one per capital: take one)?
	They are one group when each is tied to the rest by exclusive links, listed in either direction
	(Call of Air's two old copies list each other, the Forever copy lists them but is not listed back)."""
	if len(cands) < 2:
		return False
	ex = {k: set((quests.get(str(k)) or {}).get('exclusive') or []) for k in cands}
	group, todo = {cands[0]}, [cands[0]]
	while todo:
		a = todo.pop()
		for b in cands:
			if b not in group and (b in ex[a] or a in ex[b]):
				group.add(b)
				todo.append(b)
	return len(group) == len(cands)


def variants(cands, quests):
	"""Are these one quest per class (An Earnest Proposition, eight of them: yours is the one you take),
	or one per race (The Tome of Valor's first step, Human or Dwarf)?"""
	if len(cands) < 2:
		return False
	for field in ('classes', 'races'):
		seen, ok = set(), True
		for k in cands:
			c = set((quests.get(str(k)) or {}).get(field) or [])
			if not c or c & seen:
				ok = False
				break
			seen |= c
		if ok:
			return True
	return False


with open(os.path.join(DATA, '..', 'corrections', 'optional-leads.json'), encoding='utf-8') as _fh:
	_leads = json.load(_fh)
OPTIONAL, NEEDED = _leads['optional'], _leads['needed']


def before(q):
	"""The earlier quests `q` really waits for: not one that only sends you to its giver, and with the ones the data leaves out."""
	k = str(q.get('id'))
	return [p for p in list(q.get('pre') or []) + list(NEEDED.get(k) or []) if p not in (OPTIONAL.get(k) or [])]


def chain_of(qid, quests, side):
	"""The quests that have to be handed in before this one, the first one first, for a character
	of `side`. Where any n of a group will do, the n with the shortest road behind them; a group of
	class variants stays whole (the addon keeps the one for the player's class), and a group of
	rivals is one step (taking any of them counts)."""
	def fits(k):
		p = quests.get(str(k))
		return bool(p) and 'vanilla_only' not in (p.get('flags') or []) and p.get('open') is not False \
			and (eff_faction(p) in (None, 'B', side) or side == 'B')

	def need(k, depth=0):
		q = quests.get(str(k)) or {}
		cands = [p for p in before(q) if p != k and fits(p)]
		n = q.get('pre_required') or (1 if rivals(cands, quests) else None)
		if n and n < len(cands) and depth < 12 and not variants(cands, quests):
			cands = sorted(cands, key=lambda p: (len(walk(p, depth + 1)), p))[:n]
		return cands

	def walk(k, depth=0, seen=None):
		seen = set() if seen is None else seen
		out = []
		for p in need(k, depth):
			if p in seen or depth > 40:
				continue
			seen.add(p)
			out += walk(p, depth + 1, seen) + [p]
		return out

	return walk(qid)


def pre_of(q, quests, side):
	"""({the quests that open `q` for `side`}, how many of them are enough or None): a list that
	holds each side's own (the Alliance's quest and the Horde's), or one per class, or rivals, needs
	only one of its members."""
	def fits(k):
		p = quests.get(str(k))
		return bool(p) and 'vanilla_only' not in (p.get('flags') or []) and p.get('open') is not False \
			and (eff_faction(p) in (None, 'B', side) or side == 'B')
	both = [p for p in before(q) if p != q['id']]
	mine = [p for p in both if fits(p)]
	n = q.get('pre_required')
	if n and len(mine) < len(both):                    # the other side's members are not yours to count
		n = min(n, len(mine)) or None
	if not n and len(mine) > 1 and (rivals(mine, quests) or variants(mine, quests)):
		n = 1
	if n and n >= len(mine):
		n = None
	return mine, n


def taker_of(q, npcs):
	"""(name, position or None) of the NPC a quest is handed in to, or None."""
	for e in q.get('end') or []:
		kind, _, ident = e.partition(':')
		if kind == 'npc' and ident in npcs:
			pos = (q.get('end_pos') or [None])[0]
			return npcs[ident].get('name'), pos
	return None


NPCS = {}      # set by main(): the NPC table the faction helper reads


def eff_faction(q):
	"""A quest's side: its own mark, else the side every one of its givers (all NPCs) belongs to. One the
	data leaves open but only Horde NPCs give (Tabetha's Task) is not for an Alliance player."""
	f = q.get('faction')
	if f in ('A', 'H'):
		return f
	sides = set()
	for t in q.get('start') or []:
		kind, _, i = t.partition(':')
		if kind != 'npc' or i not in NPCS:
			return f
		nf = NPCS[i].get('faction')
		sides.add(nf if nf in ('A', 'H') else 'B')
	return next(iter(sides)) if len(sides) == 1 and next(iter(sides)) in ('A', 'H') else f


def each_side(q):
	"""[the quest], or one for each side when both have their own people for it (The Islander: a trainer in every
	capital). A line names one giver, and the other side's is no use to you."""
	who = {}
	for t in q.get('start') or []:
		rec = NPCS.get(t[4:]) or {} if t.startswith('npc:') else {}
		if rec.get('faction') in ('A', 'H') and (rec.get('pos') or rec['faction'] not in who):
			had = who.get(rec['faction'])
			if not had or not had[1]:
				who[rec['faction']] = (t, rec.get('pos') or [])
	if q.get('faction') in (None, 'B') and len(who) == 2:
		return [dict(q, faction=sd, start=[who[sd][0]], start_pos=who[sd][1][:1]) for sd in ('A', 'H')]
	return [q]


def real(pos, names):
	"""The spot when it is on a map a player can stand on (the list of maps has it), else None: a few
	NPCs sit on an instance's id (map 33) and have no place in the world."""
	return zoned(pos) if pos and str(pos[0]) in names else None


SIZES = {}


def zoned(pos):
	"""A spot told on all of Kalimdor's map (1414: Ebru and Nalpak above the Wailing Caverns), told on the map of the
	zone it lies in the middle of: "The Barrens" helps, "Kalimdor" does not."""
	if pos[0] != 1414: return pos
	if not SIZES:
		with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'map_sizes.json'), encoding='utf-8') as fh:
			SIZES.update({int(k): v for k, v in json.load(fh)['maps'].items() if len(v) >= 7})
	_, _, c, x0, y0, x1, y1 = SIZES[1414]
	wx, wy = x1 - pos[2] / 100 * (x1 - x0), y1 - pos[1] / 100 * (y1 - y0)
	best = min((max(abs((r[6] - wy) / (r[6] - r[4]) - .5), abs((r[5] - wx) / (r[5] - r[3]) - .5)), m, r) for m, r in SIZES.items() if r[2] == c and m != 1414)
	if best[0] >= .5: return pos
	r = best[2]
	return [best[1], round((r[6] - wy) / (r[6] - r[4]) * 100, 1), round((r[5] - wx) / (r[5] - r[3]) * 100, 1), *pos[3:]]


def ids(v):
	return '{%s}' % ','.join(str(x) for x in v)


def at_of(pos):
	return '{%d,%.1f,%.1f}' % (pos[0], pos[1], pos[2])


def entry(q, npcs, names, fact=None, quests=None, others=(), inames=None):
	"""One quest's line. `fact` (a dungeon quest's): who gives it, where the work is, who takes it."""
	g = (fact or {}).get('giver') or {}
	pos = (q.get('start_pos') or [None])[0]
	who = giver(q, npcs)
	if fact:
		pos = g.get('pos') if g.get('kind') in ('outside', 'drop') else None
		who = g.get('name') if g.get('kind') in ('outside', 'inside', 'unknown') else None      # a name with no place still helps
	side = side_of(q, pos or (q.get('start_pos') or [None])[0], names)
	pos = real(pos, names)
	bits = [f"q = {q['id']}", f"name = {lua_str(q['name'])}", f"lv = {q.get('level') or q.get('min_level') or 0}",
		f"min = {q.get('min_level') or q.get('level') or 1}", f"f = {lua_str(side)}"]
	if pos:
		bits.append('at = ' + at_of(pos))
		zone = names.get(str(pos[0]))
		if zone:
			bits.append(f'zone = {lua_str(zone)}')
	if who:
		bits.append(f'giver = {lua_str(who)}')
	if q.get('races'):
		bits.append('races = ' + ids(q['races']))
	if fact and q.get('classes'):
		bits.append('cls = ' + ids(q['classes']))
	prelist = set()
	if q.get('pre') and not (fact and quests is not None):
		bits.append('pre = ' + ids(q['pre']))
		if q.get('pre_required'):
			bits.append(f"preN = {q['pre_required']}")
	elif q.get('pre') or before(q):
		# a dungeon quest: its earlier quests as they stand for each side (the other side's are not yours)
		a, na = pre_of(q, quests, 'A' if side == 'B' else side)
		h, nh = pre_of(q, quests, 'H') if side == 'B' else (a, na)
		prelist = set(a) | set(h)       # each of them gets a record of its own
		if a:
			bits.append('pre = ' + ids(a))
			if na:
				bits.append(f'preN = {na}')
		if (h, nh) != (a, na):
			bits.append('preH = ' + ids(h))
			if nh:
				bits.append(f'preNH = {nh}')
	if q.get('exclusive'):
		bits.append('excl = ' + ids(q['exclusive']))
	if not fact:
		# who takes it and where (a class quest off the road gets its hand-in mark on the map from this)
		ends = [e.partition(':') for e in q.get('end') or []]
		tname = next((npcs[i].get('name') for k, _, i in ends if k == 'npc' and i in npcs), None)
		tpos = real((q.get('end_pos') or [None])[0], names)
		if tname:
			bits.append(f"to = {lua_str(tname)}")
		if tpos:
			bits.append('toAt = ' + at_of(tpos))
		return '{ ' + ', '.join(bits) + ' }', []
	# ---- a dungeon quest: the rest of what its line says ----
	used = []
	if quests is not None:
		a = chain_of(q['id'], quests, 'A' if side == 'B' else side)
		h = chain_of(q['id'], quests, 'H') if side == 'B' else a
		if a:
			bits.append('chain = ' + ids(a))
		if h != a:
			bits.append('chainH = ' + ids(h))
		used = sorted(set(a) | set(h) | prelist)
		# a quest that leads you to this one's giver: a way in, never a requirement (each side's own)
		def way_in(k, sd):
			p = quests.get(str(k))
			return bool(p) and 'vanilla_only' not in (p.get('flags') or []) and p.get('open') is not False \
				and eff_faction(p) in (None, 'B', sd)
		leads = (q.get('lead_in') or []) + [k for k in OPTIONAL.get(str(q['id'])) or [] if k not in (q.get('lead_in') or [])]
		la = [k for k in leads if way_in(k, 'A' if side == 'B' else side)]
		lh = [k for k in leads if way_in(k, 'H')] if side == 'B' else la
		if la:
			bits.append('lead = ' + ids(la))
		if lh != la:
			bits.append('leadH = ' + ids(lh))
		used = sorted(set(used) | set(la) | set(lh))
	if g.get('kind') == 'inside' or (g.get('kind') == 'drop' and not real(g.get('pos'), names)):     # one that drops outdoors is a world pickup
		bits.append(f"src = {lua_str(g['kind'])}")
	if g.get('kind') == 'drop':
		bits.append(f"item = {g['item']}")
		if g.get('name'):
			bits.append(f"itemName = {lua_str(g['name'])}")
		# who has it: left out when it is a thing lying there under the item's own name
		if g.get('from') and len(g['from']) <= 2 and g['from'] != [g.get('name')]:
			bits.append(f"drops = {lua_str(' or '.join(g['from']))}")
	if g.get('stops'):
		bits.append('srcSt = {%s}' % ','.join(lua_str(s) for s in g['stops']))
	if g.get('guess'):
		bits.append('srcGuess = true')
	if g.get('in') and (inames or {}).get(g['in']):
		bits.append(f"srcIn = {lua_str(inames[g['in']])}")
	w = fact.get('work') or {}
	if w.get('stops'):
		bits.append('st = {%s}' % ','.join(lua_str(s) for s in w['stops']))
	if w.get('inside'):
		bits.append('inn = true')
	if w.get('many'):
		bits.append('many = true')
	if w.get('outside'):
		bits.append('out = true')
	if others:
		bits.append('more = {%s}' % ','.join(lua_str(o) for o in others))
	t = fact.get('taker') or {}
	if t.get('name'):
		bits.append(f"to = {lua_str(t['name'])}")
	if t.get('kind') == 'outside' and real(t.get('pos'), names):
		t = dict(t, pos=real(t['pos'], names))
		bits.append('toAt = ' + at_of(t['pos']))
		if names.get(str(t['pos'][0])):
			bits.append(f"toZone = {lua_str(names[str(t['pos'][0])])}")
	elif t.get('kind') == 'inside':
		bits.append(f"toIn = {lua_str(inames[t['in']])}" if t.get('in') and (inames or {}).get(t['in']) else 'toIn = true')
	if 'repeatable' in (q.get('flags') or []):
		bits.append('rep = true')
	if q.get('set_aside'):
		bits.append('unsure = true')
	return '{ ' + ', '.join(bits) + ' }', used


COUNTER = re.compile(r'^\s*0\s*/\s*(\d+)\s+(.+?)\s*$')
COUNTERS = re.compile(r'0\s*/\s*(\d+)\s+(.+?)(?=\s+0\s*/\s*\d+\s|$)')


def counters(text):
	"""A server's counters as words: '0/15 Ghoul slain 0/1 Head' -> 'Kill 15 Ghoul. Head.'"""
	out = []
	for n, words in COUNTERS.findall(text):
		words = words.strip().rstrip('.')
		if words.lower().endswith(' slain'):                  # "0/1 Var'Taka slain": a kill
			out.append(f'Kill {n + " " if n != "1" else ""}{words[:-6]}.')
		else:
			out.append(f'{words} ({n}).' if n != '1' else f'{words}.')
	return ' '.join(out)


def task_of(q, npcs, items, objects):
	"""What a quest asks, in the game's own words where questdb has them (its objective text),
	for the line written out under the quest's name on the dungeon page. The text's first
	paragraph is the ask; the next one (a hint, "You recall...") comes along while it is short.
	A server's bare counter ("0/15 Satyr Blood") or no text at all: built from the objectives
	("Bring 15 Satyr Blood."), else the counter as "Satyr Blood (15)." $N, $C and $R stay for
	the addon to fill in with your name, class and race."""
	text = (q.get('objective_text') or '').strip()
	if text.startswith('<') and text.endswith('>'):          # "<NO LOG DESCRIPTION>"
		text = ''
	parts = [' '.join(p.split()) for p in re.split(r'(?:\$[Bb])+', text) if p.strip()]
	text = parts[0] if parts else ''
	if len(parts) > 1 and len(text) + len(parts[1]) < 260:
		text = text + ' ' + parts[1]
	m = COUNTER.match(text)
	bits = []
	obs = q.get('objectives') or []
	# a counter's own words say what to do with someone ("Speak with Sully"); only items read
	# plainly as "Bring" whatever the counter says
	if (m and obs and all((ob.get('target') or '').startswith('item:') for ob in obs)) or not text:
		for ob in obs:
			kind, _, i = (ob.get('target') or '').partition(':')
			rec = {'npc': npcs, 'item': items, 'object': objects}.get(kind, {}).get(i) or {}
			name = rec.get('name')
			if not name:
				bits = []
				break
			need = ob.get('need') or 1
			count = f'{need} ' if need > 1 else ''
			if kind == 'npc' and (ob.get('said') or ob.get('log') not in (None, 'monster')):
				name = ob.get('said') or name
				bits.append(f'{name} ({need}).' if need > 1 else f'{name}.')
				continue
			bits.append({'npc': f'Kill {count}{name}.', 'item': f'Bring {count}{name}.'}.get(kind, f'Use {name}.'))
	if bits:
		return ' '.join(bits)
	if m:
		return counters(text)
	return text.replace('would have said flesh sample.', 'has such a sample.') or None      # (the game's own slip read like ours)


def dungeon_lists(quests, dng, per_quest, guides, names=None):
	"""{journal id: {name, raid, lo, hi, quests: [(quest, instance id)]}} for every dungeon and raid
	with a guide, and for the ones AllTheThings names that have none."""
	import build_dungeons as BD
	out = {}
	for iid, g in guides.items():
		out[g['journal']] = {'name': (names or {}).get(str(g['journal'])) or g['name'], 'raid': g.get('raid'), 'lo': g['lo'], 'hi': g['hi'], 'iid': iid,
		                     'quests': [(quests[str(k)], iid) for k in g['quests']]}
	return out


def tidy(rows):
	"""Two quests of one name for one side, one of them known only from the server's answer: the
	listed one stays. A class's quest only gives way to the same class's (or to one for everybody);
	a copy the server keeps of a quest that is on the page too is never a second line."""
	here = {q['id'] for q, _ in rows}
	listed = {(q['name'], q.get('faction') or 'B', tuple(sorted(q.get('classes') or ()))) for q, _ in rows if not q.get('set_aside')}
	keep = []
	for q, iid in rows:
		if q.get('copy_of') in here:
			continue
		name, side, cls = q['name'], q.get('faction') or 'B', tuple(sorted(q.get('classes') or ()))
		if q.get('set_aside'):
			twins = [(s, c) for n, s, c in listed if n == name and (not cls or c in (cls, ()))]
			if any(s in (side, 'B') for s, _ in twins) or (not q.get('faction') and twins):
				continue
		keep.append((q, iid))
	return keep


def wings_of():
	"""{quest id: 'wing wing'}: the wings a quest is for when none of its work is at a boss (dungeon-hints.json)."""
	with open(os.path.join(ROOT, 'questdb', 'hints', 'dungeon-hints.json'), encoding='utf-8') as fh:
		return {int(q): keys for keys, rows in (json.load(fh).get('wings') or {}).items() for q in rows}


def with_wing(line, keys):
	"""A quest's line with its wings (one text, so the same few are shared in the game's memory)."""
	line = re.sub(r', wing = "[^"]*"', '', line)
	return line[:-2] + f', wing = {lua_str(keys)} }}' if keys and ' st = ' not in line and ' srcSt = ' not in line else line


def notes_of():
	"""{quest id: its note} from dungeon-hints.json."""
	with open(os.path.join(ROOT, 'questdb', 'hints', 'dungeon-hints.json'), encoding='utf-8') as fh:
		return {int(q): n for q, n in (json.load(fh).get('quests') or {}).items()}


def stops_of():
	"""{journal id: the ids of its dungeon's stops}, from the guides as they stand (Data/Dungeons.lua)."""
	out = {}
	with open(os.path.join(ROOT, 'addon', 'NakisEmber', 'Data', 'Dungeons.lua'), encoding='utf-8') as fh:
		for block in re.split(r'\n(?=\[\d+\] = \{)', fh.read())[1:]:
			j = re.search(r'[,}]journal=(\d+)', block)
			if j:
				out.setdefault(int(j.group(1)), set()).update(re.findall(r'\{id="(\w+:\d+)"', block))
	return out


def parts(line):
	"""A made row's fields in their order: '{ a = 1, b = "x" }' -> {'a': '1', 'b': '"x"'}."""
	out, i, line = {}, 2, line.rstrip()
	while i < len(line) - 2:
		m = re.compile(r'(\w+) = ').match(line, i)
		j, deep = m.end(), 0
		while j < len(line) - 2 and (deep or line[j:j + 2] != ', '):
			if line[j] == '"':
				j = re.compile(r'"(?:[^"\\]|\\.)*"').match(line, j).end()
				continue
			deep += (line[j] == '{') - (line[j] == '}')
			j += 1
		out[m.group(1)] = line[m.end():j]
		i = j + 2
	return out


def joined(f):
	return '{ ' + ', '.join(f'{k} = {v}' for k, v in f.items()) + ' }'


TAIL = ('src', 'item', 'itemName', 'drops', 'srcSt', 'srcGuess', 'st', 'inn', 'out', 'porch', 'hint', 'wing')      # what a note adds, in this order


def noted(line, note, here, wing=None):
	"""A dungeon quest's line with its note from dungeon-hints.json, and its wings (see `_about` there for each
	word). One function for a full build and for route/ties_in_place.py, so both write the same words, and one that
	changes nothing when it is used again. `here`: the stops of the dungeon whose page the line is on. A quest of
	two dungeons gets on each page only what is done there."""
	f, note = parts(line), note or {}
	f.pop('wing', None)

	def ties(k):
		return [s for s in note.get(k) or [] if s in here]
	mine = ties('st') or ties('srcSt') or not (note.get('st') or note.get('srcSt'))
	drop, new = {'hint', 'porch'}, {}               # (only a note writes one: a note taken back leaves none behind)
	if note.get('strip_at') or note.get('at'):      # the data's spot is a door standing in for an inside one, or the wrong one
		drop |= {'at', 'zone'}
	if note.get('at'):
		new.update(at=at_of(note['at']), zone=lua_str(note['zone']))
	for k in ('task', 'giver', 'to', 'hint'):       # what it asks, the names players see, and what to know
		if note.get(k):
			new[k] = lua_str(note[k])
	if note.get('toAt'):
		new['toAt'] = at_of(note['toAt'])
	if note.get('toIn'):
		drop |= {'toAt', 'toZone'}
		new['toIn'] = 'true'
	if mine:
		if note.get('any_monster'):                 # a list of nearly every boss, for a thing any monster in there may have
			drop.add('srcSt')
		if note.get('work') or ties('st'):          # where the rest of it is: at those bosses alone unless the note says more
			drop |= {'inn', 'out', 'many'}
		if note.get('work') in ('inside', 'both'):
			new['inn'] = 'true'
		if note.get('work') in ('outside', 'both'):
			new['out'] = 'true'
		if note.get('porch'):                       # all of it is out here before the portal: the card at the door says "Do first"
			new['porch'] = 'true'
		for k in ('src', 'itemName', 'drops'):
			if note.get(k):
				new[k] = lua_str(note[k])
		if note.get('item'):
			new['item'] = str(int(note['item']))
		if note.get('srcGuess'):
			new['srcGuess'] = 'true'
		for k in ('srcSt', 'st'):
			if ties(k):
				new[k] = '{%s}' % ','.join(lua_str(s) for s in ties(k))
	f = {k: new.get(k, v) for k, v in f.items() if k in new or k not in drop}
	new = {k: v for k, v in new.items() if k not in f}
	if wing and not {'st', 'srcSt'} & (set(f) | set(new)):
		new['wing'] = lua_str(wing)
	keys = list(f)
	last = max((i for i, k in enumerate(keys) if k not in TAIL), default=-1)
	tail = {k: f[k] for k in keys[last + 1:]}
	out = {}
	for k in keys[:last + 1]:
		out[k] = f[k]
		if k == 'f':                                # a spot, a giver, and who takes it, where build_side writes them
			out.update((x, new[x]) for x in ('at', 'zone', 'giver') if x in new)
		if k == 'to':
			out.update((x, new[x]) for x in ('toAt', 'toIn') if x in new)
	tail.update((k, new[k]) for k in new if k in TAIL)
	out.update((k, tail[k]) for k in TAIL if k in tail)
	return joined(out)


def noted_before(line, note):
	"""The same for the record of an earlier quest: what it asks and who takes it, and the place or the enemy it starts from
	when the record already names one (a wrong one would send you off; a missing one is not worth the bytes at login)."""
	f = parts(line)
	if note.get('at') and 'at' in f:
		f['at'], f['zone'] = '{%s,%s,%s}' % tuple(note['at']), lua_str(note['zone'])
	if note.get('drops') and 'drops' in f:
		f['drops'] = lua_str(note['drops'])
	if note.get('task'):
		f['task'] = lua_str(note['task'])
	if note.get('to'):
		f['to'] = lua_str(note['to'])
	if note.get('toIn'):
		f.pop('toAt', None)
		f.pop('toZone', None)
		f['toIn'] = 'true'
	return joined(f)


def main():
	import build_dungeons as BD
	quests, npcs, meta = load('quests.json'), load('npcs.json'), load('meta.json')
	NPCS.update(npcs)
	items, objects = load('items.json'), load('objects.json')
	hints = (json.load(open(os.path.join(ROOT, 'questdb', 'hints', 'dungeon-hints.json'), encoding='utf-8')) or {}).get('quests') or {}
	wings = wings_of()
	names, inst = meta.get('map_names') or {}, meta.get('instances') or {}
	live = [q for q in quests.values() if BD.for_forever(q) and 'vanilla_only' not in (q.get('flags') or []) and q.get('in_client') is not False
		and q.get('open') is not False and not set(q.get('flags') or []) & {'event', 'daily', 'repeatable'}]
	classes = {}
	for q in live:
		# a class quest is for one class (or a shared set of up to 3); a longer list means
		# "everyone but", like Vile Familiars (all but Warlocks, who get their own version)
		if q.get('classes') and len(q['classes']) <= 3 and q.get('start_pos') and not q.get('instance'):
			for c in q['classes']:
				classes.setdefault(c, []).append(q)
	guides, _, per_quest, dng, _ = BD.everything()
	dungeons = dungeon_lists(quests, dng, per_quest, guides, inst)
	# the dungeons AllTheThings names that have no route yet keep the plain list they had
	for q in live:
		j = q.get('instance')
		if j and str(j) in inst and j not in dungeons and BD.shown(q):
			dungeons.setdefault(('plain', j), {'name': inst[str(j)], 'quests': []})['quests'].append((q, None))
	iname = {int(i): d['name'] for i, d in ((dng or {}).get('instances') or {}).items()}
	out = ['-- Made by route/build_side.py from questdb. Do not edit by hand.',
		'-- Optional side steps: class quests by class id, dungeon quests by dungeon (and raid).',
		'local _, NR = ...', 'NR.sideData = { class = {', ]
	n = 0
	for c in sorted(classes):
		out.append(f'\t[{c}] = {{')
		for q0 in sorted(classes[c], key=lambda q: (q.get('min_level') or 0, q['id'])):
			for q in each_side(q0):
				out.append('\t\t' + entry(q, npcs, names)[0] + ',')
				n += 1
		out.append('\t},')
	out.append('}, dungeon = {')
	pre = set()
	F = BD.Facts(quests, npcs, objects, items, dng)

	stops = stops_of()

	def write_one(q, iid, fact0, j):
		"""One quest's line of a dungeon's list, and the earlier quests it used."""
		fact = fact0
		others = [iname[i] for i in q.get('dungeons') or [] if i != iid and i in iname] if iid else []
		line, used = entry(q, npcs, names, fact or ({} if iid is None else {'giver': {}, 'taker': {}, 'work': {}}), quests, others, iname) \
			if iid else entry(q, npcs, names)
		task = task_of(q, npcs, items, objects)
		if task:
			line = line[:-2] + f', task = {lua_str(task)} }}'      # what it asks, written out on the page
		begins = [int(s[5:]) for s in q.get('start') or [] if str(s).startswith('item:')]
		if iid and begins and not re.search(r' (src|at|giver|item) = ', line) and items.get(str(begins[0])):      # the item is known, who has it is not
			nm = items[str(begins[0])]
			line = line[:-2] + f', item = {begins[0]}, itemName = {lua_str(nm["name"] if isinstance(nm, dict) else nm)} }}'
		if iid:
			line = noted(line, hints.get(str(q['id'])), stops.get(j, ()), wings.get(q['id']))
		return line, used


	for key in sorted(dungeons, key=lambda k: dungeons[k]['name']):
		d = dungeons[key]
		j = key[1] if isinstance(key, tuple) else key
		rows = sorted(tidy(d['quests']), key=lambda r: (r[0].get('level') or 0, r[0]['id']))
		head = f'name = {lua_str(d["name"])}'
		if d.get('lo'):
			head += f', lo = {d["lo"]}, hi = {d["hi"]}'
		if d.get('raid'):
			head += ', raid = true'
		out.append(f'\t[{j}] = {{ {head}, quests = {{')
		for q0, iid in rows:
			fact0 = (per_quest.get(q0['id']) or {}).get(iid) if iid else None
			variants = [(q0, fact0)]
			f0 = eff_faction(q0)
			if iid and f0 != q0.get('faction') and f0 in ('A', 'H'):      # only one side's NPCs give it
				variants = [(dict(q0, faction=f0), fact0)]
			elif iid and fact0 and q0.get('faction') in (None, 'B'):
				# handed out by someone in each side's capital (A Lesson in Literacy): one line for each side
				caps = {BD.CITY_SIDE[p[0]] for t in q0.get('start') or [] for p in F.spots(t) if p[0] in BD.CITY_SIDE}
				if caps == {'A', 'H'}:
					variants = []
					for sd in ('A', 'H'):
						def ok(t, sd=sd):
							return not any(p[0] in BD.CITY_SIDE and BD.CITY_SIDE[p[0]] != sd for p in F.spots(t))
						qc = dict(q0, faction=sd, start=[t for t in q0.get('start') or [] if ok(t)], end=[t for t in q0.get('end') or [] if ok(t)],
							start_pos=[], end_pos=[])
						variants.append((qc, {'giver': F.giver(qc, (), iid), 'taker': F.taker(qc, (), iid), 'work': fact0['work']}))
			for q, fact in variants:
				line, used = write_one(q, iid, fact, j)
				pre.update(used)
				out.append('\t\t' + line + ',')
				n += 1
		out.append('\t} },')
	out.append('}, pre = {')

	def inside_of(tag):
		"""The name of the dungeon this NPC or object stands in, or True when we only know it is inside."""
		kind, _, i = str(tag).partition(':')
		rec = {'npc': npcs, 'object': objects}.get(kind, {}).get(i) or {}
		if isinstance(rec.get('inside'), str):
			return rec['inside']
		at = F.inside.get(tag) or {}
		for iid in sorted(at, key=int):
			if iname.get(int(iid)):
				return iname[int(iid)]
		return True

	def note_of(k):
		return hints.get(str(k)) or {}

	def starts_for(q, sd):
		"""The quest's givers for `sd`: a neutral NPC, or one of that side. (A class's first quest is
		handed out by a trainer in each side's capital: the other side's is no use to you.)"""
		tags = []
		for t in q.get('start') or []:
			kind, _, i = t.partition(':')
			nf = (npcs.get(i) or {}).get('faction') if kind == 'npc' else None
			if nf in ('A', 'H') and nf != sd:
				continue
			tags.append(t)
		return tags or list(q.get('start') or [])

	def source_bits(q, k):
		"""The part of an earlier quest's record that depends on who asks: where it starts."""
		g = F.giver(q, (), None)
		kind = g['kind']
		bits = []
		# Where it starts. A spot only where a player can stand at it: a giver inside a dungeon, or an item
		# that drops from a monster inside one, has none (the dungeon's door stands in for it in the data)
		who = g.get('name') if kind in ('outside', 'inside', 'unknown') else None
		if kind in ('outside', 'drop') and real(g.get('pos'), names):
			bits.append('at = ' + at_of(g['pos']))
			if names.get(str(g['pos'][0])):
				bits.append(f"zone = {lua_str(names[str(g['pos'][0])])}")
		elif kind == 'unknown' and note_of(k).get('src') == 'inside':      # a giver the data cannot place, that players' notes put inside
			bits.append('inside = true')
		elif kind == 'inside':
			bits.append(f'inside = {lua_str(inside_of(g["tag"]))}' if isinstance(inside_of(g['tag']), str) else 'inside = true')
		elif kind == 'drop':
			ins = next((inside_of(s) for s in F.sources(g['item']) if F.is_inside(s)), True)
			bits.append(f'inside = {lua_str(ins)}' if isinstance(ins, str) else 'inside = true')
		note = hints.get(str(k)) or {}
		if note.get('giver'):
			who = note['giver']
		if who:
			bits.append(f'giver = {lua_str(who)}')
		if kind == 'drop':
			bits.append(f"item = {g['item']}")
			if g.get('name'):
				bits.append(f"itemName = {lua_str(g['name'])}")
			if g.get('from'):
				bits.append(f"drops = {lua_str(' or '.join(g['from'][:2]) + (' or others' if len(g['from']) > 2 else ''))}")
		return bits, g

	for k in sorted(pre):
		q = quests[str(k)]
		t = F.taker(q, (), None)
		bits = [f'name = {lua_str(q["name"])}', f"min = {q.get('min_level') or q.get('level') or 1}"]
		if q.get('level'):
			bits.append(f"lv = {q['level']}")
		if eff_faction(q) in ('A', 'H'):
			src, g = source_bits(q, k)
			bits += src
		else:
			# for both sides: each side's own giver and spot (the Alliance's are the record, the Horde's
			# go under H = { } when they differ)
			src, g = source_bits(dict(q, faction='A', start=starts_for(q, 'A')), k)
			srch, _ = source_bits(dict(q, faction='H', start=starts_for(q, 'H')), k)
			bits += src
			if srch != src:
				bits.append('H = { ' + ', '.join(srch) + ' }')
		if q.get('classes'):
			bits.append('cls = ' + ids(q['classes']))
		if q.get('races'):
			bits.append('races = ' + ids(q['races']))
		# the same quest handed out in another place, of which you take one (one per capital): any counts
		# (not a copy for other races: the Human and Dwarf starts of The Tome of Valor are not each other's)
		def kin(x):
			o = quests.get(str(x)) or {}
			return x != k and o.get('name') == q['name'] and o.get('faction') == q.get('faction') \
				and not (q.get('races') and o.get('races') and not set(q['races']) & set(o['races']))
		twins = [x for x in q.get('exclusive') or [] if kin(x)]
		if twins:
			bits.append('alt = ' + ids(twins))
			mine = names.get(str((F.giver(q, (), None).get('pos') or [None])[0])) if g.get('pos') else None
			where = []
			for x in twins:
				tw = F.giver(quests[str(x)], (), None)
				z = names.get(str(tw['pos'][0])) if tw.get('pos') else None
				if z and z != mine and z not in where:
					where.append(z)
			if where:
				bits.append('alsoIn = {%s}' % ','.join(lua_str(z) for z in where))
		# who takes it, so a chain quest in your log has a place to be handed in
		if t.get('name'):
			bits.append(f'to = {lua_str(t["name"])}')
			if t['kind'] == 'outside' and real(t.get('pos'), names):
				bits.append('toAt = ' + at_of(t['pos']))
				if names.get(str(t['pos'][0])):
					bits.append(f"toZone = {lua_str(names[str(t['pos'][0])])}")
			elif t['kind'] == 'inside':
				bits.append('toIn = true')
		ask = task_of(q, npcs, items, objects)
		if ask:
			bits.append(f'task = {lua_str(ask)}')
		out.append(f'\t[{k}] = ' + noted_before('{ ' + ', '.join(bits) + ' }', hints.get(str(k)) or {}) + ',')
	# quests the server keeps under two ids (a class quest and its later copy): either one counts
	out.append('}, same = {')
	pairs = 0
	for k in sorted(quests, key=int):
		q = quests[k]
		both = sorted(set(q.get('copies') or []) | ({q['copy_of']} if q.get('copy_of') else set()))
		if both:
			out.append(f'\t[{k}] = {ids(both)},')
			pairs += 1
	# quests that go on after a dungeon quest, out in the world:
	# under the last dungeon quest they need, in the order of their chain. The addon
	# reads who gives them and where from NakisEmber_QuestDB, so this is only their ids. Not the ones on
	# a dungeon or class page already, nor level 60 ones (they have a page of their own).
	on_page = {q['id'] for d in dungeons.values() for q, _ in d['quests']}
	on_class = {q['id'] for rows in classes.values() for q in rows}
	after = {}
	import complete as C
	for k in sorted(quests, key=int):
		q = quests[k]
		if q['id'] in on_page or q['id'] in on_class or (q.get('level') or 0) >= 60 or C.out_reason(q):
			continue
		for sd in ('A', 'H'):
			if eff_faction(q) not in (None, 'B', sd):
				continue
			chain = chain_of(q['id'], quests, sd)
			last = next((x for x in reversed(chain) if x in on_page), None)
			if last:
				here = after.setdefault(last, {})
				here[q['id']] = max(here.get(q['id'], 0), len(chain))
	out.append('}, after = {')
	for k in sorted(after):
		out.append(f'\t[{k}] = {ids(sorted(after[k], key=lambda i: (after[k][i], i)))},')
	out.append('} }')
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('\n'.join(out) + '\n')
	print(f'{OUT}: {sum(len(v) for v in classes.values())} class quest entries, {len(dungeons)} dungeons and raids, {n} entries, '
	      f'{len(pre)} earlier quests named, {os.path.getsize(OUT)} bytes')


if __name__ == '__main__':
	main()
