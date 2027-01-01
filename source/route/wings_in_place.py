"""Writes each dungeon quest's wings (questdb/hints/dungeon-hints.json) into addon/NakisEmber/Data/Side.lua as it
stands, for when the dungeon route source is not at hand. build_side.py writes the very same words."""
import os
import re

import build_side as S

PATH = os.path.join(S.ROOT, 'addon', 'NakisEmber', 'Data', 'Side.lua')


def rewrite(text):
	wings, head, out = S.wings_of(), True, []
	for line in text.split('\n'):
		if line.startswith('}, dungeon = {'):
			head = False
		m = None if head else re.match(r'\t\t\{ q = (\d+), .* \},$', line)
		out.append(S.with_wing(line[:-1], wings.get(int(m.group(1)))) + ',' if m else line)
	return '\n'.join(out)


if __name__ == '__main__':
	with open(PATH, encoding='utf-8', newline='') as fh:
		old = fh.read()
	new = rewrite(old)
	with open(PATH, 'w', encoding='utf-8', newline='') as fh:
		fh.write(new)
	print(sum(a != b for a, b in zip(old.split('\n'), new.split('\n'))), 'lines changed')
