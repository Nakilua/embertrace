#!/usr/bin/env python3
"""Which buffs come out of something you eat, drink or read: the list Low.lua knows a food, potion, flask, elixir or
scroll by. Read from the game client's own tables (wago.tools, the build named in build_item_sets.py): every
consumable item (class 0), the spell it casts and what that spell sets off, as far as it lasts two minutes or more.

  python3 route/build_consumes.py      writes addon/NakisEmber/Data/Consumes.lua
"""
import os, sys, urllib.request
HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import build_item_sets as I  # noqa: E402: where the client's tables lie, and which client's

LONG = 120                      # seconds: a shorter one is over before a word about it helps


def table(name):
	p = os.path.join(I.SRC, name + '.csv')
	if not os.path.exists(p):
		os.makedirs(I.SRC, exist_ok=True)
		urllib.request.urlretrieve(f'https://wago.tools/db2/{name}/csv?build={I.BUILD}', p)
	return I.read(name)


def spells():
	last = {r['ID']: int(r['Duration']) // 1000 for r in table('SpellDuration')}
	secs = {r['SpellID']: last.get(r['DurationIndex'], 0) for r in table('SpellMisc') if r['DifficultyID'] == '0'}
	sets, use = {}, {r['ID']: r for r in table('ItemEffect')}
	for r in table('SpellEffect'):
		if r['EffectTriggerSpell'] not in ('0', ''): sets.setdefault(r['SpellID'], set()).add(r['EffectTriggerSpell'])
	kind = {r['ID']: r['ClassID'] for r in table('Item')}
	learned = {r['Spell'] for r in table('SkillLineAbility') if r['ClassMask'] not in ('0', '')}      # a class's own spell, that a book item teaches or casts
	out = set()
	for x in table('ItemXItemEffect'):
		e = use.get(x['ItemEffectID'])
		if not e or kind.get(x['ItemID']) != '0' or e['TriggerType'] != '0': continue
		near = {e['SpellID']} | sets.get(e['SpellID'], set())
		for s in near | {q for n in near for q in sets.get(n, ())}:
			if s not in learned and LONG <= secs.get(s, 0) < 86400: out.add(int(s))
	return sorted(out)


if __name__ == '__main__':
	ids = spells()
	with open(os.path.join(REPO, 'addon', 'NakisEmber', 'Data', 'Consumes.lua'), 'w', encoding='utf-8') as fh:
		fh.write('-- Made by route/build_consumes.py from the game client\'s own tables (build %s). Do not edit by hand.\n' % I.BUILD)
		fh.write('-- The %d buffs that come out of a food, potion, flask, elixir or scroll and last two minutes or more.\n' % len(ids))
		fh.write('local _, NR = ...\nNR.CONSUMES = " %s "\n' % ' '.join(map(str, ids)))
	print(len(ids), 'buffs')
