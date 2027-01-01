"""forever_recorded.py: what players really looted in Forever, from the TinyDB addon's recorded data.

Used by build_farm_drops.py. Reads questdb/.sources/tinydb/Recorded.lua (TinyDB,
copyright (c) 2026 Tiny Elf, GPL-3.0-or-later, its recorded data included; gitignored). Our 2004 loot
tables (cMaNGOS) know nothing Forever added or changed; these are bodies opened in the live game.

How the two are put together, `chance()`:
  * a drop both know: the table's chance is worth PRIOR bodies, the recorded bodies count as themselves,
    so 10 bodies barely move it and 500 decide it;
  * the table expects MISSING or more of them from the bodies opened and none ever dropped: gone from Forever;
  * a drop only the recordings know: seen / opened from ENOUGH bodies up, otherwise no number at all
    ("drops it", never a made-up percent).
"""
import collections
import os

PRIOR = 50
MISSING = 7        # expected 7 and saw none: about 1 in 1,000 by bad luck
ENOUGH = 20
RANK = {None: 0, False: 0, 'elite': 1, 'rareelite': 2, 'worldboss': 3, 'rare': 4}


def _py(lua_type, o):
	if lua_type(o) == 'table':
		return {k: _py(lua_type, v) for k, v in o.items()}
	return o


def load(src_dir):
	"""{table name: plain dicts}, or None when the file (or lupa) is not there"""
	path = os.path.join(src_dir, 'tinydb', 'Recorded.lua')
	if not os.path.exists(path):
		return None
	from lupa import lua51
	lua = lua51.LuaRuntime(unpack_returned_tuples=True, encoding='latin-1', register_eval=False)
	# the file only fills tables: give it nothing else to reach
	lua.execute('''TinyDB = setmetatable({}, { __index = function(t, k) local v = {} rawset(t, k, v) return v end })''')
	with open(path, encoding='latin-1') as fh:
		lua.execute(fh.read())
	T = lua.globals().TinyDB
	out = collections.defaultdict(dict)
	for k in T.keys():
		out[k] = _py(lua51.lua_type, T[k])
	return out


def text(s):
	"""the file is UTF-8, read as latin-1 so nothing in it can fail"""
	return s.encode('latin-1').decode('utf-8', 'replace') if isinstance(s, str) else s


def seq(t):
	return [t[k] for k in sorted(t)] if isinstance(t, dict) else (t or [])


class Recorded:
	def __init__(self, raw):
		self.raw = raw
		self.opened = raw['looted']
		self.by = collections.defaultdict(dict)        # item -> {(how, id): count}
		how = {'npc': 'u', 'skin': 's', 'pick': 'p', 'obj': 'o', 'item': 'C', 'fish': 'h'}
		for it, srcs in raw['drops'].items():
			for ref, n in srcs.items():
				h, _, i = ref.partition(':')
				if h in how and i.isdigit():
					self.by[it][(how[h], int(i))] = n
		# what forever_counts.py adds: empty until it does
		self.has = collections.defaultdict(set)        # creature -> items this file saw on it
		for it, srcs in self.by.items():
			for h, i in srcs:
				if h == 'u':
					self.has[i].add(it)
		self.hush, self.told = set(), {}               # quest items the other counts leave out, and the bodies that did tell
		self.fresh = set()                             # (item, how, id) only the other counts saw
		self.once = collections.defaultdict(list)      # item -> bodies it was seen in a single time
		self.liked, self.shops, self.fished, self.item_names = set(), {}, {}, {}
		self.rolls = collections.defaultdict(list)     # boss -> [(quality from, kills, {item: times it was rolled for})]
		self.npcs = {}
		for i, v in raw['npcs'].items():
			if v.get(1):
				spots = {m: [(p[1], p[2]) for p in seq(l)] for m, l in (v.get(2) or {}).items()}
				self.npcs[i] = (text(v[1]), spots, v.get(3) or 0, v.get(4) or v.get(3) or 0, RANK.get(v.get(5), 0))
		self.objects = {i: (text(v[1]), {m: [(p[1], p[2]) for p in seq(l)] for m, l in (v.get(2) or {}).items()})
			for i, v in raw['objects'].items() if v.get(1)}
		self.inside, self.bosses = {}, set()          # creature -> the dungeon it was killed in
		for d in raw['dungeons'].values():
			for i, k in (d.get('kills') or {}).items():
				self.inside[i] = text(d['name'])
				if k.get('boss'):
					self.bosses.add(i)

	def bodies(self, how, i, item=None):
		"""bodies opened; for an item, only those that would have told of it"""
		return (self.told if item in self.hush else self.opened).get({'u': 'npc', 's': 'skin', 'p': 'pick', 'o': 'obj', 'C': 'item', 'h': 'fish'}[how] + f':{i}', 0)

	def place(self, i):
		"""(zone: uiMap id, or a dungeon's name; places it was seen there) of a creature"""
		if i in self.inside:
			return self.inside[i], 0
		spots = self.npcs.get(i, (0, {}))[1]
		if not spots:
			return None, 0
		m = max(spots, key=lambda k: (len(spots[k]), -k))
		return m, len(spots[m])

	def chance(self, item, how, i, table, quality=0):
		"""the chance (percent) that body gives the item; None: it does, how often is not known; False: gone"""
		n = self.bodies(how, i, item)
		seen = min(self.by.get(item, {}).get((how, i), 0), n)
		for at, kills, got in self.rolls.get(i, ()) if how == 'u' else ():
			if quality >= at:
				n, seen = n + kills, seen + min(got.get(item, 0), kills)
		if table is None:
			return round(100 * seen / n, 2) if n >= ENOUGH and seen else None
		if not seen and n * table / 100 >= MISSING:
			return False
		return (100 * seen + PRIOR * table) / (n + PRIOR) if n else table


def read(src_dir):
	raw = load(src_dir)
	return Recorded(raw) if raw else None
