"""How often the items that begin a quest drop, from Drop Tables' shared counts -> corrections/drop-tables.json.

	python -I questdb/tools/read_droptables.py path/to/DropTables/data/shared.json COMMIT "Dec 25 2026"

Counts and ids only: no names, no words, no code of theirs. A chance is per kill, the way their own page
works it out: the part of the bodies that had any loot, times the part of the opened ones that held the item.
A body nobody opened says nothing either way. Creatures with fewer than ENOUGH opened bodies are left out.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ENOUGH = 20
KEEP = 1.0   # rarer than one in a hundred is a stray drop, unless nothing else is known to drop it


def chances(mob, wanted):
	"""One creature's counts -> {item: percent}. Its counts are kept per game build; a chance is over all of them."""
	kills = lootable = opened = 0
	drops = {}
	for b in (mob.get('buckets') or {}).values():
		kills, lootable, opened = kills + (b.get('kills') or 0), lootable + (b.get('lootable') or 0), opened + (b.get('opened') or 0)
		for item, row in (b.get('items') or {}).items():
			if int(item) in wanted:
				drops[int(item)] = drops.get(int(item), 0) + (row.get('drops') or 0)
	if opened < ENOUGH or not kills:
		return {}
	return {item: min(100.0, round(100.0 * lootable / kills * n / opened, 1)) for item, n in drops.items() if n}


def read(shared, wanted):
	out = {}
	for mob, row in (shared.get('mobs') or {}).items():
		for item, pct in chances(row, wanted).items():
			out.setdefault(item, {})[f'npc:{int(mob)}'] = pct
	return {item: ({t: c for t, c in rows.items() if c >= KEEP} or rows) for item, rows in out.items()}


def main(path, commit, day):
	with open(path, encoding='utf-8') as fh:
		shared = json.load(fh)
	starts = os.path.join(HERE, '..', 'client', 'item-starts.json')
	if not os.path.exists(starts):
		raise SystemExit('read_droptables.py needs questdb/client/item-starts.json: run questdb/tools/item_starts.py first')
	with open(starts, encoding='utf-8') as fh:
		wanted = {int(i) for row in json.load(fh)['starts'].values() for i in row}
	with open(os.path.join(HERE, '..', 'data', 'quests.json'), encoding='utf-8') as fh:   # and those only a source names
		wanted |= {int(t[5:]) for q in json.load(fh).values() for t in q.get('start') or [] if t.startswith('item:')}
	rows = read(shared, wanted)
	note = ("How often the items that begin a quest drop, counted by players: Drop Tables (https://github.com/valcheffnet/DropTables "
	        f"at {commit}, {day}; data CC BY-SA 4.0, 'Forever Drop Tables contributors'), data/shared.json, counts and creature ids only, "
	        "read by questdb/tools/read_droptables.py. Percent = how often one kill gives it: bodies with loot out of the kills, times bodies "
	        f"with this item out of the ones opened, and only where at least {ENOUGH} were opened. Every row here is from that one source: "
	        "take the file out and the rest of the data stands.")
	lines = [f'  {json.dumps(str(i))}: ' + json.dumps({'sources_add': dict(sorted(rows[i].items(), key=lambda t: (-t[1], t[0])))}) for i in sorted(rows)]
	with open(os.path.join(HERE, '..', 'corrections', 'drop-tables.json'), 'w', encoding='utf-8') as fh:
		fh.write('{\n "_note": ' + json.dumps(note, ensure_ascii=False) + ',\n "items": {\n' + ',\n'.join(lines) + '\n }\n}\n')
	print(len(rows), 'items,', sum(len(r) for r in rows.values()), 'rows')


if __name__ == '__main__':
	main(*sys.argv[1:4])
