"""Read professions and flight points out of AllTheThings' WoW: Forever database.

Same source and licence as read_att.py (AllTheThings, MIT, db/Camelot). It has:
  recipes       the spell, its profession, the skill you learn it at, the recipe item
                when one teaches it, who sells or drops that item, and whether a
                trainer teaches it
  flight points id, zone, where the flight master stands, the flight master, faction
It does not have what a recipe makes, its reagents, the skill where it turns yellow,
green and grey, or which flight points connect. (Its Craftables file pairs an item with
the spell the item casts when used, not the spell that crafts it.) Those are game client tables: see client_tables.py.
"""
import glob
import os

import lualit
from read_att import FACTION, _coords, _ids, _one_or_many, _props

C = lualit.Call

# Profession skill ids as the client numbers them (names are ours, for reading).
SKILLS = {
	171: 'Alchemy', 164: 'Blacksmithing', 333: 'Enchanting', 202: 'Engineering', 182: 'Herbalism',
	165: 'Leatherworking', 186: 'Mining', 393: 'Skinning', 197: 'Tailoring',
	185: 'Cooking', 129: 'First Aid', 356: 'Fishing', 40: 'Poisons',
}


def read(att_root):
	cat_dir = os.path.join(att_root, 'db', 'Camelot', 'Categories')
	recipes, flightpaths = {}, {}

	def recipe(node, ctx):
		sid = node.args[0]
		p = _props(node)
		skill = p.get('requireSkill') if isinstance(p.get('requireSkill'), int) else ctx.get('prof')
		if not isinstance(sid, int) or skill not in SKILLS:
			return  # class spells and riding use r() too
		rec = recipes.setdefault(sid, {
			'id': sid, 'skill': skill, 'learned_at': None, 'recipe_item': None, 'trainer': False,
			'sources': [], 'faction': None, 'min_rep': None, 'limited': False,
			'new_in_forever': False, 'removed': False,
		})
		if isinstance(p.get('learnedAt'), int) and rec['learned_at'] is None:
			rec['learned_at'] = p['learnedAt']
		if isinstance(p.get('itemID'), int) and rec['recipe_item'] is None:
			rec['recipe_item'] = p['itemID']
		if ctx['category'] == 'Professions' and not p.get('itemID'):
			rec['trainer'] = True
		src = ctx.get('parent')
		if src and src not in rec['sources']:
			rec['sources'].append(src)
		for c in _one_or_many(p, 'cr', 'crs'):
			if 'npc:%d' % c not in rec['sources']:
				rec['sources'].append('npc:%d' % c)
		if FACTION.get(p.get('r')) and not rec['faction']:
			rec['faction'] = FACTION[p['r']]
		if isinstance(p.get('minReputation'), list) and not rec['min_rep']:
			rec['min_rep'] = p['minReputation']
		if isinstance(p.get('rank'), int):
			rec['rank'] = p['rank']  # the profession itself (Apprentice, Journeyman...), not something you craft
		rec['limited'] = rec['limited'] or bool(p.get('isLimited'))
		rec['new_in_forever'] = rec['new_in_forever'] or p.get('awp') == 16001
		rec['removed'] = rec['removed'] or bool(p.get('rwp')) or (p.get('u') or ctx.get('u')) in (1, 2) \
			or ctx['category'] == 'NeverImplemented'

	def walk(node, ctx):
		if isinstance(node, list):
			for x in node:
				walk(x, ctx)
			return
		if isinstance(node, dict):
			for x in node.values():
				walk(x, ctx)
			return
		if not isinstance(node, C):
			return
		p = _props(node)
		a0 = node.args[0] if node.args else None
		sub = ctx
		if p.get('u') and not ctx.get('u'):
			sub = ctx = dict(ctx, u=p.get('u'))
		if node.name == 'm' and isinstance(a0, int):
			sub = dict(ctx, map=a0)
		elif node.name == 'prof' and isinstance(a0, int):
			sub = dict(ctx, prof=a0)
		elif node.name == 'n' and isinstance(a0, int):
			sub = dict(ctx, parent='npc:%d' % a0)
		elif node.name == 'o' and isinstance(a0, int):
			sub = dict(ctx, parent='object:%d' % a0)
		elif node.name == 'q' and isinstance(a0, int):
			sub = dict(ctx, parent='quest:%d' % a0)
		elif node.name == 'r':
			recipe(node, ctx)
		elif node.name == 'fp' and isinstance(a0, int):
			pos = _coords(p.get('coords'))
			old = flightpaths.get(a0)
			if not old or (pos and not old['pos']):
				flightpaths[a0] = {
					'id': a0, 'zone': pos[0][0] if pos else ctx.get('map'), 'pos': pos,
					'npcs': _one_or_many(p, 'cr', 'crs'), 'faction': FACTION.get(p.get('r')) or 'B',
					'classes': _ids(p.get('c')) or None,
					'note': p.get('description') if isinstance(p.get('description'), str) else None,
				}
		for a in node.args:
			walk(a, sub)

	for f in sorted(glob.glob(os.path.join(cat_dir, '*.lua'))):
		cat = os.path.splitext(os.path.basename(f))[0]
		tree = lualit.parse_expr_at(open(f, encoding='utf-8').read(), r'categories\.\w+\s*=')
		walk(tree, {'category': cat, 'map': None, 'prof': None, 'parent': None})
	for r in recipes.values():
		r['sources'].sort()
	return {'recipes': recipes, 'flightpaths': flightpaths}


if __name__ == '__main__':
	import sys
	d = read(sys.argv[1])
	print({k: len(v) for k, v in d.items()})
