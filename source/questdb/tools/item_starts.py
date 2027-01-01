"""item_starts: the quests that begin with an item in your bags, by the game's own item table.

The client's ItemSparse table has a StartQuestID column: the quest an item begins when you use it. It is the
game's own word, so it settles which item that is wherever the databases name another one, or none:
  lay(quests, items, ...)   the item the client names goes in `start`; a letter the quest only hands you goes out
  spots(quests, ...)        where such a quest is handed in is not where it begins: that spot leaves `start_pos`
questdb/client/item-starts.json holds the rows we use: {"build", "starts": {quest: {item: name}}}. Make it again
for a new client build from the table's CSV (wago.tools, db2/ItemSparse):
  python3 questdb/tools/item_starts.py ItemSparse.csv 1.60.1.71619
"""
import csv
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TABLE = os.path.join(HERE, '..', 'client', 'item-starts.json')
AT_TAKER = 2.0   # map units: closer than this to the taker is the taker's own spot


def load(path=TABLE):
	"""{quest id: {item id: name}} from the kept table; {}, with a word about it, when the table isn't here."""
	if not os.path.exists(path):
		print('no questdb/client/item-starts.json: quests that begin with an item keep what the other sources say '
		      "(questdb/tools/item_starts.py makes it from the client's ItemSparse table)")
		return {}
	raw = json.load(open(path, encoding='utf-8'))['starts']
	return {int(q): {int(i): n for i, n in its.items() if '(old' not in n} for q, its in raw.items()}


def lay(quests, items, item, table, st, other_giver=None):
	"""Put the client's item starts on our quests. `item(id)` makes an item's record; `other_giver(quest id)` is
	who the older tables say gives it, for a quest whose only start is an item the client says begins nothing.

	A quest somebody gives keeps its givers: the client also marks letters a giver hands you. A thing you
	only hand it in to is no giver, though (Drakkisath's Brand, for Blackhand's Command)."""
	for qid, q in quests.items():
		start = list(q.get('start') or [])
		people = [t for t in start if not t.startswith('item:')]
		want = [f'item:{i}' for i in sorted(table.get(qid) or {})]
		if want and people and all(t.startswith('object:') and t in (q.get('end') or []) for t in people):
			start = [t for t in start if t not in people]
			people = []
			q['start'] = start
		if people and any(t.startswith('item:') and t not in want for t in start):
			# what you take from the thing that gives the quest, or what it hands you (the candle for The Dormant
			# Shade, the letter on the ground for Suntara Stones): the client says it begins nothing
			start = q['start'] = [t for t in start if not t.startswith('item:') or t in want]
			st['an item beside the giver that begins nothing'] += 1
		new = start
		if want and (not people or any(t in want for t in start)):
			new = [t for t in start if t in want or t in people]
			new += [t for t in want if t not in new]
			for i in table[qid]:
				rec = item(i)
				if not rec.get('name'):
					rec['name'] = table[qid][i]
		elif start and not want and not people:
			new = list((other_giver and other_giver(qid)) or start)
		if new != start:
			q['start'] = new
			q.setdefault('sources', {})['start'] = 'client' if want else 'pfquest'
			q.pop('start_guess', None)
			st['the item that begins it, by the game\'s own table' if want else 'an item that begins nothing, its giver back'] += 1
		if q.get('start_item') and f"item:{q['start_item']}" in q.get('start', []):
			q.pop('start_item')      # it begins the quest, so it is not a thing the quest hands you


def spots(quests, rewarded, dropped=lambda i: True):
	"""Where a quest that begins with an item begins. The databases often write down the spot where it is handed in,
	which is not that: it leaves `start_pos` (a spot we recorded ourselves stays). When the item is an earlier quest's
	reward (`rewarded(item id)` = the quests that give it) it begins where that one is handed in. So does one whose
	item nothing is known to drop, sell or hold (`dropped(item id)`), in a chain: the quest before gives it to you
	(the paladin's Tome of Valor). Of two items for one quest, the one we know a source of goes first.
	Returns (how many lost the taker's spot, how many begin at the quest before)."""
	lost = before = 0
	for q in quests.values():
		start = q.get('start') or []
		src = q.setdefault('sources', {})
		if not start or any(not t.startswith('item:') for t in start) or src.get('start_pos') == 'recorded':
			continue
		start.sort(key=lambda t: not dropped(int(t[5:])))
		took = q.get('end_pos') or []
		here = q.get('start_pos') or []
		keep = [p for p in here if not any(
			p[0] == e[0] and abs(p[1] - e[1]) < AT_TAKER and abs(p[2] - e[2]) < AT_TAKER for e in took)]
		pre = [p for p in q.get('pre') or [] if (quests.get(p) or {}).get('end_pos')]
		gives = [p for t in start for p in rewarded(int(t[5:])) or () if p in (q.get('pre') or [])]
		lead = [p for p in gives if p in pre]
		if not gives and not keep and not dropped(int(start[0][5:])):   # the quest before with the same taker first
			lead = sorted(pre, key=lambda p: not set(quests[p].get('end') or []) & set(q.get('end') or []))
		if lead:
			q['start_pos'], src['start_pos'] = list(quests[lead[0]]['end_pos']), 'quest-before'
			before += 1
		elif not gives and keep != here:
			q['start_pos'] = keep
			if not keep:
				src.pop('start_pos', None)
				q.pop('start_pos_seen', None)
			lost += 1
	return lost, before


def main(path, build):
	out = {}
	with open(path, encoding='utf-8', newline='') as fh:
		for r in csv.DictReader(fh):
			q = int(r['StartQuestID'])
			if q:
				out.setdefault(q, {})[int(r['ID'])] = r['Display_lang']
	with open(TABLE, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('{\n"build":' + json.dumps(build) + ',\n"starts":{\n')
		rows = [f'"{q}":' + json.dumps({str(i): out[q][i] for i in sorted(out[q])}, ensure_ascii=False, separators=(',', ':')) for q in sorted(out)]
		fh.write(',\n'.join(rows) + '\n}}\n')
	print(f'{len(out)} quests begin with an item, by the client of build {build}')


if __name__ == '__main__':
	main(*sys.argv[1:3])
