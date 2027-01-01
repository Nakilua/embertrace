"""build_dungeon_xp.py: what each dungeon quest pays, for the dungeon pages (catch-up).

    python3 questdb/tools/build_dungeon_xp.py      (after build.py; reads questdb/data/quests.json)

Writes addon/NakisEmber/Data/DungeonXP.lua: one string, ",quest:xp,quest:xp,", read with a
string match when a dungeon page or tooltip is drawn (no table held: about 5 KB of text, nothing
else). The XP is what players' recorded games paid (QuestieDB), or else forever-db's or Polestar's quest reward (all
GPL v3, credited in THIRD_PARTY.md); a quest without it is left out and its page simply shows no figure.

From about level 50 up, forever-db holds many rewards ten times too big (99500 for a level 60
quest that pays 9,950; the copper the game gives in place of XP at the level cap, it seems). No quest of
the classic game pays more than about 170 XP per quest level, so a figure above that is read as ten times
the reward and divided back (FAR_TOO_MUCH); one that is not a clean tenfold (a multiple of 500) is left
out, as no figure is better than a wrong one. The dungeon offer adds these up, so one wrong figure would
make a run look worth five levels.

170 was the classic ceiling, but Forever pays more for its dungeon quests (Gahz'rilla 14,626,
Divino-matic Rod 12,978: odd figures, so not tenfold), and every Zul'Farrak quest but one was being left
out, so the dungeon pages there showed no XP. Forever's own figures stop near 300 per level; the
tenfold ones start near 390, so the line sits between them.
"""
import json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, '..', '..'))
SRC = os.path.join(REPO, 'questdb', 'data', 'quests.json')
OUT = os.path.join(REPO, 'addon', 'NakisEmber', 'Data', 'DungeonXP.lua')
FOREVERDB = os.path.join(REPO, 'questdb', '.sources', 'polestar', 'data', 'quest.jsonl')   # where fetch_polestar.py puts it
FAR_TOO_MUCH = 320                                  # XP per quest level: Forever's own rewards stay under it


def forever_xp():
	"""Forever's quest rewards, read straight from Polestar's quest table, which it keeps in a folder of its own
	called forever-db (Forever's own dungeons, The Drowned City and the like, never had their XP carried
	into quests.json, so their pages showed none)."""
	out = {}
	if not os.path.exists(FOREVERDB):
		sys.exit('no Polestar quest table: python3 questdb/tools/fetch_polestar.py (without it 117 dungeon quests lose their XP)')
	with open(FOREVERDB, encoding='utf-8') as fh:
		for line in fh:
			r = json.loads(line)
			if r.get('xp'):
				out[str(r['id'])] = int(r['xp'])
	return out


def rows(quests, extra=None):
	out = []
	extra = extra or {}
	for k, q in quests.items():
		xp = q.get('xp')
		if not q.get('dungeons') or q.get('open') is False:
			continue
		if not xp and k in extra:
			xp = extra[k]
		elif not xp or q.get('sources', {}).get('xp') not in ('foreverdb', 'seen', 'polestar', 'corrections'):
			continue                                   # only a real reward
		xp = int(xp)
		level = q.get('level') or 0
		if level > 0 and xp > FAR_TOO_MUCH * level:
			if xp % 500:
				continue                               # too much, and not a clean tenfold: no figure rather than a wrong one
			xp //= 10                                  # stored ten times over: see the note above
		out.append((int(k), xp))
	return sorted(out)


def main():
	with open(SRC, encoding='utf-8') as fh:
		quests = json.load(fh)
	got = rows(quests, forever_xp())
	text = ',' + ','.join(f'{q}:{x}' for q, x in got) + ','
	lines = [
		'-- Made by questdb/tools/build_dungeon_xp.py. Do not edit by hand.',
		"-- What each dungeon quest pays: players' recorded games (QuestieDB), forever-db, Polestar. GPL v3.",
		'-- One string, ",quest:xp,", read with a match when a page is drawn: no table held.',
		'local _, NR = ...',
		f'NR.dungeonXP = "{text}"',
		'',
	]
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('\n'.join(lines))
	print(f'wrote {len(got)} dungeon quests, {len(text)} bytes')


if __name__ == '__main__':
	main()
