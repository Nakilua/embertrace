"""read_summons: which creatures only appear after you do something, from cMaNGOS Classic-DB (GPL v3).

Verog the Dervish stands nowhere until the
Kolkar at his camp die: the server summons him. The emulator's scripts say so for every such
creature, and that is all read here, nothing guessed:

  creature_ai_scripts     a creature's own script: on its death (event 6) or in a fight, it summons
                          (action 12, or 32 at a fixed spot) another creature
  dbscripts_on_*          scripts run when a creature dies, a quest is taken or handed in, an object
                          is used, a spell is cast, an event fires: command 10 summons a creature
  creature                the creatures that stand in the world (a summoned one usually has no row)

  python questdb/tools/read_summons.py      -> questdb/data/summons.json and questdb/data/summon-hints.json
  { "<creature>": { "spawns": n placed in the world,
                    "by": [ { "how": "death" | "fight" | "quest_start" | "quest_end" | "object" | "spell" | "event" | "gossip",
                              "of": id (the creature that dies, the quest, the object...), "chance": % } ] } }
Only creatures something summons are listed. Needs questdb/.sources/cmangos (gitignored).
"""
import gzip
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
from read_cmangos import _tuples, path

SRC = os.path.join(ROOT, '.sources', 'cmangos')
OUT = os.path.join(ROOT, 'data', 'summons.json')
HINTS = os.path.join(ROOT, 'data', 'summon-hints.json')
DBS = {'dbscripts_on_creature_death': 'death', 'dbscripts_on_quest_start': 'quest_start', 'dbscripts_on_quest_end': 'quest_end',
       'dbscripts_on_go_use': 'object_guid', 'dbscripts_on_go_template_use': 'object', 'dbscripts_on_spell': 'spell',
       'dbscripts_on_event': 'event', 'dbscripts_on_gossip': 'gossip', 'dbscripts_on_relay': 'relay',
       'dbscripts_on_creature_movement': 'walk'}
WANT = set(DBS) | {'creature_ai_scripts', 'creature', 'gameobject', 'dbscript_random_templates', 'quest_template', 'item_template'}


# Calls the emulator's scripts do not hold (its own C++ does them), written by hand with where we know it from.
# The Shadowy Assassins jump Magistrate Maleb when Foreboding Plans is handed in, and only they drop
# Assassin's Contract (the route check found 522 with no place to send anyone).
HAND = {2434: [('quest_end', 510)]}
HAND_HINTS = {'522': 'The Shadowy Assassins come for Magistrate Maleb after you hand in Foreboding Plans. Kill them for the contract.'}


def read():
	cols, cur, rows = {}, None, {t: [] for t in WANT}
	with gzip.open(path(SRC), 'rt', encoding='utf-8', errors='replace') as f:
		for line in f:
			if line.startswith('CREATE TABLE `'):
				cur = line.split('`')[1]
				if cur in WANT:
					cols[cur] = []
				continue
			if cur and line.startswith('  `') and cur in cols:
				cols[cur].append(line.split('`')[1])
				continue
			if line.startswith(')'):
				cur = None
				continue
			if line.startswith('INSERT INTO `'):
				t = line.split('`')[1]
				if t in WANT:
					c = cols[t]
					keep = {'quest_template': ('entry', 'SrcItemId'), 'item_template': ('entry', 'name')}.get(t)
					for r in _tuples(line, line.index('VALUES') + 6):
						d = dict(zip(c, r))
						rows[t].append({k: d[k] for k in keep} if keep else d)
	return rows


def build(rows):
	spawns = {}
	for r in rows['creature']:
		spawns[r['id']] = spawns.get(r['id'], 0) + 1
	go_entry = {r['guid']: r['id'] for r in rows['gameobject']}
	out = {}

	def add(npc, how, of, chance=100):
		if not npc or npc == of:
			return
		e = out.setdefault(npc, {'spawns': spawns.get(npc, 0), 'by': []})
		b = {'how': how, 'of': of, 'chance': chance}
		if b not in e['by']:
			e['by'].append(b)
	# a relay script is a script other scripts start (AI action 53, script command 45), by its id
	# or through a random template (a negative id: one of the template's relays, by chance)
	pick = {}
	for r in rows['dbscript_random_templates']:
		if r['type'] == 0:
			pick.setdefault(r['id'], []).append((r['target_id'], r['chance']))
	callers = {}               # relay id -> [(how, of, chance)]

	def calls(relay, how, of, chance):
		if relay > 0:
			callers.setdefault(relay, []).append((how, of, chance))
		elif relay < 0:
			for target, c in pick.get(-relay, []):
				callers.setdefault(target, []).append((how, of, chance * (c or 100) // 100))
	for r in rows['creature_ai_scripts']:
		how = 'death' if r['event_type'] == 6 else 'fight'
		for k in (1, 2, 3):
			t, p1 = r[f'action{k}_type'], r[f'action{k}_param1']
			if t in (12, 32):        # summon (32: at a spot of its own)
				add(p1, how, r['creature_id'], r['event_chance'])
			elif t == 53:
				calls(p1, how, r['creature_id'], r['event_chance'])
	direct = []
	for t, how in DBS.items():
		for r in rows[t]:
			of, h = r['id'], how
			if how == 'object_guid':
				of, h = go_entry.get(of, of), 'object'
			if r.get('command') == 10:
				direct.append((r.get('datalong'), h, of))
			elif r.get('command') == 45:
				calls(r.get('datalong') or -(r.get('dataint') or 0), h, of, 100)
	# a summon inside a relay belongs to whoever starts the relay (two hops at most)
	def resolve(how, of, chance, depth=0):
		if how != 'relay':
			yield how, of, chance
		elif depth < 3:
			for h2, of2, c2 in callers.get(of, []):
				yield from resolve(h2, of2, chance * c2 // 100, depth + 1)
	for npc, how, of in direct:
		for h, o, c in resolve(how, of, 100):
			add(npc, h, o, c)
	return out


def names(text):
	"""'A', 'A and B', 'A, B and C'"""
	text = [t for t in text if t]
	return text[0] if len(text) == 1 else ', '.join(text[:-1]) + ' and ' + text[-1] if text else ''


def hints(summons, quests, npcs, objects, items, given=None):
	"""{quest: one plain line}: what to do first when a quest's target only shows up once called.
	Only for a target that stands nowhere in the world (no spawn), that the quest needs killed or
	that alone drops what the quest needs."""
	def nm(table, i):
		return (table.get(str(i)) or {}).get('name')

	def the(name):          # "the Shards of Myzrael", but "Joseph Redpath's Monument"
		return name if "'s " in name else 'the ' + name
	out = {}
	for q in quests.values():
		if q.get('open') is False or 'vanilla_only' in (q.get('flags') or []) or q.get('instance'):
			continue          # (a dungeon's own guide says how its bosses come)
		for o in q.get('objectives') or []:
			if o.get('extra'):
				continue
			kind, _, i = (o.get('target') or '').partition(':')
			if kind == 'npc':
				who = [i]
			elif kind == 'item':
				who = [x.split(':')[1] for x in (o.get('from') or []) if x.startswith('npc:')] or \
					[x.split(':')[1] for x in ((items.get(i) or {}).get('sources') or {}) if x.startswith('npc:')]
				if not who or not all((summons.get(w) or {}).get('spawns', 1) == 0 for w in who):
					continue
			else:
				continue
			w = next((w for w in who if (summons.get(w) or {}).get('spawns', 1) == 0), None)
			by = [b for b in (summons.get(w) or {}).get('by') or [] if b['how'] != 'walk']
			if not w or not by:
				continue
			target = nm(npcs, w) or 'it'
			how = by[0]['how']
			line = None
			if how == 'death':
				ks = sorted({nm(npcs, b['of']) for b in by if b['how'] == 'death'} - {None})
				first = {k.split()[0] for k in ks}
				# one people (Kolkar Stormer, Kolkar Marauder...): "the Kolkar here"
				killers = f'the {first.pop()} here' if len(ks) > 2 and len(first) == 1 else names(ks) + ' here'

				line = f'{target} only shows up once you kill {killers}. It can take a few.'
			elif how == 'fight' and names(sorted({nm(npcs, b["of"]) for b in by if b["how"] == "fight"} - {None})):
				line = f'{target} comes once you fight {names(sorted({nm(npcs, b["of"]) for b in by if b["how"] == "fight"} - {None}))}.'
			elif how == 'quest_end':
				other = (quests.get(str(by[0]['of'])) or {}).get('name')
				if by[0]['of'] != q['id'] and other:
					line = f'{target} comes after you hand in {other}.'
			elif how == 'quest_start':
				line = f'{target} comes the moment you take the quest. Be ready.'
			else:
				# called with something: the quest's own item to use, or the object to click
				use = None
				for x in q.get('objectives') or []:
					k2, _, j = (x.get('target') or '').partition(':')
					if x.get('extra') and k2 == 'item' and x.get('have') and nm(items, j):
						use = f'Use {nm(items, j)}'
					elif x.get('extra') and k2 == 'object' and nm(objects, j) and not use:
						use = f'Use {the(nm(objects, j))}'
				if not use and how == 'object' and nm(objects, by[0]['of']):
					use = f'Use {the(nm(objects, by[0]["of"]))}'
				if not use and (given or {}).get(str(q['id'])):
					use = f'Use {given[str(q["id"])]}'
				if not use and q.get('start_item') and nm(items, q['start_item']):
					use = f'Use {nm(items, q["start_item"])}'
				line = f'{use} to call {target}.' if use else f'{target} has to be called first: the quest text says how.'
			if line:
				out[str(q['id'])] = line
				break
	return out


def main():
	if not os.path.exists(path(SRC)):
		sys.exit(f'missing {path(SRC)}')
	rows = read()
	out = build(rows)
	for npc, calls in HAND.items():
		rec = out.setdefault(npc, {'spawns': 0, 'by': []})
		for how, of in calls:
			if not any(b['how'] == how and b['of'] == of for b in rec['by']):
				rec['by'].append({'how': how, 'of': of, 'chance': 100})
	iname = {r['entry']: r['name'] for r in rows['item_template']}
	given = {str(r['entry']): iname.get(r['SrcItemId']) for r in rows['quest_template'] if r['SrcItemId']}
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('{\n' + ',\n'.join(f' "{k}": ' + json.dumps(v, separators=(',', ':')) for k, v in sorted(out.items())) + '\n}\n')
	print(f'{OUT}: {len(out)} creatures something summons')
	load = lambda n: json.load(open(os.path.join(ROOT, 'data', n), encoding='utf-8'))
	h = hints({str(k): v for k, v in out.items()}, load('quests.json'), load('npcs.json'), load('objects.json'), load('items.json'), given)
	for k, v in HAND_HINTS.items():
		h.setdefault(k, v)
	with open(HINTS, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('{\n' + ',\n'.join(f' "{k}": ' + json.dumps(v, ensure_ascii=False) for k, v in sorted(h.items(), key=lambda kv: int(kv[0]))) + '\n}\n')
	print(f'{HINTS}: {len(h)} quests whose target has to be called first')


if __name__ == '__main__':
	main()
