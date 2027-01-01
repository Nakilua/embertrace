"""build_inns.py: where the innkeepers are, for the hearthstone advice.

  python3 route/build_inns.py

Writes addon/NakisEmber/Data/Inns.lua: every innkeeper the game has shown players (questdb's
npcs.json, from EG Link and QuestieDB's traces) at the spot they were seen, then every NPC
forever-db (GPL-3.0) titles "Innkeeper" with a spot on a map. All credited in THIRD_PARTY.md.
  NR.inns = { { map, x, y, faction, name }, ... }   x, y as 0-100, faction "A" / "H" / "B"
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(REPO, 'questdb', 'tools'))
import read_foreverdb  # noqa: E402
import taint  # noqa: E402

OUT = os.path.join(REPO, 'addon', 'NakisEmber', 'Data', 'Inns.lua')


def main():
	fdb = read_foreverdb.read(os.path.join(REPO, 'questdb', '.sources', 'foreverdb'),
	                          {'npc', 'nfac', 'spm', 'spz'})
	taint.apply(fdb, os.path.join(REPO, 'questdb', '.sources', 'questiedb'))   # no Wowhead-derived rows, as in build.py
	with open(os.path.join(REPO, 'questdb', 'data', 'npcs.json'), encoding='utf-8') as fh:
		npcs = {int(k): v for k, v in json.load(fh).items()}
	rows, done = [], set()
	# Where the game showed an innkeeper (questdb/tools/observed.py: someone opened their window
	# there, EG Link's "Binder" kind or QuestieTrace's "Innkeeper" title) leads; forever-db's spot
	# fills in the ones nobody has stood at.
	for cid, r in sorted(npcs.items()):
		if not (r.get('title') == 'Innkeeper' or 'Binder' in (r.get('jobs') or [])):
			continue
		if not r.get('seen') or not r.get('pos') or not r.get('name'):
			continue
		m, x, y = r['pos'][0]
		fac = {'A': 'A', 'H': 'H'}.get(r.get('faction') or fdb['nfac'].get(cid), 'B')
		rows.append((int(m), x, y, fac, r['name']))
		done.add(cid)
	for key, v in fdb['npc'].items():
		if not (len(v) > 1 and v[1] == 'Innkeeper'):
			continue
		cid = int(key)
		if cid in done:
			continue
		spots = fdb['spm'].get('c%d' % cid) or fdb['spz'].get('c%d' % cid)
		if not spots:
			continue
		mp = sorted(spots)[0]
		pts = spots[mp]
		if len(pts) < 2:
			continue
		fac = fdb['nfac'].get(cid) or fdb['nfac'].get(str(cid)) or 'AH'
		fac = 'B' if fac == 'AH' else fac[:1]
		rows.append((int(mp), round(pts[0] / 10, 1), round(pts[1] / 10, 1), fac, v[0]))
	rows.sort()
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('-- Made by route/build_inns.py from questdb and forever-db (GPL-3.0). Do not edit by hand.\n')
		fh.write('-- { map, x, y, faction, name }\nlocal _, NR = ...\nNR.inns = {\n')
		for r in rows:
			fh.write('\t{ %d, %.1f, %.1f, "%s", "%s" },\n' % (r[0], r[1], r[2], r[3], r[4].replace('"', '\\"')))
		fh.write('}\n')
	print(len(rows), 'innkeepers ->', OUT)


main()
