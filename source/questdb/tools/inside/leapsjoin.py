"""leapsjoin.py: all of leaps.py's parts together -> r/leaps35.pkl (what pack.py reads)"""
import glob,pickle,os,sys; import here; import casc; H=casc.SC+'/r/'; R={}
for g in sorted(glob.glob(H+'leaps35/*.pkl')): R.update(pickle.load(open(g,'rb')))
pickle.dump(R,open(H+'leaps35.pkl','wb')); print(len(R),'buildings',sum(map(len,R.values())),'leaps')
