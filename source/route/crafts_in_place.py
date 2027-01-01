"""crafts_in_place.py: the corrections by hand to the craft plans (questdb/corrections/craft-plans.json).

  python route/crafts_in_place.py            all eight, as they stand in addon/NakisEmber_Trades
  python route/crafts_in_place.py alchemy    just one

build_professions.py calls correct() and page() on every craft it makes, as the last thing before it writes. Run by itself,
this brings the made files up to date with the very same words, for when the builder's sources are not at hand. Twice does nothing new.
"""
import json
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CRAFTS = {'alchemy': (171, 'Alchemy'), 'blacksmithing': (164, 'Blacksmithing'), 'leatherworking': (165, 'Leatherworking'), 'tailoring': (197, 'Tailoring'),
	'engineering': (202, 'Engineering'), 'enchanting': (333, 'Enchanting'), 'cooking': (185, 'Cooking'), 'firstaid': (129, 'First Aid')}
CHUNK, TOP, CAPS = 15, 300, (75, 150, 225, 300)
NEW_ROWS = [
	'--   T|item (0: a place)|name|what does as well|m<recipe that makes it> or v<copper>|recipes that need it, or *   (a tool)',
	'--   M|quest|item:n,...   (what it asks you to bring)   F|faction|name|A or H where it serves one side',
	'--   Q rows go on: |from what level|the quest before it=its name   (or |feast)   T with x: a place no town has',
	'--     and where from has z<n>: only for that turn of the trade (TURNS in Profession.lua). Corrections by hand: questdb/corrections/craft-plans.json']


def read(*path):
	with open(os.path.join(ROOT, *path), encoding='utf-8') as fh:
		return json.load(fh)


def words():
	return read('questdb', 'corrections', 'craft-plans.json')


def pieces(a, z):
	"""one recipe from a to z in the plan's small steps: cut at every new rank, and never more than CHUNK points"""
	at = [a] + [c for c in CAPS if a < c < z] + [z]
	for x, y in zip(at, at[1:]):
		size = math.ceil((y - x) / math.ceil((y - x) / CHUNK))
		for s in range(x, y, size):
			yield s, min(s + size, y)


def tries(yellow, grey, a, z):
	"""how many to make for these points: yellow and green give one only now and then"""
	return math.ceil(sum(1 if s < yellow else (grey - yellow) / (grey - s) for s in range(a, z)) - 1e-9)


def steps(pins, recipes, side):
	out = []
	for i, pin in enumerate(pins):
		a, spell, z = pin[0], pin[1], pins[i + 1][0] if i + 1 < len(pins) else TOP
		c = recipes[str(spell)]
		at, yellow, grey = int(c[3]), int(c[4]), int(c[6])
		assert at <= a and z <= grey, (c[2], a, z)
		out += [f'{side}|{x}|{y}|{spell}|{tries(yellow, grey, x, y)}' for x, y in pieces(a, z)]
	return out


def who_may(fix, by, recipes):
	"""what a recipe asks of you: the skill, a standing with somebody (each side its own), one turn of the trade"""
	people = {r.split('|')[1]: r.split('|')[3] for r in by.get('N', ())}
	turn = {str(s): n for n, all_ in fix.get('only', {}).items() for s in all_}
	asks = {str(s): w for w, all_ in fix.get('standing', {}).items() for s in all_}
	names = {r.split('|')[1]: r.split('|')[2:3] + [''] for r in by.pop('F', ())}
	sides = fix.get('factions', {})
	own = [f for f in sides if sides[f][1]]          # (the Alliance's and the Horde's supply people)
	used = set()
	for spell, c in recipes.items():
		c[3] = str(fix.get('learned', {}).get(spell, c[3]))
		src = [w for w in c[11].split(';') if not re.match(r'z\d', w)]
		if spell in asks:
			src = [w for w in src if not re.match(r'r\d', w)] + ['r' + asks[spell]]
		mine = next((w for w in src if w[0] == 'r' and w[1:].split(':')[0] in own), None)
		if mine and {'A', 'H'} <= {people.get(w[1:]) for w in src if w[0] == 'v'}:
			src = [w for w in src if w[0] != 'r'] + [f"r{f}:{mine.split(':')[1]}" for f in own]
		few = 'l' in src          # (read at the very end)
		src = [w for w in src if w != 'l'] + (['z' + turn[spell]] if spell in turn else []) + (['l'] if few else [])
		c[11] = ';'.join(src)
		used |= {w[1:].split(':')[0] for w in src if re.match(r'r\d', w)}
	by['F'] = ['|'.join(['F', f] + (sides.get(f) or names[f])) for f in sorted(used, key=int)]


def tools_and_asks(fix, by, key, recipes):
	"""T rows: the tools and places a recipe needs; M rows: what a quest for a recipe or a rank wants you to bring"""
	by['T'] = [f"T|{t['item']}|{t['name']}|{','.join(map(str, t['also']))}|{t['get']}|{','.join(str(s) for s in t['spells'] if str(s) in recipes)}"
		for t in fix.get('tools', {}).get(key, ())]
	quests = read('questdb', 'data', 'quests.json')
	names = dict(r[2:].split('=', 1) for r in by['I'])
	asks = {}
	for q in {int(r.split('|')[1]) for r in by.get('Q', ())} | set(fix['rank_quests'].get(key, ())):
		want = [(i, n) for kind, i, n in (quests.get(str(q)) or {}).get('turn_in_items') or () if kind == 'i']
		if want:
			asks[q] = want
			for i, _ in want:
				names.setdefault(str(i), fix['names'].get(str(i)))
	by['M'] = [f"M|{q}|{','.join(f'{i}:{n}' for i, n in asks[q])}" for q in sorted(asks)]
	used = {x.split(':')[0] for c in recipes.values() for x in c[10].split(',')} | {str(i) for want in asks.values() for i, _ in want}
	names = {i: n for i, n in names.items() if i in used}
	assert not {'None', 'DEPRECATED ITEM'} & set(names.values()), 'a part the game has no name for: put its recipe in not_in_game'
	by['I'] = [f'I|{i}={names[i]}' for i in sorted(names, key=int)]
	assert all(names.values()), 'an item without a name: put it in names'
	return {str(i): fix['sold'][str(i)] for want in asks.values() for i, _ in want if str(i) in fix['sold']}


def before(rows):
	"""Q rows: from what level a quest is given, and the quest that comes before it (Imperial Plate: level 50, after A Blue Light Bargain)"""
	quests = read('questdb', 'data', 'quests.json')
	out = []
	for row in rows:
		r = row.split('|')
		q = quests.get(r[1]) or {}
		first = next((str(i) for i in q.get('pre') or () if str(i) in quests), None)
		if r[6] != 'feast':
			r[6:] = [str(q.get('min_level') or 1)] + ([f"{first}={quests[first]['name']}"] if first else []) if first or (q.get('min_level') or 1) > 1 else ['']
		out.append('|'.join(r))
	return out


def correct(skill, text):
	"""the rows of one craft with every correction in them"""
	fix, key = words(), str(skill)
	by = {}
	for row in text.split('\n'):
		by.setdefault(row.split('|', 1)[0], []).append(row)
	recipes = {r.split('|')[1]: r.split('|') for r in by['C']}
	for spell in fix.get('not_in_game', {}):          # (its parts have no name in the game's own table)
		recipes.pop(spell, None)
	assert not any(row.split('|')[3] in fix.get('not_in_game', {}) for k in 'SAH' for row in by.get(k, ())), 'a plan with a recipe nobody has'
	who_may(fix, by, recipes)
	by['C'] = ['|'.join(r) for r in recipes.values()]
	pins = fix.get('plans', {}).get(key)
	if pins:
		for k in 'SAH':
			by.pop(k, None)
		for k in pins:
			by['S' if k == 'both' else k] = steps(pins[k], recipes, 'S' if k == 'both' else k)
	sold = tools_and_asks(fix, by, key, recipes)
	price = dict(x.split(':') for x in by['V'][0][2:].split(',') if x)
	price.update((i, str(c)) for i, c in fix.get('prices', {}).items() if i in price)
	price.update((i, str(c)) for i, c in sold.items())
	by['V'] = ['V|' + ','.join(f'{i}:{price[i]}' for i in sorted(price, key=int))]
	weight = dict(x.split('=') for x in by['W'][0][2:].split(';') if x)
	weight.update((i, f'{w:g}') for i, w in fix.get('weights', {}).items() if any(f',{i}:' in f',{c[10]}' for c in recipes.values()))
	by['W'] = ['W|' + ';'.join(f'{i}={weight[i]}' for i in sorted(weight, key=int))]
	by['Q'] = before(by.get('Q', ()))
	order = ['R', 'V', 'W', 'K', 'I', 'Q', 'D', 'F', 'O', 'T', 'M', 'N', 'C', 'S', 'A', 'H']
	assert not set(by) - set(order), set(by) - set(order)
	return '\n'.join(row for k in order for row in by.get(k, ()))


def notes(skill, text):
	"""what the pages want to know besides, in Lua lines under the craft's own string: goods a vendor hands you by the handful,
	where a part comes from, recipes that drop and can't be sold"""
	fix, rows = words(), text.split('\n')
	sold = {x.split(':')[0] for x in rows[1][2:].split(',')}
	parts = {r[2:].split('=')[0] for r in rows if r[:2] == 'I|'}
	mine = {r.split('|')[9] for r in rows if r[:2] == 'C|'}
	out = {'pack': ''.join(f'{i}={n},' for n, all_ in fix['packs'].items() for i in all_ if str(i) in sold),
		'way': ''.join(f'\\nI|{i}|{w}' + ''.join(f'\\nU|{u}|{fix["ways_people"][u]}' for u in (w[1:].split(',') if w[0] == 'v' else ()))
			for i, w in fix['ways'].items() if i in parts),
		'bound': ''.join(f'{i},' for i in fix['bound'] if str(i) in mine)}
	head = 'local N = NR.profNotes or { pack = ",", way = "", bound = "," }\nNR.profNotes = N\n'
	lines = ''.join(f'N.{k} = N.{k} .. "{v}"\n' for k, v in out.items() if v)
	return lines and head + lines


def page(key, text):
	"""the plan as a page to read: route/out/prof-<name>.md"""
	rows = [r.split('|') for r in text.split('\n')]
	names = {i: n for i, n in (r[1].split('=', 1) for r in rows if r[0] == 'I')}
	recipes = {r[1]: r for r in rows if r[0] == 'C'}
	people = {r[1]: r for r in rows if r[0] == 'N'}
	quests = {r[1]: r for r in rows if r[0] == 'Q'}

	def tell(c, side):
		for w in c[11].split(';'):
			m = re.match(r'([a-z])(\d*)', w)
			k, i = m.group(1), m.group(2)
			if k in 'atswx':
				return {'a': 'known from the start', 't': 'trainer', 's': 'trainer', 'w': 'drops in the world', 'x': 'not known'}[k]
			if k == 'q':
				return 'quest ' + quests[i][2]
			if k in 'vd' and (side is None or people[i][3] in ('B', side)):
				return {'v': 'sold by ', 'd': 'drops from '}[k] + people[i][2]
		return '?'
	md = [f'# {CRAFTS[key][1]}: skill-up plan', '', '_Made by `route/build_professions.py`. Crafts are estimates from the skill-up chances._']
	both = any(r[0] == 'S' for r in rows)
	for s in 'S' if both else 'AH':
		md += ['', '## ' + {'S': 'Both sides', 'A': 'Alliance', 'H': 'Horde'}[s], '',
			'| Skill | Make | About | Recipe | Materials |', '|---|---|---:|---|---|']
		for r in rows:
			if r[0] == s:
				c = recipes[r[3]]
				mats = ', '.join(f'{int(n) * int(r[4])} {names[i]}' for i, n in (x.split(':') for x in c[10].split(',')))
				md.append(f'| {r[1]}-{r[2]} | {c[2]} | {r[4]} | {tell(c, None if both else s)} | {mats} |')
	return '\n'.join(md) + '\n'


def rewrite(skill, lua):
	"""a made file with the corrections in its rows"""
	head, text, end = re.match(r'(.*?\[=+\[\n)(.*)(\n\]=+\]\n)', lua, re.S).groups()
	lines = [x for x in head.split('\n') if x not in NEW_ROWS]
	at = next(i for i, x in enumerate(lines) if x.startswith('local NR'))
	text = correct(skill, text)
	return '\n'.join(lines[:at] + NEW_ROWS + lines[at:]) + text + end + notes(skill, text)


def main():
	for key in sys.argv[1:] or CRAFTS:
		skill, name = CRAFTS[key]
		path = os.path.join(ROOT, 'addon', 'NakisEmber_Trades', 'Prof_' + name.replace(' ', '') + '.lua')
		with open(path, encoding='utf-8', newline='') as fh:
			old = fh.read()
		new = rewrite(skill, old)
		with open(path, 'w', encoding='utf-8', newline='') as fh:
			fh.write(new)
		text = new.split('[==[\n', 1)[1].rsplit('\n]==]', 1)[0]
		with open(os.path.join(HERE, 'out', f'prof-{key}.md'), 'w', encoding='utf-8', newline='\n') as fh:
			fh.write(page(key, text))
		a, b = set(old.split('\n')), set(new.split('\n'))
		print(f'{name}: {len(b - a)} rows new or changed, {len(a - b)} gone, {len(new.encode()) - len(old.encode()):+d} bytes')


if __name__ == '__main__':
	main()
