"""The words of a quest with several places to work, against the words the game uses for it.

A step at one of a quest's places is done when the objectives it names are done (Guide.lua G.partsDone), and it names them by
name. Our names are those of the things you kill, click or loot; the game may say it in words of its own ("Scare Legacki",
"Attack Plan: Ironforge destroyed", "Tower One marked"), and a step may also name the chest an item comes out of. Then no name
fits, the step waits for the whole quest, and the arrow stays at a place where nothing is left to do. Such a step gets
`obj` = the game's own words for its part. So does one whose words say how many ("6 Skunks repelled"): the game's line is
"Skunks repelled" with a counter of its own beside it.

python3 route/parts.py --check      what is missing (exit 1)
python3 route/parts.py --write      put it into the routes (no row moves)
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
DATA = os.path.join(ROOT, 'addon', 'NakisEmber_Routes')

# names of ours that no record ties to an objective: read by eye against the game's words
BY_HAND = {
	(88812, 'touch the three power stones in the ruins'): ['First Power Stone', 'Second Power Stone', 'Third Power Stone'],
	(95108, 'smash the two cauldrons in the Deadwood Death Mystic camp'): ['First Cauldron Destroyed', 'Second Cauldron Destroyed'],
	(94829, 'bury the mementos in the Loose Soil'): ['Mementos buried'],
	(515, "a Lesser Troll's Blood Elixir is made by alchemists. Buy it at the Auction House if you need to"): ["Lesser Troll's Blood Elixir"],
	(5181, "Horgus' Skull"): ['Skull of Horgus'],
	(93444, 'Tender Nightsaber Haunch'): ['Ghansurok baited with Nightsaber meat'],
	(96608, 'Basic Campfire'): ['Sit near the campfire', 'Gain the Boosted Rest buff'],
	(97485, 'Incense Burner'): ['Spread incense'],
	(5247, 'an Enchanted Thorium Bar is made by enchanters, and the Crystal Restore by alchemists. Buy both at the Auction House if you need to'): ['Enchanted Thorium Bar', 'Crystal Restore'],
	(91564, 'a Mechanical Repair Kit is made by engineers. Buy it at the Auction House if you need to'): ['Mechanical Repair Kit'],
	(90854, 'Cured Rugged Hide is made by leatherworkers. Buy it at the Auction House if you need to'): ['Cured Rugged Hide'],
	(8332, 'a Large Brilliant Shard comes from enchanters (disenchanting). Buy it at the Auction House if you need to'): ['Large Brilliant Shard'],
	(1073, 'an Elixir of Minor Fortitude is made by alchemists. Buy it at the Auction House if you need to'): ['Elixir of Minor Fortitude'],
	(116, 'buy a Keg of Thunderbrew from an innkeeper or drink vendor'): ['Keg of Thunderbrew'],
}

# the record has no words the game itself would show (its "objectives" are the makers' own marks): these wait for the whole quest
UNSURE = {(2932, 'set the pike in the Witherbark village'),
	(654, 'the Field Testing Kit comes with the quest. If you lose it, Alessandro Luca in the Undercity sells another')}


def plain(t):
	"""Guide.lua objName."""
	t = (t or '').strip()
	t = re.sub(r'^\d+/\d+\s*', '', t)
	t = re.sub(r'\s*:?\s*\d+/\d+\s*$', '', t)
	return re.sub(r'\s+slain$', '', t).strip().lower()


def named(labels, objs):
	"""Guide.lua named: -> the objectives (from 0) these names fit, and the names that fit none."""
	out, lost = set(), []
	for name in labels:
		want = plain(name)
		hit = {i for i, o in enumerate(objs) if plain(o) == want}
		if not hit:
			near = [i for i, o in enumerate(objs) if plain(o).startswith(want + ' ')]
			hit = set(near) if len(near) == 1 else set()
		if hit: out |= hit
		else: lost.append(name.strip())
	return out, lost


class Words:
	def __init__(self):
		def load(f):
			with open(os.path.join(ROOT, 'questdb', 'data', f + '.json'), encoding='utf-8') as fh: return json.load(fh)
		self.quests, self.names = load('quests'), {}
		for kind, f in (('npc', 'npcs'), ('item', 'items'), ('object', 'objects')):
			for i, v in load(f).items(): self.names['%s:%s' % (kind, i)] = v.get('name') if isinstance(v, dict) else v

	def objectives(self, q):
		"""The quest's lines as the game says them, and what each is about: [(words, [names])], then the names of the
		things that only give an item or stand for a line (a chest, a cage)."""
		rec = self.quests.get(str(q)) or {}
		said = [re.sub(r'^\d+/\d+\s*', '', x).strip() for x in (rec.get('objective_text') or '').split('\n') if re.match(r'^\d+/\d+ ', x)]
		own = [o for o in rec.get('objectives') or [] if not o.get('extra')]
		lines, by = [], []
		for n, o in enumerate(own):
			name = self.names.get(o.get('target'))
			lines.append(o.get('said') or name or (said[n] if len(said) == len(own) else None))
			by.append(name)
		if (not lines or None in lines) and said: lines, by = said, [None] * len(said)
		if None in lines: return None, None, None
		return lines, by, {self.names.get(o.get('target')) for o in rec.get('objectives') or [] if o.get('extra')} - {None}

	def by_place(self, s, twins):
		"""Several places under the same words ("Credit"): each line of the quest belongs to the place nearest its own spot."""
		own = [o for o in (self.quests.get(str(s['q'])) or {}).get('objectives') or [] if not o.get('extra')]
		lines = self.objectives(s['q'])[0]
		if len(own) != len(lines): return None
		mine, spare, taken = [], [], set()
		for o, line in zip(own, lines):
			spots = [p for p in (o.get('seen') or o.get('area') or []) if any(t.get('pos') and p[0] == t['pos'][0] for t in twins)]
			if not spots: spare.append(line); continue
			d, n = min(((p[1] - t['pos'][1]) ** 2 + (p[2] - t['pos'][2]) ** 2, n) for p in spots for n, t in enumerate(twins) if t.get('pos') and p[0] == t['pos'][0])
			taken.add(n)
			if twins[n] is s: mine.append(line)
		if len(spare) == len(lines): return None          # (no spot known: Guide.lua G.partOf reads the compass in the words, or learns)
		if spare and not (len(spare) == 1 and len(taken) == len(twins) - 1): return '?? no place for ' + ' | '.join(spare)
		return ', '.join(mine or spare) or '?? no line for this place'

	def part(self, s, twins=()):
		"""-> the words for this step's `obj`, None when its own do, or a string that says what is not known. twins: the
		quest's steps with the same words, this one among them."""
		q, rec = s['q'], self.quests.get(str(s['q'])) or {}
		title = rec.get('name') or ''
		m = re.match(r'^' + re.escape(title) + r': (.+)$', s['text']) or re.match(r'^.+?: (.+)$', s['text'])
		if not m or (q, m[1]) in UNSURE: return None
		lines, by, extra = self.objectives(q)
		if not lines or len(lines) < 2: return None
		labels = (s['obj'] if isinstance(s.get('obj'), str) else m[1]).split(',')
		got, lost = named(labels, lines)
		if got and not lost: return None
		if not got and len(twins) > 1 and not isinstance(s.get('obj'), str): return self.by_place(s, twins)
		if isinstance(s.get('obj'), str): return '?? ' + s['obj']
		left = []
		for name in lost:
			n = plain(name)
			hit = {i for i, b in enumerate(by) if b and plain(b) == n} or {i for i, l in enumerate(lines) if (' ' + plain(l) + ' ').count(' ' + n + ' ')}
			if len(hit) == 1: got |= hit
			elif (q, m[1]) in BY_HAND: got |= {i for i, l in enumerate(lines) if l in BY_HAND[q, m[1]]}
			elif not any(plain(e) == n for e in extra): left.append(name)
		if left or not got: return '?? ' + ' / '.join(left or lost) + ' <> ' + ' | '.join(lines)
		return ', '.join(lines[i] for i in sorted(got))


	def counted(self, s):
		"""-> the words of a step that says how many, without the numbers, when the game has a line like that; else None."""
		words = s['text'].partition(': ')[2]
		if isinstance(s.get('obj'), str) or '. ' in words: return None      # (whole sentences are ours, not names)
		rec, labels = self.quests.get(str(s['q'])) or {}, words.split(', ')
		bare = [re.sub(r'^((?:Slay|Kill) )?\d+ (?=\S)', lambda m: m[1] or '', x) for x in labels]
		said = [o.get('text') for o in rec.get('recorded_objectives') or []] or self.objectives(s['q'])[0] or []
		return ', '.join(bare) if bare != labels and named([b for b, x in zip(bare, labels) if b != x], said)[0] else None


def places(route):
	"""the do steps of the quests with more than one of them (a thing to buy is one; a standing to reach is not: it comes last): (number, step, the quest's steps with the same words)"""
	by = {}
	for i, s in enumerate(route['steps'], 1):
		if s['k'] == 'do' and s.get('q') and not s.get('repgoal'): by.setdefault(s['q'], []).append((i, s))
	for l in by.values():
		if len({(s['text'], tuple(s.get('pos') or ())) for _, s in l}) > 1:
			for i, s in l: yield i, s, [t for _, t in l if t['text'] == s['text']]


def main():
	sys.path.insert(0, HERE)
	import ledger
	words, todo, dark = Words(), {}, []
	for key, r in sorted(ledger.load_routes().items()):
		for i, s, twins in places(r):
			w = words.part(s, twins)
			if not w: continue
			if w.startswith('??'): dark.append((key, i, s['q'], s['text'], w))
			else: todo[key, i] = (r['file'], s, w)
		for i, s in enumerate(r['steps'], 1):
			w = words.counted(s) if s['k'] == 'do' and s.get('q') and (key, i) not in todo else None
			if w: todo[key, i] = (r['file'], s, w)
	for (key, i), (_, s, w) in todo.items(): print('%-26s %4d %6d  %s  ->  %s' % (key, i, s['q'], s['text'], w))
	for d in dark: print('not known: %s %d %d  %s  %s' % d)
	print('%d steps without the game\'s words, %d not known' % (len(todo), len(dark)))
	if '--write' in sys.argv:
		for (key, i), (f, s, w) in todo.items():
			p = os.path.join(DATA, f)
			with open(p, encoding='utf-8', newline='') as fh: src = fh.read()
			at = src.index('NR.routes["%s"] = ' % key)
			lines = src[at:].split('\n')
			n = [x for x, l in enumerate(lines) if l.startswith('\t{ k = "')][i - 1]
			text = 'text = "' + s['text'].replace('\\', '\\\\').replace('"', '\\"') + '"'
			assert text in lines[n] and ' obj = ' not in lines[n], lines[n]
			lines[n] = lines[n].replace(text, text + ', obj = "' + w.replace('\\', '\\\\').replace('"', '\\"') + '"', 1)
			with open(p, 'w', encoding='utf-8', newline='') as fh: fh.write(src[:at] + '\n'.join(lines))
		print('written')
	elif '--check' in sys.argv and todo: sys.exit(1)


if __name__ == '__main__': main()
