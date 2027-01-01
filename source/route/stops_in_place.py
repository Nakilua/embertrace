"""Writes the hand corrections of the dungeon guides (questdb/corrections/dungeon-stops.json) into
addon/NakisEmber/Data/Dungeons.lua as it stands, for when the dungeon route source is not at hand.
build_dungeons.py puts the very same function (`correct`) to work before it writes.

`python3 route/stops_in_place.py --check` changes nothing and says whether the file is up to date."""
import re
import sys

import build_dungeons as B

TOKEN = re.compile(r'\s*(?:("(?:[^"\\]|\\.)*")|(-?\d+\.\d+)|(-?\d+)|([A-Za-z_]\w*)|([{}\[\]=,]))')


def read(text):
	"""One Lua value as build_dungeons.lua() wrote it, its fields in the order they stand in: a table with names
	is a dict, one without a list; the plain points after a line's named fields are its `pts`."""
	at = 0

	def look():
		m = TOKEN.match(text, at)
		if not m:
			raise ValueError(f'not a word I know: {text[at:at + 40]!r}')
		return m

	def take(sign=None):
		nonlocal at
		m = look()
		if sign and m.group(5) != sign:
			raise ValueError(f'expected {sign} at {text[at:at + 40]!r}')
		at = m.end()
		return m

	def value():
		m = take()
		words, real, whole, name, sign = m.groups()
		if words is not None:
			return re.sub(r'\\(.)', r'\1', words[1:-1])
		if real is not None:
			return float(real)
		if whole is not None:
			return int(whole)
		if name is not None:
			return {'true': True, 'false': False, 'nil': None}[name]
		if sign != '{':
			raise ValueError(f'a value cannot start with {sign}')
		named, plain = {}, []
		while look().group(5) != '}':
			m = look()
			if m.group(5) == '[':
				take('[')
				k = value()
				take(']')
				take('=')
				named[k] = value()
			elif m.group(4) and m.group(4) not in ('true', 'false', 'nil'):
				take()
				take('=')
				named[m.group(4)] = value()
			else:
				plain.append(value())
			if look().group(5) == ',':
				take(',')
		take('}')
		if named and plain:
			named['pts'] = plain
		return named or plain

	v = value()
	if text[at:].strip():
		raise ValueError(f'left over: {text[at:at + 40]!r}')
	return v


def guides(text):
	"""{instance: guide} from the text of Data/Dungeons.lua."""
	out = {}
	for line in text.split('\n'):
		m = re.match(r'\[(\d+)\] = (.*),$', line)
		if m:
			out[int(m.group(1))] = read(m.group(2))
	return out


def rewrite(text):
	g = guides(text)
	B.lighten(B.correct(g, B.load_dng()))
	return B.text_of(g)


if __name__ == '__main__':
	with open(B.OUT, encoding='utf-8', newline='') as fh:
		old = fh.read()
	new = rewrite(old)
	n = sum(a != b for a, b in zip(old.split('\n'), new.split('\n')))
	if '--check' in sys.argv:
		print('up to date' if new == old else f'{n} lines would change')
		sys.exit(new != old)
	with open(B.OUT, 'w', encoding='utf-8', newline='') as fh:
		fh.write(new)
	print(f'{n} lines changed, {len(old.encode())} -> {len(new.encode())} bytes')
