"""made.py: which items a player makes or gathers anywhere, so no map spot or "where" guess belongs to them.

A recipe named like the item (questdb/data/recipes.json), or ours by hand (questdb/corrections/made-items.json).
Used by build_spawns.py (no mark) and route/build_route.py (no "where" guess).
"""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def made_ids(items):
	"""-> set of item ids; `items` is questdb/data/items.json by int id."""
	names = set()
	try:
		with open(os.path.join(ROOT, 'data', 'recipes.json'), encoding='utf-8') as fh:
			for r in json.load(fh).values():
				if r.get('name'):
					names.add(r['name'].lower())
	except OSError:
		pass
	hand = set()
	path = os.path.join(ROOT, 'corrections', 'made-items.json')
	if os.path.exists(path):
		with open(path, encoding='utf-8') as fh:
			hand = {int(k) for k in json.load(fh).get('made') or {}}
	return {i for i, v in items.items() if (v.get('name') or '').lower() in names} | hand
