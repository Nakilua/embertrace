// The web of way points over the compact ground (cells + extra covered surfaces).
#include <array>
#include <vector>
#include <queue>
#include <cmath>
#include <cstdint>
#include <algorithm>
using namespace std;
static const int DX[8]={1,-1,0,0,1,1,-1,-1}, DY[8]={0,0,1,-1,1,-1,1,-1}, OPP[8]={1,0,3,2,7,6,5,4};
struct W { int GX,GY,E; long N; const uint8_t *has,*wet,*road,*m; vector<int> fs,rs; vector<int> ft,rt; vector<uint8_t> fk,rk; vector<int> D,Y,P; vector<int> T; };
// kinds: 1 ground 2 road 3 water 4 tight
static inline int cost(const W& w,long to,int k){ static const int A[5]={12,12,8,24,15},B[5]={17,17,11,34,21}; int q=to<w.N?w.has[to]:1; return k<4?A[q]:B[q]; }
// aslant into `to` from `from` over the corner of a wall or a drop costs more, as the addon counts it (CORNER in Ground.lua)
static inline int corner(const W& w,long to,long from,int k){ static const int C[5]={14,14,13,15,10}; int fx=from/w.GY,ty=to%w.GY; long s1=(long)fx*w.GY+ty,s2=(to/w.GY)*w.GY+from%w.GY; int x=DX[k]>0?0:1,y=DY[k]>0?2:3;
  // k leads from `from` to `to`: s1 lies aside it in y, s2 in x
  if(w.has[s1]&&w.has[s2]&&(w.m[s1]>>x&1)&&(w.m[s2]>>y&1)&&(w.m[s1]>>OPP[y]&1)&&(w.m[s2]>>OPP[x]&1)) return 0; return C[w.has[to]]; }
extern "C" {
// adj: links touching extras (a,k,b)
W* w_new(int GX,int GY,int E,const uint8_t* has,const uint8_t* wet,const uint8_t* road,const uint8_t* m,long L,const long* a,const int* k,const long* b){ W* w=new W; w->GX=GX;w->GY=GY;w->E=E;w->N=(long)GX*GY;w->has=has;w->wet=wet;w->road=road;w->m=m; long T=w->N+E; w->fs.assign(T+1,0); w->rs.assign(T+1,0); w->ft.resize(L);w->rt.resize(L);w->fk.resize(L);w->rk.resize(L);
  for(long i=0;i<L;i++){w->fs[a[i]+1]++;w->rs[b[i]+1]++;} for(long i=0;i<T;i++){w->fs[i+1]+=w->fs[i];w->rs[i+1]+=w->rs[i];} vector<int> x(w->fs.begin(),w->fs.end()-1),y(w->rs.begin(),w->rs.end()-1); for(long i=0;i<L;i++){int p=x[a[i]]++;w->ft[p]=b[i];w->fk[p]=k[i];int q=y[b[i]]++;w->rt[q]=a[i];w->rk[q]=k[i];}
  w->D.assign(T,1<<30); w->Y.assign(T,0); w->P.assign(T,-1); return w; }
static void bounded(W& w,long src,int lim,bool rev,bool flat){ for(int t:w.T) w.D[t]=1<<30; w.T.clear(); typedef pair<int,int> P; priority_queue<P,vector<P>,greater<P>> q; w.D[src]=0;w.Y[src]=0;w.P[src]=-1;w.T.push_back(src);q.push({0,(int)src});
  while(!q.empty()){ auto [d,u]=q.top();q.pop(); if(d>w.D[u]) continue;
    auto rel=[&](long v,int k,int more=0){ int nd=d+(flat?(k<4?8:11):cost(w,rev?u:v,k)+more); if(nd<=lim&&nd<w.D[v]){ if(w.D[v]>=(1<<30)) w.T.push_back(v); w.D[v]=nd; w.Y[v]=w.Y[u]+(k<4?8:11); w.P[v]=u; q.push({nd,(int)v}); } };
    if(u<w.N){ int x=u/w.GY,y=u%w.GY; for(int k=0;k<8;k++){ int vx=x+DX[k],vy=y+DY[k]; if(vx<0||vy<0||vx>=w.GX||vy>=w.GY) continue; long v=(long)vx*w.GY+vy; if(rev? (w.m[v]>>OPP[k]&1):(w.m[u]>>k&1)) rel(v,k,k<4||flat?0:rev?corner(w,u,v,OPP[k]):corner(w,v,u,k)); } }
    auto up=[&](long v){ return !flat&&(v<w.N)!=(u<w.N)?6:0; };      // (from the open ground to a floor or back: FLOOR in Ground.lua)
    if(rev) for(int e=w.rs[u];e<w.rs[u+1];e++) rel(w.rt[e],w.rk[e],up(w.rt[e])); else for(int e=w.fs[u];e<w.fs[u+1];e++) rel(w.ft[e],w.fk[e],up(w.ft[e])); } }
// points: `first` nf forced, then the shuffled candidates, none nearer than S (yards walked) of another
int w_pick(W* wp,const long* order,long no,int nf,const int* S,long* out,int cap){ W& w=*wp; vector<uint8_t> cov(w.N+w.E,0); int n=0; for(long i=0;i<no&&n<cap;i++){ long u=order[i]; if(cov[u]&&i>=nf) continue; out[n++]=u; bounded(w,u,S[i],false,true); for(int t:w.T) cov[t]=1; } return n; }
// every directed pair within R cost, pruned when a third serves as well
long w_edges(W* wp,const long* lm,int n,int R,double slack,int most,double loose,const int* excell,int* ea,int* eb,int* ec,int* ey,long cap){ W& w=*wp; vector<int> at(w.N+w.E,-1); for(int i=0;i<n;i++) at[lm[i]]=i; vector<vector<array<int,3>>> nb(n);
  for(int i=0;i<n;i++){ bounded(w,lm[i],R,false,false); for(int t:w.T) if(at[t]>=0&&at[t]!=i) nb[i].push_back({at[t],w.D[t],w.Y[t]}); sort(nb[i].begin(),nb[i].end(),[](auto&a,auto&b){return a[1]<b[1];}); }
  auto X=[&](int i){ long u=lm[i]; return (int)((u<w.N?u:(long)excell[u-w.N])/w.GY); }; auto Y=[&](int i){ long u=lm[i]; return (int)((u<w.N?u:(long)excell[u-w.N])%w.GY); };
  long m=0; for(int i=0;i<n;i++) for(auto&e:nb[i]){ bool via=false; double sl=max(abs(X(i)-X(e[0])),abs(Y(i)-Y(e[0])))>most?loose:slack; for(auto&f:nb[i]){ if(f[1]>=e[1]) break; for(auto&g:nb[f[0]]) if(g[0]==e[0]){ if(f[1]+g[1]<=e[1]*sl+1) via=true; break; } if(via) break; } if(!via&&m<cap){ ea[m]=i;eb[m]=e[0];ec[m]=e[1];ey[m]=e[2];m++; } }
  return m; }
// where the full map walks on through a few squares left out here (`id` < 0) and the ground kept goes round by more than `more` yards:
// those squares, one such place in every `grid` squares a turn. fs, fd: the plain steps of the full map; id: the node's place here
int w_detours(W* wp,const int* order,int no,const int* fs,const int* fd,const int* id,const uint8_t* may,const int* gx,const int* gy,int far,int more,int grid,int* out,int cap){ W& w=*wp; int n=0; vector<uint8_t> used((long)(w.GX/grid+3)*(w.GY/grid+3),0); auto g=[&](int u){return (long)(gx[u]/grid+1)*(w.GY/grid+3)+gy[u]/grid+1;};
  vector<int> d(no?*max_element(order,order+no)+1:0,1<<30); d.assign(d.size(),1<<30); vector<int> pr(d.size(),-1),seen; typedef pair<int,int> P;
  for(int i=0;i<no;i++){ int u=order[i]; bool any=false; for(int e=fs[u];e<fs[u+1]&&!any;e++) any=id[fd[e]]<0&&may[fd[e]]; if(!any) continue;
    bool near=false; long c=g(u); for(int a=-1;a<=1;a++) for(int b=-1;b<=1;b++) near|=used[c+a*(w.GY/grid+3)+b]; if(near) continue;
    for(int t:seen){ d[t]=1<<30; pr[t]=-1; } seen.clear(); vector<int> hit; priority_queue<P,vector<P>,greater<P>> q; d[u]=0; seen.push_back(u); q.push({0,u});
    while(!q.empty()){ auto [dd,v]=q.top(); q.pop(); if(dd>d[v]) continue; if(v!=u&&id[v]>=0){ hit.push_back(v); continue; } for(int e=fs[v];e<fs[v+1];e++){ int t=fd[e]; if(!may[t]||(v==u&&id[t]>=0)) continue; int nd=dd+(gx[t]!=gx[v]&&gy[t]!=gy[v]?11:8); if(nd<=far&&nd<d[t]){ if(d[t]>=(1<<30)) seen.push_back(t); d[t]=nd; pr[t]=v; q.push({nd,t}); } } }
    if(hit.empty()) continue; int top=0; for(int t:hit) top=max(top,d[t]);
    bounded(w,id[u],top+more,false,true); int bad=-1; for(int t:hit) if(w.D[id[t]]>d[t]+more){ bad=t; break; }
    if(bad<0) continue; used[c]=1; for(int v=pr[bad];v!=u&&v>=0;v=pr[v]) if(n<cap) out[n++]=v; }
  return n; }
// one point's near ones, outside its own group: for joining what the lines left apart
int w_near(W* wp,const long* lm,int n,const int* grp,int i,int R,bool rev,int* oj,int* oc,int* oy){ W& w=*wp; bounded(w,lm[i],R,rev,false); int b=1<<30; *oj=-1; for(int j=0;j<n;j++) if(grp[j]!=grp[i]&&w.D[lm[j]]<b){ b=w.D[lm[j]]; *oj=j;*oc=b;*oy=w.Y[lm[j]]; } return b; }
// where each line's walk leaves the square of `box` cells round its start: that node and what it costs to there (the end itself when it never does)
void w_hints(W* wp,const long* lm,int n,const int* ea,const int* eb,const int* ec,long m,int box,int* hn,int* hc,const int* excell){ W& w=*wp; vector<vector<long>> by(n); for(long i=0;i<m;i++) by[ea[i]].push_back(i);
  auto cell=[&](long u){return u<w.N?u:(long)excell[u-w.N];};
  for(int a=0;a<n;a++){ if(by[a].empty()) continue; int R=0; for(long i:by[a]) R=max(R,ec[i]); bounded(w,lm[a],R,false,false); long ca=cell(lm[a]); int ax=ca/w.GY,ay=ca%w.GY;
    for(long i:by[a]){ vector<int> path; for(int u=lm[eb[i]];u>=0;u=w.P[u]) path.push_back(u); int h=path.back(); for(int q=(int)path.size()-1;q>=0;q--){ long c=cell(path[q]); int x=c/w.GY,y=c%w.GY; if(max(abs(x-ax),abs(y-ay))>box) break; h=path[q]; } hn[i]=h; hc[i]=w.D[h]; } } }
// the node halfway along each line's walk
void w_middles(W* wp,const long* lm,int n,const int* ea,const int* eb,const int* ec,long m,int* mid){ W& w=*wp; vector<vector<long>> by(n); for(long i=0;i<m;i++) by[ea[i]].push_back(i);
  for(int a=0;a<n;a++){ if(by[a].empty()) continue; int R=0; for(long i:by[a]) R=max(R,ec[i]); bounded(w,lm[a],R,false,false); for(long i:by[a]){ vector<int> path; for(int u=lm[eb[i]];u>=0;u=w.P[u]) path.push_back(u); mid[i]=path[path.size()/2]; } } }
void w_full(W* w,long src,int* out,int rev){ bounded(*w,src,(1<<30)-1,rev,false); for(long i=0;i<w->N+w->E;i++) out[i]=w->D[i]; }
void w_par(W* w,int* out){ for(long i=0;i<w->N+w->E;i++) out[i]=w->P[i]; }
}
