"""look.py: where the lists of these scripts lie, and helpers to read them"""
import sys,os,pickle,glob,math,json
sys.path.insert(0,os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); import here; SC=here.SC; HERE=SC+'/floors'; R=here.ROOT; A=here.ADDON+'/'
def extra(name,none):
    """a list that does not come with the scripts (see ../README.md): without it less is known, and that is all"""
    f=SC+'/heights/'+name
    if not os.path.exists(f): print('without',name,file=sys.stderr); return none
    return json.load(open(f))
def load():
    A={};S={}
    for f in glob.glob(HERE+'/cache/*.pkl'):
        o=pickle.load(open(f,'rb')); c=int(os.path.basename(f).split('_')[0]); A.update({k:v[1:] for k,v in o['asks'].items()} if o['ver']>=5 else {}); S.update({(c,)+k:v for k,v in o['known'].items()})
    return A,S
