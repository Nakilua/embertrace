"""build_spawns.py: where each quest objective's work is, for the map areas.

  python3 questdb/tools/build_spawns.py      (after build.py)

Writes addon/NakisEmber_Spawns/, a LoadOnDemand addon. NR.spawnsFor in
addon/NakisEmber/Spawns.lua loads it the first time it is asked and then unpacks only the
map it needs, so a zone you never visit costs a string in memory and nothing else.

  NakisRoadSpawns.q[quest] = "obj;obj;..."   one entry per objective, in quests.json order, which is the
      game's own order wherever the server's description is known (questdb/tools/observed.py)
      obj = "refs/maps"   refs = "n40,n41@35" (n npc, o object, a = the objective's own area
                          spot), "@35" a drop rate in % when the item drops off it;
                          maps = the uiMaps those refs stand on, "1429,1430"; "" = nothing known
  NakisRoadSpawns.k[quest] = "kill;collect;escort;use;go"   the kind of work, one per objective as in q
  NakisRoadSpawns.m[map] = "ref:pts|ref:pts|..."   pts = 4 characters per point, x then y,
      each 2 base-64 digits of round(v * 10) (0.1 map units), same alphabet as SPAWN_DIGITS

Which spots count follows route/build_route.py: a kill or talk target's own spawns; an
item's listed sources, else every source that drops it at least DROP_FLOOR as often as the
best one; an object's spawns; the objective's area spot when nothing else is on record.
Positions are thinned already (build.thin, 40 per mob). GPL v3 like the rest, with the
pfQuest (MIT) and forever-db (GPL) spawn data credited in THIRD_PARTY.md.
"""
import json
import os
import re
import shutil

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
REPO = os.path.dirname(ROOT)
OUT = os.path.join(REPO, 'addon', 'NakisEmber_Spawns')
QDB = os.path.join(REPO, 'addon', 'NakisEmber_QuestDB')
DIGITS = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz()'
DROP_FLOOR = 0.25
MAX_SOURCES = 8      # a common drop off thirty mobs: the eight likeliest are plenty to draw
SEEN_NEAR = 6.0      # map units: a seen spot this close to a spawn is already drawn by it
PER_FILE = 400000    # characters of map strings per file; more files means a new toc entry (a game restart)


def load(name):
	with open(os.path.join(ROOT, 'data', name), encoding='utf-8') as fh:
		return {int(k): v for k, v in json.load(fh).items()}


def enc(v):
	n = max(0, min(len(DIGITS) ** 2 - 1, int(round(float(v) * 10))))
	return DIGITS[n // 64] + DIGITS[n % 64]


def dec(s):
	return (DIGITS.index(s[0]) * 64 + DIGITS.index(s[1])) / 10


class Spawns:
	def __init__(self, quests, npcs, objects, items):
		self.quests, self.npcs, self.objects, self.items = quests, npcs, objects, items
		self.pts = {}    # (ref, map) -> [(x, y)]
		self.doors = False   # True while asking after what is known by its dungeon's door alone

	def pos(self, kind, i):
		rec = (self.npcs if kind == 'n' else self.objects).get(i) or {}
		return [] if rec.get('at_door') and not self.doors else rec.get('pos') or []

	def made(self):
		"""Item ids a profession makes (questdb/tools/made.py)."""
		if getattr(self, '_made', None) is None:
			import made
			self._made = made.made_ids(self.items)
		return self._made

	def sources(self, item):
		rates = {}
		for src, rate in ((self.items.get(item) or {}).get('sources') or {}).items():
			kind, i = src.split(':')
			if kind in ('npc', 'vendor', 'object'):
				tag = ('o' if kind == 'object' else 'n') + i
				if not self.pos(tag[0], int(i)):
					continue      # a dropper nobody has a spot for would only fill the eight and push out the ones that have
				rates[tag] = max(rates.get(tag, 0), rate or 0)
		if not rates:
			return []
		top = max(rates.values())
		keep = sorted((t for t, r in rates.items() if r >= top * DROP_FLOOR), key=lambda t: (-rates[t], t))
		return [(t, rates[t]) for t in keep[:MAX_SOURCES]]

	def fill_rates(self, ob, refs):
		"""A listed or recorded dropper keeps the chance the item data knows for it.
"""
		kind, i = ob['target'].split(':')
		if kind != 'item':
			return refs
		known = {}
		for src, rate in ((self.items.get(int(i)) or {}).get('sources') or {}).items():
			k, j = src.split(':')
			if k in ('npc', 'vendor', 'object') and rate:
				tag = ('o' if k == 'object' else 'n') + j
				known[tag] = max(known.get(tag, 0), rate)
		return [(r, rate if rate is not None else known.get(r)) for r, rate in refs]

	def recorded(self, qid, n, ob):
		"""The Recorder's own entry for objective n of quest qid, when it is plainly the same objective."""
		q = self.quests.get(qid) or {}
		if (q.get('sources') or {}).get('recorded_objectives') != 'recorded':
			return None
		rec = [r for r in q.get('recorded_objectives') or [] if r.get('type') != 'reputation']
		if n >= len(rec) or len(rec) != len(q.get('objectives') or []):
			return None
		r = rec[n]
		if r.get('need') and ob.get('need') and r['need'] != ob['need']:
			return None
		return r if (r.get('from') or r.get('area')) else None

	def refs(self, qid, n, ob):
		"""-> [(ref, rate or None)] for one objective. What is only known by its dungeon's door is asked last: it never
		stands beside, or in the place of, a spot outdoors."""
		out = self.spots(qid, n, ob)
		kind, i = ob['target'].split(':')
		if not out and not (kind == 'item' and int(i) in self.made()):
			self.doors = True
			out = self.spots(qid, n, ob)
			self.doors = False
		return out

	def spots(self, qid, n, ob):
		kind, i = ob['target'].split(':')
		i = int(i)
		out = []
		# What our own Recorder saw it drop from (or where the count went up) leads everything else: it is
		# this game, this objective.
		#
		# Items only: a kill's own target is exact already, and what the Recorder saw last before a kill counted
		# can be a bystander. The data's droppers that stand on the same maps stay beside it (one run of three
		# eggs off one kind of mob doesn't say the others don't drop them).
		mine = self.recorded(qid, n, ob) if kind == 'item' else None
		if mine:
			tags = [(('o' if t.startswith('object:') else 'n') + t.split(':')[1], None) for t in mine.get('from') or []
			        if t.split(':')[0] in ('npc', 'object')]
			tags = [(r, rate) for r, rate in tags if self.pos(r[0], int(r[1:]))]
			if tags:
				maps = {p[0] for r, _ in tags for p in self.pos(r[0], int(r[1:]))}
				src = ob.get('from') and [((('o' if t.startswith('object:') else 'n') + t.split(':')[1]), None) for t in ob['from']
				                          if t.split(':')[0] in ('npc', 'object', 'vendor')] or self.sources(i)
				have = {r for r, _ in tags}
				tags += [(r, rate) for r, rate in src if r not in have and any(p[0] in maps for p in self.pos(r[0], int(r[1:])))]
				return tags
			if mine.get('area'):
				ref = 'a%d_%d' % (qid, n + 1)
				for m, x, y in mine['area']:
					self.pts.setdefault((ref, m), []).append((x, y))
				return [(ref, None)]
		if ob.get('from'):
			out = [((('o' if t.startswith('object:') else 'n') + t.split(':')[1]), None) for t in ob['from']
			       if t.split(':')[0] in ('npc', 'object', 'vendor')]
		elif kind == 'item':
			out = self.sources(i)
		elif kind in ('npc', 'object'):
			out = [(('n' if kind == 'npc' else 'o') + str(i), None)]
		out = [(r, rate) for r, rate in out if self.pos(r[0], int(r[1:]))]
		# a thing a player makes or gathers anywhere (a potion, a bar, a skinned hide) has no place to mark;
		# the profession's own guide covers it (a dot or a patch on the map would send them to a wrong spot)
		if kind == 'item' and not out and i in self.made():
			return []
		# Where players' counts went up (`seen`), when the spawns on record say nothing about
		# that place: no spawn at all, or none within SEEN_NEAR of any seen spot. Else the
		# objective's own area spot when nothing else is on record.
		# Not for an item only a dungeon has: that count went up where somebody took it out of the mail or the
		# auction house (Undercity, Orgrimmar, Kargath), so its place is the dungeon's door.
		seen = [] if kind == 'item' and self.dungeon_only(ob, i) else ob.get('seen') or []
		if seen:
			pts = [p for r, _ in out for p in self.pos(r[0], int(r[1:]))]
			lone = [s for s in seen if not any(p[0] == s[0] and abs(p[1] - s[1]) <= SEEN_NEAR and abs(p[2] - s[2]) <= SEEN_NEAR for p in pts)]
			if lone:
				ref = 'a%d_%d' % (qid, n + 1)
				for m, x, y in lone:
					self.pts.setdefault((ref, m), []).append((x, y))
				out.append((ref, None))
		elif not out and ob.get('area'):
			ref = 'a%d_%d' % (qid, n + 1)
			for m, x, y in ob['area']:
				self.pts.setdefault((ref, m), []).append((x, y))
			out = [(ref, None)]
		return out

	def at_door(self, ref):
		return bool(ref[0] in 'no' and ((self.npcs if ref[0] == 'n' else self.objects).get(int(ref[1:])) or {}).get('at_door'))

	def dungeon_only(self, ob, item):
		"""Everything known to have this item is known by a dungeon's door alone."""
		src = list(ob.get('from') or []) + list((self.items.get(item) or {}).get('sources') or {})
		tags = {('o' if t.startswith('object:') else 'n') + t.split(':')[1] for t in src if t.split(':')[0] in ('npc', 'object', 'vendor')}
		placed = [t for t in tags if ((self.npcs if t[0] == 'n' else self.objects).get(int(t[1:])) or {}).get('pos')]
		return bool(placed) and all(self.at_door(t) for t in placed)

	def maps(self, ref):
		if ref[0] == 'a':
			return sorted({m for (r, m) in self.pts if r == ref})
		ms = []
		rec = (self.npcs if ref[0] == 'n' else self.objects).get(int(ref[1:])) or {}
		for m, x, y in rec.get('pos') or []:
			self.pts.setdefault((ref, m), [])
			if (x, y) not in self.pts[(ref, m)]:
				self.pts[(ref, m)].append((x, y))
			if m not in ms:
				ms.append(m)
		return sorted(ms)

	# The other side's home zones: a piece the other faction fetches is never yours to fetch.
	HOME = {'H': {1411, 1412, 1413, 1420, 1421, 1454, 1456, 1458},
		'A': {1426, 1429, 1432, 1436, 1438, 1439, 1453, 1455, 1457}}

	def quest(self, qid):
		q = self.quests[qid]
		objs = []
		obs = q.get('objectives') or []
		side = q.get('faction') if q.get('faction') in ('A', 'H') else None
		other = self.HOME['A' if side == 'H' else 'H'] if side else set()
		# Pieces the quest log never lists (Trial of the Sea Lion: the two half pendants that make the
		# pendant it asks for) are shown with the objective they go into, so the map says where they are.
		into = {}
		main = next((n for n, ob in enumerate(obs) if not ob.get('extra')), None)
		got = [self.fill_rates(ob, self.refs(qid, n, ob)) for n, ob in enumerate(obs)]      # once each: refs() records the points it reads
		listed = {r[0] for n, ob in enumerate(obs) if not ob.get('extra') for r in got[n]}
		for n, ob in enumerate(obs):
			if ob.get('extra') and main is not None:
				for r in got[n]:
					if got[main] and self.at_door(r[0]):
						continue                     # inside a dungeon, and what the log asks for has a spot
					if r[0] in listed:
						continue                     # the same thing as a listed objective: shown there already
					ms = self.maps(r[0])
					if ms and not all(m in other for m in ms):
						listed.add(r[0])
						into.setdefault(main, []).append(r)
		for n, ob in enumerate(obs):
			if ob.get('extra') and main is not None:
				objs.append('')
				continue
			refs = list(got[n]) + into.get(n, [])
			ms = sorted({m for r, _ in refs for m in self.maps(r)})
			text = ','.join(r + ('@%d' % round(rate) if rate and rate < 100 else '') for r, rate in refs)
			objs.append(text + '/' + ','.join(map(str, ms)) if refs else '')
		while objs and not objs[-1]:
			objs.pop()
		return ';'.join(objs)

	def map_strings(self):
		by = {}
		for (ref, m), pts in self.pts.items():
			if pts:
				by.setdefault(m, []).append(ref + ':' + ''.join(enc(x) + enc(y) for x, y in pts))
		return {m: '|'.join(sorted(v)) for m, v in by.items()}


def lua_str(s):
	return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'


def kinds(qids):
	"""NakisRoadSpawns.k[quest] = "kill;collect;..." one per objective, same order as q: what
	kind of work it is, for the game's own icons (route/build_route.py objective_kind)."""
	import sys
	sys.path.insert(0, os.path.join(REPO, 'route'))
	import build_route
	db = build_route.Db()
	out = {}
	for qid in qids:
		q = db.quests.get(qid) or {}
		rec = [r for r in q.get('recorded_objectives') or [] if r.get('type') != 'reputation']
		obs = q.get('objectives') or []
		ks = [build_route.objective_kind(db, q, ob, r) for ob, r in zip(obs, build_route.pair_recorded(db, obs, rec))]
		if ks:
			out[qid] = ';'.join(ks)
	return out


def build():
	quests = load('quests.json')
	sp = Spawns(quests, load('npcs.json'), load('objects.json'), load('items.json'))
	qrows = {}
	for qid in sorted(quests):
		if quests[qid].get('set_aside'):
			continue
		s = sp.quest(qid)
		if s:
			qrows[qid] = s
	return qrows, sp.map_strings()


def main():
	with open(os.path.join(REPO, 'addon', 'NakisEmber', 'Core.lua'), encoding='utf-8') as fh:
		version = re.search(r'NR\.version = "([^"]+)"', fh.read()).group(1)
	qrows, maps = build()
	if os.path.isdir(OUT):
		shutil.rmtree(OUT)
	os.makedirs(OUT)
	head = ('-- Made by questdb/tools/build_spawns.py from questdb. Do not edit by hand. GPL v3, see LICENSE.txt.\n'
	        'NakisRoadSpawns = NakisRoadSpawns or { q = {}, m = {} }\n')
	files = []
	body = [head, 'local Q = NakisRoadSpawns.q\n']
	body += ['Q[%d]=%s\n' % (q, lua_str(s)) for q, s in sorted(qrows.items())]
	body += ['NakisRoadSpawns.k = NakisRoadSpawns.k or {}\nlocal K = NakisRoadSpawns.k\n']
	body += ['K[%d]=%s\n' % (q, lua_str(s)) for q, s in sorted(kinds(sorted(qrows)).items())]
	files.append(('Spawns_Quests.lua', ''.join(body)))
	part, size, n = [head, 'local M = NakisRoadSpawns.m\n'], 0, 1
	for m in sorted(maps):
		part.append('M[%d]=%s\n' % (m, lua_str(maps[m])))
		size += len(maps[m])
		if size >= PER_FILE:
			files.append(('Spawns_Maps_%d.lua' % n, ''.join(part)))
			part, size, n = [head, 'local M = NakisRoadSpawns.m\n'], 0, n + 1
	if len(part) > 2:
		files.append(('Spawns_Maps_%d.lua' % n, ''.join(part)))
	for name, text in files:
		with open(os.path.join(OUT, name), 'w', encoding='utf-8', newline='\n') as fh:
			fh.write(text)
	for f in ('LICENSE.txt', 'THIRD_PARTY.md'):
		shutil.copy(os.path.join(QDB, f), os.path.join(OUT, f))
	toc = ['## Interface: 16001, 16002', '## Title: Embertrace Quest Areas',
	       '## Notes: Part of Embertrace, so keep it ticked. Where each quest objective\'s mobs, drops and objects are (%d quests, %d maps), loaded only when the map asks.' % (len(qrows), len(maps)),
	       '## Author: Naki', '## Version: ' + version,
	       '## X-License: GPL-3.0 (see LICENSE.txt and THIRD_PARTY.md)', '## LoadOnDemand: 1', '']
	toc += [name for name, _ in files]
	with open(os.path.join(OUT, 'NakisEmber_Spawns.toc'), 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('\n'.join(toc) + '\n')
	total = sum(len(t.encode()) for _, t in files)
	print('%d quests, %d maps, %d files, %.0f KB (largest map %d chars)' % (
		len(qrows), len(maps), len(files), total / 1024, max(len(s) for s in maps.values())))


if __name__ == '__main__':
	main()
