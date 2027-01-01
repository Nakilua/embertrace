"""build_tips.py: what the tooltips know about an item, a creature or a person, for addon/NakisEmber_Tips.

  python route/build_tips.py            writes addon/NakisEmber_Tips/Facts.lua
  python route/build_tips.py --check    counts what has no place or no source, writes nothing

One short answer to "where do I get this?" for every item we know a way to, who sells what, which creatures can be
skinned, what a rare or a boss is known for, and what a farm mob drops that sells. Everything is put together from what
our own pages already say, so a tooltip never disagrees with them:

  addon/NakisEmber_Farm/FarmDrops.lua     every item's sources (THIRD_PARTY.md there)
  addon/NakisEmber_Pages/ProfParts.lua    every crafting mat's sellers and the mobs that drop it, with their place
  addon/NakisEmber/Data/Gather.lua        herbs and veins: the skill, and how many a zone has
  questdb/data/quests.json, npcs.json    a quest's side; where somebody stands
  questdb/.sources/cmangos/              cMaNGOS classic-db (GPL-3): the full vendor lists, and who can be skinned
No Wowhead, no Polestar, no guide routes.
"""
import collections
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, 'addon', 'NakisEmber_Tips', 'Facts.lua')
sys.path[:0] = [HERE]
import build_places as places  # noqa: E402

BUCKET = 500          # items to a string: looked up as text, one string at a time
WIDE = 60             # dropped by this many kinds of mob: no single one is the answer
MOST = 6              # sellers kept a side for what is no crafting mat
KNOWN_FOR = 2         # items kept for a boss or a rare
HOMES = {1426: 'A', 1429: 'A', 1438: 'A', 1453: 'A', 1455: 'A', 1457: 'A', 1411: 'H', 1412: 'H', 1420: 'H', 1454: 'H', 1456: 'H', 1458: 'H'}


def num(v):
	return f'{float(v):.1f}'.rstrip('0').rstrip('.')


def clean(s):
	assert not re.search(r'[|;\n\]]\]?', s) or ']]' not in s, s
	return s.replace('|', '/').replace(';', ',')


def parts():
	"""ProfParts.lua read back: ({key: [name, side, lo, hi, map, x, y, place, when]}, {item: [token]})"""
	with open(places.OUT, encoding='utf-8') as fh:
		text = fh.read()
	units = {k: v.split('|') for k, v in re.findall(r'^U\|(\d+)\|(.*)$', text, re.M)}
	return units, {int(i): v.split(';') for i, v in re.findall(r'^I\|(\d+)\|(.*)$', text, re.M)}


def main():
	W, F = places.Where(), places.farm()
	src, cre, obj, its = places.sources()
	when, guests, _ = places.feasts()
	with open(os.path.join(ROOT, 'questdb', 'data', 'quests.json'), encoding='utf-8') as fh:
		quests = json.load(fh)
	punits, pitems = parts()
	people, stats = {}, collections.Counter()          # people: number -> "name|side|map|x|y|place"

	def place_name(z):
		return places.ZONES.get(int(z), '') if z.isdigit() else z

	def town(m, spot, inside):
		"""where someone is, short: the dungeon, the town, or the zone where the ground has no name of its own"""
		if inside:
			return inside
		if m in places.TOWNS or not spot or spot[:1].islower():
			return places.ZONES.get(m, '')
		return spot

	def person(n, name=None):
		"""keeps creature n and gives back its number, or None when nobody knows where it stands"""
		if n in people:
			return n if people[n] else None
		row = (F['units'].get(n) or F['foes'].get(n) or '|').split('|')
		name = name or row[0] or (cre.get(n) or ('',))[0]
		inside, at = W.dungeon(n), W.of(n)
		if at and not (0 <= at[1] <= 100 and 0 <= at[2] <= 100):
			at = None                                           # (off its map: that is not its zone)
		if not inside and row[1] and not row[1].isdigit():
			inside = row[1]                                     # (a dungeon, by its name)
		where = town(at[0], at[3], inside) if at else inside or place_name(row[1])
		if not name or not where or where == 'an instance':          # (a rank's own shop: its side is not known here)
			people[n] = None
			return None
		m, x, y = (at[0], num(at[1]), num(at[2])) if at and not inside else (row[1] if row[1].isdigit() else '', '', '')
		people[n] = f'{clean(name)}|{W.side(n)}|{m}|{x}|{y}|{clean(where)}'
		return n

	# the crafting mats' sellers, by the spot the Professions page names
	pkey = {}
	names = collections.defaultdict(list)
	for t in ('units', 'foes'):
		for n, row in F[t].items():
			names[row.split('|')[0]].append(n)
	for n, c in cre.items():
		names[c[0]].append(n)
	for n, o in W.npcs.items():
		names[o.get('name')].append(int(n))

	def of_key(k):
		"""the creature's number behind a key of ProfParts.lua: its name, on that map if several share it"""
		if k in pkey:
			return pkey[k]
		u = punits[k]
		cand = sorted(set(names.get(u[0], ())))
		if len(cand) > 1 and u[4]:
			cand = [n for n in cand if (W.of(n) or (0,))[0] == int(u[4])] or cand
		pkey[k] = cand[0] if cand else None
		return pkey[k]

	sells = collections.defaultdict(set)
	for i, rows in src.items():
		for how, n, _ in rows:
			if how == 'v' and n not in guests:
				sells[i].add(n)

	gather = {}
	with open(os.path.join(ROOT, 'addon', 'NakisEmber', 'Data', 'Gather.lua'), encoding='utf-8') as fh:
		text = fh.read()
	for prof, block in re.findall(r'\[(182|186)\] = \{ name = "\w+", data = \[==\[(.*?)\]==\]', text, re.S):
		for need, item, rows in re.findall(r'^N\|(\d+)\|(\d+)\|[^|]+\|(.*)$', block, re.M):
			best = {}
			for tag, lst in re.findall(r'([KE])=([\d:,]+)', rows):
				best[tag] = max((int(n), int(m)) for m, n in re.findall(r'(\d+):(\d+)', lst))[1]
			if best and (int(item) not in gather or int(need) < gather[int(item)][1]):
				gather[int(item)] = (prof, int(need), best)

	items, loot, seen_loot = {}, collections.defaultdict(list), {}

	def sources_of(i, kind, q, src_text):
		"""the tokens of an item, the most useful first"""
		out = []
		got = re.findall(r'(?:^|,)([FusopvWSMQGqhCDEXRNZI])([\d\-]+):?([\d.]*)', src_text)
		by = collections.defaultdict(list)
		for how, a, b in got:
			by[how].append((a, float(b) if b else 0))
		if i in gather:
			prof, need, best = gather[i]
			out.append(f'g{prof}:{need}:{best.get("K", "")}:{best.get("E", "")}')
			return out
		# a fish is fished, whoever else has one
		for a, b in sorted(by['h'], key=lambda t: -t[1])[:1]:
			row = F['places'].get(int(a))
			if row and b >= 15:
				n, m = row.split('|')
				if n or place_name(m):
					return [f'h{clean(n or place_name(m))}:{num(b)}']
		# sellers
		if i in pitems:
			v = {of_key(k.rstrip('l')) for t in pitems[i] if t[0] == 'v' for k in t[1:].split(',')}
		else:
			v = sells[i] | {int(a) for a, _ in by['v'] if int(a) not in guests}
		v = sorted(n for n in v if n and n not in when and person(n))
		if i not in pitems:
			keep = []
			for s in 'AHB':
				keep += [n for n in v if people[n].split('|')[1] == s][:MOST]
			v = sorted(keep)
		if v:
			out.append('v' + ','.join(map(str, v)))
		if by['q']:
			return out                      # a quest's: the quest lines say it
		wide = max((int(b) for _, b in by['W']), default=0)
		skin = max((int(b) for _, b in by['S']), default=0)
		if skin and (kind == 'leather' or not wide):
			out.append('S' + max(by['S'], key=lambda t: t[1])[0])
		foes = {}
		for how in 'uF':
			for a, b in by[how]:
				foes.setdefault(int(a), b)
		foes = sorted(((b, a) for a, b in foes.items()), key=lambda t: (-t[0], t[1]))
		best = [(b, a) for b, a in foes if person(a)]
		picks = best[:1] + [f for s in 'AH' for f in [next((f for f in best if people[f[1]].split('|')[1] != s), None)] if f and f != best[0]] if best else []
		if wide >= WIDE and kind != 'leather':
			out.append('W' + max(by['W'], key=lambda t: t[1])[0])
		elif best:
			for b, a in dict.fromkeys(picks):
				out.append(f'u{a}:{num(b)}' if b else f'u{a}')
		elif wide:
			out.append('W' + max(by['W'], key=lambda t: t[1])[0])
		for a, b in by['s'][:1]:
			if not skin and person(int(a)):
				out.append(f's{a}:{num(b)}')
		for how in 'QG':
			for a, _ in by[how]:
				q = quests.get(a)
				if q and not q.get('set_aside') and q.get('open') is not False and 'event' not in (q.get('flags') or []):
					side = q.get('faction')
					out.append(f'{how}{side if side in ("A", "H") else "B"}:{a}')
		for a, b in sorted(by['h'], key=lambda t: -t[1])[:1]:
			row = F['places'].get(int(a))
			if row:
				n, m = row.split('|')
				n = n or place_name(m)
				if n:
					out.append(f'h{clean(n)}:{num(b)}')
		for a, _ in by['M'][:1]:
			b = next(b for h, x, b in got if h == 'M' and x == a)
			out.append(f'M{a}:{b or 0}')
		for a, b in sorted(by['o'], key=lambda t: -t[1])[:1]:
			row = F['objects'].get(int(a))
			if row:
				n, z = row.split('|')[:2]
				out.append(f'o{clean(n).replace(":", "")}:{place_name(z)}:{num(b)}')
		for a, b in sorted(by['C'], key=lambda t: -t[1])[:1]:
			box = F['items'].get(int(a))
			if box and box.split('|')[3]:
				out.append(f'C{clean(box.split("|")[3]).replace(":", "")}:{num(b)}')
		for a, _ in by['I'][:1]:
			row = F['places'].get(int(a))
			n = row and (row.split('|')[0] or place_name(row.split('|')[1]))
			if n:
				out.append('I' + clean(n))
		for how in 'DR':
			for a, _ in by[how][:1]:
				out.append(how + a)
		return out

	# one way for each side, and no more than three in all: the tooltip says one line
	def usable(t, side):
		if t[0] == 'v':
			return any(people[int(n)].split('|')[1] in (side, 'B') for n in t[1:].split(','))
		if t[0] in 'us':                                            # (nobody fights their own)
			return people[int(re.findall(r'\d+', t)[0])].split('|')[1] != side
		return t[0] not in 'QG' or t[1] in (side, 'B')

	for i, row in F['items'].items():
		kind, q, lvl, name, text = row.split('|')
		if q == '0' or not text:
			stats['grey or nothing written'] += 1
			continue
		toks = sources_of(i, kind, int(q), text)
		first = {next((k for k, t in enumerate(toks) if usable(t, s)), None) for s in 'AH'}
		toks = [toks[k] for k in sorted(k for k in first if k is not None)]
		if toks:
			items[i] = ';'.join(toks)
			stats['with a way to it'] += 1
		else:
			stats['without one'] += 1
		# what a boss or a rare is known for: good pieces few others drop
		if 'q' not in {h for h in re.findall(r'(?:^|,)([a-zA-Z])\d', text)} and int(q) >= 2 and name:
			wide = max((int(b) for b in re.findall(r'(?:^|,)W[\d\-]+:(\d+)', text)), default=0)
			for a, b in re.findall(r'(?:^|,)u(\d+):([\d.]+)', text):
				rank = (F['units'].get(int(a)) or '|||||0').split('|')[5]
				if float(b) >= 3 and wide < 4 and (int(q) >= 3 or rank in '234'):
					loot[int(a)].append((int(q), float(b), i, name))
	for i in pitems:          # a mat the Farming page has no row for still has its sellers
		if i not in items:
			toks = sources_of(i, 'other', 1, '')
			if toks:
				items[i] = ';'.join(toks)

	# what a mob drops that sells or that a craft takes: the farm mobs' lists, and the mats' own
	drops, grey = collections.defaultdict(dict), {}
	for n, row in F['foes'].items():
		rows = row.split('|')[5]
		for a, b in re.findall(r'(\d+):([\d.]+)', rows):
			if float(b) >= 1:
				drops[n][int(a)] = float(b)
		m = re.search(r'G(\d+)', rows)
		grey[n] = int(m.group(1)) if m else 0
	for i, toks in pitems.items():
		for t in toks:
			m = re.match(r'd(\d+):([\d.]+)$', t)
			n = m and of_key(m.group(1))
			if n and float(m.group(2)) >= 1:
				drops[n].setdefault(i, float(m.group(2)))

	# which crafts take an item
	uses = collections.defaultdict(set)
	folder = os.path.join(ROOT, 'addon', 'NakisEmber_Trades')
	with open(os.path.join(ROOT, 'addon', 'NakisEmber', 'Profession.lua'), encoding='utf-8') as fh:
		lines_of = {m[1].replace(' ', ''): int(m[0]) for m in re.findall(r'\[(\d+)\] = \{ name = "([^"]+)" \}', fh.read())}
	for f in sorted(os.listdir(folder)):
		if f.startswith('Prof_'):
			with open(os.path.join(folder, f), encoding='utf-8') as fh:
				for row in re.findall(r'^C\|(.*)$', fh.read(), re.M):
					for i in re.findall(r'(\d+):\d+', row.split('|')[9]):
						uses[int(i)].add(lines_of[f[5:-4]])
	# who can be skinned: the server's own list, and those players skinned in Forever
	hides = {int(r['Entry']) for r in places.DUMP['creature_template'] if int(r.get('SkinningLootId') or 0)}
	for row in F['items'].values():
		hides |= {int(n) for n in re.findall(r'(?:^|,)s(\d+)', row.split('|')[4])}
	hides = sorted(hides)

	print(dict(stats), 'items', len(items), 'people', sum(1 for v in people.values() if v), 'unplaced', sum(1 for v in people.values() if not v),
		'known for', len(loot), 'drops', len(drops), 'hides', len(hides))
	print(collections.Counter(v[0] for v in items.values()))
	if '--check' in sys.argv:
		return
	used = {int(n) for v in items.values() for t in v.split(';') if t[0] in 'vus' for n in re.findall(r'\d+', t.split(':')[0])}
	lines = ["-- Made by route/build_tips.py. Do not edit by hand. What the tooltips know (Say.lua reads one line at a time, when you hover).",
		"-- From our Farming and Professions pages' data and cMaNGOS classic-db (GPL-3); see THIRD_PARTY.md. Loaded at the first hover, never at login.",
		"--   items: a string for every 500 numbers, lines of  item=ways, the most useful first:",
		"--     v<who>,<who>.. sold by (V<n>: the list of that number in sellers), g<skill line>:<skill>:<map>:<map> picked or mined (most in, Kalimdor and the Eastern Kingdoms), S<lo>-<hi> skinned,",
		"--     W<lo>-<hi> many mobs, u<who>:<%> dropped by, s<who>:<%> skinned from, Q<side>:<quest> its reward, G<side>:<quest> given for it,",
		"--     h<water>:<%> fished, M<skill line>:<skill> made, o<chest>:<place>:<%>, C<what>:<%> found inside, I<place>, D<lo>-<hi> disenchanted, R<rank> PvP",
		"--   people: who=name|side|map|x|y|place    loot: who=item:quality:%:name;..  (a boss or a rare; ;+4 = four more)    drops: who=<grey copper>|item:%,..",
		"--   uses: item=<skill line>,..  the crafts that take it",
		"--   hides: who can be skinned, each number as the step from the one before",
		"local NR = _G.EmbertraceTipsHost", "if not NR then return end", "NR.tipFacts = {", "\titems = {"]
	# many wares have the very same sellers: each such list is written once, and pointed at (V<n>)
	same = collections.Counter(t for v in items.values() for t in v.split(';') if t[0] == 'v')
	lists = [t[1:] for t, c in same.items() if c > 1 and len(t) > 8]
	at = {'v' + v: f'V{k + 1}' for k, v in enumerate(lists)}
	bins = collections.defaultdict(list)
	for i in sorted(items):
		bins[i // BUCKET].append(f'{i}=' + ';'.join(at.get(t, t) for t in items[i].split(';')))
	for b in sorted(bins):
		lines.append(f'\t\t[{b}] = [[\n' + '\n'.join([''] + bins[b]) + '\n]],')
	lines.append('\t},')
	lines += ['\tsellers = {'] + [f'\t\t"{v}",' for v in lists] + ['\t},']

	def table(name, rows):
		lines.append(f'\t{name} = {{')
		bins = collections.defaultdict(list)
		for n in sorted(rows):
			bins[n // 2000].append(f'{n}={rows[n]}')
		for b in sorted(bins):
			lines.append(f'\t\t[{b}] = [[\n' + '\n'.join([''] + bins[b]) + '\n]],')
		lines.append('\t},')
	table('people', {n: v for n, v in people.items() if v and n in used})
	best = {}
	for n, rows in loot.items():
		rows.sort(key=lambda r: (-r[0], -r[1], r[2]))
		best[n] = ';'.join(f'{i}:{q}:{num(b)}:{clean(nm).replace(":", ",") if ":" in nm else clean(nm)}' for q, b, i, nm in rows[:KNOWN_FOR]) + (f';+{len(rows) - KNOWN_FOR}' if len(rows) > KNOWN_FOR else '')
	table('loot', best)
	table('drops', {n: f'{grey.get(n, 0)}|' + ','.join(f'{i}:{num(b)}' for i, b in sorted(d.items(), key=lambda t: (-t[1], t[0]))) for n, d in drops.items() if d})
	table('uses', {i: ','.join(map(str, sorted(v))) for i, v in uses.items()})
	steps, last = [], 0
	for n in hides:
		steps.append(str(n - last))
		last = n
	lines.append('\thides = "' + ','.join(steps) + '",')
	lines.append('}')
	os.makedirs(os.path.dirname(OUT), exist_ok=True)
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('\n'.join(lines) + '\n')
	print(os.path.getsize(OUT))


if __name__ == '__main__':
	main()
