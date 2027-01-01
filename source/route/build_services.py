"""build_services.py: where the vendors and mailboxes are, for "Nearest" (Services.lua).

  python3 route/build_services.py

Writes addon/NakisEmber_Pages/Services.lua (loaded on demand with the pages) from questdb's own data:
  * vendors: every NPC the game has shown players as a merchant (questdb/data/npcs.json, job
    "Merchant", from EG Link and QuestieDB's traces), at the spot they were seen. A vendor whose
    title says it sells arms or armour (Weaponsmith, Armorer, Blacksmith ...) is marked as one who
    repairs; the rest are learned in the game when you open their window (Services.lua).
  * mailboxes: every object named Mailbox with a spot (questdb/data/objects.json).
Both are kept as one string each and read only when you ask for the nearest one, so they cost
the addon next to nothing until then.
  NR.services = { vendors = "id,map,x,y,side,fix,name\\n...", mail = "map,x,y\\n..." }
"""
import json
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
OUT = os.path.join(REPO, 'addon', 'NakisEmber_Pages', 'Services.lua')
FIX = re.compile(r'armor|armour|weapon|smith|shield|bowyer|axe|mace|sword|blade|dagger|staff merchant', re.I)
SAME = 1.5        # map percent: two spots this close are one

# Not there when you need them: the Darkmoon Faire's sellers, Winter Veil's, and a bot a player puts down.
PASSING = {14828, 14844, 14845, 13418, 13420, 13430, 13433, 13434, 13435, 242498}


def near(a, b):
	return a[0] == b[0] and abs(a[1] - b[1]) + abs(a[2] - b[2]) < SAME


def main():
	with open(os.path.join(REPO, 'questdb', 'data', 'npcs.json'), encoding='utf-8') as fh:
		npcs = json.load(fh)
	with open(os.path.join(REPO, 'questdb', 'data', 'objects.json'), encoding='utf-8') as fh:
		objects = json.load(fh)
	vendors = []
	for key, r in sorted(npcs.items(), key=lambda kv: int(kv[0])):
		if int(key) in PASSING:
			continue
		if 'Merchant' not in (r.get('jobs') or []) or not r.get('pos') or not r.get('name'):
			continue
		title = r.get('title') or ''
		fix = 1 if (FIX.search(title) and 'Supplies' not in title) else 0
		side = {'A': 'A', 'H': 'H'}.get(r.get('faction') or '', 'B')
		name = r['name'].replace(',', ' ').replace('\n', ' ')
		kept = []
		for p in r['pos']:
			p = (int(p[0]), float(p[1]), float(p[2]))
			if any(near(p, k) for k in kept):
				continue
			kept.append(p)
			vendors.append('%d,%d,%.1f,%.1f,%s,%d,%s' % (int(key), p[0], p[1], p[2], side, fix, name))
			if len(kept) >= 2:
				break
	mail = []
	for r in objects.values():
		if (r.get('name') or '').strip().lower() != 'mailbox':
			continue
		for p in r.get('pos') or []:
			p = (int(p[0]), float(p[1]), float(p[2]))
			if not any(near(p, k) for k in mail):
				mail.append(p)
	mail.sort()
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('-- Made by route/build_services.py from questdb (GPL-3.0). Do not edit by hand.\n')
		fh.write('-- vendors: id,map,x,y,side,repairs,name   mail: map,x,y   (x, y as 0-100; read only when asked)\n')
		fh.write('local NR = _G.EmbertracePagesHost\nif not NR then return end\nNR.services = {\n')
		fh.write('\tvendors = "%s",\n' % '\\n'.join(v.replace('\\', '\\\\').replace('"', '\\"') for v in vendors))
		fh.write('\tmail = "%s",\n' % '\\n'.join('%d,%.1f,%.1f' % m for m in mail))
		fh.write('}\n')
	print(len(vendors), 'vendor spots (%d repair),' % sum(1 for v in vendors if v.split(',')[5] == '1'),
	      len(mail), 'mailboxes ->', OUT, os.path.getsize(OUT), 'bytes')


main()
