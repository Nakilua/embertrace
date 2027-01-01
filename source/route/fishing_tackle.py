"""fishing_tackle.py: everything that makes you a better fisher in WoW: Forever, and the way from 1 to 300.

  python3 route/fishing_tackle.py            writes questdb/data/fishing/tackle.json
  python3 route/fishing_tackle.py --report   the same, and prints a table to read

For the fishing journal: poles, lures, the line, hats, boots, gloves, camp pieces, food, who sells and teaches what and
where they stand, the four ranks, every quest about fishing, the Stranglethorn contest, how fast the skill rises, and
the best you can wear at each level.

Where the facts come from (each row's `from` names the ones that know it):
  client     the Forever client's own tables (wago.tools, build BUILD). In Forever a rod's, hat's or boot's bonus is an
             item stat (117, Fishing Skill), not a spell on it: share / 10000 * RandPropPoints[item level]. That sum
             gives +25 and +35 for the two rods whose tooltips EG Link read in the game, the same as the tooltips say.
  eglink     what players saw in Forever: vendors, trainers, quest rewards, loot windows. Data from Efficient Games
             (https://efficient.games), CC BY 4.0. `got` and `of`: windows that held it, windows opened there.
  att        AllTheThings' lists for Forever (MIT): the contest, Jang's shop, dungeon drops, vendors
  cmangos    the vanilla server's drops, vendors and quests (cMaNGOS classic-db, GPL-3). Vanilla's numbers: where Forever
             was seen to differ, Forever wins and both are kept.
  core       cMaNGOS' server code (mangos-classic, GPL-2): how skill rises. Its writers call it a guess.
  foreverdb  forever-db (GPL-3): what its players' recordings saw (shops opened, where people stood), and its drop rates
  questiedb  QuestieDB's own hand corrections for Forever (GPL-3, foreverItemFixes.lua). Its `generated` lists come from
             Wowhead: they are opened only to take the same facts out of forever-db (questdb/tools/taint.py).
             forever-db's merged vendor table, which has rows out of them, is not read.
  pfquest    pfQuest's spots (MIT): a second opinion on where a trainer stands
  quests     our own questdb/data/quests.json and npcs.json: levels, sides, spots
Trainers: addon/NakisEmber/Data/ProfTrainers.lua, corrected here where it has the wrong zone (TRAINER_SPOT).
Checked by a second pair of eyes; questdb/tests/test_fishing_tackle.py holds each mistake that was found.
No Wowhead, no foreverdata loot.json. TinyDB is not read here: this file's sources are the ones above.
"""
import collections
import csv
import glob
import json
import os
import re
import sys
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
QDB = os.path.join(ROOT, 'questdb')
SRC = os.path.join(QDB, '.sources')
OUT = os.path.join(QDB, 'data', 'fishing', 'tackle.json')
TRAINERS = os.path.join(ROOT, 'addon', 'NakisEmber', 'Data', 'ProfTrainers.lua')
WORK = '/tmp/fish-tackle'                  # the client's tables, downloaded once
BUILD = '1.60.1.71619'
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(QDB, 'tools'))
import farm_sources  # noqa: E402  (one reader of the server's dump for the whole repo)
import read_cmangos as classic  # noqa: E402
import read_foreverdb  # noqa: E402
import taint  # noqa: E402

FISHING = 356
STAT = '117'                               # ITEM_MOD_FISHING_SHORT, "Fishing Skill"
ROD = ('2', '20')                          # item class and subclass of a fishing pole
SLOTS = {'1': 'head', '8': 'feet', '10': 'hands', '17': 'rod', '16': 'back', '12': 'trinket', '11': 'finger', '2': 'neck'}
# RandPropPoints has a column per quality, and a place in it per slot
COLUMN = {'0': 'Good_', '1': 'Good_', '2': 'Good_', '3': 'Superior_', '4': 'Epic_'}
PLACE = {'1': 0, '17': 0, '5': 0, '7': 0, '8': 1, '10': 1, '3': 1, '6': 1, '12': 1}
MOBILE = {242498, 254695}                  # Reagent Bot and Repair Bot: a player's machines, they stand nowhere for long
SOLD_OUT = {6365, 6533}                     # one or two on the shelf: not there today does not mean never there
SIGHT = {'eglink', 'foreverdb'}            # the sources that saw a shop open in Forever
CAP = [(1, 75), (10, 150), (20, 225), (35, 300)]      # character level -> the highest Fishing its rank allows
SKILL_NOTE = 'cMaNGOS mangos-classic Player.cpp, GetFishingStepsNeededToLevelUp and UpdateFishingSkill'


# ---------------------------------------------------------------- reading
def client(table):
	folder = os.path.join(WORK, 'db2')
	os.makedirs(folder, exist_ok=True)
	path = os.path.join(folder, table + '.csv')
	if not os.path.exists(path) or not os.path.getsize(path):
		req = urllib.request.Request(f'https://wago.tools/db2/{table}/csv?build={BUILD}', headers={'User-Agent': 'questdb-fetch/1.0'})
		with urllib.request.urlopen(req, timeout=300) as r, open(path, 'wb') as fh:
			fh.write(r.read())
	with open(path, encoding='utf-8-sig', newline='') as fh:
		return list(csv.DictReader(fh))


def by(rows, key='ID'):
	return {r[key]: r for r in rows}


def load(*parts):
	with open(os.path.join(QDB, *parts), encoding='utf-8') as fh:
		return json.load(fh)


def eg(name):
	"""Every build's file of that name, oldest first: [(build, data)]."""
	files = glob.glob(os.path.join(SRC, 'eglink', 'data', '*', '*', name))
	return [(int(os.path.basename(os.path.dirname(f)).split('.')[-1]), json.load(open(f, encoding='utf-8')))
		for f in sorted(files, key=lambda f: int(os.path.basename(os.path.dirname(f)).split('.')[-1]))]


def vanilla():
	"""farm_sources.sources over whichever cMaNGOS dump is here (it wants a folder with `cmangos` in it)."""
	path = classic.newest(SRC)
	if not path:
		raise SystemExit(classic.NONE)
	real = os.path.dirname(os.path.abspath(path))
	folder = os.path.join(WORK, 'src')
	link = os.path.join(folder, 'cmangos')
	os.makedirs(folder, exist_ok=True)
	if not os.path.exists(link):
		os.symlink(real, link)
	return farm_sources.sources(folder)


class Client:
	"""The client's item, spell and enchant tables, and the sums we need from them."""

	def __init__(self):
		self.sparse, self.item = by(client('ItemSparse')), by(client('Item'))
		self.names = {r['ID']: r['Name_lang'] for r in client('SpellName')}
		self.points = by(client('RandPropPoints'))
		self.enchant = by(client('SpellItemEnchantment'))
		self.look = {r['ItemID']: r for r in client('ItemModifiedAppearance')}
		self.length = {r['ID']: int(r['Duration']) for r in client('SpellDuration')}
		self.misc = by(client('SpellMisc'), 'SpellID')
		self.wait = by(client('SpellCooldowns'), 'SpellID')
		self.effects, self.uses, self.reagents = collections.defaultdict(list), collections.defaultdict(list), {}
		for r in client('SpellEffect'):
			self.effects[r['SpellID']].append(r)
		eff = by(client('ItemEffect'))
		for r in client('ItemXItemEffect'):
			e = eff.get(r['ItemEffectID'])
			if e and e['SpellID'] != '0':
				self.uses[r['ItemID']].append(e['SpellID'])
		for r in client('SpellReagents'):
			got = [[int(r['Reagent_%d' % i]), int(r['ReagentCount_%d' % i])] for i in range(8) if r['Reagent_%d' % i] != '0']
			if got:
				self.reagents[r['SpellID']] = got
		self.abilities = [r for r in client('SkillLineAbility') if r['SkillLine'] == str(FISHING)]

	def bonus(self, i):
		"""The Fishing a worn item gives, from its item stat."""
		r = self.sparse.get(str(i))
		for k in range(10):
			if r and r.get('StatModifier_bonusStat_%d' % k) == STAT:
				p = self.points[r['ItemLevel']]
				col = COLUMN[r['OverallQualityID']] + str(PLACE[r['InventoryType']])
				return int(int(r['StatPercentEditor_%d' % k]) / 10000 * float(p[col]) + 0.5)
		return 0

	def wearables(self):
		return sorted(int(i) for i, r in self.sparse.items() if any(r.get('StatModifier_bonusStat_%d' % k) == STAT for k in range(10)))

	def skill_aura(self, spell):
		"""+Fishing a spell gives while it is on you, or None."""
		for e in self.effects.get(str(spell), ()):
			if e['EffectAura'] in ('30', '98') and e['EffectMiscValue_0'] == str(FISHING):
				return int(float(e['EffectBasePointsF']))

	def lure(self, spell):
		"""(bonus, seconds or None when it stays, enchant id) of a spell that puts something on the pole."""
		for e in self.effects.get(str(spell), ()):
			if e['Effect'] in ('53', '54'):
				n = self.enchant.get(e['EffectMiscValue_0'])
				for k in range(3):
					got = n and n['Effect_%d' % k] == '3' and self.skill_aura(n['EffectArg_%d' % k])
					if got:
						return got, int(n['Duration']) if e['Effect'] == '54' else None, int(n['ID'])

	def seconds(self, spell):
		ms = self.length.get(self.misc.get(str(spell), {}).get('DurationIndex'), 0)
		return ms // 1000 if ms > 0 else None

	def icon(self, i):
		fid = int(self.item.get(str(i), {}).get('IconFileDataID') or 0)
		if not fid:
			look = self.look.get(str(i))
			if look:
				if not hasattr(self, 'art'):
					self.art = {r['ID']: int(r['DefaultIconFileDataID']) for r in client('ItemAppearance')}
				fid = self.art.get(look['ItemAppearanceID'], 0)
		return fid or None


# ---------------------------------------------------------------- who sells it
def spot(p):
	return [p['uiMap'], round(p['mapX'] * 100, 1), round(p['mapY'] * 100, 1)]


def att_vendors(ids):
	"""{npc: {item}} from AllTheThings' Forever zone files: the ids listed inside a vendor's block."""
	out = collections.defaultdict(set)
	root = os.path.join(SRC, 'allthethings', '.contrib', '.db', 'forever', 'zones')
	for f in glob.glob(os.path.join(root, '**', '*.lua'), recursive=True):
		inside, npc, depth = False, None, 0
		for line in open(f, encoding='utf-8'):
			tabs = len(line) - len(line.lstrip('\t'))
			if re.match(r'\t*n\(VENDORS, \{', line):
				inside, home = True, tabs
			elif inside and tabs <= home and line.strip().startswith('}'):
				inside, npc = False, None
			elif inside:
				m = re.match(r'\t*n\((\d+), \{', line)
				if m:
					npc, depth = int(m[1]), tabs
				elif npc and tabs <= depth:
					npc = None
				m = npc and re.match(r'\t*(?:i\()?(\d{4,6})\b', line)
				if m and int(m[1]) in ids:
					out[npc].add(int(m[1]))
	return out


class Recordings:
	"""forever-db's recordings as they came in, after its own checkup (combed) and its author's (recorded). shops:
	{npc: [the items of one visit, ...]}; stood: {'c123' or 'o45': {uiMap: [[x, y], ...]}}, where a player met it."""

	def __init__(self):
		self.shops, self.stood = collections.defaultdict(list), collections.defaultdict(lambda: collections.defaultdict(list))
		for part in ('combed', 'recorded'):
			for f in sorted(glob.glob(os.path.join(SRC, 'foreverdb', part, '*.json'))):
				with open(f, encoding='utf-8') as fh:
					d = json.load(fh)
				# `vend` is the recordings' own name for what a shop showed a player: not forever-db's merged table
				# of that name, which holds Kovarel's rows and is not read
				for n, its in (d.get('vend') or {}).items() if isinstance(d.get('vend'), dict) else ():
					if isinstance(its, dict):
						self.shops[int(n)].append({int(i) for i in its if i.isdigit()})
				for key, maps in (d.get('sp') or {}).items() if isinstance(d.get('sp'), dict) else ():
					for m, xy in maps.items() if isinstance(maps, dict) else ():
						self.stood[key.replace(':', '')][int(m)] += [[x / 10, y / 10] for x, y in zip(xy[::2], xy[1::2])]


def hand_fixes(ids):
	"""{npc: {item}}: sellers QuestieDB's people added by hand for Forever."""
	out = collections.defaultdict(set)
	text = open(os.path.join(SRC, 'questiedb', 'src', 'corrections', 'Forever', 'foreverItemFixes.lua'), encoding='utf-8').read()
	for i, body in re.findall(r'\n        \[(\d+)\] = \{(.*?)\n        \},', text, re.S):
		for who in re.findall(r'itemKeys\.vendors(?:_add)?\] = \{([\d, ]+)\}', body) if int(i) in ids else ():
			for n in re.findall(r'\d+', who):
				out[int(n)].add(int(i))
	return out


def sellers(ids, van, npcs, rec, fdb):
	"""{npc: name, side, spot, sells {item: [who says so], + limited}}. Forever sightings first. A thing the old game's
	shop had, that never runs out, and that was not there when the shop was opened in Forever, goes to `old_only`."""
	src, cre = van[0], van[1]
	got, opened = {}, collections.Counter()

	def row(n):
		return got.setdefault(n, {'name': None, 'side': None, 'spot': None, 'sells': {}, 'limited': []})
	for _, d in eg('vendors.json'):
		for n, v in d['vendors'].items():
			opened[int(n)] += bool(v.get('entries'))
			for e in v.get('entries', {}).values():
				i = e.get('itemId')
				if i in ids and int(n) not in MOBILE:
					r = row(int(n))
					r['sells'].setdefault(i, set()).add('eglink')
					if v.get('positions'):
						r['spot'] = spot(v['positions'][0])
					if e.get('limited') and i not in r['limited']:
						r['limited'].append(i)
	for n, visits in rec.shops.items():
		if n in MOBILE:
			continue
		opened[n] += len(visits)
		for i in set().union(*visits) & ids:
			row(n)['sells'].setdefault(i, set()).add('foreverdb')
	for who, listed in (('att', att_vendors(ids)), ('questiedb', hand_fixes(ids))):
		for n, its in listed.items():
			for i in its:
				row(n)['sells'].setdefault(i, set()).add(who)
	for i in ids:
		for how, n, _ in src.get(i, ()):
			if how == 'v':
				row(n)['sells'].setdefault(i, set()).add('cmangos')
	out = []
	for n, r in got.items():
		q = npcs.get(str(n), {})
		side = {'A': 'A', 'H': 'H', 'AH': 'B'}.get(q.get('faction')) or ('B' if fdb['nfac'].get(n) == 'AH' else None)
		place = r['spot'] or (q.get('pos') or [None])[0]
		if not place:                          # only forever-db knows where they stand
			met = rec.stood.get('c%d' % n) or {m: [[xy[0] / 10, xy[1] / 10]] for m, xy in fdb['spm'].get('c%d' % n, {}).items()}
			place = next(([m, *xy[0]] for m, xy in met.items()), None)
		gone = [i for i, w in r['sells'].items() if w == {'cmangos'} and opened[n] > 1 and i not in SOLD_OUT]
		one = {'npc': n, 'name': q.get('name') or cre.get(n, ('?',))[0], 'side': side, 'spot': place,
			'seen': opened[n] > 0, 'opened': opened[n],
			'sells': {str(i): sorted(w) for i, w in sorted(r['sells'].items()) if i not in gone}}
		if gone:
			one['old_only'] = sorted(gone)
		if r['limited']:
			one['limited'] = sorted(r['limited'])
		out.append(one)
	return sorted(out, key=lambda r: (not r['seen'], -len(r['sells']), r['npc']))


# ---------------------------------------------------------------- how fast it rises
def steps(skill):
	return 1 if skill < 75 else skill // 44


def climb():
	"""Good catches the server's rule asks for to go from each skill to the next: the exact average, by working
	through every chance. Steps left over carry on to the next point, as the server keeps them."""
	have, need = {0: 1.0}, {}
	for skill in range(1, 300):
		n, waiting, done, casts = steps(skill), have, collections.defaultdict(float), 0.0
		while waiting:
			nxt = collections.defaultdict(float)
			for s, p in waiting.items():
				casts += p
				for more, q in ((2, 1 / (n + 1)), (1, n / (n + 1))):
					if s + more >= n:
						done[s + more - n] += p * q
					else:
						nxt[s + more] += p * q
			waiting = {s: p for s, p in nxt.items() if p > 1e-12}
		need[skill], have = casts, done
	return need


def skill_speed():
	need = climb()
	bands = []
	for lo, hi in ((1, 75), (75, 150), (150, 225), (225, 300)):
		c = sum(need[s] for s in range(lo, hi))
		bands.append({'from': lo, 'to': hi, 'catches': round(c), 'per_point': round(c / (hi - lo), 1)})
	fine = []
	for s in range(1, 300):
		if not fine or fine[-1]['most'] != steps(s):
			fine.append({'from': s, 'to': s, 'least': (steps(s) + 1) // 2, 'most': steps(s), 'per_point': 0})
		fine[-1]['to'] = s
	for f in fine:
		f['per_point'] = round(sum(need[x] for x in range(f['from'], f['to'] + 1)) / (f['to'] + 1 - f['from']), 1)
	return {'guess': True, 'from': ['core'], 'rule': SKILL_NOTE,
		'note': 'Good catches for each point of Fishing. This is how the old game is thought to work: the people who wrote the '
			'server code call it a guess, and nobody has counted it in Forever yet. The journal can count your own.',
		'bands': bands, 'by_skill': fine, 'by_skill_read': 'from and to are your Fishing now. least and most: good catches one point can take. per_point: the average, counting the luck left over from earlier points, which the server keeps.', 'all': round(sum(need.values())),
		'only_good_catches': 'A fish that gets away gives nothing, so a lure that stops them getting away also speeds up your skill. '
			'Where you fish does not change how fast it rises, as long as you catch something.',
		'bobber': 30}


# ---------------------------------------------------------------- hand-made: what a table cannot say
# item -> how you get it, in the order to try. Drop rates and vendors are looked up and added below.
QUEST_ITEM = {12225: 1141, 19022: 7815, 19970: 8193, 19972: 8221, 19971: 8224, 19969: 8225, 6811: 1580, 286732: 99143, 259890: 91610,
	274026: 8193}
NEW = {285094, 291005, 268880, 259846, 273495, 273636, 279965, 279966, 279967, 273141, 273119, 276272, 276273, 276274, 276275,
	274026, 276278, 276279, 276280, 274974, 286732, 259890, 276203, 273295}
NOTE = {
	6256: 'Every fisher starts here. No bonus, but you cannot cast without a pole.',
	6365: 'Only one on the shelf at a time. If it is gone, come back later.',
	12225: 'A gift from Gubber Blump in Auberdine for six Darkshore Grouper.',
	6367: 'Found in the Shellfish Traps in the sea off Shadowprey Village. The traps only open while you are on Fish in a Bucket, and you '
		'can only take that one while you are on Catch of the Day. So do not hand in Catch of the Day until you have the pole. It is '
		'not soulbound, so a Horde fisher can sell it on.',
	19022: 'Kill 15 Saltwater Snapjaws for Katoom in Revantusk Village.',
	19970: 'For the winner of the Stranglethorn contest, once a week. The best pole there is.',
	285094: 'Lord Angler, a rare mob in Dustwallow Marsh, carries it.',
	6366: 'In the old game it came out of the water now and then. The Forever server says it is not handing it out yet.',
	19972: "Give Fishbot 5000 a Keefer's Angelfish during the contest.",
	19969: "Give Fishbot 5000 a Brownell's Blue Striped Racer during the contest.",
	7996: 'It is in the game files, but none of our sources says how to get it.',
	259846: 'No bonus just for wearing it. Use it for a free lure on your pole: +25 for 10 minutes, every 10 minutes.',
	268880: 'Works just like a Shiny Bauble. None of our sources says where it comes from.',
	291005: "Take some from a Fishing Rack or a Fishing Hut at a camp. You can hold five.",
	6529: 'The first lure, and any fisher can use it. Most trade shops and fishing shops have it.',
	6530: 'Sold with the fishing gear. Ghouls carry them too.',
	6532: 'The strongest lure you can always buy. It lasts 10 minutes.',
	11152: 'The murlocs on the Hillsbrad coast carry the formula.',
	6811: 'Twenty of them for finding the Electropellers in Darkshore.',
	7307: 'The Rotted One in Duskwood carries them.',
	6533: 'The strongest lure. Fishing shops keep only one or two at a time. Engineers make three at once.',
	19971: "Give Fishbot 5000 a Dezian Queenfish during the contest. It stays on the pole for good.",
	286732: 'Toss it in the water. One coin from Lee Brown in Elwynn Forest, so save it for a hard spot.',
	276203: 'Not a pole at all: it is a polearm with a hook on it. You cannot fish with it.',
	8957: "Sit and eat it for ten seconds. We don't know yet where the recipe comes from.",
	3567: 'Not a pole: it is a gun.',
	4598: 'Not a pole: it goes boom in the water.',
}
FOODS = (6316, 5476, 4593, 4594, 13930, 8957)
RAW = {6317, 5468, 6308, 6362, 13758, 8959}         # what they are cooked from
RECIPE = {6316: 6329, 5476: 5485, 4593: 6330, 4594: 6369, 13930: 13941}
KIT = {6256, 6365, 6529, 6530, 6532, 6533, 273636, 16083}
LURES = (6529, 268880, 6530, 6811, 291005, 6532, 7307, 6533)
JANG = {276275: ('coin', 1), 276273: ('coin', 1), 19979: ('coin', 1), 276272: ('coin', 1), 276274: ('coin', 1),
	276278: ('fish', 1), 276279: ('fish', 5), 276280: ('fish', 10), 274974: ('fish', 20)}
JANG_SAYS = {276275: 'A little fish that follows you.', 276273: 'To carry in your other hand, for looks.',
	19979: 'A trinket that turns you into a fish: you breathe water and swim faster.',
	276272: 'For looks. It has no Fishing on it.', 276274: 'Use them to walk on water for 5 minutes, once an hour. Being hit ends it.',
	276278: 'Money.', 276279: 'More money.', 276280: 'A good deal more money.', 274974: 'Our sources do not say what is in it.'}
# quest -> [kind, needs a rod, what to do in plain words]
QUESTS = [
	(6607, 'rank', True, 'Catch four rare fish, each in its own water, and Nat Pagle teaches you Artisan Fishing.'),
	(6608, 'rank', False, 'Lumak sends you to Nat Pagle. You can also go straight to Nat.'),
	(6609, 'rank', False, 'Grimnur sends you to Nat Pagle. You can also go straight to Nat.'),
	(1141, 'gear', True, 'Catch 6 Darkshore Grouper in the sea off Darkshore for Gubber Blump.'),
	(7815, 'gear', False, 'Kill 15 Saltwater Snapjaws along the shore for Katoom.'),
	(1579, 'catch', True, 'Fish 8 Gaffer Jacks out of the sea by Auberdine.'),
	(1580, 'gear', True, 'Fish 12 Electropellers out of the lakes and streams of Darkshore. Do Gaffer Jacks first.'),
	(127, 'catch', True, 'Bring 10 Spotted Sunfish to Lakeshire. Fish them out of Lake Everstill, or take them off the murlocs.'),
	(89228, 'catch', True, 'Bring 10 Raw Winter Squid. They bite on the coast of Azshara from late September to mid March. Bought ones count too.'),
	(91610, 'catch', True, 'Bring 10 Raw Winter Squid. They bite on the coast of Azshara from late September to mid March. Bought ones count too.'),
	(96050, 'camp', True, 'Raise your Fishing to 20, then learn to make a Fish Bowl.'),
	(97920, 'camp', True, 'Raise your Fishing to 20, then learn to make a Fish Bowl.'),
	(97943, 'camp', True, 'Raise your Fishing to 20, then learn to make a Fish Bowl.'),
	(97904, 'camp', True, 'Raise your Fishing to 20, then learn to make a Fish Bowl.'),
	(97932, 'camp', True, 'Raise your Fishing to 20, then learn to make a Fish Bowl.'),
	(97956, 'camp', True, 'Raise your Fishing to 20, then learn to make a Fish Bowl.'),
	(97967, 'camp', True, 'Raise your Fishing to 20, then learn to make a Fish Bowl.'),
	(95065, 'story', False, 'Bring old Gilbert Gray in the Stormwind harbor a Shiny Bauble and 3 Nightcrawlers.'),
	(99143, 'gear', False, 'Take 6 pieces of Shiny Junk from the murloc camp nearby for Lee Brown.'),
	(5421, 'gear', False, 'Empty the Shellfish Traps in the sea for 5 Shellfish. Swap them for a Bloodbelly Fish. You can only take it while you are on Catch of the Day.'),
	(5386, 'story', False, "Bring 2 Bloodbelly Fish to Ghost Walker Post. Jinar'Zillen in Shadowprey Village swaps them for Shellfish."),
	(7816, 'story', False, "A big turtle swallowed Katoom's best lure. Find Gammerita on the coast and take it back. It is a group quest."),
	(99127, 'story', False, 'Look into the fish traps in Crystal Lake for Jason Mathers.'),
	(99128, 'story', False, 'Murlocs eat the fish of Crystal Lake. Kill 7 Murlocs and 4 Murloc Streamrunners.'),
	(99129, 'story', False, 'Ask Remy "Two Times" in Goldshire what to do about the murlocs.'),
	(99130, 'story', False, 'Bring Remy 6 Vials of Animal Blood and 18 Duskweed Petals. He makes murloc bait out of them.'),
	(99131, 'story', False, 'Tell Jason Mathers that his bait is ready.'),
	(6142, 'story', False, 'Open clams by the shipwreck up north for 10 pieces of Soft-shelled Clam Meat.'),
	(86614, 'story', False, 'A fishing toolbox washed up at the Loch holds a silver hair clip. Bring it to its owner.'),
	(93430, 'story', False, "A Lost One stole Pelluk's lucky lure. Take it back."),
	(89015, 'story', False, 'Hunt a Mammoth Shark far out off Azshara. Bring friends, not a pole.'),
	(91611, 'story', False, 'Hunt a Mammoth Shark far out off Azshara. Bring friends, not a pole.'),
	(96561, 'story', False, 'Find the pond an old soldier wanted to fish with his friends, on Mount Hyjal.'),
	(8193, 'contest', True, 'Be the first to bring Riggle Bassbait 40 Speckled Tastyfish.'),
	(8194, 'contest', True, 'Bring Jang 5 Speckled Tastyfish, as often as you like.'),
	(8221, 'contest', True, "Bring Fishbot 5000 one Keefer's Angelfish."),
	(8224, 'contest', True, 'Bring Fishbot 5000 one Dezian Queenfish.'),
	(8225, 'contest', True, "Bring Fishbot 5000 one Brownell's Blue Striped Racer."),
	(97065, 'contest', True, "Swap a Keefer's Angelfish for 3 Speckled Tastyfish at \"Flipfin\"."),
	(97066, 'contest', True, "Swap a Brownell's Blue Striped Racer for 3 Speckled Tastyfish at \"Flipfin\"."),
	(97067, 'contest', True, 'Swap a Dezian Queenfish for 3 Speckled Tastyfish at "Flipfin".'),
	(8228, 'contest', False, 'Grinkle in Orgrimmar tells you about the contest.'),
	(8229, 'contest', False, 'Barrus in Ironforge tells you about the contest.'),
	(8227, 'story', False, "Bring Nat Pagle the tape measure he lost in Zul'Gurub. The Forever server knows this quest, but we have not seen anyone do it."),
	(8524, 'war', True, "Ahn'Qiraj war effort: bring 20 Rainbow Fin Albacore. The Forever server knows this quest, but we have not seen anyone do it."),
	(8528, 'war', True, "Ahn'Qiraj war effort: bring 20 Spotted Yellowtail. The Forever server knows this quest, but we have not seen anyone do it."),
	(8613, 'war', True, "Ahn'Qiraj war effort: bring 20 Spotted Yellowtail. The Forever server knows this quest, but we have not seen anyone do it."),
]
# what quests.json has wrong or leaves out, and who says so
QUEST_FIX = {
	8229: {'end': 'npc:15119', 'end_spot': [1455, 28.2, 74.4]},        # AllTheThings: the Alliance flier stays with Barrus
	1579: {'fishing': 30},                                             # AllTheThings and cMaNGOS (RequiredSkillValue)
	# AllTheThings and cMaNGOS (PrevQuestId -5386): only while you are on Catch of the Day, which starts at level 32
	5421: {'min_level': 32, 'own_level': 25, 'while_on': 5386},
	96561: {'bring': [274795, 274800]},                                # EG Link's quest text
}
# npc -> the spot ProfTrainers.lua should have: zone maps overlap at their edges, and it put him in Felwood
TRAINER_SPOT = {12961: [1440, 10.8, 33.7]}                             # cMaNGOS, pfQuest and AllTheThings: Ashenvale
DARKWOOD = {'cmangos': [1431, 1433, 1437, 1424, 1440, 1442], 'att': [1440, 1417, 1424, 1434, 1433, 1437]}   # uiMaps of 6366's waters
SEASON_MAPS = [1447, 1446, 1425, 1444, 1434]                           # AllTheThings, holidays/seasonal fish.lua
NAT_FISH = {16967: ('Verdantis River', 1444), 16970: ('Misty Reed Strand', 1435), 16968: ("Sar'theris Strand", 1443), 16969: ('Savage Coast', 1434)}
CAMP = [
	(279967, 1, 1229745, 'Any fishing trainer teaches it for 1 silver, once your Fishing is 20.', 'Sit by it and all your stats go up 8% for an hour. '
		'It does not add to Blessing of Kings.'),
	(279965, 2, 1262990, 'Blueprint: Fishing Rack, from Gelihast in Blackfathom Deeps.', "Take Camper's Lures from it, sit by it, and for an hour your "
		'fishing brings up extra things. It does what the Fish Bowl does too.'),
	(279966, 3, 1262998, "Blueprint: Fishing Hut, from Jammal'an the Prophet in the Sunken Temple.", "Take Camper's Lures from it, sit by it, and for an "
		'hour your fishing brings up better extra things. It does what the Fish Bowl does too.'),
]
BLUEPRINT = {279965: (273141, 6243), 279966: (273119, 5710)}


# ---------------------------------------------------------------- putting it together
class Tackle:
	def __init__(self):
		self.c = Client()
		self.van = vanilla()
		self.extra, self.inst = farm_sources.sources.extra, farm_sources.sources.instances
		self.quests, self.npcs = load('data', 'quests.json'), load('data', 'npcs.json')
		self.fdb = read_foreverdb.read(os.path.join(SRC, 'foreverdb'), {'drop', 'odrop', 'npc', 'item', 'nfac', 'seen', 'spm', 'spz'})
		taint.apply(self.fdb, os.path.join(SRC, 'questiedb'))      # no Wowhead-derived rows, as in build.py
		self.rec = Recordings()
		self.visits = collections.defaultdict(list)          # {npc: [the items of one build's windows, ...]}
		for _, d in eg('vendors.json'):
			for n, v in d['vendors'].items():
				if v.get('entries'):
					self.visits[int(n)].append({e.get('itemId') for e in v['entries'].values()})
		self.need = {i: (lv, sk) for i, lv, sk in self._search()}
		self.gotten = self._windows()
		self.told = {}
		for b, d in eg('quests.enUS.json'):
			for q, v in d['quests'].items():
				if v.get('rewards'):
					self.told[int(q)] = v['rewards']
		self.handed = collections.Counter()                  # {quest: different hand-ins EG Link kept}
		for _, d in eg('turn_ins.json'):
			for part in ('quests', 'withLegacy'):            # apart, because the Diplomat talent changes the reputation
				for q, v in d[part].items():
					self.handed[int(q)] += len(v)
		self.server = {}
		for b, d in eg('item_hotfixes.enUS.json'):
			for i, v in d['items'].items():
				self.server[int(i)] = v
		self.shops = sellers(KIT, self.van, self.npcs, self.rec, self.fdb)
		self.food_shops = sellers(RAW | set(RECIPE.values()), self.van, self.npcs, self.rec, self.fdb)

	def _search(self):
		"""Needs of the items whose full row the client does not carry (Ravaged Fishing Pole): AllTheThings' copy
		of the client's ItemSearchName has them."""
		p = os.path.join(SRC, 'allthethings', '.contrib', '.db', 'forever', '.config', '.wago', f'ItemSearchName.{BUILD}.csv')
		if os.path.exists(p):
			for r in csv.DictReader(open(p, encoding='utf-8-sig', newline='')):
				if r['RequiredSkill'] == str(FISHING):
					yield int(r['ID']), int(r['RequiredLevel']), int(r['RequiredSkillRank'])

	def _windows(self):
		"""{item: {source: [windows with it, windows opened, spot]}} from EG Link's loot."""
		out, files = collections.defaultdict(dict), eg('loot.json')

		def plain(k):                          # npc:948|quest|group -> npc:948
			return k.split('|')[0].replace('fishing:', 'water:')
		opened, where = collections.Counter(), {}
		self.opened = opened
		for _, d in files:
			for k, v in d.get('sources', {}).items():
				opened[plain(k)] += v.get('windows', 0)
				for i, hit in v.get('items', {}).items():
					out[int(i)][plain(k)] = out[int(i)].get(plain(k), 0) + hit.get('drops', 0)
					if v.get('positions'):
						where.setdefault((int(i), plain(k)), spot(v['positions'][0]))
		return {i: {k: [n, opened[k], where.get((i, k))] for k, n in got.items()} for i, got in out.items()}

	def places(self, key, m, start=None):
		"""Every spot of a mob or a trap on one map: where a player met one in Forever first, then the nearest to `start`."""
		out = []
		for tab in ('spz', 'spm'):                # spm also has where the player stood beside it: not a second trap
			xy = self.fdb[tab].get(key, {}).get(m, ())
			for x, y in zip(xy[::2], xy[1::2]):
				if all(abs(x / 10 - p[1]) + abs(y / 10 - p[2]) > 1 for p in out):
					out.append([m, x / 10, y / 10])
		met = self.rec.stood.get(key, {}).get(m, ())

		def far(p):                               # a zone's map is half again as wide as it is high
			return (p[1] - start[1]) ** 2 * 2.25 + (p[2] - start[2]) ** 2 if start else 0
		return sorted(out, key=lambda p: (not any(abs(p[1] - x) + abs(p[2] - y) < 1.2 for x, y in met), far(p)))

	# -- one item
	def name(self, i):
		r = self.c.sparse.get(str(i))
		return (r and r['Display_lang']) or self.server.get(i, {}).get('name') or (self.fdb['item'].get(i) or [None])[0] or self.van[3].get(i, (None,))[0]

	def takes(self, spell):
		return [[x, n, self.name(x)] for x, n in self.c.reagents[str(spell)]]

	def quest_level(self, q):
		return self.quests[str(q)]['min_level'] or 1

	def base(self, i):
		r, old = self.c.sparse.get(str(i)), self.van[3].get(i)
		out = {'id': i, 'name': self.name(i)}
		if r:
			out.update(level=int(r['RequiredLevel']), fishing=int(r['RequiredSkillRank']) if r['RequiredSkill'] == str(FISHING) else 0,
				quality=int(r['OverallQualityID']), item_level=int(r['ItemLevel']), binds=r['Bonding'] == '1', sell=int(r['SellPrice']))
		elif i in self.need:
			f = self.fdb['item'].get(i) or []
			out.update(level=self.need[i][0], fishing=self.need[i][1], quality=f[1] if len(f) > 1 else None, item_level=f[3] if len(f) > 3 else None)
		out['icon'] = self.c.icon(i)
		if i in NEW:
			out['new'] = True
		if i in NOTE:
			out['note'] = NOTE[i]
		out['get'] = self.ways(i)
		go = self.first_spot(out['get'])
		if go and i != 291005:                # a Rack or Hut stands wherever somebody camps
			out['go'] = go
		out['from'] = sorted({w for g in out['get'] for w in g['from']} | ({'client'} if r else set()) | ({'cmangos'} if old else set()))
		seen = any(g.get('seen') for g in out['get'])
		listed = any('att' in g['from'] for g in out['get'])
		told = any(g.get('told') for g in out['get'])
		out['sure'] = 'seen' if seen else 'told' if told else 'listed' if listed else 'old' if out['get'] and old else 'files'
		return out

	def first_spot(self, ways):
		"""Where to go for it: the quest's giver, or where the first body or trap stands. A shop item has many (see shops)."""
		for g in ways:
			if g['how'] in ('quest', 'contest'):
				return (self.quests[str(g['quest'])]['start_pos'] or [None])[0]
			if g['how'] == 'shop':
				return None
			if g.get('spots') or g.get('spot'):
				return (g.get('spots') or [g['spot']])[0]

	def ways(self, i):
		out = []
		shops = [s for s in self.shops if str(i) in s['sells']]
		if shops:
			seen = [s for s in shops if SIGHT & set(s['sells'][str(i)])]
			r = self.c.sparse.get(str(i))
			out.append({'how': 'shop', 'price': int(r['BuyPrice']) if r else None, 'shops': len(shops), 'seen_at': len(seen),
				'limited': any(i in s.get('limited', ()) for s in shops) or i in SOLD_OUT, 'seen': bool(seen),
				'from': sorted({w for s in shops for w in s['sells'][str(i)]})})
		q = QUEST_ITEM.get(i)
		if q:
			told = self.told.get(q, {})
			count = next((x['count'] for x in (told.get('items') or []) + (told.get('choices') or []) if x['itemId'] == i), None)
			frm = [w for w, ok in (('eglink', count), ('cmangos', q in self.extra['reward'].get(i, ()))) if ok]
			att = i in (19970, 19969, 19971, 19972, 274026)
			row = self.quests[str(q)]
			out.append({'how': 'contest' if 'event' in row['flags'] else 'quest', 'quest': q, 'name': row['name'], 'side': row['faction'],
				'min_level': row['min_level'], 'n': count or 1, 'seen': self.handed[q] > 0, 'told': bool(count), 'from': sorted(frm + (['att'] if att else [])) or ['quests']})
		out += self.drops(i)
		if i in JANG:
			kind, n = JANG[i]
			out.append({'how': 'jang', 'npc': 15078, 'spot': [1434, 27.4, 76.8], 'costs': [274026 if kind == 'coin' else 19807, n], 'from': ['att']})
		if i == 6533:
			out.append({'how': 'craft', 'skill': 'Engineering', 'at': 150, 'spell': 9271, 'makes': 3, 'takes': self.takes('9271'), 'from': ['client']})
		return out

	def drops(self, i):
		"""Bodies, traps and water: the old chance, forever-db's, and what EG Link's players opened."""
		cre, obj = self.van[1], self.van[2]
		rows = {}
		if i in set(FOODS) or i in KIT and i not in (6530,):
			return []
		for how, e, p in self.van[0].get(i, ()):
			if how in 'uo':
				rows.setdefault(('npc' if how == 'u' else 'object', e), {})['old_pct'] = round(p, 2)
		for tab, kind in (('drop', 'npc'), ('odrop', 'object')):
			v = self.fdb[tab].get(i) or []
			for e, rate in zip(v[::2], v[1::2]):       # a recording only when forever-db says out of how many
				count = self.fdb['seen'].get('%s%d' % (kind[0] if kind == 'object' else 'c', e), {}).get(i)
				rows.setdefault((kind, e), {}).update({'rec_pct': round(rate / 100, 2), 'rec_got': count[0], 'rec_of': count[1]} if count and rate
					else {'fdb_pct': round(rate / 100, 2) if rate else None})
		for v in rows.values():                # the same number twice is forever-db passing the old one on
			if 'old_pct' in v and v.get('fdb_pct') == v['old_pct']:
				del v['fdb_pct']
		for k, (got, of, where) in self.gotten.get(i, {}).items():
			kind, _, e = k.partition(':')
			if kind in ('npc', 'object') and got:
				rows.setdefault((kind, int(e)), {}).update(got=got, of=of, spot=where, seen=True)
		if i == 285094:
			rows.setdefault(('npc', 14236), {}).update(att=True, spots=self.places('c14236', 1445))
		if i in (273141, 273119):
			rows.setdefault(('npc', BLUEPRINT[279965 if i == 273141 else 279966][1]), {})['att'] = True
		if i == 6367:
			rows[('object', 176582)].update(att=True, quest=5421, spots=self.places('o176582', 1443, [1443, 22.4, 73.0]), got=0, of=self.opened['object:176582'])
		if i == 6366:                         # forever-db names five wolves with no rate, but the server does not give the rod
			rows = {}
		best = sorted(rows.items(), key=lambda kv: (not kv[1].get('seen'), -(kv[1].get('old_pct') or kv[1].get('rec_pct') or kv[1].get('fdb_pct') or 0)))
		out = []
		for (kind, e), v in best[:6]:
			who = self.npcs.get(str(e), {}) if kind == 'npc' else {}
			nm = who.get('name') or (cre if kind == 'npc' else obj).get(e, (None,))[0] or (self.fdb['npc'].get(e) or [None])[0] or {612090: 'Fishing Rack', 612092: 'Fishing Hut'}.get(e)
			frm = (['cmangos'] if 'old_pct' in v else []) + (['eglink'] if v.get('seen') else []) + (['foreverdb'] if {'rec_pct', 'fdb_pct'} & set(v) else []) + (['att'] if v.pop('att', None) else [])
			place = v.pop('spot', None) or (who.get('pos') or [None])[0]
			g = {'how': 'drop' if kind == 'npc' else 'object', kind: e, 'name': nm, 'spot': place, 'from': frm}
			g.update({k: x for k, x in v.items() if x is not None})
			inside = self.inst.get(('u' if kind == 'npc' else 'o', e))
			if inside:
				g['inside'] = inside
			out.append(g)
		if len(best) > 6:
			out[-1]['and_more'] = len(best) - 6
		return out

	# -- the lists
	def rods(self):
		out = []
		for i in sorted({6256, 285094, 6366} | {i for i in self.c.wearables() if self.c.sparse[str(i)]['InventoryType'] == '17'}):
			r = self.base(i)
			r['bonus'] = self.c.bonus(i) if str(i) in self.c.sparse else None
			if i == 285094:
				r['unknown'] = 'its bonus: the files this list is built from do not say'
				r['sure'] = 'listed'
			if i == 6366:
				old = next(x for x in self.old_items if x['entry'] == '6366')
				r.update(bonus=15, level=int(old['RequiredLevel']), fishing=int(old['RequiredSkillRank']), item_level=int(old['ItemLevel']), quality=1,
					hidden=True, sure='old', get=[{'how': 'water', 'old_pct': 0.05, 'areas': sorted({a for a, _ in self.extra['fish'].get(6366, ())}),
						'maps': sorted(set(DARKWOOD['cmangos']) | set(DARKWOOD['att'])), 'maps_by': DARKWOOD, 'from': ['cmangos', 'att']}],
					**{'from': ['att', 'cmangos', 'eglink']})
			if i == 6367:                         # you need both quests to open a trap, and the first one starts at 32
				r['quests'] = [5386, 5421]
				r['found_from'] = self.quests['5386']['min_level']
			out.append(r)
		return sorted(out, key=lambda r: (r['fishing'], r['level'], r['bonus'] or 0))

	def not_rods(self):
		out = []
		for i, what in ((276203, 'polearm'), (3567, 'gun'), (4598, 'explosive')):
			it = self.c.item.get(str(i)) or {}
			assert (it.get('ClassID'), it.get('SubclassID')) != ROD, i
			out.append({'id': i, 'name': self.name(i), 'what': what, 'note': NOTE[i], 'from': ['client']})
		return out

	def lures(self):
		out = []
		for i in LURES:
			r = self.base(i)
			for sp in self.c.uses[str(i)]:
				got = self.c.lure(sp)
				if got:
					r.update(bonus=got[0], minutes=got[1] // 60, spell=int(sp), enchant=got[2])
			r['stack'], hold = int(self.c.sparse[str(i)]['Stackable']), int(self.c.sparse[str(i)]['MaxCount'])
			if hold:
				r['hold'] = hold
			out.append(r)
		return sorted(out, key=lambda r: (r['fishing'], r['bonus']))

	def line(self):
		r = self.base(19971)
		sp = self.c.uses['19971'][0]
		got = self.c.lure(sp)
		r.update(bonus=got[0], spell=int(sp), enchant=got[2], stays=True)
		return [r]

	def gear(self):
		out = {'head': [], 'hands': [], 'feet': [], 'other': []}
		for i in self.c.wearables():
			slot = SLOTS[self.c.sparse[str(i)]['InventoryType']]
			if slot != 'rod':
				r = self.base(i)
				r['bonus'] = self.c.bonus(i)
				out[slot].append(r)
		hat = self.base(259846)
		got = self.c.lure(self.c.uses['259846'][0])
		hat.update(bonus=0, use={'bonus': got[0], 'minutes': got[1] // 60, 'spell': int(self.c.uses['259846'][0]),
			'every': int(self.c.wait[self.c.uses['259846'][0]]['RecoveryTime']) // 60000})
		out['head'].append(hat)
		# the glove enchant
		got = self.c.lure('13620')
		form = self.base(11152)
		out['hands'].append({'enchant': got[2], 'spell': 13620, 'name': 'Enchant Gloves - Fishing', 'bonus': got[0], 'stays': True, 'level': 0, 'fishing': 0,
			'skill': 'Enchanting', 'at': 145, 'takes': self.takes('13620'), 'formula': {'id': 11152, 'name': form['name'], 'get': form['get']},
			'get': [{'how': 'enchanter', 'from': ['client']}], 'from': ['client', 'cmangos'], 'sure': 'seen' if any(g.get('seen') for g in form['get']) else 'old',
			'note': 'Any enchanter who knows it can put it on the gloves you wear.'})
		out['other'] = [
			{'id': 19979, 'name': self.name(19979), 'slot': 'trinket', 'bonus': 0, 'note': JANG_SAYS[19979], 'get': self.ways(19979), 'from': ['att', 'client'], 'sure': 'listed'},
			{'id': 276274, 'name': self.name(276274), 'slot': 'feet', 'bonus': 0, 'new': True, 'note': JANG_SAYS[276274], 'get': self.ways(276274), 'from': ['att', 'client'], 'sure': 'listed'},
			{'id': 259890, 'name': self.name(259890), 'slot': 'feet', 'bonus': 0, 'new': True, 'note': 'Use them to walk on water for a minute, every half hour.',
				'side': 'H', 'get': self.ways(259890), 'from': ['att', 'client', 'eglink'], 'sure': 'seen' if self.handed[91610] else 'told'},
			{'id': 276273, 'name': self.name(276273), 'slot': 'off hand', 'bonus': 0, 'new': True, 'note': JANG_SAYS[276273], 'get': self.ways(276273), 'from': ['att', 'client'], 'sure': 'listed'},
			{'id': 276272, 'name': self.name(276272), 'slot': 'head', 'bonus': 0, 'new': True, 'note': JANG_SAYS[276272], 'get': self.ways(276272), 'from': ['att', 'client'], 'sure': 'listed'},
			dict(self.base(273636), slot='bag', bonus=0, note='Not for wearing. Use it on unique fish to prepare them, once your Fishing is 275.')]
		# the two spells behind the water walking notes, checked against the client
		assert (self.c.seconds(1265304), self.c.seconds(1299351)) == (60, 300)
		assert [self.c.wait[s]['RecoveryTime'] for s in ('1265304', '1299351')] == ['1800000', '3600000']
		return out

	def camp(self):
		out = []
		for i, tier, spell, learn, does in CAMP:
			assert self.c.effects[str(spell)][0]['EffectItemType'] == str(i), i
			r = {'id': i, 'name': self.name(i), 'tier': tier, 'new': True, 'icon': self.c.icon(i), 'fishing': int(self.c.sparse[str(i)]['RequiredSkillRank']),
				'spell': spell, 'takes': self.takes(spell), 'learn': learn, 'does': does, 'from': ['client', 'eglink']}
			if i in BLUEPRINT:
				b, _ = BLUEPRINT[i]
				r['blueprint'] = {'id': b, 'name': self.name(b), 'get': self.ways(b)}
				r['lures'] = 291005
			else:
				r['quests'] = [q for q, kind, _, _ in QUESTS if kind == 'camp']
				teach = {int(n): e['services'][str(spell)] for _, d in eg('trainers.json') for n, e in d['trainers'].items() if str(spell) in e.get('services', {})}
				assert {e['skillRank'] for e in teach.values()} == {20} and max(int(c) for e in teach.values() for c in e['costs'].values()) == 100
				r['trainer'] = {'price': 100, 'fishing': 20, 'seen_at': len(teach)}
			out.append(r)
		return {'pieces': out, 'rules': 'Put them down next to a campfire. A piece stands for 15 minutes, and after placing any camp piece you wait an hour for the next.',
			'buffs': [{'spell': 1230098, 'name': 'Boosted Stats', 'minutes': 60, 'does': 'All stats +8%'},
				{'spell': 1280341, 'name': 'Uncommon Fishing', 'minutes': 60, 'does': 'More things to catch, from a Fishing Rack'},
				{'spell': 1280342, 'name': 'Rare Fishing', 'minutes': 60, 'does': 'Better extra things to catch, from a Fishing Hut'}],
			'unknown': 'Our sources do not say what the extra catches are.'}

	def on_sale(self, i):
		"""A raw fish or a recipe in the shops: what it costs, how many have it, how many of them were seen with it."""
		shops = [s for s in self.food_shops if str(i) in s['sells']]
		if shops:
			return {'id': i, 'name': self.name(i), 'price': int(self.c.sparse[str(i)]['BuyPrice']), 'shops': len(shops),
				'seen_at': sum(bool(SIGHT & set(s['sells'][str(i)])) for s in shops), 'from': sorted({w for s in shops for w in s['sells'][str(i)]})}

	def boosts(self):
		foods, recipes = [], load('data', 'recipes.json')
		cooked = {}
		for sp, r in recipes.items():
			if r.get('skill') == 185:
				for e in self.c.effects.get(sp, ()):
					if e['Effect'] == '24' and e['EffectItemType'] != '0':
						cooked[int(e['EffectItemType'])] = (int(sp), r)
		for i in FOODS:
			r = self.base(i)
			for sp in self.c.uses[str(i)]:
				for e in self.c.effects[sp]:
					if e['EffectTriggerSpell'] == '1249521':
						r.update(bonus=int(float(e['EffectBasePointsF'])), spell=int(sp))
			assert r.get('bonus'), i
			sp, c = cooked[i]
			way = {'how': 'cook', 'skill': 'Cooking', 'at': c['learned_at'], 'spell': sp, 'takes': [[x, n, self.name(x)] for x, n in c['reagents']], 'from': ['client']}
			raw = self.on_sale(way['takes'][0][0])
			if raw:
				way['raw'] = raw
			if i in RECIPE:
				assert c['recipe_item'] == RECIPE[i], i
				way['recipe'] = self.on_sale(RECIPE[i])
				way['from'] = sorted({'client'} | set(way['recipe'].pop('from')))
				r['sure'] = 'listed'
			else:                                 # 1 is what the client writes when it has nothing to say
				way['at_unknown'], r['sure'] = True, 'files'
			if raw:
				raw.pop('from')
			r['get'] = [way]
			r['from'] = sorted(set(r['from']) | set(way['from']))
			old = {n for how, n, _ in self.van[0].get(i, ()) if how == 'v'}
			if old:                               # Forever's shops have the raw fish instead
				visits = {n: [set(x) for x in self.rec.shops.get(n, ())] + self.visits.get(n, []) for n in old}
				r['was_sold'] = {'shops': len(old), 'opened': sum(bool(v) for v in visits.values()), 'had_it': sum(any(i in x for x in v) for v in visits.values()),
					'from': ['cmangos', 'eglink', 'foreverdb']}
				assert not r['was_sold']['had_it'], i
			foods.append(r)
		coin = self.base(286732)
		coin.update(bonus=self.c.skill_aura(1321323), minutes=self.c.seconds(1321323) // 60, spell=1321323, once=True, side='A')
		return {'foods': sorted(foods, key=lambda r: (r['bonus'], r['level'])), 'food_minutes': self.c.seconds(1249521) // 60, 'food_buff': 1249521,
			'food_rule': 'Sit and eat for 10 seconds. One food at a time.', 'coin': [coin],
			'together': {'say': 'Food, a coin, a lure and your gear should all add up.', 'guess': True}}

	def legacy(self):
		return [{'spell': 1225455, 'name': self.c.names['1225455'], 'ranks': [25, 50], 'does': 'While a lure is on your pole, you have a chance to catch one more fish.',
			'from': ['client'], 'new': True, 'note': 'A Legacy talent.'},
			{'spell': 1225468, 'name': self.c.names['1225468'], 'ranks': [5, 10, 15, 20, 25], 'does': 'More Fishing.', 'from': ['client'], 'new': True, 'hidden': True,
				'note': 'In the game files, but it is not on the Legacy tree, so you cannot take it.'}]

	def trainers(self):
		text = open(TRAINERS, encoding='utf-8').read()
		block = re.search(r'\[%d\] = \{.*?\n\t\},' % FISHING, text, re.S)[0]
		pays = {}
		for _, d in eg('trainers.json'):
			for n, v in d['trainers'].items():
				for s, e in v.get('services', {}).items():
					if s in ('7620', '7731'):
						pays.setdefault(int(n), set()).add(int(s))
		units = open(os.path.join(SRC, 'pfquest', 'db', 'units.lua'), encoding='utf-8').read()
		out = []
		for n, nm, side, m, x, y, to in re.findall(r'\{ (\d+), "([^"]+)", "(\w)", (\d+), ([\d.]+), ([\d.]+), (\d+)', block):
			n, place = int(n), TRAINER_SPOT.get(int(n)) or [int(m), float(x), float(y)]
			old = re.search(r'\n  \[%d\] = \{(.*?)\n  \},' % n, units, re.S)       # pfQuest's spot, for a wrong zone. A new city map moves one by 12
			near = old and [max(abs(float(a) - place[1]), abs(float(b) - place[2])) for a, b in re.findall(r'\{ ([\d.]+), ([\d.]+), \d+, \d+ \}', old[1])]
			assert not near or min(near) < 15, (n, nm, place, 'pfQuest has another spot')
			met = any(abs(a - place[1]) + abs(b - place[2]) < 2 for a, b in self.rec.stood.get('c%d' % n, {}).get(place[0], ()))
			out.append({'npc': n, 'name': nm, 'side': side, 'spot': place, 'to': int(to), 'seen': n in pays or met or n in self.visits, 'teaches_seen': n in pays})
		return out

	def ranks(self):
		q = self.quests['6607']
		book = self.base(16083)
		fish = []
		for i, (place, m) in NAT_FISH.items():
			got, of, where = self.gotten.get(i, {}).get('water:%d' % m, [0, 0, None])
			fish.append({'id': i, 'name': self.name(i), 'place': place, 'map': m, 'spot': where, 'got': got, 'of': of,
				'old': [{'area': int(r['entry']), 'pct': -float(r['ChanceOrQuestChance'])} for r in self.old_water if int(r['item']) == i], 'from': ['eglink', 'cmangos']})
		heming = self.npcs['2626']
		return [
			{'to': 75, 'name': 'Apprentice', 'spell': 7620, 'level': 1, 'fishing': 0, 'price': 100, 'how': 'trainer', 'from': ['eglink'],
				'say': 'Any fishing trainer. Buy a Fishing Pole too, you cannot cast without one.'},
			{'to': 150, 'name': 'Journeyman', 'spell': 7731, 'level': 10, 'fishing': 50, 'price': 500, 'how': 'trainer', 'from': ['eglink'],
				'say': 'Back to any fishing trainer, once your Fishing is 50.'},
			{'to': 225, 'name': 'Expert', 'spell': 7732, 'level': book['level'], 'fishing': book['fishing'], 'price': int(self.c.sparse['16083']['BuyPrice']), 'how': 'book',
				'item': 16083, 'item_name': book['name'], 'npc': 2626, 'npc_name': heming['name'], 'spot': heming['pos'][0], 'from': ['client', 'eglink'],
				'say': 'Buy the book from Old Man Heming in Booty Bay and read it.'},
			{'to': 300, 'name': 'Artisan', 'spell': 18248, 'level': q['min_level'], 'fishing': (q['skill'] or {}).get('level') or 225, 'price': 0, 'how': 'quest', 'quest': 6607,
				'npc': 12919, 'npc_name': 'Nat Pagle', 'spot': q['start_pos'][0], 'fish': fish, 'lead': {'H': 6608, 'A': 6609}, 'from': ['eglink', 'quests'],
				'say': 'Nat Pagle fishes on a small island off Dustwallow Marsh. Catch him four rare fish. They only bite while you are on his quest.',
				'counts': 'of is every window fished open in that zone, by people on the quest or not, so got / of is lower than your own chance.'}]

	def quest_list(self):
		out = []
		for q, kind, rod, say in QUESTS:
			r = self.quests.get(str(q))
			if not r:
				raise KeyError(f'quest {q} is not in quests.json')
			gift = self.told.get(q) or {}
			one = {'id': q, 'name': r['name'], 'kind': kind, 'rod': rod, 'side': r['faction'], 'level': r['level'], 'min_level': r['min_level'],
				'start': r['start'][0] if r['start'] else None, 'spot': (r['start_pos'] or [None])[0], 'end': r['end'][0] if r['end'] else None,
				'end_spot': (r.get('end_pos') or [None])[0], 'xp': r.get('xp'), 'say': say}
			who = r['start'] and self.npcs.get(r['start'][0].split(':')[1]) if r['start'] and r['start'][0].startswith('npc') else None
			if who:
				one['giver'] = who['name']
			skill = (r.get('skill') or {})
			if skill.get('id') == FISHING:
				one['fishing'] = skill.get('level') or 1
			if kind == 'camp':
				one['fishing_goal'] = 20
			fix = dict(QUEST_FIX.get(q, {}))
			bring = [[i, n, self.name(i)] for k, i, n in (r.get('turn_in_items') or []) if k == 'i']
			if 'bring' in fix:
				bring = [[i, 1, self.name(i)] for i in fix.pop('bring')]
			one.update(fix)
			bring = bring or [[int(o['target'][5:]), o.get('need') or 1, self.name(int(o['target'][5:]))] for o in r['objectives'] if o['target'].startswith('item:') and not o.get('extra')]
			if bring:
				one['bring'] = bring
			for key, name in (('items', 'reward'), ('choices', 'choose')):
				if gift.get(key):
					one[name] = [[x['itemId'], x['count'], self.name(x['itemId'])] for x in gift[key]]
			if gift.get('money'):
				one['money'] = gift['money']
			frm = ['quests'] + (['eglink'] if gift else [])
			if q in (97065, 97066, 97067):
				one['reward'], frm = [[19807, 3, self.name(19807)]], frm + ['att']
			if q == 8193:
				one['reward'], frm = [[19970, 1, self.name(19970)], [274026, 1, self.name(274026)]], frm + ['att']
			if not gift and 'reward' not in one:
				old = [i for i, qs in self.extra['reward'].items() if q in qs]
				if old:
					one['reward_old'], frm = [[i, None, self.name(i)] for i in sorted(old)], frm + ['cmangos']
			if self.handed[q]:
				one['handed_in'] = self.handed[q]
			if 'new_in_forever' in r['flags']:
				one['new'] = True
			if 'vanilla_only' in r['flags']:       # the server may know it (EG Link asked), nobody was seen doing it
				one['not_seen'] = True
			if 'repeatable' in r['flags']:
				one['again'] = True
			if r['pre']:
				one['after'] = r['pre']
			one['from'] = frm
			out.append(one)
		return out

	def contest(self):
		hol = next(r for r in client('Holidays') if r['ID'] == '301')
		d = int(hol['Date_0'])
		minute, hour, day = d & 63, d >> 6 & 31, d >> 11 & 7
		assert (minute, hour, day) == (0, 14, 0), (minute, hour, day)
		shop = [{'id': i, 'name': self.name(i), 'icon': self.c.icon(i), 'costs': [274026 if k == 'coin' else 19807, n], 'say': JANG_SAYS[i]} for i, (k, n) in JANG.items()]
		return {'name': 'Stranglethorn Fishing Extravaganza', 'event': 301, 'day': 'Sunday', 'starts': '%d:%02d' % (hour, minute), 'hours': int(hol['Duration_0']),
			'clock': 'realm', 'clock_guess': True,      # the client says Sunday, 14:00, 2 hours, but not whose clock
			'old_hours': {'fishing': 2, 'hand_in': 3, 'from': ['cmangos']},
			'where': 'Schools of Tastyfish along the coast of Stranglethorn Vale', 'home': [1434, 27.4, 76.9], 'school': 180248,
			'fish': [{'id': i, 'name': self.name(i), 'rare': rare} for i, rare in ((19807, False), (19803, True), (19805, True), (19806, True), (19808, True))],
			'people': [{'npc': n, 'name': nm, 'spot': s, 'does': does} for n, nm, s, does in (
				(15077, 'Riggle Bassbait', [1434, 27.4, 76.9], 'First to bring 40 Speckled Tastyfish wins.'),
				(15078, 'Jang', [1434, 27.4, 76.8], 'Swaps Tastyfish and the winner\'s coin for prizes.'),
				(15079, 'Fishbot 5000', [1434, 27.4, 76.9], 'Gives a hat, a line or boots for one rare fish.'),
				(267806, '"Flipfin"', [1434, 27.7, 76.9], 'Gives 3 Tastyfish for one rare fish.'),
				(15116, 'Grinkle', [1454, 52.4, 73.0], 'Tells the Horde about it in Orgrimmar.'),
				(15119, 'Barrus', [1455, 28.2, 74.4], 'Tells the Alliance about it in Ironforge.'))],
			'prize': {'rod': 19970, 'coin': 274026, 'money': (self.told.get(8193) or {}).get('money'), 'title': 'Master Angler', 'title_buff': 1299323, 'title_hours': 156},
			'rare': [{'fish': 19805, 'gives': 19972, 'quest': 8221, 'or': 97065}, {'fish': 19806, 'gives': 19971, 'quest': 8224, 'or': 97067}, {'fish': 19803, 'gives': 19969, 'quest': 8225, 'or': 97066}],
			'shop': shop, 'shop_new': True, 'quests': [q for q, kind, _, _ in QUESTS if kind == 'contest'], 'from': ['att', 'client', 'cmangos', 'eglink'],
			'unknown': 'What Rockhide Strongfish (19808) is good for during the contest.'}

	def seasons(self):
		return [{'fish': 13755, 'name': self.name(13755), 'from_day': '09-23', 'to_day': '03-19', 'maps': SEASON_MAPS, 'say': 'Bites in the open sea in autumn and winter.', 'from': ['att', 'cmangos']},
			{'fish': 13756, 'name': self.name(13756), 'from_day': '03-20', 'to_day': '09-22', 'maps': SEASON_MAPS, 'say': 'Bites in the open sea in spring and summer.', 'from': ['att', 'cmangos']}]

	# -- the best at each level
	def best(self, T):
		"""Per slot: the level each better piece opens at. `plain` leaves out what only the contest gives."""
		def cap_level(skill):
			return next(lv for lv, top in CAP if top >= skill)
		pieces = collections.defaultdict(list)

		def add(slot, r, bonus, level=None, contest=False, side=None, once=False):
			lv = max(1, r.get('level') or 0, cap_level(r.get('fishing') or 1), level or 0)
			one = {'level': lv, 'bonus': bonus, 'fishing': r.get('fishing') or 0, 'name': r['name'], 'contest': contest}
			one['id' if 'id' in r else 'enchant'] = r.get('id') or r['enchant']
			if side:
				one['side'] = side
			if r.get('id') == 6367:
				one['only_found_by'], one['found_from'] = 'H', r['found_from']       # its quests are the Horde's; the rod can be sold on
			if r.get('id') == 291005:
				one['camp'] = True               # somebody has to put up a Fishing Rack first, and that takes Fishing 140
			if once:
				one['once'] = True
			pieces[slot].append(one)
		for r in T['rods']:
			if r['bonus'] is not None and not r.get('hidden'):
				q = QUEST_ITEM.get(r['id'])
				add('rod', r, r['bonus'], self.quest_level(q) if q else 0, r['id'] == 19970, self.quests[str(q)]['faction'] if q and r.get('binds') and r['id'] != 19970 else None)
		for slot in ('head', 'hands', 'feet'):
			for r in T['gear'][slot]:
				if r['bonus'] and r.get('get'):
					add(slot, r, r['bonus'], 0, r.get('id') in (19972, 19969))
		for r in T['line']:
			add('line', r, r['bonus'], 0, True)
		for r in T['lures']:
			if r['get']:
				add('lure', r, r['bonus'])
		for r in T['boosts']['foods']:
			add('food', r, r['bonus'])

		def ladder(slot, side, plain):
			out, top = [], -1
			for p in sorted(pieces[slot], key=lambda p: (p['level'], p['bonus'])):
				if p['bonus'] > top and p.get('side') in (None, 'B', side) and not (plain and p['contest']):
					top = p['bonus']
					if out and out[-1]['level'] == p['level']:
						out.pop()
					out.append({k: v for k, v in p.items() if k != 'side' and (k != 'contest' or v)})
			return out
		order = ('rod', 'line', 'head', 'hands', 'feet', 'lure', 'food')
		out = {'say': 'The level is the first you can use it at: its own level, and the level that lets your Fishing go high enough. '
			'You still need the Fishing it asks for.', 'caps': [{'level': lv, 'fishing': top} for lv, top in CAP]}
		for side in 'AH':
			out[side] = {}
			for key, plain in (('any', False), ('plain', True)):
				slots = {s: ladder(s, side, plain) for s in order}
				rows = []
				for lv in sorted({p['level'] for l in slots.values() for p in l}):
					worn = {s: next((p for p in reversed(l) if p['level'] <= lv), None) for s, l in slots.items()}
					rows.append({'level': lv, 'wear': {s: p.get('id') or -p['enchant'] for s, p in worn.items() if p}, 'gear': sum(p['bonus'] for s, p in worn.items() if p and s not in ('lure', 'food')),
						'all': sum(p['bonus'] for p in worn.values() if p)})
				out[side][key] = {'slots': slots, 'steps': rows}
		easy = [r for r in T['lures'] if any(g['how'] == 'shop' and not g['limited'] for g in r['get'])]
		out['lure_by_fishing'] = [{'fishing': f, 'easy': max((r['bonus'], r['id']) for r in easy if r['fishing'] <= f)[1],
			'best': max((r['bonus'], r['id']) for r in T['lures'] if r['fishing'] <= f and r['get'])[1]} for f in sorted({r['fishing'] for r in T['lures']})]
		out['read_me'] = '`any` counts the Stranglethorn contest prizes, `plain` leaves them out. In `wear`, a number below zero is an enchant, not an item.'
		out['left_out'] = [{'id': 285094, 'why': 'its bonus is not known here; it needs level 20 and Fishing 50'}, {'id': 7996, 'why': 'none of our sources says how to get it'},
			{'id': 6366, 'why': 'the Forever server does not hand it out yet'}, {'id': 268880, 'why': 'none of our sources says where it comes from'},
			{'id': 259846, 'why': 'its +25 is a lure you use, and none of our sources says where the hat comes from'}, {'id': 286732, 'why': '+30 for half an hour, but there is only one'}]
		return out

	def build(self):
		tables = farm_sources.TABLES
		farm_sources.TABLES = ('item_template', 'fishing_loot_template')
		old = farm_sources.read_dump(os.path.join(WORK, 'src'))
		self.old_items, self.old_water = old['item_template'], old['fishing_loot_template']
		farm_sources.TABLES = tables
		T = {
			'what': 'Everything that raises Fishing in WoW: Forever, who sells and teaches it, and the way from 1 to 300. Made by route/fishing_tackle.py.',
			'client': BUILD,
			'credits': ['Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0.', 'AllTheThings (MIT)', 'cMaNGOS classic-db (GPL-3) and mangos-classic (GPL-2)',
				'forever-db (GPL-3)', 'QuestieDB (GPL-3)', 'WoW: Forever client tables by way of wago.tools'],
			'read_me': {'sure': {'seen': 'a player got it that way in Forever', 'told': "Forever's own server names it as that quest's reward, but we have not seen anyone get it", 'listed': 'AllTheThings lists it for Forever, or its recipe is on sale there', 'old': "the old game's lists say so; not seen in Forever yet",
				'files': "only in the client's files: none of our sources says how to get it"},
				'pct': "old_pct is the old game's chance in percent; rec_pct is what forever-db's players recorded, rec_got times out of rec_of; fdb_pct is forever-db's number where it does not say out of how many; got is how many loot windows held it in Forever, of how many were opened (EG Link). An empty body opens none, so got / of is not a chance per kill.",
				'spot': '[uiMap, x, y], 0 to 100; go is where to go for that piece first; at is the craft skill it takes', 'side': 'A Alliance, H Horde, B both, null not known', 'opened': 'in how many of our records of Forever a shop was open: one per game build (EG Link) or player (forever-db)',
				'old_only': 'the old game sold it there, the shop was open in Forever and did not have it', 'handed_in': 'how many different hand-ins EG Link kept, not how many players did it',
				'while_on': 'you can only take it while you are on that quest', 'was_sold': 'shops of the old game that had it, how many of them were open in Forever, and how many of those still had it', 'money': 'copper', 'takes': '[item, how many, name]'},
			'cast': {'spells': {'75': 7620, '150': 7731, '225': 7732, '300': 18248}, 'needs': 'a fishing pole in your main hand', 'seconds': self.c.seconds(7620),
				'bobber': 35591, 'from': ['client']},
			'learned_with_fishing': [{'spell': 1278067, 'name': self.c.names['1278067'], 'new': True, 'does': 'Lets a fisher add pieces to a camp.', 'from': ['client']}],
			'find_fish': {'spell': 43308, 'name': self.c.names['43308'], 'does': 'Shows schools of fish on the minimap.', 'from': ['client'],
				'unknown': 'In the client files under Fishing, but no trainer, book or quest is known to teach it in Forever.'},
			'ranks': self.ranks(), 'trainers': self.trainers(), 'skill_speed': skill_speed(),
			'rods': self.rods(), 'not_rods': self.not_rods(), 'lures': self.lures(), 'line': self.line(), 'gear': self.gear(),
			'boosts': self.boosts(), 'camp': self.camp(), 'legacy': self.legacy(), 'shops': [s for s in self.shops if s['sells']],
			'food_shops': {'what': 'Who sells the raw fish and the recipes for the Fishing foods. The shops of Forever sell the raw fish, not the cooked one.', 'shops': [s for s in self.food_shops if s['sells']]},
			'quests': self.quest_list(), 'contest': self.contest(), 'seasons': self.seasons()}
		T['best'] = self.best(T)
		T['gaps'] = ['Ravaged Fishing Pole (285094): its bonus, and how often Lord Angler drops it.',
			'Where the Wide-Brimmed Fishing Hat (259846), "Secret" Bait (268880), Worn Fishing Hat (7996) and the item Enchant Gloves - Fishing (273495) come from.',
			'Where the recipe for Spinefin Halibut comes from, and how much Cooking it needs.',
			'Two more shops may sell fishing gear, Jack Findle (252020) and Kenneth "Kirby" Millstead (270545): only a list we do not use names them.',
			'Which side Gilliwigs (260559) and Dala Fairmaw (256629) sell to.',
			'What the extra catches of Uncommon Fishing and Rare Fishing are.', 'How many catches a point takes in Forever: the numbers here are the old server code\'s own guess.',
			'Whether food, the Shiny Silver Coin and a lure all add up.', 'Whether the contest keeps the old three hours to hand fish in.']
		return T


def things(o):
	"""Every dict in the file."""
	if isinstance(o, dict):
		yield o
	for v in o.values() if isinstance(o, dict) else o if isinstance(o, list) else ():
		yield from things(v)


def check(T, c):
	text = json.dumps(T, ensure_ascii=False)
	assert '\u2014' not in text and '\u2013' not in text, 'a long dash in the words'
	assert {r['id']: r['bonus'] for r in T['rods']} == {6256: 0, 6365: 5, 6366: 15, 6367: 20, 12225: 3, 19022: 25, 19970: 35, 285094: None}
	assert {r['id']: (r['bonus'], r['minutes']) for r in T['lures']} == {6529: (25, 10), 268880: (25, 10), 6530: (50, 10), 6811: (50, 10), 291005: (60, 5), 6532: (75, 10), 7307: (75, 10), 6533: (100, 5)}
	assert (T['line'][0]['bonus'], T['boosts']['coin'][0]['bonus']) == (5, 30)
	for s in T['shops'] + T['food_shops']['shops'] + T['trainers']:
		assert s['spot'] and s['name'] != '?', s
	for key, there in (('6308', 24), ('6362', 24), ('8959', 24)):
		assert sum(key in s['sells'] for s in T['food_shops']['shops']) >= there, key
	for f in T['boosts']['foods']:
		assert [g['how'] for g in f['get']] == ['cook'], (f['name'], 'cooked fish are not on sale in Forever')
	words = [str(o[k]) for o in things(T) for k in ('note', 'say', 'does', 'learn') if o.get(k)]
	assert not [w for w in words if ';' in w or re.search(r'\bfoes?\b|turn(ed)? in', w)], 'not our words'

	def walk(o, path=''):
		if isinstance(o, dict):
			if o.get('id') and 'name' in o:
				assert o['name'], (path, o['id'])
			for k, v in o.items():
				walk(v, path + '/' + str(k))
		elif isinstance(o, list):
			for v in o:
				walk(v, path)
	walk(T)


def report(T):
	for key in ('rods', 'lures', 'line'):
		print('==', key)
		for r in T[key]:
			print('  %-36s +%-5s lv %-3s fishing %-4s %-7s %s' % (r['name'], r['bonus'], r.get('level'), r.get('fishing'), r['sure'], [(g['how'], g.get('name') or g.get('shops')) for g in r['get']]))
	for slot, rows in T['gear'].items():
		print('==', slot, [(r['name'], r['bonus'], r.get('sure')) for r in rows])
	print('== foods', [(r['name'], r['bonus'], r['level'], [g['how'] for g in r['get']]) for r in T['boosts']['foods']])
	print('== shops', len(T['shops']), 'seen', sum(s['seen'] for s in T['shops']), 'no spot', [s['name'] for s in T['shops'] if not s['spot']])
	print('== trainers', collections.Counter(t['side'] for t in T['trainers']), 'quests', len(T['quests']))
	print('== speed', T['skill_speed']['bands'], T['skill_speed']['by_skill'])
	for side in 'AH':
		for key in ('any', 'plain'):
			print('== best', side, key, [(r['level'], r['gear'], r['all']) for r in T['best'][side][key]['steps']])


def main():
	t = Tackle()
	T = t.build()
	check(T, t.c)
	os.makedirs(os.path.dirname(OUT), exist_ok=True)
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		json.dump(T, fh, ensure_ascii=False, indent=1)
		fh.write('\n')
	print('wrote', OUT, os.path.getsize(OUT) // 1024, 'KB')
	if '--report' in sys.argv:
		report(T)


if __name__ == '__main__':
	main()
