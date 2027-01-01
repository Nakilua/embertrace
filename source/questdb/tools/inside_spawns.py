"""inside_spawns: who stands inside a dungeon, from clean sources.

  - cMaNGOS Classic-DB (GPL v3): the original game's creature and gameobject spawns, with their map id (an
    instance's map id is the instance id). It does not come from Wowhead, so it gives back inside spots that
    the Wowhead cut took out of forever-db (taint.py removes every spawn of an NPC the delta-base touches).
  - FILED: a giver AllTheThings (MIT) files under a dungeon with no spot outside it.

(ForeverTDB's sniffed spawns were once read here too. It is GPL-2.0 with no "or later", which can't be
mixed into a GPL v3 addon, so it is out: see questdb/THIRD_PARTY.md.)

read() returns {'npc:ID' | 'object:ID': {map: [[x, y], ...]}} (world yards of that map), the tags that also stand on a
continent (map 0 or 1: not "only inside", dungeons.who_is_inside drops them as it does for the rest) and where each
point came from.
"""
import os

import read_cmangos

FILED = {'npc:265701': 2999}      # Captain Truman, Abominable Creatures: Ruins of Lordaeron


def read(src_root, maps):
	"""(spawns, outdoors, src, report) for the instance maps `maps`; src[tag][map] lists the sources."""
	out, outdoors, src = {}, set(), {}
	rep = {'cmangos': 0}
	cm = read_cmangos.read(os.path.join(src_root, 'cmangos'))
	if cm:
		for coll, kind in (('creature', 'npc'), ('object', 'object')):
			for i, rows in cm[coll].items():
				tag = f'{kind}:{i}'
				for mp, x, y, _z in rows:
					if mp in maps:
						out.setdefault(tag, {}).setdefault(mp, [])
						if [x, y] not in out[tag][mp] and len(out[tag][mp]) < 40:
							out[tag][mp].append([x, y])
							src.setdefault(tag, {}).setdefault(mp, set()).add('cmangos')
							rep['cmangos'] += 1
					elif mp in (0, 1):
						outdoors.add(tag)
	for tag, mp in FILED.items():
		if mp in maps:
			out.setdefault(tag, {}).setdefault(mp, [])
			src.setdefault(tag, {}).setdefault(mp, set()).add('att')
	return out, outdoors, {t: {m: sorted(v) for m, v in by.items()} for t, by in src.items()}, rep
