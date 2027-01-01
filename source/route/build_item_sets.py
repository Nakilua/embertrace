"""Item set bonuses for the gear picks: which set gives what at how many pieces, as stats our weights can price.

  python3 route/build_item_sets.py [--fetch]      -> addon/NakisEmber_Gear/Sets.lua

Source: the Forever client's own tables (wago.tools, BUILD below): ItemSetSpell (which spell at how many pieces) and
SpellEffect (what that spell gives). No item lists here: the game says which set an item belongs to.

A bonus becomes the stats of NakisEmber_Gear/Gear.lua, percents as percents. What has no price there (a proc, a better
Frostbolt, less threat) is written "?": the gear picks then say the bonus is at stake instead of guessing its worth.
Resistances and health per 5 sec are left out, as they are on single items.
"""
import collections
import csv
import os
import sys
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SRC = os.path.join(ROOT, 'questdb', '.sources', 'wago')
OUT = os.path.join(ROOT, 'addon', 'NakisEmber_Gear', 'Sets.lua')
BUILD = '1.60.1.71619'

STAT = {'0': 'str', '1': 'agi', '2': 'sta', '3': 'int', '4': 'spi'}
SCHOOL = {2: 'Holy', 4: 'Fire', 8: 'Nature', 16: 'Frost', 32: 'Shadow', 64: 'Arcane'}
PLAIN = {'99': 'ap', '124': 'rap', '674': 'armor', '54': 'hit', '55': 'shit', '52': 'crit', '57': 'scrit', '290': 'crit',
	'240': 'exp', '65': 'haste', '342': 'haste', '49': 'dodge', '47': 'parry', '51': 'block', '274': 'bv'}
EXPERTISE = '8388608'      # the rating bit; 10 points make 1%, as on items
QUIET = {'22', '161'}      # resistances, health per 5 sec
SPELLS = 126               # every magic school


def stats_of(effects):
	"""one bonus spell -> ({stat: amount}, does it do something no weight prices)"""
	s, other = {}, False
	for e in effects:
		aura, misc, n = e['EffectAura'], e['EffectMiscValue_0'], float(e['EffectBasePointsF'] or 0)
		if e['Effect'] != '6' or n <= 0:
			other = True
		elif aura in PLAIN:
			k = PLAIN[aura]
			s[k] = max(s.get(k, 0), n)      # (haste comes twice, for swings and for spells: one haste)
		elif aura == '29' and misc in STAT:
			s[STAT[misc]] = s.get(STAT[misc], 0) + n
		elif aura == '29' and misc == '-1':
			for k in STAT.values():
				s[k] = s.get(k, 0) + n
		elif aura == '135':
			s['heal'] = n
		elif aura == '13' and int(misc) == SPELLS:
			s['spd'] = n
		elif aura == '13' and int(misc) in SCHOOL:
			s['spd:' + SCHOOL[int(misc)]] = n
		elif aura == '85' and misc == '0':
			s['mp5'] = n
		elif aura == '30' and misc == '95':
			s['def'] = n
		elif aura == '189' and misc == EXPERTISE:
			s['exp'] = n / 10
		elif aura == '22' and int(misc) == 1:
			s['armor'] = n
		elif aura not in QUIET:
			other = True
	return s, other or not effects


def once(s):
	"""the game writes one bonus as two halves (melee and ranged, damage and healing): count it once, as items do"""
	for a, b, both in (('ap', 'rap', 'ap'), ('spd', 'heal', 'sp'), ('hit', 'shit', 'hit'), ('crit', 'scrit', 'crit')):
		if a in s and s.get(b) == s[a]:
			n = s.pop(a)
			s.pop(b)
			s[both] = n
	return s


def build(rows, effects):
	"""{set: {pieces: ({stat: amount}, other)}} from the ItemSetSpell rows and {spell: its effects}"""
	out = collections.defaultdict(dict)
	for r in rows:
		s, other = stats_of(effects.get(r['SpellID'], []))
		at = out[int(r['ItemSetID'])]
		n = int(r['Threshold'])
		had, was = at.get(n, ({}, False))
		for k, v in s.items():
			had[k] = had.get(k, 0) + v
		at[n] = (had, was or other)
	for at in out.values():
		for n, (s, other) in list(at.items()):
			if s or other:
				at[n] = (once(s), other)
			else:
				del at[n]
	return {k: v for k, v in out.items() if v}


def written(sets):
	lines = []
	for k in sorted(sets):
		at = []
		for n in sorted(sets[k]):
			s, other = sets[k][n]
			at.append(f'{n}:' + ','.join([f'{a}={v:g}' for a, v in sorted(s.items())] + (['?'] if other else [])))
		lines.append(f'{k}|' + ';'.join(at))
	return lines


def read(table):
	with open(os.path.join(SRC, table + '.csv'), encoding='utf-8') as fh:
		return list(csv.DictReader(fh))


def main():
	if '--fetch' in sys.argv:
		os.makedirs(SRC, exist_ok=True)
		for table in ('ItemSetSpell', 'SpellEffect'):
			urllib.request.urlretrieve(f'https://wago.tools/db2/{table}/csv?build={BUILD}', os.path.join(SRC, table + '.csv'))
	rows = read('ItemSetSpell')
	want = {r['SpellID'] for r in rows}
	effects = collections.defaultdict(list)
	for e in read('SpellEffect'):
		if e['SpellID'] in want:
			effects[e['SpellID']].append(e)
	lines = written(build(rows, effects))
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write('-- Made by route/build_item_sets.py from the game client\'s own tables (wago.tools). Do not edit by hand.\n'
			'-- One line a set: its number | pieces:what they give;...   "?" is a bonus no weight can price.\n'
			'local NR = _G.EmbertraceGearHost\nif not NR or not NR.gear then return end\nNR.gear.SETS = [==[\n\n' + '\n'.join(lines) + '\n]==]\n')
	bonuses = sum(line.count(':') - line.count('spd:') for line in lines)
	print(f'wrote {OUT}: {len(lines)} sets, {bonuses} bonuses, {sum(line.count("?") for line in lines)} with no price, {os.path.getsize(OUT) / 1024:.1f} KB')


if __name__ == '__main__':
	main()
