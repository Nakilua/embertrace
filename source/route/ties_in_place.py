"""Writes what questdb/hints/dungeon-hints.json says about each dungeon quest (its stops, where the rest of it is, who
gives or takes it, the short note, its wings) and the earlier quests questdb/corrections/optional-leads.json calls
needed into addon/NakisEmber/Data/Side.lua as it stands, for when the dungeon route source is not at hand.
build_side.py writes the very same words with the same functions."""
import os
import re

import build_dungeons as BD
import build_side as S

PATH = os.path.join(S.ROOT, 'addon', 'NakisEmber', 'Data', 'Side.lua')


BEFORE_CHAIN = ('q', 'name', 'lv', 'min', 'f', 'at', 'zone', 'giver', 'races', 'cls', 'pre', 'excl')      # what build_side writes ahead of a chain


def ids(text):
	return [int(x) for x in re.findall(r'\d+', text or '')]


def waits(line):
	"""A dungeon quest's line with the earlier quests the data leaves out, itself or somewhere in its chain."""
	f = S.parts(line)
	need = [p for p in S.NEEDED.get(f['q']) or [] if p not in ids(f.get('pre'))]
	if need:
		new = {'pre': S.ids(ids(f.get('pre')) + need), 'chain': S.ids(ids(f.get('chain')) + need)}
		f.update((k, v) for k, v in new.items() if k in f)
		ahead = [k for k in f if k in BEFORE_CHAIN]
		assert ahead == list(f)[:len(ahead)] and 'preN' not in f, line
		rest = {k: v for k, v in f.items() if k not in ahead}
		f = {k: f[k] for k in ahead}
		f.update(new)
		f.update(rest)
		excl = f.pop('excl', None)
		assert excl is None, line      # it would stand between the two
	for k in ('chain', 'chainH'):
		if k in f:
			row = ids(f[k])
			for q, ps in S.NEEDED.items():
				if int(q) in row:
					row[row.index(int(q)):row.index(int(q))] = [p for p in ps if p not in row]
			f[k] = S.ids(row)
	return S.joined(f)


def record(rows, k):
	"""The record of an earlier quest that had none, from its own line on a dungeon's page."""
	f = S.parts(rows[k])
	keys = ('name', 'min', 'lv', 'at', 'zone', 'giver', 'to', 'toAt', 'toZone', 'task')
	assert not set(f) - set(keys) - {'q', 'f', 'wing'}, rows[k]      # more than that is a job for build_side.py
	return f'\t[{k}] = ' + S.joined({x: f[x] for x in keys if x in f}) + ','


def rewrite(text):
	notes, wings, stops = S.notes_of(), S.wings_of(), S.stops_of()
	part, page, out, rows = 'class', None, [], {}
	missing = sorted({p for ps in S.NEEDED.values() for p in ps if not re.search(r'\n\t\[%d\] = \{ name = ' % p, text)})
	for line in text.split('\n'):
		head = re.match(r'\}, (\w+) = \{', line)
		if head:
			if part == 'pre':
				out += [record(rows, k) for k in missing]
			part = head.group(1)
		m = re.match(r'\t\t\{ q = \d+, .* min = (\d+),', line)
		if m and not BD.for_forever({'min_level': int(m.group(1))}):      # (nobody here gets that high: build_side leaves it out too)
			continue
		if part == 'dungeon':
			m = re.match(r'\t\[(\d+)\] = \{', line)
			page = int(m.group(1)) if m else page
			m = re.match(r'\t\t\{ q = (\d+), .* \},$', line)
			if m:
				rows[int(m.group(1))] = line[2:-1]
				line = '\t\t' + S.noted(waits(line[2:-1]), notes.get(int(m.group(1))), stops.get(page, ()), wings.get(int(m.group(1)))) + ','
		elif part == 'pre':
			m = re.match(r'(\t\[(\d+)\] = )(\{ .* \}),$', line)
			while m and missing and missing[0] < int(m.group(2)):
				out.append(record(rows, missing.pop(0)))
			if m and int(m.group(2)) in notes:
				line = m.group(1) + S.noted_before(m.group(3), notes[int(m.group(2))]) + ','
		out.append(line)
	return '\n'.join(out)


if __name__ == '__main__':
	with open(PATH, encoding='utf-8', newline='') as fh:
		old = fh.read()
	new = rewrite(old)
	with open(PATH, 'w', encoding='utf-8', newline='') as fh:
		fh.write(new)
	print(sum(a != b for a, b in zip(old.split('\n'), new.split('\n'))), 'lines changed,', len(new.encode()) - len(old.encode()), 'bytes more')
