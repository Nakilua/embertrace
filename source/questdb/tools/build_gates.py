"""The gates and crossings players learned by walking and riding them: addon/NakisEmber/Data/Gates_Learned.lua.

The recorder keeps, from play, each zone line you walked over (the last spot on the old side, the
first on the new one) and each boat, zeppelin or tram you rode (where you waited, where you came out,
the wait and the ride in seconds). They are kept as one file per game build
("gates", "crossings"); this merges every recorded file into one small table the road reads
(the trip planner, Travel.lua, is built on it).

Two sightings within SAME map units on both sides are one way; counts add up, and the wait and the
ride are averaged by sightings. Nothing but map spots, counts and seconds.
A crossing is kept only once seen CROSSING_SEEN times, so a one-off summon or portal never lands.
Run: python3 questdb/tools/build_gates.py
"""
import glob
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, '..', '..'))
OUT = os.path.join(REPO, 'addon', 'NakisEmber', 'Data', 'Gates_Learned.lua')
SAME = {'gates': 2.0, 'crossings': 4.0}   # the recorder's own SAME_GATE, and twice it for a dock
CROSSING_SEEN = 2   # a summon or another player's portal looks like a ride once; a real dock repeats


def _same(a, b, d):
	return all(a[k][0] == b[k][0] and abs(a[k][1] - b[k][1]) < d and abs(a[k][2] - b[k][2]) < d for k in ('from', 'to'))


def _fold(rows, kind, into):
	"""Adds rows to into, joining ways within SAME units: counts add, wait and ride sums carry along."""
	for w in rows or []:
		n = w.get('n') or 1
		mine = next((e for e in into if _same(e, w, SAME[kind])), None)
		if mine is None:
			mine = {'from': w['from'][:3], 'to': w['to'][:3], 'n': 0}
			into.append(mine)
		for k in ('wait', 'ride'):
			if w.get(k) is not None:
				seen = mine.get('_' + k, (0, 0))
				mine['_' + k] = (seen[0] + w[k] * n, seen[1] + n)
		mine['n'] += n


def merged(files):
	"""{gates: [{from, to, n}], crossings: [{from, to, n, wait?, ride?}]} from the recorded files, in name order.

	Each recorded file is a whole copy of one player's recorder, and a new game build starts a new file
	from the same recorder, so the same walk sits in both (counts doubled). Within a file rows
	add up; across files a way keeps the file that saw it most, never the sum."""
	book = {'gates': [], 'crossings': []}
	for f in sorted(files):
		with open(f, encoding='utf-8') as fh:
			data = json.load(fh)
		for kind in ('gates', 'crossings'):
			mine = []
			_fold(data.get(kind), kind, mine)
			for w in mine:
				e = next((e for e in book[kind] if _same(e, w, SAME[kind])), None)
				if e is None:
					book[kind].append(w)
				elif w['n'] > e['n']:   # the first spot stays; the count and the times come from the fuller file
					for k in ('n', '_wait', '_ride'):
						e.pop(k, None)
						if k in w:
							e[k] = w[k]
	for e in book['crossings']:
		for k in ('wait', 'ride'):
			total = e.pop('_' + k, None)
			if total and total[1]:
				e[k] = round(total[0] / total[1])
	book['crossings'] = [e for e in book['crossings'] if e['n'] >= CROSSING_SEEN]
	for kind in book:
		book[kind].sort(key=lambda e: (e['from'][0], e['to'][0], -e['n']))
	return book


def num(v):
	return ('%.2f' % v).rstrip('0').rstrip('.')


def lua(book):
	def spot(p):
		return '{ %d, %s, %s }' % (p[0], num(p[1]), num(p[2]))
	rows = ['-- Made by questdb/tools/build_gates.py from what our own play recorded. Do not edit by hand.',
	        '-- Ways between places that players learned by walking and riding them (see build_gates.py).',
	        '-- gates: walked over a zone line, a = last spot before it, b = first after it, n = times seen.',
	        '-- crossings: a boat, zeppelin or tram, a = where you waited, b = where you came out,',
	        '-- wait and ride = average seconds (missing when not seen).',
	        'local _, NR = ...', 'NR.gateBook = {', '\tgates = {']
	for e in book['gates']:
		rows.append('\t\t{ a = %s, b = %s, n = %d },' % (spot(e['from']), spot(e['to']), e['n']))
	rows += ['\t},', '\tcrossings = {']
	for e in book['crossings']:
		extra = ''.join(', %s = %d' % (k, e[k]) for k in ('wait', 'ride') if e.get(k) is not None)
		rows.append('\t\t{ a = %s, b = %s, n = %d%s },' % (spot(e['from']), spot(e['to']), e['n'], extra))
	rows += ['\t},', '}']
	return '\n'.join(rows) + '\n'


def main():
	book = merged(glob.glob(os.path.join(REPO, 'questdb', 'recorded', '*.json')))
	with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
		fh.write(lua(book))
	print(f"{os.path.relpath(OUT, REPO)}: {len(book['gates'])} gates, {len(book['crossings'])} crossings")


if __name__ == '__main__':
	main()
