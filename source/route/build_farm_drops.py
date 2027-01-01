"""build_farm_drops.py: every item foes drop that you can sell, and the foes worth farming.

  python route/build_farm_drops.py [--fetch]

Writes addon/NakisEmber_Farm/FarmDrops.lua (the Farming page's load-on-demand part reads it
only when the page opens) and route/out/farm-drops.md to read.

For every item a foe drops that can go on the auction house or to a vendor (not bound when
picked up, not a quest item, not grey): its kind, quality, about the level it drops at, and the
foes that drop it most, in the zone where most of them stand (where players saw them, when that
is another zone). For every foe that stands in numbers in a zone (6 or more): its level, how
many, how soon they come back, what it drops that you can sell with the chance a kill, and what
its grey loot brings a kill at a vendor. Auction prices are never shipped: the page reads them
from the auction house. Vendor prices are, from the client's own item tables, for what the page
adds up (the foes' drops and the trade goods).

Inputs (gitignored, see questdb/.sources/):
  questdb/.sources/pfquest/db/items.lua, units.lua, enUS/items.lua, enUS/units.lua, enUS/zones.lua
      (pfQuest, MIT: drop chances and spawns)
  questdb/.sources/wago/Item.csv, ItemSparse.csv (the Forever client's own item tables, from
      wago.tools: class, quality, binding; --fetch downloads them)
  questdb/.sources/tinydb/Recorded.lua (TinyDB by Tiny Elf, GPL-3.0-or-later: bodies opened, kills,
      quest rewards, vendors and crafts recorded in the live game; forever_recorded.py). It settles
      what the 2004 tables get wrong and brings everything Forever added.
  questdb/.sources/droptables, questdb/.sources/eglink (Drop Tables, CC BY-SA 4.0, and EG Link, CC BY 4.0: many
      more bodies, skins, vendors, chests, catches and boss rolls; forever_counts.py says what counts)
  questdb/.sources/att-items/Categories (AllTheThings, MIT: db/Camelot/Categories at commit 490cb085; farm_att.py
      says where an item sits for those nothing else places; no chances)
  questdb/.sources/foreverdb/ForeverDB, ForeverDB_Full (forever-db, GPL-3.0, at c1074ed: names of the
      creatures and objects ATT gives only by number; its tables only), and questdb/.sources/questiedb, whose
      Wowhead-built lists say which of those names to leave out (questdb/tools/taint.py)
  questdb/data/dungeons.json (who stands in a dungeon, by the name EG Link's players' games gave: where those leave a gap)
  questdb/client/trainer-ranks.json (the skill trainers ask; questdb/tools/trainer_ranks.py)
No Wowhead, no Polestar, no guide routes.
"""
import collections
import csv
import json
import os
import re
import sys
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SRC = os.path.join(ROOT, 'questdb', '.sources')
OUT = os.path.join(ROOT, 'addon', 'NakisEmber_Farm', 'FarmDrops.lua')
FARM = os.path.join(ROOT, 'addon', 'NakisEmber', 'Farm.lua')          # F.FOE_GOODS: what farm foes drop, by number
REPORT = os.path.join(HERE, 'out', 'farm-drops.md')
BUILD = '1.60.1.71619'

sys.path.insert(0, os.path.join(ROOT, 'questdb', 'tools'))
import trainer_ranks  # noqa: E402  (the skill trainers really ask)
from build import MAP_NAMES, NEW_MAPS  # noqa: E402  (uiMap id -> zone name)
sys.path.insert(0, HERE)
import client_item_names  # noqa: E402  (questdb/tools)
import farm_att
import farm_sources  # noqa: E402  (cMaNGOS: where every item comes from)
import read_foreverdb  # noqa: E402  (questdb/tools)
import taint  # noqa: E402  (questdb/tools)
import forever_counts  # noqa: E402  (Drop Tables and EG Link: many more bodies, vendors and names)
import forever_recorded  # noqa: E402  (TinyDB: what players really looted in Forever)

CITIES = {1453, 1454, 1455, 1456, 1457, 1458}
BATTLEGROUNDS = {1459, 1460, 1461}
ZONES = set(MAP_NAMES) | set(NEW_MAPS)      # real zones: not a continent map
TRADE = ('cloth', 'leather', 'element', 'herb', 'ore')
MIN_SPAWNS = 6        # a foe with fewer in its zone is not a farm
MIN_BODIES = 20       # a foe only the recordings know needs this many bodies opened
MIN_CHANCE = 0.5      # percent: rarer drops on a farm foe are luck, not income
SOURCES = 3           # foes kept per item
# Goblin towns' guards stand with no side on the map data, but nobody farms them.
TOWN_GUARDS = re.compile(r'^(Booty Bay|Gadgetzan|Everlook|Ratchet|Steamwheedle) ')


def text(path):
	with open(path, encoding='utf-8', errors='replace') as fh:
		return fh.read()


def blocks(body):
	"""Top-level `  [id] = { ... },` entries of a pfQuest data table, as (id, inner text)."""
	heads = list(re.finditer(r'^  \[(\d+)\] = \{', body, re.M))
	for k, m in enumerate(heads):
		end = heads[k + 1].start() if k + 1 < len(heads) else len(body)
		yield int(m.group(1)), body[m.end():end]


def names(path):
	return {int(m.group(1)): m.group(2).replace("\\'", "'").replace('\\"', '"')
		for m in re.finditer(r'\[(\d+)\] = "((?:[^"\\]|\\.)*)"', text(path))}


SPOTS_MAX = 40
SKILL_NAMES = {'Blacksmithing': 164, 'Leatherworking': 165, 'Alchemy': 171, 'Tailoring': 197, 'Engineering': 202,
	'Enchanting': 333, 'Cooking': 185, 'Mining': 186, 'First Aid': 129, 'Poisons': 40}
SKILL_IDS = (164, 165, 171, 197, 202, 333, 185, 186, 129, 40)
# names the server keeps for items no player can have: monster weapons, tests, placeholders, old copies
NOT_IN_GAME = re.compile(r'(?i:deprecated|depricated|unused|^old|^test|\btest\b)|^Monster - |TEST|\[PH\]|\(PT\)|^PH |DEBUG|^zz|\(old\)|Viagra|'
	r'NPC Equip|^\d+ (Green|Blue|Epic|Purple) |^PVP |^Durability |QAEnchant|JEFF|Internal .* Kit|^Dev |^Blizzard |Stationery$')
STARTER = re.compile(r"^(Worn|Recruit's|Squire's|Footpad's|Neophyte's|Apprentice's|Acolyte's|Novice's|Primitive|Rugged Trapper's|"
	r"Thug|Battle Worn|Ragged|Bent|Tribal|Rough|Large Knapsack|Hearthstone)")
CLASS_BOOK = re.compile(r'^(Tome|Libram|Tablet|Book|Codex|Handbook|Grimoire|Manual|Guide)( of)?:? ')
DIGITS = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz()'


def enc(v):
	"""2 base-64 digits of round(v * 10): the alphabet NakisEmber_Spawns uses"""
	n = max(0, min(len(DIGITS) ** 2 - 1, int(round(float(v) * 10))))
	return DIGITS[n // 64] + DIGITS[n % 64]


def drops():
	"""{item: {unit: chance}}"""
	out = {}
	for iid, inner in blocks(text(os.path.join(SRC, 'pfquest', 'db', 'items.lua'))):
		m = re.search(r'\["U"\] = \{(.*?)\n    \}', inner, re.S)
		if m:
			out[iid] = {int(u): float(c) for u, c in re.findall(r'\[(\d+)\] = ([\d.]+)', m.group(1))}
	return out


RESPAWN = {}          # unit -> [(area, seconds to come back) per spawn]


def units():
	"""{unit: (level low, level high, rank (9: friendly to someone), [area per spawn])}"""
	out = {}
	for uid, inner in blocks(text(os.path.join(SRC, 'pfquest', 'db', 'units.lua'))):
		lvl = re.search(r'\["lvl"\] = "([\d-]+)"', inner)
		rnk = re.search(r'\["rnk"\] = "(\d)"', inner)
		friendly = '["fac"]' in inner                  # guards and townsfolk: not a foe
		lo, _, hi = (lvl.group(1) if lvl else '0').partition('-')
		got = re.findall(r'\{ ([\d.\-]+), ([\d.\-]+), (\d+), (\d+) \}', inner)
		spots = [(int(a), float(x), float(y)) for x, y, a, _ in got]
		RESPAWN[uid] = [(int(a), int(t)) for _, _, a, t in got]
		out[uid] = (int(lo or 0), int(hi or lo or 0), 9 if friendly else (int(rnk.group(1)) if rnk else 0), [a for a, _, _ in spots], spots)
	return out


def objects():
	"""{object: [(area, x, y) per spawn]} from pfQuest's spawns"""
	out = {}
	for oid, inner in blocks(text(os.path.join(SRC, 'pfquest', 'db', 'objects.lua'))):
		out[oid] = [(int(a), float(x), float(y)) for x, y, a in re.findall(r'\{ ([\d.\-]+), ([\d.\-]+), (\d+), \d+ \}', inner)]
	return out


def new_foes(R, U, src_all, C):
	"""farm foes only the recordings know (Forever's new creatures): {id: (name, zone, group)}. Plain
	foes seen in MIN_SPAWNS places or more with MIN_BODIES bodies opened. How many stand there is not
	known: the places players saw one (TinyDB keeps a few) stand in for it."""
	drops = collections.defaultdict(dict)
	for iid, lst in src_all.items():
		c = C.get(iid)
		if c and c[0] != 12 and c[3] not in (1, 4) and c[2] >= 1:
			for h, cid, ch in lst:
				if h == 'u' and ch is not None and ch >= MIN_CHANCE:
					drops[cid][iid] = round(ch, 2)
	out = {}
	for uid, (name, spots, lo, hi, rank) in R.npcs.items():
		if uid in U or uid in R.inside or uid in R.liked or rank or not lo or uid not in drops or TOWN_GUARDS.match(name):
			continue
		m, _ = R.place(uid)
		if m not in ZONES or m in CITIES or m in BATTLEGROUNDS or R.bodies('u', uid) < MIN_BODIES:
			continue
		n = len(set(spots[m]))
		if n < MIN_SPAWNS:
			continue
		out[uid] = ((name, m), {'ids': [(uid, n)], 'n': n, 'lo': lo, 'hi': max(lo, hi), 'key': uid, 'zone': m,
			'drops': drops[uid], 'seen': True})
	return out


def fetch():
	os.makedirs(os.path.join(SRC, 'wago'), exist_ok=True)
	for table in ('Item', 'ItemSparse'):
		url = f'https://wago.tools/db2/{table}/csv?build={BUILD}'
		with urllib.request.urlopen(url) as r, open(os.path.join(SRC, 'wago', table + '.csv'), 'wb') as fh:
			fh.write(r.read())


CLIENT_NAMES, CLIENT_LEVELS, GONE, UNNAMED = {}, {}, set(), set()


def seen_zone(R, uid, ours):
	"""the zone players saw this creature in, when that names a real zone and ours is not one of those"""
	if not R or uid not in R.npcs or uid in R.inside:
		return ours
	spots = {m: len(p) for m, p in R.npcs[uid][1].items() if m in ZONES}
	if not spots or ours in spots:
		return ours
	return max(spots, key=lambda m: (spots[m], -m))


def client_items():
	"""{item: (class, subclass, quality, binding, sell price)}, and its name and required level"""
	cls = {}
	with open(os.path.join(SRC, 'wago', 'Item.csv'), encoding='utf-8') as fh:
		for r in csv.DictReader(fh):
			cls[int(r['ID'])] = (int(r['ClassID']), int(r['SubclassID']))
	out = {}
	with open(os.path.join(SRC, 'wago', 'ItemSparse.csv'), encoding='utf-8') as fh:
		for r in csv.DictReader(fh):
			i = int(r['ID'])
			if i in cls:
				out[i] = cls[i] + (int(r['OverallQualityID']), int(r['Bonding']), int(r['SellPrice']))
				CLIENT_NAMES[i], CLIENT_LEVELS[i] = r['Display_lang'], int(r['RequiredLevel'])
	return out


def sell_lines(ids, C):
	"""What a vendor pays for every item the page knows, in lines
	of a hundred ids: the game only tells about items it has already sent. 0: vendors don't buy it."""
	hundreds = collections.defaultdict(list)
	for i in sorted(ids):
		if i in C:
			hundreds[i // 100].append(f'{i % 100}={C[i][4]},')
	return [f'\t[{h}] = ",{"".join(v)}",' for h, v in sorted(hundreds.items())]


def sell_only():
	"""--sell: writes only the vendors' prices anew, from the client's item table."""
	with open(OUT, encoding='utf-8', newline='') as fh:
		s = fh.read()
	items = s[s.index('items = {'):s.index('\n}, ', s.index('items = {'))]
	ids = [int(i) for i in re.findall(r'\n\t\[(\d+)\] = "', items)]
	lines = sell_lines(ids, client_items())
	at = s.index('\n}, sell = {') + len('\n}, sell = {')
	s = s[:at] + '\n' + '\n'.join(lines) + s[s.index('\n}, units = {', at):]
	s = re.sub(r"(?m)   sell: \[id\] = a vendor's price$", '   ' + SELL_NOTE, s)
	with open(OUT, 'w', encoding='utf-8', newline='') as fh:
		fh.write(s)
	print(f'{len(ids)} items, {sum(l.count("=") - 1 for l in lines)} with what a vendor pays')


SELL_NOTE = "sell: [id / 100] = \",id % 100=a vendor's price,...\", 0 when vendors don't buy it"


def who_is(cid, npcs, cut, inside):
	"""(name, level from, to, rank) of a creature ATT gives only by number: our own list's, else forever-db's after the
	Wowhead cut, else the name players' games gave it in a dungeon (no level there). None: nobody we read names it."""
	n, f = npcs.get(str(cid)) or {}, cut.get(cid)
	if n.get('name'):
		lv = n.get('level') or 0
		lv = lv if isinstance(lv, list) else [int(v) for v in str(lv).split('-')]
		return n['name'], lv[0], lv[-1], 0
	if f and f[0]:
		f = list(f) + [None] * (5 - len(f))
		return f[0], f[2] or 0, f[3] or f[2] or 0, f[4] or 0
	name = inside.get(f'npc:{cid}')
	return (name, 0, 0, 0) if name and name.isascii() else None      # (some players' games speak Korean)


def kind_of(c, s):
	if c == 7:
		return {5: 'cloth', 6: 'leather', 10: 'element', 9: 'herb', 7: 'ore'}.get(s, 'other')
	if c in (2, 4):
		return 'gear'
	return 'other'


def lua_str(s):
	return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'


def merge_recorded(R, src, cre, obj, citems, client):
	"""Put the live recordings (forever_recorded.py) into cMaNGOS's tables, in place: src {item: [(how, id,
	chance or None)]}, cre, obj, citems. Returns what it did, for the report."""
	did = collections.Counter()
	for i, (name, _, lo, hi, rank) in R.npcs.items():
		if i in cre:                                  # the live name, and the live levels when a player stood by it
			old = cre[i]
			cre[i] = (name, lo or old[1], hi or old[2], rank or old[3]) if name != old[0] or i in R.inside else old
			did['renamed'] += name != old[0]
		elif i in R.bosses:
			cre[i] = (name, lo, hi, max(rank, 1))
		else:
			cre[i] = (name, lo, hi, rank)
	for i, name in R.shops.items():                       # a vendor only seen at the window
		cre.setdefault(i, (name, 0, 0, 0))
	for i, rolls in R.rolls.items():                      # what bosses only ever put up for a roll
		for _, _, got in rolls:
			for it, n in got.items():
				if n >= forever_counts.STRAY:
					R.by[it].setdefault(('u', i), 0)
	crowd = {}                                            # trash nobody stopped to name: one "Foes inside" a dungeon
	for i, where in R.inside.items():
		if i not in cre:
			crowd[i] = min(k for k, w in R.inside.items() if w == where and k not in cre)
	for i in set(crowd.values()):
		cre[i] = ('Foes inside', 0, 0, 1)
	for i, (name, _) in R.objects.items():
		obj.setdefault(i, (name, 3))
	table = {}
	for it, lst in src.items():
		for h, i, ch in lst:
			table[(it, h, i)] = max(ch, table.get((it, h, i), 0))
	for it, lst in list(src.items()):
		keep = []
		wide = sum(1 for h, _, _ in lst if h == 'u') > 15
		for h, i, ch in lst:
			lucky = wide and ch < 1 and R.by.get(it, {}).get((h, i), 0) < 3    # a world drop somebody was lucky with says nothing about that foe
			if h in 'usp' and (R.bodies(h, i, it) or h == 'u' and i in R.rolls) and not lucky:
				new = R.chance(it, h, i, ch, citems[it][3] if it in citems else 0)
				if new is False:
					did['gone'] += 1
					GONE.add((it, h, i))
					continue
				did['leaned'] += 1
				ch = new
			keep.append((h, i, ch))
		src[it] = keep
	# Forever's own items: named by the client's tables, else by the game when it shows them
	mine = set(R.by) | set(R.once) | {i for v in R.raw['vendors'].values() for i in v} | set(R.raw['crafts'])
	for v in R.raw['quests'].values():
		mine |= {i for t in (v.get(4), v.get(5)) for i in forever_recorded.seq(t or {}) if isinstance(i, int)}
	for it in mine - set(citems):
		seen = R.raw['items'].get(it)
		if it in client:
			citems[it] = (CLIENT_NAMES.get(it, ''),) + client[it][:3] + (CLIENT_LEVELS.get(it, 0),)
		elif seen:
			citems[it] = ('', seen.get(5) or 0, seen.get(6) or 0, seen.get(4) or 0, seen.get(3) or 0)
			UNNAMED.add(it)
		if it in citems and not citems[it][0] and it in R.item_names:      # the name the server sent later
			citems[it] = (R.item_names[it],) + citems[it][1:]
			UNNAMED.discard(it)
	for it, srcs in R.by.items():
		if it not in citems:
			continue
		if citems[it][1] == 12:
			continue                                # quest items: only while you are on the quest
		wide = sum(1 for h, _, _ in src.get(it, ()) if h == 'u') > 15
		said = set()
		for (h, i), n in sorted(srcs.items()):
			if h not in 'uspo' or (it, h, i) in table or (h == 'o' and i not in obj) or (h != 'o' and i not in cre and i not in crowd):
				continue
			if i in crowd:                          # how often is not known, over so many different foes
				if not wide and crowd[i] not in said:
					said.add(crowd[i])
					src[it].append((h, crowd[i], None))
				continue
			if wide and n < 3 and i not in R.bosses:
				continue                            # drops from anything of its level: one sighting is no news
			src[it].append((h, i, R.chance(it, h, i, None, citems[it][3])))
			did['new'] += 1
	for it, bodies in R.once.items():                     # seen a single time, and nothing else is known: say where, with no number
		if it in citems and citems[it][1] != 12 and not src.get(it):
			for h, i in sorted(bodies)[:2]:
				if i in (obj if h == 'o' else cre) and h != 'C':
					src[it].append((h, i, None))
					did['seen once'] += 1
	for i, goods in R.raw['vendors'].items():
		if i in cre:
			for it, v in goods.items():
				if (it, 'v', i) not in table and it in citems:
					src[it].append(('v', i, 100.0))
					did['sold'] += 1
	return did


def merge_rewards(R, X, cre, obj):
	"""The recorded quests' rewards over the 2004 ones: a quest seen in the live game gives what it gave there."""
	did = collections.Counter()
	with open(os.path.join(ROOT, 'questdb', 'data', 'quests.json'), encoding='utf-8') as fh:
		ours = {q['id']: q for q in json.load(fh).values()}
	live = {}
	for q, v in R.raw['quests'].items():
		got = [i for t in (v.get(4), v.get(5)) for i in forever_recorded.seq(t or {}) if isinstance(i, int)]
		if got:
			live[q] = got
	old = collections.defaultdict(set)
	for it, qs in X['reward'].items():
		for q in qs:
			old[q].add(it)
	for q, got in live.items():
		o = ours.get(q)
		if not o:
			continue
		if q not in X['quests'] or o.get('level') and X['quests'][q][1] != o['level']:
			givers = [(k[0], int(i)) for k, _, i in (s.partition(':') for s in o.get('start') or ()) if i.isdigit()]
			givers = [('n' if k == 'n' else 'o', i) for k, i in givers]
			X['quests'][q] = (o['name'].replace('|', '/'), int(o.get('level') or 0), 0, givers or X['quests'].get(q, (0, 0, 0, []))[3])
			did['quests'] += 1
		for it in got:
			if q not in X['reward'][it]:
				X['reward'][it].append(q)
				did['rewards'] += 1
		for it in old[q] - set(got):                   # one the live quest no longer gives
			X['reward'][it].remove(q)
			did['rewards gone'] += 1
	return did


def new_waters(R, X, citems, places):
	"""What comes out of the water in the zones Forever added, from the casts players made there. The tables know a
	fishing spot by its area; these have none of ours, so the zone's own map number stands in (all over 2400)."""
	did = collections.Counter()
	for m, (n, got) in R.fished.items():
		if m not in NEW_MAPS or n < MIN_BODIES:
			continue
		for it, seen in got.items():
			if seen >= forever_counts.STRAY and it in citems and citems[it][1] != 12:
				X['fish'].setdefault(it, []).append((-m, round(100 * min(seen, n) / n, 1)))
				places[-m] = f'{NEW_MAPS[m]}|{m}'
				did['fished'] += 1
	return did


def new_boxes(R, X, citems):
	"""what is inside the boxes the 2004 tables know nothing about"""
	did = collections.Counter()
	known = {box for lst in X['inside'].values() for box, _ in lst}
	for it, srcs in list(R.by.items()):
		for (h, box), seen in srcs.items():
			n = R.bodies(h, box)
			if h == 'C' and box not in known and box in citems and it in citems and n >= MIN_BODIES and seen >= forever_counts.STRAY:
				X['inside'].setdefault(it, []).append((box, round(100 * min(seen, n) / n, 1)))
				did['in boxes'] += 1
	return did


def main():
	if '--sell' in sys.argv:
		return sell_only()
	if '--fetch' in sys.argv:
		fetch()
	zone_name = names(os.path.join(SRC, 'pfquest', 'db', 'enUS', 'zones.lua'))
	by_name = {n: ui for ui, n in MAP_NAMES.items()}
	a2m = {a: by_name[n] for a, n in zone_name.items() if n in by_name}
	unit_name = names(os.path.join(SRC, 'pfquest', 'db', 'enUS', 'units.lua'))
	item_name = names(os.path.join(SRC, 'pfquest', 'db', 'enUS', 'items.lua'))
	U = units()
	D = drops()
	C = client_items()
	REC = forever_recorded.read(SRC)
	added = forever_counts.add(REC, SRC) if REC else {}

	def sellable(i):
		c = C.get(i)
		return c and c[0] != 12 and c[3] not in (1, 4) and c[2] >= 1 and i in item_name

	# where every item comes from (cMaNGOS): foes anywhere, skinning, pickpockets, nodes and chests, vendors
	CM = farm_sources.sources(SRC)
	known = CM[1] if CM else {}
	for uid, (lo, hi, rnk, areas, spots) in list(U.items()):      # pfQuest's level or rank is wrong for a few: the server's
		c = known.get(uid)
		if c and not rnk and (c[3] or c[1] and lo and abs(c[1] - lo) > 2):
			U[uid] = (c[1] or lo, c[2] or hi, c[3], areas, spots)

	# foes, grouped by name and the world zone most of them stand in
	def zones_of(uid):
		counts = {}
		for a in U[uid][3]:
			m = a2m.get(a)
			if m and m not in CITIES and m not in BATTLEGROUNDS:
				counts[m] = counts.get(m, 0) + 1
		return counts
	usual = collections.defaultdict(list)               # zone -> the levels of the plain foes that stand only there
	for uid, (lo, hi, rnk, _, _) in U.items():
		z = zones_of(uid) if lo and not rnk else ()
		if len(z) == 1:
			usual[next(iter(z))].append((lo + hi) / 2)
	usual = {m: sorted(v)[len(v) // 2] for m, v in usual.items()}
	groups = {}
	for uid, (lo, hi, rnk, areas, _) in U.items():
		if rnk or uid not in unit_name or TOWN_GUARDS.match(unit_name[uid]):              # elites, rares, bosses and friendly folk are not a farm
			continue
		counts = zones_of(uid)
		if not counts:
			continue
		# as many in two zones (a border counted in both): the one whose other foes are about its level
		m, n = max(counts.items(), key=lambda kv: (kv[1], -abs(usual.get(kv[0], 0) - (lo + hi) / 2), -kv[0]))
		to = seen_zone(REC, uid, m)
		if to != m:
			m, n = to, counts.get(to, n)
		g = groups.setdefault((unit_name[uid], m), {'ids': [], 'n': 0, 'lo': lo, 'hi': hi})
		g['ids'].append((uid, n))
		g['n'] += n
		g['lo'] = min(g['lo'], lo) if lo else g['lo']
		g['hi'] = max(g['hi'], hi)
	farm = {k: g for k, g in groups.items() if g['n'] >= MIN_SPAWNS}
	# what each farm foe drops: chances weighted by how many of each id stand there
	key_of = {}
	for k, g in sorted(farm.items(), key=lambda kv: (kv[0][1], kv[0][0])):
		g['key'] = max(g['ids'], key=lambda t: (t[1], -t[0]))[0]
		g['drops'], g['zone'] = {}, k[1]
		for uid, _ in g['ids']:
			key_of[uid] = g['key']
	for iid, srcs in D.items():
		if not sellable(iid):
			continue
		for k, g in farm.items():
			tot = sum(n for uid, n in g['ids'] if uid in srcs)
			if tot:
				ch = sum(srcs[uid] * n for uid, n in g['ids'] if uid in srcs) / g['n']
				if ch >= MIN_CHANCE:
					g['drops'][iid] = round(ch, 2)
	mobs = {g['key']: (k, g) for k, g in farm.items() if g['drops']}

	items = {}
	for iid, srcs in D.items():
		if not sellable(iid):
			continue
		c = C[iid]
		best = sorted(((g['drops'][iid], key, g) for key, (_, g) in mobs.items() if iid in g['drops']),
			key=lambda t: (-t[0] * min(1, t[2]['n'] / 15), t[1]))[:SOURCES]
		if best:
			w = sum(min(1, g['n'] / 15) * ch for ch, _, g in best)
			lvl = round(sum(min(1, g['n'] / 15) * ch * (g['lo'] + g['hi']) / 2 for ch, _, g in best) / w)
		else:
			lv = [(U[u][0] + U[u][1]) / 2 for u in srcs if u in U and U[u][1]]
			lvl = round(sorted(lv)[len(lv) // 2]) if lv else 0
		items[iid] = (kind_of(c[0], c[1]), c[2], lvl, item_name[iid], [(k, ch) for ch, k, _ in best])

	lines = [
		'-- Generated by route/build_farm_drops.py from pfQuest (MIT) spawns and drop chances, cMaNGOS classic-db (GPL-3) loot tables and the',
		'-- client\'s own item tables, and what players\' games saw in Forever: TinyDB (GPL-3+), Drop Tables (CC BY-SA 4.0) and Efficient',
		'-- Games\' EG Link (CC BY 4.0), and AllTheThings (MIT) for where items nothing else places are filed; see THIRD_PARTY.md. Do not edit: rebuild. Loaded with the Farming page, never at login.',
		'local NR = _G.EmbertraceFarmHost',
		'if not NR or not NR.farm then return end',
		'-- items: [id] = "kind|quality|level|name|sources": F<farm foe>:%, u<foe>:% a kill, s<foe>:% skinned, p<foe>:% picked, o<node or chest>:%, v<vendor>,',
		'--   W<lo>-<hi>:<n> dropped by n foes of those levels, S<lo>-<hi>:<n> skinned from them',
		'-- units: [id] = "name|zone (map or name)|spawns|low|high|rank"   objects: [id] = "name|zone|spawns"   foes: [id] = "name|map|count|low|high|item:chance,...,G<grey loot, copper a kill>,R<seconds to come back, else 300>,B<bodies players opened in Forever>,S1 seen by players only"   ' + SELL_NOTE,
		'--   Q<quest> its reward, G<quest> it gives it, q<quest> it wants it, h<area>:% fished, I<id> in that place (in places), C<item>:% inside that item,',
		'--   D<lo>-<hi> disenchanted, E0 holiday mail, X<spell> made by a spell, R<rank> PvP rank, N0 starting gear, Z0 no known way',
		'-- quests: [id] = "title|level|giver (n foe, o object)"   places: [area] = "name|map"   spells: [id] = "name"',
		'-- spots: [map] = "ref:points|..." where each source stands (n foe, o object, f farm foe), 4 characters a point',
		'NR.farm.LOOT = { items = {',
	]
	units_out, objs_out = {}, {}
	if CM:
		src_all, cre, obj, citems = CM
		OB = objects()

		stats = merge_recorded(REC, src_all, cre, obj, citems, C) if REC else collections.Counter()

		def place(areas):
			"""(zone: uiMap id, or a dungeon's name; spawns there)"""
			counts = {}
			for a in areas:
				z = a2m.get(a) or zone_name.get(a)
				if z:
					counts[z] = counts.get(z, 0) + 1
			if not counts:
				return None, 0
			z, n = max(counts.items(), key=lambda kv: (kv[1], str(kv[0])))
			return z, n
		uplace = {u: place(U[u][3]) for u in U}
		for u, (z, n) in list(uplace.items()):          # where players saw it, when ours is another zone
			if isinstance(z, int) and seen_zone(REC, u, z) != z:
				to = seen_zone(REC, u, z)
				uplace[u] = (to, sum(1 for a in U[u][3] if a2m.get(a) == to) or n)
		oplace = {o: place([t[0] for t in a]) for o, a in OB.items()}
		# inside an instance (the server's own spawns say so): named by the instance, never the zone outside
		for (k, e), name in farm_sources.sources.instances.items():
			(uplace if k == 'u' else oplace)[e] = (name, 0)
		if REC:                                      # what Forever added, and what moved into its dungeons
			for i in set(REC.npcs) | set(REC.inside):
				if i in REC.inside or i not in U:
					uplace[i] = REC.place(i)
			for i, (_, spots) in REC.objects.items():
				if i not in OB and spots:
					m = max(spots, key=lambda k: (len(spots[k]), -k))
					oplace[i] = (m, len(spots[m]))
		# one source for every chance: the farm foes' chances come from the same loot tables as the rest
		cm_u = {}
		for iid, lst in src_all.items():
			for h, cid, ch in lst:
				if h == 'u' and ch is not None:
					cm_u[(iid, cid)] = ch
		def cm_chance(iid, g):
			got = [(cm_u[(iid, uid)], n) for uid, n in g['ids'] if (iid, uid) in cm_u]
			if not got:
				return None
			tot = sum(n for _, n in got)
			return round(sum(c * n for c, n in got) / tot, 2) if tot else None
		quest_only = {(iid, e) for iid, lst in farm_sources.sources.extra['qdrop'].items() for how, e, _ in lst if how == 'u'}
		for key, (_, g) in mobs.items():
			for iid in list(g['drops']):
				c = cm_chance(iid, g)
				if c is not None:
					g['drops'][iid] = c
				elif all((iid, 'u', uid) in GONE or uid not in cre for uid, _ in g['ids']):
					del g['drops'][iid]              # it never dropped in Forever, from enough bodies to say so
				elif not any((iid, uid) in quest_only or REC and REC.by.get(iid, {}).get(('u', uid)) for uid, _ in g['ids']):
					del g['drops'][iid]              # the server's tables don't have it, and nobody ever looted it there
			# rarer than pfQuest said: luck, not income (one is left to a foe worth its grey loot alone: its picture)
			lucky = sorted((ch, -iid) for iid, ch in g['drops'].items() if ch < MIN_CHANCE)
			for _, iid in lucky[:-1] if len(lucky) == len(g['drops']) else lucky:
				del g['drops'][-iid]
		for key in [k for k, (_, g) in mobs.items() if not g['drops']]:
			del mobs[key]
		for iid, (kind, q, lvl, name, fsrc) in list(items.items()):
			items[iid] = (kind, q, lvl, name, [(k, mobs[k][1]['drops'][iid]) for k, ch in fsrc if k in mobs and mobs[k][1]['drops'].get(iid, 0) >= MIN_CHANCE])
		newer = new_foes(REC, U, src_all, C) if REC else {}

		def weight(n):
			return 0.05 if not n else min(1.0, n / 10)

		def rough(ch, cid):
			"""to sort by only: a drop whose chance is not known counts as a boss's usual 15%, or a rare 2%"""
			return ch if ch is not None else 15 if cre.get(cid, (0, 0, 0, 0))[3] else 2

		def fair(cid):
			"""a foe you can farm: not town folk or guards, not in a city or battleground, not a dummy"""
			u = U.get(cid)
			z = uplace.get(cid, (None, 0))[0]
			return not (u and u[2] == 9) and z not in CITIES and z not in BATTLEGROUNDS and not re.search(r'Dummy|Trigger|\bBunny\b', cre[cid][0])

		def unit_tok(how, cid, ch):
			z, n = uplace.get(cid, (None, 0))
			c = cre[cid]
			if cid not in units_out:
				units_out[cid] = f'{c[0]}|{z if z is not None else ""}|{n}|{c[1]}|{c[2]}|{c[3]}'
			return f'{how}{cid}' + (f':{ch:.3g}' if ch is not None else '')     # no number: it drops it, how often is not known

		for iid, lst in src_all.items():
			ci = citems.get(iid)
			if not ci or ci[1] == 12 or not ci[0] and iid not in UNNAMED:
				continue                       # quest items: only while you are on the quest
			toks = []
			for how, summary, keep in (('u', 'W', 3), ('s', 'S', 2), ('p', None, 1)):
				mine = [(ch, cid) for h, cid, ch in lst if h == how and cid in cre and fair(cid)]
				if not mine:
					continue
				if summary and len(mine) > 15:   # from almost anything of its level: say so, then the best few
					lv = sorted((cre[cid][1] + cre[cid][2]) / 2 for _, cid in mine)
					lo, hi = round(lv[len(lv) // 10]), round(lv[len(lv) * 9 // 10])
					toks.append(f'{summary}{lo}-{hi}:{len(mine)}')
				mine.sort(key=lambda t: (uplace.get(t[1], (None, 0))[0] is None, -rough(*t) * weight(uplace.get(t[1], (None, 0))[1]), t[1]))   # a known place first
				for ch, cid in mine[:keep]:
					toks.append(unit_tok(how, cid, ch))
			obs = sorted(((ch, gid) for h, gid, ch in lst if h == 'o' and gid in obj), key=lambda t: (-rough(*t) * weight(oplace.get(t[1], (None, 0))[1]), t[1]))
			for ch, gid in obs[:2]:
				z, n = oplace.get(gid, (None, 0))
				objs_out.setdefault(gid, f'{obj[gid][0]}|{z if z is not None else ""}|{n}')
				toks.append(f'o{gid}' + (f':{ch:.3g}' if ch is not None else ''))
			if len(toks) < 5:
				for _, cid, _ in [t for t in lst if t[0] == 'v' and t[1] in cre][:2]:
					toks.append('v' + unit_tok('v', cid, 100).split(':')[0][1:])
			if not toks:
				continue
			if iid in items:
				kind, q, lvl, name, farm_src = items[iid]
			else:
				c = C.get(iid)
				kind = kind_of(c[0], c[1]) if c else kind_of(ci[1], ci[2])
				q, name, farm_src = ci[3], ci[0], []
				lv = [(cre[cid][1] + cre[cid][2]) / 2 for h, cid, _ in lst if h in 'us' and cid in cre]
				lvl = round(sorted(lv)[len(lv) // 2]) if lv else ci[4]
			items[iid] = (kind, q, lvl, name, farm_src, toks)

		# Forever's own farm foes join, and their goods say they drop from them
		for key, (k, g) in sorted(newer.items()):
			mobs[key] = (k, g)
			for iid, ch in g['drops'].items():
				if iid in items and len(items[iid][4]) < SOURCES:
					kind, q, lvl, name, farm_src, *more = items[iid]
					items[iid] = (kind, q, lvl, name, farm_src + [(key, ch)], *more)

	# every other way to get an item, for every item that is really in the game (farm_sources._extra):
	# Q<quest> a quest's reward, G<quest> a quest gives it, q<quest> wanted by a quest (its drops follow as
	# u/o), h<area>:% fished there, C<item>:% found inside that item, D<lo>-<hi> disenchanted from gear of
	# those item levels, E0 holiday mail, X<spell> made by that spell, R<rank> a PvP rank's reward, N0 gear
	# a new character starts with, Z0 no known way in the game's tables
	quests_out, places_out, spells_out = {}, {}, {}
	if CM:
		X = farm_sources.sources.extra
		if REC:
			stats.update(merge_rewards(REC, X, cre, obj))
		# made by a profession: what each recipe makes (the client's own tables), learned at the skill its
		# trainer or recipe asks (cMaNGOS); the recipe list for anything the client tables lack
		makes = {}
		asked = trainer_ranks.ranks()                  # what trainers in Forever ask, before the 2004 server's word
		need = X['craft_need']
		if REC:
			stats.update(new_waters(REC, X, citems, places_out))
			stats.update(new_boxes(REC, X, citems))
		taught = {}                                    # the skill a recipe asked for, read off it in the live game
		for v in (REC.raw['recipes'].values() if REC else ()):
			for it in forever_recorded.seq(v.get(3) or {}):
				if v.get(4):
					taught[it] = v[4]
		def put_make(spell, skill, it, lv):
			if skill in SKILL_IDS and (it not in makes or lv < makes[it][1]):
				makes[it] = (skill, lv)
		for path in (('questdb', 'client', 'tables.json'), ('questdb', 'data', 'recipes.json')):
			try:
				with open(os.path.join(ROOT, *path), encoding='utf-8') as fh:
					rec = json.load(fh)
			except OSError:
				continue
			rec = rec.get('recipes', rec)
			for sid, r in rec.items():
				if r.get('removed') or not r.get('makes'):
					continue
				sp = int(sid) if str(sid).isdigit() else 0
				lv = asked.get(str(sid)) or need.get(sp) or int(r.get('learned_at') or 1)
				if lv <= 1 and (r.get('colours') or {}).get('yellow', 0) >= 60:
					lv = 0                        # the client says 1 for a recipe it does not say more about
				for mk in r['makes']:
					if mk[0] not in makes:
						put_make(sp, r.get('skill'), mk[0], taught.get(mk[0]) or lv)
		for it, by_prof in (REC.raw['crafts'].items() if REC else ()):      # recorded recipes only Forever has
			for prof, v in by_prof.items():
				if prof in SKILL_NAMES and it not in makes:
					makes[it] = (SKILL_NAMES[prof], taught.get(it) or int(v.get(2) or 0))      # 0: the skill is not known
		farm_sources.sources.makes = makes

		def giver_tok(q):
			t, lvl, zs, gv = X['quests'][q]
			gid = ''
			for kind, e in gv:
				if kind == 'n' and e in cre:
					unit_tok('v', e, 100)           # puts the giver in units, so its place is known
					gid = f'n{e}'
					break
				if kind == 'o' and e in obj:
					z, n = oplace.get(e, (None, 0))
					objs_out.setdefault(e, f'{obj[e][0]}|{z if z is not None else ""}|{n}')
					gid = f'o{e}'
					break
			quests_out.setdefault(q, f'{t}|{lvl}|{gid}')
			return q

		def fish_tok(area, ch):
			if area < 0:                        # one of Forever's own zones (new_waters)
				return f'h{-area}:{ch:.3g}'
			if area not in places_out:
				m = a2m.get(area)
				places_out[area] = f'{zone_name.get(area, "")}|{m or ""}'
			return f'h{area}:{ch:.3g}'

		def extra_toks(iid, have):
			toks = []
			for q in X['reward'].get(iid, [])[:3]:
				if q in X['quests']:
					toks.append(f'Q{giver_tok(q)}')
			for q in X['given'].get(iid, [])[:2]:
				if q in X['quests']:
					toks.append(f'G{giver_tok(q)}')
			ci = citems.get(iid)
			if ci and ci[1] == 12 or not have:
				qd = sorted(X['qdrop'].get(iid, []), key=lambda t: -t[2])
				if qd or ci and ci[1] == 12:
					for q in X['needed'].get(iid, [])[:2]:
						if q in X['quests']:
							toks.append(f'q{giver_tok(q)}')
				for how, e, ch in qd[:3]:
					if how == 'u' and e in cre:
						toks.append(unit_tok('u', e, ch))
					elif how == 'o' and e in obj:
						z, n = oplace.get(e, (None, 0))
						objs_out.setdefault(e, f'{obj[e][0]}|{z if z is not None else ""}|{n}')
						toks.append(f'o{e}:{ch:.3g}')
			for area, ch in sorted(X['fish'].get(iid, []), key=lambda t: -t[1])[:3]:
				toks.append(fish_tok(area, ch))
			for box, ch in sorted(X['inside'].get(iid, []), key=lambda t: -t[1])[:3]:
				if box in citems:
					toks.append(f'C{box}:{ch:.3g}')
			if iid in X['disenchant']:
				lo, hi = X['disenchant'][iid]
				toks.append(f'D{lo}-{hi}')
			if iid in X['mail'] and not toks:
				toks.append('E0')
			if iid in X['honor']:
				toks.append(f'R{X["honor"][iid]}')
			if iid not in makes and iid in X['spell'] and not have and not toks:
				sid, sn = X['spell'][iid]
				spells_out[sid] = sn
				toks.append(f'X{sid}')
			return toks

		for iid in list(items):
			kind, q, lvl, name, farm_src, *more = items[iid]
			toks = more[0] if more else []
			add = extra_toks(iid, bool(toks or farm_src))
			items[iid] = (kind, q, lvl, name, farm_src, toks + add)
		# what nothing above places: where AllTheThings files it (farm_att.py). No chance is known, none is shown.
		ATT = farm_att.read(os.path.join(SRC, 'att-items', 'Categories'))
		def shipped(name):
			with open(os.path.join(ROOT, 'questdb', 'data', name + '.json'), encoding='utf-8') as fh:
				d = json.load(fh)
			return d.get(name, d)
		NPCS, OBJS, QUESTS = shipped('npcs'), shipped('objects'), shipped('quests')
		INSIDE = shipped('dungeons')['names']          # who stands in a dungeon: players' combat logs have the name (EG Link)
		# names for who ATT names only by number: forever-db's creature, object and quest tables
		FDB = read_foreverdb.read(os.path.join(SRC, 'foreverdb'), {'npc', 'obj'})
		taint.apply(FDB, os.path.join(SRC, 'questiedb'))      # no Wowhead-derived rows, as in build.py

		def att_unit(how, cid, place):
			if cid not in cre:
				who = who_is(cid, NPCS, FDB['npc'], INSIDE)
				if not who:
					return None
				cre[cid] = who
			if place and uplace.get(cid, (None, 0))[0] is None:
				uplace[cid] = (place, 0)
			return unit_tok(how, cid, None)

		def att_toks(iid):
			toks, places, quests, foes = [], [], 0, 0
			order = ('reward', 'drop', 'sold', 'object', 'wants', 'zone', 'starter')
			for kind, ident, place in sorted(ATT.get(iid, []), key=lambda t: (order.index(t[0]), t[1])):
				if kind in ('reward', 'wants'):
					if ident not in X['quests']:
						q = QUESTS.get(str(ident))
						if q and q.get('name'):
							X['quests'][ident] = (q['name'], int(q.get('level') or q.get('min_level') or 0), [], [])
					if ident in X['quests'] and quests < 2:
						tok = ('Q' if kind == 'reward' else 'q') + str(giver_tok(ident))
						if tok not in toks and 'Q' + tok[1:] not in toks:
							toks.append(tok)
							quests += 1
					continue
				tok = None
				if kind in ('drop', 'sold') and foes < 3:
					tok = att_unit('u' if kind == 'drop' else 'v', ident, place)
					foes += bool(tok)
				elif kind == 'object':
					name = obj[ident][0] if ident in obj else (OBJS.get(str(ident)) or {}).get('name') or (FDB['obj'].get(ident) or [None])[0]
					if name:
						z, n = oplace.get(ident, (place, 0))
						objs_out.setdefault(ident, f'{name}|{z if z is not None else ""}|{n}')
						tok = f'o{ident}'
				elif kind == 'starter':
					tok = 'N0'
				if tok:
					if tok not in toks:
						toks.append(tok)
				elif place and place not in places:
					places.append(place)          # who or what is not named: where, then
			if not any(t[0] in 'uvo' for t in toks):
				for place in places[:2]:
					key = att_places.setdefault(place, 1000000 + len(att_places))
					places_out[key] = f'|{place}' if isinstance(place, int) else f'{place}|'
					toks.append(f'I{key}')
			return toks
		att_places = {}
		for iid, ci in citems.items():
			if iid in items or ci[0] and NOT_IN_GAME.search(ci[0]):
				continue
			toks = extra_toks(iid, False)
			if iid not in makes and (not toks or toks[0][0] == 'X') and X['item_level'].get(iid, 99) <= 2 and STARTER.match(ci[0]):
				toks = ['N0']                     # what a new character starts with
			elif not toks and iid not in makes:
				if CLASS_BOOK.match(ci[0]):
					continue                      # class books the trainers replaced: never in the game you play
				toks = att_toks(iid)
				stats['placed by AllTheThings' if toks else 'no known source'] += 1
				toks = toks or ['Z0']
			c = C.get(iid)
			kind = kind_of(c[0], c[1]) if c else kind_of(ci[1], ci[2])
			lvl = ci[4]
			if not lvl:
				ql = [X['quests'][int(t[1:])][1] for t in toks if t[0] in 'QGq' and int(t[1:]) in X['quests']]
				lvl = max(0, min(ql)) if ql else 0
			items[iid] = (kind, ci[3], lvl, ci[0], [], toks)

	# where each source stands, for the map button: [map] = "ref:pts|..." (ref n<foe>, o<object>, f<farm foe>),
	# 4 characters a point as NakisEmber_Spawns writes them, at most SPOTS_MAX a source, spread evenly
	spots = {}
	def put(ref, m, pts):
		pts = list(dict.fromkeys((round(x, 1), round(y, 1)) for x, y in pts if 0 <= x <= 100 and 0 <= y <= 100))
		if not pts:
			return
		if len(pts) > SPOTS_MAX:
			step = len(pts) / SPOTS_MAX
			pts = [pts[int(i * step)] for i in range(SPOTS_MAX)]
		spots.setdefault(m, []).append(ref + ':' + ''.join(enc(x) + enc(y) for x, y in pts))
	def stands(uid, m):
		"""where one stands in a zone: the data's spawns, else where players saw it"""
		got = [(x, y) for a, x, y in U[uid][4] if a2m.get(a) == m] if uid in U else []
		if not got and REC and uid in REC.npcs:
			got = REC.npcs[uid][1].get(m, [])
		return got
	if CM:
		for cid in sorted(units_out):
			z = uplace.get(cid, (None, 0))[0]
			if isinstance(z, int) and cid in U:
				put(f'n{cid}', z, stands(cid, z))
		for gid in sorted(objs_out):
			z = oplace.get(gid, (None, 0))[0]
			if isinstance(z, int):
				put(f'o{gid}', z, [(x, y) for a, x, y in OB.get(gid, []) if a2m.get(a) == z])
	for key in sorted(mobs):
		(name, m), g = mobs[key]
		put(f'f{key}', m, [t for uid, _ in g['ids'] for t in stands(uid, m)])

	# made by a profession (the recipe list, questdb/data/recipes.json): M<skill>:<skill level>
	made = {}
	try:
		with open(os.path.join(ROOT, 'questdb', 'data', 'recipes.json'), encoding='utf-8') as fh:
			for r in json.load(fh).values():
				if r.get('name') and r.get('skill') in SKILL_IDS and not r.get('removed'):
					k = r['name'].lower()
					if r['skill'] == 186 and k.startswith('smelt '):
						k = k[6:] + ' bar'
					lv = int(r.get('learned_at') or 1)
					if lv <= 1 and (r.get('colours') or {}).get('yellow', 0) >= 60:
						continue
					if k not in made or lv < made[k][1]:
						made[k] = (r['skill'], lv)
	except OSError:
		pass

	GAME_NAMES = client_item_names.read()
	for iid in sorted(items):
		kind, q, lvl, name, src, *more = items[iid]
		mk = getattr(farm_sources.sources, 'makes', {}).get(iid) or made.get(name.lower())
		s = ','.join([f'F{k}:{ch:g}' for k, ch in src] + (more[0] if more else []) + ([f'M{mk[0]}:{mk[1]}'] if mk else []))
		name = GAME_NAMES.get(str(iid), name)                 # what the game calls it today, not the old world
		lines.append(f'\t[{iid}] = {lua_str(f"{kind}|{q}|{lvl}|{name}|{s}")},')
	# grey loot: what it brings a kill at a vendor, by the same loot tables (never listed item by item)
	grey_of = collections.defaultdict(list)          # unit -> [(copper a kill)]
	if CM:
		for (iid, uid), ch in cm_u.items():
			c = C.get(iid)
			if c and c[0] != 12 and c[2] == 0 and c[4] > 0:
				grey_of[uid].append(ch * c[4] / 100)

	def tail(g):
		"""G<copper a kill in grey loot>, R<seconds to come back> when not the usual 300"""
		out = []
		grey = round(sum(sum(grey_of.get(uid, ())) * n for uid, n in g['ids']) / g['n'])
		if grey:
			out.append(f'G{grey}')
		times = sorted(t for uid, _ in g['ids'] for a, t in RESPAWN.get(uid, ()) if a2m.get(a) == g['zone'] and t > 0)
		if not times:
			times = sorted(t for uid, _ in g['ids'] for _, t in RESPAWN.get(uid, ()) if t > 0)
		if times and times[len(times) // 2] != 300:
			out.append(f'R{times[len(times) // 2]}')
		bodies = sum(REC.bodies('u', uid) for uid, _ in g['ids']) if REC else 0
		if bodies:
			out.append(f'B{bodies}')                  # Forever bodies behind its chances
		if g.get('seen'):
			out.append('S1')                          # only players have seen it: how many is not known
		return out

	lines += ['}, sell = {'] + sell_lines(items, C)
	lines.append('}, units = {')
	for cid in sorted(units_out):
		lines.append(f'\t[{cid}] = {lua_str(units_out[cid])},')
	lines.append('}, objects = {')
	for gid in sorted(objs_out):
		lines.append(f'\t[{gid}] = {lua_str(objs_out[gid])},')
	lines.append('}, foes = {')
	for key in sorted(mobs):
		(name, m), g = mobs[key]
		s = ','.join([f'{i}:{ch:g}' for i, ch in sorted(g['drops'].items(), key=lambda t: (-t[1], t[0]))] + tail(g))
		lines.append(f'\t[{key}] = {lua_str(f"{name}|{m}|{g["n"]}|{g["lo"]}|{g["hi"]}|{s}")},')
	lines.append('}, quests = {')
	for q in sorted(quests_out):
		lines.append(f'\t[{q}] = {lua_str(quests_out[q])},')
	lines.append('}, places = {')
	places_out = {abs(a): v for a, v in places_out.items()}
	for a in sorted(places_out):
		lines.append(f'\t[{a}] = {lua_str(places_out[a])},')
	lines.append('}, spells = {')
	for sid in sorted(spells_out):
		lines.append(f'\t[{sid}] = {lua_str(spells_out[sid])},')
	lines.append('}, spots = {')
	for m in sorted(spots):
		lines.append(f'\t[{m}] = {lua_str("|".join(spots[m]))},')
	lines.append('} }')
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('\n'.join(lines) + '\n')

	# the light part keeps the prices you see of these (Farm.lua): written there, for it never reads this file by itself
	goods = sorted({i for _, g in mobs.values() for i, ch in g['drops'].items() if ch >= MIN_CHANCE})
	with open(FARM, encoding='utf-8', newline='') as fh:
		farm_lua = fh.read()
	new, n = re.subn(r'(?m)^F\.FOE_GOODS = "[\d,]*"', 'F.FOE_GOODS = ",' + ','.join(map(str, goods)) + ',"', farm_lua)
	if n != 1:
		raise SystemExit('Farm.lua: no F.FOE_GOODS line to write')
	with open(FARM, 'w', encoding='utf-8', newline='') as fh:
		fh.write(new)

	os.makedirs(os.path.dirname(REPORT), exist_ok=True)
	kinds = {}
	for v in items.values():
		kinds[v[0]] = kinds.get(v[0], 0) + 1
	with open(REPORT, 'w', encoding='utf-8') as fh:
		fh.write('# Farm drops\n\n')
		fh.write(f'{len(items)} items foes drop that you can sell ({", ".join(f"{n} {k}" for k, n in sorted(kinds.items()))}); '
			f'{sum(1 for v in items.values() if v[4])} of them drop from a foe that stands in numbers.\n')
		fh.write(f'{len(mobs)} farm foes (groups of {MIN_SPAWNS} or more in a zone, no elites or rares).\n')
	if CM and stats:
		print('live recordings:', dict(added), dict(stats))
	print(f'{len(items)} items, {len(mobs)} foes -> {os.path.relpath(OUT, ROOT)} ({os.path.getsize(OUT) // 1024} KB)')


if __name__ == '__main__':
	main()
