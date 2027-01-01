"""names.py: what the game itself calls the rooms of a kind of building (only for what the scripts print)"""
import pickle,glob,collections,sys,os
import here
import world,casc,places
SC=casc.SC; fl=world.wmoflags()
R=[]
for f in glob.glob(SC+'/r/places/*.pkl'): R+=pickle.load(open(f,'rb'))
W={(v[0],v[1]):v for v in pickle.load(open(SC+'/r/wmos.pkl','rb'))}
U=collections.defaultdict(set); at=collections.defaultdict(list)
for r in R: U[r['id']]|=set(r['polys']); v=W[r['c'],r['uid']]; at[r['id']].append((r['c'],round(world.MID-v[3][2]),round(world.MID-v[3][0]),round(v[3][1])))
def names(i):
    o=world.wmo(i); n=collections.Counter()
    for V,F,flags,gid in o['groups']:
        for ns in (0,1,2,3): 
            e=fl.get((o['id'],ns,gid)) or fl.get((o['id'],ns,-1))
            if e and e[1]: n[e[1]]+=1
    return [k for k,_ in n.most_common(3)]
if __name__=='__main__':
    for i in sorted(U,key=lambda i:-len(U[i]))[:int(sys.argv[1]) if len(sys.argv)>1 else 60]: print(i,len(U[i]),len(at[i]),at[i][:2],names(i))
