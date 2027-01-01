"""Read AllTheThings' WoW: Forever database (db/Camelot) into plain records.

AllTheThings (MIT) ships a compiled Lua tree per game flavour. Forever's is
db/Camelot (the addon treats client build 16001+ below 20000 as Forever).
We walk the tree and keep only facts a leveling guide needs:
  quests: id, giver npcs/objects, giver positions, min level, faction, races,
          classes, prerequisites, objectives (targets + positions), flags,
          the map it is filed under, the category file it came from.
  npcs:   id, positions (from n() nodes)
  objects: id, positions (from o() nodes)
  items:  id, the npcs/objects an item is listed under (drop or vendor)
  npcs and objects inside a dungeon also carry its instance id
Names are not in ATT's data (the game client supplies them at run time).
"""
import glob
import os

import lualit

C = lualit.Call

# ATT 'r': 1 = Horde only, 2 = Alliance only (3 is ours: a quest with a part for each side, _both)
FACTION = {1: 'H', 2: 'A', 3: 'B'}


def _coords(v):
	"""ATT coords -> [[map, x, y], ...]. Two shapes: {[mapID]={{x,y},...}}, and since December 2026 one number
	a point, map * 1e10 + x * 1e7 + y * 100 (lib/Table.lua there), alone or in a list; a point that does not
	fit in a number is {x, y, map} in that list."""
	out = []
	if isinstance(v, (int, float)):
		v = [v]
	if isinstance(v, list):
		for p in v:
			if isinstance(p, (int, float)):
				m, xy = divmod(int(p), 10 ** 10)
				x, y = divmod(xy, 10 ** 5)
				out.append([m, round(x / 100, 1), round(y / 100, 1)])
			elif isinstance(p, list) and len(p) >= 3 and isinstance(p[2], int):
				out.append([p[2], round(float(p[0]), 1), round(float(p[1]), 1)])
		return out
	if isinstance(v, dict):
		for m, pts in v.items():
			if not isinstance(m, int) or not isinstance(pts, list):
				continue
			for p in pts:
				if isinstance(p, list) and len(p) >= 2:
					out.append([m, round(float(p[0]), 1), round(float(p[1]), 1)])
	return out


def _props(call):
	for a in call.args[1:]:
		if isinstance(a, dict):
			return a
		if isinstance(a, C) and a.name == '_.ResolveQuestData' and a.args and isinstance(a.args[0], dict):
			return _both(a.args[0])
	return {}


# written alone or as a list (_one_or_many): each side's own ones stand side by side
PLURALS = (('qg', 'qgs'), ('qs', 'qss'), ('qi', 'qis'), ('cr', 'crs'), ('sourceQuest', 'sourceQuests'))


def _both(t):
	"""One quest with a part for each side, q(id, _.ResolveQuestData({aqd = {...}, hqd = {...}, what they share})):
	the givers, their spots and the earlier quests of both, the Alliance's first; anything else from whichever says it."""
	sides = [x for x in (t.get('aqd'), t.get('hqd')) if isinstance(x, dict)]
	p = {k: v for k, v in t.items() if k not in ('aqd', 'hqd')}
	parts = [p] + sides
	out = {'r': 3}
	for x in parts:
		for k, v in x.items():
			out.setdefault(k, v)
	for one, many in PLURALS:
		ids = [i for n, x in enumerate(parts) for i in _one_or_many(x, one, many)]
		if ids:
			out.pop(one, None)
			out[many] = list(dict.fromkeys(ids))
	spots = [[x, y, m] for part in parts for m, x, y in _coords(part.get('coords'))]
	if spots:
		out['coords'] = spots
	provs = [v for x in parts for v in (x.get('providers') if isinstance(x.get('providers'), list) else [])]
	if provs:
		out['providers'] = provs
	return out


def _children(props):
	g = props.get('g')
	return g if isinstance(g, list) else []


def _ids(v):
	if isinstance(v, list):
		return [x for x in v if isinstance(x, int)]
	if isinstance(v, int):
		return [v]
	return []


def _one_or_many(p, one, many):
	"""A list ATT writes as `many`, or as the bare id under `one` when there is only one (since December 2026)."""
	return _ids(p.get(one)) + [x for x in _ids(p.get(many)) if x != p.get(one)]


def _providers(v):
	out = []
	if isinstance(v, list):
		for p in v:
			if isinstance(p, list) and len(p) >= 2 and isinstance(p[1], int):
				out.append({'n': 'npc', 'i': 'item', 'o': 'object'}.get(p[0], p[0]) + ':' + str(p[1]))
	return out


def read(att_root):
	cat_dir = os.path.join(att_root, 'db', 'Camelot', 'Categories')
	quests, npcs, objects, items = {}, {}, {}, {}

	def add_pos(store, oid, pos):
		if not pos:
			return
		rec = store.setdefault(oid, {'pos': []})
		for p in pos:
			if p not in rec['pos']:
				rec['pos'].append(p)

	def quest(call, ctx, extra=None):
		qid = call.args[0]
		if not isinstance(qid, int):
			return
		p = dict(_props(call))
		if extra:
			for k, v in extra.items():
				p.setdefault(k, v)
		givers = [('npc', g) for g in _one_or_many(p, 'qg', 'qgs')]
		provs = _providers(p.get('providers'))
		givers += [tuple(x.split(':')) for x in provs if x.startswith(('object:', 'npc:'))]
		givers = [(k, int(v)) for k, v in givers]
		if not givers and ctx.get('parent'):
			givers = [ctx['parent']]
		start_items = [x for x in provs if x.startswith('item:')]
		start_items += [t for t in ('item:%d' % i for i in _one_or_many(p, 'qs', 'qss')) if t not in start_items]
		objectives, rewards = [], []
		for ch in _children(p):
			if not isinstance(ch, C):
				continue
			cp = _props(ch)
			if ch.name == 'qo':
				objectives.append({
					'n': ch.args[0],
					'targets': _providers(cp.get('providers')),
					'creatures': _one_or_many(cp, 'cr', 'crs'),
					'pos': _coords(cp.get('coords')),
					'cost': cp.get('cost') if isinstance(cp.get('cost'), list) else None,
				})
			elif ch.name == 'o':
				# an object looted for the quest; its items are what you collect
				items = [x.args[0] for x in _children(cp) if isinstance(x, C) and x.name == 'i']
				objectives.append({'n': None, 'targets': ['object:%d' % ch.args[0]] + ['item:%d' % i for i in items],
				                   'creatures': [], 'pos': _coords(cp.get('coords')), 'cost': None})
				add_pos(objects, ch.args[0], _coords(cp.get('coords')))
			elif ch.name in ('i', 's'):
				rewards.append(ch.args[1] if ch.name == 's' and len(ch.args) > 1 and isinstance(ch.args[1], int) else ch.args[0])
		rec = {
			'id': qid,
			'map': ctx.get('map'),
			'instance': ctx.get('instance'),
			'category': ctx['category'],
			'givers': ['%s:%d' % g for g in givers],
			'giver_pos': _coords(p.get('coords')),
			'start_items': start_items,
			'min_level': p.get('lvl') if isinstance(p.get('lvl'), (int, float)) else None,
			'faction': FACTION.get(p.get('r')),
			'races': _ids(p.get('races')) or None,
			'classes': _ids(p.get('c')) or None,
			'pre': _one_or_many(p, 'sourceQuest', 'sourceQuests'),
			'pre_required': p.get('sqreq') if isinstance(p.get('sqreq'), int) else None,
			'alt': _ids(p.get('altQuests')),
			'next': _ids(p.get('nextQuests')),
			'quest_items': _one_or_many(p, 'qi', 'qis'),
			'rewards': [x for x in rewards if isinstance(x, int)],
			# what the hand-in takes: on the quest itself, or (since December 2026) one objective a kind
			'turn_in_items': [x for c in [p.get('cost')] + [o['cost'] for o in objectives] if isinstance(c, list)
			                  for x in c if isinstance(x, list) and len(x) > 2] or None,
			'objectives': objectives,
			'creatures': _one_or_many(p, 'cr', 'crs'),
			'skill': {'id': p['requireSkill'], 'level': p.get('learnedAt')} if isinstance(p.get('requireSkill'), int) else None,
			'min_rep': p.get('minReputation') if isinstance(p.get('minReputation'), list) else None,
			'max_rep': p.get('maxReputation') if isinstance(p.get('maxReputation'), list) else None,
			'breadcrumb': bool(p.get('isBreadcrumb')),
			'repeatable': bool(p.get('repeatable') or p.get('isDaily') or p.get('isWeekly') or p.get('isMonthly') or p.get('isYearly')),
			'daily': bool(p.get('isDaily')),
			'event': bool(p.get('isYearly')) or ctx['category'] == 'Holidays',
			'added_in_forever': p.get('awp') == 16001 or ctx.get('awp') == 16001,
			'removed': bool(p.get('rwp')) or (p.get('u') or ctx.get('u')) in (1, 2) or ctx['category'] == 'NeverImplemented',
			'unobtainable_code': p.get('u') or ctx.get('u'),
		}
		if qid in quests:
			# same quest filed twice: keep the first, add anything new
			old = quests[qid]
			for k, v in rec.items():
				if not old.get(k) and v:
					old[k] = v
		else:
			quests[qid] = rec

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
		name = node.name
		if name == '_.ResolveQuestData' and node.args and isinstance(node.args[0], dict):
			t = node.args[0]
			common = {k: v for k, v in t.items() if k not in ('aqd', 'hqd')}
			if all(isinstance(t.get(k), C) and t[k].name == 'q' for k in ('aqd', 'hqd')):
				for key, fac in (('aqd', 2), ('hqd', 1)):
					quest(t[key], ctx, dict(common, r=fac))
				return
			walk(t, ctx)  # faction-split header data: read its children as usual
			return
		p = _props(node)
		sub = ctx
		if p.get('u') and not ctx.get('u'):
			sub = ctx = dict(ctx, u=p.get('u'))
		if name == 'm' and isinstance(node.args[0], int):
			sub = dict(ctx, map=node.args[0], awp=p.get('awp') or ctx.get('awp'))
		elif name == 'inst' and isinstance(node.args[0], int):
			sub = dict(ctx, instance=node.args[0], awp=p.get('awp') or ctx.get('awp'))
			maps = _ids(p.get('maps'))
			if maps:
				sub['map'] = maps[0]
		elif name == 'n' and isinstance(node.args[0], int):
			add_pos(npcs, node.args[0], _coords(p.get('coords')))
			rec = npcs.setdefault(node.args[0], {'pos': []})
			if ctx.get('instance'):
				rec['instance'] = ctx['instance']
			sub = dict(ctx, parent=('npc', node.args[0]))
		elif name == 'o' and isinstance(node.args[0], int):
			add_pos(objects, node.args[0], _coords(p.get('coords')))
			rec = objects.setdefault(node.args[0], {'pos': []})
			if ctx.get('instance'):
				rec['instance'] = ctx['instance']
			sub = dict(ctx, parent=('object', node.args[0]))
		elif name == 'i' and node.args and isinstance(node.args[0], int) and ctx.get('parent'):
			# an item listed under an npc or object: it drops from (or is sold by) that thing
			kind, pid = ctx['parent']
			items.setdefault(node.args[0], {'sources': []})
			tag = f'{kind}:{pid}'
			if tag not in items[node.args[0]]['sources']:
				items[node.args[0]]['sources'].append(tag)
		elif name == 'q':
			quest(node, ctx)
			sub = dict(ctx, parent=None)
		for a in node.args:
			walk(a, sub)

	for f in sorted(glob.glob(os.path.join(cat_dir, '*.lua'))):
		cat = os.path.splitext(os.path.basename(f))[0]
		if cat in ('HiddenQuestTriggers',):
			continue  # internal flags, not quests a player takes
		tree = lualit.parse_expr_at(open(f, encoding='utf-8').read(), r'categories\.\w+\s*=')
		walk(tree, {'category': cat, 'map': None, 'instance': None, 'parent': None})
	return {'quests': quests, 'npcs': npcs, 'objects': objects, 'items': items}


if __name__ == '__main__':
	import sys
	d = read(sys.argv[1])
	print({k: len(v) for k, v in d.items()})
