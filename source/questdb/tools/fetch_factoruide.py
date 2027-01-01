"""fetch_factoruide: put Factoruide's quest database where fill_factoruide.py reads it.

Downloads data/forever.sqlite.zst (GPL-3.0), data/LICENSE and NOTICE.md from github.com/brouznouf/factoruide at
the commit pinned in sources.json, checks the sha256, and unpacks the database into questdb/.sources/factoruide/
(gitignored). Needs the `zstandard` module.
  python3 questdb/tools/fetch_factoruide.py
"""
import hashlib
import json
import os
import urllib.request

import zstandard

HERE = os.path.dirname(os.path.abspath(__file__))


def main():
	src = next(s for s in json.load(open(os.path.join(HERE, '..', 'sources.json')))['sources'] if s['id'] == 'factoruide')
	base = f"https://raw.githubusercontent.com/brouznouf/factoruide/{src['commit']}/"
	out = os.path.join(HERE, '..', '.sources', 'factoruide')
	os.makedirs(out, exist_ok=True)
	for rel, name in (('NOTICE.md', 'NOTICE.md'), ('data/LICENSE', 'LICENSE')):
		open(os.path.join(out, name), 'wb').write(urllib.request.urlopen(base + rel, timeout=120).read())
	blob = urllib.request.urlopen(base + 'data/forever.sqlite.zst', timeout=600).read()
	got = hashlib.sha256(blob).hexdigest()
	if got != src['sha256_forever_sqlite_zst']:
		raise SystemExit(f'forever.sqlite.zst sha256 {got} is not the pinned {src["sha256_forever_sqlite_zst"]}')
	with open(os.path.join(out, 'forever.sqlite'), 'wb') as fh:
		zstandard.ZstdDecompressor().stream_writer(fh).write(blob)
	print('forever.sqlite', os.path.getsize(os.path.join(out, 'forever.sqlite')))


if __name__ == '__main__':
	main()
