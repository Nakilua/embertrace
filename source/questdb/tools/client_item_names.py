"""client_item_names.py: what the game itself calls the items our other sources know by an older name.

  python3 questdb/tools/client_item_names.py      (after build.py; needs questdb/.sources/wago/ItemSparse.csv,
      the Forever client's own item list, wago.tools/db2/ItemSparse at the build named in client/tables.json)

Writes questdb/client/item-names.json, which build.py lays over the item names: the quest log says "0/10 Raw Winter
Squid", so we do too. Only names that differ are kept. Names the client itself marks as dropped are left out.
"""
import csv
import json
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SPARSE = os.path.join(ROOT, '.sources', 'wago', 'ItemSparse.csv')
OUT = os.path.join(ROOT, 'client', 'item-names.json')
DROPPED = re.compile(r'deprecated|unused|\(old|\[ph\]|\btest\b', re.I)


def read(path=SPARSE):
	with open(path, encoding='utf-8-sig') as fh:
		return {r['ID']: r['Display_lang'] for r in csv.DictReader(fh)
		        if r['Display_lang'] and not DROPPED.search(r['Display_lang'])}


def main():
	tables = os.path.join(ROOT, 'client', 'tables.json')
	if not os.path.exists(tables):
		raise SystemExit('client_item_names.py needs questdb/client/tables.json: run questdb/tools/client_tables.py first')
	client = read()
	had = {}
	if os.path.exists(OUT):
		with open(OUT, encoding='utf-8') as fh:
			had = json.load(fh)['names']
	with open(os.path.join(ROOT, 'data', 'items.json'), encoding='utf-8') as fh:
		items = json.load(fh)
	with open(tables, encoding='utf-8') as fh:
		build = json.load(fh)['build']
	# the ones build.py already corrected stay on the list (their name in the data is the client's by now)
	names = {i: client[i] for i, x in items.items() if i in client and x.get('name') and (x['name'] != client[i] or i in had)}
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		json.dump({'what': "Items the Forever client names differently from our other sources (questdb/tools/client_item_names.py)",
		           'build': build, 'names': {i: names[i] for i in sorted(names, key=int)}}, fh, indent=1, ensure_ascii=False)
		fh.write('\n')
	print(f'{len(names)} items the game calls something else than our other sources do')


if __name__ == '__main__':
	main()
