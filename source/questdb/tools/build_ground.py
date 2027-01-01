"""The ground the arrow leads over: addon/NakisEmber_GroundEast and _GroundWest, made from Shortest Path Forever's walking
maps (Cillian Berragan, GPL-3.0-or-later; credited in THIRD_PARTY.md), so the arrow knows the ground between you and where it leads.

What goes in: for every square of 7.96 yards where you can walk or swim, the floors there and which of the eight squares
round it lead onto each. What comes out: the same squares packed in tiles, small enough to ship, with a web of way points
over them. One ground a square, and further floors (caves, bridges, cellars) only where there are some; "mend" then puts
back every square a walk between two places of the guides, or on to a lift or a boat, needs.

Needs lupa, numpy, scipy, g++ and a clone of Shortest Path Forever with its Nav folder (in questdb/.sources/spf, or
SPF_ROOT); its scratch goes to GROUND_WORK (dist/ground). About half an hour a continent. After it, run route/build_winding.py (it measures walks
on the new ground) and questdb/tests/test_ground.py.

    python3 questdb/tools/build_ground.py [0 1 2991] [--from read|bake|pack|heights|stands]   (heights, stands: only how high the squares lie
    and who stands on which floor, in the files that are there)
"""
import argparse, os, sys, time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import spf_router
from ground import bake, pack, read
from ground.base import ROOT, SPF, work

FOLDER = {0: 'NakisEmber_GroundEast', 2991: 'NakisEmber_GroundEast', 1: 'NakisEmber_GroundWest'}
STEPS = ('read', 'bake', 'pack', 'heights', 'stands')


def main():
	a = argparse.ArgumentParser()
	a.add_argument('continents', nargs='*', type=int)
	a.add_argument('--from', dest='first', choices=STEPS, default='read')
	a.add_argument('--out', help='a folder for the files instead of the addon')
	o = a.parse_args()
	steps = STEPS[STEPS.index(o.first):]
	if 'read' in steps or 'pack' in steps: spf_router.need(SPF)                # (before half an hour is spent)
	if 'read' in steps and os.path.exists(work('places.json')): os.remove(work('places.json'))
	for c in o.continents or (2991, 0, 1):
		t = time.time()
		if 'read' in steps: read.read(c)
		if 'bake' in steps: bake.bake(c)
		out = os.path.join(o.out or os.path.join(ROOT, 'addon', FOLDER[c]), 'Ground_%d.lua' % c)
		if 'pack' in steps: pack.build(c, out)
		if 'heights' in steps: pack.reheight(c, out)         # (build leaves them out: one way to reckon them, for a new file and an old one)
		else: pack.restand(c, out)
		print('continent', c, 'done in %.0f s' % (time.time() - t))


if __name__ == '__main__': main()
