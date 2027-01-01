"""fishing_catches.py: every thing you can fish up in WoW: Forever, what it is, and what it is good for.

  python3 route/fishing_catches.py            writes questdb/data/fishing/catches.json
  python3 route/fishing_catches.py --report   the same, and prints a table to read

For the fishing journal. One record per item: name, quality, what kind of catch it is, vendor price, stack, icon,
where it was seen, every recipe and quest that takes it, what is inside it when it opens, and what people ask for it.

Where the facts come from (each record's `from` names the ones that know the item as a catch):
  eglink     what players' fishing windows held in Forever ("fishing:<uiMap>" in EG Link's loot.json). Data from
             Efficient Games (https://efficient.games), CC BY 4.0. Counted: [slots it filled, windows opened there].
             Pools and open water are one count: the game does not tell an addon which it was.
  trace      looted from the Fishing Bobber (object 35591) by a player in Forever: QuestieDB's Forever traces (GPL-3),
             only src/corrections/Forever/traces/. Its generated/ folder comes from Wowhead: it is opened only to take
             the same facts out of forever-db (questdb/tools/taint.py)
  att        AllTheThings' fishing lists for Forever (MIT), db/Camelot
  cmangos    the vanilla server's fishing_loot_template and fishing pools (cMaNGOS classic-db, GPL-3): a chance in
             percent per catch, per area. Vanilla's numbers, not Forever's: where `seen` disagrees, `seen` wins.
             And what its vendors sell: such a thing on an auction house does not show that somebody fished it.
  foreverdb  the pools' contents (forever-db, GPL-3, VMaNGOS and cMaNGOS merged), after taint.py's cut. Its merged
             vendor table is not read
  client     only the client's own item list knows it (the wishing coins nobody has recorded yet)
Names, quality, vendor price, stack, icon and locks are the Forever client's own tables (wago.tools, build BUILD).
Recipes: questdb/data/recipes.json (client reagents and colours), with the skill you learn it at and where from out of
addon/NakisEmber_Trades/, and what the dish does from foreverdata's professions.json. Quests: questdb/data/quests.json.
Asking prices: forever-db's auction house scans, many realms: a snapshot to compare fish with each other. The addon
must price a fish on the player's own realm with NR.farm.worth(id), never from here.
No Wowhead, no foreverdata loot.json.
"""
import collections
import csv
import glob
import gzip
import json
import os
import re
import statistics
import sys
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
QDB = os.path.join(ROOT, 'questdb')
SRC = os.path.join(QDB, '.sources')
OUT = os.path.join(QDB, 'data', 'fishing', 'catches.json')
WORK = '/tmp/fish-catches/wago'            # the client's tables, downloaded once
BUILD = '1.60.1.71619'
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(QDB, 'tools'))
from farm_sources import _tuples  # noqa: E402  (one reader of the server's dump for the whole repo)
import lualit  # noqa: E402
import read_att  # noqa: E402
import read_foreverdb  # noqa: E402
import taint  # noqa: E402

BOBBER = 35591                 # the Fishing Bobber: what a trace says was looted from it was fished
FISHING, COOKING, ALCHEMY = 356, 185, 171
FISHING_HOLE = 25              # gameobject type of a school or a wreckage
# Left out by hand, with the reason
NOT_A_POOL = {180184: 'a developer\'s test school that gives Peacebloom',
	184956: 'Strange Pool: the server holds a list for it but no spot, and no Forever source has met it (pfQuest: Burning Crusade)'}
NOT_AN_ITEM = {1015, 1016, 1017, 1018}      # forever-db reads VMaNGOS' loot list numbers 1015-1018 as items in the wreckages
# Leftovers of another season: no item, trainer or vendor gives them, and no Forever source lists what they make
OLD_SPELLS = {412718, 1225470}              # Fish Fillet, Essence of Innovation
OLD_NAMES = {'Replace Supplies'}            # filling the Season of Discovery's supply shipments
ATT_SEASONS = {-586: 'summer', -587: 'winter'}      # AllTheThings' headers of the two seasonal fish (Holidays.lua)
WHIMSYFIN, WHIMSYFIN_SCHOOL = 251524, 572928
WINTER, SUMMER = 322, 323                   # cMaNGOS conditions: game events 35 (winter) and 36 (summer season fishing)
MONTHS = ('January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December')
COIN = re.compile(r"(Copper|Silver|Gold) Coin$")
COINS = range(286263, 286329)               # the City of Dalaran's wishing fountain
TROPHY = re.compile(r'^(\d+) Pound ')
QUEST_CATCH = {1467, 6717, 6718, 16967, 16968, 16969, 16970}
CONTEST = {19803, 19805, 19806, 19807}
BOSS_BAIT = {19975}
SHUT = 0.95                                 # what is left of an auction after the house's cut
FEW = 3                                     # fewer than this up for sale is nobody's price (Farm.lua F.FEW)


# ---------------------------------------------------------------- reading
def client(table):
	os.makedirs(WORK, exist_ok=True)
	path = os.path.join(WORK, table + '.csv')
	if not os.path.exists(path) or not os.path.getsize(path):
		req = urllib.request.Request(f'https://wago.tools/db2/{table}/csv?build={BUILD}', headers={'User-Agent': 'questdb-fetch/1.0'})
		with urllib.request.urlopen(req, timeout=300) as r, open(path, 'wb') as fh:
			fh.write(r.read())
	with open(path, encoding='utf-8-sig', newline='') as fh:
		return list(csv.DictReader(fh))


def dump(tables):
	path = classic.newest(SRC)
	if not path:
		raise SystemExit(classic.NONE)
	cols, rows, cur = {}, {t: [] for t in tables}, None
	with gzip.open(path, 'rt', encoding='utf-8', errors='replace') as fh:
		for line in fh:
			m = re.match(r'CREATE TABLE `(\w+)`', line)
			if m:
				cur = m.group(1) if m.group(1) in tables else None
				if cur:
					cols[cur] = []
			elif cur and line.startswith('  `'):
				cols[cur].append(line.split('`')[1])
			else:
				m = re.match(r'INSERT INTO `(\w+)`', line)
				if m and m.group(1) in tables:
					rows[m.group(1)].extend(_tuples(line[line.index('VALUES') + 6:]))
	return {t: [dict(zip(cols[t], r)) for r in rows[t]] for t in tables}


class Loot:
	"""The server's loot rolls, as route/farm_sources.py works them out, with the average number and the season kept:
	{item: [chance of at least one, average number, only on a quest, season]}."""

	def __init__(self, ref):
		self.ref, self.memo = self.rows(ref), {}

	@staticmethod
	def rows(table):
		out = collections.defaultdict(list)
		for r in table:
			out[int(r['entry'])].append((int(r['item']), float(r['ChanceOrQuestChance']), int(r['groupid']), int(r['mincountOrRef']),
				int(r['maxcount']), int(r['condition_id'])))
		return out

	def roll(self, rows):
		plain, on_quest = self._roll(rows, False), self._roll(rows, True)
		return {it: v[:2] + [False, v[2]] if it in plain else v[:2] + [True, v[2]] for it, v in {**on_quest, **plain}.items()}

	def _roll(self, rows, quest, depth=0):
		got = {}

		def put(it, p, n, season):
			o = got.setdefault(it, [0.0, 0.0, season])
			o[0] = 1 - (1 - o[0]) * (1 - p)
			o[1] += n
			o[2] = o[2] if o[2] == season else None

		def add(it, mc, mx, cond, p):
			season = {WINTER: 'winter', SUMMER: 'summer'}.get(cond)
			if mc > 0:
				put(it, p, p * (mc + max(mc, mx)) / 2, season)
			elif depth < 7:
				if (-mc, quest) not in self.memo:
					self.memo[(-mc, quest)] = self._roll(self.ref.get(-mc, []), quest, depth + 1)
				k = max(1, mx)                       # a list inside a list is rolled maxcount times
				for i2, (p2, n2, s2) in self.memo[(-mc, quest)].items():
					put(i2, 1 - (1 - p * p2) ** k, p * n2 * k, season or s2)
		groups = collections.defaultdict(list)
		for it, ch, g, mc, mx, cond in rows:
			if ch < 0 and not quest:
				continue                             # a quest's own catch: only while you are on it
			if g:
				groups[g].append((it, abs(ch), mc, mx, cond))
			else:
				add(it, mc, mx, cond, (abs(ch) or 100) / 100)
		for lst in groups.values():                  # one of a group drops: the unpriced share what is left
			zero = [x for x in lst if x[1] == 0]
			share = max(0.0, 100 - sum(x[1] for x in lst)) / len(zero) if zero else 0
			for it, ch, mc, mx, cond in lst:
				add(it, mc, mx, cond, min(1.0, (ch or share) / 100))
		return got


def eglink():
	"""fishing {item: {uiMap: slots}}, windows {uiMap: n}, amounts {item: n}, opened {box: [windows, {item: [slots, n]}]},
	elsewhere {items a creature or an object gave}"""
	fish, wins, amount = collections.defaultdict(collections.Counter), collections.Counter(), collections.Counter()
	opened, elsewhere = collections.defaultdict(lambda: [0, collections.defaultdict(lambda: [0, 0])]), set()
	for path in sorted(glob.glob(os.path.join(SRC, 'eglink', 'data', '*', '*', 'loot.json'))):
		with open(path, encoding='utf-8') as fh:
			d = json.load(fh)
		for key, r in (d.get('sources') or {}).items():
			kind, _, sid = key.split('|')[0].partition(':')
			if kind == 'fishing':
				wins[int(sid)] += r.get('windows') or 0
				for it, x in (r.get('items') or {}).items():
					fish[int(it)][int(sid)] += x.get('drops') or 0
					amount[int(it)] += x.get('quantity') or 0
			elif kind == 'item':
				opened[int(sid)][0] += r.get('windows') or 0
				for it, x in (r.get('items') or {}).items():
					opened[int(sid)][1][int(it)][0] += x.get('drops') or 0
					opened[int(sid)][1][int(it)][1] += x.get('quantity') or 0
			else:
				elsewhere.update(int(it) for it in r.get('items') or {})
	return fish, wins, amount, opened, elsewhere


def eglink_names():
	"""Names the server sent for items the client's files lack, and the items it refused every time a game asked."""
	out, refused = {}, set()
	for path in sorted(glob.glob(os.path.join(SRC, 'eglink', 'data', '*', '*', 'item_hotfixes.enUS.json'))):
		with open(path, encoding='utf-8') as fh:
			for it, x in (json.load(fh).get('items') or {}).items():
				if x.get('name') and it.isdigit():
					out[int(it)] = x['name']
				elif x.get('status') in ('invalid', 'removed') and it.isdigit():
					refused.add(int(it))
	return out, refused - set(out)


def traces():
	"""Items a player's game saw looted from the Fishing Bobber (QuestieDB, traces only)."""
	path = os.path.join(SRC, 'questiedb', 'src', 'corrections', 'Forever', 'traces', 'foreverItemTraces.lua')
	out, cur = set(), None
	with open(path, encoding='utf-8') as fh:
		for line in fh:
			m = re.match(r'\s*\[(\d+)\] = \{', line)
			if m:
				cur = int(m.group(1))
			elif 'objectDrops' in line and str(BOBBER) in re.findall(r'\d+', line):
				out.add(cur)
	return out


def att():
	"""AllTheThings: fish {item: {maps, instance, season, spots}}, says {item: text}, trades {item: [(vendor, what you get, how many)]}.
	An item stands there as i(item, ..) or, when it has a look of its own (every trophy you can hold), as s(look, item, ..)."""
	fish, says, trades = {}, {}, collections.defaultdict(list)
	C = lualit.Call

	def put(it, p, ctx):
		rec = fish.setdefault(it, {'maps': [], 'inst': None, 'season': None, 'spots': []})
		rec['maps'] = sorted(set(rec['maps']) | {m for k in ('maps_disp', 'maps') for m in p.get(k) or [] if isinstance(m, int)}
			| set(ctx.get('maps') or ()) | ({ctx['map']} if ctx.get('map') else set()))
		rec['inst'] = rec['inst'] or ctx.get('inst')
		rec['season'] = rec['season'] or ctx.get('season')
		rec['spots'] += [s for s in read_att._coords(p.get('coords')) if s not in rec['spots']]

	def walk(n, ctx):
		if isinstance(n, (list, tuple)):
			for x in n:
				walk(x, ctx)
		elif isinstance(n, dict):
			for x in n.values():
				walk(x, ctx)
		elif isinstance(n, C):
			p = read_att._props(n)
			first = n.args[0] if n.args and isinstance(n.args[0], int) else None
			if n.name == 'm':
				ctx = dict(ctx, map=first)
			elif n.name == 'inst':
				ctx = dict(ctx, inst=first)
			elif n.name == 'n' and first and first > 0:
				ctx = dict(ctx, npc=first)
			elif n.name == 'q':
				ctx = dict(ctx, npc=None)
			elif n.name in ('prof', 'profession'):
				ctx = dict(ctx, fishing=first == FISHING, box=False)
			elif n.name == 'h' and ctx['cat'] == 'Holidays':
				if p.get('maps'):
					ctx = dict(ctx, maps=[m for m in p['maps'] if isinstance(m, int)])
				if first in ATT_SEASONS:                 # no fishing header stands over these two
					ctx = dict(ctx, fishing=True, season=ATT_SEASONS[first])
			elif n.name == 'r' and p.get('itemID') and 'fished up' in str(p.get('description')):
				put(p['itemID'], p, {})                  # a recipe that comes out of the water: its own note says so
				says.setdefault(p['itemID'], p['description'])
			it = first if n.name == 'i' else n.args[1] if n.name == 's' and len(n.args) > 1 and isinstance(n.args[1], int) else None
			if it:
				if ctx.get('fishing') and not ctx.get('box') and not ctx.get('npc') and not p.get('requireSkill'):
					put(it, p, ctx)
					ctx = dict(ctx, box=True)            # what is listed inside a catch is not itself a catch
				if isinstance(p.get('description'), str) and (ctx.get('fishing') or ctx['cat'] == 'Holidays'):
					says.setdefault(it, p['description'])
				for c in p.get('cost') or [] if isinstance(p.get('cost'), list) else []:
					if isinstance(c, list) and len(c) > 2 and c[0] == 'i' and ctx.get('npc'):
						row = (ctx['npc'], it, c[2])
						if row not in trades[c[1]]:
							trades[c[1]].append(row)
			for a in n.args:
				walk(a, ctx)
	for path in sorted(glob.glob(os.path.join(SRC, 'allthethings', 'db', 'Camelot', 'Categories', '*.lua'))):
		cat = os.path.splitext(os.path.basename(path))[0]
		if cat in ('HiddenQuestTriggers', 'NeverImplemented', 'Unsorted'):
			continue
		with open(path, encoding='utf-8') as fh:
			walk(lualit.parse_expr_at(fh.read(), r'categories\.\w+\s*='), {'cat': cat})
	# (a craft's fishing gear and the contest's prizes stand under the same header: not catches)
	return fish, says, trades


# ---------------------------------------------------------------- recipes
SKILLS = {171: 'Alchemy', 164: 'Blacksmithing', 165: 'Leatherworking', 197: 'Tailoring', 202: 'Engineering', 333: 'Enchanting',
	185: 'Cooking', 129: 'First Aid', 186: 'Mining', 356: 'Fishing'}
LEARN = {'a': 'start', 't': 'trainer', 'v': 'vendor', 'l': 'vendor', 'q': 'quest', 'd': 'drop', 'w': 'world drop', 'r': 'reputation', 'x': 'unknown'}


def recipes():
	"""[{spell, name, skill, opens, colours, makes, n, needs {item: n}, learn, ...}], the addon's own trade lines first"""
	with open(os.path.join(QDB, 'data', 'recipes.json'), encoding='utf-8') as fh:
		R = json.load(fh)
	with open(os.path.join(SRC, 'foreverdata', 'professions.json'), encoding='utf-8') as fh:
		P = json.load(fh)
	stats = {r['spell']: r for p in P['professions'] for r in p['recipes']}
	lines = {}
	for path in glob.glob(os.path.join(ROOT, 'addon', 'NakisEmber_Trades', 'Prof_*.lua')):
		with open(path, encoding='utf-8') as fh:
			for line in fh:
				if line.startswith('C|'):
					f = line.rstrip('\n').split('|')
					lines[int(f[1])] = f
	out = []
	for r in R.values():
		if not r.get('reagents') or r.get('removed') or r.get('skill') not in SKILLS:
			continue
		sp, f = r['id'], lines.get(r['id'])
		makes = (r.get('makes') or [[None, 1]])[0]
		c = r.get('colours') or {}
		rec = {'spell': sp, 'name': r['name'], 'skill': SKILLS[r['skill']], 'skill_id': r['skill'], 'opens': r.get('learned_at'),
			'colours': [c.get(k) for k in ('yellow', 'green', 'grey')], 'makes': makes[0], 'n': makes[1],
			'needs': {i: n for i, n in r['reagents']}, 'recipe_item': r.get('recipe_item')}
		how, who = 'unknown', []
		if f:
			# (AllTheThings' skill is the one written on the recipe itself, every time the client has it; the trade line's is not)
			if (r.get('sources_of') or {}).get('learned_at') != 'att':
				rec['opens'] = int(f[3])
			rec['recipe_item'] = int(f[9]) or None
			where = [w for w in f[11].split(';') if w]
			how = LEARN.get(where[0][:1], 'unknown') if where else 'unknown'
			who = [int(re.match(r'\d+', w[1:]).group()) for w in where if w[:1] in 'vlqdr' and re.match(r'\d+', w[1:])]
		elif stats.get(sp, {}).get('skill'):
			rec['opens'] = stats[sp]['skill']
		if how == 'unknown' and r.get('sources'):
			kind = {s.split(':')[0] for s in r['sources']}
			how = 'quest' if kind == {'quest'} else 'found' if kind == {'object'} else 'drop' if 'npc' in kind else how
			who = [int(s.split(':')[1]) for s in r['sources'] if how != 'drop' or s.startswith('npc:')]
		if how == 'unknown' and (r.get('trainer') or stats.get(sp, {}).get('trainer') or stats.get(sp, {}).get('auto')):
			how = 'start' if stats.get(sp, {}).get('auto') else 'trainer'
		rec['learn'], rec['learn_from'] = how, who
		rec['does'] = stats.get(sp, {}).get('stats') or None
		out.append(rec)
	# an old copy of a recipe the game still carries (no trainer, no recipe, the same name): the living one stays
	alive = {(r['skill'], r['name']) for r in out if r['learn'] != 'unknown'}
	return [r for r in out if r['learn'] != 'unknown' or (r['skill'], r['name']) not in alive]


# ---------------------------------------------------------------- prices
def prices(fdb):
	"""item -> {low, usual, spread, up, houses, sold}: what people ask on Forever's auction houses (copper for one)"""
	rows, sold = collections.defaultdict(list), collections.defaultdict(list)
	for house, items in fdb['ahprice'].items():
		if house.endswith('|Neutral'):
			continue
		for it, (_, med, low, qty, week, _, _) in items.items():
			rows[int(it)].append((low, week or med, qty))
	for items in fdb['ahsales'].values():
		for it, (n, each, _) in items.items():
			if str(it).isdigit():
				sold[int(it)].append((n, each))

	def price(it):
		r = rows.get(it) or []
		out = {}
		if len(r) >= 3:
			lows = sorted(x[0] for x in r)
			q = statistics.quantiles(lows, n=4)
			out = {'low': round(statistics.median(lows)), 'usual': round(statistics.median(x[1] for x in r)),
				'spread': [round(q[0]), round(q[2])], 'up': round(statistics.median(x[2] for x in r)), 'houses': len(r)}
		s = sorted((e, n) for n, e in sold.get(it, ()))
		if s:
			total, run = sum(n for _, n in s), 0
			for each, n in s:
				run += n
				if run * 2 >= total:
					out['sold'] = [total, each]
					break
		return out or None
	return price


# ---------------------------------------------------------------- what a thing is
def lies_at(oid, ours, merged):
	"""[[uiMap, x, y], ...] of a thing that lies somewhere: our own object list's, else forever-db's spots"""
	own = (ours.get(str(oid)) or {}).get('pos')
	return [list(p) for p in own] if own else [[m, xy[i] / 10, xy[i + 1] / 10] for m, xy in (merged.get('o%d' % oid) or {}).items()
		for i in range(0, len(xy) - 1, 2)]


def kind_of(it, name, cls, sub, quality, opens, quests, food):
	if it in COINS and COIN.search(name):
		return 'coin'
	if it in QUEST_CATCH:
		return 'quest'
	if it in CONTEST:
		return 'contest'
	if it in BOSS_BAIT:
		return 'special'
	if TROPHY.match(name):
		return 'trophy'
	if opens:
		return 'box'
	if cls == 9:
		return 'recipe'
	if cls in (2, 4):
		return 'gear'
	if (cls, sub) == (0, 1):
		return 'potion'
	if name.startswith('Rumsey Rum'):
		return 'drink'
	if food or it in OIL_FISH:
		return 'fish'
	if cls == 7:
		return 'material'
	return 'junk'


KINDS = {
	'fish': 'fish to cook, eat raw or press into oil', 'trophy': 'a record fish, named by its weight: a trophy, and a vendor pays well for it',
	'box': 'opens: a trunk, a crate, a chest, a clam or a fish that swallowed something', 'drink': 'rum out of a wreckage',
	'potion': 'a potion somebody dropped', 'material': 'a herb, an element or coal', 'gear': 'something to wear or wield',
	'recipe': 'teaches a craft', 'coin': "a wish out of the City of Dalaran's fountain", 'quest': 'only bites while you are on its quest',
	'contest': 'Stranglethorn Fishing Extravaganza', 'special': 'called for by a boss or a ritual', 'junk': 'old boots and worse'}
OIL_FISH = {6358, 6359, 13422, 13757, WHIMSYFIN}      # fish the client files under trade goods, not food
ONLY_FISHED = {'fish', 'trophy', 'coin', 'junk', 'gear'}     # kinds that, when no creature drops the item, only fishing gives
BOX_WORDS = (('Bloated', 'bloated fish'), ('Trunk', 'trunk'), ('Crate', 'crate'), ('Chest', 'chest'), ('Clam', 'clam'), ('Bottle', 'bottle'))


def main():
	sparse = {int(r['ID']): r for r in client('ItemSparse')}
	items = {int(r['ID']): r for r in client('Item')}
	icons = {int(r['ID']): (r['FilePath'] + r['FileName']) for r in client('ManifestInterfaceData')}
	locks = {r['ID']: r for r in client('Lock')}
	spells = {r['ID']: r for r in client('Spell')}
	spell_names = {int(r['ID']): r['Name_lang'] for r in client('SpellName')}
	effects = {r['ID']: r for r in client('ItemEffect')}
	uses = collections.defaultdict(list)
	for r in client('ItemXItemEffect'):
		e = effects.get(r['ItemEffectID'])
		if e:
			uses[int(r['ItemID'])].append(e['SpellID'])
	fdb = read_foreverdb.read(os.path.join(SRC, 'foreverdb'), {'gnode', 'odrop', 'drop', 'seen', 'ahprice', 'ahsales', 'item', 'area', 'npc', 'idrop', 'spm'})
	taint.apply(fdb, os.path.join(SRC, 'questiedb'))      # no Wowhead-derived rows, as in build.py
	price = prices(fdb)
	D = dump(('fishing_loot_template', 'reference_loot_template', 'gameobject_template', 'gameobject_loot_template', 'item_loot_template', 'item_template',
		'npc_vendor', 'npc_vendor_template'))
	sold = {int(r['item']) for t in ('npc_vendor', 'npc_vendor_template') for r in D[t]}
	loot = Loot(D['reference_loot_template'])
	vanilla_item = {int(r['entry']): r for r in D['item_template']}
	inside = Loot.rows(D['item_loot_template'])
	hot, refused = eglink_names()
	box_rates = collections.defaultdict(dict)             # forever-db's own list of what is in a box, per 10000 (0: not known)
	for it, row in fdb['idrop'].items():
		for box, ch in zip(row[::2], row[1::2]):
			if ch:
				box_rates[box][it] = ch
	with open(os.path.join(QDB, 'data', 'meta.json'), encoding='utf-8') as fh:
		map_names = json.load(fh)['map_names']
	with open(os.path.join(QDB, 'data', 'objects.json'), encoding='utf-8') as fh:
		seen_at = json.load(fh)

	def name(it):
		if it in sparse and sparse[it]['Display_lang']:
			return sparse[it]['Display_lang']
		return hot.get(it) or (fdb['item'].get(it) or [None])[0] or (vanilla_item.get(it) or {}).get('name')

	def vendor(it):
		"""(copper a vendor pays, where that is from)"""
		if it in sparse:
			return int(sparse[it]['SellPrice']), 'client'
		if it in vanilla_item:
			return int(vanilla_item[it]['SellPrice']), 'vanilla'
		return None, None

	def icon(it):
		fid = int((items.get(it) or {}).get('IconFileDataID') or 0) or (fdb['item'].get(it) or [None] * 8)[7]
		path = icons.get(fid) or ''
		return fid, os.path.splitext(path.split('\\')[-1])[0] or None

	# ---- gather the catches
	came = collections.defaultdict(set)
	water, pools, season = collections.defaultdict(dict), collections.defaultdict(dict), {}
	only_quest = set()
	for area, rows in Loot.rows(D['fishing_loot_template']).items():
		for it, (p, _, quest, when) in loot.roll(rows).items():
			if p <= 0:
				continue
			came[it].add('cmangos')
			water[it][area] = round(p * 100, 2)
			if quest:
				only_quest.add(it)
			if when:
				season[it] = when
	GO = Loot.rows(D['gameobject_loot_template'])
	pool_names = {}
	for r in D['gameobject_template']:
		oid = int(r['entry'])
		if int(r['type']) == FISHING_HOLE and oid not in NOT_A_POOL and int(r['data1']) in GO:
			pool_names[oid] = r['name']
			for it, (p, _, _, _) in loot.roll(GO[int(r['data1'])]).items():
				if p > 0:
					came[it].add('cmangos')
					pools[it][oid] = round(p * 100, 2)
	for oid, g in fdb['gnode'].items():
		if g.get('k') != 'f' or oid in NOT_A_POOL:
			continue
		for it in g.get('i') or []:
			if it in NOT_AN_ITEM:
				continue
			came[it].add('foreverdb')
			row = fdb['odrop'].get(it) or []
			ch = dict(zip(row[::2], row[1::2])).get(oid)
			pools[it].setdefault(oid, round(ch / 100, 2) if ch else None)
	seen, windows, amount, opened, elsewhere = eglink()
	for it in seen:
		came[it].add('eglink')
	for it in traces():
		came[it].add('trace')
	att_fish, att_says, trades = att()
	for it, x in att_fish.items():
		came[it].add('att')
		if x['season']:
			season[it] = x['season']
	for it in COINS:
		if it in sparse and COIN.search(sparse[it]['Display_lang']):
			came[it].add('client')
	# Forever's new school: EG Link's object_details has it (type 25, a fishing hole); nobody recorded what is in it, the name says
	pools[WHIMSYFIN][WHIMSYFIN_SCHOOL] = None
	pool_names[WHIMSYFIN_SCHOOL] = 'School of Whimsyfin'

	left_out = []
	for it in sorted(came):
		# the client's file lacks some items the server sends later: those count too, when the server sent them or people sell them
		if it not in sparse and it not in hot and not came[it] & {'eglink', 'trace'} and not (price(it) or {}).get('houses'):
			left_out.append([it, name(it), 'not in the Forever client, ' + ('the server refused it when a game asked' if it in refused
				else 'the server did not send it') + ', nobody sells it'])
			del came[it]
		elif not name(it):
			left_out.append([it, None, 'no source we read has its name'])
			del came[it]

	# ---- what takes them
	# (a recipe nobody teaches, for a thing Forever's client does not have, is a leftover of another season)
	R = [r for r in recipes() if r['learn'] != 'unknown' or not r['makes'] or name(r['makes'])]
	for r in R:
		if r['learn'] == 'vendor':                    # the trade page's own sellers, all of them
			r['learn_from'] = sorted(set(r['learn_from']))
		r['learn_at'] = [p for o in r['learn_from'] for p in lies_at(o, seen_at, fdb['spm'])] if r['learn'] == 'found' else None
	by_reagent, quests_for = collections.defaultdict(list), collections.defaultdict(dict)
	for r in R:
		for it in r['needs']:
			by_reagent[it].append(r)
	with open(os.path.join(QDB, 'data', 'quests.json'), encoding='utf-8') as fh:
		Q = json.load(fh)
	for q in Q.values():
		# (open false: the live server was asked and does not have it; not in the client: gone from Forever)
		if q.get('open') is False or q.get('in_client') is False or 'removed' in (q.get('flags') or ()):
			continue
		if q.get('open') is None and 'vanilla_only' in (q.get('flags') or ()):
			continue
		want = [(o.get('target'), o.get('need')) for o in q.get('objectives') or []]
		want += [(o.get('tag'), o.get('need')) for o in q.get('game_objectives') or []]
		want += [('item:%d' % x[1], x[2]) for x in q.get('turn_in_items') or [] if x[0] == 'i']
		for tag, need in want:
			if str(tag).startswith('item:'):
				it = int(tag[5:])
				o = quests_for[it].setdefault(q['id'], {'id': q['id'], 'name': q.get('name'), 'need': None, 'level': q.get('level'),
					'min_level': q.get('min_level'), 'side': q.get('faction'), 'map': q.get('zone'), 'giver': (q.get('start') or [None])[0],
					'repeat': 'repeatable' in (q.get('flags') or ()), 'event': 'event' in (q.get('flags') or ()), 'sure': q.get('open') is True})
				o['need'] = max(o['need'] or 0, need or 0) or None

	def quests(it):
		return sorted(quests_for.get(it, {}).values(), key=lambda q: (q['level'] or 0, q['id']))

	def worth(it):
		"""What one is worth in this snapshot: the lowest asking price after the cut, or the vendor's if more."""
		v, p = vendor(it)[0] or 0, price(it)
		ah = p['low'] * SHUT if p and p.get('low') and p['houses'] >= 5 and p['up'] >= FEW else 0
		return max(v, round(ah))

	def recipe(r, it):
		m = r['makes']
		at = {'learn_at': r['learn_at']} if r['learn_at'] else {}
		return {**at, 'skill': r['skill'], 'skill_id': r['skill_id'], 'spell': r['spell'], 'name': r['name'], 'opens': r['opens'],
			'colours': r['colours'], 'takes': r['needs'][it], 'with': [[i, name(i), n] for i, n in r['needs'].items() if i != it],
			'makes': m, 'makes_name': name(m) if m else None, 'n': r['n'], 'makes_vendor': vendor(m)[0] if m else None,
			'makes_price': price(m) if m else None, 'does': r['does'], 'learn': r['learn'], 'learn_from': r['learn_from'], 'recipe_item': r['recipe_item'],
			'then': [[x['spell'], x['name'], x['skill'], x['opens'], x['needs'][m]] for x in sorted(by_reagent.get(m, []), key=lambda x: (x['skill'], x['opens'] or 0))],
			'then_quests': [[q['id'], q['name'], q['need']] for q in quests(m)] if m else []}

	def contents(box):
		"""What is inside: the old servers' chances beside what players in Forever found"""
		van = loot.roll(inside[box]) if box in inside else {}
		eg_n, eg = opened[box] if box in opened else (0, {})
		rec = fdb['seen'].get('i%d' % box) or {}
		by = 'cmangos' if van else 'foreverdb'
		if not van:                                          # cMaNGOS has no list: forever-db's, less the rates it took from players
			van = {i: [ch / 1e4, ch / 1e4, False, None] for i, ch in box_rates[box].items() if i not in rec}
		rec_n = max((v[1] for v in rec.values()), default=0)
		use_rec = rec_n > eg_n                                # (forever-db's count holds EG Link's too: the bigger one, never both)
		n = rec_n if use_rec else eg_n
		got = {int(i): v[0] for i, v in rec.items()} if use_rec else {i: v[0] for i, v in eg.items()}
		if not van and not got:
			return None
		avg = {i: v[1] / v[0] for i, v in van.items() if v[0]}
		rows = []
		for i in set(van) | set(got):
			if not name(i):
				continue
			rows.append({'id': i, 'name': name(i), 'chance': round(van[i][0] * 100, 2) if i in van else None, 'avg': round(avg.get(i, 1), 1),
				'seen': got.get(i, 0) if n else None, 'icon': icon(i)[0], 'vendor': vendor(i)[0], 'quest': bool(van[i][2]) if i in van else False})
		worn = {r['id'] for r in rows if int((items.get(r['id']) or {}).get('ClassID') or -1) in (2, 4)}
		# (the few found so far count for a little less than their share: one of one is not yet always)
		rows.sort(key=lambda r: (-max(r['chance'] or 0, 100 * (r['seen'] or 0) / (n + 2)), -(r['seen'] or 0), r['id']))
		common = [r for r in rows if (r['chance'] or 0) >= 1 or (r['seen'] or 0) >= (2 if r['id'] in worn else 1)]
		gear = [r for r in rows if r not in common]
		out = {'opened': n, 'opened_from': ('foreverdb' if use_rec else 'eglink') if n else None, 'chance_from': by if van else None,
			'top': (common or rows)[:14], 'more': len(rows) - len((common or rows)[:14]), 'more_are': None, 'about_vendor': None, 'about_worth': None}
		if gear:
			out['more_are'] = 'gear' if sum(r['id'] in worn for r in gear) * 2 > len(gear) else 'other things'
		if van and any(i not in van and s * 2 >= n for i, s in got.items()):
			out['forever_differs'] = True                    # half of what players opened held a thing the old list has not: no sum from it
		elif van:
			out['about_vendor'] = round(sum(e * (vendor(i)[0] or 0) for i, (_, e, q, _) in van.items() if not q))
			out['about_worth'] = round(sum(e * worth(i) for i, (_, e, q, _) in van.items() if not q))
		return out

	catches = []
	for it in sorted(came):
		s, c, old = sparse.get(it), items.get(it) or {}, vanilla_item.get(it) or {}
		nm = name(it)
		cls = int(c['ClassID']) if c else int(old.get('class') or 0)
		sub = int(c['SubclassID']) if c else int(old.get('subclass') or 0)
		if not c and it in fdb['item'] and not old:
			cls, sub = fdb['item'][it][4], fdb['item'][it][5]
		quality = int(s['OverallQualityID']) if s else int(old.get('Quality') or (fdb['item'].get(it) or [0, 0, 0])[2] or 0)
		texts = [spells[x]['Description_lang'] for x in uses.get(it, ()) if x in spells]
		eaten = any('while eating' in t for t in texts)
		cook = any(r['skill_id'] == COOKING for r in by_reagent.get(it, ()))
		food = eaten or cook
		opens = bool(s and int(s['Flags_0']) & 4) or it in inside
		k = kind_of(it, nm, cls, sub, quality, opens, quests(it), food)
		pay, pay_from = vendor(it)
		fid, icon_name = icon(it)
		rec = {'id': it, 'name': nm, 'quality': quality, 'kind': k, 'vendor': pay, 'vendor_from': pay_from,
			'stack': int(s['Stackable']) if s else int(old.get('stackable') or 1), 'icon': fid, 'icon_name': icon_name,
			'class': [cls, sub], 'from': sorted(came[it])}
		other_way = it in fdb['drop'] or it in elsewhere or it in fdb['idrop'] or it in sold or \
			any(o not in pool_names and o != BOBBER for o in (fdb['odrop'].get(it) or [])[::2])
		rec['sure'] = ('seen' if came[it] & {'eglink', 'trace'} else 'on sale' if not other_way and k in ONLY_FISHED and (price(it) or {}).get('houses')
			else 'listed' if 'att' in came[it] else 'vanilla' if came[it] & {'cmangos', 'foreverdb'} else 'client')
		if it not in vanilla_item:
			rec['new'] = True
		elif old['name'] != nm:
			rec['old_name'] = old['name']             # what vanilla, and other lists, call it
		if k == 'recipe':
			rec['teaches'] = [{'spell': r['spell'], 'name': r['name'], 'skill': r['skill'], 'opens': r['opens'], 'makes': r['makes'],
				'with': [[i, name(i), n] for i, n in r['needs'].items()]} for r in R if r['recipe_item'] == it]
		if s and s['Description_lang']:
			rec['says'] = s['Description_lang']
		if k == 'trophy':
			rec['pounds'] = int(TROPHY.match(nm).group(1))
		if k == 'box':
			rec['box'] = next((w for t, w in BOX_WORDS if t in nm), 'box')
		if k == 'fish':
			rec['eaten_raw'] = eaten
		if s:
			if int(s['Bonding']) in (1, 4):
				rec['binds'] = True
			if int(s['DurationInInventory']):
				rec['lasts'] = int(s['DurationInInventory'])          # seconds in your bags
			lock = locks.get(s['LockID'])
			for i in range(8) if lock else ():
				if lock[f'Type_{i}'] == '2' and lock[f'_Index_{i}'] == '1':
					rec['lockpicking'] = int(lock[f'Skill_{i}'])
		if it in only_quest or k == 'quest':
			rec['only_on_quest'] = True
		how = []
		if water.get(it) or not pools.get(it):          # (what players caught does not say which: a thing only pools are known to give is a pool's)
			how.append('water')
		if pools.get(it):
			how.append('pool')
		if k == 'coin':
			how = ['fountain']
		elif k == 'contest':
			how = ['contest']
		rec['how'] = how
		if it == WHIMSYFIN:
			rec['guess'] = 'that its school holds it is read from the name: nobody recorded what is in it'
		if it in seen:
			rec['seen'] = {'n': sum(seen[it].values()), 'items': amount[it],
				'maps': {str(m): [n, windows[m]] for m, n in seen[it].most_common()}}
		if water.get(it):
			rec['areas'] = {str(a): p for a, p in sorted(water[it].items(), key=lambda x: -x[1])}
		if pools.get(it):
			rec['pools'] = {str(o): p for o, p in sorted(pools[it].items())}
		if it in season:
			rec['season'] = season[it]
		if it in att_fish and (att_fish[it]['maps'] or att_fish[it]['inst']):
			rec['listed_maps'] = att_fish[it]['maps'] or None
			rec['instance'] = att_fish[it]['inst']
		if it in att_fish and att_fish[it]['spots']:
			rec['spots'] = att_fish[it]['spots']
		if k == 'coin':
			rec['instance'] = 2959
		if it in att_says:
			rec['tip'] = att_says[it]
		p = price(it)
		if p:
			rec['asking'] = p
		each = worth(it)
		rec['worth'] = {'each': each, 'from': 'auction' if each > (pay or 0) else 'vendor' if pay else None}
		rs = sorted((recipe(r, it) for r in by_reagent.get(it, ())), key=lambda r: (r['learn'] == 'unknown', r['skill'], r['opens'] or 0))
		other = [{'spell': sp, 'name': spell_names.get(sp), 'takes': n} for sp, n in extra_spells(it, {r['spell'] for r in R})]
		rec['uses'] = {'recipes': rs, 'quests': quests(it)}
		if other:
			rec['uses']['other'] = other
		if trades.get(it):
			rec['uses']['trades'] = [{'npc': v, 'npc_name': (fdb['npc'].get(v) or [None])[0], 'gives': g, 'gives_name': name(g), 'takes': n}
				for v, g, n in sorted(trades[it], key=lambda x: x[2])]
		if k == 'box':
			rec['inside'] = contents(it)
		catches.append(rec)

	areas = {a for c in catches for a in c.get('areas') or {}}
	maps = {m for c in catches for m in list((c.get('seen') or {}).get('maps', {})) + [str(x) for x in c.get('listed_maps') or []]}
	# the best money: what bites often enough to fish for and somebody pays silver for, most first (a potion is one cast in 200 or more)
	rank = sorted((c for c in catches if c['kind'] in ('fish', 'material', 'drink')), key=lambda c: -c['worth']['each'])
	dates = {}
	for it, when in season.items():
		m = re.search(r'from (\d+)\w* (\w+) to (\d+)\w* (\w+)', att_says.get(it, ''))
		if m:
			dates[when] = {'from': [MONTHS.index(m.group(2)) + 1, int(m.group(1))], 'to': [MONTHS.index(m.group(4)) + 1, int(m.group(3))]}
	out = {
		'what': 'Everything you can fish up in WoW: Forever, and what it is good for (route/fishing_catches.py). Do not edit by hand.',
		'client': BUILD, 'kinds': KINDS,
		'sure': {'seen': 'a player fished it up in Forever', 'on sale': "on Forever's auction houses, and fishing is the only way to get it",
			'listed': 'AllTheThings lists it for Forever', 'vanilla': "only the old server's lists have it; the item is in Forever's client",
			'client': "only in the client's item list"},
		'seasons': dates,
		'fields': {'how': "where the lists have it: water is open water, pool a school or a wreckage. The game does not say which one a catch in `seen` came from",
			'season': 'bites only between the days in `seasons` ([month, day], AllTheThings)', 'spots': '[uiMap, x, y]: where AllTheThings says to fish for it',
			'guess': 'this part of the record is a guess, and why', 'seen': 'n slots it filled in fishing windows in Forever, maps {uiMap: [slots, windows opened there]}; pools and open water together',
			'areas': "vanilla's chance in percent, per catch, by area id (cMaNGOS)", 'pools': "vanilla's chance in percent by school or wreckage (object id); null: not known",
			'listed_maps': 'uiMaps AllTheThings lists it for', 'only_on_quest': 'bites only while you are on the quest',
			'uses.recipes': 'takes: how many of this catch; opens: skill it can be learned at; colours: yellow, green, grey; learn: start, trainer, vendor, quest, drop, world drop, reputation, found (it lies in the world at learn_at: [uiMap, x, y]), or unknown (nobody is known to teach or drop it yet: do not promise it); learn_from: creature ids, quest ids for quest, object ids for found, faction ids for reputation; then: recipes that take what it makes [spell, name, skill, opens, count]',
			'uses.quests': 'sure: the live server says the quest is open', 'inside': "chance: the old servers' percent for one opened (chance_from); seen: how many of `opened` had it in Forever; about_vendor, about_worth: copper an average one holds, by the old chances (null: no sum can be trusted); forever_differs: what players found does not fit the old list: show what was seen, no sum",
			'tip': "AllTheThings' own note: say it in our words"},
		'money': 'copper for one. vendor: what a vendor pays. asking: a snapshot of many realms; price it in game with NR.farm.worth(id)',
		'credits': ['Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0.', 'AllTheThings (MIT)', 'QuestieDB Forever traces (GPL-3)',
			'cMaNGOS classic-db (GPL-3)', 'forever-db (GPL-3)', 'LibForeverProfessions / foreverdata professions.json (see its notice)',
			"WoW: Forever client tables by way of wago.tools"],
		'windows': {str(m): n for m, n in windows.most_common()},
		'map_names': {m: map_names.get(m) for m in sorted(maps | {str(m) for m in windows}, key=int)},
		'area_names': {a: (fdb['area'].get(int(a)) or [None])[0] for a in sorted(areas, key=int)},
		'pool_names': {str(o): n for o, n in sorted(pool_names.items()) if any(str(o) in (c.get('pools') or {}) for c in catches)},
		'best': [[c['id'], c['name'], c['worth']['each'], c['worth']['from']] for c in rank if c['worth']['each'] >= 100],
		'left_out': left_out,
	}
	os.makedirs(os.path.dirname(OUT), exist_ok=True)
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		head = json.dumps(out, ensure_ascii=False, indent=1)
		fh.write(head[:-2] + ',\n "catches": [\n')
		fh.write(',\n'.join('  ' + json.dumps(c, ensure_ascii=False, separators=(',', ':')) for c in catches))
		fh.write('\n ]\n}\n')
	print(f'{len(catches)} catches: ' + ', '.join(f'{n} {k}' for k, n in collections.Counter(c['kind'] for c in catches).most_common()))
	if '--report' in sys.argv:
		report(catches)


def extra_spells(it, known, _memo={}):
	"""Spells that use the item up and belong to no profession (a boss's bait), from the client's reagent list."""
	if not _memo:
		_memo['r'] = collections.defaultdict(list)
		for r in client('SpellReagents'):
			for k in range(8):
				if int(r[f'Reagent_{k}'] or 0):
					_memo['r'][int(r[f'Reagent_{k}'])].append((int(r['SpellID']), int(r[f'ReagentCount_{k}'])))
		_memo['skill'] = {int(r['Spell']) for r in client('SkillLineAbility')}
		_memo['name'] = {int(r['ID']): r['Name_lang'] for r in client('SpellName')}
	return [(s, n) for s, n in _memo['r'].get(it, ()) if s not in known and s not in _memo['skill'] and s not in OLD_SPELLS and _memo['name'].get(s) not in OLD_NAMES]


def report(catches):
	for c in sorted(catches, key=lambda c: (c['kind'], -c['worth']['each'])):
		a = c.get('asking') or {}
		print(f"{c['kind']:9}{c['id']:>7} {c['name'][:36]:37}{c['sure']:8} vendor {c['vendor']} ask {a.get('low')}/{a.get('usual')} x{a.get('up')} in {a.get('houses')}"
			f" sold {a.get('sold')} seen {(c.get('seen') or {}).get('n', 0)} | " + '; '.join(f"{r['skill']} {r['opens']} {r['name']} x{r['takes']} ({r['learn']})" for r in c['uses']['recipes'])
			+ ' | ' + '; '.join(f"{q['name']} x{q['need']}" for q in c['uses']['quests']))


if __name__ == '__main__':
	main()
