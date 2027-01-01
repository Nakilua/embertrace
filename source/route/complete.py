"""Is everything a leveling character can do somewhere in the guide?

  python3 route/complete.py              totals, then every quest that is nowhere and has no reason
  python3 route/complete.py --all        ... and the ones left out on purpose, by reason
  python3 route/complete.py --md FILE    the same as a report
  python3 route/complete.py --json FILE  every quest's place, for other tools

Every quest in questdb/data/quests.json is sorted, once for each side that can take it, into
exactly one of:

  route      a step of a zone route of that side (addon/NakisEmber_Routes/Route_*.lua)
  side       a class or dungeon side trip (Data/Side.lua), where a dungeon's story goes on, or the
             After 60 page (NakisEmber_Pages/AfterData.lua)
  riding     the riding trainer stop (Train.lua, T.RIDE)
  out        left out on purpose, with a plain reason (not in this version of the game, a
             seasonal event, repeatable, a profession quest, a battleground quest, one of a
             pick-one set whose other half the guide carries, taken off a route by a hand fix,
             a mount pick offered where the riding stop already stands you)
  known      nowhere, and route/complete_known.json says why in plain words (waits on a
             recording, the other side's land, a level 60 chain, ...)
  missing    nowhere, and nobody has said why

`missing` is the list to drive to nothing; questdb/tests/test_route_complete.py holds it there.
The tool reads the shipped files only, so it says what a player has, not what a rebuild would give.
"""
import collections
import glob
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
DATA = os.path.join(ROOT, 'addon', 'NakisEmber', 'Data')
ROUTES = os.path.join(ROOT, 'addon', 'NakisEmber_Routes')
KNOWN = os.path.join(HERE, 'complete_known.json')

HORDE_RACES = {2, 5, 6, 8, 96}
ALLIANCE_RACES = {1, 3, 4, 7, 95}
CAPITALS = {1453: 'Stormwind City', 1454: 'Orgrimmar', 1455: 'Ironforge', 1456: 'Thunder Bluff', 1457: 'Darnassus', 1458: 'Undercity'}

# Left out on purpose. The first that fits names the reason; the words are the report's.
SET_ASIDE = {
	'unused': 'never finished by the game',
	'endgame': 'level 60 endgame, not leveling',
	'event': 'a seasonal event',
	'pvp': 'a battleground or honor quest',
	'mount_or_promo': 'a mount or promotion hand-out',
	'check_in_game': 'not in this version of the game (to check in game)',
}


def sides_of(q):
	"""The sides that can take this quest: 'H', 'A', or both."""
	f = q.get('faction')
	if f in ('H', 'A'):
		return (f,)
	races = set(q.get('races') or [])
	if f is None and races:
		out = tuple(s for s, mine in (('H', HORDE_RACES), ('A', ALLIANCE_RACES)) if races & mine)
		if out:
			return out
	return ('H', 'A')


def read_routes():
	"""{route key: {'zone', 'faction', 'race', 'special', 'quests': {id}, 'raced': {id: (race ids)}}} from the shipped route files."""
	out = {}
	for f in sorted(glob.glob(os.path.join(ROUTES, 'Route_*.lua')) + glob.glob(os.path.join(ROUTES, 'Guide_*.lua'))):
		with open(f, encoding='utf-8') as fh:
			text = fh.read()
		for part in re.split(r'(?=NR\.routes\[")', text):
			m = re.match(r'NR\.routes\["([^"]+)"\] = \{ zone = (\d+), name = "([^"]+)", faction = "(\w)"([^\n]*)', part)
			if not m:
				continue
			race = re.search(r'race = "(\w+)"', m.group(5))
			raced = {}
			for line in part.split('\n'):
				g = re.search(r'\bq = (\d+)\b.*\braces = \{([\d,]+)\}', line)
				if g:
					raced[int(g.group(1))] = tuple(int(x) for x in g.group(2).split(','))
			out[m.group(1)] = {'zone': int(m.group(2)), 'name': m.group(3), 'faction': m.group(4), 'race': race and race.group(1),
			                   'special': 'special = true' in m.group(5), 'quests': {int(x) for x in re.findall(r'\bq = (\d+)', part)}, 'raced': raced}
	return out


def read_side():
	"""{quest id: {sides}} for the class and dungeon side trips."""
	out = collections.defaultdict(set)
	with open(os.path.join(DATA, 'Side.lua'), encoding='utf-8') as fh:
		for m in re.finditer(r'\{ q = (\d+), [^\n]*?\bf = "(\w)"', fh.read()):
			out[int(m.group(1))] |= {'H', 'A'} if m.group(2) == 'B' else {m.group(2)}
	return out


def read_after():
	"""{quest ids} the dungeon pages name as where a dungeon's story goes on (Side.lua's `after`)."""
	with open(os.path.join(DATA, 'Side.lua'), encoding='utf-8') as fh:
		part = fh.read().rpartition('}, after = {')[2]
	return {int(x) for row in re.findall(r'= \{([\d,]+)\}', part) for x in row.split(',')}


def read_after60():
	"""{quest ids} on the After 60 page (NakisEmber_Pages/AfterData.lua, route/build_after60.py)."""
	with open(os.path.join(ROOT, 'addon', 'NakisEmber_Pages', 'AfterData.lua'), encoding='utf-8') as fh:
		return {int(x) for row in re.findall(r'\b(?:ids|A|H) = \{([\d,]+)\}', fh.read()) for x in row.split(',')}


def read_riding():
	"""The riding trainer stop, from Train.lua's T.RIDE: ({quest id}, [(level, race, map, x, y)])."""
	with open(os.path.join(ROOT, 'addon', 'NakisEmber', 'Train.lua'), encoding='utf-8') as fh:
		text = fh.read()
	block = text[text.index('T.RIDE = {'):text.index('local RIDE_SPELL')]
	quests, stops, level = set(), [], None
	for m in re.finditer(r'\[(\d+)\] = \{ (?:\[(\d+)\] = \{ )?(\d+)?(?:, "[^"]*", (\d+), ([\d.]+), ([\d.]+) \})?', block):
		if m.group(3) is None:
			continue
		if m.group(2):      # "[40] = { [1] = { 97170, ...": the level opens, and its first race row
			level, race = int(m.group(1)), int(m.group(2))
		else:
			race = int(m.group(1))
		quests.add(int(m.group(3)))
		stops.append((level, race, int(m.group(4)), float(m.group(5)), float(m.group(6))))
	return quests, stops


BESIDE = 1.5   # map units: the mount seller stands a few steps from the riding trainer


def beside_trainer(q, stops):
	"""A mount pick ("Your First Horse", "An Epic Ride") whose giver stands beside the riding trainer of
	a race that can take it, at the level the riding stop sends that race there."""
	if q.get('category') != 'Character':
		return False
	races = set(q.get('races') or [])
	for level, race, m, x, y in stops:
		if level != q.get('min_level') or (races and race not in races):
			continue
		if any(p[0] == m and abs(p[1] - x) <= BESIDE and abs(p[2] - y) <= BESIDE for p in q.get('start_pos') or []):
			return True
	return False


def read_dropped():
	"""{quest id: why} for every quest a hand fix takes off a route (drop) or stops a chain at (stop)."""
	out = {}
	for f in sorted(glob.glob(os.path.join(HERE, 'fixes', '*.json'))):
		with open(f, encoding='utf-8') as fh:
			fx = json.load(fh)
		for kind in ('drop', 'stop'):
			part = fx.get(kind) or {}
			for i in part:
				why = part[i] if isinstance(part, dict) else ''
				out.setdefault(int(i), why or 'a hand fix took it off the route')
	return out


def out_reason(q):
	"""Why a quest is left out on purpose, or None when it is one a leveling character should be led to."""
	flags = set(q.get('flags') or [])
	cat = q.get('category')
	if 'vanilla_only' in flags:
		return SET_ASIDE.get(q.get('set_aside'), 'not in this version of the game')
	if q.get('in_client') is False:
		return 'not in the game\'s own files'
	if q.get('open') is False:
		return 'the live server has no such quest'
	if 'event' in flags or cat == 'Holidays':
		return 'a seasonal event'
	if (q.get('min_level') or 0) > 60:
		return 'asks for a level nobody here can have (a leftover of the client\'s)'
	if flags & {'repeatable', 'daily'}:
		return 'repeatable (a hand-in you can do over and over)'
	if cat == 'PVP':
		return 'a battleground or honor quest'
	if q.get('skill') or cat == 'Professions':
		return 'a profession quest (the Professions pages lead to those)'
	if cat == 'ExpansionFeatures':
		return 'a collection of its own (library books, sealed crates, sign-ups), not a leveling quest'
	return None


def gap_kind(q, routes, zone_keys):
	"""For a quest that is nowhere: the plain kind of gap, to sort the list by."""
	zone = q.get('zone')
	if not q.get('start_pos') and not q.get('start'):
		return 'no giver known'
	if not q.get('start_pos'):
		return 'giver has no place on the map'
	if q.get('instance') or q.get('category') == 'Instances':
		return 'a dungeon or raid quest the dungeon pages do not list'
	if q.get('classes'):
		return 'a class quest the class pages do not list'
	if q.get('category') == 'Character':
		return 'a mount quest (the riding stop does not lead to it)'
	if zone in CAPITALS:
		return 'a city errand (no route runs inside ' + CAPITALS[zone] + ')'
	if q.get('races'):
		return 'only some races can take it'
	if zone not in zone_keys:
		return 'its zone has no route'
	return 'its zone\'s route leaves it out'


def sort_all(quests=None, known=None):
	"""[(quest id, side, place, detail)] for every quest and every side that can take it."""
	if quests is None:
		with open(os.path.join(ROOT, 'questdb', 'data', 'quests.json'), encoding='utf-8') as fh:
			quests = {int(k): v for k, v in json.load(fh).items()}
	if known is None:
		known = read_known()
	routes, side, (riding, stops) = read_routes(), read_side(), read_riding()
	after, after60 = read_after(), read_after60()
	mounts = {qid for qid, q in quests.items() if beside_trainer(q, stops)}
	on = {'H': collections.defaultdict(list), 'A': collections.defaultdict(list)}
	zone_keys = {'H': set(), 'A': set()}
	for key, r in routes.items():
		for s in (('H', 'A') if r['faction'] == 'B' else (r['faction'],)):
			if not r['special']:
				zone_keys[s].add(r['zone'])
			for qid in r['quests']:
				on[s][qid].append(key)
	dropped = read_dropped()

	def placed(qid, s):
		return bool(on[s].get(qid)) or s in side.get(qid, ()) or qid in riding or qid in mounts
	rows = []
	for qid in sorted(quests):
		q = quests[qid]
		for s in sides_of(q):
			if on[s].get(qid):
				rows.append((qid, s, 'route', ', '.join(sorted(on[s][qid])[:3])))
			elif s in side.get(qid, ()):
				rows.append((qid, s, 'side', 'class or dungeon side trip'))
			elif qid in after:
				rows.append((qid, s, 'side', 'where a dungeon\'s story goes on, on its page'))
			elif qid in after60 and not out_reason(q):
				rows.append((qid, s, 'side', 'the After 60 page'))
			elif qid in riding:
				rows.append((qid, s, 'riding', 'the riding trainer stop'))
			else:
				why = out_reason(q)
				twin = next((e for e in q.get('exclusive') or [] if e != qid and e in quests and placed(e, s)), None)
				if why:
					rows.append((qid, s, 'out', why))
				elif qid in mounts:
					rows.append((qid, s, 'out', 'a mount pick, offered beside the riding trainer the riding stop brings you to'))
				elif twin:
					# the game lets you take one of the set; the guide leads to the other
					rows.append((qid, s, 'out', 'one of a pick-one set: the guide carries the other'))
				elif qid in dropped:
					rows.append((qid, s, 'out', 'taken off the route by hand (route/fixes says why)'))
				elif qid in known:
					rows.append((qid, s, 'known', known[qid]))
				else:
					rows.append((qid, s, 'missing', gap_kind(q, routes, zone_keys[s])))
	return rows, quests


def read_known():
	"""{quest id: why} from route/complete_known.json: [{"why": plain words, "quests": [ids]}, ...]."""
	if not os.path.exists(KNOWN):
		return {}
	with open(KNOWN, encoding='utf-8') as fh:
		data = json.load(fh)
	out = {}
	for group in data.get('groups') or []:
		for i in group['quests']:
			if int(i) in out:
				raise ValueError(f'complete_known.json lists quest {i} twice')
			out[int(i)] = group['why']
	return out


def line(q, s, detail):
	races = q.get('races')
	return (f"{q['id']} {q.get('name')!r} (level {q.get('level')}, {'Horde' if s == 'H' else 'Alliance'}"
	        f"{', races ' + ','.join(map(str, races)) if races else ''}, zone {q.get('zone')}): {detail}")


def report(rows, quests, everything=False):
	out = []
	place = collections.Counter((p, s) for _, s, p, _ in rows)
	out.append(f"{len(quests)} quests in the data. For each side that can take a quest:")
	for p, words in (('route', 'on a zone route'), ('side', 'a class or dungeon side trip, or the After 60 page'), ('riding', 'the riding trainer stop'),
	                 ('out', 'left out on purpose'), ('known', 'nowhere yet, with a known reason'), ('missing', 'nowhere, no reason given')):
		out.append(f"  {words:36s} Horde {place[(p, 'H')]:5d}   Alliance {place[(p, 'A')]:5d}")
	for p, title in (('missing', 'Nowhere, no reason given'), ('known', 'Nowhere yet, with a known reason')) + ((('out', 'Left out on purpose'),) if everything else ()):
		group = collections.defaultdict(list)
		for qid, s, pl, detail in rows:
			if pl == p:
				group[detail].append((qid, s))
		if not group:
			continue
		out.append('')
		out.append(f"== {title} ==")
		for detail, items in sorted(group.items(), key=lambda kv: -len(kv[1])):
			out.append(f"-- {detail} ({len(items)})")
			if p == 'out' and len(items) > 40:
				continue
			for qid, s in items:
				q = quests[qid]
				races = q.get('races')
				out.append(f"   {qid:6d} {'Horde   ' if s == 'H' else 'Alliance'} level {q.get('level') or 0:2d}  {q.get('name')}"
				           f"{'  (races ' + ','.join(map(str, races)) + ')' if races else ''}  zone {q.get('zone')}")
	return '\n'.join(out)


def main():
	args = sys.argv[1:]
	rows, quests = sort_all()
	text = report(rows, quests, '--all' in args)
	if '--json' in args:
		with open(args[args.index('--json') + 1], 'w', encoding='utf-8') as fh:
			json.dump([{'quest': qid, 'side': s, 'place': p, 'detail': d} for qid, s, p, d in rows], fh, indent=1)
	if '--md' in args:
		with open(args[args.index('--md') + 1], 'w', encoding='utf-8') as fh:
			fh.write('# Is every quest somewhere in the guide?\n\n_Made by `python3 route/complete.py --md`. Reads the shipped route files._\n\n```\n' + text + '\n```\n')
	print(text)
	return 0


if __name__ == '__main__':
	sys.exit(main())
