"""build_professions.py: skill-up plans for the crafting professions, 1 to 300, in small checkpoints.

  python route/build_professions.py            every profession below
  python route/build_professions.py alchemy    just one

Reads questdb/data/recipes.json (ATT recipes with client reagents and skill colours) and
LibForeverProfessions' professions.json (questdb/.sources/foreverdata, MIT: which recipes you
start with, what a trainer asks, who sells, drops or hands out each recipe). Writes
addon/NakisEmber_Trades/Prof_<Name>.lua plus route/out/prof-<name>.md to read.

How it plans: for each side it finds the cheapest whole line from 1 to 300: gathered materials
per expected skill point, plus what it costs you to get each recipe (known from the start: nothing;
a trainer: a little; a vendor's recipe: a short trip; a quest: a longer one). Recipes that only drop
or need reputation are never on the line, nor are once-a-day ones: a leveling plan can't promise them.
Steps are calm: about ten points or more each, a shorter one only where it saves a lot (CALM, SHORT).
A line never stops early: check() fails the build when a skill point has no step.
What you make on the way and need later (bolts, bars, blasting powder) counts as already paid for.

Each step also has alternates at run time: the addon learns which recipes you know from your trade
skill window and uses a known one instead of sending you to a trainer or a vendor for a new one.
"""
import re
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(ROOT, 'questdb', 'tools'))
import trainer_ranks  # noqa: E402  (the skill trainers really ask)
sys.path.insert(0, HERE)
import build_places  # noqa: E402  (where people stand, by the name of the place)
import crafts_in_place  # noqa: E402  (corrections by hand: questdb/corrections/craft-plans.json)

PROFS = {
	'alchemy': (171, 'Alchemy'),
	'blacksmithing': (164, 'Blacksmithing'),
	'leatherworking': (165, 'Leatherworking'),
	'tailoring': (197, 'Tailoring'),
	'engineering': (202, 'Engineering'),
	'enchanting': (333, 'Enchanting'),
	'cooking': (185, 'Cooking'),
	'firstaid': (129, 'First Aid'),
}
# Bought from a trade supplies vendor: cheap and always there.
VENDOR = {3371, 3372, 8925, 18256,                                   # vials
          2320, 2321, 4291, 8343, 14341,                             # thread
          2324, 2325, 2604, 2605, 4340, 4341, 4342, 6260, 10290,     # bleach and dyes
          2880, 3466, 3857,                                          # flux, coal
          4399, 4400, 10647, 10648,                                  # stocks, ink, parchment
          6217, 4470, 11291,                                         # copper rod, woods
          2678, 2692, 3713, 159, 1179, 4289, 2596, 1645,             # spices, water, milk, salt, drink
          247786, 2594, 2686, 2723, 2894, 4536, 6530, 17034, 17035, 17194, 17196, 17202,   # motes, drinks, seeds
          16583}
VENDOR_WEIGHT = 0.15
# Picked up while you quest: herbs, ore and stone, leather and hides, cloth, meat, dust from
# what you disenchant. Anything else (fish, rare drops) costs time away from the road.
HERBS = {765, 785, 2447, 2449, 2450, 2452, 2453, 3355, 3356, 3357, 3358, 3369, 3818, 3819, 3820, 3821,
         4625, 8153, 8831, 8836, 8838, 8839, 8845, 8846, 13463, 13464, 13465, 13466, 13467, 13468}
ORE = {2770, 2771, 2772, 2775, 2776, 3858, 7911, 10620, 2835, 2836, 2838, 7912, 12365,
       2840, 3576, 2841, 3575, 3859, 3860, 12359, 3577, 2842, 6037}
LEATHER = {2934, 783, 2318, 4232, 2319, 4235, 4234, 8169, 4304, 8171, 8170}
CLOTH = {2589, 2592, 4306, 4338, 14047, 14256}
MEAT = {769, 2672, 2673, 2674, 2675, 2677, 3173, 3685, 723, 1015, 729, 731, 3667, 3712, 3730,
        3731, 12037, 12184, 12202, 12203, 12204, 12205, 12206, 12207, 12208, 5465, 5466, 5467, 5468,
        5469, 5470, 5471, 5503, 5504, 2251, 1080, 1468, 3174, 4655, 6889, 12223}
DUST = {10940, 11083, 11137, 11176, 16204, 10938, 10939, 10998, 11082, 11134, 11135, 11174, 11175,
        16202, 16203, 10978, 11084, 11138, 11139, 11177, 11178, 14343, 14344}
GATHERED = HERBS | ORE | LEATHER | CLOTH | MEAT | DUST
UNKNOWN_WEIGHT = 4.0
# Dearer than something you pick up by the stack: shards, greater essences, elementals, gems, cured hides.
DEAR = {10939: 3, 11082: 3, 11135: 3, 11175: 3, 16203: 4, 10938: 1.5, 10998: 1.5, 11134: 1.5, 11174: 1.5, 16202: 2,
        10978: 5, 11084: 7, 11138: 5, 11139: 8, 11177: 5, 11178: 9, 14343: 6, 14344: 10, 20725: 60,
        13468: 60, 12360: 60, 14342: 40, 12363: 40, 
        2775: 5, 2776: 6, 7911: 7, 2842: 5, 3577: 6, 6037: 7,
        7909: 10, 7910: 14, 7077: 8, 7078: 14, 7076: 14, 7080: 14, 7082: 14, 12803: 14, 12808: 14,
        # found by higher foes and in higher zones: a step should not send you there before your time
        2592: 1.1, 4306: 1.25, 4338: 1.7, 14047: 2, 2836: 1.1, 3860: 1.6, 3858: 1.6, 12359: 2, 10620: 2, 7912: 1.6, 12365: 2,
        2841: 1.1, 3575: 1.3, 2772: 1.3, 4234: 1.3, 4304: 1.6, 8170: 2, 783: 2, 4232: 2.2, 4235: 2.5, 8169: 3, 8171: 4,
        2672: 1.2, 2673: 2.2, 11137: 1.4, 11176: 1.7, 16204: 2, 11083: 1.2,
        1210: 5, 1206: 7, 818: 4, 774: 3, 1529: 9, 1705: 7, 3864: 10, 5498: 5, 5500: 10, 7971: 14}
FISH = {6289, 6291, 6303, 6308, 6317, 6361, 6362, 6358, 6359, 8365, 4603, 13754, 13755, 13756, 13757, 13758, 13759, 13760,
        13888, 13889, 13893, 13422, 7974}
QUALITY = {0: 3.0, 1: 4.0, 2: 12.0, 3: 40.0, 4: 90.0}
# What getting a recipe is worth in gathered materials: a tie goes to the one you can have now.
# A dropped recipe is the last resort (the auction house has it, some days): only where nothing else is left.
GET = {'a': 0.0, 't': 3.0, 'v': 18.0, 'l': 30.0, 'q': 45.0, 'd': 150.0, 'w': 150.0}
# Sellers a plan can't send you to: a ghost only some can see, one deep inside a dungeon.
HIDDEN = {11278, 14371}
SWITCH = 1.5                                  # and a little for every change, so the line stays calm
CALM, SHORT = 10, 6.0                         # steps of about ten points or more, a short one only when it saves a lot
RANKS = [(1, 75, 'Apprentice', 0), (50, 150, 'Journeyman', 10), (125, 225, 'Expert', 20), (200, 300, 'Artisan', 35)]
SECOND = {185, 129}                           # Cooking, First Aid: no level asked until Artisan's quest
# The ranks no trainer teaches: a book from a vendor (b) or a quest (q). npcs by id, sides below.
ELSEWHERE = {
	185: [(225, 'b', 16072, [3955, 12033]), (300, 'q', 6610, [8125])],
	129: [(225, 'b', 16084, [2805, 13476]), (300, 'q', 0, [12939, 12920])],
}
CHUNK = 15
TOP = 300
LIB = os.path.join(ROOT, 'questdb', '.sources', 'foreverdata', 'professions.json')


def chance(c, s):
	if s < c['yellow']:
		return 1.0
	if s >= c['grey'] or c['grey'] <= c['yellow']:
		return 0.0
	return (c['grey'] - s) / (c['grey'] - c['yellow'])


def cooldown(name):
	return name.startswith('Transmute') or name == 'Mooncloth'


# The seven trades within a trade: their trainers teach only those who took that turn (1.12's own trainer lists)
TURNS = {14743: 2, 8126: 1, 7406: 2, 7944: 2, 7866: 3, 7867: 3, 7868: 4, 7869: 4, 7870: 5, 7871: 5, 11177: 6, 5164: 6, 7230: 6, 11178: 7, 7231: 7, 11146: 7, 7232: 7}
TOLD = {23489: ('s', 14743, 0), 22813: ('q', 5518, 0), 22815: ('q', 5518, 0)}          # taught by a person or a quest, with no recipe to hold: known by hand
WINDOWS, TEACHES, MET = build_places.seen_windows()          # what players saw in the windows of this version's own vendors and trainers
MANY = 8                    # more mobs than this and no one of them is the place to go


class World:
	"""Every recipe the game has now, with where it comes from, and the people who teach, sell and give them."""

	def __init__(self):
		with open(os.path.join(ROOT, 'questdb', 'data', 'recipes.json'), encoding='utf-8') as fh:
			ours = json.load(fh)
		trainer_ranks.apply(ours)
		with open(os.path.join(ROOT, 'questdb', 'client', 'trainer-ranks.json'), encoding='utf-8') as fh:
			seen = json.load(fh)['ranks']
		with open(LIB, encoding='utf-8') as fh:
			lib = json.load(fh)
		with open(os.path.join(ROOT, 'questdb', 'data', 'npcs.json'), encoding='utf-8') as fh:
			self.npcs = json.load(fh)
		self.lib = lib
		self.where = build_places.Where()
		self.prices = {int(k): v for k, v in lib['vendor_prices'].items()}
		self.quality = {int(k): v.get('quality') or 0 for k, v in lib['items'].items()}
		self.names = {}
		for r in ours.values():
			for i, n in (r.get('item_names') or {}).items():
				self.names[int(i)] = n
		for i, v in lib['items'].items():
			self.names.setdefault(int(i), v['name'])
		self.recipes = {}
		for p in lib['professions']:
			for q in p['recipes']:
				if q.get('grey') is None or not q.get('reagents'):
					continue
				o = ours.get(str(q['spell'])) or {}
				c = o.get('colours') or {}
				y, g = q['yellow'], q['grey']
				taught = 'trainer' in q or (o.get('trainer') and not o.get('client_only'))
				if q.get('auto'):
					at = 1
				elif str(q['spell']) in seen:
					at = o['learned_at']
				else:                          # the trainer's own window has the last word; else the later of the two
					at = max(q['skill'], o.get('learned_at') or 0)
				src = self.sources(q, o, taught)
				self.recipes[q['spell']] = {
					'id': q['spell'], 'skill': p['id'], 'name': q['name'], 'at': at, 'yellow': y, 'green': c.get('green') or (y + g) // 2,
					'grey': g, 'trainer': bool(taught), 'item': q.get('item') or 0, 'made': q.get('made') or 1,
					'reagents': [tuple(x) for x in q['reagents']], 'src': src, 'limited': bool(o.get('limited')),
					'recipe_item': q.get('recipe_item') or 0}
		self.halls, self.chests, self.factions, self.asked = {}, {}, {}, {}
		self.tables()
		self.window()
		with open(os.path.join(ROOT, 'questdb', '.sources', 'foreverdata', 'factions.json'), encoding='utf-8') as fh:
			known = {f['id']: f['name'] for f in json.load(fh)['factions'] if f.get('name')}
		for r in self.recipes.values():
			r['shown'] = self.widen(r, ours.get(str(r['id'])) or {})
			for k, i, _ in r['shown']:
				if k == 'r' and i in known:
					self.factions[i] = known[i]

	def tables(self):
		"""The second look: the quests and objects of our own database, and 1.12's own tables (cMaNGOS)"""
		for name in ('quests', 'objects'):
			with open(os.path.join(ROOT, 'questdb', 'data', name + '.json'), encoding='utf-8') as fh:
				setattr(self, 'our_' + name, json.load(fh))
		self.old, self.beasts, self.things = build_places.sources()[:3]
		D = build_places.DUMP
		self.stock = {(int(q['entry']), int(q['item'])): int(q['maxcount'] or 0) > 0 for q in D['npc_vendor']}
		learn = {r['Id']: {r['EffectTriggerSpell' + k] for k in '123' if r.get('Effect' + k) == '36'} for r in D['spell_template']}
		lists, self.teach = {}, {}
		for r in D['creature_template']:
			if r.get('TrainerTemplateId') not in (None, '0'):
				lists.setdefault(r['TrainerTemplateId'], set()).add(int(r['Entry']))
		for t, who in (('npc_trainer', lambda r: {int(r['entry'])}), ('npc_trainer_template', lambda r: lists.get(r['entry'], set()))):
			for r in D[t]:
				for x in learn.get(r['spell'], set()) | {r['spell']}:
					self.teach.setdefault(int(x), set()).update(who(r))

	def window(self):
		"""Who really teaches what. A trainer's window is the same for every trainer of one rank, so what the seen ones had tells
		how far up you have to go (r['tier']); a recipe only some of them have, or somebody outside our list of trainers, is said by name."""
		with open(os.path.join(ROOT, 'addon', 'NakisEmber', 'Data', 'ProfTrainers.lua'), encoding='utf-8') as fh:
			text = fh.read()
		caps, skill = {}, None
		for row in text.split('\n'):
			m = re.match(r'\t\[(\d+)\]', row)
			skill = int(m.group(1)) if m else skill
			m = re.match(r'\t\t\{ (\d+), "[^"]*", "\w", \d+, [\d.]+, [\d.]+, (\d+)', row)
			if m:
				caps.setdefault(skill, {})[int(m.group(1))] = int(m.group(2))
		self.when, _, _ = build_places.feasts()
		self.when.update(build_places.WHEN)
		for r in self.recipes.values():
			r['tier'] = 0
			if not any(k == 't' for k, _, _ in r['src']):
				continue
			mine, who = caps.get(r['skill'], {}), TEACHES.get(r['id'], {})
			seen = {n for n in mine if n in MET}
			named = set()
			if who:
				tier = min((mine[n] for n in who if n in mine), default=0)
				if not tier or any(n not in who for n in seen if mine[n] >= tier):
					named = {n for n in who if str(n) in self.npcs or str(n) in self.lib['npcs']}
				else:
					r['tier'] = tier
				turn = {TURNS.get(n) for n in named} - {None}
				if turn:                                   # (their brothers of the same turn teach the same)
					named |= {n for n, t in TURNS.items() if t in turn}
			elif len([n for n in seen if mine[n] >= min(x for x in (75, 150, 225, 300) if x >= min(r['at'], 300))]) >= 3:
				named = {n for n in self.teach.get(r['id'], ()) if n not in mine and self.where.of(n)}
				if not named:                              # three or more of that rank, and none had it: no trainer does
					r['src'] = [x for x in r['src'] if x[0] != 't'] or [('x', 0, 0)]
					r['trainer'] = False
			if named:
				cost = next((k[1] for k in r['src'] if k[0] == 't'), 0) or max(who.values(), default=0)
				r['named'] = (cost, sorted(named))
				if named <= set(TURNS):
					r['src'] = [x for x in r['src'] if x[0] != 't'] + [('s', n, 0) for n in sorted(named)]
					r['trainer'] = False

	def placed(self, i):
		row = person(self, i)
		return bool(row and (row.split('|')[4] or row.split('|')[7]))

	def widen(self, r, o):
		"""What the page shows: the plan's own sources, and whatever else AllTheThings (our recipes.json) and 1.12's tables know.
		The plans never lean on these. More kinds: s a trainer of one turn, i the bosses of these dungeons, c in a chest"""
		out = [x for x in r['src'] if x[0] not in 'xos']
		if r.get('named'):
			out = [('s', n, 0) for n in r['named'][1]] + [('p', r['named'][0], 0)] + [x for x in out if x[0] != 't']
		has = {(k, i) for k, i, _ in out}
		got = {k: [x.split(':')[1] for x in o.get('sources') or () if x.startswith(k + ':')] for k in ('npc', 'quest', 'object')}
		known = [i for i in got['npc'] if i in self.npcs or i in self.lib['npcs']]
		old = self.old.get(r['recipe_item'], []) if r['recipe_item'] else []
		sells = {i for how, i, _ in old if how == 'v'}
		drops = {i: c for how, i, c in old if how == 'u'}
		def seller(i):
			n = self.npcs.get(i) or {}
			return int(i) in sells or int(i) not in drops and n.get('faction') in ('A', 'H', 'AH') and not n.get('inside')
		out += [('v', int(i), 0) for i in known if seller(i) and ('v', int(i)) not in has]
		book = WINDOWS.get(r['recipe_item'], {}) if r['recipe_item'] else {}
		has = {i for k, i, _ in out if k == 'v'}
		out += [('v', i, 0) for i in sorted(set(book) | sells) if i not in has and str(i) in self.npcs]
		# whose window was seen without it has it no more (unless they only ever had a few: those run out)
		sure = {i for k, i, _ in r['src'] if k == 'v'} | set(book)
		stay = {i for k, i, _ in out if k == 'v' and (i not in MET or i in sure or self.stock.get((i, r['recipe_item'])))}
		if stay:
			out = [x for x in out if x[0] != 'v' or x[1] in stay]
		quests = [i for i in got['quest'] if i in self.our_quests and ('q', int(i)) not in has and 'vanilla_only' not in (self.our_quests[i].get('flags') or ())]
		for i in quests:
			out.append(('q', int(i), 0))
			rep = self.our_quests[i].get('min_rep')
			if rep and rep[1] > 0 and not any(k == 'r' for k, _, _ in out):
				out.append(('r', rep[0], rep[1]))
		mobs = [i for i in known if not seller(i)]
		if not any(k in 'dw' for k, _, _ in out) and not (drops and len(drops) > 40):
			if len(mobs) > MANY:
				halls = {}
				for i in mobs:
					inside = (self.npcs.get(i) or {}).get('inside')
					if inside:
						halls[inside] = halls.get(inside, 0) + 1
				if len(halls) > 1 and sum(halls.values()) > 0.6 * len(mobs):
					names = '/'.join(sorted(halls, key=lambda h: (-halls[h], h)))
					out.append(('i', self.halls.setdefault(names, len(self.halls) + 1), 0))
				else:
					out += [('d', int(i), drops.get(int(i), 0)) for i in mobs[:3]]
			else:
				out += [('d', int(i), drops.get(int(i), 0)) for i in sorted(mobs, key=lambda i: -drops.get(int(i), 0))[:3]]
		for i in got['object']:
			if i in self.our_objects:
				at = self.our_objects[i].get('pos') or ()
				self.chest(int(i), self.our_objects[i]['name'], at, None)
				out.append(('c', int(i), 0) if len(at) < 4 else ('w', 0, 0))
		for k, i, _ in r['src']:
			thing = self.lib['objects'].get(str(i)) or {}
			if k == 'o' and thing.get('name'):
				at = (self.our_objects.get(str(i)) or {}).get('pos') or ()
				self.chest(i, thing['name'], at, (self.lib['instances'].get(str(thing.get('instance'))) or {}).get('name'))
				out.append(('c', i, 0) if len(at) < 4 and (at or thing.get('instance')) else ('w', 0, 0))          # (a chest that turns up all over the world is no place)
		if any(k == 'c' for k, _, _ in out):                       # the box beside somebody is not that somebody's loot
			out = [x for x in out if x[0] != 'd' or x[2]]
		out = list(dict.fromkeys(out))
		sure = lambda: [x for x in out if x[0] not in 'rp']
		if not sure():
			# 1.12's own tables, for what nobody has written down in this version yet
			if r['id'] in TOLD:
				out.append(TOLD[r['id']])
			out += [('s', i, 0) for i in sorted(self.teach.get(r['id'], ())) if i in TURNS and str(i) in self.npcs]
			out += [('v', i, 0) for i in sorted(sells) if str(i) in self.npcs]
			best = sorted(((c, i) for i, c in drops.items() if c >= 0.5 and str(i) in self.npcs), reverse=True)
			if len(drops) <= 40 or best and len(best) <= MANY:
				out += [('d', i, round(c, 2)) for c, i in best[:3]]
			for how, i, c in old:
				if how == 'o' and c >= 20 and len(old) <= 12 and i in self.things:
					self.chest(i, self.things[i][0], (self.our_objects.get(str(i)) or {}).get('pos'), build_places.INST.get(('o', i)))
					out.append(('c', i, 0))
		out = [x for x in out if x[0] not in 'dvs' or self.placed(x[1])]          # (somebody who stands nowhere is no answer)
		# nobody can fight their own: beside mobs of one side goes one that everybody can
		beasts = [i for k, i, _ in out if k == 'd']
		if beasts and all(self.where.side(i) != 'B' for i in beasts):
			more = {int(i): drops.get(int(i), 0) for i in mobs}
			more.update({x[1]: (x[2] if len(x) > 2 else 0) or 0 for x in self.lib['recipe_items'].get(str(r['recipe_item'])) or () if x[0] == 'd'})
			more.update({i: c for i, c in drops.items() if str(i) in self.npcs})
			free = sorted(((c, -i) for i, c in more.items() if self.where.side(i) == 'B' and self.beasts.get(i, (0, 0, 0, 0))[3] not in (2, 4) and self.placed(i)), reverse=True)[:2]
			out += [('d', -i, round(c, 2)) for c, i in free] if len(drops) <= 40 else []          # (of hundreds, no two are worth naming)
			if len(drops) > 40 and not any(k == 'w' for k, _, _ in out):
				out.append(('w', 0, 0))
		if not sure() and drops:
			out.append(('w', 0, 0))
		if any(k == 'w' for k, _, _ in out) and len(drops) > 40:
			lv = sorted((self.beasts[i][1] + self.beasts[i][2]) // 2 for i in drops if i in self.beasts and not self.beasts[i][3])
			if len(lv) > 40:
				self.asked[r['id']] = (max(1, lv[len(lv) // 10]), min(60, lv[len(lv) * 9 // 10]))
				out = [(k, *self.asked[r['id']]) if k == 'w' else (k, i, m) for k, i, m in out]
		if not sure():
			out.append(('x', 0, 0))
		# only a few at a time, when that goes for everybody who sells it
		sell = [i for k, i, _ in out if k == 'v']
		if sell:
			r['few'] = all(book[i] if i in book else self.stock.get((i, r['recipe_item']), r['limited']) for i in sell)
		return out

	def chest(self, i, name, pos, inside):
		self.chests[i] = (name, pos and pos[0], inside or build_places.INST.get(('o', i)))

	def side(self, npc):
		if int(npc) in build_places.SIDES:
			return build_places.SIDES[int(npc)]
		return (self.npcs.get(str(npc)) or {}).get('faction') or 'AH'

	def sources(self, q, o, taught):
		"""[(kind, id, more)], the easiest first: a known from the start, t trainer (copper), v vendor, q quest,
		d dropped by (chance), o found in, x not known, w drops anywhere, r reputation (faction, standing)"""
		out = []
		if q.get('auto'):
			return [('a', 0, 0)]
		if taught:
			out.append(('t', q.get('trainer') or 0, 0))
		rows = self.lib['recipe_items'].get(str(q.get('recipe_item'))) or []
		rep = o.get('min_rep')
		if rep and rep[1] > 0:
			out.append(('r', rep[0], rep[1]))
		vend = [x[1] for x in rows if x[0] == 'v']
		out += [('v', i, 0) for i in vend]
		out += [('q', x[1], 0) for x in rows if x[0] == 'q']
		drops = sorted(((x[2] if len(x) > 2 and x[2] else 0, x[1]) for x in rows if x[0] == 'd'), reverse=True)
		out += [('d', i, c) for c, i in drops[:3]]
		out += [('o', x[1], x[2] if len(x) > 2 else 0) for x in rows if x[0] == 'o'][:1]
		if any(x[0] == 'w' for x in rows):
			out.append(('w', 0, 0))
		if not out:
			out.append(('x', 0, 0))            # nobody has seen where this one comes from yet
		return out

	def get(self, r, side):
		"""what this recipe costs `side` ("A" or "H") to have, or None when the line can't promise it"""
		if cooldown(r['name']) or any(k == 'r' for k, _, _ in r['src']):
			return None
		best = None
		for k, i, _ in r['src']:
			if k in 'at':
				w = GET[k]
			elif k == 'v' and side in self.side(i) and i not in HIDDEN and (self.lib['npcs'].get(str(i)) or {}).get('place'):
				w = GET['l' if r['limited'] else 'v']
			elif k == 'q' and (self.lib['quests'].get(str(i)) or {}).get('side') in (None, 1 if side == 'A' else 2):
				w = GET['q']
			elif k in 'dw':
				w = GET[k]
			else:
				continue
			best = w if best is None else min(best, w)
		return best


class Costs:
	"""What one of each item costs in gathering. Something made by a recipe of the same
	profession (Bolt of Linen Cloth, Coarse Blasting Powder) costs what its cheapest recipe costs, per item made."""

	def __init__(self, world, pool):
		self.world, self.made = world, {}
		for r in pool:
			if r['item']:
				self.made.setdefault(r['item'], []).append(r)
		self.memo, self.busy = {}, set()

	def item(self, i):
		if i in self.memo:
			return self.memo[i]
		if i in VENDOR:
			return VENDOR_WEIGHT
		if i in DEAR:
			return DEAR[i]
		if i in GATHERED:
			return 1.0
		if i in FISH:
			return 1.6
		w = QUALITY.get(self.world.quality.get(i), UNKNOWN_WEIGHT)
		if i in self.made and i not in self.busy:
			self.busy.add(i)
			w = min([w] + [self.recipe(r) / r['made'] for r in self.made[i]])
			self.busy.discard(i)
			if self.busy:
				return w                      # inside a loop: not the final word for this one
		self.memo[i] = w
		return w

	def recipe(self, r):
		return sum(n * self.item(i) for i, n in r['reagents'])


def pieces(a, z):
	"""how long each step of one recipe from a to z is: a new rank cuts it, because you train there"""
	at = [a] + [b for _, b, _, _ in RANKS if a < b < z] + [z]
	return [y - x for x, y in zip(at, at[1:])]


def line(pool, costs, get, credit):
	"""the cheapest calm way to have a recipe for every point from 1 to 300: [recipe id at skill 1, 2, ...]
	A step under CALM points pays SHORT for each point it lacks, so it stays only where it saves more than that."""
	per = {r['id']: max(costs.recipe(r) - credit.get(r['id'], 0), 0.05) for r in pool}
	sure = [r for r in pool if get[r['id']] < GET['d']]
	fine = [False] + [any(r['at'] <= s and chance(r, s) >= 0.25 for r in sure) for s in range(1, TOP)]
	pool = sorted(pool, key=lambda r: r['id'])
	best, back = [math.inf] * (TOP + 1), [None] * (TOP + 1)          # the least it costs to be at this skill, and the last recipe that got you there
	best[1] = 0.0
	for a in range(1, TOP):
		if best[a] == math.inf:
			return None, a
		for r in pool:
			if r['at'] > a:
				continue
			rare = get[r['id']] >= GET['d']
			cost, s = best[a] + get[r['id']] + SWITCH, a
			while s < TOP:
				p = chance(r, s)
				if p < 0.08 or (fine[s] and rare):
					break
				# a slow recipe costs your time as well, however cheap it is
				cost += per[r['id']] / p + 0.6 * (1 / p - 1)
				s += 1
				whole = cost + sum(SHORT * (CALM - n) for n in pieces(a, s) if n < CALM)
				if whole < best[s] - 1e-9:
					best[s], back[s] = whole, (r['id'], a)
	if back[TOP] is None:
		return None, TOP
	out, s = [], TOP
	while s > 1:
		rid, a = back[s]
		out = [rid] * (s - a) + out
		s = a
	return out, best[TOP]


def plan(world, pool, side):
	get = {r['id']: world.get(r, side) for r in pool}
	mine = [r for r in pool if get[r['id']] is not None]
	byid = {r['id']: r for r in mine}
	costs = Costs(world, mine)
	credit, keep = {}, None
	for _ in range(5):
		ids, total = line(mine, costs, get, credit)
		if ids is None:
			sys.exit(f'nothing to make at {total} on side {side}')
		# what this line makes and also needs later is paid for once
		made, need, later = {}, {}, {}
		for k, rid in enumerate(ids):
			r, n = byid[rid], 1 / chance(byid[rid], k + 1)
			for i, c in r['reagents']:
				need[i] = need.get(i, 0) + c * n
			if r['item']:
				made[r['item']] = made.get(r['item'], 0) + r['made'] * n
		cost = sum(max(0, n - made.get(i, 0)) * costs.item(i) for i, n in need.items())
		cost += sum(get[i] + SWITCH for i in set(ids))
		if keep is None or cost < keep[0] - 1e-6:
			keep = (cost, ids)
		for r in mine:
			if r['item'] in need:
				share = min(1.0, need[r['item']] / max(made.get(r['item'], 0), 1))
				later[r['id']] = 0.8 * share * r['made'] * costs.item(r['item'])
		if later == credit:
			break
		credit = later
	ids, caps = keep[1], {b for _, b, _, _ in RANKS}
	# a few last points of a recipe right after a new rank: start the next one there instead, when you can
	for cap in caps:
		n = 0
		while cap - 1 + n < len(ids) and ids[cap - 1 + n] == ids[cap - 2]:
			n += 1
		nxt = ids[cap - 1 + n] if 0 < n < 5 and cap - 1 + n < len(ids) else None
		if nxt and byid[nxt]['at'] <= cap:
			ids[cap - 1:cap - 1 + n] = [nxt] * n
	out, i = [], 0
	while i < len(ids):
		j = i + 1
		while j < len(ids) and ids[j] == ids[i] and j + 1 not in caps:
			j += 1
		r, run = byid[ids[i]], list(range(i + 1, j + 1))
		size = math.ceil(len(run) / math.ceil(len(run) / CHUNK))
		for k in range(0, len(run), size):
			part = run[k:k + size]
			n = math.ceil(sum(1 / chance(r, s) for s in part) - 1e-9)
			out.append({'from': part[0], 'to': part[-1] + 1, 'recipe': r, 'crafts': n,
			            'reagents': [(item, cnt * n) for item, cnt in r['reagents']]})
		i = j
	return out


def check(steps, who):
	at = 1
	for c in steps:
		assert c['from'] == at and c['recipe']['at'] <= at, (who, at, c['recipe']['name'])
		at = c['to']
	assert at == TOP, (who, at)


def lua_str(s):
	return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'


CAPITALS = {1453: 'Stormwind', 1454: 'Orgrimmar', 1455: 'Ironforge', 1456: 'Thunder Bluff', 1457: 'Darnassus', 1458: 'the Undercity'}


def person(world, i):
	"""N row of one npc: name, side, map, x, y, dungeon, the name of the place (area_grid.py)"""
	n, o = world.lib['npcs'].get(str(i)) or {}, world.npcs.get(str(i)) or {}
	name = n.get('name') or o.get('name') or (world.beasts.get(int(i)) or ('',))[0]
	if not name:
		return None
	at = world.where.of(i)                    # of a mob's many spots, the one where most of them stand
	pos = at and at[:3]
	if not pos and n.get('place'):
		m, x, y = n['place']
		pos = [m, round(x * 100, 1), round(y * 100, 1)]
	inn = (world.lib['instances'].get(str(n.get('instance'))) or {}).get('name') or ''
	inn = inn or world.where.dungeon(i)
	side = world.where.side(i)
	m, x, y = pos or ('', '', '')
	if not pos and not inn:
		inn = build_places.INST.get(('u', int(i))) or ''
		inn = '' if inn == 'an instance' else inn
	spot = '' if inn or not pos else world.where.phrase(m, x, y)
	return f"N|{i}|{name}|{side}|{m}|{x}|{y}|{inn}|{spot}|{world.when.get(int(i), '')}"


def build(key, world):
	skill, name = PROFS[key]
	pool = [r for r in world.recipes.values() if r['skill'] == skill]
	lines = {s: plan(world, pool, s) for s in 'AH'}
	for s in lines:
		check(lines[s], name + ' ' + s)
	same = [(c['from'], c['recipe']['id']) for c in lines['A']] == [(c['from'], c['recipe']['id']) for c in lines['H']]
	lua = ['-- Made by route/build_professions.py from questdb and LibForeverProfessions. Do not edit by hand.',
	       '-- One string, read by NR.prof.plan() only for a character with this profession. Lines:',
	       '--   R|from,to,rank name,level;...   V|vendor items item:copper   W|item=gathering weight (where not 1)',
	       '--   K|to|b book or q quest|its id|npcs who have it   (a rank no trainer teaches)',
	       '--   I|item=name   N|npc|name|side|map|x|y|dungeon|place|when   Q|quest|title|giver|level|side',
	       '--   C|spell|name|learned at|yellow|green|grey|makes|how many|recipe item|item:n,...|where from',
	       '--     where from: a from the start, t<copper>:<how far a trainer has to teach> trainer, p<copper> what the s ones ask, v<npc> vendor, l a vendor with few, q<quest>, d<npc>:<chance>, w<low>:<high> many mobs, s<npc>:<turn> a trainer of one turn, i<D> bosses of these dungeons, c<O> in a chest, x not known, r<faction>:<standing>',
	       '--   S|from|to|spell|crafts   (the planned line; A and H rows instead where the sides differ)',
	       *crafts_in_place.NEW_ROWS,
	       'local NR = _G.EmbertraceTradesHost', 'if not NR then return end', 'NR.profData = NR.profData or {}']
	items = sorted({i for r in pool for i, _ in r['reagents']})
	costs = Costs(world, [r for r in pool if world.get(r, 'A') is not None or world.get(r, 'H') is not None])
	odd = [(i, costs.item(i)) for i in items if i not in VENDOR and abs(costs.item(i) - 1) > 1e-9]
	rows = ['R|' + ';'.join(f'{a},{b},{t},{0 if skill in SECOND and b < 300 else lv}' for a, b, t, lv in RANKS),
	        'V|' + ','.join(f'{v}:{world.prices.get(v, 0)}' for v in sorted(VENDOR & set(items))),
	        'W|' + ';'.join(f'{i}={round(w, 1):g}' for i, w in odd)]
	npcs, quests = set(), {}
	for to, kind, ident, who in ELSEWHERE.get(skill, ()):
		rows.append(f"K|{to}|{kind}|{ident}|{','.join(map(str, who))}")
		npcs |= set(who)
	for i in items:
		rows.append(f'I|{i}={world.names.get(i, "item " + str(i))}')
	body, halls, chests = [], set(), set()
	for r in sorted(pool, key=lambda r: r['id']):
		src = []
		for k, i, m in r['shown']:
			if k == 't':
				src.append(f't{i or ""}' + (f':{r["tier"]}' if r['tier'] else ''))
			elif k == 'v':
				src.append(f'v{i}')
				npcs.add(i)
			elif k == 'q':
				src.append(f'q{i}')
				quests[i] = dict(world.lib['quests'].get(str(i)) or {})
				own = world.our_quests.get(str(i))
				if own:
					quests[i].setdefault('title', own['name'])
					quests[i].setdefault('level', own.get('level') or '')
					quests[i].setdefault('side', {'A': 1, 'H': 2}.get(own.get('faction')))
					quests[i]['feast'] = 'event' in (own.get('flags') or ())
					who = [x[4:] for x in own.get('start') or () if x.startswith('npc:')]
					if who and not quests[i].get('giver'):
						quests[i]['giver'] = 'n' + who[0]
					thing = next((x[7:] for x in own.get('start') or () if x.startswith('object:') and x[7:] in world.our_objects), None)
					if thing and str(quests[i].get('giver') or '')[:1] != 'n':          # a chalice, a present under a tree
						at = own.get('start_pos') or world.our_objects[thing].get('pos') or []
						zones = list(dict.fromkeys(p[0] for p in at))
						both = len(zones) == 2 and all(1453 <= z <= 1458 for z in zones)          # (one for each side, in its own capital)
						world.chest(int(thing), world.our_objects[thing]['name'], at, ' or '.join(CAPITALS[z] for z in zones) if both else None)
						quests[i]['giver'] = 'o' + thing
						chests.add(int(thing))
			elif k == 'd':
				src.append(f'd{i}:{m:g}')
				npcs.add(i)
			elif k == 'r':
				src.append(f'r{i}:{m}')
			elif k == 's':
				src.append(f's{i}:{TURNS.get(i, 0)}')
				npcs.add(i)
			elif k == 'p':
				src += [f'p{i}'] if i else []
			elif k == 'i':
				src.append(f'i{i}')
				halls.add(i)
			elif k == 'c':
				src.append(f'c{i}')
				chests.add(i)
			elif k == 'w' and i:
				src.append(f'w{i}:{m}')
			else:
				src.append(k)
		if r.get('few'):
			src.append('l')
		reag = ','.join(f'{i}:{n}' for i, n in r['reagents'])
		body.append(f"C|{r['id']}|{r['name']}|{r['at']}|{r['yellow']}|{r['green']}|{r['grey']}|{r['item']}|{r['made']}|{r['recipe_item']}|{reag}|{';'.join(src)}")
	for i, q in sorted(quests.items()):
		g = str(q.get('giver') or '')
		if g[:1] == 'n':
			npcs.add(int(g[1:]))
		rows.append(f"Q|{i}|{q.get('title', '')}|{g[1:] if g[:1] == 'n' else g if g[:1] == 'o' else ''}|{q.get('level', '')}|{ {1: 'A', 2: 'H'}.get(q.get('side'), 'B')}" + ('|feast' if q.get('feast') else '|'))
	rows += [f'D|{i}|{names}' for names, i in sorted(world.halls.items(), key=lambda v: v[1]) if i in halls]
	rows += [f'F|{i}|{name}' for i, name in sorted(world.factions.items()) if any(('r', i) == x[:2] for r in pool for x in r['shown'])]
	for i in sorted(chests):
		what, pos, inside = world.chests[i]
		m, x, y = pos or ('', '', '')
		rows.append(f"O|{i}|{what}|B|{m}|{x}|{y}|{inside or ''}|{world.where.phrase(m, x, y) if pos and not inside else ''}")
	missing = []
	for i in sorted(npcs):
		row = person(world, i)
		if row:
			rows.append(row)
		else:
			missing.append(i)
	rows += body
	for s in ('S',) if same else 'AH':
		for c in lines['A' if s == 'S' else s]:
			rows.append(f"{s}|{c['from']}|{c['to']}|{c['recipe']['id']}|{c['crafts']}")
	text = crafts_in_place.correct(skill, '\n'.join(rows))
	rows = text.split('\n')
	want = {'I': 1, 'C': 11, 'S': 4, 'A': 4, 'H': 4, 'N': 9, 'O': 8, 'D': 2, 'F': 3, 'Q': 6, 'K': 4, 'T': 5, 'M': 2}
	for row in rows[3:]:
		assert row.count('|') == want[row[0]] and ']==]' not in row, row
	lua.append(f'NR.profData[{skill}] = [==[\n{text}\n]==]')
	lua += crafts_in_place.notes(skill, text).splitlines()
	os.makedirs(os.path.join(HERE, 'out'), exist_ok=True)
	with open(os.path.join(HERE, 'out', f'prof-{key}.md'), 'w', encoding='utf-8', newline='\n') as fh:
		fh.write(crafts_in_place.page(key, text))
	fname = 'Prof_' + name.replace(' ', '') + '.lua'
	with open(os.path.join(ROOT, 'addon', 'NakisEmber_Trades', fname), 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('\n'.join(lua) + '\n')
	print(f'{name}: {len(pool)} recipes, {len(lines["A"])}/{len(lines["H"])} steps to {TOP}, one line for both: {same}, {len(text) // 1024} KB, people without a name: {missing}')
	return lines


def main():
	keys = sys.argv[1:] or list(PROFS)
	for key in keys:
		if key not in PROFS:
			sys.exit(__doc__)
	world = World()
	os.makedirs(os.path.join(ROOT, 'addon', 'NakisEmber_Trades'), exist_ok=True)
	for key in keys:
		build(key, world)


if __name__ == '__main__':
	main()
