"""make.py: one command that builds floors/places.json (which floor every place is on that the arrow can be asked for) and floors/marks.json (the same of the marks on the maps)
   (from stops.pkl of ../make_stops.py, by collect.py, know.py, scan.py for what floors/cache lacks, decide.py)"""
import os,sys,json,pickle,math,subprocess,collections,time
from look import HERE
CODE=os.path.dirname(os.path.abspath(__file__)); t0=time.time()
def run(*a):
    t=time.time(); r=subprocess.run([sys.executable,'-W','ignore',CODE+'/'+a[0],*a[1:]],capture_output=True,text=True); 
    if r.returncode: sys.exit(a[0]+' failed\n'+r.stdout[-800:]+r.stderr[-1500:])
    print('%-12s %5.1f s  %s'%(a[0],time.time()-t,(r.stdout.strip().splitlines() or [''])[-1][:100]),flush=True)
def places():
    import decide
    out,cross=decide.main(); pickle.dump((out,cross),open(HERE+'/out.pkl','wb')); keep=[]
    for r in out:
        q={k:r[k] for k in('c','m','px','py','ask','kinds','name','status','uid','spot','sure','why','rule','floors','storeys')}
        for f in q['floors']: f['off']=round(f['off'],1)
        for k in('closed','noway','moved','depth','on','names','each'):
            if k in r and not(k=='names' and len(r[k])<2): q[k]=r[k]
        keep.append(q)
    keep.sort(key=lambda r:(not any(k.startswith('guide') for k in r['kinds']),r['c'],r['m'],r['px'],r['py']))
    fix=lambda o:o.item() if hasattr(o,'item') else str(o)
    with open(HERE+'/places.json','w') as f: f.write('[\n'+',\n'.join(json.dumps(r,default=fix,ensure_ascii=False,separators=(',',':')) for r in keep)+'\n]\n')
    return keep
def marks():
    """the marks on the maps besides (herbs, veins, chests, foes): one short line each"""
    import decide
    R,_=decide.main(True); R.sort(key=lambda r:(r['c'],r['m'],r['px'],r['py'])); n=collections.Counter()
    with open(HERE+'/marks.json','w') as f:
        f.write('[\n')
        for j,r in enumerate(R):
            n[r['status'],r['sure'],r['storeys']>1]+=1; q=dict(c=r['c'],m=r['m'],px=r['px'],py=r['py'],name=r['name'],status=r['status'],uid=r['uid'],spot=r['spot'],sure=bool(r['sure']),rule=r['rule'])
            if r.get('depth'): q['depth']=r['depth']
            if r.get('closed'): q['closed']=True
            if r.get('each'): q['each']=[dict(name=e['name'],uid=e['uid'],spot=e['spot']) for e in r['each']]
            if r['status']=='unknown': q['floors']=[dict(z=float(c['z']),uid=c['uid'],what=c['what']) for c in r['floors']]
            f.write((',\n' if j else '')+json.dumps(q,ensure_ascii=False,separators=(',',':'),default=lambda o:o.item() if hasattr(o,'item') else str(o)))
        f.write('\n]\n')
    return n
if __name__=='__main__':
    run('collect.py'); run('know.py'); run('scan.py','1e9')
    keep=places(); print(len(keep),'places',dict(collections.Counter((r['status'],'sure' if r['sure'] else 'not sure') for r in keep)),'%.0f s'%(time.time()-t0),flush=True); M=marks(); print(sum(M.values()),'marks','%.0f s'%(time.time()-t0))
