"""The game's own files by their number, and its tables, kept on disk: for all the scripts beside this.

They come from wago.tools (as in ../client_tables.py and ../area_grid.py), once; after that only the disk is read (EMBER_WORK/files,
EMBER_WORK/db2). Nothing in them is ever run.

    python3 questdb/tools/inside/casc.py WORK      fetches the tables into WORK/db2
"""
import concurrent.futures, os, struct, sys, time, urllib.error, urllib.request

BUILD = '1.60.1.71619'
TABLES = ('LiquidType', 'LiquidObject', 'LiquidMaterial', 'AreaTrigger', 'QuestPOIBlob', 'QuestPOIPoint', 'GameObjects',
	'WMOAreaTable', 'TransportAnimation', 'GameObjectDisplayInfo', 'TaxiNodes')
SC = os.environ.get('EMBER_WORK', '')


def _fetch(url, path):
	if not os.path.exists(path):
		os.makedirs(os.path.dirname(path), exist_ok=True)
		for n in range(5):
			try:
				with urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'map-check/1.0'}), timeout=90) as r: data = r.read()
				break
			except urllib.error.HTTPError as e:
				if e.code in (404, 410): data = b''; break
				if n == 4: raise
			except OSError:
				if n == 4: raise
			time.sleep(2 ** (n + 1))
		part = '%s.part%d' % (path, os.getpid())      # (several work at once)
		with open(part, 'wb') as fh: fh.write(data)
		os.replace(part, path)
	with open(path, 'rb') as fh: return fh.read()


def get(number): return _fetch(f'https://wago.tools/api/casc/{number}?version={BUILD}', os.path.join(os.environ['EMBER_WORK'], 'files', str(number)))


def many(numbers, workers=6):
	"""{number: bytes}"""
	numbers = list(dict.fromkeys(numbers))
	with concurrent.futures.ThreadPoolExecutor(workers) as ex: return dict(zip(numbers, ex.map(get, numbers)))


def chunks(d, a=0, b=None):
	"""the pieces of such a file: (name, start, length)"""
	b = len(d) if b is None else b
	while a + 8 <= b:
		n = struct.unpack_from('<I', d, a + 4)[0]
		yield d[a:a + 4][::-1].decode('latin-1'), a + 8, n
		a += 8 + n


if __name__ == '__main__':
	for t in TABLES: print(t, len(_fetch(f'https://wago.tools/db2/{t}/csv?build={BUILD}', os.path.join(sys.argv[1], 'db2', t + '.csv'))), 'bytes')
