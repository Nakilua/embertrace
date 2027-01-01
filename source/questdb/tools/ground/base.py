"""Where things lie for the ground build, and the C++ part compiled on first use."""
import ctypes as C, json, os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
SPF = os.environ.get('SPF_ROOT') or os.path.join(ROOT, 'questdb', '.sources', 'spf')        # a clone with Nav/ in it
WORK = os.environ.get('GROUND_WORK') or os.path.join(ROOT, 'dist', 'ground')                  # some 700 MB of scratch
os.makedirs(WORK, exist_ok=True)
for p in (os.path.join(ROOT, 'questdb', 'tools'), os.path.join(ROOT, 'route')):
	if p not in sys.path: sys.path.insert(0, p)

DX = [1, -1, 0, 0, 1, 1, -1, -1]        # the eight sides of a square, straight ones first (the same order as in Ground.lua)
DY = [0, 0, 1, -1, 1, -1, 1, -1]
OPP = [1, 0, 3, 2, 7, 6, 5, 4]
BIG = 2500                              # nodes: a piece of land this large is part of the world, not a stray ledge


def work(name): return os.path.join(WORK, name)
def p(a): return a.ctypes.data_as(C.c_void_p)


def lib(name):
	src, so = os.path.join(HERE, name + '.cpp'), work(name + '.so')
	if not os.path.exists(so) or os.path.getmtime(so) < os.path.getmtime(src):
		subprocess.check_call(['g++', '-O2', '-shared', '-fPIC', '-std=c++17', '-o', so, src])
	return C.CDLL(so)
