"""forever_counts.py: two more records of what players really met in Forever, laid onto forever_recorded.py's.

Used by build_farm_drops.py (`add`). Reads, both gitignored:
  questdb/.sources/droptables/shared.json, quest-items.json   Drop Tables (https://github.com/valcheffnet/DropTables,
      data CC BY-SA 4.0, "Forever Drop Tables contributors"): kills, bodies with loot, bodies opened and what was in
      them, and skinnings. Counts and ids only, none of its names (nor its code).
  questdb/.sources/eglink   EG Link output (CC BY 4.0, data from Efficient Games, https://efficient.games): creatures'
      names, levels, ranks and where they died; what vendors sell; chests, nodes and boxes opened; the items bosses
      put up for a roll; the names of items the client's tables leave blank. Its bodies are in Drop Tables already, so
      they are not counted again here.

What a count says, and what it doesn't:
  * Only kills made alone count for a body's loot: in a group the best of it goes to a roll or to somebody else.
  * All of them count what was in the bodies opened, and an empty body can't be opened. A chance per KILL needs the
    share that had anything: EG Link's, which sets the bodies the game said nothing about aside (91% over 17,060
    kills). Drop Tables' own share is not used: it says 79% for the same foes, 55% for one that EG Link found full
    11 times in 11. A foe with few looked-at bodies leans on the usual share (LOOKED).
  * Quest items were left out of Drop Tables on purpose: its bodies say nothing about them (`told`).
  * A boss's rolls count for items at or over the group's threshold only.
"""
import collections
import glob
import json
import os

from forever_recorded import RANK
from farm_sources import INSTANCES

USUAL, LOOKED = 0.91, 20   # the usual share of bodies with loot, and how many bodies that guess is worth
STRAY = 2             # a drop nothing else knows needs this many sightings: one may be somebody else's body
SAME = 1.0            # map percent: two deaths this close are one place
CLASS = {'normal': None, 'elite': 'elite', 'rare': 'rare', 'rareelite': 'rareelite', 'worldboss': 'worldboss'}
WORLD = {0, 1, 2991}  # Eastern Kingdoms, Kalimdor, Zephras Isle: every other map number is an instance


def _json(path):
	try:
		with open(path, encoding='utf-8') as fh:
			return json.load(fh)
	except FileNotFoundError:
		return {}


class EG:
	"""every build's folder of the live game, added up; for names and ranks the newest build wins"""
	def __init__(self, root):
		self.creatures, self.vendors, self.objects = {}, collections.defaultdict(set), {}
		self.vendor_names, self.windows = {}, collections.Counter()
		self.items = collections.defaultdict(collections.Counter)      # source -> {item: windows it was in}
		self.rolls, self.bosses, self.item_names = {}, {}, {}
		self.looked = collections.defaultdict(lambda: [0, 0])          # creature -> [bodies with loot, bodies looked at], alone
		for d in sorted(glob.glob(os.path.join(root, 'data', 'wowf', '*', ''))):
			for i, c in _json(d + 'creatures.json').get('creatures', {}).items():
				self._creature(int(i), c)
			for i, v in _json(d + 'vendors.json').get('vendors', {}).items():
				self.vendors[int(i)] |= {x['itemId'] for x in (v.get('entries') or {}).values() if x.get('itemId')}
				self._name(self.vendor_names, int(i), v.get('name'))
			seen = _json(d + 'npcs.json')
			for part in ('approached', 'objects'):
				for i, o in (seen.get(part) or {}).items():
					r = self.objects.setdefault(int(i), ['', collections.defaultdict(list)])
					r[0] = o['name'] if o.get('name') and o['name'].isascii() else r[0]
					self._places(r[1], o.get('positions'))
			loot = _json(d + 'loot.json')
			for key, s in (loot.get('sources') or {}).items():
				self._window(key, s)
			for key, k in (loot.get('kills') or {}).items():
				if key.startswith('npc:') and '|group' not in key:
					n = (k.get('deaths') or 0) - (k.get('unknown') or 0)
					r = self.looked[int(key.split('|')[0][4:])]
					r[0], r[1] = r[0] + n - (k.get('empty') or 0), r[1] + n
			for key, r in (loot.get('rolls') or {}).items():
				enc, _, at = key.partition('|threshold:')
				if at.isdigit():
					n, got = self.rolls.setdefault((int(enc.split(':')[1]), int(at)), [0, collections.Counter()])
					self.rolls[(int(enc.split(':')[1]), int(at))][0] = n + (r.get('kills') or 0) + (r.get('unconfirmed') or 0)
					for i, x in (r.get('items') or {}).items():
						got[int(i)] += x.get('drops') or 0
			for i, e in _json(d + 'encounters.json').get('encounters', {}).items():
				if len(e.get('bosses') or ()) == 1:                  # a council's rolls belong to no one body
					self.bosses[int(i)] = int(e['bosses'][0])
			for i, v in _json(d + 'item_hotfixes.enUS.json').get('items', {}).items():
				if v.get('status') == 'valid' and v.get('name'):
					self.item_names[int(i)] = v['name']

	def some(self, i):
		"""the share of this creature's bodies that have anything on them"""
		full, n = self.looked.get(i, (0, 0))
		return (full + LOOKED * USUAL) / (n + LOOKED)

	@staticmethod
	def _name(names, i, name):
		if name and name.isascii():                              # some players' games speak Korean
			names[i] = name

	@staticmethod
	def _places(into, positions):
		for p in positions or ():
			if p.get('uiMap') and p.get('mapX') is not None and p.get('instance') in WORLD:
				x, y = round(100 * p['mapX'], 1), round(100 * p['mapY'], 1)
				if all(abs(x - a) + abs(y - b) >= SAME for a, b in into[p['uiMap']]):
					into[p['uiMap']].append((x, y))

	def _creature(self, i, c):
		r = self.creatures.setdefault(i, {'name': '', 'lv': set(), 'cls': None, 'at': collections.defaultdict(list),
			'in': collections.Counter(), 'liked': False})
		if c.get('name') and c['name'].isascii():
			r['name'] = c['name']
		r['lv'] |= {int(v) for v in c.get('levels') or () if str(v).isdigit() and int(v) > 0}
		if c.get('classifications'):
			r['cls'] = c['classifications'][-1]
		r['liked'] |= any(max(v) > 4 for v in (c.get('reactions') or {}).values() if v)       # over neutral: some side's friend
		self._places(r['at'], c.get('positions'))
		r['in'].update(p.get('instance') for p in c.get('positions') or ())

	def _window(self, key, s):
		head = key.split('|')
		if head[0].startswith('npc:') or 'group' in head or any(p.startswith(('bountiful', 'luremaster')) for p in head):
			return
		self.windows[head[0]] += s.get('windows') or 0
		for i, x in (s.get('items') or {}).items():
			if not x.get('quest'):
				self.items[head[0]][int(i)] += x.get('drops') or 0


def add(R, src_dir):
	"""Lay both onto the recordings `R` (forever_recorded.Recorded), in place; returns what it did."""
	did = collections.Counter()
	root = os.path.join(src_dir, 'eglink')
	eg = EG(root) if os.path.isdir(os.path.join(root, 'data', 'wowf')) else None
	if eg:                                          # what TinyDB saw, as chances per kill
		for i, its in R.has.items():
			part = eg.some(i)
			for it in its:
				R.by[it][('u', i)] *= part
	shared = _json(os.path.join(src_dir, 'droptables', 'shared.json')).get('mobs') or {}
	if shared:
		R.hush = set(_json(os.path.join(src_dir, 'droptables', 'quest-items.json'))['items'])
		R.told = dict(R.opened)                     # bodies that would have told of a quest item: TinyDB's
		for i, m in shared.items():
			b = (m.get('buckets') or {}).get('1')
			if b:
				part = eg.some(int(i)) if eg else USUAL
				_count(R, 'u', int(i), b.get('opened') or 0, {int(k): v['drops'] * part for k, v in (b.get('items') or {}).items()}, did, part)
		for i, m in shared.items():
			s = m.get('skins')
			if s:
				_count(R, 's', int(i), s['skinned'], {int(k): v['drops'] for k, v in s['items'].items()}, did, 1.0)
	if eg:
		_eg(R, eg, did)
	return did


def _count(R, how, i, n, got, did, some):
	if not n:
		return
	key = {'u': 'npc', 's': 'skin', 'o': 'obj', 'C': 'item'}[how] + f':{i}'
	R.opened[key] = R.opened.get(key, 0) + n
	did['bodies' if how == 'u' else 'skinned' if how == 's' else 'chests and boxes'] += n
	for it, seen in got.items():
		have = R.by[it].get((how, i))
		if have is None:
			if seen < STRAY * some:
				R.once[it].append((how, i))
				continue
			R.fresh.add((it, how, i))
		R.by[it][(how, i)] = (have or 0) + seen


def _eg(R, eg, did):
	for i, c in eg.creatures.items():
		if not c['name']:
			continue
		inside = [m for m, n in c['in'].most_common() if m is not None]
		if i not in R.npcs:
			if not c['lv']:
				continue
			R.npcs[i] = (c['name'], {}, min(c['lv']), max(c['lv']), RANK.get(CLASS.get(c['cls']), 0))
			did['creatures'] += 1
		if c['liked']:
			R.liked.add(i)
		if inside and inside[0] not in WORLD and inside[0] in INSTANCES and i not in R.inside:
			R.inside[i] = INSTANCES[inside[0]]
			continue
		name, spots, lo, hi, rank = R.npcs[i]
		for m, pts in c['at'].items():
			have = spots.setdefault(m, [])
			for x, y in pts:
				if all(abs(x - a) + abs(y - b) >= SAME for a, b in have):
					have.append((x, y))
					did['places'] += 1
	for i, goods in eg.vendors.items():
		if i not in R.npcs and i in eg.vendor_names:
			R.shops[i] = eg.vendor_names[i]
		old = R.raw['vendors'].setdefault(i, {})
		for it in goods - set(old):
			old[it] = {}
			did['wares'] += 1
	for i, (name, spots) in eg.objects.items():
		if name and i not in R.objects and eg.windows.get(f'object:{i}'):
			R.objects[i] = (name, dict(spots))
	for key, n in eg.windows.items():
		kind, _, i = key.partition(':')
		if kind == 'object' and int(i) in R.objects:
			_count(R, 'o', int(i), n, eg.items[key], did, 1.0)
		elif kind == 'item':
			_count(R, 'C', int(i), n, eg.items[key], did, 1.0)
		elif kind == 'fishing':
			R.fished[int(i)] = (n, dict(eg.items[key]))
	for (enc, at), (n, got) in eg.rolls.items():
		if enc in eg.bosses and n:
			R.rolls[eg.bosses[enc]].append((at, n, got))
			did['boss kills'] += n
	R.item_names = eg.item_names
