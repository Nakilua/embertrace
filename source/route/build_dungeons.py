"""build_dungeons.py: the dungeon and raid guides' data, from Forever Dungeon Routes and our quest data.

  python3 route/build_dungeons.py            (after questdb/tools/build.py)

Writes addon/NakisEmber/Data/Dungeons.lua:

  NR.dungeonGuides[instanceID] = { name, journal, raid, lo, hi, door = {map, x, y, ok, src}, floors = {uiMapID, ...},
      before = { quests = {ids}, keys = { {item, text}, ... } },
      stops = { {id, kind = "boss"|"optional"|"rare"|"talk", name, floor, x, y, enc, ok = false | true, seen = true | nil,
                 optional, side = "A"|"H", talk = {npcs}, after = {stop ids}, only = {quest ids}, mute}, ... },
      say = { [stop id] = "what a friend says there" }, tips = { "before you go in", ... },
      paths = { [floor] = { {kind, x, y, x, y, ...}, ... } },
      links = { {from, to, x, y}, ... },
      quests = {ids}, unplaced = {ids}, loot = {ids}, inside = {ids} }

  The last hand on it is correct(): questdb/corrections/dungeon-stops.json (order, names, words, people to speak
  with) and KEYS below. Without the route source, `python3 route/stops_in_place.py` does the same to the file as it stands.
  talk: somebody to speak with. after: not there before these are down. only: comes only while one of these quests is
  in your log. trade: { skill line, from this skill, until your skill's limit is this }: a stop for people of that craft alone. mute: the game does not tell of this death. before.keys: {item, text, opt = you get in without it, notFor}.

  before.quests: picked up outside. inside: the giver stands inside. loot: it starts from an item that
  drops in there. unplaced: nobody knows the giver yet (the recorder's list).

  An instance with wings (Scarlet Monastery, Dire Maul, Blackrock Spire) has wings = { guide, ... }
  instead: each wing has key, name, lo, hi, door, floors, stops, paths, links; quests, before and
  unplaced stay on the instance.

instanceID is what GetInstanceInfo() returns; journal is the adventure journal's id (what our quest
data and Data/Side.lua use; the two differ for the classic dungeons). Coordinates are 0-100 on the floor's map.

Where things come from:
  - Boss order, boss and rare spots, route lines and floor links: Forever Dungeon Routes by
    Checkov23 (GPL v3 or later since its 1.5.7, https://github.com/Checkov23/ForeverDungeonRoutes), pinned in
    questdb/sources.json. Only its Data/ tables are read. Never its maps/ (the new dungeons'
    pictures are Santiago Reyes's, not under it) or tiles/ (Blizzard art), and never its notes: every
    line a player reads is written by us (or is the game's own name for a boss).
  - Doors: Forever Dungeon Routes' entrances, else QuestieDB's hand-kept table (through
    questdb/data/dungeons.json), else forever-db's, else ours.
  - Quests: questdb. Which dungeon a quest belongs to, who stands inside and where players fought
    each boss: questdb/data/dungeons.json (questdb/tools/dungeons.py), with a reason for every link.

Three grades of sure, never mixed up:
  ok = true     a run of ours saw it in the game
  seen = true   players fought that boss within SEEN_YARDS of the spot (EG Link's combat logs)
  neither       nobody has walked it: the page says "Not walked yet"

facts() is the same work seen per quest (who gives it, where the work is, who takes it); route/build_side.py
reads it for the dungeon pages' quest lines.
"""
import json
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
QDB = os.path.join(REPO, 'questdb')
SRC = os.path.join(QDB, '.sources', 'dungeonroutes', 'ForeverDungeonRoutes', 'Data')
OUT = os.path.join(REPO, 'addon', 'NakisEmber', 'Data', 'Dungeons.lua')
sys.path.insert(0, os.path.join(QDB, 'tools'))

# Ours (Side.lua S.DOORS) is keyed by journal id; the game's instance id differs for vanilla.
JOURNAL_OF = {389: 226, 36: 63, 43: 240, 33: 64, 48: 227, 34: 238, 47: 234, 90: 231, 129: 233, 70: 239,
              209: 241, 349: 232, 109: 237, 230: 228, 229: 229, 289: 246, 329: 236, 429: 230, 189: 316, 249: 760}
SEEN_YARDS = 25      # a boss fight this close to the route's spot confirms the spot

# Keys and the like, by instance: the item, what it is for in our words, `opt` where you get in without it, and
# `notFor` the wing that needs none. Checked against the video notes and the wiki.
KEYS = {
	189: [{'item': 7146, 'text': 'Only the Armory and the Cathedral need it, one for the group. It is in the chest behind Arcanist Doan, at the end of the Library.', 'opt': True}],
	90: [{'item': 6893, 'text': 'The front door needs no key. This one opens the back door, a shortcut. Electrocutioner 6000 drops it inside.', 'opt': True}],
	209: [{'item': 9240, 'text': "Only for Gahz'rilla, one for the group. Get the Sacred Mallet at the Altar of Zul in the Hinterlands, then use the altar at the very top of Jintha'Alor.", 'opt': True}],
	349: [{'item': 17191, 'text': 'A shortcut to the inner part. Celebras makes it with you inside, for the quest The Scepter of Celebras.', 'opt': True}],
	230: [{'item': 11000, 'text': 'Opens the big locked doors inside. From the quest Dark Iron Legacy: its ghost, Franclorn Forgewright, stands outside at his tomb and you see him only while you are dead. A rogue can pick the locks instead.', 'opt': True}],
	229: [{'item': 12344, 'text': 'Opens the Upper Spire, one for the group. The quest starts with Vaelan in the Lower Spire.', 'notFor': 'lowerblackrock'}],
	289: [{'item': 13704, 'text': 'Opens the front door. Its quests start at the Bulwark for the Horde and at Chillwind Camp for the Alliance.'}],
	329: [{'item': 12382, 'text': 'Opens the side door, and the gates inside. Magistrate Barthilas drops it on the undead side.', 'opt': True},
	      {'item': 7146, 'text': "Opens the Scarlet Bastion on the living side. It is in the chest behind Arcanist Doan, in the Scarlet Monastery's Library.", 'opt': True}],
	429: [{'item': 18249, 'text': 'Opens the north and west wings, one for the group. Pusillin has it, in the east wing.', 'notFor': 'diremaul_east'}],
	249: [{'item': 16309, 'text': 'Every one of you needs it in the bags to go in, not in the bank.'}],
	2959: [{'item': 277507, 'text': 'Opens the sewer gate, one for the group. The quest Heart of Disruption gives it. The Grimy Key is another one.'}],
	3039: [{'item': 267089, 'text': 'Opens the giant gate inside, a shortcut past some bosses. From the quest Key Ingredients.', 'opt': True}],
}


def load_fdr(root=SRC):
	"""Forever Dungeon Routes' Data tables, read with a Lua runtime (they are plain Lua). Of its
	floors only the numbers that say where a floor lies in the game world are kept."""
	import lupa
	L = lupa.LuaRuntime(unpack_returned_tuples=True)
	L.execute('DR = { Rooms = {} }')
	for name in ('Dungeons', 'Encounters', 'Entrances', 'DefaultRoutes', 'Floors', 'Pictures'):
		path = os.path.join(root, name + '.lua')
		if not os.path.exists(path):
			continue
		with open(path, encoding='utf-8') as fh:
			L.execute('return function(...) ' + fh.read() + '\nend')('fdr', L.eval('DR'))
	fdr = pylua(L.eval('DR'))
	for k in ('Rooms', 'MapNotes'):
		fdr.pop(k, None)
	fdr['Floors'] = {int(f): {k: v[k] for k in ('world', 'frame') if v.get(k)} for f, v in (fdr.get('Floors') or {}).items()}
	return fdr


def pylua(v):
	if hasattr(v, 'items'):
		d = {k: pylua(x) for k, x in v.items()}
		if d and all(isinstance(k, int) for k in d) and sorted(d) == list(range(1, len(d) + 1)):
			return [d[i] for i in range(1, len(d) + 1)]
		return d
	return v


def pct(v):
	return round(float(v) * 100, 1)


def thin(pts, tol=0.3):
	"""[x, y, x, y, ...] 0-1 -> 0-100, simplified: a point goes when the line passes within tol
	(0-100 units, about a step on a dungeon map) without it. Ends always stay."""
	ps = [(float(pts[i]) * 100, float(pts[i + 1]) * 100) for i in range(0, len(pts) - 1, 2)]

	def far(a, b, c):
		(ax, ay), (bx, by), (cx, cy) = a, b, c
		dx, dy = bx - ax, by - ay
		if dx == dy == 0:
			return ((cx - ax) ** 2 + (cy - ay) ** 2) ** 0.5
		return abs(dy * cx - dx * cy + bx * ay - by * ax) / (dx * dx + dy * dy) ** 0.5

	def rdp(a, b):
		i, best = None, tol
		for k in range(a + 1, b):
			d = far(ps[a], ps[b], ps[k])
			if d > best:
				i, best = k, d
		return [a] if i is None else rdp(a, i) + rdp(i, b)

	if len(ps) < 3:
		keep = list(range(len(ps)))
	else:
		keep = rdp(0, len(ps) - 1) + [len(ps) - 1]
	out = []
	for k in keep:
		out += [round(ps[k][0], 1), round(ps[k][1], 1)]
	return out


def to_world(floors, floor, x, y):
	"""A spot on a floor map (0-1) -> the game world's yards (x north, y west), or None when the
	floor has no place in the world on record."""
	info = (floors or {}).get(int(floor)) or {}
	fr = info.get('frame')
	if fr:
		a, b, c, d, e, f = fr
		det = a * e - b * d
		if not det:
			return None
		u, v = x - c, y - f
		return ((e * u - b * v) / det, (a * v - d * u) / det)
	w = info.get('world')
	if not w:
		return None
	return (w[2] - y * (w[2] - w[0]), w[3] - x * (w[3] - w[1]))


def load_json(name):
	with open(os.path.join(QDB, 'data', name), encoding='utf-8') as fh:
		return json.load(fh)


def read_doors():
	with open(os.path.join(REPO, 'addon', 'NakisEmber', 'Side.lua'), encoding='utf-8') as fh:
		body = re.search(r'S\.DOORS = \{(.*?)\n\}', fh.read(), re.S).group(1)
	return {int(k): [int(m), float(x), float(y)] for k, m, x, y in
	        re.findall(r'\[(\d+)\] = \{ (\d+), ([\d.]+), ([\d.]+) \}', body)}


def fdb_doors():
	"""forever-db's entrance table by dungeon name (QuestieDB), 0-100."""
	try:
		import read_foreverdb
		f = read_foreverdb.read(os.path.join(QDB, '.sources', 'foreverdb'), {'dng'})
	except (FileNotFoundError, ImportError):
		return {}
	out = {}
	for v in f['dng'].values():
		if isinstance(v, list) and len(v) >= 3 and isinstance(v[2], list) and len(v[2]) >= 3:
			out.setdefault(v[0], [int(v[2][0]), round(v[2][1] / 10, 1), round(v[2][2] / 10, 1)])
	return out


def pick_route(r):
	"""One route per wing. Several built-in routes (Maraudon's sides, Stratholme's halves): the
	"both" one when there is one, else all of them joined in order."""
	if isinstance(r, dict) or not r:
		return r or {}
	for x in r:
		if str(x.get('id', '')).endswith(':both'):
			return x
	out = {'stops': [], 'paths': [], 'links': []}
	for x in r:
		for k in out:
			out[k] += x.get(k) or []
	return out


def plain(name):
	return re.sub(r'[^a-z]', '', (name or '').lower())


TOP_LEVEL = 60


def for_forever(q):
	"""Can anyone here be high enough to take it? One quest of our data asks for level 100 (79365, a shaman's): a leftover of
	the client's, and a page would offer it for good."""
	return (q.get('min_level') or 0) <= TOP_LEVEL


def shown(q):
	"""Does this quest belong on a dungeon's page? Forever has it, it is not a holiday or a daily
	(one you can do again still counts), and the live server did not say it is closed. A quest AllTheThings' Forever list lacks still
	counts when the server itself answers for it (raid and endgame quests)."""
	flags = set(q.get('flags') or ())
	if flags & {'event', 'daily'} or q.get('open') is False or q.get('in_client') is False or q.get('class_unknown') or not for_forever(q):
		return False
	if 'vanilla_only' in flags:
		return q.get('open') is True and q.get('set_aside') in ('endgame', 'check_in_game')
	return not q.get('set_aside')


MANY_BOSSES = 3      # an item more bosses than this drop is found all over the place


CITIES = {1453, 1454, 1455, 1456, 1457, 1458}      # Stormwind, Orgrimmar, Ironforge, Thunder Bluff, Darnassus, Undercity


def first(pts, fallback=None):
	"""The spot to name: a spot on a city's own map before the same place on the zone around it
	(Ironforge lies on Dun Morogh's map too, and "in Ironforge" is what a player looks for)."""
	pts = [p for p in pts or [] if p] or ([fallback] if fallback else [])
	return next((p for p in pts if p[0] in CITIES), pts[0] if pts else None)


CITY_SIDE = {1453: 'A', 1455: 'A', 1457: 'A', 1454: 'H', 1456: 'H', 1458: 'H'}


def enemy(pos, q):
	"""Is this spot in the other side's capital, for a quest that is one side's own?"""
	f = q.get('faction')
	return f in ('A', 'H') and bool(pos) and CITY_SIDE.get(pos[0]) not in (None, f)


def stands(pts, pos, tol=2.0):
	"""Does one of `pts` lie on `pos`'s map within `tol` of it?"""
	return any(p and p[0] == pos[0] and abs(p[1] - pos[1]) <= tol and abs(p[2] - pos[2]) <= tol for p in pts or [])


def near(pts, ref):
	"""The spot of `pts` on `ref`'s own map, the nearest one, or None: a quest's taker that is the giver
	too (or stands by the giver) is named where the giver is, not at another of its spawns or on the
	continent map."""
	if not ref:
		return None
	same = [p for p in pts or [] if p and p[0] == ref[0]]
	return min(same, key=lambda p: (p[1] - ref[1]) ** 2 + (p[2] - ref[2]) ** 2) if same else None


class Facts:
	"""Everything the builders ask about a quest in a dungeon, from questdb's data."""

	def __init__(self, quests, npcs, objects, items, dng=None):
		self.quests, self.npcs, self.objects, self.items = quests, npcs, objects, items or {}
		self.dng = dng or {}
		self.inside = self.dng.get('inside') or {}
		self.names = self.dng.get('names') or {}

	def name(self, tag):
		kind, _, i = str(tag).partition(':')
		rec = {'npc': self.npcs, 'object': self.objects, 'item': self.items}.get(kind, {}).get(i) or {}
		return rec.get('name') or self.names.get(tag)

	def is_inside(self, tag, iid=None):
		"""Is this NPC or object inside an instance (this one, when given)?"""
		at = self.inside.get(tag)
		if at is None:
			kind, _, i = str(tag).partition(':')
			rec = {'npc': self.npcs, 'object': self.objects}.get(kind, {}).get(i) or {}
			return bool(rec.get('inside')) and iid is None
		return iid is None or str(iid) in at

	def spot(self, tag):
		"""Its spot on an outdoor map, or None (the door standing in for an inside spot is no spot)."""
		kind, _, i = str(tag).partition(':')
		rec = {'npc': self.npcs, 'object': self.objects}.get(kind, {}).get(i) or {}
		if rec.get('inside') or rec.get('pos_source') == 'foreverdb-door' or tag in self.inside:
			return None
		return (rec.get('pos') or [None])[0]

	def spots(self, tag):
		"""Every spot of an NPC or object on an outdoor map (none for one inside, or a door standing in)."""
		kind, _, i = str(tag).partition(':')
		rec = {'npc': self.npcs, 'object': self.objects}.get(kind, {}).get(i) or {}
		if rec.get('inside') or rec.get('pos_source') == 'foreverdb-door' or tag in self.inside:
			return []
		return [p for p in rec.get('pos') or [] if p]

	def home(self, tag, iid):
		"""None when this NPC or object is inside `iid` (or nobody knows which instance it is in);
		else the instance it is inside instead."""
		at = self.inside.get(tag) or {}
		if not at or iid is None or str(iid) in at:
			return None
		return int(sorted(at, key=int)[0])

	def sources(self, item):
		rec = self.items.get(str(item)) or {}
		return [t for t in (rec.get('sources') or {}) if str(t).startswith(('npc:', 'object:'))]

	def giver(self, q, stops=(), iid=None):
		"""{kind = outside | inside | drop | unknown, name, pos, item, stops, in}: where a quest starts.
		`in` is another instance's id when it starts inside that one, not inside `iid`."""
		tags = [t for t in q.get('start') or [] if str(t).startswith(('npc:', 'object:'))]
		ends = set(q.get('end') or [])
		for t in q.get('start') or []:
			if not str(t).startswith('item:'):
				continue
			srcs = self.sources(t[5:])
			inner = [s for s in srcs if self.is_inside(s) or by_stop(stops, s, self)]
			if inner:      # it drops in there: that is where the quest starts
				at = sorted({st['id'] for s in inner for st in by_stop(stops, s, self)})
				away = {self.home(s, iid) for s in inner}
				return {'kind': 'drop', 'item': int(t[5:]), 'name': self.name(t), 'stops': at,
				        'from': sorted({self.name(s) for s in inner if self.name(s)}),
				        'in': None if (at or None in away) else sorted(away)[0], 'guess': bool(q.get('start_guess'))}
			outer = [s for s in srcs if self.spot(s)]
			if outer and not [x for x in tags if x not in ends and self.spot(x)]:
				return {'kind': 'drop', 'item': int(t[5:]), 'name': self.name(t), 'stops': [],
				        'from': sorted({self.name(s) for s in outer if self.name(s)}), 'pos': self.spot(outer[0])}
		real = [t for t in tags if t not in ends] or tags
		cands = [t for t in real if self.spot(t)]
		if cands:
			# the one who stands where the quest's own start spot is, not in the other side's capital
			ok = [t for t in cands if not enemy(first(self.spots(t)), q)] or cands
			pts = [p for p in q.get('start_pos') or [] if p and not enemy(p, q)]
			pick = next((t for t in ok if any(stands(self.spots(t), p) for p in pts)), ok[0])
			here = [p for p in pts if stands(self.spots(pick), p)]
			return {'kind': 'outside', 'name': self.name(pick), 'pos': first(here, first(self.spots(pick), self.spot(pick))), 'tag': pick}
		for t in real:
			if self.is_inside(t):
				return {'kind': 'inside', 'name': self.name(t), 'stops': sorted({st['id'] for st in by_stop(stops, t, self)}), 'tag': t,
				        'in': self.home(t, iid)}
		if q.get('start_pos') and not real:
			return {'kind': 'outside', 'name': None, 'pos': first(q['start_pos'])}
		# (A quest nobody gives whose one task is a thing a boss has is NOT taken to start from that
		# thing: some do, like Elder Knowledge, and some have a giver nobody has recorded yet, like
		# The Man in the Iron Chains. Without the server's start item and a loot sighting it stays unknown.)
		return {'kind': 'unknown', 'name': self.name(real[0]) if real else None}

	def taker(self, q, stops=(), iid=None):
		tags = [t for t in q.get('end') or [] if str(t).startswith(('npc:', 'object:'))]
		for t in tags:
			if self.spot(t):
				ends = [p for p in q.get('end_pos') or [] if p and not enemy(p, q)] or q.get('end_pos')
				pos = near(ends, first([p for p in q.get('start_pos') or [] if p and not enemy(p, q)])) or first(ends, self.spot(t))
				return {'kind': 'outside', 'name': self.name(t), 'pos': pos, 'tag': t}
		for t in tags:
			if self.is_inside(t):
				return {'kind': 'inside', 'name': self.name(t), 'stops': sorted({st['id'] for st in by_stop(stops, t, self)}), 'tag': t,
				        'in': self.home(t, iid)}
		return {'kind': 'unknown', 'name': self.name(tags[0]) if tags else None}

	def work(self, q, iid, stops=()):
		"""Where a quest's work is, seen from instance `iid`: {stops = [stop ids], inside = some of
		it is in here but at no one boss, outside = some of it is outdoors, unknown = n objectives
		nobody can place}."""
		out = {'stops': [], 'inside': False, 'outside': False, 'unknown': 0}
		ends = set(q.get('end') or [])
		for o in q.get('objectives') or []:
			t = str(o.get('target') or '')
			if o.get('extra') or t in ends:      # the one who takes it is no work of its own
				continue
			if t.startswith('item:'):
				who = self.sources(t[5:]) + [s for s in o.get('from') or [] if str(s).startswith(('npc:', 'object:'))]
			elif t.startswith(('npc:', 'object:')):
				who = [t]
			else:
				who = []
			hit = sorted({st['id'] for w in who for st in by_stop(stops, w, self)})
			here = [w for w in who if self.is_inside(w, iid)]
			if t.startswith('item:') and len(who) > MANY_BOSSES and all(
					w.startswith('npc:') and str((self.npcs.get(w[4:]) or {}).get('rank')) == '3' for w in who):
				out['many'] = True        # more bosses than that drop it, and nothing else does (the stops may not name them all)
				continue
			if t.startswith('item:') and hit:
				# a thing the trash drops too, or most of the bosses: no one boss is where it is
				others = [w for w in here if not by_stop(stops, w, self)]
				if others or len(hit) > MANY_BOSSES:
					if len(hit) > MANY_BOSSES and not others:
						out['many'] = True            # most of the bosses carry it: no one stop is its place
					hit = []
			if hit:
				out['stops'] += [s for s in hit if s not in out['stops']]
			elif here:
				out['inside'] = True
			elif [w for w in who if self.spot(w)]:
				out['outside'] = True
			elif not [w for w in who if self.is_inside(w)]:
				out['unknown'] += 1
		return out


# An NPC the quest data names one way and the route's stop another (Krol'dok's boss: the stop says Overseer).
STOP_NAMES = {'overlordmugg': 'overseermugg', 'arugal': 'archmagearugal'}


def by_stop(stops, tag, facts):
	"""The stops this NPC is the boss of: by the game's own id where players fought it, else by name."""
	kind, _, i = str(tag).partition(':')
	if kind != 'npc':
		return []
	name = plain(facts.name(tag))
	name = STOP_NAMES.get(name, name)
	return [st for st in stops if (i.isdigit() and int(i) in st.get('npcs', ())) or (name and name in st.get('names', ()))]


def number_of(encs, name, iid, bosses):
	"""Which of a boss's numbers a kill in this dungeon carries. The game lists some bosses twice (the Sunken
	Temple's and Blackfathom's from an older version, too) and the source names the old one first: no kill was ever
	ticked there. It is the one players really fought him under in there; nobody did yet: the first."""
	fought = {int(e): b for e, b in (bosses or {}).items() if b.get('map') == iid}
	mine = [e for e in encs if e in fought] or [e for e, b in fought.items() if plain(b.get('name')) == plain(name)]
	return max(mine, key=lambda e: fought[e].get('kills') or 0) if mine else encs[0] if encs else None


def build_wing(fdr, d, door, bosses=None):
	"""One wing's stops, lines and links. Each stop also carries, for the builders only (never
	written out): npcs = the ids players fought under its encounter, names = its name's parts."""
	key = d['key']
	g = {'key': key, 'name': d['name'], 'lo': d['levels'][0], 'hi': d['levels'][1],
	     'floors': [int(f) for f in d['floors']]}
	if door:
		g['door'] = door
	route = pick_route((fdr.get('DefaultRoutes') or {}).get(key))
	stops, seen = [], set()
	for s in route.get('stops') or []:
		kind = s.get('kind')
		if kind not in ('boss', 'optional', 'rare'):
			continue
		encs = [int(e) for e in s.get('encounters') or []]
		# a fight with two bosses is one encounter id under two names (Mograine and Whitemane in the
		# Cathedral): each keeps its own stop
		ident = (encs[0], plain(s.get('name'))) if encs else s.get('name')
		if ident in seen:
			continue
		seen.add(ident)
		stop = {'id': f'{key}:{len(stops) + 1}', 'kind': kind, 'name': s.get('name'), 'floor': int(s['floor']),
		        'x': pct(s['x']), 'y': pct(s['y']), 'ok': False, 'src': 'fdr'}
		if encs:
			stop['enc'] = number_of(encs, s.get('name'), d['instanceID'], bosses)
		if kind != 'boss':
			stop['optional'] = True
		# who it is, for joining quests to it
		stop['names'] = {plain(p) for p in re.split(r'\s*(?:&|,| and )\s*', s.get('name') or '') if plain(p)}
		stop['npcs'] = set()
		world = to_world(fdr.get('Floors'), s['floor'], float(s['x']), float(s['y']))
		for e in encs:
			b = (bosses or {}).get(str(e)) or (bosses or {}).get(e)
			if not b or b.get('map') != d['instanceID']:
				continue
			stop['npcs'] |= {int(n) for n in b.get('npcs') or []}
			if world and any(((p[0] - world[0]) ** 2 + (p[1] - world[1]) ** 2) ** 0.5 <= SEEN_YARDS for p in b.get('pts') or []):
				stop['seen'] = True
		stops.append(stop)
	g['stops'] = stops
	paths = {}
	for p in route.get('paths') or []:
		if p.get('kind') in ('main', 'side'):
			paths.setdefault(int(p['floor']), []).append(
				{'kind': p['kind'], 'ok': False, 'src': 'fdr', 'pts': thin(p.get('pts') or [])})
	g['paths'] = paths
	g['links'] = [{'from': int(l['floor']), 'to': int(l['to']), 'x': pct(l['x']), 'y': pct(l['y'])}
	              for l in route.get('links') or [] if l.get('to')]
	return g


# Where you step out of the portal, by the 1.12 server's own table, and for Blackrock Spire by Bodley too, who
# players saw beside it at 32.3, 25.9. The entrance list has the Spire 110 yards further east, and one spot for
# each two of the Scarlet Monastery's four doors.
DOOR_FIX = {
	'Lower Blackrock Spire': (1428, 32.8, 25.3), 'Upper Blackrock Spire': (1428, 32.8, 25.3), 'Blackwing Lair': (1428, 32.8, 25.3),
	'Scarlet Monastery: Graveyard': (1420, 84.9, 30.6), 'Scarlet Monastery: Cathedral': (1420, 85.4, 30.6),
	'Scarlet Monastery: Armory': (1420, 85.6, 31.6), 'Scarlet Monastery: Library': (1420, 85.3, 32.1),
}


# A second way in, by instance: its spot out in the world, the key it takes, the floor it leads to and what
# players call the two halves. The gate stands at 41.4, 17.7 in the 1.12 server's table and at 41.5, 17.7 in
# QuestieDB's; the key's row above says where it comes from.
SIDE_DOOR = {
	329: {'map': 1423, 'x': 41.4, 'y': 17.7, 'ok': False, 'src': 'cmangos', 'key': 12382, 'floor': 318,
	      'to': 'undead side', 'other': 'living side', 'drop': 'Magistrate Barthilas drops it inside.'},
}


def door_of(fdr, d, iid, journal, portals, known, fdb, ours, journal_name):
	"""{map, x, y, ok, src} for a wing's way in, the surest source first."""
	key, name = d['key'], d['name']
	if name in DOOR_FIX:
		m, x, y = DOOR_FIX[name]
		return {'map': m, 'x': x, 'y': y, 'ok': False, 'src': 'cmangos'}
	e = (fdr.get('Entrances') or {}).get(key)
	portal = next((v for k, v in sorted((k, v) for k, v in portals.items() if isinstance(k, int))
	               if v.get('key') == key), None)
	if e:
		return {'map': int(e['map']), 'x': pct(e['x']), 'y': pct(e['y']), 'ok': False, 'src': 'fdr'}
	if portal:
		return {'map': int(portals['map']), 'x': pct(portal['x']), 'y': pct(portal['y']), 'ok': False, 'src': 'fdr'}
	if known:
		return {'map': known[0][0], 'x': known[0][1], 'y': known[0][2], 'ok': False, 'src': 'questiedb'}
	p = fdb.get(name) or fdb.get(journal_name.get(journal, ''))
	if p:
		return {'map': p[0], 'x': p[1], 'y': p[2], 'ok': False, 'src': 'foreverdb'}
	if journal in ours:
		return {'map': ours[journal][0], 'x': ours[journal][1], 'y': ours[journal][2], 'ok': False, 'src': 'ours'}
	return None


def build(fdr, quests, npcs, objects, meta, items=None, dng=None):
	"""(guides, missing, per-quest facts). `dng` is questdb/data/dungeons.json; without it a quest
	belongs where its `instance` says and a boss is known by its name alone."""
	dng = dng or {}
	facts = Facts(quests, npcs, objects, items, dng)
	ours, fdb = read_doors(), ({} if dng else fdb_doors())
	known = {int(i): d.get('doors') or [] for i, d in (dng.get('instances') or {}).items()}
	journal_name = {int(k): v for k, v in (meta.get('instances') or {}).items()}
	by_inst = {}
	for qid, q in quests.items():
		if not shown(q) and not (not dng and q.get('instance') and not q.get('set_aside')):
			continue
		if q.get('dungeons'):
			for iid in q['dungeons']:
				by_inst.setdefault(int(iid), []).append(int(qid))
		elif q.get('instance'):
			by_inst.setdefault(('j', int(q['instance'])), []).append(int(qid))
	wings = {}
	for d in fdr['Dungeons']:
		wings.setdefault(int(d['instanceID']), []).append(d)
	guides, missing, per_quest = {}, {'doors': [], 'givers': []}, {}
	for iid, ds in wings.items():
		journal = JOURNAL_OF.get(iid, iid)
		# our quests carry the journal id (BRD is 228 there, while 230 is Dire Maul's), never mix the two
		qids = sorted(set(by_inst.get(iid, []) + by_inst.get(('j', journal), [])))
		portals = (fdr.get('WingPortals') or {}).get(iid) or {}
		parts = []
		for d in ds:
			door = door_of(fdr, d, iid, journal, portals, known.get(iid), fdb, ours, journal_name)
			if not door:
				missing['doors'].append(d['name'])
			parts.append(build_wing(fdr, d, door, dng.get('bosses')))
		stops = [st for w in parts for st in w['stops']]
		before, unplaced, loot, inside_q = [], [], [], []
		for qid in qids:
			q = quests[str(qid)]
			f = {'giver': facts.giver(q, stops, iid), 'taker': facts.taker(q, stops, iid), 'work': facts.work(q, iid, stops)}
			per_quest.setdefault(qid, {})[iid] = f
			for sid in f['work']['stops']:
				st = next(s for s in stops if s['id'] == sid)
				if qid not in st.setdefault('quests', []):
					st['quests'].append(qid)
			kind = f['giver']['kind']
			if kind == 'outside' or (kind == 'drop' and f['giver'].get('pos')) or f['giver'].get('in'):
				before.append(qid)       # picked up out in the world, or inside another dungeon
			elif kind == 'drop' or (kind == 'unknown' and not q.get('start') and f['work']['stops']):
				loot.append(qid)
			elif kind == 'inside':
				inside_q.append(qid)
			else:
				unplaced.append(qid)
				missing['givers'].append((ds[0]['name'], qid, q.get('name')))
		for st in stops:
			st.pop('names', None)
			st.pop('npcs', None)
		if len(parts) == 1:
			g = parts[0]
		else:
			# one instance, several wings (Scarlet Monastery, Dire Maul, Blackrock Spire)
			g = {'name': journal_name.get(journal) or parts[0]['name'],
			     'lo': min(w['lo'] for w in parts), 'hi': max(w['hi'] for w in parts), 'wings': parts}
		g['journal'] = journal
		if iid in SIDE_DOOR:
			g['side'] = dict(SIDE_DOOR[iid])
		if any(d.get('raid') for d in ds):
			g['raid'] = True
		g['quests'] = qids
		g['before'] = {'quests': before, 'keys': [dict(k) for k in KEYS.get(iid, [])]}
		g['unplaced'] = unplaced
		if loot:
			g['loot'] = loot
		if inside_q:
			g['inside'] = inside_q
		guides[iid] = g
	return guides, missing, per_quest


def recorded_runs():
	"""Every recorded/*.json's dungeon runs, merged: {instanceID: {doors, bosses, wtrail}}."""
	import glob
	out = {}
	for f in sorted(glob.glob(os.path.join(QDB, 'recorded', '*.json'))):
		with open(f, encoding='utf-8') as fh:
			for iid, d in (json.load(fh).get('dungeons') or {}).items():
				m = out.setdefault(int(iid), {'doors': [], 'bosses': {}, 'wtrail': []})
				m['doors'] += d.get('doors') or []
				m['wtrail'] += [p for p in d.get('wtrail') or [] if p not in m['wtrail']]
				for enc, b in (d.get('bosses') or {}).items():
					mb = m['bosses'].setdefault(int(enc), {'spots': [], 'order': [], 'wspots': []})
					mb['spots'] += b.get('spots') or []
					mb['order'] += b.get('order') or []
					mb['wspots'] += [p for p in b.get('wspots') or [] if p not in mb['wspots']]
	return out


def mean(spots):
	return [spots[0][0], round(sum(s[1] for s in spots) / len(spots), 1), round(sum(s[2] for s in spots) / len(spots), 1)]


WALK_YARDS = 60      # a recorded kill this near a stop's spot confirms the stop (the boss moves about a little)
DOOR_YARDS = 150     # the last outdoor spot before the loading screen is a few seconds old: it confirms a door this near
DISAGREE = []        # what a recorded run put somewhere else than the guide says: [(dungeon, what, yards)]


def _world_of(map_id, x, y):
	"""A spot on an outdoor map (0-100) -> (continent, world x, world y), or None. From the game's map boxes."""
	global _BOXES
	if _BOXES is None:
		_BOXES = {}
		try:
			import read_foreverdb
			for r in read_foreverdb.read(os.path.join(QDB, '.sources', 'foreverdb'), {'umaa'})['umaa'].values():
				_BOXES.setdefault(r[0], r)
		except (FileNotFoundError, ImportError, KeyError):
			pass
	b = _BOXES.get(map_id)
	if not b or b[1] not in (0, 1):
		return None
	x0, y0, _z0, x1, y1, _z1 = b[7:13]
	return (b[1], x1 - (y / 100) * (x1 - x0), y1 - (x / 100) * (y1 - y0))


_BOXES = None


def _on_map(map_id, w):
	"""World yards (continent, x, y) -> [map, x, y] on that outdoor map, or None when it is off it."""
	b = _BOXES.get(map_id) if _BOXES else None
	if not b or b[1] != w[0]:
		return None
	x0, y0, _z0, x1, y1, _z1 = b[7:13]
	x, y = (y1 - w[2]) / (y1 - y0) * 100, (x1 - w[1]) / (x1 - x0) * 100
	if not (0 <= x <= 100 and 0 <= y <= 100):
		return None
	return [map_id, round(x, 1), round(y, 1)]


def _zone_door(m, have):
	"""A recorded door on a continent map (the recorder stood in the cave mouth:
	Wailing Caverns came in on Kalimdor) goes on the zone map the guide already had, so the
	book's picture and its 'in <zone>' words name the zone."""
	w = _world_of(m[0], m[1], m[2])
	b = _BOXES.get(m[0]) if _BOXES else None
	if not w or not b or b[2] != 0 or not have.get('map') or have['map'] == m[0]:
		return m
	return _on_map(have['map'], w) or m


def confirm(guides, runs, floors=None):
	"""What a recorder run saw in the game wins: the door you went in by and the spot each boss
	died take over (ok = true, src = 'recorded'). Kills are matched by encounter id. Inside a
	dungeon the client gives no map spot, so the recorder (0.2.0) keeps world yards too: a kill
	within WALK_YARDS of a stop's own spot (its floor spot turned into world yards) confirms the
	stop and leaves its spot where it is."""
	n = 0
	del DISAGREE[:]
	for iid, r in runs.items():
		g = guides.get(iid)
		if not g:
			continue
		wings = g.get('wings') or [g]
		if r['doors'] and len(wings) == 1:
			same = [d for d in r['doors'] if d[0] == r['doors'][0][0]]
			have, now = g.get('door') or {}, None
			m = _zone_door(mean(same), have)
			a = _world_of(have.get('map'), have.get('x', 0), have.get('y', 0)) if have.get('map') else None
			b = _world_of(m[0], m[1], m[2])
			if a and b and a[0] == b[0] and math.hypot(a[1] - b[1], a[2] - b[2]) <= DOOR_YARDS:
				g['door'] = dict(have, ok=True, src='recorded')    # the same door: its spot was better than a moment before the loading screen
			else:
				if a and b and a[0] == b[0]:
					DISAGREE.append((g['name'], 'door', round(math.hypot(a[1] - b[1], a[2] - b[2]))))
				g['door'] = {'map': m[0], 'x': m[1], 'y': m[2], 'ok': True, 'src': 'recorded'}
			n += 1
		for w in wings:
			for s in w['stops']:
				b = r['bosses'].get(s.get('enc'))
				if not b:
					continue
				if b['spots']:
					on = [p for p in b['spots'] if p[0] == s['floor']] or b['spots']
					m = mean([p for p in on if p[0] == on[0][0]])
					s.update({'floor': m[0], 'x': m[1], 'y': m[2], 'ok': True, 'src': 'recorded'})
					n += 1
				elif b.get('wspots') and floors:
					at = to_world(floors, s['floor'], s['x'] / 100, s['y'] / 100)
					if not at:
						continue
					dist = min(math.hypot(p[0] - at[0], p[1] - at[1]) for p in b['wspots'])
					if dist <= WALK_YARDS:
						s.update({'ok': True, 'src': 'recorded'})
						n += 1
					else:
						DISAGREE.append((g['name'] + ': ' + str(s.get('name')), 'boss', round(dist)))
	return n


STOPS = os.path.join(QDB, 'corrections', 'dungeon-stops.json')
FIELDS = ('id', 'kind', 'name', 'floor', 'x', 'y', 'enc', 'seen', 'ok', 'optional', 'side', 'talk', 'after', 'only', 'mute', 'trade')


def correct(guides, dng=None, path=STOPS):
	"""The last hand on the guides before they are written: the numbers kills carry, what
	questdb/corrections/dungeon-stops.json says by hand, the keys above, and nothing nobody reads. Doing it twice
	changes nothing, so route/stops_in_place.py can do it to the file as it stands."""
	with open(path, encoding='utf-8') as fh:
		hand = json.load(fh)['dungeons']
	left = set(hand)
	for iid, g in guides.items():
		g['before']['keys'] = [dict(k) for k in KEYS.get(iid, [])]
		for w in g.get('wings') or [g]:
			for st in w['stops']:
				if st.get('enc'):
					st['enc'] = number_of([st['enc']], st.get('name'), iid, (dng or {}).get('bosses'))
			if w['key'] in hand:
				left.discard(w['key'])
				_by_hand(w, hand[w['key']])
			w['stops'] = [_slim(st) for st in w['stops']]
			for list_ in (w.get('paths') or {}).values():
				for p in list_:
					p.pop('src', None)
					if not p.get('ok'):
						p.pop('ok', None)
	if left:
		raise ValueError(f'{os.path.basename(path)}: no such dungeon: {", ".join(sorted(left))}')
	return guides


def _by_hand(w, c):
	at = {st['id']: st for st in w['stops']}
	say = {}
	for n, f in c.get('stops', {}).items():
		f = dict(f)
		i, was, words = f"{w['key']}:{n}", f.pop('was', None), f.pop('say', None)
		if f.get('drop'):       # two who fight as one were two stops, and one kill ticked both: the card jumped
			if i in at and at.pop(i).get('name') != was:
				raise ValueError(f"dungeon-stops.json: {i} is not {was!r} any more: look at its entry again")
			continue
		if f.pop('new', None):
			at.setdefault(i, {'id': i})
		elif i not in at or at[i].get('name') not in [*(was if isinstance(was, list) else [was]), f.get('name')]:
			raise ValueError(f"dungeon-stops.json: {i} is {at.get(i, {}).get('name')!r} now, not {was!r}: look at its entry again")
		if f.get('after'):
			f['after'] = [f"{w['key']}:{k}" for k in f['after']]
		for k, v in f.items():
			if v is None:
				at[i].pop(k, None)
			else:
				at[i][k] = v
		if words:
			say[i] = words
	if 'sideWay' in c:      # in by the second door: that half's own order, and who stands somewhere else then
		w['side'].update(order=[f"{w['key']}:{n}" for n in c['sideWay']['order']], at={f"{w['key']}:{n}": xy for n, xy in c['sideWay']['at'].items()})
	order = [f"{w['key']}:{n}" for n in c['order']] if 'order' in c else [st['id'] for st in w['stops']]
	if sorted(order) != sorted(at):
		raise ValueError(f"dungeon-stops.json: {w['key']}: the order and the stops differ: {sorted(set(order) ^ set(at))}")
	w['stops'] = [at[i] for i in order]
	for k, v in (('say', {i: say[i] for i in order if i in say}), ('tips', c.get('tips'))):
		w.pop(k, None)
		if v:
			w[k] = v


def _slim(st):
	"""Only what the addon reads, in one order: it loads at login, and a table of eight fields takes half the room of
	one with nine. Whose quests a stop is for stands in Data/Side.lua (`st`), where the source's word came
	from is in this file, and "nobody walked it" goes without saying where players fought."""
	st = dict(st)
	if st.get('seen') and not st.get('ok'):
		st.pop('ok', None)
	if st.get('kind') in ('optional', 'rare'):
		st.pop('optional', None)
	return {k: st[k] for k in FIELDS if k in st}


WAYS = os.path.join(QDB, 'data', 'dungeon-ways.json')
APART = ('paths', 'links', 'unplaced', 'loot', 'inside')


def lighten(guides, path=WAYS):
	"""Takes out what the addon never reads (the lines through every floor, the ways between floors, givers without a
	place): 8,000 numbers, held from login on. They stay in questdb/data/dungeon-ways.json for our own tools:
	`heavy` puts them back. Guides that have none any more leave that file as it is."""
	kept = {}
	for iid, g in guides.items():
		for w in [g] + (g.get('wings') or []):
			mine = {k: w.pop(k) for k in APART if k in w}
			if w is g and (g.get('before') or {}).get('quests') is not None:
				mine['before'] = g['before'].pop('quests')
			if any(mine.values()):
				kept[w.get('key') or str(iid)] = {k: v for k, v in mine.items() if v}
	if kept:
		with open(path, 'w', encoding='utf-8', newline='\n') as fh:
			fh.write('{\n"_about": "Made by route/build_dungeons.py. Lines through the floors of every dungeon and the ways between them: Forever Dungeon Routes by Checkov23 (GPL v3 or later). The addon does not read them.",\n' + ',\n'.join(f'{json.dumps(k)}: {json.dumps(v, ensure_ascii=False, separators=(",", ":"))}' for k, v in sorted(kept.items())) + '\n}\n')
	return guides


def heavy(guides, path=WAYS):
	"""The guides as they stand in the addon, with the lines through their floors put back."""
	with open(path, encoding='utf-8') as fh:
		kept = json.load(fh)
	for iid, g in guides.items():
		for w in [g] + (g.get('wings') or []):
			for k, v in kept.get(w.get('key') or str(iid), {}).items():
				if k == 'before':
					g['before']['quests'] = v
				else:
					w[k] = {int(fl): lines for fl, lines in v.items()} if k == 'paths' else v
	return guides


def lua(v):
	if isinstance(v, bool):
		return 'true' if v else 'false'
	if isinstance(v, (int, float)):
		return repr(v)
	if isinstance(v, str):
		return '"' + v.replace('\\', '\\\\').replace('"', '\\"') + '"'
	if isinstance(v, list):
		return '{' + ','.join(lua(x) for x in v) + '}'
	if isinstance(v, dict):
		parts = []
		for k, x in v.items():
			if k == 'pts':
				continue
			name = f'[{k}]' if isinstance(k, int) else k if re.fullmatch(r'[A-Za-z_]\w*', k) else f'[{lua(k)}]'
			parts.append(name + '=' + lua(x))
		if 'pts' in v:
			parts += [lua(x) for x in v['pts']]
		return '{' + ','.join(parts) + '}'
	if v is None:
		return 'nil'
	raise TypeError(type(v))


def text_of(guides):
	lines = ['-- Made by route/build_dungeons.py. Do not edit by hand.',
	         '-- Boss order and boss spots: Forever Dungeon Routes by Checkov23 (GPL v3 or later,',
	         '-- see NakisEmber_QuestDB/THIRD_PARTY.md, which ships with this). Doors: Forever Dungeon Routes, QuestieDB (GPL),',
	         '-- forever-db, cMaNGOS or ours. Quests: questdb.',
	         '-- ok = true: we stood there ourselves. seen = true: players fought the boss at that spot',
	         '-- (EG Link, CC BY 4.0). Neither: not walked yet.',
	         'local _, NR = ...', 'NR.dungeonGuides = {']
	for iid in sorted(guides):
		lines.append(f'[{iid}] = {lua(guides[iid])},')
	lines.append('}')
	return '\n'.join(lines) + '\n'


def write(guides, path=OUT):
	with open(path, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write(text_of(guides))


def load_dng():
	path = os.path.join(QDB, 'data', 'dungeons.json')
	if not os.path.exists(path):
		return None
	with open(path, encoding='utf-8') as fh:
		return json.load(fh)


def everything():
	"""(guides, missing, per-quest facts, dng) from the data on disk; build_side.py asks for it too."""
	fdr = load_fdr()
	dng = load_dng()
	guides, missing, per_quest = build(fdr, load_json('quests.json'), load_json('npcs.json'), load_json('objects.json'),
	                                   load_json('meta.json'), load_json('items.json'), dng)
	confirmed = confirm(guides, recorded_runs(), fdr.get('Floors'))
	return guides, missing, per_quest, dng, confirmed


def main():
	guides, missing, per_quest, dng, confirmed = everything()
	n_quests = sum(len(g['quests']) for g in guides.values())
	lighten(correct(guides, dng))
	write(guides)
	all_stops = [s for g in guides.values() for w in g.get('wings') or [g] for s in w['stops']]
	print(f"wrote {len(guides)} dungeons and raids, {len(all_stops)} stops ({sum(1 for s in all_stops if s.get('seen'))} seen by players, "
	      f"{sum(1 for s in all_stops if s.get('ok'))} walked by us), {n_quests} quest lines; "
	      f"doors missing: {', '.join(missing['doors']) or 'none'}; unplaced givers: {len(missing['givers'])}; "
	      f"confirmed by recorder runs: {confirmed}")
	for who, what, yards in DISAGREE:
		print(f"  recorder disagrees: {who} {what} is {yards} yards from where the guide has it")
	return guides, missing


if __name__ == '__main__':
	main()
