"""here.py: where things lie. ROOT: this repository. SC: the work folder (EMBER_WORK), for all that is fetched and made. ADDON: the addon folder
whose ground is read (GROUND_ADDON, else the repository's own). The maps name the ground's way points by number, so they have to be made from the
very ground they are shipped with. Run by itself it compiles the C++ parts into the work folder."""
import os,sys,subprocess,platform
CODE=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.dirname(os.path.dirname(os.path.dirname(CODE)))
if not os.environ.get('EMBER_WORK'): raise SystemExit('EMBER_WORK: name a folder of your own, outside the repository, for what is fetched and made (a few GB)')
SC=os.environ['EMBER_WORK']=os.path.abspath(os.environ['EMBER_WORK']); ADDON=os.path.abspath(os.environ.get('GROUND_ADDON') or os.path.join(ROOT,'addon'))
SPF=os.environ.get('SPF_ROOT') or os.path.join(ROOT,'questdb','.sources','spf')          # a clone of Shortest Path Forever
os.environ.setdefault('WK','35'); os.environ.setdefault('OMP_NUM_THREADS','1')          # (35: squares of 0.35 yards for the kinds of buildings, kinds.py)
for d in ('r','wmo','ground','floors','lib'): os.makedirs(os.path.join(SC,d),exist_ok=True)
sys.path[:0]=[p for p in (CODE,os.path.join(ROOT,'questdb','tests')) if p not in sys.path]; sys.path.append(os.path.join(ROOT,'questdb','tools'))
import ground_land; ground_land.ADDONS=ADDON
# (the last digits of a sum hang on these, and where two heights tie a door can lie a quarter of a yard elsewhere: so not -march=native)
FLAGS=['-O3','-std=c++17','-shared','-fPIC','-w']+(['-march=x86-64-v3'] if platform.machine() in ('x86_64','AMD64') else [])
def so(name):
    """the C++ part `name`, compiled when it is not there or older than its source"""
    o='%s/lib/lib%s.so'%(SC,name); src=[os.path.join(CODE,f+'.cpp') for f in {name,'world'}]
    if not os.path.exists(o) or os.path.getmtime(o)<max(map(os.path.getmtime,src)):
        t='%s.%d'%(o,os.getpid()); subprocess.check_call(['g++',*FLAGS,'-o',t,os.path.join(CODE,name+'.cpp')]); os.replace(t,o)
    return o
def dump():
    """the full database of cMaNGOS classic-db: in questdb/.sources/cmangos, or where CMANGOS_DB says"""
    import read_cmangos
    f=read_cmangos.newest(os.path.join(ROOT,'questdb','.sources'))
    if not f: raise SystemExit('cMaNGOS classic-db is missing: see questdb/sources.json, or name your clone in CMANGOS_DB')
    return f
if __name__=='__main__':
    for n in ('world','world_hop','world_grow'): print(so(n))
