"""build_dungeon_run.py: what one run through a dungeon is worth, for the dungeon offer and pages.

    python3 questdb/tools/build_dungeon_run.py     (needs questdb/.sources: tools/build.py fetches them)

Writes addon/NakisEmber_Pages/DungeonRun.lua (loaded on demand with the pages), two small things the addon reads only when it needs them:

  NR.dungeonMobs     [wing key] = "lo.hi.n.e,..."   the hostile mobs that stand in that dungeon (or that wing
                     of it): n of them between level lo and hi, e = 1 when they are elite. The addon turns this
                     into "about 9,800 XP a run" with the game's own mob XP rule at your level (Dungeon.lua).
  NR.dungeonRewards  ",quest:choice.choice;item.item,"  each dungeon quest's rewards by item id: the ones you
                     choose between, then the ones you always get. Names and icons come from the game client.

Where it comes from: forever-db (GPL-3.0, pinned in questdb/sources.json), nothing else:
  npc   name, levels and rank (rank 1, 2 and 3 are elite: twice the XP)
  nfac  who is friendly (a prisoner, a vendor, a horse in a stall): never counted
  spw   every spawn of a creature in the game world, dungeon maps included (the map id is the dungeon's)
  qrw   quest rewards (choice items, given items)
Every row the QuestieDB delta-base touches (a Wowhead import) is taken out first, exactly as tools/build.py does
(taint.py): a mob whose spawns came that way is simply not counted, so a figure can only be low, never made up.
A dungeon in wings (Scarlet Monastery, Blackrock Spire, Dire Maul) splits its mobs by the nearest boss: each
mob goes to the wing whose boss (Data/Dungeons.lua's stops) stands closest to it.
A big one (more than BIG mobs: Blackrock Depths holds about 640) is more than one run: there only the mobs
within NEAR yards of its route count (the route lines of Data/Dungeons.lua, and the way from boss to boss):
"route" in NR.dungeonClear.
The route lines are drawn on each floor's own map, so a floor's map is tied to the world by its bosses (two
or more on it, where forever-db has them stand); a dungeon with a floor that can't be tied keeps every mob,
and the addon then calls its figure a full clear ("whole" in NR.dungeonClear: Gnomeregan, whose first floor's
boss Grubbis forever-db doesn't place, and Lower Blackrock Spire). Small dungeons are cleared whole on a run: kept
as they are, and one clear is one run.
Raids are left out: the offer is for five-player dungeons only.
Forever's own dungeons (Hall of Thanes, Ruins of Lordaeron, Excavation Site, City of Dalaran, Drowned City,
Krol'dok, Alcaz Prison, Blackmaw Hold, Shaper's Terrace) have no spawns in forever-db (as pinned), so they
get no line here: the addon still offers them, with their quests, and says their pay isn't known yet.
"""
import json
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import lualit  # noqa: E402

REPO = os.path.abspath(os.path.join(HERE, '..', '..'))
SRC = os.path.join(REPO, 'questdb', '.sources')
GUIDES = os.path.join(REPO, 'addon', 'NakisEmber', 'Data', 'Dungeons.lua')
QUESTS = os.path.join(REPO, 'questdb', 'data', 'quests.json')
OUT = os.path.join(REPO, 'addon', 'NakisEmber_Pages', 'DungeonRun.lua')

NOT_A_MOB = re.compile(r'trigger|\(|visual|invisible|dummy|bunny|spawn point|waypoint|controller', re.I)
ELITE = (1, 2, 3)          # forever-db's rank: 0 normal, 1 elite, 2 rare elite, 3 boss, 4 rare
BIG = 280                  # mobs: more than this in a dungeon (or a wing) is more than one run (300 until each place counted once)
NEAR = 40                  # yards from the route a mob still counts as on the way, in a big one
ASPECT = 1.5               # a floor map is half again as wide as it is tall: yards per percent across / down


def guides(path=GUIDES):
	"""{instance id: guide} from Data/Dungeons.lua (the addon's own guides)."""
	text = open(path, encoding='utf-8').read()
	at = text.index('NR.dungeonGuides = ') + len('NR.dungeonGuides = ')
	return with_ways(lualit.Parser(lualit.tokenize(text[at:])).expr())


def with_ways(gs):
	"""The lines through the floors stand in a file of their own (the addon doesn't read them): route/build_dungeons.py."""
	sys.path.insert(0, os.path.join(REPO, 'route'))
	from build_dungeons import heavy
	return heavy(gs)


def wings(g):
	"""[(key, [boss names])] for a guide: its wings, or itself as the one wing."""
	out = []
	for w in g.get('wings') or [g]:
		names = []
		for st in w.get('stops') or []:
			if st.get('kind') in ('boss', 'optional', 'rare') and st.get('name'):
				names += [n.strip() for n in re.split(r',| and ', st['name']) if n.strip()]
		out.append((w.get('key') or g.get('key'), names))
	return out


def spawns(fdb, iid):
	"""{npc id: [(x, y), ...]} of every creature with a spawn on dungeon map `iid`."""
	out = {}
	for key, rows in (fdb.get('spw') or {}).items():
		if not key.startswith('c'):
			continue
		for row in rows or []:
			if isinstance(row, list) and row and row[0] == iid:
				pts = [(row[i], row[i + 1]) for i in range(1, len(row) - 1, 2)]
				out.setdefault(int(key[1:]), []).extend(pts)
	return out


def one_each(here):
	"""The same, each place counted once. A dungeon's place can hold one of several creatures (a Prisoner or a
	Captive), and since Dec 2026 forever-db lists every one that may stand there: counted as they come, the
	Stockade held 165 mobs instead of 96. Each such place goes to whichever of its creatures has fewest so far."""
	who = {}
	for i, pts in here.items():
		for p in set(pts):
			who.setdefault(p, []).append(i)
	out = {i: [p for p in pts if len(who[p]) == 1] for i, pts in here.items()}
	for p in sorted(p for p, ids in who.items() if len(ids) > 1):
		i = min(who[p], key=lambda c: (len(out[c]), c))
		out[i].append(p)
	return {i: pts for i, pts in out.items() if pts}


def is_mob(fdb, i):
	r = (fdb.get('npc') or {}).get(i)
	if not (isinstance(r, list) and r and r[0]):
		return False
	if (fdb.get('nfac') or {}).get(i):
		return False                                     # friendly to a side: a prisoner, a vendor, a quest giver
	if NOT_A_MOB.search(r[0]):
		return False
	lo = r[2] if len(r) > 2 else None
	return isinstance(lo, int) and lo > 1                # a level 1 rat is grey to anyone who can walk in


def boss_names(st):
	return [n.strip() for n in re.split(r',| and | & ', st.get('name') or '') if n.strip()]


def fit_axis(pairs):
	"""(yards per percent, offset) so that world = offset - s * percent, from (percent, world) pairs; or None."""
	if len(pairs) < 2:
		return None
	ps = [p for p, _ in pairs]
	if max(ps) - min(ps) < 5:
		return None                                      # too close together to tell a scale
	mp, mw = sum(ps) / len(ps), sum(w for _, w in pairs) / len(pairs)
	s = -sum((p - mp) * (w - mw) for p, w in pairs) / sum((p - mp) ** 2 for p in ps)
	if not 0.3 < s < 40:
		return None
	return s, mw + s * mp


def fit_floor(pts):
	"""A floor map tied to the world from its bosses [(x%, y%, wx, wy)]: (sx, ax, sy, ay) or None.
	(The game's maps run east along -world y and south along -world x.)"""
	fy = fit_axis([(px, wy) for px, py, wx, wy in pts])
	fx = fit_axis([(py, wx) for px, py, wx, wy in pts])
	if fy and not fx:
		s = fy[0] / ASPECT
		fx = (s, sum(wx + s * py for px, py, wx, wy in pts) / len(pts))
	if fx and not fy:
		s = fx[0] * ASPECT
		fy = (s, sum(wy + s * px for px, py, wx, wy in pts) / len(pts))
	if not (fx and fy):
		return None
	return fy[0], fy[1], fx[0], fx[1]


def route_segments(w, here, by_name):
	"""The way through wing (or guide) `w` in world yards: [((x, y), (x, y))], or None when a floor of it
	can't be tied to the world."""
	chain, pts = [], {}
	for st in w.get('stops') or []:
		for n in boss_names(st):
			i = by_name.get(n.lower())
			if i and here.get(i):
				wx, wy = here[i][0]
				chain.append((wx, wy))
				if st.get('floor') and st.get('x') is not None:
					pts.setdefault(st['floor'], []).append((st['x'], st['y'], wx, wy))
				break
	segs = list(zip(chain, chain[1:]))
	for fl, lines in (w.get('paths') or {}).items():
		f = fit_floor(pts.get(fl) or [])
		if not f:
			return None
		sx, ax, sy, ay = f
		for ln in lines:
			c = list(ln['pts'])
			W = [(ay - sy * c[k + 1], ax - sx * c[k]) for k in range(0, len(c) - 1, 2)]
			segs += list(zip(W, W[1:]))
	return segs or None


def apart(p, seg):
	(ax, ay), (bx, by) = seg
	dx, dy = bx - ax, by - ay
	ll = dx * dx + dy * dy
	t = 0 if ll == 0 else max(0.0, min(1.0, ((p[0] - ax) * dx + (p[1] - ay) * dy) / ll))
	return math.hypot(p[0] - ax - t * dx, p[1] - ay - t * dy)


def mob_rows(fdb, g, iid, clear=None):
	"""{wing key: {(lo, hi, elite): count}} for one guide. A big wing goes in `clear` (when given) as 'route'
	when only its route's mobs count, or 'whole' when it keeps every mob (a full clear)."""
	ws = wings(g)
	here = spawns(fdb, iid)
	mobs = {i: pts for i, pts in here.items() if is_mob(fdb, i)}
	once = one_each(mobs)
	here.update({i: once.get(i, []) for i in mobs})
	npc = fdb.get('npc') or {}
	# each wing's bosses, where they stand
	anchors = []
	by_name = {}
	for i in here:
		r = npc.get(i)
		if isinstance(r, list) and r and r[0]:
			by_name.setdefault(r[0].lower(), i)
	for key, names in ws:
		for n in names:
			i = by_name.get(n.lower())
			for p in here.get(i) or []:
				anchors.append((key, p))
	out = {key: {} for key, _ in ws}
	placed = {}
	for i, pts in here.items():
		if not is_mob(fdb, i):
			continue
		r = npc[i]
		lo = r[2]
		hi = r[3] if len(r) > 3 and isinstance(r[3], int) and r[3] >= lo else lo
		elite = 1 if (len(r) > 4 and r[4] in ELITE) else 0
		for p in pts:
			key = ws[0][0]
			if len(ws) > 1 and anchors:
				key = min(anchors, key=lambda a: math.hypot(a[1][0] - p[0], a[1][1] - p[1]))[0]
			k = (lo, hi, elite)
			out[key][k] = out[key].get(k, 0) + 1
			placed.setdefault(key, []).append((p, k))
	# a big one: only the mobs along its route
	for w in g.get('wings') or [g]:
		key = w.get('key') or g.get('key')
		if sum(out.get(key, {}).values()) <= BIG:
			continue
		segs = route_segments(w, here, by_name)
		if clear is not None:
			clear[key] = 'route' if segs else 'whole'
		if not segs:
			continue                                     # can't be tied to the world: kept whole (a full clear)
		near = {}
		for p, k in placed.get(key, []):
			if min(apart(p, sg) for sg in segs) <= NEAR:
				near[k] = near.get(k, 0) + 1
		out[key] = near
	return out


def mob_text(rows):
	return ','.join(f'{lo}.{hi}.{n}.{e}' for (lo, hi, e), n in sorted(rows.items()))


def rewards(fdb, quests):
	"""[(quest, [choice ids], [given ids])] for every dungeon quest with a reward item."""
	out = []
	for k, q in quests.items():
		if not q.get('dungeons') or q.get('open') is False:
			continue
		r = (fdb.get('qrw') or {}).get(int(k))
		if not isinstance(r, list):
			continue
		choice = [i for i in (r[2] if len(r) > 2 and isinstance(r[2], list) else []) if isinstance(i, int)]
		given = [i for i in (r[3] if len(r) > 3 and isinstance(r[3], list) else []) if isinstance(i, int)]
		if choice or given:
			out.append((int(k), choice, given))
	return sorted(out)


def reward_text(rows):
	return ',' + ','.join(f'{q}:' + '.'.join(map(str, c)) + ';' + '.'.join(map(str, g)) for q, c, g in rows) + ','


def write(mobs, rew, path=OUT, clear=None):
	lines = [
		'-- Made by questdb/tools/build_dungeon_run.py from forever-db (GPL v3). Do not edit by hand.',
		'-- dungeonMobs: [wing] = "lo.hi.count.elite,...", the hostile mobs in it, for "about N XP a run".',
		'-- dungeonClear: [wing] = "route" (only the mobs along its route) or "whole" (every mob: a full clear), big ones only.',
		'-- dungeonRewards: ",quest:choice.choice;given.given,", each dungeon quest\'s reward items (names from the game).',
		'local NR = _G.EmbertracePagesHost',
		'if not NR then return end',
		'NR.dungeonMobs = {',
	]
	for key in sorted(mobs):
		if mobs[key]:
			lines.append(f'\t{key} = "{mob_text(mobs[key])}",')
	lines.append('}')
	lines.append('NR.dungeonClear = {')
	for key in sorted(clear or {}):
		lines.append(f'\t{key} = "{clear[key]}",')
	lines.append('}')
	lines.append(f'NR.dungeonRewards = "{reward_text(rew)}"')
	lines.append('')
	with open(path, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('\n'.join(lines))


def main():
	import read_foreverdb
	import taint
	fdb = read_foreverdb.read(os.path.join(SRC, 'foreverdb'), {'npc', 'nfac', 'spw', 'spm', 'spz', 'qrw', 'quest', 'qg', 'qe',
	                                                            'qx', 'obj', 'item'})
	taint.apply(fdb, os.path.join(SRC, 'questiedb'), False)    # nothing Wowhead-derived
	mobs, clear = {}, {}
	for iid, g in guides().items():
		if g.get('raid'):
			continue
		for key, rows in mob_rows(fdb, g, int(iid), clear).items():
			mobs[key] = rows
	with open(QUESTS, encoding='utf-8') as fh:
		rew = rewards(fdb, json.load(fh))
	write(mobs, rew, clear=clear)
	print(f'kept whole (a full clear): {sorted(k for k, v in clear.items() if v == "whole")}')
	print(f'wrote {sum(1 for v in mobs.values() if v)} dungeons with mobs, {len(rew)} quests with rewards')


if __name__ == '__main__':
	main()
