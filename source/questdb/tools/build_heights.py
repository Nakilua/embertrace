"""Heights of the people who give and take quests: questdb/data/spawn-heights.lua.

No map says how high a person stands. cMaNGOS's Classic-DB does: every vanilla creature spawn has x, y and z in the
game's own world coordinates. We keep, for each NPC that gives or takes one of our quests, up to three spawns on the
two continents. The ground (tools/ground/places.py) takes from it which floor they stand on. It is not in the addon any
more: the game never says how high you stand yourself, so there was nothing to hold it against.

Source: https://github.com/cmangos/classic-db, Full_DB/ClassicDB_1_12_1_z2815.sql.gz, GPL v3 (its
COPYRIGHT.md says the game's content stays Blizzard's). Put the file at
questdb/.sources/cmangos/ClassicDB_1_12_1_z2815.sql.gz (gitignored). Forever's own new NPCs
(ids over 200000) are not in it.
Run: python3 questdb/tools/build_heights.py
"""
import collections, gzip, json, os, re

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
SRC = os.path.join(REPO, 'questdb', '.sources', 'cmangos', 'ClassicDB_1_12_1_z2815.sql.gz')
OUT = os.path.join(REPO, 'questdb', 'data', 'spawn-heights.lua')
ROW = re.compile(r'\((\d+),(\d+),(\d+),\d+,(-?[\d.e+-]+),(-?[\d.e+-]+),(-?[\d.e+-]+),')
KEEP = 3


def main():
	if not os.path.exists(SRC):
		print('no cMaNGOS dump at', SRC, '- spawn-heights.lua left as it is')
		return
	quests = json.load(open(os.path.join(REPO, 'questdb', 'data', 'quests.json')))
	need = set()
	for r in quests.values():
		for t in (r.get('start') or []) + (r.get('end') or []):
			if t.startswith('npc:'):
				need.add(int(t[4:]))
	spawns = collections.defaultdict(list)
	with gzip.open(SRC, 'rt', encoding='utf-8', errors='replace') as f:
		for line in f:
			if line.startswith('INSERT INTO `creature` VALUES'):
				for m in ROW.finditer(line):
					_, i, mp, x, y, z = m.groups()
					i = int(i)
					if i in need and int(mp) in (0, 1):
						spawns[i].append((int(mp), round(float(x)), round(float(y)), round(float(z), 1)))
	lines = ['-- Made by questdb/tools/build_heights.py from cMaNGOS Classic-DB (GPL v3). Do not edit by hand.',
	         '-- npc id:map,x,y,z,... in the game\'s world coordinates, up to three spawns. Read by tools/ground/places.py',
	         'local _, NR = ...', 'NR.heights = [[', '']
	for i in sorted(spawns):
		flat = []
		for sp in spawns[i][:KEEP]:
			flat += list(sp)
		lines.append('%d:%s' % (i, ','.join(('%g' % v) for v in flat)))
	lines.append(']]')
	open(OUT, 'w', encoding='utf-8', newline='\n').write('\n'.join(lines) + '\n')
	print(f'{len(spawns)} of {len(need)} quest NPCs with a height -> {OUT} ({os.path.getsize(OUT)} bytes)')


if __name__ == '__main__':
	main()
