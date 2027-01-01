"""What a quest's goals are called in English, in the game's own order -> addon/NakisEmber/Data/GoalWords.lua.

A quest with several places is worked on place by place, and each step names its part in English words (Guide.lua `named`).
In a game in another language no line of the quest log has those words: the step never knew that its part was done, and the arrow
stayed where nothing was left to do. This list says which line is which. An English game never keeps it.

python3 route/goal_words.py            write it
python3 route/goal_words.py --check    exit 1 when it is out of date
"""
import os
import re
import sys

import parts

OUT = os.path.join(parts.ROOT, 'addon', 'NakisEmber', 'Data', 'GoalWords.lua')
HEAD = '''-- Made by route/goal_words.py from the quest data and the routes. Do not edit by hand. GPL v3.
-- What a quest's goals are called in English, in the game's own order: "kind and how many, name; ...". Core.lua gives each line
-- of the quest log its name by it. Only for a game in another language: an English one says it itself.
local _, NR = ...
if NR.english then return end
NR.goalWords = {
'''


def goals(words, q):
	"""-> [(kind, how many, name)] of a quest with two goals or more, in the game's order; "?" is one whose words nobody knows
	(a place to have been at). None when the order is a guess."""
	lines = words.objectives(q)[0]
	rec = words.quests.get(str(q)) or {}
	own = [o for o in rec.get('objectives') or [] if not o.get('extra')]
	if not lines and any(words.names.get(o.get('target')) for o in own): lines = [o.get('said') or words.names.get(o.get('target')) or '?' for o in own]
	if not lines or len(lines) < 2 or any(';' in x for x in lines): return None
	seen = [o for o in rec.get('recorded_objectives') or [] if o.get('type') != 'reputation']
	if len(own) != len(lines):
		own = seen if len(seen) == len(lines) else [{}] * len(lines)
	rows = [({'monster': 'm', 'item': 'i'}.get(o.get('log') or o.get('type'), 'o'), o.get('need') or 0, re.sub(r'\s+slain$', '', x)) for o, x in zip(own, lines)]
	if not any(o.get('log') or o.get('type') for o in own): return None      # (only the makers' own marks: the order is a guess)
	said = [parts.plain(o.get('text')) for o in seen]
	mine = [parts.plain(r[2]) for r in rows]
	if said != mine and sorted(said) == sorted(mine): rows = [rows[mine.index(x)] for x in said]      # the log itself has the last word
	return rows


def build():
	sys.path.insert(0, parts.HERE)
	import ledger
	words, out = parts.Words(), {}
	for r in ledger.load_routes().values():
		for s in r['steps']:
			if s['k'] == 'do' and s.get('q') and s['q'] not in out:
				g = goals(words, s['q'])
				if g: out[s['q']] = ';'.join('%s%d %s' % x for x in g)
	return HEAD + ''.join('\t[%d] = "%s",\n' % (q, v.replace('\\', '\\\\').replace('"', '\\"')) for q, v in sorted(out.items())) + '}\n'


if __name__ == '__main__':
	text = build()
	if '--check' in sys.argv:
		with open(OUT, encoding='utf-8') as fh: same = fh.read() == text
		print('up to date' if same else 'out of date: python3 route/goal_words.py')
		sys.exit(0 if same else 1)
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh: fh.write(text)
	print('%d quests, %d KB' % (text.count('\t['), len(text) // 1024))
