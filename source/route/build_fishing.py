"""build_fishing.py: the facts of the fishing journal, packed for the game.

  python3 route/build_fishing.py                 writes addon/NakisEmber_FishingFacts/Data/*.lua and prints their sizes
  python3 route/build_fishing.py --out FOLDER    the same into another folder (the tests compare the two)

In: questdb/data/fishing/{waters,places,pools,catches,tackle}.json (route/fishing_*.py say where each number comes
from), questdb/data/{npcs,quests}.json for who stands where and what a quest is called, and the zone levels of route/build_route.py. Out: a few long
strings on J.data, each explained above it, read by addon/NakisEmber_FishingFacts/Know.lua when a page asks. Nothing is
looked up on the net, and the same files in give the same bytes out.

What is decided here, and not in the JSON:
  * which list a water gives. Its own part's list where the original game had one, else its zone's for that kind of water
    (fresh or sea). Players' catches in Forever are counted by zone, so they stand in for the old list only in the waters
    whose old list fits them best: 34 catches from the oases of the Barrens say nothing about the Southfury River.
  * a pond in a zone whose lists only know the sea (or the other way round) gets no list: we don't know what bites there.
  * whose zone it is (SIDE, TOWN), the album's sections, the tips and how a thing of the tackle box is said.
"""
import argparse
import ast
import json
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SRC = os.path.join(ROOT, 'questdb', 'data', 'fishing')
OUT = os.path.join(ROOT, 'addon', 'NakisEmber_FishingFacts', 'Data')
MAP = os.path.join(ROOT, 'addon', 'NakisEmber_FishingMap', 'Spots.lua')      # the same places again, small, for the game's own maps

ENOUGH = 20                    # Forever catches of one kind of water before they count for more than the old lists
KALIMDOR = {1411, 1412, 1413, 1438, 1439, 1440, 1441, 1442, 1443, 1444, 1445, 1446, 1447, 1448, 1449, 1450, 1451, 1452, 1454,
	1456, 1457, 2482, 2652}
ISLE = {2521}                  # Zephras Isle: a land of its own, a zeppelin away from both
# The zones only one side quests in (route/build_route.py has no road through them for the other), and its cities
SIDE = {**{m: 'H' for m in (1411, 1412, 1413, 1420, 1421, 1454, 1456, 1458)},
	**{m: 'A' for m in (1426, 1429, 1431, 1432, 1433, 1436, 1437, 1438, 1439, 1453, 1455, 1457)}}
CITY = {1453, 1454, 1455, 1456, 1457, 1458}
# Waters inside one side's town in a land both share: the other side's fisher meets its guards
TOWN = {'1445.513': 'A', '1445.q403': 'A', '1424.271': 'A', '1424.q271': 'A', '1413.385': 'A', '1444.1116': 'A', '1440.q415': 'A',
	'1425.p32148': 'A', '1425.q350': 'A', '1447.16577': 'A',
	'1440.p27523': 'A', '1445.q504': 'A', '2548.p50339': 'A', '2548.16724': 'A', '2548.q16724': 'A', '2548.q16743': 'H', '1434.117': 'H', '1440.2897': 'H', '1425.3317': 'H', '1443.2408': 'H',
	'1444.p40573': 'H', '1444.q1099': 'H', '1442.q460': 'H', '1445.q496': 'H', '1424.q272': 'H', '1424.p32904': 'H', '1417.q314': 'H'}
NEUTRAL = {'1413.392'}         # Ratchet: a goblin harbour on a Horde coast
# Levels where build_route.py has no zone: a city is for everyone, the rest by the foes on the way there
LEVELS = {1450: (46, 60), 1430: (50, 60)}

# The album's sections, in the order of its pages (Know.lua has their titles)
KINDS = ('fish', 'record', 'wreck', 'full', 'odd', 'coin', 'quest', 'contest')
SECTION = {'trophy': 'record', 'drink': 'wreck', 'coin': 'coin', 'quest': 'quest', 'contest': 'contest', 'fish': 'fish'}
SPECIAL = {3820: 'wreck', 7070: 'wreck', 7079: 'wreck', 7080: 'wreck', 19808: 'contest'}      # weed and water out of pools
WHAT = {'trophy': 'record', 'bloated fish': 'full'}
# One plain line about a catch, where the water it bites in does not say it all
TIPS = {
	8350: 'One cast in two thousand in the old game, in cities and old rivers.',
	6307: 'A letter from someone, washed ashore.',
	6522: 'Bites in the three oases of the Barrens, best from the schools.',
	251524: 'New in Forever. It belongs to Redridge, but nobody has written down where its schools come up.',
	3857: "Out of the lava on Fire Plume Ridge in Un'Goro.",
	19975: "Only in the muddy pools inside Zul'Gurub, to call up what lives there.",
	7070: 'From the patches of elemental water off Azshara.',
	7079: 'From the patches of elemental water off Azshara.',
	7080: 'From the patches of elemental water off Azshara. Worth more than any fish.',
	3820: 'Comes up with most schools and wrecks. Herbalists pick it from the sea floor.',
	13755: 'Bites in the open sea in the cold half of the year.',
	13756: 'Bites in the open sea in the warm half of the year.',
	13759: 'A night fish. It stops biting at noon.',
	13760: 'A day fish. It sleeps when the sun is down.',
	21071: 'Hardly ever alone: look for its schools in lakes and rivers.',
	21153: 'Hardly ever alone: look for its schools in lakes and rivers.',
	19808: 'A fish you can hit people with. One in a thousand from the contest schools.',
	6360: 'A fish you can hit people with. Very rare, off the coasts of Hillsbrad, Wetlands and Ashenvale.',
	6651: 'Somebody had a good evening by the Sludge Fen.',
	288206: 'Seen once in Forever, and nobody wrote down where.',
	2962: 'Fished up once on Zephras Isle.', 6519: 'Fished up once on Zephras Isle.', 6577: 'Fished up once in Stonetalon.',
	21164: 'Fished up once in Stranglethorn Vale.',
	19807: 'Bring 40 to Riggle Bassbait before anyone else and the contest is yours.',
	19803: 'Fishbot 5000 gives you boots for it.', 19805: 'Fishbot 5000 gives you a hat for it.', 19806: 'Fishbot 5000 gives you a fishing line for it.',
	1467: "For Selling Fish, in Redridge.", 6717: 'For Gaffer Jacks, in Darkshore.', 6718: 'For Electropellers, in Darkshore.',
	16967: 'One of the four Nat Pagle asks for.', 16968: 'One of the four Nat Pagle asks for.', 16969: 'One of the four Nat Pagle asks for.',
	16970: 'One of the four Nat Pagle asks for.',
}
COIN_TIP = 'Out of the fountain in the City of Dalaran.'
NOWHERE = "It is in Forever, but we don't know where it bites yet."
LEARN = {'start': 's', 'trainer': 't', 'vendor': 'v', 'quest': 'q', 'drop': 'd', 'world drop': 'w', 'reputation': 'r', 'found': 'f', 'unknown': 'u'}
WHEN = {'winter': 'w', 'summer': 's', 'day': 'd', 'night': 'n'}
MANY = 10                      # recipes kept for one thing: Essence of Water has 73
PEOPLE = 2                     # who sells or drops one recipe, at most, for each side
MOBILE = {242498, 254695}      # Reagent Bot and Repair Bot: a player's machines, gone from where they were seen
QUESTS = {'rank', 'gear', 'catch', 'camp', 'contest'}

HEAD = '''-- Made by route/build_fishing.py. Do not edit by hand.
%s
local NR = _G.EmbertraceFishingHost
if not NR or not NR.kit then return end
local J = NR.fishing.j
'''


# ---------------------------------------------------------------- small helpers
def load(name, folder=SRC):
	with open(os.path.join(folder, name), encoding='utf-8') as fh:
		return json.load(fh)


def num(v, places=1):
	"""A number as short as it can be written."""
	if v is None or v == '':
		return ''
	s = '%.*f' % (places, v) if isinstance(v, float) else str(v)
	if '.' in s:
		s = s.rstrip('0').rstrip('.')
	return '0' if s in ('-0', '') else s


def pct(v):
	"""Whole percents from ten up, tenths from one up, hundredths below."""
	return num(float(v), 0 if v >= 10 else 1 if v >= 1 else 2)


def ten(v):
	return str(int(round(float(v) * 10)))


def row(*cells):
	out = ['' if c is None else str(c) for c in cells]
	for c in out:
		assert '|' not in c and '\n' not in c, out
	while out and out[-1] == '':
		out.pop()
	return '|'.join(out)


def say(s):
	"""Player words: no semicolon, no long dash."""
	assert ';' not in s and '\u2014' not in s and '\u2013' not in s, s
	return s


def block(name, about, lines):
	text = '\n'.join(lines)
	assert ']==]' not in text
	return '\n%s\nJ.data.%s = [==[\n%s\n]==]\n' % (about, name, text)


def levels():
	"""{map: (lowest, highest)} out of build_route.py's own table of zones, read as text: running it builds the road."""
	with open(os.path.join(HERE, 'build_route.py'), encoding='utf-8') as fh:
		tree = ast.parse(fh.read())
	zones = next(ast.literal_eval(n.value) for n in tree.body if isinstance(n, ast.Assign) and getattr(n.targets[0], 'id', '') == 'ZONES')
	out = {z['map']: (z.get('min_level', 1), z['max_level']) for z in zones.values()}
	out.update(LEVELS)
	out.update({m: (1, 60) for m in CITY})
	return out


# ---------------------------------------------------------------- what bites where
class Bites:
	"""The lists of waters.json as the journal shows them. `code` of one = the key it is written under."""

	def __init__(self, waters):
		self.w, self.out = waters, {}

	def items(self, code, kind):
		"""A list's catches in that kind of water: the bass and the squid of an inland list bite in the open sea alone."""
		return [i for i in self.w['lists'][code]['items'] if kind == 'sea' or not i.get('sea_only')]

	def plain(self, code):
		return tuple(i['id'] for i in self.w['lists'][code]['items'] if not i.get('quest'))

	def _fits(self, code, items, tries):
		"""How far an old list is from what players caught: 0 the same, 1 nothing alike."""
		old = {i['id']: i['pct'] for i in self.w['lists'][code]['items'] if not i.get('quest')}
		new = {i['id']: i.get('seen') or 0 for i in items if not i.get('quest')}
		a, b = sum(old.values()) or 1, sum(new.values()) or 1
		return sum(abs(old.get(k, 0) / a - new.get(k, 0) / b) for k in set(old) | set(new)) / 2

	def seen(self, zone):
		ids = {i['id'] for b in zone.get('catch', {}).values() for i in b['items'] if i.get('seen')}
		return sorted(ids | {i['id'] for i in zone.get('forever', {}).get('quest', [])})

	def for_part(self, ui, zone, kind, code):
		"""The key of what a water gives: `code` its old list (None: the zone's main one for that kind of water)."""
		b = zone.get('catch', {}).get(kind)
		if not b:
			return None
		lists = b.get('lists') or []
		tries = b.get('tries') or 0
		if not lists:                          # a zone new in Forever: only what players caught
			key = '%d%s' % (ui, kind[0])
			self._put(key, kind, tries, [(i['id'], i.get('pct'), i.get('when'), i.get('quest')) for i in b['items'] if i.get('pct') != 0])
			return key
		code = code or lists[0]
		if tries >= ENOUGH and code in lists:
			best = min(lists, key=lambda c: (self._fits(c, b['items'], tries), lists.index(c)))
			if self.plain(code) == self.plain(best):
				have = {i['id']: i for i in b['items']}
				rows = []
				for i in self.items(code, kind):
					j = have.get(i['id'])
					v = i['pct'] if i.get('quest') or not j else j['pct']
					if v:
						rows.append((i['id'], v, i.get('when'), i.get('quest')))
				key = '%d%s%s' % (ui, kind[0], '' if code == lists[0] else lists.index(code))
				self._put(key, kind, tries, rows)
				return key
		self._put(code, kind, 0, [(i['id'], i['pct'], i.get('when'), i.get('quest')) for i in self.items(code, kind)])
		return code

	def _put(self, key, kind, n, rows):
		rows = [r for r in rows if r[0] != 6366]             # the Darkwood rod: the Forever server does not hand it out
		rows.sort(key=lambda r: (bool(r[3]), -(r[1] or 0), r[0]))
		new = (kind, n, rows)
		assert self.out.setdefault(key, new) == new, key

	def lines(self):
		for key, (kind, n, rows) in sorted(self.out.items()):
			yield row(key, n or None, ','.join('%d:%s%s%s' % (i, '' if v is None else pct(v), WHEN.get(when, ''), 'q' if quest else '')
				for i, v, when, quest in rows))


def reach(dots, yards):
	"""How far apart the marks along a water's shore lie, in yards: any shore of it is about this near to one."""
	pts = [(dots[i] * yards[0] / 100, dots[i + 1] * yards[1] / 100) for i in range(0, len(dots), 2)]
	if len(pts) < 2:
		return 67
	near = min(math.hypot(a[0] - b[0], a[1] - b[1]) for k, a in enumerate(pts[1:], 1) for b in pts[k + 1:] or [pts[0]])
	return int(max(67, min(near, 400)))


def waters_file(waters, places, lv):
	bites, zones, out = Bites(waters), [], []
	for ui in sorted(set(waters['zones']) | set(places['zones']), key=int):
		z, p, ui = waters['zones'].get(ui, {}), places['zones'].get(ui, {}), int(ui)
		if not p.get('waters') and not z.get('list'):
			continue                                          # no water, and no list either: nothing to say
		skill, guess = z.get('skill') or {}, None
		if not skill:
			like = next(iter((z.get('guess') or {}).get('like', {}).values()), None)
			skill, guess = (like['skill'], 1) if like else ({}, None)
		parts = {a['area']: a for a in z.get('parts', [])}
		main = {k: bites.for_part(ui, z, k, None) for k in ('fresh', 'sea')}
		somewhere = {'fresh': [], 'sea': []}                  # lists only some parts have, for the zone's own page
		lo, hi = lv.get(ui, (None, None))
		here = []
		for w in p.get('waters', []):
			kind, own = w['water'], None
			for a in [w.get('aid')] + w['aids']:
				if a in parts and parts[a].get('water') == kind and parts[a].get('list'):
					own = parts[a]
					break
			code = bites.for_part(ui, z, kind, own and own['list'])
			if ui == 1453 and kind == 'sea' or w['id'] == '1451.sea':
				code = None                                   # new shores no list was ever made for
			if code and code != main[kind] and code not in somewhere[kind]:
				somewhere[kind].append(code)
			base = own and own['skill']['base']
			base = None if base is None or base == skill.get('base') else base
			side = TOWN.get(w['id']) or ('B' if w['id'] in NEUTRAL else None)
			stand = w.get('stand') or ['', '']
			box = w.get('box') or [w['x'], w['y'], w['x'], w['y']]
			here.append(row(w['id'].split('.')[1], w['name'], w['kind'], w['water'][0], ten(w['x']), ten(w['y']), *(v != '' and ten(v) or None for v in stand),
				','.join(ten(v) for v in box), (w.get('size') or 'small')[0], code, base, side, w.get('seen'), w.get('aid') if w['own'] else None,
				reach(w['dots'], p['yards']), ','.join(ten(v) for v in w['dots'])))
		zones.append(row(ui, z.get('name') or p['name'], skill.get('base'), skill.get('cast_other'), guess, lo, hi, SIDE.get(ui),
			'K' if ui in KALIMDOR else 'Z' if ui in ISLE else 'E', 1 if ui in CITY else None, '%d,%d' % tuple(p['yards']) if p else None,
			main['fresh'], main['sea'], ','.join(somewhere['fresh']), ','.join(somewhere['sea']), ','.join(map(str, bites.seen(z)))))
		if here:
			out.append('#%d' % ui)
			out += here
	credit = '''-- The waters of every zone and what bites in them. From: forever-db (GPL-3), Shortest Path Forever (GPL-3) and the client's
-- own tables (wago.tools) for where water lies and what it is called; cMaNGOS classic-db (GPL-3) for what the original
-- game gave there; data from Efficient Games (https://efficient.games), licensed under CC BY 4.0, changed: counted by
-- water, for what players caught in Forever; AllTheThings (MIT) for hours and seasons; pfQuest (MIT) for the parts of a zone.'''
	return HEAD % credit + block('zones', '''-- map|name|base skill|skill the old server wanted for the cast itself|1 = base is a guess|levels from|to|side|land (K Kalimdor,
-- E Eastern Kingdoms, Z Zephras Isle)|1 = city|yards wide,high|list of its fresh water|of its sea|lists only some fresh
-- waters have|only some of the sea|what players caught here in open water in Forever''', zones) \
		+ block('lists', '''-- key|Forever catches it stands on (none: the original game's list)|item:percent,... best first.
-- After the percent: w winter, s summer, d day, n night, q only on its quest''', bites.lines()) \
		+ block('waters', '''-- #map, then a line a water, biggest first: key|name|kind|f fresh, s sea|x|y|stand x|y|box l,t,r,b|h huge, l large, m middling,
-- s small|list|base skill where it is not the zone's|side of the town it lies in, B for a neutral one|times players
-- fished there|area number, when the name is the game's own|yards between the marks|marks along its shore x,y,...
-- (all places in tenths of a percent of the map)''', out)


# ---------------------------------------------------------------- pools
def pools_file(pools):
	kinds, spots = [], {}
	for i, p in pools['pools'].items():
		if not p['spots']:
			continue
		catch = ['%d:%s:%s:%s' % (c[0], '' if c[2] is None else pct(c[2]), c[5] or 1, c[6] or 1) for c in p['catch'] if c[0] != 6366]
		kinds.append(row(i, p['name'], p['kind'], *p['holds'], p.get('lock') or None, *(p.get('respawn') or [None, None]),
			1 if p.get('event') else None, ','.join(catch)))
		for ui, x, y, _n, _who, water, _place, group, met in p['spots']:
			g = pools['groups'].get(str(group)) or {}
			share = g.get('types', {}).get(i)
			spots.setdefault(ui, {}).setdefault((x, y), [water, 0, {}])
			s = spots[ui][(x, y)]
			s[1] = max(s[1], met)
			s[2][i] = share
	out = []
	for ui in sorted(spots):
		out.append('#%d' % ui)
		groups = {}
		for (x, y), (water, met, types) in spots[ui].items():
			who = ','.join('%s%s' % (i, ':%s' % num(float(v), 0) if v else '') for i, v in sorted(types.items()))
			groups.setdefault((who, water), []).append((x, y, met))
		for (who, water), pts in sorted(groups.items()):
			out.append(row(who, water, ','.join('%s,%s%s' % (ten(x), ten(y), ',' + 'ab'[min(met, 2) - 1] if met else ',') for x, y, met in sorted(pts))))
	credit = '''-- Schools, wreckage and other pools, and where they come up. From: data from Efficient Games (https://efficient.games),
-- licensed under CC BY 4.0, changed: grouped and rounded; cMaNGOS classic-db (GPL-3); pfQuest (MIT); forever-db (GPL-3);
-- AllTheThings (MIT). Chances and respawns are the original game's.'''
	return HEAD % credit + block('pools', '''-- id|name|kind|holds from|to|skill lock|back after seconds from|to|1 = only during the contest|item:percent:least:most at once,...''', kinds) \
		+ block('spots', '''-- #map, then a line for each set of places the same pools take turns at: pool:share of the time,...|f fresh, s sea|x,y,seen,...
-- (tenths of a percent of the map; seen: empty = the old lists only, a = a player met a pool there in Forever, b = more than once)''', out)


def map_file(text):
	"""Spots.lua of NakisEmber_FishingMap: the same places for the world map and the minimap, without what only a page
	asks for, and without the contest's own school (it is there for two hours a week)."""
	pools = re.search(r'J\.data\.pools = \[==\[\n(.*?)\n\]==\]', text, re.S)[1].split('\n')
	spots = re.search(r'J\.data\.spots = \[==\[\n(.*?)\n\]==\]', text, re.S)[1].split('\n')
	kinds, contest = [], set()
	for l in pools:
		i, name, kind, a, b, _lock, back, till, event, _catch = (l + '|' * 9).split('|')[:10]
		if event: contest.add(i)
		else: kinds.append('|'.join((i, name, 'r' if kind == 'wreck' else 's', a, b, back, till)))
	out = []
	for l in spots:
		if l.startswith('#'): out.append(l); continue
		who, _water, at = l.split('|')
		ids = [w.split(':')[0] for w in who.split(',') if w.split(':')[0] not in contest]
		if ids: out.append(','.join(ids) + '|' + at)
	return ('-- Made by route/build_fishing.py. Do not edit by hand.\n' + text[text.index('-- Schools, wreckage'):text.index('local NR')]
		+ 'local M = _G.EmbertraceFishingHost.fishing.map\n'
		+ '-- id|name|r wreck, s any other|holds from|to|back after seconds from|to\nM.POOLS = [==[\n' + '\n'.join(kinds) + '\n]==]\n'
		+ '-- #map, then for each set of pools that take turns: id,...|x,y,seen,... (tenths of a percent; seen as in Pools.lua)\n'
		+ 'M.SPOTS = [==[\n' + '\n'.join(out) + '\n]==]\n')


# ---------------------------------------------------------------- the catches
# The first spot written down for these two lies on the neighbour's map: the zone they really live in (npcs.json, area_grid.py)
MOVED = {2243: [1416, 57.5, 29.4], 3238: [1413, 46.5, 79.1]}


class People:
	"""Everyone the book sends you to, once each."""

	def __init__(self, npcs):
		self.npcs, self.out = npcs, {}

	def add(self, i, name=None, side=None, spot=None):
		n = self.npcs.get(str(i)) or {}
		name, spot = name or n.get('name'), MOVED.get(int(i)) or spot or (n.get('pos') or [None])[0]
		if not name or not spot:
			return None
		side = side if side is not None else {'A': 'A', 'H': 'H', 'AH': 'B'}.get(n.get('faction'), '')
		new = [name, '' if side == 'B' else side or '', spot]
		old = self.out.setdefault(int(i), new)
		if side and not old[1]:
			old[1] = new[1]
		return int(i)

	def some(self, ids):
		"""A few of them, so that each side finds one of its own."""
		out, n = [], {}
		for i in ids:
			f = (self.npcs.get(str(i)) or {}).get('faction') or ''
			if i not in MOBILE and n.get(f, 0) < PEOPLE and self.add(i):
				n[f] = n.get(f, 0) + 1
				out.append(i)
		return out

	def lines(self):
		for i, (name, side, spot) in sorted(self.out.items()):
			yield row(i, name, side, spot[0], num(float(spot[1])), num(float(spot[2])))


def fish_order(waters, by):
	"""The album's order for a fish: the easiest water it bites in, then how common it is there."""
	first = {}
	for z in waters['zones'].values():
		base = (z.get('skill') or {}).get('base')
		if base is None:
			continue
		for b in z.get('catch', {}).values():
			for i in b['items']:
				v = (max(base, -20), -(i.get('old_pct') or 0))
				first[i['id']] = min(first.get(i['id'], v), v)
	return lambda i: (first.get(i, (55, 0))[0], i)


def fish_file(catches, waters, pools, goods, people, quests):
	by = {c['id']: c for c in catches['catches']}
	order = fish_order(waters, by)
	placed = {i['id'] for l in waters['lists'].values() for i in l['items']} | {i['id'] for z in waters['zones'].values() for b in z.get('catch', {}).values() for i in b['items']}
	placed |= {c[0] for p in pools['pools'].values() if p['spots'] for c in p['catch']}
	fish, recipes, boxes = [], [], []
	never = load('craft-plans.json', os.path.join(ROOT, 'questdb', 'corrections'))['not_in_game']      # one of their parts is not in the game

	def section(c):
		if c['id'] in SPECIAL:
			return SPECIAL[c['id']]
		if c['kind'] == 'box':
			return 'full' if c['box'] in ('bloated fish', 'clam') else 'wreck'
		return SECTION.get(c['kind'], 'odd')

	def place(c):
		k = section(c)
		if k == 'fish':
			return (KINDS.index(k),) + order(c['id'])
		if k == 'record':                                     # by the fish, then by its weight
			return (KINDS.index(k), min(order(d['id']) for d in by.values() if d['kind'] == 'trophy' and d['name'].split()[2:] == c['name'].split()[2:]), c['pounds'])
		if k == 'coin':
			return (KINDS.index(k), {'Copper': 0, 'Silver': 1, 'Gold': 2}[c['name'].split()[-2]], c['id'])
		return (KINDS.index(k), {'material': 1, 'drink': 2}.get(c['kind'], 0) if k == 'wreck' else 0, c['id'])

	for c in sorted(by.values(), key=place):
		k = section(c)
		how = set(c['how'])
		flags = ''.join(f for f, on in (('w', 'water' in how), ('p', how & {'pool', 'contest'}), ('f', 'fountain' in how), ('r', c.get('eaten_raw')),
			('s', c['sure'] == 'seen'), ('n', c.get('new'))) if on)
		usual = c['worth']['each'] if c['worth']['from'] == 'auction' else None
		tip = TIPS.get(c['id']) or (COIN_TIP if k == 'coin' else None if c['id'] in placed else NOWHERE)
		when = {13755: 'winter', 13756: 'summer', 13759: 'night', 13760: 'day'}.get(c['id'])
		fish.append(row(c['id'], c['name'], c['quality'], k, c['icon'], c['vendor'] or None, usual, flags, WHEN.get(when), tip and say(tip),
			say(c['says']) if k == 'coin' and c.get('says') else None))
		if c.get('inside'):
			b = c['inside']
			new = b.get('forever_differs') or not any(i.get('chance') for i in b['top'])      # what players found is not the old list: only what was seen
			top = [i for i in b['top'] if (i.get('seen') if new else i.get('chance'))]
			top.sort(key=lambda i: (-(i['seen'] if new else i['chance']), i['id']))
			for i in top:
				goods.add(i['id'], i['name'], i.get('vendor'))
			boxes.append(row(c['id'], b.get('about_worth'), b.get('about_vendor'), b['opened'] or None, None if new else b.get('more') or None,
				','.join('%d:%s' % (i['id'], '=%d' % i['seen'] if new else pct(i['chance'])) for i in top)))
		rows = [r for r in c['uses']['recipes'] if str(r['spell']) not in never]
		if len(rows) > MANY:                                  # the best paid ones somebody can teach you
			known = [r for r in rows if r['learn'] != 'unknown']
			known.sort(key=lambda r: (-((r['makes_price'] or {}).get('usual') or 0), r['opens'], r['spell']))
			rows = sorted(known[:MANY], key=lambda r: (r['opens'], r['spell']))
		else:
			rows = sorted(rows, key=lambda r: (r['learn'] == 'unknown', r['opens'], r['spell']))
		many = sum(str(r['spell']) not in never for r in c['uses']['recipes'])
		if rows and len(rows) < many:
			recipes.append('%d#%d' % (c['id'], many))
		for r in rows:
			who = people.some(r['learn_from']) if r['learn'] in ('vendor', 'drop') else []
			if r['learn'] == 'found' and r.get('learn_at'):
				who = [people.add(r['learn_from'][0], r['name'], '', r['learn_at'][0])]
			for i, name, _ in r['with']:
				goods.add(i, name, None)
			made = r.get('makes_price') or {}
			if r['makes']:
				goods.add(r['makes'], r['makes_name'], r.get('makes_vendor'), made.get('usual') if (made.get('up') or 0) >= 3 else None)
			recipes.append(row(c['id'], r['skill_id'], r['spell'], r['name'], r['opens'], ','.join(map(str, r['colours'])), r['takes'],
				','.join('%d:%d' % (i, n) for i, _, n in r['with']), r['makes'], r['n'] if r['n'] != 1 else None, LEARN[r['learn']], r.get('recipe_item'),
				','.join(map(str, who)), next((quests[str(q)]['name'] for q in r['learn_from'] if str(q) in quests), None) if r['learn'] == 'quest' else None))
	credit = '''-- Everything you can fish up, what is made of it and what is inside it. From: data from Efficient Games
-- (https://efficient.games), licensed under CC BY 4.0, changed: counted and rounded; AllTheThings (MIT); QuestieDB's Forever
-- traces (GPL-3); cMaNGOS classic-db (GPL-3); forever-db (GPL-3); foreverdata's professions.json; the client's own tables
-- (wago.tools). Prices are a snapshot of many realms: Know.lua asks your own auction house first.'''
	return HEAD % credit + block('fish', '''-- id|name|quality|section|icon|vendor copper|usual copper|w open water, p pools, f a fountain, r eaten raw, s seen in Forever,
-- n new in Forever|when it bites (w winter, s summer, d day, n night)|tip|the wish on a coin. In the album's own order''', fish) \
		+ block('recipes', '''-- catch|skill|spell|name|learned at|yellow,green,grey|how many it takes|other things item:n,...|makes item|how many|learned from (s known from
-- the start, t trainer, v vendor, q quest, d drop, w world drop, r reputation, f lies somewhere, u nobody knows)|recipe item|who sells or drops it|quest.
-- "id#n": this many recipes take it, the best paid are here''', recipes) \
		+ block('boxes', "-- item|average copper inside, at the auction house|at a vendor|times opened in Forever|other things that can be in it|item:percent,... (the\n-- original game's) or item:=times, where what players found in Forever is not what the old game gave", boxes), by


class Goods:
	"""Things that are not caught: what a recipe takes or makes, and what lies in a trunk."""

	def __init__(self, catches):
		self.caught, self.out = {c['id'] for c in catches['catches']}, {}

	def add(self, i, name, vendor=None, usual=None):
		if i in self.caught:
			return
		g = self.out.setdefault(i, [name, None, None])
		g[1], g[2] = g[1] or vendor, g[2] or (usual and int(usual * 0.95))

	def lines(self):
		return [row(i, n, v, u) for i, (n, v, u) in sorted(self.out.items())]


# ---------------------------------------------------------------- the tackle box
CRAFT = {'Cooking': 'Cook it, from Cooking %d', 'Engineering': 'Engineers make it, from Engineering %d'}


def tackle_file(t, zones, people, goods):
	def where(spot):
		return zones.get(spot[0], '') if spot else ''

	def how(o):
		"""How you get it, in a few plain words, and where that is."""
		for g in o.get('get') or []:
			k, spot = g['how'], g.get('spot')
			at = ' in ' + where(spot) if where(spot) else ''
			if k == 'shop':
				return 'Fishing shops sell it, one or two at a time' if g.get('limited') else 'Shops that sell fishing gear have it', None
			if k == 'quest':
				return 'From the quest %s' % g['name'], quest.get(g.get('quest'))
			if k == 'contest':
				return 'A prize of the Stranglethorn contest', None
			if k == 'jang':
				return "Jang in Booty Bay trades it for the contest winner's coin", spot
			if k == 'drop':
				return ('%s in %s carries it' % (g['name'], g['inside']) if g.get('inside') else '%s%s carries it' % (g['name'], at)), spot
			if k == 'object':
				return 'Out of a %s%s' % (g['name'], at if g.get('quest') else ''), spot or (g.get('spots') or [None])[0]
			if k == 'cook' or k == 'craft':
				return CRAFT[g['skill']] % g['at'], None
			if k == 'enchanter':
				return 'Any enchanter who knows it can put it on', None
		return 'Nobody has said yet where it comes from', None

	rows, quest = [], {q['id']: q.get('spot') for q in t['quests']}

	def put(group, slot, o, **more):
		text, spot = how(o)
		text = more.pop('how', text)
		note = o.get('note') or o.get('does')
		note = (more.pop('note', None) or note or '').strip()
		spot = o.get('go') or spot or []
		shop = any(g['how'] == 'shop' for g in o.get('get') or [])
		first = (o.get('get') or [{}])[0]
		side = o.get('side') or first.get('side')
		use = o.get('use') or {}
		rows.append(row(group, more.pop('id', o.get('id')), o['name'], o.get('icon') or more.pop('icon', None), o.get('bonus'), o.get('fishing') or None,
			o.get('level') or None, slot, o.get('minutes') or more.pop('minutes', None) or use.get('minutes'), use.get('bonus'), 'q%d' % o['quality'] if o.get('quality') else None,
			None if side in ('B', None) else side, ','.join(num(v) if isinstance(v, int) else num(float(v)) for v in spot),
			first.get('price'), ''.join(f for f, on in (('s', shop and slot != 'food'), ('n', o.get('new')), ('u', o.get('sure') == 'files' and not o.get('get')), ('o', o.get('once'))) if on),
			say(text), say(note)))
		assert not more, more

	for o in t['rods']:
		if not o.get('hidden'):
			put('rod', 'rod', o)
	for o in t['lures']:
		put('lure', 'lure', o)
	for slot in ('head', 'hands', 'feet'):
		for o in t['gear'][slot]:
			f = o.get('formula')
			put('gear', slot, o, **({'id': f['id'], 'icon': f.get('icon')} if f else {}))
	for o in t['line']:
		put('gear', 'line', o)
	b = t['boosts']
	for o in b['foods']:
		cook = next(g for g in o['get'] if g['how'] == 'cook')
		shop = next((g for g in o['get'] if g['how'] == 'shop'), None)
		text = 'Cook it from %s%s%s' % (cook['takes'][0][2], ', once your Cooking is %d' % cook['at'] if cook['at'] > 1 else '', ', or buy it where fish is sold' if shop else '')
		put('charm', 'food', dict(o, get=[shop or cook]), how=text, minutes=b.get('food_minutes'), note=o.get('note') or 'Sit and eat it for ten seconds. One food at a time.')
	for o in b['coin']:
		put('charm', 'coin', o)
	for o in t['camp']['pieces']:
		for i, n, name in o['takes']:
			goods.add(i, name)
		put('charm', 'camp', dict(o, bonus=None), how=o['learn'].rstrip('.'))
	for o in t['gear']['other']:
		if o['slot'] != 'bag':
			put('charm', 'toy', dict(o, bonus=None))
	shops = []
	for s in sorted(t['shops'], key=lambda s: s['npc']):
		sells = [i for i in s['sells'] if i in ('6256', '6365', '6529', '6530', '6532', '6533', '16083')]
		if sells and s['spot'][0] in zones and people.add(s['npc'], s['name'], s['side'] or '', s['spot']):
			shops.append(row(s['npc'], ','.join(i + ('*' if int(i) in s.get('limited', []) or i in s.get('limited', []) else '') for i in sells)))
	teach = [str(people.add(s['npc'], s['name'], s['side'] or '', s['spot'])) for s in t['trainers']]
	ranks = [row(r['to'], r['name'], r['level'], r['fishing'] or None, r['price'] or None, r.get('item'), people.add(r['npc'], r['npc_name'], '', r['spot']) if r.get('npc') else None,
		say(r['say'])) for r in t['ranks']]
	quests = []
	for q in t['quests']:
		if q['kind'] in QUESTS and q.get('spot') and not (q['kind'] == 'contest' and not q.get('rod')):
			for i, _, name in q.get('bring') or []:
				goods.add(i, name)
			quests.append(row(q['id'], q['name'], q['kind'], '' if q['side'] == 'B' else q['side'], q['level'], q['min_level'], q.get('fishing') or None, q.get('giver'),
				'%d,%s,%s' % (q['spot'][0], num(float(q['spot'][1])), num(float(q['spot'][2]))), ','.join('%d:%d' % (i, n) for i, n, _ in q.get('bring') or []), say(q['say'])))
	c = t['contest']
	contest = [row(say(c['name']), c['day'], c['starts'], c['hours'], '%d,%s,%s' % (c['home'][0], num(float(c['home'][1])), num(float(c['home'][2]))),
		c['prize']['rod'], ','.join('%d:%d' % (r['fish'], r['gives']) for r in c['rare']))]
	speed = [','.join('%d:%s' % (s['to'], num(float(s['per_point']))) for s in t['skill_speed']['by_skill'])]
	credit = '''-- Rods, lures and all that makes you a better fisher, who sells and teaches it, and the quests about fishing. From: data from
-- Efficient Games (https://efficient.games), licensed under CC BY 4.0, changed: sorted and shortened; AllTheThings (MIT); pfQuest
-- (MIT); cMaNGOS classic-db (GPL-3) and its server code (GPL-2, how skill rises); forever-db (GPL-3); the client's own tables
-- (wago.tools).'''
	return HEAD % credit + block('tackle', '''-- group|item|name|icon|Fishing it adds|skill it wants|level|slot or kind|minutes it lasts|Fishing when used|quality|side|map,x,y|price|s sold in
-- shops, n new in Forever, u nobody knows from where, o only once|how you get it|a line about it''', rows) \
		+ block('shops', '-- who (see people)|what of ours they sell, * = one or two at a time', shops) \
		+ block('trainers', '-- who teaches Fishing (see people)', [','.join(teach)]) \
		+ block('ranks', '-- up to|name|level|skill|price|book|who|how', ranks) \
		+ block('quests', '-- id|name|kind|side|level|from level|skill|giver|map,x,y|bring item:n,...|a line about it', quests) \
		+ block('contest', '-- name|day|starts|hours|map,x,y|the rod for the winner|rare fish:what it buys,...', contest) \
		+ block('speed', "-- up to this skill:good catches a point takes, by the original game's server code (cMaNGOS, its writers' own guess)", speed)


def names(people, goods):
	"""Who and what the other strings name: at the end of Tackle.lua, once everybody has asked."""
	return block('people', '-- id|name|side|map|x|y: everyone the book sends you to (EG Link, pfQuest)', people.lines()) \
		+ block('goods', '-- id|name|vendor copper|usual copper: things you do not fish up yourself', goods.lines())


def main():
	ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
	ap.add_argument('--out', default=OUT)
	out = ap.parse_args().out
	waters, places, pools, catches, tackle = (load(n + '.json') for n in ('waters', 'places', 'pools', 'catches', 'tackle'))
	people, goods = People(load('npcs.json', os.path.dirname(SRC))), Goods(catches)
	zones = {int(k): v for k, v in catches['map_names'].items()}
	zones.update({int(k): z['name'] for k, z in places['zones'].items()})
	files = {'Waters': waters_file(waters, places, levels()), 'Pools': pools_file(pools)}
	files['Fish'], _ = fish_file(catches, waters, pools, goods, people, load('quests.json', os.path.dirname(SRC)))
	files['Tackle'] = tackle_file(tackle, zones, people, goods) + names(people, goods)
	os.makedirs(out, exist_ok=True)
	if out == OUT:
		with open(MAP, 'w', encoding='utf-8', newline='\n') as fh: fh.write(map_file(files['Pools']))
	total = 0
	for name, text in sorted(files.items()):
		text = re.sub(r'[ \t]+\n', '\n', text)
		data = text.encode('utf-8')
		total += len(data)
		with open(os.path.join(out, name + '.lua'), 'wb') as fh:
			fh.write(data)
		print('%-12s %7d bytes' % (name + '.lua', len(data)))
	print('%-12s %7d bytes' % ('together', total))


if __name__ == '__main__':
	sys.exit(main())
