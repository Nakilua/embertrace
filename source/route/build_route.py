"""build_route.py: draft a zone's leveling route from questdb, and write it for the addon.

  python route/build_route.py durotar

Reads questdb/data (run questdb/tools/build.py first). Writes
  route/out/<zone>-<race>.md                 the route in plain words, to read and argue with
  addon/NakisEmber_Routes/Route_<Zone>.lua      the same route as data the addon loads

What it does: picks the zone's quests a character of that race can take, turns each into
tasks (accept, each objective, turn in), and orders the tasks by walking to the nearest
one that is allowed yet (prerequisite done, level high enough, quest accepted). It is
planned from data alone, and route/qa.py and route/flow.py check it. Anything it had to
guess is marked `guess` in both outputs, and the route file says so on its first lines.

Hand fixes in route/fixes/<zone>.json (see its README) are applied on every build and win
over the data: drop or add quests, hold a pickup back, change a step, add a note.

A zone named in route/keep.json is not planned again: its route file stays as it is, because a
fresh plan tested worse there (python route/build_route.py <zone> --replan plans it anyway).

Never adds gathering-node waypoints: steps are quests, town stops and counters only.
"""
import json
import math
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'questdb', 'tools'))
import made  # noqa: E402
import pace as pacing  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
DATA = os.path.join(ROOT, 'questdb', 'data')

ZONES = {
	'durotar': {
		'map': 1411, 'name': 'Durotar', 'faction': 'H', 'max_level': 14,
		'nest': {'at': [43.5, 62.5], 'radius': 12.0},  # Valley of Trials: finish it before leaving
		'starts': {'orc': {'race': 2, 'pos': [1411, 43.3, 68.6]}, 'troll': {'race': 8, 'pos': [1411, 43.3, 68.6]}},
	},
	'tirisfal': {
		'map': 1420, 'name': 'Tirisfal Glades', 'faction': 'H', 'max_level': 14,
		'nest': {'at': [31.5, 66.0], 'radius': 9.0},   # Deathknell
		'starts': {'scourge': {'race': 5, 'pos': [1420, 30.2, 71.6]}},
	},
	'mulgore': {
		'map': 1412, 'name': 'Mulgore', 'faction': 'H', 'max_level': 14,
		'nest': {'at': [44.5, 77.0], 'radius': 10.0},   # Camp Narache
		'starts': {'tauren': {'race': 6, 'pos': [1412, 44.2, 76.1]}},
	},
	# Forever's new starting isle: both factions; Skyborne's race id is not known yet
	'zephras': {'map': 2521, 'name': 'Zephras Isle', 'faction': 'H', 'max_level': 14,
	            'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	# Horde zones from the teens to the 30s
	'barrens': {'map': 1413, 'name': 'The Barrens', 'faction': 'H', 'min_level': 10, 'start_level': 12, 'max_level': 26,
	            'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	'silverpine': {'map': 1421, 'name': 'Silverpine Forest', 'faction': 'H', 'min_level': 9, 'start_level': 11, 'max_level': 22,
	               'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	'stonetalon': {'map': 1442, 'name': 'Stonetalon Mountains', 'faction': 'H', 'min_level': 15, 'start_level': 18, 'max_level': 29,
	               'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	'ashenvale': {'map': 1440, 'name': 'Ashenvale', 'faction': 'H', 'min_level': 18, 'start_level': 20, 'max_level': 32,
	              'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	# Forever's new zones
	'riverglades': {'map': 2548, 'name': 'Riverglades', 'faction': 'H', 'min_level': 33, 'start_level': 36, 'max_level': 46,
	                'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	'shendralas': {'map': 2652, 'name': "Shen'dralas", 'faction': 'H', 'min_level': 33, 'start_level': 40, 'max_level': 50,
	               'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	'hyjal': {'map': 2482, 'name': 'Mount Hyjal', 'faction': 'H', 'min_level': 50, 'start_level': 55, 'max_level': 60,
	          'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	# Horde zones along the road from the 30s: the start is the busiest Horde quest hub
	'stranglethorn': {'map': 1434, 'name': 'Stranglethorn Vale', 'faction': 'H', 'min_level': 28, 'start_level': 30, 'max_level': 45,
	                  'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	'thousandneedles': {'map': 1441, 'name': 'Thousand Needles', 'faction': 'H', 'min_level': 24, 'start_level': 26, 'max_level': 38,
	                    'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	'arathi': {'map': 1417, 'name': 'Arathi Highlands', 'faction': 'H', 'min_level': 28, 'start_level': 30, 'max_level': 42,
	           'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	'hillsbrad': {'map': 1424, 'name': 'Hillsbrad Foothills', 'faction': 'H', 'min_level': 20, 'start_level': 22, 'max_level': 36,
	              'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	'dustwallow': {'map': 1445, 'name': 'Dustwallow Marsh', 'faction': 'H', 'min_level': 33, 'start_level': 35, 'max_level': 45,
	               'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	'badlands': {'map': 1418, 'name': 'Badlands', 'faction': 'H', 'min_level': 33, 'start_level': 35, 'max_level': 45,
	             'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	'swampofsorrows': {'map': 1435, 'name': 'Swamp of Sorrows', 'faction': 'H', 'min_level': 33, 'start_level': 35, 'max_level': 45,
	                   'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	# 45 to 60: the zones after the 40s, in about the order a Horde character reaches them
	'feralas': {'map': 1444, 'name': 'Feralas', 'faction': 'H', 'min_level': 40, 'start_level': 42, 'max_level': 52,
	            'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	'tanaris': {'map': 1446, 'name': 'Tanaris', 'faction': 'H', 'min_level': 40, 'start_level': 43, 'max_level': 54,
	            'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	'hinterlands': {'map': 1425, 'name': 'The Hinterlands', 'faction': 'H', 'min_level': 40, 'start_level': 43, 'max_level': 55,
	                'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	'searinggorge': {'map': 1427, 'name': 'Searing Gorge', 'faction': 'H', 'min_level': 43, 'start_level': 45, 'max_level': 54,
	                 'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	'ungoro': {'map': 1449, 'name': "Un'Goro Crater", 'faction': 'H', 'min_level': 48, 'start_level': 50, 'max_level': 57,
	           'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	'azshara': {'map': 1447, 'name': 'Azshara', 'faction': 'H', 'min_level': 45, 'start_level': 47, 'max_level': 60,
	            'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	'felwood': {'map': 1448, 'name': 'Felwood', 'faction': 'H', 'min_level': 46, 'start_level': 48, 'max_level': 58,
	            'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	'burningsteppes': {'map': 1428, 'name': 'Burning Steppes', 'faction': 'H', 'min_level': 48, 'start_level': 50, 'max_level': 60,
	                   'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	'westernplaguelands': {'map': 1422, 'name': 'Western Plaguelands', 'faction': 'H', 'min_level': 48, 'start_level': 51, 'max_level': 60,
	                       # The Horde hub, the Bulwark, sits on Tirisfal's map at its gate into the zone
	                       'hubs': [{'map': 1420, 'at': [83.0, 70.0], 'radius': 5.0, 'as': [27.0, 57.0]}],
	                       'starts': {'horde': {'race': None, 'pos': [1420, 83.0, 69.0]}}},
	'easternplaguelands': {'map': 1423, 'name': 'Eastern Plaguelands', 'faction': 'H', 'min_level': 52, 'start_level': 54, 'max_level': 60,
	                       'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	'winterspring': {'map': 1452, 'name': 'Winterspring', 'faction': 'H', 'min_level': 50, 'start_level': 53, 'max_level': 60,
	                 'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	'silithus': {'map': 1451, 'name': 'Silithus', 'faction': 'H', 'min_level': 53, 'start_level': 55, 'max_level': 60,
	             'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	'desolace': {
		'map': 1443, 'name': 'Desolace', 'faction': 'H', 'min_level': 28, 'start_level': 30, 'max_level': 40,
		'starts': {'horde': {'race': None, 'pos': [1443, 56.2, 59.6]}},   # Ghost Walker Post
	},
	# Horde and Alliance both quest here, and nobody had a route yet
	'alterac': {'map': 1416, 'name': 'Alterac Mountains', 'faction': 'H', 'min_level': 28, 'start_level': 32, 'max_level': 44,
	            'starts': {'horde': {'race': None, 'pos': 'auto'}}},
	'blastedlands': {'map': 1419, 'name': 'Blasted Lands', 'faction': 'H', 'min_level': 44, 'start_level': 46, 'max_level': 60,
	                 'starts': {'horde': {'race': None, 'pos': 'auto'}}},

	# ---- Alliance. Its own starting zones and the zones only it quests in ----
	'elwynn': {
		'map': 1429, 'name': 'Elwynn Forest', 'faction': 'A', 'max_level': 14,
		'nest': {'at': [49.0, 37.0], 'radius': 11.0},   # Northshire Valley
		'starts': {'human': {'race': 1, 'pos': [1429, 48.2, 42.9]}},
	},
	'dunmorogh': {
		'map': 1426, 'name': 'Dun Morogh', 'faction': 'A', 'max_level': 14,
		'nest': {'at': [28.0, 72.0], 'radius': 9.0},    # Coldridge Valley
		'starts': {'dwarf': {'race': 3, 'pos': [1426, 29.9, 71.2]}, 'gnome': {'race': 7, 'pos': [1426, 29.9, 71.2]}},
	},
	'teldrassil': {
		'map': 1438, 'name': 'Teldrassil', 'faction': 'A', 'max_level': 14,
		'nest': {'at': [58.5, 40.0], 'radius': 10.0},   # Shadowglen
		'starts': {'nightelf': {'race': 4, 'pos': [1438, 58.7, 44.3]}},
	},
	'westfall': {'map': 1436, 'name': 'Westfall', 'faction': 'A', 'min_level': 9, 'start_level': 10, 'max_level': 22,
	             'starts': {'alliance': {'race': None, 'pos': 'auto'}}},
	'lochmodan': {'map': 1432, 'name': 'Loch Modan', 'faction': 'A', 'min_level': 9, 'start_level': 11, 'max_level': 22,
	              'starts': {'alliance': {'race': None, 'pos': 'auto'}}},
	'darkshore': {'map': 1439, 'name': 'Darkshore', 'faction': 'A', 'min_level': 10, 'start_level': 12, 'max_level': 24,
	              'starts': {'alliance': {'race': None, 'pos': 'auto'}}},
	'redridge': {'map': 1433, 'name': 'Redridge Mountains', 'faction': 'A', 'min_level': 14, 'start_level': 16, 'max_level': 28,
	             'starts': {'alliance': {'race': None, 'pos': 'auto'}}},
	'duskwood': {'map': 1431, 'name': 'Duskwood', 'faction': 'A', 'min_level': 18, 'start_level': 20, 'max_level': 33,
	             'starts': {'alliance': {'race': None, 'pos': 'auto'}}},
	'wetlands': {'map': 1437, 'name': 'Wetlands', 'faction': 'A', 'min_level': 19, 'start_level': 21, 'max_level': 34,
	             'starts': {'alliance': {'race': None, 'pos': 'auto'}}},
}

# Zones both sides quest in: the Alliance road through them, with its own levels where they
# differ from the Horde's. Each one gets {'alliance': ...} in its starts; its hand fixes live
# in route/fixes/<zone>-alliance.json, and it is written to Route_<Zone>_Alliance.lua.
ALLIANCE_TOO = {
	'zephras': {}, 'ashenvale': {},
	'stonetalon': {'min_level': 15, 'start_level': 20, 'max_level': 31},
	'hillsbrad': {'min_level': 20, 'start_level': 24, 'max_level': 38},
	'arathi': {}, 'alterac': {}, 'thousandneedles': {}, 'desolace': {}, 'stranglethorn': {},
	'dustwallow': {}, 'badlands': {}, 'swampofsorrows': {}, 'feralas': {}, 'tanaris': {},
	'hinterlands': {}, 'searinggorge': {}, 'blastedlands': {}, 'azshara': {}, 'felwood': {},
	'ungoro': {}, 'burningsteppes': {}, 'westernplaguelands': {'hubs': []},   # Chillwind Camp is on the zone's own map
	'easternplaguelands': {}, 'winterspring': {}, 'silithus': {}, 'riverglades': {},
	'shendralas': {}, 'hyjal': {},
}
for _k, _over in ALLIANCE_TOO.items():
	ZONES[_k]['starts']['alliance'] = {'race': None, 'pos': 'auto', 'faction': 'A', 'zone': _over, 'fixes': f'{_k}-alliance'}

# Each capital opens off its home zone, so a leg of a zone's chain handed out in the city
# (Crown of the Earth in Darnassus, Tumors) stays on the route: the city counts as its gate on
# the zone map. Gates are rough (from NPCs the data places on both maps); they only order steps.
CAPITAL_GATES = {'durotar': (1454, [43.5, 10.0]), 'mulgore': (1456, [38.0, 28.0]), 'tirisfal': (1458, [64.0, 67.0]),
                 'elwynn': (1453, [32.0, 50.0]), 'dunmorogh': (1455, [53.0, 34.0]), 'teldrassil': (1457, [36.0, 50.0])}
for _k, (_city, _gate) in CAPITAL_GATES.items():
	ZONES[_k].setdefault('hubs', []).append({'map': _city, 'at': [50.0, 50.0], 'radius': 100.0, 'as': _gate})

# Skyborne, Forever's new race, starts on Zephras Isle. The data knows its two race ids
# (95 Alliance, 96 Horde) but not what UnitRace calls it, so its routes stay faction-wide
# and take the Skyborne-only quests by id.
ZONES['zephras']['starts']['horde']['race_ids'] = [96]
ZONES['zephras']['starts']['alliance']['race_ids'] = [95]


# The faction's races before Forever (Skyborne, 95 and 96, is new): a quest open to all of
# them is open to the whole faction, even when the data lists them one by one.
CLASSIC_RACES = {'H': {2, 5, 6, 8}, 'A': {1, 3, 4, 7}}


def zone_for(zone, st):
	"""The zone as one start sees it: its faction, and any levels or hubs of its own."""
	z = dict(zone)
	z.update(st.get('zone') or {})
	z['faction'] = st.get('faction', zone['faction'])
	return z

# Experience needed to go from level n to n+1 (vanilla's table; Forever's may differ).
def _xp(level):
	hump = 0 if level <= 28 else {29: 1, 30: 3, 31: 6}.get(level, 5 * (level - 30))
	return int(round((8 * level + hump) * (45 + 5 * level), -2))


# Reputation points from the start of Neutral, as the game counts them (C_Reputation's currentStanding).
STANDING = {'hated': -42000, 'hostile': -6000, 'unfriendly': -3000, 'neutral': 0,
            'friendly': 3000, 'honored': 9000, 'revered': 21000, 'exalted': 42000}
# The quest log writes a reputation objective as "<where you are> / <where you need to be> <faction>".
REP_TEXT = re.compile(r'^\s*(\w+)\s*/\s*(\w+)\s+(.+?)\s*$')
DROP_FLOOR = 0.25     # a drop source counts when its rate is at least this share of the best one's


XP_TO_NEXT = [0] + [_xp(n) for n in range(1, 60)]
OTHER_MAP = 500.0     # cost of a task on another map, in map units of walking
MERGE = 7.0           # objectives of one quest closer than this become one stop
REACH = 4             # the addon holds back quests more than this many levels above you (Guide.lua G.REACH)
# How far above you the road walks before it prefers something nearer your level: this many levels
# are free, each one past them costs this many map units of walking. A starter zone (max level 14)
# is stricter:
# one level above you is free, so the quests at your level go first.
LEVEL_FREE, LEVEL_COST = 2, 15
START_ZONE_MAX = 14
START_LEVEL_FREE, START_LEVEL_COST = 1, 15
# How hard a hand-in pulls you back. The road is drawn once per pull and the one that walks
# least and doubles back least is kept.
TURNIN_PULLS = (0.7, 1.0, 1.45, 2.0)
TURNIN_PULL = 1.45
LEASH = 10.0          # picking up a quest further off than this waits for finished ones to be handed in
# Standing at the giver of a quest a few levels above you (no more than REACH, so the addon shows
# it, or one more: the addon shows a road's pickup within G.EARLY of where the road plans it),
# the road takes it now and holds its work until your level fits, instead of walking back for
# the pickup later (route flow check: 346 returns to a hub, 9 in 10 of them for a quest
# that was 2 to 5 levels above you on the first visit). Not while the log is this full. Measured
# in yards on the client's map box (route/map_sizes.json), the way route/flow.py measures a
# while-you're-here detour: two map units were 55 yards in the Wetlands and 135 in Tanaris, so
# Menethil's givers 90 yards off counted as away and the road walked back 950 yards for them.
# 200 yards is a town (Gadgetzan's givers stand 120 to 165 yards from Fizzledowser). The work of
# a quest taken this way waits until it is within REACH of you, the same rule in every zone.
PICKUP_HERE = 200     # yards from where you stand
PICKUP_HERE_UNITS = 2.0   # a map with no size on record
PICKUP_LOG = 15
LOG_MAX = 20          # the game's quest log: the road never asks for more (Hyjal's Completionist road held 22)
LOG_RIDE = 18         # a pickup taken early may ride in a log this full, never fuller
MAP_SIZES = os.path.join(HERE, 'map_sizes.json')


FIXES = os.path.join(HERE, 'fixes')
REPAIR = os.path.join(HERE, 'pace_repair.json')   # made by route/pace_repair.py, never by hand
STEP_KEY = re.compile(r'^(\d+):(accept|do|turnin)(?::(\d+))?$')
STEP_FIELDS = {'pos', 'text', 'guess', 'use', 'drop', 'drop_kind', 'obj', 'items', 'repgoal', 'made', 'work', 'first'}


class FixError(ValueError):
	"""A hand fix that no longer matches the route: fix the fix, don't ship around it."""


KEEP = os.path.join(HERE, 'keep.json')   # the zones whose route file is kept as it is


def load_keep():
	"""route/keep.json -> {(zone key, 'H' or 'A'): why}. The route files named there are not planned
	again: the order they hold tested better than what a fresh plan gives today (the test runs of every
	zone, route/roadwalk.py, before against after). Every line says why, so the next one to touch the
	zone knows what to look at before taking it off the list."""
	if not os.path.exists(KEEP):
		return {}
	with open(KEEP, encoding='utf-8') as fh:
		rows = json.load(fh).get('kept') or []
	out = {}
	for row in rows:
		zone, side, why = row.get('zone'), row.get('side'), (row.get('why') or '').strip()
		if zone not in ZONES:
			raise FixError(f"keep.json: there is no zone {zone!r}")
		if side not in ('H', 'A'):
			raise FixError(f"keep.json: {zone}: side is 'H' or 'A', not {side!r}")
		if not any(st.get('faction', ZONES[zone]['faction']) == side for st in ZONES[zone]['starts'].values()):
			raise FixError(f"keep.json: {zone} has no route for side {side}")
		if len(why) < 20:
			raise FixError(f"keep.json: {zone} ({side}): say why it is kept, in a sentence")
		if (zone, side) in out:
			raise FixError(f"keep.json: {zone} ({side}) is listed twice")
		out[(zone, side)] = why
	return out


def load_fixes(key):
	"""route/fixes/<zone>.json: corrections we write by hand. They win over what the data
	says and are applied on every build, so a rebuild never loses them. See fixes/README.md."""
	path = os.path.join(FIXES, f'{key}.json')
	if not os.path.exists(path):
		return {}
	with open(path, encoding='utf-8') as fh:
		fx = json.load(fh)
	unknown = set(fx) - {'about', 'drop', 'add', 'stop', 'wait', 'steps', 'seq', 'notes', 'start', 'pace'}
	if unknown:
		raise FixError(f'{key}: unknown keys {sorted(unknown)}')
	for k in fx.get('steps') or {}:
		if not STEP_KEY.match(k):
			raise FixError(f'{key}: step key {k!r} is not "<quest>:accept|do|turnin[:n]"')
		bad = set(fx['steps'][k]) - STEP_FIELDS - {'why'}
		if bad:
			raise FixError(f'{key}: step {k} has unknown fields {sorted(bad)}')
	return fx


def fix_quests(db, quests, fx, key=''):
	"""drop and add: which quests the route has, before it is ordered."""
	drop = {int(i) for i in fx.get('drop') or {}}   # a list of ids, or {id: why}
	have = {q['id'] for q in quests}
	for i in drop - have:
		raise FixError(f'{key}: drop {i} is not in the route any more')
	out = [q for q in quests if q['id'] not in drop]
	for i in map(int, fx.get('add') or {}):
		if i not in db.quests:
			raise FixError(f'{key}: add {i} is not in the quest database')
		if i in have:
			raise FixError(f'{key}: add {i} is already in the route')
		out.append(db.quests[i])
	# stop: a chain is not followed past here. The quest named follows one on this road and would be
	# carried along with it (hosted_index), but it ends somewhere no road of its level goes
	# (Packaged Pristine Pelts, Thalanaar to Stormwind): no road takes it up.
	ids = {q['id'] for q in out}
	for i in map(int, fx.get('stop') or {}):
		if i not in db.quests:
			raise FixError(f'{key}: stop {i} is not in the quest database')
		if i in ids:
			raise FixError(f'{key}: stop {i} is on the route itself: drop it instead')
		if not ids & set(db.quests[i].get('pre') or []):
			raise FixError(f'{key}: stop {i} follows nothing on the route any more')
	return out


def fix_tasks(tasks, fx, key='', later=(), only=None):
	"""steps: change what one step says or where it sends you. A fixed place is no longer a guess.
	later: quests picked up in another zone, whose steps only come back in carry_outside; their
	fixes wait for that call (only = those quests), so a fix can name a carried step too (the
	Warsong Outrider of The Warsong Reports in Ashenvale, picked up in the Barrens)."""
	for k, change in (fx.get('steps') or {}).items():
		qid, kind, n = STEP_KEY.match(k).groups()
		qid, n = int(qid), int(n or 1)
		if qid in later or (only is not None and qid not in only):
			continue
		if qid not in tasks:
			raise FixError(f'{key}: step {k}: quest {qid} is not in the route')
		hits = [t for t in tasks[qid] if t['kind'] == kind]
		if len(hits) < n:
			raise FixError(f'{key}: step {k}: the quest has {len(hits)} {kind} step(s)')
		t = hits[n - 1]
		for f, v in change.items():
			if f != 'why':
				t[f] = v
		if 'pos' in change and 'guess' not in change:
			t['guess'] = [g for g in t['guess'] if g not in ('where', 'turn-in')]
		t['fixed'] = True
	# seq: the order one quest's own work steps are done in, where the data lists them the wrong way
	# round (The Sacred Flame: the phial drops first, then it is filled). {quest: {"order": [2, 1]}},
	# numbered as the `steps` keys number them, so a step fix and a seq fix name the same step.
	for qid, change in (fx.get('seq') or {}).items():
		qid = int(qid)
		if qid in later or (only is not None and qid not in only):
			continue
		if qid not in tasks:
			raise FixError(f'{key}: seq: quest {qid} is not in the route')
		want = change['order'] if isinstance(change, dict) else change
		does = [t for t in tasks[qid] if t['kind'] == 'do']
		if sorted(want) != list(range(1, len(does) + 1)):
			raise FixError(f'{key}: seq {qid}: {want} does not name each of its {len(does)} work step(s) once')
		turn = iter([does[n - 1] for n in want])
		tasks[qid] = [next(turn) if t['kind'] == 'do' else t for t in tasks[qid]]


def class_fixed(db, fx, tasks=()):
	"""The quests a fix file names that are class quests and not on the road itself: the class pass
	places those, and their fixes are applied there (class_pass)."""
	named = {int(STEP_KEY.match(k).group(1)) for k in fx.get('steps') or {}} | {int(i) for i in fx.get('seq') or {}}
	return {i for i in named if i not in tasks and narrow_class(db.quests.get(i) or {})}


def fix_notes(steps, fx, key=''):
	"""notes: a line of advice placed right after a step ("<quest>:<kind>[:n]") or first ("start")."""
	for note in fx.get('notes') or []:
		at = note['after']
		new = {'kind': 'note', 'text': note['text'], 'pos': note.get('pos'), 'guess': [], 'quest': None, 'fixed': True}
		if at == 'start':
			steps.insert(0, dict(new, level=steps[0]['level'] if steps else 1))
			continue
		m = STEP_KEY.match(at)
		if not m:
			raise FixError(f'{key}: note after {at!r} is not "start" or "<quest>:<kind>[:n]"')
		qid, kind, n = int(m.group(1)), m.group(2), int(m.group(3) or 1)
		seen = 0
		for i, s in enumerate(steps):
			if s['quest'] == qid and s['kind'] == kind:
				seen += 1
				if seen == n:
					steps.insert(i + 1, dict(new, level=s['level']))
					break
		else:
			raise FixError(f'{key}: note after {at}: no such step in the route')


def load(name):
	with open(os.path.join(DATA, name), encoding='utf-8') as fh:
		return {int(k): v for k, v in json.load(fh).items()}


def load_meta():
	with open(os.path.join(DATA, 'meta.json'), encoding='utf-8') as fh:
		return json.load(fh)


def quest_xp(level, real=None):
	"""A quest's reward (forever-db's real one when it has it, else a rough one for its level),
	plus about as much again as the rough reward from the kills it asks for. Only used to guess
	the level you arrive at; marked as an estimate."""
	rough = 40 + 55 * max(1, level)
	return (real or rough) + rough


def centre(points, home_map):
	"""The point most of them crowd around, on the zone's own map when any are there."""
	pts = [p for p in points if p[0] == home_map] or points
	if not pts:
		return None
	best, score = pts[0], -1
	for p in pts:
		s = sum(1 for o in pts if o[0] == p[0] and abs(o[1] - p[1]) < 6 and abs(o[2] - p[2]) < 6)
		if s > score:
			best, score = p, s
	near = [o for o in pts if o[0] == best[0] and abs(o[1] - best[1]) < 6 and abs(o[2] - best[2]) < 6]
	return [best[0], round(sum(o[1] for o in near) / len(near), 1), round(sum(o[2] for o in near) / len(near), 1)]


# What kind of work an objective is, for the game's own icons: kill = blue swords
# (slay, and trophies off a kill: heads, ears, scalps), collect = chest (items to gather, from
# the ground or off mobs: 8 meats, 3 spider chunks, books), escort = shield, use = click or
# interact, go = reach a place or talk to someone.
TROPHY = re.compile(r"\b(heads?|skulls?|scalps?|ears?|tusks?|fangs?|horns?|manes?|paws?|claws?|talons?|eyes?|hearts?|tails?|"
                    r"insignias?|badges?|bounty)\b", re.I)
ESCORT_WORDS = re.compile(r'\b(escort|protect|accompany|safely|guide \w+ (back|to|out))\b', re.I)
TALK_WORDS = re.compile(r'^\s*(?:\d+/\d+\s+)?(speak|talk) (with|to)\b', re.I)
WORK_ORDER = ('escort', 'kill', 'collect', 'use', 'go')


KILL_WORDS = re.compile(r'\b(slain|killed|kill|slay|defeat|defeated|destroy|destroyed|vanquish|hunt|dead)\b', re.I)


def objective_kind(db, q, ob, rec=None):
	"""kill | collect | escort | use | go for one objective (see TROPHY above).

	What the game's log says about it leads (our recorder's line, else the server's own words
	and type that questdb/tools/observed.py puts on the objective as `said` and `log`): a
	creature counter the game words itself ("Hissing Serum administered", "Recruit the
	Windshapers") is something you do to it, not a kill; only the plain "slain" kind is."""
	t = str(ob.get('target') or '')
	kind, _, i = t.partition(':')
	said = (rec or {}).get('text') or ob.get('said') or ''
	log = (rec or {}).get('type') or ob.get('log')
	if ESCORT_WORDS.search(said) or log == 'event' and ESCORT_WORDS.search(q.get('objective_text') or ''):
		return 'escort'
	if kind == 'area' or ob.get('kind') == 'talk' or TALK_WORDS.search(said):
		return 'go'
	if kind == 'npc':
		if log in ('event', 'object'):
			return 'use'
		plain = re.sub(r'^\s*\d+/\d+\s*', '', said)
		if ob.get('said') and not KILL_WORDS.search(ob['said']):
			return 'use'   # the server worded this counter itself, and not as a kill
		if plain and not KILL_WORDS.search(plain) and (db.name(t) or '').lower() not in plain.lower():
			return 'use'
		return 'kill'
	if kind == 'object':
		return 'use'
	if kind == 'item':
		name = db.name(t) or ''
		srcs = list((db.items.get(int(i), {}).get('sources') or {}).keys()) + list(ob.get('from') or [])
		from_mobs = any(str(x).startswith('npc:') for x in srcs)
		if from_mobs and TROPHY.search(name):
			return 'kill'
		return 'collect'
	return 'go'


def log_kind(r):
	"""The kind of a counter the game's log shows when the data has no objectives."""
	text = r.get('text') or ''
	if ESCORT_WORDS.search(text):
		return 'escort'
	if TALK_WORDS.search(text):
		return 'go'
	if r.get('type') == 'monster' and re.search(r'\b(slain|killed|defeated|destroyed)\b', text, re.I):
		return 'kill'
	return 'use' if r.get('type') in ('monster', 'object', 'event') else 'go'


def step_kind(q, kinds):
	"""The kind a step shows: an escort quest is an escort whatever its counters say."""
	if ESCORT_WORDS.search(q.get('objective_text') or ''):
		return 'escort'
	for k in WORK_ORDER:
		if k in kinds:
			return k
	return None


SNAP = 3.0            # a quest's own area spot this close to the real mobs or objects is about them


with open(os.path.join(HERE, 'words.json'), encoding='utf-8') as _fh:
	WORDS = json.load(_fh)      # our own words for a step whose work has no name of its own


def tidy(name):
	"""A name as a player may read it: some carry a note the makers left for themselves."""
	if not name: return name
	name = re.sub(r'(?: <(?:NYI|TXT)>)+$', '', name, flags=re.I)
	name = re.sub(r'^(?:<TXT>|\[(?:DNT|UNUSED|PH)\]|UNUSED(?= ))\s*', '', name)
	return re.sub(r'^(.+) Capture Quest Doodad$', r'\1 Tower', re.sub(r'^Kill Credit: Work Stations Disrupted \[(\w+)\]$', r'\1 Workstation', name))


def in_words(label):
	"""A line of the game's log as the words of a step, which is read before the work is begun: "0/1 Seed planted" is
	"Seed planted", "0/6 Skunks repelled" is "6 Skunks repelled", "0/10 Slay Pact Members" is "Slay 10 Pact Members".
	The log's "(Optional)" is left out too. (The addon ticks a step by these words: run parts.py for the ones that change.)"""
	label = re.sub(r'\s*\(Optional\)$', '', label or '')
	m = re.match(r'\s*0/(\d+)\s+(.+)$', label)
	if not m:
		return label
	if m[1] == '1':
		return m[2]
	verb, what = re.match(r'((?:Slay|Kill) )?(.+)', m[2]).groups()
	return f"{verb or ''}{m[1]} {what}"


def _log_name(t):
	t = re.sub(r'^\s*\d+/\d+\s*', '', (t or '').lower())
	t = re.sub(r'\s+(slain|killed|tamed|collected|found|destroyed|used)$', '', t)
	return re.sub(r'[".,!]', '', t).strip()


def pair_recorded(db, objectives, rec):
	"""The game's log line for each data objective. Both lists are in the game's order most of
	the time, so by index; but when the data lists something the log does not (the Taming Rod
	on Taming the Beast, a ball and chain on The Rescue) or lists two in the other order (Poacher's
	Den, Saving the Best for Last), the lines slip. A log line that names a data objective's target
	goes with it: a line naming one
	target first, then one naming several takes its own place when that is one of them, else the
	first still free; when two lines name the same
	one, the line that is just its name wins. Lines naming nothing fill the objectives no line names,
	in order."""
	def nm(ob):
		tag = ob.get('target') or ''
		return _log_name(db.name(tag)) if ':' in str(tag) and db.name(tag) else ''

	def says(r, ob):
		t, n = _log_name((r or {}).get('text')), nm(ob)
		# "Gordo's Report" is a report, not Gordo
		return bool(t and len(n) > 3 and re.search(r'\b' + re.escape(n) + r's?\b(?!\')', t))
	index = [rec[n] if n < len(rec) else None for n in range(len(objectives))]
	hits = [[n for n, ob in enumerate(objectives) if says(r, ob)] for r in rec]
	if not any(hits):
		return index
	taken, line_of = {}, {}
	for i in sorted(range(len(rec)), key=lambda i: (len(hits[i]) != 1, len(hits[i]) == 0)):
		for n in sorted(hits[i], key=lambda n: n != i):   # its own place first, when it names that one
			if n not in taken:
				taken[n], line_of[i] = i, n
				break
			j = taken[n]
			if len(hits[i]) == 1 and len(hits[j]) == 1 and _log_name(rec[i].get('text')) == nm(objectives[n]) \
					and _log_name(rec[j].get('text')) != nm(objectives[n]):
				del line_of[j]
				taken[n], line_of[i] = i, n
				break
	named_any = {n for h in hits for n in h}
	free = [n for n in range(len(objectives)) if n not in taken and n not in named_any]
	free += [n for n in range(len(objectives)) if n not in taken and n in named_any]
	for i in range(len(rec)):
		if i not in line_of and free:
			line_of[i] = free.pop(0)
	out = [None] * len(objectives)
	for i, n in line_of.items():
		out[n] = rec[i]
	return out


CONTINENTS = (1414, 1415, 1945, 947)
FAR_OFF = 8.0     # map units: an area spot this far from every spawn of a few-spawn target is not where it is


def work_spot(db, q, ob, rec, home):
	"""Where an objective's work is. In order: where players made progress on it (our recorder);
	the real spawns of what you kill, loot or click, near the quest's own area spot when it has one
	(so a mob found all over the zone is still worked where the quest means); the area spot alone
	when no spawn is on record (an area, an event) or none stands within SNAP of it; else where players
	made progress on the quest at all. AllTheThings' area spot is one hand-placed point per
	objective and can sit metres off the mob (Fardel Dabyrie, To Steal From Thieves, 2 units)."""
	mine = [p for p in (rec or {}).get('area') or [] if isinstance(p, list) and len(p) >= 3]
	if mine:
		return centre(mine, home)
	# where other players' counts went up (EG Link, questdb/tools/observed.py) stands in for
	# the quest's own hand-placed spot: it is the game's word on where this objective happens
	# a count seen while standing in a cave mouth comes in on the continent map (Trouble at the
	# Docks, Wailing Caverns): the zone's own spot says the same place in the zone's words
	seen = [p for p in ob.get('seen') or [] if p[0] not in CONTINENTS]
	area = list(seen or ob.get('area') or [])
	spawns = [] if ob['target'].startswith('area:') else list(db.where(ob['target'], home))
	for f in ob.get('from') or []:
		spawns += db.where(f, home)
	if spawns:
		if not area:
			return centre(spawns, home)
		def gap(a, b):
			return math.dist(a[1:], b[1:]) if a[0] == b[0] else 999
		# each area spot moves onto the real spawns right around it; a spot with none near stays,
		# since Forever moved it or an event spawns it (Darrowshire's spirits): the quest's own spot
		# is Forever's word there, and the recorder settles it (route/audit_spots.py lists them)
		snapped = []
		old_quest = 0 < (q.get('id') or 0) < 10000 and 'new_in_forever' not in (q.get('flags') or [])
		for a in area:
			near = [p for p in spawns if gap(p, a) <= SNAP]
			if near:
				snapped.append(centre(near, a[0]))
			elif old_quest and not ob.get('seen') and [p for p in spawns if p[0] == a[0]] \
					and min(gap(p, a) for p in spawns) >= FAR_OFF and len({tuple(p) for p in spawns}) <= 6:
				# an old-world quest's one hand-placed spot far from the few spawns of what it asks
				# for, and nobody has made progress there: the spawns are the game's word (the
				# overnight tester: Astor's Letter, the Dire Pool, Commander Karl Philips)
				snapped.append(centre([p for p in spawns if p[0] == a[0]], a[0]))
			else:
				snapped.append(a)
		return centre(snapped, home)
	if area:
		return centre(area, home)
	return centre(list(q.get('progress_pos') or []), home)


class Db:
	def __init__(self):
		self.quests, self.npcs = load('quests.json'), load('npcs.json')
		self.objects, self.items = load('objects.json'), load('items.json')
		# Prerequisites that exclude each other (Escape Through Force or Through Stealth, then
		# Trek to Ashenvale): you can only ever do one, so one is enough.
		for q in self.quests.values():
			# A lead-in the game does not demand (questdb/tools/observed.py: characters took the
			# quest without it) is still done first on a route: it is what sends you there.
			if q.get('lead_in') and not q.get('pre_required'):
				q['pre'] = list(q.get('pre') or []) + [p for p in q['lead_in'] if p not in (q.get('pre') or [])]
			pre = [p for p in q.get('pre') or [] if p != q['id']]
			if len(pre) > 1 and not q.get('pre_required') and all(
					b in (self.quests.get(a, {}).get('exclusive') or []) or a in (self.quests.get(b, {}).get('exclusive') or [])
					for i, a in enumerate(pre) for b in pre[i + 1:]):
				q['pre_required'] = 1
		# later[q]: quests that can only be taken once q is handed in, so seeing one of
		# them done or in the log proves q is done too
		self.later = {}
		for q in self.quests.values():
			pre = q.get('pre') or []
			if pre and (q.get('pre_required') or len(pre)) >= len(pre):
				for p in pre:
					self.later.setdefault(p, set()).add(q['id'])
			for n in q.get('next') or []:
				self.later.setdefault(q['id'], set()).add(n)
		# faction name -> id, learnt from quests that both need a reputation and show it in the log
		seen = {}
		for q in self.quests.values():
			if not q.get('min_rep'):
				continue
			for r in q.get('recorded_objectives') or []:
				m = r.get('type') == 'reputation' and REP_TEXT.match(r.get('text') or '')
				if m:
					seen.setdefault(m.group(3), {}).setdefault(q['min_rep'][0], 0)
					seen[m.group(3)][q['min_rep'][0]] += 1
		self.faction_id = {name: max(ids, key=ids.get) for name, ids in seen.items()}
		# standings no quest demands, so none taught us their id (the client's faction table has them)
		for name, fid in FACTION_IDS.items():
			self.faction_id.setdefault(name, fid)
		self.made = made.made_ids(self.items)
		self.side = None      # whose road is being built ('H' or 'A'): own_side() then leaves the other side's people out

	def rep_goals(self, q):
		"""Reputation objectives: [{'name', 'faction' (id or None), 'standing', 'points'}]."""
		out = []
		for r in q.get('recorded_objectives') or []:
			m = r.get('type') == 'reputation' and REP_TEXT.match(r.get('text') or '')
			if m and m.group(2).lower() in STANDING:
				out.append({'name': m.group(3), 'faction': self.faction_id.get(m.group(3)),
				            'standing': m.group(2).capitalize(), 'points': STANDING[m.group(2).lower()]})
		return out

	TALK_FIGHTS = {'npc:4500'}             # Overlord Mok'Morokk: you talk, then you fight

	def elite(self, ob, side=None):
		"""The name of the elite an objective sends you against (to kill, or to loot from when
		every source of the item is elite), else None. Rank 1 elite, 2 rare elite, 3 boss.
		side: the quest's faction. A leader of its own (Thrall, Cairne for Exploring the Horde:
		boss rank, same side) is someone to talk to, not a fight. A friendly elite of lower rank
		can still be one (Challenge Overlord Mok'Morokk)."""
		def rank(tag):
			kind, i = tag.split(':')
			rec = self.npcs.get(int(i)) or {} if kind == 'npc' else {}
			if side in ('H', 'A') and rec.get('faction') == side and str(rec.get('rank')) == '3':
				return None
			return rec.get('name') if str(rec.get('rank')) in ('1', '2', '3') else None
		if ob.get('kind') == 'talk' and ob['target'] not in self.TALK_FIGHTS:
			return None                    # Divine Retribution: you listen to Kalaran's story
		hit = rank(ob['target'])
		if hit:
			return hit
		src = ob.get('from') or []
		names = [rank(t) for t in src]
		return names[0] if src and all(names) else None

	def every_drop(self, item_ids):
		"""All the places the items come from, rare or plain, however seldom: none of these is a separate objective."""
		return {src.replace('vendor:', 'npc:') for i in item_ids for src in ((self.items.get(i) or {}).get('sources') or {})}

	def drops(self, item_ids):
		"""Where the items a quest starts from come from: (source tags, best first)."""
		rates = {}
		for i in item_ids:
			for src, rate in ((self.items.get(i) or {}).get('sources') or {}).items():
				tag = src.replace('vendor:', 'npc:')
				rates[tag] = max(rates.get(tag, 0), rate or 0)
		if not rates:
			return []
		# what players watched drop it on Forever beats the old tables
		#
		seen = {t for i in item_ids for t in (self.items.get(i) or {}).get('seen_drop') or []}
		seen = [t for t in sorted(seen, key=lambda t: (-(rates.get(t) or 0), t))]   # ties by tag, so every build is the same
		if seen:
			return seen
		# else a plain mob over a rare or an elite one: the rare may not be up, the plain one always is
		plain = {t: r for t, r in rates.items() if not self.rare(t)}
		if plain:
			rates = plain
		top = max(rates.values())
		return sorted((t for t, r in rates.items() if r >= top * DROP_FLOOR), key=lambda t: (-rates[t], t))

	def rare(self, tag):
		kind, _, i = tag.partition(':')
		if kind != 'npc' or not i.isdigit():
			return False
		return str((self.npcs.get(int(i)) or {}).get('rank')) in ('1', '2', '3', '4')

	def facts(self, qid, here=None, route_side=None):
		"""Lua fields the addon uses to skip a quest it can prove is done or closed to you."""
		q = own_side(self.quests.get(qid) or {}, self, route_side)
		out = []
		first = (q.get('start') or [''])[0]
		npc = None if first.startswith('object:') else next(
			(int(t.split(':')[1]) for t in q.get('start') or [] if t.startswith('npc:')), None)
		if npc:
			out.append(f'npc = {npc}')
		if q.get('min_level'):
			out.append(f"min = {q['min_level']}")
		if q.get('level'):
			out.append(f"ql = {q['level']}")
		if q.get('min_rep'):
			out.append('rep = {%d,%d}' % tuple(q['min_rep']))
		later = sorted(i for i in self.later.get(qid, ()) if i != qid)
		if later:
			out.append('after = {' + ','.join(map(str, later)) + '}')
		# a prerequisite from the other faction is bad data: no Horde quest waits on an Alliance one
		# A quest open to both sides names each side's twin of its prerequisite (Theldurin the Lost
		# after Myzrael's Allies, the Alliance one and the Horde one): on a road only its own
		# side's twin counts, or it waits on one it can never hand in (21 dead quests).
		side = q.get('faction')
		if side in (None, 'B') and route_side in ('H', 'A'):
			side = route_side
		pre = sorted(i for i in q.get('pre') or [] if i != qid and (self.quests.get(i, {}).get('faction') in (None, 'B', side) or side in (None, 'B'))
		             and not self.gone(i))
		# A lead-in another guide hands out (or none: Journey to the Crossroads is for tauren) is no reason
		# to hold a quest back: the game gives it without. On this route it still goes first; off it, the
		# addon could only wait for it for ever (Disrupt the Attacks and 17 more never offered).
		if pre and here is not None:
			any_way = (q.get('pre_required') or len(pre)) < len(pre) or self.alternatives(pre)
			away = [i for i in pre if i not in here and self.lead_in(i, q)]
			if not any_way or len(away) == len(pre):
				pre = [i for i in pre if i not in away]
		if pre and ((q.get('pre_required') or len(pre)) >= len(pre) or self.alternatives(pre)):
			out.append('pre = {' + ','.join(map(str, pre)) + '}')
			if self.alternatives(pre):
				# one version per class or race, and nobody can take two (Burning Blade Medallion
				# waits on Vile Familiars, warlocks' or everyone else's): the one open to you is
				# the way in. Required as all, it shut Durotar's main chain to every orc and troll
				# (flow check).
				out.append('preAny = true')
		elif pre and here is not None and q.get('pre_required') == 1:
			# Any one of several will do (Tower Defense: In Service of Zephras for the Horde, its
			# Alliance twin for them). A road holds only the ones its own side can take: when
			# exactly one of those is on it, that one is the way in, and what waits on it waits
			# on it here too.
			#
			ways = [i for i in pre if i in here and self.quests.get(i, {}).get('faction') in (None, 'B', route_side)]
			if len(ways) == 1:
				out.append('pre = {%d}' % ways[0])
			elif len(ways) > 1:
				# two or more ways in on this road (Suspicious Hoofprints: Smiling Jim or James Hyal): any one
				# of them opens it, so it waits for one and no more (Guide.lua reads preAny)
				out.append('pre = {' + ','.join(map(str, ways)) + '}')
				out.append('preAny = true')
		excl = sorted(i for i in q.get('exclusive') or [] if i != qid)
		if excl:
			out.append('excl = {' + ','.join(map(str, excl)) + '}')
		if 'breadcrumb' in (q.get('flags') or []):
			out.append('bc = true')       # a lead-in: done first when it sends you somewhere, never a reason to hide what follows
		return out

	def lead_in(self, p, q):
		"""`p` only sends you to `q`: marked so, or characters took `q` without it."""
		return 'breadcrumb' in (self.quests.get(p, {}).get('flags') or []) or p in (q.get('lead_in') or [])

	def gone(self, qid):
		"""A quest the data says left the game (vanilla only, or the client has no such quest): no
		quest can wait on it (Thwarting Kolkar Aggression named A Strategic Alliance, gone since
		vanilla, and so never opened)."""
		q = self.quests.get(qid)
		return not q or ('vanilla_only' in (q.get('flags') or []) or q.get('in_client') is False)

	def alternatives(self, pre):
		"""True when the quests in pre are versions of one step for different classes or races:
		each is closed to some, and no character can take two of them."""
		if len(pre) < 2:
			return False
		for field in ('classes', 'races'):
			sets = [set((self.quests.get(i) or {}).get(field) or []) for i in pre]
			if all(sets) and all(not (a & b) for n, a in enumerate(sets) for b in sets[n + 1:]):
				return True
		return False

	def name(self, tag):
		kind, i = tag.split(':')
		rec = {'npc': self.npcs, 'object': self.objects, 'item': self.items}.get(kind, {}).get(int(i)) or {}
		return tidy(rec.get('name'))

	def at_door(self, tag):
		kind, i = tag.split(':')
		return bool(((self.objects if kind == 'object' else self.npcs).get(int(i)) or {}).get('at_door')) if kind != 'item' else False

	def where(self, tag, home, depth=0):
		kind, i = tag.split(':')
		i = int(i)
		if kind in ('npc', 'object'):
			return (self.npcs if kind == 'npc' else self.objects).get(i, {}).get('pos') or []
		if kind == 'item' and depth < 2:
			out, door = [], []     # (a dungeon's door only when nothing outdoors has it)
			for src in (self.items.get(i, {}).get('sources') or {}):
				at = self.where(src.replace('vendor:', 'npc:'), home, depth + 1)
				(door if self.at_door(src) else out).extend(at)
			return out or door
		return []


EXPLORE_VERB = re.compile(r'^\s*(?:\d+/\d+\s+)?(find|explore|locate|discover|reach|scout|travel|visit|investigate|search|survey|scale|climb|enter|go to|head to|check|look)\b', re.I)
EXPLORE_NOT = re.compile(r'escort|protect|lead|defend|kill|slay|confront|rescue|free|fight|destroy|speak|talk|deliver|use|loot|collect|gather|bring', re.I)


def explore_only(q):
	"""A quest that only asks you to find a place: every objective is an area, the words are
	find / explore / scout, and nothing is fought, escorted, carried or collected. A level gap
	hardly matters to it."""
	obs = q.get('objectives') or []
	if not obs or not all(str(o['target']).startswith('area:') for o in obs) or q.get('turn_in_items') or q.get('instance'):
		return False
	text = (q.get('objective_text') or '').strip()
	return bool(EXPLORE_VERB.search(text)) and not EXPLORE_NOT.search(text)


FACTION_IDS = {'Barkskin Burrow': 2747}


_IN_HAND = None


def in_hand(q, out, db):
	"""A giver who only talks to you with the item in your bags (questdb/hints/in-hand.json): the quest
	never goes in the log. Its pickup step carries `hand` = [item, how many], so the addon never sends you
	there empty-handed, and its work is counted in your bags. Changes `out` in place."""
	global _IN_HAND
	if _IN_HAND is None:
		with open(os.path.join(ROOT, 'questdb', 'hints', 'in-hand.json'), encoding='utf-8') as fh:
			_IN_HAND = json.load(fh)
	want = _IN_HAND['quests'].get(str(q['id']))
	work = [t for t in out if t['kind'] == 'do']
	if not want or len(want) != 1 or len(work) != 1:
		return out          # several things at once: no route has one (test_route_hand.py says so if that changes)
	item, need = want[0]
	extra = _IN_HAND['work'].get(str(q['id'])) or {}
	out[0]['hand'] = [item, need]
	name = db.name(f'item:{item}')
	work[0].update(items=[[item, need]], work='collect')
	if name:
		work[0]['text'] = f"{q.get('name') or 'Quest %d' % q['id']}: get {need} {name}"
	if extra.get('pos') and not work[0]['pos']:
		work[0]['pos'], work[0]['guess'] = list(extra['pos']), []
	if extra.get('first'):
		work[0]['first'] = extra['first']
	return out


def own_side(q, db, side=None):
	"""The quest with only the people this side can talk to, where each side has its own (Theldurin the Lost:
	Zaruk in Hammerfall, Gerrig Bonegrip in Ironforge). An Alliance road never sends you to Hammerfall for it."""
	side = side or db.side
	if not side or not q:
		return q
	other = {'H': 'A', 'A': 'H'}.get(side)
	def whose(t):
		return (db.npcs.get(int(t[4:])) or {}).get('faction') if t.startswith('npc:') else None
	out = q
	for field, at in (('start', 'start_pos'), ('end', 'end_pos')):
		tags = q.get(field) or []
		mine = [t for t in tags if whose(t) != other]
		if len(mine) == len(tags) or not any(t.startswith('npc:') for t in mine):
			continue          # one for both, or only the other side's: nothing to choose
		theirs = [p for t in tags if t not in mine for p in (db.npcs.get(int(t[4:])) or {}).get('pos') or []]
		out = dict(out, **{field: mine, at: [p for p in q.get(at) or [] if not any(
			p[0] == o[0] and math.dist(p[1:3], o[1:3]) < 2 for o in theirs)]})
	return out


def tasks_for(q, db, home):
	"""-> list of task dicts for one quest, or None when we cannot even find its giver."""
	q = own_side(q, db)
	out = plain_tasks(q, db, home)
	return out and in_hand(q, out, db)


def plain_tasks(q, db, home):
	title = tidy(q.get('name')) or f"Quest {q['id']}"
	start_tags = q.get('start') or []
	start_items = [int(t.split(':')[1]) for t in start_tags if t.startswith('item:')]
	item_start = bool(start_tags) and len(start_items) == len(start_tags)
	drop_tags = db.drops(start_items) if item_start else []
	gp = list(q.get('start_pos') or [])
	if not gp:
		if item_start:   # where the item drops: kill or loot there, then use it
			for t in drop_tags:
				gp += db.where(t, home)
		else:
			for t in start_tags:
				gp += db.where(t, home)
	start = centre(gp, home)
	if not start:
		return None
	giver = next((db.name(t) for t in start_tags if db.name(t) and not t.startswith('item:')), None)
	accept = {'kind': 'accept', 'pos': start, 'text': f"Accept {title}" + (f" from {giver}" if giver else ''), 'guess': []}
	if item_start:
		# The quest starts when you use an item: the step sends you to what drops it.
		accept['use'] = start_items[0]
		accept['thing'] = db.name(f'item:{start_items[0]}')     # its name: the card can say it before the game has the item loaded
		near = [t for t in drop_tags if any(p[0] == start[0] for p in db.where(t, home))] or drop_tags
		accept['drop'] = list(dict.fromkeys(n for n in (db.name(t) for t in sorted(near)) if n))[:3]
		accept['drop_kind'] = 'object' if near and all(t.startswith('object:') for t in near) else 'npc'
	elif start_tags and (start_tags[0].startswith('object:') or not any(t.startswith('npc:') for t in start_tags)):
		accept['obj'] = True   # a poster, chest or pile of dirt: you click it where it stands
	if explore_only(q):
		accept['explore'] = True
	out = [accept]

	stops = []
	rec_all = q.get('recorded_objectives') or []
	rec = [r for r in rec_all if r.get('type') != 'reputation']   # reputation is a counter, never a place
	handed = {f"item:{t[1]}" for t in q.get('turn_in_items') or [] if t[0] == 'i'}
	# each objective with the game's own log line for it: both lists are in the game's order
	pairs = list(zip(q.get('objectives') or [], pair_recorded(db, q.get('objectives') or [], rec)))
	if item_start:   # the data lists what drops the starting item as objectives: that part is the pickup
		pairs = [(ob, r) for ob, r in pairs if ob['target'] not in start_tags and ob['target'] not in drop_tags and ob['target'] not in db.every_drop(start_items)]
	# an item the hand-in takes, which we only know as a counter from the server's list (no place,
	# no source of ours): the "get these" step below shows it with its bag counter
	pairs = [(ob, r) for ob, r in pairs if not (ob['target'] in handed and (ob.get('source') == 'server' or
	                                                         ob.get('source') == 'foreverdb' and not (ob.get('from') or ob.get('area') or ob.get('seen'))
	                                                         and not (db.items.get(int(ob['target'].split(':')[1]), {}).get('sources'))))]
	# the item a quest hands you when you accept it (a crate, a report to carry) is not work of its own: the
	# hand-in is the whole quest. ATT lists it as an objective (or as an `extra` of the real one).
	given = q.get('start_item')
	delivery = False
	if given and not item_start:
		kept = [(ob, r) for ob, r in pairs if ob['target'] != f'item:{given}' or r]
		delivery = len(kept) < len(pairs)
		pairs = kept
	objectives = [ob for ob, _ in pairs]

	def bring(ob):
		"""An item the hand-in takes that nothing drops, sells or hides: you make it or already own it
		(Imperial Plate Belt wants a Thorium Bar). There is no place to send you, so no guess either."""
		kind, _, i = ob['target'].partition(':')
		if kind == 'item' and int(i) in db.made and not ob.get('from') and not (db.items.get(int(i), {}).get('sources')):
			return True      # a potion, a bar, a kit: you make it, there is no place to send you
		return (kind == 'item' and ob['target'] in handed and not ob.get('from')
		        and not (db.items.get(int(i), {}).get('sources')))
	for ob, r in pairs:
		pos = work_spot(db, q, ob, r, home) or summoned_at(db, q, ob, home)
		label = db.name(ob['target'])
		text = (r or {}).get('text') or ob.get('said')
		need = (r or {}).get('need') or ob.get('need')
		elite = db.elite(ob, q.get('faction'))
		stops.append({'pos': pos, 'label': label or text, 'need': need, 'target': ob['target'], 'elite': elite,
		              'extra': bool(ob.get('extra')),
		              'work': objective_kind(db, q, ob, r),
		              # a thing a quest before this one hands you needs no place; an area is a place with no name
		              'have': (bool(ob.get('have')) or bring(ob)) and not pos, 'area': ob['target'].startswith('area:')})
	# An item nothing drops, sells or hides, in a quest whose other objectives have a place, and
	# that is no trade good you make: you make it right there from what they give (Pine Salve from
	# Windfury Cones, Imbued Tears at the Petrified Tree). The tester's first run.
	placed = [st for st in stops if st['pos']]
	for st in stops:
		k, _, i = (st['target'] or '').partition(':')
		if not st['pos'] and placed and k == 'item' and i.isdigit() and int(i) not in db.made \
				and not (db.items.get(int(i), {}).get('sources')) and not st['have'] and not st['extra']:
			st['pos'] = placed[-1]['pos']
	# An `extra` objective is not on the game's list: it is the sack, crate or mob the counted thing
	# comes out of. With no spot of its own it adds nothing a placed stop of the quest does not
	# already say, and used to turn up as a second step with no place (Flintfire's Shipment).
	if any(s['pos'] and not s['extra'] for s in stops):
		stops = [s for s in stops if s['pos'] or not s['extra']]
	# Items the hand-in takes that no objective above collects: a "get these" step with counters.
	covered = {ob['target'] for ob in objectives}
	rec_items = [r for r in rec if r.get('type') == 'item']
	for n, (_, item, count) in enumerate(t for t in q.get('turn_in_items') or [] if t[0] == 'i' and f"item:{t[1]}" not in covered):
		said = rec_items[n].get('text') if n < len(rec_items) and not objectives else None
		name = db.name(f'item:{item}') or (re.sub(r'^\s*\d+/\d+\s*', '', said) if said else None)
		spot = centre(db.where(f'item:{item}', home), home)
		stops.append({'pos': spot, 'label': f"get {count} {name}" if name else None, 'work': 'collect',
		              'need': count, 'target': f'item:{item}', 'items': [[item, count]],
		              'have': not spot and not (db.items.get(item, {}).get('sources'))})
	# The data has no objectives but the game's log does (escorts, events): show what the log says.
	if not objectives:
		for r in rec:
			if r.get('type') not in ('item', 'log') and r.get('text'):   # 'log' is the hand-in itself
				stops.append({'pos': centre(list(q.get('progress_pos') or []), home) or None, 'label': r['text'], 'need': r.get('need'), 'target': None,
				              'work': log_kind(r)})
	merged = []
	for s in stops:
		for m in merged:
			same_place = s['pos'] and m['pos'] and s['pos'][0] == m['pos'][0] and math.dist(s['pos'][1:], m['pos'][1:]) < MERGE
			if same_place or (not s['pos'] and not m['pos']):  # all the unplaced ones are one step
				m['labels'].append(s['label'])
				m['items'] += s.get('items') or []
				m['elite'] = m['elite'] or s.get('elite')
				break
		else:
			merged.append({'pos': s['pos'], 'labels': [s['label']], 'items': list(s.get('items') or []), 'elite': s.get('elite')})
	# one merged step per place; each remembers which of its stops were real unknowns
	for m in merged:
		m['stops'] = [s for s in stops if (s['pos'] and m['pos'] and s['pos'][0] == m['pos'][0] and math.dist(s['pos'][1:], m['pos'][1:]) < MERGE)
		              or (not s['pos'] and not m['pos'])]
	for m in merged:
		names = list(dict.fromkeys(in_words(x) for x in m['labels'] if x))
		guess = []
		real = [s for s in m['stops'] if not s.get('have')]
		inside = None
		if not m['pos'] and q.get('instance'):
			# inside a dungeon: no spot on any outdoor map, and none needed. The door is the place
			# (Side.lua's S.DOORS, or the game's own journal for the new dungeons)
			inside = q['instance']
			m['pos'] = DOORS.get(inside)
		if not m['pos'] and (real or not m['stops']) and not inside:
			guess.append('where')
		# "what" is an objective we cannot name; two stops that share a name (the sack item and the
		# sack you click) are one thing named once, and an area has no name to lose
		if any(not s['label'] and not s.get('area') and not s.get('have') for s in m['stops']):
			guess.append('what')
		task = {'kind': 'do', 'pos': m['pos'], 'guess': guess, 'inside': inside,
		        'text': f"{title}: " + (', '.join(names) if names else WORDS['words'].get(str(q['id']), 'objective not recorded yet'))}
		task['text'] = WORDS['texts'].get(task['text'], task['text'])
		if m['items']:
			task['items'] = m['items']
		work = step_kind(q, [st.get('work') for st in m['stops']])
		if work:
			task['work'] = work
		if m['elite']:
			task['elite'] = m['elite']
			out[0]['elite'] = out[0].get('elite') or m['elite']   # the pickup says so too
		out.append(task)
	# Reputation goals come last: a counter with no place, done when the game says so.
	for g in db.rep_goals(q):
		task = {'kind': 'do', 'pos': None, 'guess': [] if g['faction'] else ['faction'],
		        'text': f"{title}: reach {g['standing']} with {g['name']}"}
		if g['faction']:
			task['repgoal'] = [g['faction'], g['points']]
		out.append(task)
	if not stops and not delivery and not q.get('objective_text') and q.get('recorded_objectives') is None:
		out[0]['guess'].append('objectives')  # nothing known about what it asks for

	ep = list(q.get('end_pos') or [])
	end_tags = q.get('end') or []
	guess = []
	if not ep:
		for t in end_tags:
			ep += db.where(t, home)
	if not ep and q.get('end_guess'):
		end_tags = q['end_guess']
		for t in end_tags:
			ep += db.where(t, home)
		guess.append('turn-in')
	end = centre(ep, home)
	if not end and q.get('instance') and q.get('end') and q['instance'] in DOORS:
		end, guess = DOORS[q['instance']], []   # we know who takes it, and they stand inside: the door
	if not end:
		end, guess = start, ['turn-in']   # not recorded yet: assume it goes back to the giver
		end_tags = q.get('start') or []
	taker = next((db.name(t) for t in end_tags if db.name(t)), None)
	out.append({'kind': 'turnin', 'pos': end, 'guess': guess, 'text': f"Turn in {title}" + (f" to {taker}" if taker else '')})
	return out


CITIES = {1453, 1454, 1455, 1456, 1457, 1458}   # Stormwind, Orgrimmar, Ironforge, Thunder Bluff, Darnassus, Undercity


def work_map(db, q):
	"""The map a quest's objectives are on, when most of them agree on one."""
	maps = []
	for o in q.get('objectives') or []:
		kind, _, i = (o.get('target') or '').partition(':')
		if not i.isdigit():
			continue
		recs = []
		if kind == 'npc':
			recs = [db.npcs.get(int(i))]
		elif kind == 'object':
			recs = [db.objects.get(int(i))]
		elif kind == 'item':
			for src in ((db.items.get(int(i)) or {}).get('sources') or {}):
				k, _, j = src.partition(':')
				if j.isdigit():
					recs.append((db.npcs if k == 'npc' else db.objects).get(int(j)))
		for r in recs:
			if r and r.get('pos'):
				maps.append(r['pos'][0][0])
	if not maps:
		return None
	best = max(set(maps), key=maps.count)
	return best if maps.count(best) * 2 > len(maps) else None


def zone_of(db, q):
	"""The zone a quest belongs to: where AllTheThings files it, except a quest handed out in a
	capital city for work out in the world (To Steal From Thieves: Undercity, for Arathi),
	which belongs where the work is."""
	z = q.get('zone')
	if z in CITIES:
		w = work_map(db, q)
		if w and w not in CITIES:
			return w
	return z


# A zone's own levels are where its quests mostly sit; a few sit above them (the Barrens' level 27
# to 30 quests, Thousand Needles' goblin quests at 41 to 44, Stranglethorn's at 46 to 51). Until
# 0.50.99 those were dropped without a word, and the road ran dry where they would have carried
# it. A quest this many levels above a zone's top stays on its road, held back until you reach
# it; level 60 ones (legacy rewards, weekly events) stay out of every zone but the last.
WINDOW_SLACK = 6


def race_ok(q, races, faction):
	"""Is the quest open to a character of one of these races (an empty set: the whole faction)?"""
	return not q.get('races') or bool(races & set(q['races'])) or CLASSIC_RACES[faction] <= set(q['races'])


def start_races(st):
	"""The race ids of a start, as pick() reads them."""
	race = st.get('race_ids') or st['race']
	return set(race) if isinstance(race, (list, tuple, set)) else ({race} if race else set())


def pick(db, zone, race):
	"""race: a race id, a list of them (any one will do), a start from ZONES, or None for the
	whole faction."""
	if isinstance(race, dict):
		race = race.get('race_ids') or race.get('race')
	races = set(race) if isinstance(race, (list, tuple, set)) else ({race} if race else set())
	chosen, skipped = [], []
	for q in db.quests.values():
		flags = set(q.get('flags') or [])
		if zone_of(db, q) != zone['map'] or q.get('category') != 'Zones' or q.get('instance'):
			continue
		if flags & {'vanilla_only', 'repeatable', 'daily', 'event'} or q.get('in_client') is False:
			continue
		if q.get('open') is False:      # the live server was asked and has no such quest (questdb/tools/dungeons.py)
			skipped.append((q['id'], q.get('name'), 'closed on the live server'))
			continue
		# a class quest (a handful of classes) is the class pass's; one open to nearly every class
		# (Vile Familiars, all but warlocks: they get their own) is the road's, tagged cls below
		if q.get('faction') not in (zone['faction'], 'B') or narrow_class(q) or q.get('skill'):
			continue
		if not race_ok(q, races, zone['faction']):
			continue   # closed to this race (a list naming every race of the faction is no limit)
		lvl = q.get('level') or q.get('min_level') or 1
		if lvl < zone.get('min_level', 0):
			continue
		top = zone['max_level'] + WINDOW_SLACK
		if lvl > top or (q.get('min_level') or 1) > top or (lvl >= 60 and zone['max_level'] < 57):
			skipped.append((q['id'], q.get('name'), f'level {lvl}'))
			continue
		chosen.append(q)
	return chosen, skipped


# A quest whose work is in one zone but whose giver stands in another (Crown of Will: work in
# Alterac, handed out at Tarren Mill in Hillsbrad) belongs to both roads: the zone you stand in
# when you pick it up offers it, and the zone of its work carries its steps on (build_route's
# carry_outside, shown once it is in your log). Until 0.50.99 only the second half existed, so
# no road ever offered 267 such quests and every chain behind them stayed shut.
HOST_LEVELS = 6        # a zone hosts a quest up to this many levels above its own top
HOST_LEVELS_START = 2  # ... a starting zone only a little: a level 20 errand (The Ashenvale Hunt, given in
                       # Mulgore) must not stretch a level 12 road out to 20 with a gap in the middle
SIDE_CITIES = {'H': {1454, 1456, 1458}, 'A': {1453, 1455, 1457}}   # a side's own capitals: the other side's is never on its road
FOLLOW_LEVELS = 10     # ... and carries what follows one of its quests up to this many above

_HOSTED = {}
_ROUTED = {}    # side -> {quest id: the zone key whose road carries it}
_TOWNS = {}     # (side, zone key) -> the capitals that hand out quests for this zone's work
_ORPHANS = {}   # side -> {zone key: {quest id}}: prerequisites no zone picks, carried by the zone whose quest waits on them


def hosted_index(db):
	"""{side: {host zone key: {quest id: the zone key whose work it is}}}: for each zone of a
	side, the quests of other zones that are handed out on its map."""
	if _HOSTED:
		return _HOSTED
	by_map = {'H': {}, 'A': {}}
	for key, zone in ZONES.items():
		for st in zone['starts'].values():
			by_map[st.get('faction', zone['faction'])].setdefault(zone['map'], key)
	routed = _ROUTED
	routed.update({'H': {}, 'A': {}})      # side -> quest id -> the zone key whose road carries it
	dropped = {'H': set(), 'A': set()}   # side -> quests a hand fix took off a road: no road picks them back up
	for side in by_map:
		_HOSTED[side] = {}
		_ORPHANS[side] = {}
	for key, zone in ZONES.items():
		for race, st in zone['starts'].items():
			side = st.get('faction', zone['faction'])
			z = zone_for(zone, st)
			fkey = st.get('fixes', key)
			fx = load_fixes(fkey)
			added = {int(i) for i in fx.get('add') or {}}
			quests, _ = pick(db, z, st.get('race_ids') or st['race'])
			dropped[side] |= {int(i) for i in fx.get('drop') or {}} | {int(i) for i in fx.get('stop') or {}}
			for q in fix_quests(db, quests, fx, fkey):
				routed[side].setdefault(q['id'], key)
				t = tasks_for(q, db, z['map'])
				pos = t[0]['pos'] if t else None
				if not pos or pos[0] == z['map']:
					continue
				if any(pos[0] == h['map'] and math.dist(pos[1:], h['at']) <= h['radius'] for h in z.get('hubs') or []):
					continue   # a hub of this zone's own (a capital's gate): the zone offers it itself
				host = by_map[side].get(pos[0])
				if q['id'] in added:
					# a hand fix put it on this road: no other zone offers it, but a capital it is picked up
					# in still counts as a town of the road (the city errands)
					if not host and pos[0] in SIDE_CITIES[side]:
						_TOWNS.setdefault((side, key), set()).add(pos[0])
					continue
				if host and host != key:
					_HOSTED[side].setdefault(host, {}).setdefault(q['id'], key)
				elif not host and pos[0] in SIDE_CITIES[side]:
					_TOWNS.setdefault((side, key), set()).add(pos[0])
	# A prerequisite that no zone's window takes (Return to Troyas, level 48, handed out in
	# Teldrassil; a Darnassus errand for Azshara) leaves every quest after it shut for good.
	# The zone whose quest waits on it carries it, picked up where its giver stands.
	for side in ('H', 'A'):
		have = routed[side]
		todo = list(have)
		while todo:
			c = db.quests[todo.pop()]
			owner = have[c['id']]
			pre = [p for p in c.get('pre') or [] if p != c['id'] and db.quests.get(p, {}).get('faction') in (None, 'B', side)]
			if c.get('pre_required') and any(p in have for p in pre):
				continue          # any one will do, and one is already on a road
			for p in pre:
				if p in have or p in dropped[side] or not orphan_ok(db.quests.get(p), side):
					continue      # (a dropped one stays dropped: Two Halves Become One came back onto the
					              # Horde's Western Plaguelands road as an orphan)
				have[p] = owner
				_ORPHANS[side].setdefault(owner, set()).add(p)
				note_giver(side, owner, p, db, by_map)
				todo.append(p)
	# And the quests that follow a routed one but sit outside every window (Morrowgrain Research's
	# next part, handed out in Darnassus at level 50): the zone that carries the quest before
	# them carries them, so a chain does not stop at the zone's own top.
	follow = {}
	for q in db.quests.values():
		for p in q.get('pre') or []:
			follow.setdefault(p, []).append(q['id'])
	for side in ('H', 'A'):
		have = routed[side]
		todo = list(have)
		while todo:
			c = todo.pop()
			owner = have[c]
			for qid in sorted(follow.get(c, ())):
				q = db.quests[qid]
				if qid in have or qid in dropped[side] or not orphan_ok(q, side):
					continue
				if max(q.get('level') or 1, q.get('min_level') or 1) > ZONES[owner]['max_level'] + FOLLOW_LEVELS:
					continue
				pre = [p for p in q.get('pre') or [] if p != qid and db.quests.get(p, {}).get('faction') in (None, 'B', side)]
				need = min(q.get('pre_required') or len(pre), len(pre))
				if sum(1 for p in pre if p in have) < need:
					continue          # waits on something no road carries: it would stay shut
				have[qid] = owner
				_ORPHANS[side].setdefault(owner, set()).add(qid)
				note_giver(side, owner, qid, db, by_map)
				todo.append(qid)
	return _HOSTED


def note_giver(side, owner, qid, db, by_map):
	"""Where an orphan or follower quest of this zone is handed out, when that is not the zone's
	own map: a capital becomes a hub of the zone (its pickup stands where the road starts); another
	zone's map is that zone's to offer it (hosted), never a hub: the whole map would otherwise count
	as this zone's own ground and the quest would stand on two roads."""
	t = tasks_for(db.quests[qid], db, ZONES[owner]['map'])
	pos = t[0]['pos'] if t else None
	if not pos or pos[0] == ZONES[owner]['map']:
		return
	host = by_map[side].get(pos[0])
	if host and host != owner:
		_HOSTED[side].setdefault(host, {}).setdefault(qid, owner)
	elif not host and pos[0] in SIDE_CITIES[side]:
		_TOWNS.setdefault((side, owner), set()).add(pos[0])


def orphan_ok(q, side):
	"""Can this quest be a pickup on a road of this side at all? (A dungeon quest, a class or
	profession quest, one the game keeps closed or repeats is not a step a road asks for.)"""
	if not q or q.get('faction') not in (None, 'B', side):
		return False
	if set(q.get('flags') or []) & {'vanilla_only', 'repeatable', 'daily', 'event'}:
		return False
	if q.get('in_client') is False or q.get('open') is False or q.get('set_aside'):
		return False
	if q.get('instance') or q.get('classes') or q.get('skill'):
		return False
	return bool(q.get('start_pos'))


def hosted_for(db, key, side, z, st, have):
	"""The quests of other zones that are handed out on this zone's map, open to this start's
	race, for this zone's road to offer. [] when there are none."""
	races = start_races(st)
	out = []
	for qid, owner in sorted(hosted_index(db)[side].get(key, {}).items()):
		q = db.quests[qid]
		if qid in have or not race_ok(q, races, z['faction']):
			continue
		reach = HOST_LEVELS_START if z['max_level'] <= START_ZONE_MAX else HOST_LEVELS
		if max(q.get('level') or 1, q.get('min_level') or 1) > z['max_level'] + reach:
			continue
		out.append(q)
	for qid in sorted(_ORPHANS[side].get(key, ())):
		q = db.quests[qid]
		if qid not in have and race_ok(q, races, z['faction']) and q not in out:
			out.append(q)
	return out


def town_hubs(db, key, side, z, pos):
	"""A zone's quests handed out in a capital (the Stormwind quests for Duskwood) are picked up
	there: the capital counts as a hub of the zone, standing where the road starts, so the road
	orders them with the zone and the step keeps the capital's own spot for the arrow."""
	hosted_index(db)
	have = {h['map'] for h in z.get('hubs') or []}
	towns = sorted(m for m in _TOWNS.get((side, key), ()) if m not in have and m != z['map'])
	if not towns or not pos:
		return z
	at = pos     # the start as a spot on the zone's own map (the Bulwark is on Tirisfal's: its raw
	             # numbers put the capital's stand-in somewhere else in the Plaguelands)
	for h in z.get('hubs') or []:
		if pos[0] == h['map'] and math.dist(pos[1:], h['at']) <= h['radius']:
			at = [z['map']] + list(h['as'])
	hubs = list(z.get('hubs') or []) + [{'map': m, 'at': [50.0, 50.0], 'radius': 100.0, 'as': list(at[1:]), 'town': True} for m in towns]
	return dict(z, hubs=hubs)


def npcs_of(q, field):
	return {int(t.split(':')[1]) for t in q.get(field) or [] if t.startswith('npc:')}


def at_hand(db, zone, tasks, outside):
	"""The quests of this zone handed out somewhere else by the person you hand the part before
	it to, on this road (Innkeeper Farley in Goldshire takes part 4 of The Legend of Stalvan and
	gives part 5). The road stands there anyway, so it offers the quest there instead of
	leaving it to whoever happens to have it; before,
	such quests rode along hidden and 31 chains behind them (Stalvan, Parts for Kravel,
	Goblin Sponsorship, The Ancient Orokai) stayed shut on every road. A quest another zone's
	road offers (hosting) stays that road's."""
	side = zone.get('faction')
	elsewhere = set()
	for host, hq in (hosted_index(db)[side] if side in ('H', 'A') else {}).items():
		top = ZONES[host]['max_level'] + (HOST_LEVELS_START if ZONES[host]['max_level'] <= START_ZONE_MAX else HOST_LEVELS)
		starts = [st for st in ZONES[host]['starts'].values() if st.get('faction', ZONES[host]['faction']) == side]
		elsewhere |= {q for q in hq if max(db.quests[q].get('level') or 1, db.quests[q].get('min_level') or 1) <= top
		              and any(race_ok(db.quests[q], start_races(st), side) for st in starts)}   # what hosted_for keeps
	kept, grew = set(), True
	while grew:
		grew = False
		for i in sorted(outside - kept):
			q = db.quests[i]
			if i in elsewhere:
				continue
			# the part before it is handed in to its giver, on this road: the chain goes on there
			# (and a pace that cuts that part cuts this one with it, pace.py's chain rule)
			ways = [p for p in q.get('pre') or [] if p in tasks and (p not in outside or p in kept)]
			if any(npcs_of(q, 'start') & npcs_of(db.quests[p], 'end') for p in ways):
				kept.add(i)
				grew = True
	# and one no other road offers at all is this road's to send you for, a trip like a town
	# stop (Kirith from the Fallen Hero in the Swamp of Sorrows for the Blasted Lands; The Swarm
	# Grows from Korran at the Crossroads for Thousand Needles): left to ride along hidden, the
	# chain behind it opened only for whoever found it on their own
	return kept | {i for i in outside - elsewhere if not (db.quests[i].get('start') and all(t.startswith('item:') for t in db.quests[i]['start']))}


_SIZES = None


def map_row(mapid):
	"""A map's row of route/map_sizes.json (route/map_sizes.py), or None when it has none."""
	global _SIZES
	if _SIZES is None:
		try:
			with open(MAP_SIZES, encoding='utf-8') as fh:
				_SIZES = {int(k): v for k, v in json.load(fh)['maps'].items()}
		except OSError:
			_SIZES = {}
	return _SIZES.get(int(mapid))


def map_size(mapid):
	"""(yards across, yards down) of a map, or None when it has no size on record."""
	row = map_row(mapid)
	return row and row[:2]


def world_of(pos):
	"""A spot [map, x, y] -> (continent, world x, world y) from the map's box, or None."""
	row = map_row(pos[0])
	if not row or len(row) < 7:
		return None
	cont, x0, y0, x1, y1 = row[2:7]
	return cont, x1 - pos[2] / 100 * (x1 - x0), y1 - pos[1] / 100 * (y1 - y0)


def yards_apart(a, b):
	"""Yards between two spots: on one map by its size, on two maps of one continent by their
	boxes in the world (Fandral in Darnassus and on Teldrassil's map are one man 5 yards apart).
	None when neither tells."""
	if not a or not b:
		return None
	if a[0] == b[0]:
		size = map_size(a[0])
		return size and math.hypot((a[1] - b[1]) * size[0] / 100, (a[2] - b[2]) * size[1] / 100)
	wa, wb = world_of(a), world_of(b)
	if not wa or not wb or wa[0] != wb[0]:
		return None
	return math.dist(wa[1:], wb[1:])


def order(db, zone, start, quests, fx=None, key='', pull=TURNIN_PULL):
	fx = fx or {}
	home = zone['map']
	tasks, no_giver = {}, []
	for q in quests:
		t = tasks_for(q, db, home)
		if t is None:
			no_giver.append(q['id'])
		else:
			tasks[q['id']] = t
	# A quest you pick up in another zone is not this route's to send you for. It is
	# listed under the draft; what follows from it stays in, marked.
	hubs = zone.get('hubs') or []

	def as_home(pos):
		"""A spot in a hub on another map (the Bulwark), as the place on this map it stands for."""
		for h in hubs:
			if pos and pos[0] == h['map'] and math.dist(pos[1:], h['at']) <= h['radius']:
				return [home] + list(h['as'])
		return pos
	added = {int(i) for i in fx.get('add') or {}}   # a hand fix keeps these even if picked up elsewhere
	outside = {i for i, t in tasks.items() if t[0]['pos'] and as_home(t[0]['pos'])[0] != home and i not in added}
	outside -= at_hand(db, zone, tasks, outside)
	for i in outside:
		del tasks[i]
	for i, t in tasks.items():
		if any(p in outside for p in db.quests[i].get('pre') or []):
			t[0] = dict(t[0], guess=list(t[0]['guess']) + ['needs a quest from outside the zone'])
	# (a fix for a class quest waits for the class pass, which puts those quests in after the road is ordered)
	fix_tasks(tasks, fx, key, later=outside | class_fixed(db, fx, tasks))
	ids = set(tasks)
	wait = {int(q): [int(p) for p in pre] for q, pre in (fx.get('wait') or {}).items()}
	for q, pre in wait.items():
		for i in [q] + pre:
			if i not in ids:
				raise FixError(f'{key}: wait names quest {i}, which is not in the route')
	# How many of the route's quests each one opens, down its chain: of two quests that exclude
	# each other (Unnerving Silence or A Sacrifice in Vain), the road takes the one opening more.
	opens = {}

	def count_opens(qid, seen=()):
		if qid not in opens:
			kids = [k for k in db.later.get(qid, ()) if k in ids and k not in seen and k != qid]
			opens[qid] = len(kids) + sum(count_opens(k, seen + (qid,)) for k in kids)
		return opens[qid]
	rival = {i: [e for e in db.quests[i].get('exclusive') or [] if e in ids and e != i] for i in ids}
	done, accepted, progress = set(), set(), {i: 1 for i in ids}  # progress: index of next task
	here, level, xp = list(as_home(start)), zone.get('start_level', 1), 0
	stand = list(start)   # where the road really stands: `here` is that spot as this map sees it
	steps, stuck = [], []
	# The maps the road walks as one: its own and those of its hubs (Darnassus for Teldrassil, a
	# capital that hands out the zone's quests). A hub stands as one spot on the road's map; inside
	# it the road goes by the real yards, or every giver there tied and the road could cross the
	# city and come back (route flow check: Fandral, then Mydrannul 460 yards east, then
	# back to Fandral on Teldrassil Speed).
	zone_maps = {home} | {h['map'] for h in hubs}
	towns = {h['map'] for h in hubs if h.get('town')}
	home_size = map_size(home)
	unit = math.sqrt(home_size[0] * home_size[1]) / 100 if home_size else None   # yards in a map unit here

	def allowed(qid):
		q = db.quests[qid]
		if (q.get('min_level') or 1) > level:
			return False
		if (q.get('level') or 0) > level + REACH + 1:    # the addon would hold it back here (one more if
			return False                                   # the road takes it on the spot: G.EARLY)
		pre = [p for p in q.get('pre') or [] if p in ids]
		need = q.get('pre_required') or len(pre)
		if sum(1 for p in pre if p in done) < min(need, len(pre)):
			return False
		if any(p not in done for p in wait.get(qid, ())):   # a hand fix: these first
			return False
		return not any(e in done or e in accepted for e in q.get('exclusive') or [])

	def ready():
		"""Quests in the log with nothing left but the turn-in."""
		return sum(1 for i in accepted if tasks[i][progress[i]]['kind'] == 'turnin')

	def apart(a, b):
		"""Real yards between two spots, when both are on the road's maps."""
		if a and b and a[0] in zone_maps and b[0] in zone_maps:
			return yards_apart(a, b)
		return None

	def leg(a, b):
		"""Map units of walking from spot a to spot b."""
		if not a or not b:
			return 5.0  # place unknown: slot it in near wherever we are
		ha, hb = as_home(a), as_home(b)
		if ha[0] != hb[0]:
			return OTHER_MAP
		c = math.dist(ha[1:], hb[1:])
		if a[0] != b[0] and a[0] != home and b[0] != home:
			# from one hub to another (Darnassus to Ironforge for Azshara): both stand for the road's
			# start, so they read 0 apart, and the road went back and forth across the sea 12 times. A trip, or the walk when it is shorter.
			yd = apart(a, b)
			return min(OTHER_MAP, yd / unit) if yd is not None and unit else OTHER_MAP
		if a[0] != b[0] and (a[0] in towns or b[0] in towns):
			# to or from a capital that only stands in for the road's start: a real trip, never the 0 its
			# stand-in spot reads (Ironforge, the Syndicate camp, Ironforge, the camp,
			# Ironforge on the Alterac road)
			yd = apart(a, b)
			return min(OTHER_MAP, yd / unit) if yd is not None and unit else OTHER_MAP
		if unit and (a[0] != home or b[0] != home):   # in a hub, or going to or from one
			yd = apart(a, b)
			if yd is not None:
				c = yd / unit if a[0] == b[0] else min(c, yd / unit)
		return c

	def cost(pos):
		return leg(stand, pos)

	def near(a, b):
		"""Standing at it: within PICKUP_HERE yards. Two spots the map boxes can't put on one
		continent are not near, whatever spot a hub stands for (Calder Gray in
		Undercity counted as standing beside Kravel in the Shimmering Flats)."""
		if not a or not b:
			return False
		yd = yards_apart(a, b)
		if yd is not None:
			return yd <= PICKUP_HERE
		if map_row(a[0]) and map_row(b[0]):
			return False
		ha, hb = as_home(a), as_home(b)   # a map with no size on record
		return ha[0] == hb[0] and math.dist(ha[1:], hb[1:]) <= PICKUP_HERE_UNITS

	def at_giver(pos):
		return near(stand, pos)

	nest = zone.get('nest')
	top = min(zone.get('cap', zone['max_level'] + 2), 60)   # the climb's end (see the gap note below)
	# A capital's pickups for this zone come first, in the capital: the road begins there when one
	# is open at the start, and leaves when the city is done.
	first = sorted((db.quests[i].get('level') or 0, i) for i in ids
	               if tasks[i][0]['pos'] and tasks[i][0]['pos'][0] in towns)

	def in_nest(pos):
		pos = as_home(pos)
		return bool(nest and pos and pos[0] == home and math.dist(pos[1:], nest['at']) <= nest['radius'])

	for _, i in first:
		if allowed(i) and (db.quests[i].get('level') or 0) <= level + REACH:
			stand = list(tasks[i][0]['pos'])
			here = list(as_home(stand))
			break
	while len(done) < len(ids):
		best, open_tasks = None, []
		for qid in ids - done:
			if qid in accepted:
				open_tasks.append((qid, tasks[qid][progress[qid]]))
			elif allowed(qid):
				open_tasks.append((qid, tasks[qid][0]))
		nest_busy = any(in_nest(t['pos']) for _, t in open_tasks)
		for qid, t in open_tasks:
			c = cost(t['pos'])
			if nest_busy and t['pos'] and not in_nest(t['pos']) and not at_giver(t['pos']):
				c += 100                        # starting area first, then the wider zone (not what stands beside you:
				                                # Seer Graytongue's Rite of Strength while you hand him Rites of the Earthmother)
			if t['kind'] in ('accept', 'do'):
				q = db.quests[qid]
				free, per = (START_LEVEL_FREE, START_LEVEL_COST) if zone['max_level'] <= START_ZONE_MAX else (LEVEL_FREE, LEVEL_COST)
				hard = (q.get('level') or (q.get('min_level') or level) + 2) - level - free
				away = not at_giver(t['pos']) or len(accepted) >= PICKUP_LOG
				if t['kind'] == 'accept' and away and (q.get('level') or 0) > level + REACH:
					continue                    # one level past the addon's reach is only for a pickup on the spot
				if t['kind'] == 'do' and t['pos'] and (q.get('level') or 0) > level + REACH and level < top:
					continue                    # taken early, its work waits until it is within reach (
					                            # 246 steps sent you at mobs 5 levels up, Miner Hackett at 23);
					                            # work with no place (an item you make) is no fight
				if (t['kind'] == 'do' and t['pos']) or (t['kind'] == 'accept' and away):
					c += max(0, hard) * per     # too hard for now: later (the pickup itself, unless you stand there;
					                            # work with no place on record is done where you are)
			if t['kind'] == 'accept' and len(accepted) >= LOG_MAX:
				continue                        # the log is full: hand something in first
			if t['kind'] == 'accept':
				if rival[qid]:                  # the branch that opens less waits (and closes)
					c += 25 * max(0, max(count_opens(e) for e in rival[qid]) - count_opens(qid))
				if c > LEASH:
					c += 12 * ready()           # don't wander off holding finished quests
			elif t['kind'] == 'turnin':
				c *= pull                       # handing in beats starting something new, unless it is a trek
			if best is None or c < best[0]:
				best = (c, qid, t)
		if best is None:
			if not (steps and steps[-1].get('gap')):
				climb = level        # where this climb started, if it turns out to lead nowhere
			level += 1  # nothing open at this level: the route would have to grind here
			if level > min(zone.get('cap', zone['max_level'] + 2), 60):
				# the branch you didn't take (its rival is done) is no failure, just closed to you
				stuck = sorted(i for i in ids - done if not any(e in done or e in accepted for e in db.quests[i].get('exclusive') or []))
				# nothing opened at the top of the climb: no "grind to 62" at the end of the road
				if steps and steps[-1].get('gap'):
					steps.pop()
				level = climb
				break
			gap = {'kind': 'note', 'text': f'Nothing is open until level {level}: quest nearby, or head on and come back.', 'pos': None,
			       'guess': ['gap'], 'quest': None, 'level': level, 'gap': level}
			if steps and steps[-1].get('gap'):
				steps[-1] = gap                 # one note for the whole climb, not one per level
			else:
				steps.append(gap)
			continue
		_, qid, t = best
		step = dict(t, quest=qid, level=level)
		if db.quests[qid].get('classes'):
			step['cls'] = sorted(db.quests[qid]['classes'])   # shown to those classes only; a main-road step all the same
		steps.append(step)
		if t['pos']:
			here, stand = list(as_home(t['pos'])), list(t['pos'])
		if t['kind'] == 'accept':
			accepted.add(qid)
		elif t['kind'] == 'turnin':
			accepted.discard(qid)
			done.add(qid)
			xp += quest_xp(db.quests[qid].get('level') or level, db.quests[qid].get('xp'))
			while level < 60 and xp >= XP_TO_NEXT[level]:
				xp -= XP_TO_NEXT[level]
				level += 1
		if t['kind'] != 'turnin':
			progress[qid] += 1 if t['kind'] == 'do' else 0
	steps = take_early(db, steps, ids, wait, leg, near, REACH + 1)
	fix_notes(steps, fx, key)
	return steps, no_giver, stuck, sorted(outside)


def take_early(db, steps, ids, wait, leg, near, over):
	"""Walking back for a pickup you stood at before is a wasted leg: a nearest-first road can
	leave a giver behind because something else was a step closer (route flow check:
	Lakeshire on Redridge, Darcy and Barkeep Daniels, out to Hilary and Foreman Oslow, and back
	to Chef Breanna, 80 yards from the barkeep, for Redridge Goulash). Each pickup moves to the
	first time the road stood within PICKUP_HERE yards of its giver, if it was open to you then
	(level, the quests before it handed in, no rival taken; at most `over` levels above you) with
	room in the log, and only when that saves walking. A quest with no work that is handed in
	where it is picked up stays where it is: taken early it would ride in the log until the road
	came back to hand it in."""
	for _ in range(3):
		moved = False
		j = 0
		while j < len(steps):
			s = steps[j]
			if s['kind'] != 'accept' or not s.get('pos') or not s.get('quest'):
				j += 1
				continue
			to = earlier_spot(db, steps, j, ids, wait, leg, near, over)
			if to is None:
				j += 1
				continue
			steps.insert(to + 1, dict(steps.pop(j), level=steps[to]['level']))
			moved = True
			j += 1
		if not moved:
			break
	return steps


def earlier_spot(db, steps, j, ids, wait, leg, near, over):
	"""The step after which pickup steps[j] goes instead, or None."""
	s = steps[j]
	qid, pos = s['quest'], s['pos']
	q = db.quests[qid]
	if not any(t.startswith(('npc:', 'object:')) for t in q.get('start') or []):
		return None      # a quest from a drop starts where you kill for it, not where you stood
	own = [k for k in range(j + 1, len(steps)) if steps[k].get('quest') == qid]
	if not any(steps[k]['kind'] == 'do' for k in own):
		# nothing to do but carry it: early only when it is handed in somewhere else (Trail Assist
		# from Galvinquam to Marn Euhorn across Hyjal), where it rides along for free
		ends = [steps[k] for k in own if steps[k]['kind'] == 'turnin' and steps[k].get('pos')]
		if not ends or near(ends[0]['pos'], pos):
			return None
	walked = [k for k in range(len(steps)) if steps[k].get('pos')]
	before = next((k for k in reversed(walked) if k < j), None)
	after = next((k for k in walked if k > j), None)
	if before is None:
		return None
	saves = leg(steps[before]['pos'], pos) + (leg(pos, steps[after]['pos']) - leg(steps[before]['pos'], steps[after]['pos']) if after is not None else 0)
	pre = [p for p in q.get('pre') or [] if p in ids]
	need = min(q.get('pre_required') or len(pre), len(pre))
	rivals = set(q.get('exclusive') or [])
	handed, log, best = set(), set(), None
	for k in range(j):
		st = steps[k]
		if st['kind'] == 'accept' and st.get('quest'):
			if st['quest'] in rivals:
				return None
			log.add(st['quest'])
		elif st['kind'] == 'turnin' and st.get('quest'):
			log.discard(st['quest'])
			handed.add(st['quest'])
		if best is not None or not st.get('pos') or k == before or not near(st['pos'], pos):
			continue
		level = st.get('level') or 1
		if (q.get('min_level') or 1) > level or (q.get('level') or 0) > level + over:
			continue
		if sum(1 for p in pre if p in handed) < need or any(p not in handed for p in wait.get(qid, ())):
			continue
		if len(log) >= PICKUP_LOG:
			continue
		nxt = next((m for m in walked if m > k), None)
		extra = leg(st['pos'], pos) + (leg(pos, steps[nxt]['pos']) - leg(st['pos'], steps[nxt]['pos']) if nxt is not None else 0)
		if saves - extra > 1.0:
			best = k
	if best is None:
		return None
	# the log stays within LOG_RIDE all the way to where the pickup was
	log = set()
	for k in range(j):
		st = steps[k]
		if st['kind'] == 'accept' and st.get('quest'):
			log.add(st['quest'])
		elif st['kind'] == 'turnin' and st.get('quest'):
			log.discard(st['quest'])
		if k >= best and len(log) + 1 > LOG_RIDE:
			return None
	return best


def parts_of(db, steps):
	"""{quest id: (n, of)} for quests in this route that share a name, in the order of their
	chain (the one with the fewest quests before it is part 1). 'The Corrupter' is five. Versions
	for other classes are not parts: Vile Familiars is one quest for most classes and a chain of
	two for warlocks, so neither reads "1 of 3"."""
	ids = {s['quest'] for s in steps if s['quest']}
	groups = {}
	for i in ids:
		q = db.quests.get(i, {})
		groups.setdefault((q.get('name'), tuple(sorted(q.get('classes') or []))), []).append(i)

	def depth(i, seen=()):
		pre = [p for p in db.quests.get(i, {}).get('pre') or [] if p != i and p not in seen]
		return 1 + max((depth(p, seen + (i,)) for p in pre), default=0)
	out = {}
	for (name, _), lst in groups.items():
		if name and len(lst) > 1:
			for n, i in enumerate(sorted(lst, key=lambda i: (depth(i), i)), 1):
				out[i] = (n, len(lst))
	return out


_FIRST = None
_SUMMONS = None


def summoned_at(db, q, ob, home):
	"""A target nobody stands at because something calls it (cMaNGOS scripts, summons.json): it comes
	where the call happens. Taking the quest calls the Daggerspine Marauder to Shakes O'Breen."""
	global _SUMMONS
	if _SUMMONS is None:
		p = os.path.join(ROOT, 'questdb', 'data', 'summons.json')
		_SUMMONS = json.load(open(p, encoding='utf-8')) if os.path.exists(p) else {}
	k, _, i = ob['target'].partition(':')
	if k != 'npc':
		return None
	for by in (_SUMMONS.get(i) or {}).get('by') or []:
		if by.get('how') == 'quest_start' and by.get('of') == q['id']:
			return centre(list(q.get('start_pos') or []), home)
		if by.get('how') == 'quest_end' and by.get('of') == q['id']:
			return centre(list(q.get('end_pos') or []), home)
	return None


def first_of(q):
	"""What to do before a quest's target shows up (Verog only comes once the Kolkar die), from
	questdb/data/summon-hints.json (questdb/tools/read_summons.py, cMaNGOS scripts)."""
	global _FIRST
	if _FIRST is None:
		p = os.path.join(ROOT, 'questdb', 'data', 'summon-hints.json')
		_FIRST = json.load(open(p, encoding='utf-8')) if os.path.exists(p) else {}
	return _FIRST.get(str(q)) if q else None


def step_fields(s):
	"""Lua fields for item starts, items to bring and reputation counters."""
	out = []
	if s['kind'] == 'do' and (s.get('first') or first_of(s.get('quest'))):
		out.append('first = ' + lua_str(s.get('first') or first_of(s.get('quest'))))
	if s.get('hand'):
		out.append('hand = {%d,%d}' % tuple(s['hand']))     # only with this in your bags: never a step by itself (Guide.lua handOf)
	if s.get('use'):
		out.append(f"use = {s['use']}")
		if s.get('thing'):
			out.append('thing = ' + lua_str(s['thing']))
		if s.get('drop'):
			out.append('drop = {' + ','.join(lua_str(n) for n in s['drop']) + '}')
		if s.get('drop_kind') == 'object':
			out.append('loot = true')
	if s.get('gap'):
		out.append(f"gap = {s['gap']}")         # the addon clears it once you reach that level
	if s.get('obj'):
		# true: a pickup you click where it stands. Words: the objective this do step is for,
		# so the card moves on when that one is done (a hand fix names it)
		out.append('obj = ' + (lua_str(s['obj']) if isinstance(s['obj'], str) else 'true'))
	if s.get('items'):
		out.append('items = {' + ','.join('{%d,%d}' % (i, n) for i, n in s['items']) + '}')
	if s.get('repgoal'):
		out.append('repgoal = {%d,%d}' % tuple(s['repgoal']))
	if s.get('made'):
		# the item is made by a trade or bought, so the step has no place to walk to (a hand fix says so)
		out.append('made = true')
	if s.get('elite'):
		out.append('elite = ' + lua_str(s['elite']))
	if s.get('work'):
		out.append('work = ' + lua_str(s['work']))
	if s.get('cls'):
		out.append('cls = {' + ','.join(str(c) for c in s['cls']) + '}')
		if s.get('opt'):
			out.append('opt = true')      # a class quest, an extra beside the road (the ledger and flow check leave it out)
		if s.get('stop'):
			out.append('stop = ' + lua_str(s['stop']))
	if s.get('races'):
		# only these races can take the quest: the addon passes over the step for everyone else, silently,
		# the way it passes over another class's (Guide.lua G.classCut)
		out.append('races = {' + ','.join(str(r) for r in s['races']) + '}')
		if not s.get('cls'):
			if s.get('opt'):
				out.append('opt = true')      # beside the road, like a class quest: the ledger and the zone choice leave it out
			if s.get('stop'):
				out.append('stop = ' + lua_str(s['stop']))
	if s.get('explore'):
		out.append('explore = true')
	if s.get('worth') and s['kind'] == 'accept':
		# what the quest pays and costs, for the addon to weigh at your level: its XP reward, the
		# kills it takes (each paying a mob's XP), seconds of work (no walking)
		# one number, not a table of three: 3,400 small tables were 300 KB held (G.worth unpacks it)
		a_, b_, c_ = s['worth']
		assert a_ < 10 ** 6 and b_ < 1000 and c_ < 10 ** 5, s['worth']
		out.append('w = %d' % (a_ * 10 ** 8 + b_ * 10 ** 5 + c_))
	if s.get('pace', 1) > 1:
		out.append(f"pace = {s['pace']}")
		out.append('cut = ' + lua_str(s['cut']))
		if s.get('cutby'):
			out.append(f"cutby = {s['cutby']}")
	return out


LEVEL_DANGER = 5   # the road itself goes up to 4 above you (G.REACH): only past that is it worth a mark
HOSTILE = {}
GUARD = re.compile(r'\b(guard|sentinel|sentry|watchman|defender|peacekeeper|warden|protector|patrol)\b', re.I)
TOWN_NEAR, TOWN_NPCS = 10.0, 2     # this many of the other side's guards within this many map units: their town


def hostile_spots(db, side):
	"""{map: [(x, y)]} for every npc of the opposite faction (not neutral ones) that has a spot."""
	other = 'A' if side == 'H' else 'H'
	spots = {}   # guards only: a town's people don't hurt you, its guards do
	for rec in db.npcs.values():
		if rec.get('faction') == other and GUARD.search(rec.get('name') or ''):
			for m, x, y in rec.get('pos') or []:
				spots.setdefault(m, []).append((x, y))
	return spots


def danger_of(db, s, side, hostile):
	"""The route step's "danger" (kind, text) for the UI's small ember mark, or None.
	elite: the quest sends you against an elite. level: its mobs are LEVEL_DANGER or more above you.
	town: the step stands in the other side's town (towns of the opposite faction, many of
	its people within a few units), where their guards kill you on sight."""
	if s['kind'] != 'do' or not s.get('pos'):
		return None
	if s.get('elite'):
		return 'elite', f"Elite: {s['elite']}"
	q = db.quests.get(s.get('quest')) or {}
	if (q.get('level') or 0) - (s.get('level') or 0) >= LEVEL_DANGER:
		return 'level', f"Level {q['level']} mobs, you're about {s['level']}"
	m, x, y = s['pos']
	near = sum(1 for hx, hy in hostile.get(m, ()) if abs(hx - x) < TOWN_NEAR and abs(hy - y) < TOWN_NEAR
	           and math.dist((hx, hy), (x, y)) < TOWN_NEAR)
	if near >= TOWN_NPCS:
		return 'town', "Passes the other side's town: their guards will attack"
	return None


def read_doors():
	"""S.DOORS from addon/NakisEmber/Side.lua: {journal instance id: [map, x, y]}, one table for both."""
	with open(os.path.join(ROOT, 'addon', 'NakisEmber', 'Side.lua'), encoding='utf-8') as fh:
		body = re.search(r'S\.DOORS = \{(.*?)\n\}', fh.read(), re.S).group(1)
	return {int(i): [int(m), float(x), float(y)] for i, m, x, y in
	        re.findall(r'\[(\d+)\] = \{ (\d+), ([\d.]+), ([\d.]+) \}', body)}


DOORS = read_doors()
REAL_GUESS = ('where', 'what', 'turn-in', 'objectives', 'faction')


def real_guess(s):
	"""The in-game "best guess" flag: only data we could not confirm. A level gap or a quest handed out
	outside the zone is a note about the route, not a doubt about where to go."""
	return any(g in REAL_GUESS for g in s['guess'])


def lua_str(s):
	return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'


SIDE_NAME = {'H': 'Horde', 'A': 'Alliance'}


def route_file(zone, side):
	"""Route_<Zone>.lua for the Horde, Route_<Zone>_Alliance.lua for the Alliance."""
	return f"Route_{re.sub(r'[^A-Za-z0-9]', '', zone['name'])}" + ('_Alliance' if side == 'A' else '') + '.lua'


def write(db, zone_key, zone, routes, skipped, roads=None, views=None, side='H'):
	os.makedirs(os.path.join(HERE, 'out'), exist_ok=True)
	other = SIDE_NAME['A' if side == 'H' else 'H']
	lua = [f"-- Made by route/build_route.py from questdb. Do not edit by hand.",
	       f"-- Planned from the quest database and checked by a program. Steps marked guess are not confirmed yet.",
	       "local _, NR = ...",
	       f"-- {SIDE_NAME[side]} routes only: a character of the other side never loads them (saves memory).",
	       f'if UnitFactionGroup and UnitFactionGroup("player") == "{other}" then return end',
	       "NR.routes = NR.routes or {}"]
	summary = {}
	for race, (steps, no_giver, stuck, outside) in routes.items():
		md = [f"# {zone['name']}, {race}: route draft", '',
		      '_Made by `route/build_route.py` from the quest database and checked by a program. '
		      'Levels are estimates. **guess** marks anything the data could not confirm._', '',
		      '| # | Lv | Step | Where | Guess |', '|---:|---:|---|---|---|']
		zv = (views or {}).get(race) or zone
		lua.append(f'NR.routes[{lua_str(zone_key + "-" + race)}] = {{ zone = {zone["map"]}, name = {lua_str(zone["name"])}, faction = {lua_str(zv["faction"])}, '
		           + (f'race = {lua_str(race)}, ' if zone['starts'][race]['race'] else '') + 'steps = {')
		parts = parts_of(db, steps)
		# one pool of steps (the Completionist road first), and for Speed and Balanced the
		# order they walk it in with the level the road expects at each step
		pool, index, seen = list(steps), {}, {}
		for i, s in enumerate(pool):
			index[step_key(s, seen)] = i
		used = {3: set(range(len(pool)))}
		here = {s['quest'] for s in pool if s.get('quest')} | {s['quest'] for road in ((roads or {}).get(race) or {}).values() for s in road if s.get('quest')}
		pace_lua, pace_md = [], []
		for p, road in sorted(((roads or {}).get(race) or {}).items()):
			seen, o, lv = {}, [], []
			for s in road:
				k = step_key(s, seen)
				if k not in index:
					index[k] = len(pool)
					pool.append(s)
				o.append(index[k] + 1)
				lv.append(s['level'])
			used[p] = {i - 1 for i in o}
			missing = [i for i in range(len(steps)) if steps[i]['kind'] != 'note' and not steps[i].get('opt') and i not in used[p]]   # a class step a slow road never reaches is simply not on it
			if missing:
				raise ValueError(f'{zone_key} {race}: pace {p} road lost steps {missing[:5]}')
			pace_lua.append(f'[{p}] = {{ o = {{{",".join(map(str, o))}}}, lv = {{{",".join(map(str, lv))}}} }}')
			wanted = {x['quest'] for x in road if x['kind'] == 'accept' and x['quest'] and x.get('pace', 1) <= p}
			pace_md.append(f"{PACES[p].title()} road: {len(wanted)} quests in its own order, ends at about level {road[-1]['level'] if road else 1}.")
		for n, s in enumerate(pool, 1):
			if n > len(steps):
				break
			only = [p for p in (1, 2, 3) if n - 1 in used.get(p, set(range(len(pool))))]
			s['_only'] = only if len(only) < 3 and s['kind'] == 'note' else None
		for n, s in enumerate(pool[len(steps):], len(steps) + 1):
			s['_only'] = [p for p in (1, 2) if n - 1 in used.get(p, set())]
		for n, s in enumerate(pool, 1):
			where = f"{s['pos'][1]}, {s['pos'][2]}" + ('' if s['pos'][0] == zone['map'] else f" (map {s['pos'][0]})") if s['pos'] else ''
			how = ' **elite: ' + s['elite'] + '**' if s.get('elite') else ''
			if s.get('use'):
				how = f" ({'loot' if s.get('drop_kind') == 'object' else 'kill'} {', '.join(s.get('drop') or ['?'])} for it, then use it)"
			mark = ' _(hand fix)_' if s.get('fixed') else ''
			if s.get('pace', 1) > 1:
				how += f" _({'Completionist only' if s['pace'] > 2 else 'not on Speed'}: {s['cut']})_"
			if n <= len(steps):
				md.append(f"| {n} | {s['level']} | {s['text']}{how}{mark} | {where} | {', '.join(s['guess'])} |")
			pos = '{%d,%s,%s}' % tuple(s['pos']) if s['pos'] else 'nil'
			extra = db.facts(s['quest'], here, side) if s['kind'] == 'accept' and s['quest'] else []
			if s['kind'] == 'turnin' and s['quest']:   # who takes it: the arrow can compare your height with theirs
				taker = next((int(t.split(':')[1]) for t in own_side(db.quests.get(s['quest']) or {}, db, side).get('end') or [] if t.startswith('npc:')), None)
				if taker:
					extra = extra + [f'tnpc = {taker}']
			if s['kind'] == 'accept' and s['quest'] in parts:
				extra = extra + ['part = {%d,%d}' % parts[s['quest']]]
			extra = extra + step_fields(s)
			if side not in HOSTILE:
				HOSTILE[side] = hostile_spots(db, side)
			hurt = danger_of(db, s, side, HOSTILE[side])
			if hurt:
				extra.append('danger = { kind = "%s", text = %s }' % (hurt[0], lua_str(hurt[1])))
			if s.get('_only'):
				extra.append('only = {' + ','.join(f'[{p}] = true' for p in s['_only']) + '}')
			lua.append(f"\t{{ k = {lua_str(s['kind'])}, q = {s['quest'] or 'nil'}, pos = {pos}, lv = {s['level']}, "
			           f"text = {lua_str(' '.join(s['text'].split()))}" + (', guess = true' if real_guess(s) else '')
			           + ''.join(', ' + e for e in extra) + ' },')
		lua.append('}' + (', paces = { ' + ', '.join(pace_lua) + ' }' if pace_lua else '') + ' }')
		quests = {s['quest'] for s in steps if s['quest']}
		guessed = sum(1 for s in steps if real_guess(s))
		md += ['', f"{len(quests)} quests, {len(steps)} steps, {guessed} of them with a guess. "
		       f"Ends at about level {steps[-1]['level'] if steps else 1}."] + ([''] + pace_md if pace_md else [])
		if no_giver:
			md += ['', 'Left out, giver not placed yet: ' + ', '.join(str(i) for i in no_giver)]
		if outside:
			md += ['', 'Picked up outside the zone, so not in this route: ' + ', '.join(f"{db.quests[i].get('name') or i}" for i in outside)]
		if stuck:
			md += ['', 'Never became available: ' + ', '.join(str(i) for i in stuck)]
		if skipped:
			md += ['', 'Left out as too high for this zone: ' + ', '.join(f"{n or i} ({why})" for i, n, why in skipped)]
		with open(os.path.join(HERE, 'out', f'{zone_key}-{race}.md'), 'w', encoding='utf-8', newline='\n') as fh:
			fh.write('\n'.join(md) + '\n')
		summary[race] = (len(quests), len(steps), guessed, steps[-1]['level'] if steps else 1)
	path = os.path.join(ROOT, 'addon', 'NakisEmber_Routes')
	os.makedirs(path, exist_ok=True)
	with open(os.path.join(path, route_file(zone, side)), 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('\n'.join(lua) + '\n')
	return summary


CHAINS = os.path.join(HERE, 'chain_cuts.json')


def load_chain_cuts(key):
	"""route/chain_cuts.json: {fixes key: {quest: [pace, the way in]}}, pickups whose way in
	another zone's road hides at a quicker pace (route/chains.py writes it). Cut to that pace,
	like a quest that follows a cut one in the same zone."""
	if not os.path.exists(CHAINS):
		return {}
	with open(CHAINS, encoding='utf-8') as fh:
		return {int(q): (int(v[0]), int(v[1])) for q, v in (json.load(fh).get(key) or {}).items()}


def load_repair(key):
	"""route/pace_repair.json: {zone fixes key: {quest: pace}}, quests that pace.py cut and the
	road needs back because a level would otherwise run dry (route/ledger.py finds those,
	route/pace_repair.py writes them). Regenerated whenever the data moves, so one that no
	longer matches the route is skipped, not an error."""
	if not os.path.exists(REPAIR):
		return {}
	with open(REPAIR, encoding='utf-8') as fh:
		return {int(q): int(p) for q, p in (json.load(fh).get(key) or {}).items()}


def mark_pace(db, zone, steps, fx):
	"""Put each quest's pace (route/pace.py) on its pickup step."""
	paces, middle = pacing.score(db, zone, steps, keep={int(i) for i in fx.get('add') or {}})
	# a quest the road needs back (pace_repair.json) moves to a quicker pace; a hand fix below wins
	for q, p in (fx.get('repair') or {}).items():
		if q in paces and p < paces[q]['pace'] and str(q) not in (fx.get('pace') or {}):
			paces[q].update(pace=p)
			if p == 1:
				paces[q].update(cut=None, cutby=None)
	# a hand fix may set a quest's pace: {"pace": {"97047": [2, "why, in the words the card shows"]}}.
	# A third value names the quest it follows: the guide then shows it at a quicker pace too once
	# that one is in your log or handed in (a follow-up of a quest you took anyway).
	for i, row in (fx.get('pace') or {}).items():
		q = int(i)
		if q not in paces:
			raise FixError(f"pace fix for {q}: that quest is not on this route")
		if not isinstance(row, list) or len(row) not in (2, 3):
			raise FixError(f"pace fix for {q}: write [pace, \"why\"] or [pace, \"why\", the quest it follows]")
		by = int(row[2]) if len(row) == 3 else None
		if by is not None and (by not in paces or by == q):
			raise FixError(f"pace fix for {q}: it follows {by}, which is not on this route")
		paces[q].update(pace=int(row[0]), cut=row[1], cutby=by)
	pull_heads(db, paces, fx)
	# a way in that another zone's road hides at this pace (route/chain_cuts.json) cuts it here too,
	# and what follows it on this road with it
	hand = {int(i) for i in fx.get('pace') or {}}
	for q, (p, by) in (fx.get('chain') or {}).items():
		if q in paces and paces[q]['pace'] < p and q not in hand:
			name = (db.quests.get(by) or {}).get('name') or str(by)
			paces[q].update(pace=p, cut=f"follows {name}", cutby=by)
	follow_cuts(db, paces, hand | {int(i) for i in fx.get('add') or {}})
	for s in steps:
		if s['kind'] == 'accept' and s.get('quest') in paces:
			s.update({k: v for k, v in paces[s['quest']].items() if k in ('pace', 'cut', 'cutby', 'rate', 'worth')})
	return paces, middle


def follow_cuts(db, paces, keep):
	"""pace.py's chain rule again, after the cuts that come from other zones: a quest is out
	wherever the one it follows is out (of several ways in, wherever the quickest is out)."""
	grew = True
	while grew:
		grew = False
		for q in paces:
			rec = db.quests.get(q) or {}
			pre = [p for p in rec.get('pre') or [] if p in paces and p != q]
			if not pre or q in keep:
				continue
			if (rec.get('pre_required') or len(rec.get('pre') or [])) < len(rec.get('pre') or []) or db.alternatives(rec.get('pre') or []):
				pre = [min(pre, key=lambda p: (paces[p]['pace'], p))]
			for p in pre:
				if paces[p]['pace'] > paces[q]['pace']:
					same = (db.quests.get(p) or {}).get('name') == rec.get('name')
					paces[q].update(pace=paces[p]['pace'], cut=f"follows {'the part before it' if same else (db.quests.get(p) or {}).get('name')}", cutby=p)
					grew = True


def pull_heads(db, paces, fx):
	"""A quest brought to a quicker pace (pace_repair.json, a hand fix) brings the quests it waits
	on with it, all the way up its chain: Agmond's Fate back on Speed is no use while Find Agmond,
	which opens it, stays a Balanced quest (flow check: 39 Speed pickups shut like that).
	Of several that each open it (any one will do), the quickest already there is enough."""
	fixed = {int(i) for i in fx.get('pace') or {}}
	todo = [q for q in paces]
	while todo:
		q = todo.pop()
		pace = paces[q]['pace']
		rec = db.quests.get(q) or {}
		pre = [p for p in rec.get('pre') or [] if p in paces and p != q]
		if not pre:
			continue
		need = rec.get('pre_required') or len(pre)
		if need < len(pre) or db.alternatives(pre):
			pre = [min(pre, key=lambda p: (paces[p]['pace'], p))]
		for p in pre:
			if paces[p]['pace'] > pace and p not in fixed:
				paces[p].update(pace=pace, cutby=None, cut=None if pace == 1 else f"opens {rec.get('name') or q}")
				todo.append(p)


PACES = {1: 'speed', 2: 'balanced'}
ELSEWHERE = 4   # a pace above Completionist: shown only when the quest is in your log


# Where each race's own capital is, for the class quests its trainers hand out there.
HOME_CITY = {1: 1453, 3: 1455, 4: 1457, 7: 1455, 2: 1454, 8: 1454, 6: 1456, 5: 1458}
CLASS_MAX = 3         # a quest open to more classes than this is not a class quest


def narrow_class(q):
	"""A class quest: open to a few classes only (the class pass places those)."""
	cl = q.get('classes') or []
	return 0 < len(cl) <= CLASS_MAX


START_MAX = 14   # the starting zones' top level: above it a capital's class quests belong to one open zone


def class_owner(lo, side):
	"""The zone key that carries a capital's class quest of minimum level lo above the starting
	zones: the first zone open to the whole side whose levels take it (a quest is on one road
	only, never twice)."""
	for key, z in ZONES.items():
		for st in z['starts'].values():
			if st.get('race') is None and st.get('faction', z['faction']) == side \
					and z.get('min_level', 0) <= lo <= z['max_level']:
				return key
	return None


def class_quests(db, zone, race_ids, key=None):
	"""[(quest, 'zone' | 'town')]: the class quests this route can carry, in level order. A giver
	standing in the zone is a step like any other; a giver in a capital is a town stop, attached
	where the level allows (the addon only shows a class step to that class, and Anvil's "Class
	steps" switch turns them all off). A giver in some other zone belongs to that zone's route.
	race_ids: the start's race ids, or None for a route open to the whole faction (then the quests
	closed to particular races stay out, and any capital of the faction will do)."""
	races = set(race_ids) if isinstance(race_ids, (list, tuple, set)) else ({race_ids} if race_ids else set())
	own = {HOME_CITY[r] for r in races if r in HOME_CITY}
	out = []
	for q in db.quests.values():
		cl = q.get('classes') or []
		if not cl or len(cl) > CLASS_MAX or q.get('set_aside') or q.get('instance') or q.get('skill'):
			continue
		flags = set(q.get('flags') or [])
		if flags & {'vanilla_only', 'repeatable', 'daily', 'event'} or q.get('in_client') is False or q.get('open') is False:
			continue
		if q.get('faction') not in (zone['faction'], 'B'):
			continue
		if q.get('races') and not races & set(q['races']) and not CLASSIC_RACES[zone['faction']] <= set(q['races']):
			continue
		lo = q.get('min_level') or q.get('level') or 1
		if lo < zone.get('min_level', 0) or lo > zone['max_level']:
			continue
		giver = (q.get('start_pos') or [None])[0]
		if not giver:
			continue
		if giver[0] == zone['map']:
			out.append((q, 'zone'))
		elif giver[0] in CITIES and giver[0] != zone['map']:
			if own:   # a race's own start zone: its own capital's quests, up to the starting zones' top level
				if giver[0] in own and lo <= START_MAX:
					out.append((q, 'town'))
			elif lo > START_MAX and class_owner(lo, zone['faction']) == key:
				out.append((q, 'town'))
	def depth(i, seen=()):
		pre = [p for p in (db.quests.get(i) or {}).get('pre') or [] if p != i and p not in seen and (db.quests.get(p) or {}).get('classes')]
		return 1 + max((depth(p, seen + (i,)) for p in pre), default=0)
	# level order, an earlier link of a chain before the next, the quest of the race's own capital first
	return sorted(out, key=lambda x: ((x[0].get('min_level') or 1), depth(x[0]['id']),
	                                  0 if x[1] == 'zone' or (x[0].get('start_pos') or [[0]])[0][0] in own else 1, x[0]['id']))


def class_pass(db, zone, steps, race_ids, key=None, fx=None, fkey=''):
	"""Put the class quests in, optional steps tagged cls = {class ids}, opt = true (and stop =
	"town" where the step stands in a capital). In a chain's order, each where it costs the least.
	fx: the route's hand fixes; the ones that name a class quest are applied here (a fix that names
	a class quest this pass does not place has gone stale, and stops the build like any other)."""
	have = {s['quest'] for s in steps if s['quest']}
	pool, chosen = [], []
	top = max((s.get('level') or 0 for s in steps), default=0)
	cands = [q for q, _ in class_quests(db, zone, race_ids)
	         if max(q.get('min_level') or 1, (q.get('level') or 0) - REACH) <= top]
	for q in cands:
		if q['id'] in have:
			continue
		# one of a pick-one set (race variants, either-or rewards), never both
		if any(e in have or e in chosen for e in q.get('exclusive') or []):
			continue
		# the quest has to be able to open: what it needs first is on this road (or this pass), or is
		# an earlier link of the same class chain (done on a lower road, a starting zone or a capital
		# visit; the game keeps the later link closed until then and the step shows its "after")
		pre = [p for p in q.get('pre') or [] if p != q['id']]
		need = min(q.get('pre_required') or len(pre), len(pre))
		if pre and sum(1 for p in pre if p in have or p in chosen or (db.quests.get(p) or {}).get('classes')) < need:
			continue
		t = tasks_for(q, db, zone['map'])
		if not t:
			continue
		if fx:
			held = {q['id']: t}
			fix_tasks(held, fx, fkey, only={q['id']})
			t = held[q['id']]
		chosen.append(q['id'])
		for x in t:
			x = dict(x, quest=q['id'], level=x.get('level') or 1, cls=sorted(q['classes']), opt=True)
			if x.get('pos') and x['pos'][0] in CITIES and x['pos'][0] != zone['map']:
				x['stop'] = 'town'
			pool.append(x)
	stale = class_fixed(db, fx or {}, have) - set(chosen)
	if stale:
		raise FixError(f'{fkey}: a fix names class quest(s) {sorted(stale)}, which this road does not carry')
	insert_cut(steps, pool, chosen, db, zone['map'])
	return len(chosen)


FULL_PAY = 5     # a quest pays its full reward up to this many levels above its own (the game's rule)
SIDE_RACES = {'H': {2, 5, 6, 8, 96}, 'A': {1, 3, 4, 7, 95}}   # with Forever's Skyborne (95 Alliance, 96 Horde)


def some_races(q, side):
	"""The race ids a quest is limited to, when that leaves out part of the side (a list naming every
	classic race of the side is no limit, see race_ok); else None."""
	races = set(q.get('races') or ())
	if not races or CLASSIC_RACES[side] <= races:
		return None
	return sorted(races)


def side_of(q):
	"""A quest's side. The data leaves `faction` empty for a few quests of Forever's own that name their
	races instead (Swelling Forces in Darkshore: dwarves, night elves, gnomes and Alliance Skyborne):
	races of one side only make it that side's."""
	f = q.get('faction')
	races = set(q.get('races') or ())
	if f is None and races:
		for side, mine in SIDE_RACES.items():
			if races <= mine:
				return side
	return f


def race_quests(db, zone, side, key=None):
	"""The quests of this zone that only some races of the side can take, in the order a chain runs,
	for a road open to the whole side. No road used to carry them: the level 10 errands that
	teach each race its first flight (Meats to Orgrimmar, A Swift Message, Honor Students,
	Supplying the Sepulcher) were left off the Barrens, Westfall, Loch Modan and Silverpine, and the
	legs handed out in the capital with them. A race's own start has its own already (pick).
	-> the zone's own (filed here, or filed under a capital and handed out on this map), then
	whatever follows them down the chain for the same races, wherever it is handed out."""
	routed = hosted_index(db) and _ROUTED[side]
	# a quest carried along a chain (hosted_index) is on that road only where the whole side can take
	# it: on a road open to the side race_ok leaves it off, so it is this pass's to place (Swelling
	# Forces after Return to Onu in Darkshore: dwarves, night elves, gnomes and Skyborne only)
	carried = {i for k, ids in _ORPHANS[side].items() for i in ids
	           if not any(start_races(st) for st in ZONES[k]['starts'].values())}
	mine = _ORPHANS[side].get(key, ())

	def fits(q):
		flags = set(q.get('flags') or [])
		if not some_races(q, side) or not set(q['races']) & SIDE_RACES[side]:
			return False
		if q['id'] in routed and q['id'] not in carried:
			return False
		if q.get('category') != 'Zones' or q.get('instance') or narrow_class(q) or q.get('skill') or q.get('set_aside'):
			return False
		if flags & {'vanilla_only', 'repeatable', 'daily', 'event'} or q.get('in_client') is False or q.get('open') is False:
			return False
		return side_of(q) in (side, 'B') and bool(q.get('start_pos'))
	out, ids = [], set()
	for q in sorted(db.quests.values(), key=lambda q: ((q.get('level') or 1), q['id'])):
		if not fits(q):
			continue
		lvl = q.get('level') or q.get('min_level') or 1
		if lvl < zone.get('min_level', 0) or lvl > zone['max_level'] + WINDOW_SLACK:
			continue
		filed = zone_of(db, q)
		if q['id'] in carried and q['id'] not in mine:
			continue      # the zone that carries its chain places it
		if q['id'] in mine or filed == zone['map'] or (filed in CITIES and q['start_pos'][0][0] == zone['map']):
			out.append(q)
			ids.add(q['id'])
	grew = True
	while grew:
		grew = False
		for q in sorted(db.quests.values(), key=lambda q: q['id']):
			pre = [p for p in q.get('pre') or [] if p != q['id']]
			if q['id'] in ids or not pre or not all(p in ids for p in pre) or not fits(q):
				continue
			if (q.get('level') or 1) > zone['max_level'] + FOLLOW_LEVELS:
				continue
			out.append(q)
			ids.add(q['id'])
			grew = True
	return out


def race_pass(db, zone, steps, side, fx=None, fkey='', key=None):
	"""Put the quests only some races can take onto a road open to the whole side: steps tagged
	races = {race ids}, opt = true (beside the road, like a class quest), each where it costs the
	least. The addon shows such a step to those races alone."""
	have = {s['quest'] for s in steps if s['quest']}
	top = max((s.get('level') or 0 for s in steps), default=0)
	pool, chosen = [], []
	for q in race_quests(db, zone, side, key):
		if q['id'] in have or max(q.get('min_level') or 1, (q.get('level') or 0) - REACH) > top:
			continue
		if any(e in have or e in chosen for e in q.get('exclusive') or [] if e != q['id']):
			continue      # the other half of a pick-one pair is on the road already (a lead-in and what it leads to)
		pre = [p for p in q.get('pre') or [] if p != q['id']]
		need = min(q.get('pre_required') or len(pre), len(pre))
		if pre and sum(1 for p in pre if p in have or p in chosen) < need:
			continue
		t = tasks_for(q, db, zone['map'])
		if not t:
			continue
		if fx:
			held = {q['id']: t}
			fix_tasks(held, fx, fkey, only={q['id']})
			t = held[q['id']]
		chosen.append(q['id'])
		for x in t:
			x = dict(x, quest=q['id'], level=x.get('level') or 1, races=some_races(q, side), opt=True)
			if x.get('pos') and x['pos'][0] in CITIES and x['pos'][0] != zone['map']:
				x['stop'] = 'town'
			pool.append(x)
	insert_cut(steps, pool, chosen, db, zone['map'])
	return len(chosen)


def tag_races(db, steps, side):
	"""A quest on the main road that part of the side cannot take (a hand fix added it, or it follows
	one the road carries) is shown to its own races only: every step of it carries races = {...}.
	A quest open to all that waits on one of those is shut for the same races (The Broodmother after
	Defending the Dead at Skywatcher Plateau), so it carries what is left of them too."""
	on = {s['quest'] for s in steps if s.get('quest')}
	full = SIDE_RACES[side]
	can = {}

	def races(qid, seen=()):
		if qid in can:
			return can[qid]
		q = db.quests.get(qid) or {}
		mine = set(some_races(q, side) or full) & full
		pre = [p for p in q.get('pre') or [] if p != qid and p in on and p not in seen]
		if pre:
			ways = [races(p, seen + (qid,)) for p in pre]
			anyof = q.get('pre_required') == 1 or db.alternatives([p for p in q.get('pre') or [] if p != qid])
			mine &= set().union(*ways) if anyof else set.intersection(*ways)
		if not seen:
			can[qid] = mine
		return mine
	for s in steps:
		if s.get('quest') and not s.get('races'):
			mine = races(s['quest'])
			if mine and mine != full:
				s['races'] = sorted(mine)


def carry_outside(db, zone, steps, outside, fx=None, key=''):
	"""A quest of this zone you pick up somewhere else (The Swarm Grows in the Barrens and
	Orgrimmar, Trollbane in Stranglethorn): the route doesn't send you for it, but if you
	have it, its steps show up on the way. Put in where they cost least, at a pace above
	Completionist, so the addon hides them unless the quest is in your log."""
	names = load_meta().get('map_names') or {}
	pool = []
	for qid in outside:
		t = tasks_for(db.quests[qid], db, zone['map']) or []
		fix_tasks({qid: t}, fx or {}, key, only={qid})
		where = (t[0].get('pos') or [None])[0] if t else None
		for x in t:
			x = dict(x, quest=qid, level=x.get('level') or 1)
			if x['kind'] == 'accept':
				x.update(pace=ELSEWHERE, cut=f"picked up in {names.get(str(where)) or 'another zone'}")
			pool.append(x)
	insert_cut(steps, pool, [q for q in outside if any(x['quest'] == q for x in pool)], db, zone['map'])
	return steps


def insert_cut(seq, pool_steps, cut, db, home):
	"""Put the steps of quests a pace leaves out back into that pace's road, each where it
	costs the least walking. The addon hides them unless the quest is in your log already,
	so they only matter for a quest you took anyway: then it shows up on the way."""
	def d(a, b):
		if not a or not b:
			return 0.0
		if a[0] != b[0]:
			return OTHER_MAP
		return math.dist(a[1:], b[1:])
	for qid in cut:
		lo = 0
		turnins = {p: i for i, st in enumerate(seq) if st['kind'] == 'turnin' for p in [st['quest']]}
		ql = db.quests[qid].get('level') or 0
		for t in (st for st in pool_steps if st['quest'] == qid):
			if t['kind'] == 'accept':
				for p in db.quests[qid].get('pre') or []:
					if p in turnins:
						lo = max(lo, turnins[p] + 1)
				# not before the road is high enough for the addon to show it (G.REACH)
				if db.quests[qid].get('classes') or t.get('races'):
					# a class quest (or one for some races only, beside the road) needs its minimum level (the trainer
					# will not give it sooner) and the road the addon's reach for its level; a road that never gets
					# that high does not carry it
					mn = max(db.quests[qid].get('min_level') or 1, ql - REACH)
					high = next((j for j in range(len(seq)) if (seq[j].get('level') or 0) >= mn), None)
					if high is None:
						break
				else:
					high = next((j for j in range(len(seq)) if (seq[j].get('level') or 0) >= ql - REACH), None)
				if high is not None:
					lo = max(lo, high)
			# and before any quest on the road that needs this one handed in (Carved Centaur Totems
			# before Buying Friendship, even on Speed where the totems are the cut one)
			def needs(x, seen=()):
				"""qid is something quest x needs first, directly or down its chain (a class chain's
				first links come before the ordinary quest they lead to: Vile Familiars, Burning Blade Medallion)"""
				pre = [p for p in (db.quests.get(x) or {}).get('pre') or [] if p != x and p not in seen]
				return qid in pre or (bool(db.quests[qid].get('classes')) and any(needs(p, seen + (x,)) for p in pre))
			hi = next((j for j, st in enumerate(seq) if st['kind'] == 'accept' and st['quest'] != qid
			           and needs(st['quest'])), len(seq))
			if hi < lo:
				hi = len(seq)
			if t.get('races'):
				# a race's own errand is worth its trip while it still pays in full (FULL_PAY levels above
				# its own: the level 10 flight errands were going in at level 22, where they pay a
				# tenth); past that it goes in at once, so a chain begun is still finished
				late = next((j for j in range(lo, len(seq)) if (seq[j].get('level') or 0) > ql + FULL_PAY), None)
				if late is not None:
					hi = min(hi, max(late, lo))
			best, at = None, len(seq)
			for j in range(lo, hi + 1):
				a = seq[j - 1]['pos'] if j > 0 else None
				b = seq[j]['pos'] if j < len(seq) else None
				c = d(a, t['pos']) + d(t['pos'], b) - d(a, b)
				if best is None or c < best:
					best, at = c, j
			# the level of the road where it goes in (first of all: the step it goes before), never
			# the 1 a quest from elsewhere starts with: the addon reads a zone's span off its levels
			lv = seq[at - 1]['level'] if at > 0 else seq[0]['level'] if seq else t['level']
			if (db.quests[qid].get('classes') or t.get('races')) and at < len(seq):
				lv = max(lv, seq[at]['level'] or 0)   # the road has reached the level that lets it in
			seq.insert(at, dict(t, level=lv))
			lo = at + 1
			turnins = {st['quest']: i for i, st in enumerate(seq) if st['kind'] == 'turnin'}
	return prereqs_first(db, seq)


def prereqs_first(db, seq):
	"""No pickup before the hand-in of a quest it needs on the same road. A quest carried in from
	another zone goes in where it costs least, but never below the level the addon shows it at,
	and a quest that waits on it can stand before that (Sigil of Strom before
	Trollbane's hand-in on Arathi's Horde road, Report to Zor before Marg Speaks in Dustwallow;
	the card asked for a pickup the giver would not give). The pickup, and its work and hand-in
	where they stood before the hand-in it waits on, move to just after it. Any one of a class's
	or race's versions of a step will do (Vile Familiars for Burning Blade Medallion)."""
	for _ in range(len(seq)):
		turnin = {}
		for i, st in enumerate(seq):
			if st['kind'] == 'turnin' and st.get('quest') and st['quest'] not in turnin:
				turnin[st['quest']] = i
		moved = False
		for j, st in enumerate(seq):
			qid = st.get('quest')
			if st['kind'] != 'accept' or not qid:
				continue
			q = db.quests.get(qid) or {}
			allpre = [p for p in q.get('pre') or [] if p != qid and not db.gone(p)]
			pre = [p for p in allpre if p in turnin]
			if not pre:
				continue
			anyof = q.get('pre_required') == 1 or db.alternatives(allpre)
			need = 1 if anyof else len(pre)
			if sum(1 for p in pre if turnin[p] < j) >= need:
				continue
			to = sorted(turnin[p] for p in pre)[need - 1]
			if to < j:
				continue
			# this quest's steps from its pickup up to that hand-in go after it, in their order
			mine = [k for k in range(j, to + 1) if seq[k].get('quest') == qid]
			lv = seq[to].get('level') or st.get('level') or 1
			moving = [dict(seq[k], level=max(lv, seq[k].get('level') or 0)) for k in mine]
			gone = set(mine)
			rest = [x for k, x in enumerate(seq) if k not in gone]
			at = to - len(mine) + 1      # just after the hand-in (every moved step stood before it)
			seq[:] = rest[:at] + moving + rest[at:]
			moved = True
			break
		if not moved:
			break
	return seq


HOLD_MIN = 300       # yards a trip to hand in must cost before the hand-in is held back
HOLD_AHEAD = 12      # steps: how soon the road has to pass that person again
HOLD_HUB = 120       # yards: the same person, or one standing beside them
HOLD_LOG = 17        # quests in the log a held hand-in may leave you with


def hold_handins(db, steps, home):
	"""Hand-ins wait for the next visit.
Where the road walks HOLD_MIN yards out of its way only to hand in, and passes the
	same spot again within HOLD_AHEAD steps, the hand-in moves to that visit: unless something
	in between needs it handed in (a follow-up's pickup), the log would fill up, or the road
	as a whole would not walk less for it. Changes `steps` in place; -> how many it held."""
	def yd(a, b):
		d = yards_apart(a, b)
		return 1500.0 if d is None else d

	def peak(seq):
		log, top = set(), 0
		for x in seq:
			if x['kind'] == 'accept' and x['quest']:
				log.add(x['quest'])
				top = max(top, len(log))
			elif x['kind'] == 'turnin':
				log.discard(x['quest'])
		return top
	held = 0
	for _ in range(40):
		moved = False
		placed = [k for k, x in enumerate(steps) if x.get('pos')]
		at = {k: n for n, k in enumerate(placed)}
		for k in placed:
			x = steps[k]
			if x['kind'] != 'turnin' or x.get('fixed') or x.get('gap'):
				continue
			if k > 0 and steps[k - 1]['kind'] == 'turnin' and steps[k - 1].get('pos') and yd(steps[k - 1]['pos'], x['pos']) <= HOLD_HUB:
				continue                                  # not the first of its run
			j = k
			while j + 1 < len(steps) and steps[j + 1]['kind'] == 'turnin' and steps[j + 1].get('pos') and not steps[j + 1].get('fixed') \
					and yd(steps[j + 1]['pos'], x['pos']) <= HOLD_HUB:
				j += 1
			n0, n1 = at[k] - 1, at[j] + 1
			if n0 < 0 or n1 >= len(placed):
				continue
			prev, nxt = steps[placed[n0]]['pos'], steps[placed[n1]]['pos']
			if yd(prev, x['pos']) + yd(steps[j]['pos'], nxt) - yd(prev, nxt) <= HOLD_MIN:
				continue
			qs = {steps[m]['quest'] for m in range(k, j + 1)}
			for m in range(j + 1, min(len(steps), j + 1 + HOLD_AHEAD)):
				y = steps[m]
				if y.get('gap') or y.get('fixed'):
					break
				if y['kind'] == 'accept' and y['quest'] and qs & set(db.quests[y['quest']].get('pre') or []):
					break
				if y.get('pos') and yd(y['pos'], x['pos']) <= HOLD_HUB:
					new = steps[:k] + steps[j + 1:m] + steps[k:j + 1] + steps[m:]
					if road_score(new, home) < road_score(steps, home) - 0.5 and peak(new) <= max(HOLD_LOG, peak(steps)):
						steps[:] = new
						# a held hand-in happens later: never planned below what the road has reached
						at_new = m - 1                 # where the run's last step now stands
						seen = max((y2.get('level') or 0 for y2 in steps[:at_new - (j - k)]), default=0)
						for y2 in steps[at_new - (j - k):at_new + 1]:
							if y2.get('level') is not None and y2['level'] < seen:
								y2['level'] = seen
						held += j + 1 - k
						moved = True
					break
			if moved:
				break
		if not moved:
			break
	return held


def step_key(s, seen):
	"""(kind, quest, n): the n-th step of that kind for that quest; notes by their text."""
	k = (s['kind'], s['quest'], s['text'] if s['kind'] == 'note' else None)
	seen[k] = seen.get(k, 0) + 1
	return k + (seen[k],)


def walk_score(steps, home):
	"""-> (map units walked, times the road went out and straight back). Every leg counts: on one
	map, or between two maps of one continent, by its real yards; a trip to another map is
	OTHER_MAP at most, so a road that goes to a capital five times scores worse than one that
	goes once (only the zone's own map counted, and such trips were free).
	A double-back is a step more than 12 units off that returns within 4 of where it left."""
	walked, back, seen, last = 0.0, 0, [], None
	size = map_size(home)
	unit = math.sqrt(size[0] * size[1]) / 100 if size else None
	for s in steps:
		p = s['pos']
		if not p:
			continue
		if last:
			yd = yards_apart(last, p) if unit else None
			if p[0] == last[0]:
				walked += yd / unit if yd is not None else math.dist(last[1:], p[1:])
			else:
				walked += min(OTHER_MAP, yd / unit) if yd is not None else OTHER_MAP
		last = p
		if p[0] != home:
			continue
		seen.append(p)
		if len(seen) >= 3 and math.dist(seen[-1][1:], seen[-3][1:]) < 4 and math.dist(seen[-1][1:], seen[-2][1:]) > 12:
			back += 1
	return walked, back


def best_order(db, zone, pos, quests, fx, key):
	"""order() once per hand-in pull; keep the road that walks least, a double-back counting as
	15 units of walking. Same quests either way, only the order differs. -> (order result, pull)"""
	best = None
	for pull in TURNIN_PULLS:
		got = order(db, zone, pos, quests, fx, key, pull)
		score = road_score(got[0], zone['map'])
		if best is None or score < best[0] - 0.5:
			best = (score, got, pull)
	return best[1], best[2]


GAP_COST = 500.0      # a "nothing is open until level N" pause when roads compete: a level of grinding or another zone, like OTHER_MAP


def road_score(steps, home):
	"""What best_order and pace_roads minimise: walking, double-backs and pauses."""
	walked, back = walk_score(steps, home)
	return walked + 15 * back + GAP_COST * sum(1 for s in steps if s.get('gap'))


def project(db, zone, slower, ids, fx, key):
	"""A slower pace's road with only the quests in ids, levels worked out again from the XP of
	what this pace hands in. Leaving places out of a walk never makes it longer, so a quicker
	pace need not walk more than the slower one (route flow check: Balanced walked 38 km
	through Arathi for the Horde, Completionist 34 with four more quests). Less XP on the way
	means you are lower: where a step needs more than you have, a "nothing is open" pause goes
	in as the drawn road would have one. -> steps, or None when the pause would go past the
	zone's top."""
	level, xp, out, prev = zone.get('start_level', 1), 0, [], None
	top = min(zone.get('cap', zone['max_level'] + 2), 60)
	for s in slower:
		if s['kind'] == 'note' or s['quest'] not in ids:
			continue
		q = db.quests[s['quest']]
		ql = q.get('level') or 0
		need = level
		if s['kind'] == 'accept':
			yd = yards_apart(prev, s['pos']) if prev and s['pos'] else None
			reach = REACH + 1 if yd is not None and yd <= PICKUP_HERE else REACH   # one past it only on the spot
			need = max(q.get('min_level') or 1, ql - reach)
		elif s['kind'] == 'do' and s['pos']:
			need = ql - REACH
		if need > level:
			if need > top:
				return None
			level = need
			gap = {'kind': 'note', 'text': f'Nothing is open until level {level}: quest nearby, or head on and come back.', 'pos': None,
			       'guess': ['gap'], 'quest': None, 'level': level, 'gap': level}
			if out and out[-1].get('gap'):
				out[-1] = gap
			else:
				out.append(gap)
		out.append(dict(s, level=level))
		if s['pos']:
			prev = s['pos']
		if s['kind'] == 'turnin':
			xp += quest_xp(ql or level, q.get('xp'))
			while level < 60 and xp >= XP_TO_NEXT[level]:
				xp -= XP_TO_NEXT[level]
				level += 1
	# the slower road left a giver behind where its log was full; this pace's may have had room
	# (route flow check: Trail Assist on Hyjal's Speed road, 480 yards back to Galvinquam)
	size = map_size(zone['map'])
	unit = math.sqrt(size[0] * size[1]) / 100 if size else None

	def leg(a, b):
		yd = yards_apart(a, b) if unit else None
		if yd is not None:
			return yd / unit if a[0] == b[0] else min(OTHER_MAP, yd / unit)
		return math.dist(a[1:], b[1:]) if a[0] == b[0] else OTHER_MAP

	def near(a, b):
		yd = yards_apart(a, b)
		return yd is not None and yd <= PICKUP_HERE
	wait = {int(q): [int(x) for x in pre] for q, pre in (fx.get('wait') or {}).items()}
	out = take_early(db, out, set(ids), wait, leg, near, REACH + 1)
	fix_notes(out, fx, key)
	return out


def pace_roads(db, zone, pos, quests, fx, key, full, pull=TURNIN_PULL):
	"""Speed and Balanced get roads of their own: the route ordered again with only the quests
	that pace wants, so it walks a different line and levels at its own speed; then the quests
	it leaves out go back in where they cost least (hidden unless already in your log).
	-> {pace: [step, ...]} with the same steps as `full` (plus any notes of their own)."""
	want = {s['quest']: s.get('pace', 1) for s in full if s['kind'] == 'accept' and s['quest']}
	roads, kept = {}, {}
	for p in sorted(PACES, reverse=True):     # the slower first: the quicker one may follow its road
		# only quests the full road walks: the branch it closed (A Sacrifice in Vain or Unnerving
		# Silence) stays closed on every pace
		keep = [q for q in quests if q['id'] in want and want[q['id']] <= p]
		cut = [q['id'] for q in quests if want.get(q['id'], 1) > p and q['id'] in want]
		ids = {q['id'] for q in keep}
		sub = dict(fx)   # hand fixes that name a quest this pace leaves out wait for the full road
		sub['notes'] = [n for n in fx.get('notes') or [] if n['after'] == 'start' or int(STEP_KEY.match(n['after']).group(1)) in ids]
		sub['wait'] = {q: pre for q, pre in (fx.get('wait') or {}).items() if int(q) in ids and all(int(x) in ids for x in pre)}
		sub['steps'] = {k: v for k, v in (fx.get('steps') or {}).items() if int(STEP_KEY.match(k).group(1)) in ids}
		sub['seq'] = {q: v for q, v in (fx.get('seq') or {}).items() if int(q) in ids}
		# the shortest of: the road drawn again for this pace with each hand-in pull, and the slower
		# roads with this pace's quests only (a quicker pace never walks more than a slower one)
		tries = [order(db, zone, pos, keep, sub, key, pl)[0] for pl in TURNIN_PULLS]
		for slower in [full] + [kept[q] for q in sorted(kept) if q > p]:
			got = project(db, zone, slower, ids, sub, key)
			if got is not None:
				tries.append(got)
		seq = min(tries, key=lambda t: road_score(t, zone['map']))
		kept[p] = seq
		# a kept quest this road could not fit in full (it waits on one the pace left out)
		# goes back in with the cut ones
		count = lambda steps, q: sum(1 for x in steps if x['quest'] == q)   # noqa: E731
		short = {q for q in dict.fromkeys(x['quest'] for x in full if x['quest']) if count(seq, q) != count(full, q)}
		seq = [x for x in seq if x['quest'] not in short]
		back = [q for q in dict.fromkeys(x['quest'] for x in full if x['quest']) if q in short or q in cut]
		roads[p] = insert_cut(seq, full, back, db, zone['map'])
		hold_handins(db, roads[p], zone['map'])
	return roads


def main():
	key = sys.argv[1] if len(sys.argv) > 1 else ''
	if key == 'all':
		for k in ZONES:
			sys.argv[1] = k
			main()
		return
	zone = ZONES.get(key)
	if not zone:
		sys.exit(__doc__)
	keep = {} if '--replan' in sys.argv[2:] else load_keep()
	sides = [side for side in ('H', 'A')
	         if any(st.get('faction', zone['faction']) == side for st in zone['starts'].values())]
	for side in sides:
		if (key, side) in keep:
			print(f"{zone['name']} ({SIDE_NAME[side]}): kept as it is, not planned again. {keep[(key, side)]}")
	if all((key, side) in keep for side in sides):
		return
	db = Db()
	# one route file per faction: Route_<Zone>.lua for the Horde, Route_<Zone>_Alliance.lua
	for side in sides:
		if (key, side) in keep:
			continue
		db.side = side
		starts = {r: st for r, st in zone['starts'].items() if st.get('faction', zone['faction']) == side}
		routes, roads, skipped, views = {}, {}, [], {}
		for race, st in starts.items():
			z = views[race] = zone_for(zone, st)
			fkey = st.get('fixes', key)
			fx = dict(load_fixes(fkey), repair=load_repair(fkey), chain=load_chain_cuts(fkey))
			quests, skipped = pick(db, z, st.get('race_ids') or st['race'])
			quests = fix_quests(db, quests, fx, fkey)
			quests = quests + hosted_for(db, key, side, z, st, {q['id'] for q in quests})
			top = max([max(q.get('level') or 1, q.get('min_level') or 1) for q in quests] or [0])
			if top + 1 > z['max_level'] + 2:    # quests above the zone's top (see WINDOW_SLACK) need room to open
				z = views[race] = dict(z, cap=min(top + 1, z['max_level'] + 2 + WINDOW_SLACK))
			pos = fx.get('start') or st['pos']
			if pos == 'auto':   # the busiest place this side's quests start in this zone
				pts = []
				for q in quests:
					t = tasks_for(q, db, z['map'])
					if t and t[0]['pos'] and t[0]['pos'][0] == z['map']:
						pts.append(t[0]['pos'])
				pos = centre(pts, z['map'])
			z = views[race] = town_hubs(db, key, side, z, pos)
			routes[race], pull = best_order(db, z, pos, quests, fx, fkey)
			held = hold_handins(db, routes[race][0], z['map'])
			if held:
				print(f"  held {held} hand-ins for a later visit ({race})")
			mark_pace(db, z, routes[race][0], fx)
			carry_outside(db, z, routes[race][0], routes[race][3], fx, fkey)
			class_pass(db, z, routes[race][0], st.get('race_ids') or st['race'], key, fx, fkey)
			if not start_races(st):   # a road open to the whole side: what only some of its races can take
				race_pass(db, z, routes[race][0], side, fx, fkey, key)
				tag_races(db, routes[race][0], side)
			roads[race] = pace_roads(db, z, pos, quests, fx, fkey, routes[race][0], pull)
		for race, (q, s, g, lv) in write(db, key, zone, routes, skipped, roads, views, side).items():
			print(f"{zone['name']} {race}: {q} quests, {s} steps, {g} with a guess, ends about level {lv}")


if __name__ == '__main__':
	main()
