"""fetch_polestar: put Polestar's open quest tables where fill_polestar.py reads them.

Downloads forever-db/data/{quest,quest_start,quest_end,quest_objective}.jsonl (GPL-3.0-only) and
forever-db/NOTICE.md from github.com/fitzforge/polestar at the commit pinned in sources.json, into
questdb/.sources/polestar/ (gitignored), and checks nothing else is read.
  python3 questdb/tools/fetch_polestar.py
"""
import json
import os
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
TABLES = ['quest', 'quest_start', 'quest_end', 'quest_objective']


def main():
	src = next(s for s in json.load(open(os.path.join(HERE, '..', 'sources.json')))['sources'] if s['id'] == 'polestar')
	base = f"https://raw.githubusercontent.com/fitzforge/polestar/{src['commit']}/forever-db/"
	out = os.path.join(HERE, '..', '.sources', 'polestar')
	os.makedirs(os.path.join(out, 'data'), exist_ok=True)
	for rel in ['NOTICE.md'] + [f'data/{t}.jsonl' for t in TABLES]:
		data = urllib.request.urlopen(base + rel, timeout=120).read()
		open(os.path.join(out, rel.replace('/', os.sep)), 'wb').write(data)
		print(rel, len(data))


if __name__ == '__main__':
	main()
