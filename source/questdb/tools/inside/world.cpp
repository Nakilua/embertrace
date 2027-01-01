// The real shape of a piece of the world as columns of solid and air (the way Recast does it), and somebody walking in it.
#include <vector>
#include <queue>
#include <unordered_map>
#include <array>
#include <cmath>
#include <cstdint>
#include <algorithm>
#include <cstring>
#include <cstdio>
using namespace std;
struct Raw{ float lo,hi; int tag; uint8_t walk; int next; float uz,dz,lz; int ug,lg; };   // uz, ug: its highest face that looks up of a building's room; dz: the highest that looks down; lz, lg: the lowest of any, and which (>0 looks down)
struct Land{ float lo,hi; uint8_t walk; int next; };
struct Floor{ float z,ceil; int tag; int side=0; };   // side: 1 on top of the land, -1 the land is overhead, 0 there is none in this cell (a hole in it)
//                 // tag: what you stand on (0 ground, >0 a building's part, -1 water you swim in)
struct Wet{ float z; uint8_t burns; int next; };           // a building's own water: its surface
struct Slide{ int f,to; float len; };
struct World{
  double x0,y0,cs; int nx,ny; vector<int> first; vector<Raw> pool; vector<float> water;   // water: surface height a cell, -1e9 none
  vector<uint8_t> burns; unordered_map<int,int> wet; vector<Wet> wets; vector<uint8_t> dry;    // burns: that water is lava; dry[tag]: a room the land's water never gets into
  vector<int> off; vector<Floor> fl; vector<float> D; vector<int> touched; double shy=0; vector<uint8_t> rim; vector<float> terr,terl; bool sheet=true; vector<int> lfirst; vector<Land> land; int pierce=1; int hop=0; long cut=0,cutfl=0; vector<struct Slide> sl,back;   // sl: where one slides down from the edge of a floor (nobody walks up a steep slope, everybody gets down it), back: the same by where it ends; shy: how much a step close by a wall or a ledge costs more; rim: 2 right at one, 1 a step off
};
static const double HEAD=1.8, CLIMB=1.0, SWIM=1.2, HOP=1.5;          // HOP: a ledge one jumps onto without thinking about it
static const int DX[8]={1,-1,0,0,1,1,-1,-1}, DY[8]={0,0,1,-1,1,-1,1,-1};
static int clip(const double* in,int n,double* out,int ax,double v,int side){          // keep what lies on `side` of the plane ax=v
  int m=0; for(int i=0;i<n;i++){ const double*a=in+3*i,*b=in+3*((i+1)%n); double da=side*(a[ax]-v),db=side*(b[ax]-v);
    if(da>=0){ memcpy(out+3*m,a,24); m++; }
    if((da>0&&db<0)||(da<0&&db>0)){ double t=da/(da-db); for(int k=0;k<3;k++) out[3*m+k]=a[k]+(b[k]-a[k])*t; m++; } } return m; }
extern "C" {
void* w_new(double x0,double y0,int nx,int ny,double cs){ World*w=new World; w->x0=x0;w->y0=y0;w->nx=nx;w->ny=ny;w->cs=cs; w->first.assign((size_t)nx*ny,-1); w->water.assign((size_t)nx*ny,-1e9f); w->terr.assign((size_t)nx*ny,-1e9f); w->terl.assign((size_t)nx*ny,1e9f); w->pool.reserve((size_t)nx*ny*2); return w; }
void w_free(void*p){ delete (World*)p; }
static void add(World*w,int c,float lo,float hi,int tag,uint8_t walk,int face=0){          // face: 1 looks up, -1 looks down, 0 upright
  float uz=-1e9f,dz=-1e9f,lz=1e9f; int ug=-1,lg=0; if(tag>1&&face){ if(face>0){ uz=hi; ug=tag; } else dz=hi; lz=lo; lg=face>0?-tag:tag; }
           // a piece of solid; pieces that touch become one
  int*link=&w->first[c]; 
  while(*link>=0){ Raw&r=w->pool[*link]; if(r.lo>hi+0.01f) break; if(r.hi<lo-0.01f){ link=&r.next; continue; }
    // they overlap: swallow it
    if(fabs(r.hi-hi)<=0.6f){ if(r.walk>walk||(r.walk==walk&&r.hi>hi)){ tag=r.tag; } walk=max(walk,r.walk); } else if(r.hi>hi){ walk=r.walk; tag=r.tag; }
    if(r.uz>uz){ uz=r.uz; ug=r.ug; } dz=max(dz,r.dz); if(r.lz<lz){ lz=r.lz; lg=r.lg; }
    lo=min(lo,r.lo); hi=max(hi,r.hi); *link=r.next; }
  int nxt=*link; long at=link-&w->first[0]; bool infirst=link>=&w->first[0]&&link<&w->first[0]+w->first.size(); int owner=-1; if(!infirst){ owner=(int)(((char*)link-(char*)&w->pool[0])/sizeof(Raw)); }
  w->pool.push_back({lo,hi,tag,walk,nxt,uz,dz,lz,ug,lg}); int id=(int)w->pool.size()-1; if(infirst) w->first[at]=id; else w->pool[owner].next=id; }
void w_tris(void*p,long nt,const double* v,const int* tag,const uint8_t* flag,double coswalk){   // flag 1: either side can be walked on
  World*w=(World*)p; double a[3*12],b[3*12],row[3*12],cell[3*12];
  for(long t=0;t<nt;t++){ const double*q=v+9*t; double ux=q[3]-q[0],uy=q[4]-q[1],uz=q[5]-q[2],vx=q[6]-q[0],vy=q[7]-q[1],vz=q[8]-q[2]; double nx=uy*vz-uz*vy,ny=uz*vx-ux*vz,nz=ux*vy-uy*vx,l=sqrt(nx*nx+ny*ny+nz*nz); if(l<1e-12) continue; double up=nz/l; if(flag[t]&1) up=fabs(up); uint8_t walk=up>coswalk;
    double lox=min({q[0],q[3],q[6]}),hix=max({q[0],q[3],q[6]}); int i0=max(0,(int)floor((lox-w->x0)/w->cs)),i1=min(w->nx-1,(int)floor((hix-w->x0)/w->cs)); if(i1<0||i0>=w->nx||i0>i1) continue;
    memcpy(a,q,72); int na=3;
    for(int i=i0;i<=i1;i++){ int n=clip(a,na,b,0,w->x0+i*w->cs,1); n=clip(b,n,row,0,w->x0+(i+1)*w->cs,-1); if(n<3){ if(n<1) continue; }
      double loy=1e18,hiy=-1e18; for(int k=0;k<n;k++){ loy=min(loy,row[3*k+1]); hiy=max(hiy,row[3*k+1]); }
      int j0=max(0,(int)floor((loy-w->y0)/w->cs)),j1=min(w->ny-1,(int)floor((hiy-w->y0)/w->cs)); if(j1<0||j0>=w->ny) continue;
      for(int j=j0;j<=j1;j++){ int m=clip(row,n,b,1,w->y0+j*w->cs,1); m=clip(b,m,cell,1,w->y0+(j+1)*w->cs,-1); if(m<1) continue; double lo=1e18,hi=-1e18; for(int k=0;k<m;k++){ lo=min(lo,cell[3*k+2]); hi=max(hi,cell[3*k+2]); } if(tag[t]==0){ w->terr[i*w->ny+j]=max(w->terr[i*w->ny+j],(float)hi); w->terl[i*w->ny+j]=min(w->terl[i*w->ny+j],(float)lo); } if(tag[t]==0&&w->pierce){ int cc=i*w->ny+j; if(w->lfirst.empty()) w->lfirst.assign((size_t)w->nx*w->ny,-1); w->land.push_back({(float)lo,(float)hi,walk,w->lfirst[cc]}); w->lfirst[cc]=(int)w->land.size()-1; } else add(w,i*w->ny+j,(float)lo,(float)hi,tag[t],walk,up>0.02?1:up<-0.02?-1:0); } } } }
void w_water(void*p,double x0,double y0,double x1,double y1,double z,int kind){ // kind: 1 a building's own (it stands on the floor right under it), 2 lava, 3 both
  World*w=(World*)p; if(w->burns.empty()) w->burns.assign(w->water.size(),0); int i0=max(0,(int)floor((x0-w->x0)/w->cs)),i1=min(w->nx-1,(int)floor((x1-w->x0)/w->cs)),j0=max(0,(int)floor((y0-w->y0)/w->cs)),j1=min(w->ny-1,(int)floor((y1-w->y0)/w->cs)); for(int i=i0;i<=i1;i++) for(int j=j0;j<=j1;j++){ int c=i*w->ny+j;
    if(kind&1){ auto it=w->wet.find(c); int nxt=it==w->wet.end()?-1:it->second; bool have=false; for(int k=nxt;k>=0;k=w->wets[k].next) if(fabs(w->wets[k].z-z)<0.3) have=true; if(have) continue; w->wets.push_back({(float)z,(uint8_t)(kind>>1),nxt}); w->wet[c]=(int)w->wets.size()-1; }
    else if(z>w->water[c]){ w->water[c]=(float)z; w->burns[c]=(uint8_t)(kind>>1); } } }
void w_dry(void*p,int n,const uint8_t* d){ World*w=(World*)p; w->dry.assign(d,d+n); }
static inline int step(World*w,int f,int c2,double climb=CLIMB);
// A crack of one or two half yards between two things: nobody fits in there.
static void cracks(World*w){ size_t N=(size_t)w->nx*w->ny,F=w->fl.size(); vector<uint8_t> gone(F,0); size_t k=0; vector<int> cell(F); for(size_t c=0;c<N;c++) for(int f=w->off[c];f<w->off[c+1];f++) cell[f]=(int)c;
  for(size_t f=0;f<F;f++){ int seen[6]={(int)f},n=1; bool more=false; for(int q=0;q<n&&!more;q++){ int c=cell[seen[q]],i=c/w->ny,j=c%w->ny; if(i==0||j==0||i==w->nx-1||j==w->ny-1){ more=true; break; } for(int d=0;d<4;d++){ int g=step(w,seen[q],(i+DX[d])*w->ny+j+DY[d]); if(g<0) continue; bool h=false; for(int e=0;e<n;e++) if(seen[e]==g) h=true; if(h) continue; if(n>=3){ more=true; break; } seen[n++]=g; } } if(!more){ gone[f]=1; k++; } }
  if(!k) return; vector<Floor> fl; fl.reserve(F-k); vector<int> off(N+1,0); for(size_t c=0;c<N;c++){ off[c]=(int)fl.size(); for(int f=w->off[c];f<w->off[c+1];f++) if(!gone[f]) fl.push_back(w->fl[f]); } off[N]=(int)fl.size(); w->fl.swap(fl); w->off.swap(off); }
// Steep faces: one slides down them, the steepest way, onto the first floor below (14 yards at most).
static bool freeair(World*w,int c,float lo,float hi){ for(int r=w->first[c];r>=0;r=w->pool[r].next){ const Raw&q=w->pool[r]; if(q.lo<hi&&q.hi>lo) return false; } return true; }
static void slides(World*w){ size_t N=(size_t)w->nx*w->ny; vector<int> so(N+1,0),sc; vector<float> sz;
  for(size_t c=0;c<N;c++){ so[c]=(int)sz.size(); float zw=w->water[c]; for(int r=w->first[c];r>=0;r=w->pool[r].next){ const Raw&q=w->pool[r]; float ce=q.next>=0?w->pool[q.next].lo:1e9f; if(ce-q.hi<HEAD||(zw>-1e8f&&q.hi<zw-SWIM)) continue; bool fl=false; for(int e=w->off[c];e<w->off[c+1];e++) if(fabsf(w->fl[e].z-q.hi)<0.01f) fl=true; if(!fl){ sz.push_back(q.hi); sc.push_back((int)c); } } } so[N]=(int)sz.size();
  size_t S=sz.size(); vector<int> land(S,-2); vector<float> len(S,0),low(S,0); vector<int> way;
  // what lies right under z in cell c: >=0 a floor, <=-2 a steep face (-2-number), -1 nothing
  auto under=[&](int c,int c2,float z,float&bz){ int b=-1; bz=z-14; if(z>=w->terr[c]-0.5f&&w->terr[c]>-1e8f) bz=max(bz,w->terr[c2]-0.6f);          // (nobody gets under the ground from on top of it)
    for(int e=so[c2];e<so[c2+1];e++) if(sz[e]<=z+0.02f&&sz[e]>bz){ bz=sz[e]; b=-2-e; } for(int e=w->off[c2];e<w->off[c2+1];e++) if(w->fl[e].z<=z+0.3f&&w->fl[e].z>=bz){ bz=w->fl[e].z; b=e; } if(b!=-1&&!freeair(w,c2,z+(b>=0&&w->fl[b].z>z-1?0.5f:0.03f),z+1.6f)) b=-1; return b; };
  for(size_t s0=0;s0<S;s0++){ if(land[s0]!=-2) continue; way.clear(); int s=(int)s0; int end=-1; float el=0;
    while(true){ if(land[s]!=-2){ end=land[s]; el=len[s]; break; } land[s]=-1; way.push_back(s); int c=sc[s],i=c/w->ny,j=c%w->ny; int b=-1; float bz=1e9f,bl=0; for(int k=0;k<8;k++){ int x=i+DX[k],y=j+DY[k]; if(x<0||y<0||x>=w->nx||y>=w->ny) continue; float z2; int u=under(c,x*w->ny+y,sz[s],z2); if(u==-1||(u<-1&&z2>=sz[s]-1e-4f)) continue; float drop=(sz[s]-z2)/(k<4?1.f:1.41421f); if(b==-1||-drop<bz){ b=u; bz=-drop; bl=(float)(w->cs*(k<4?1:1.41421)); } }
      if(b==-1){ end=-1; break; } if(b>=0){ end=b; el=bl; way.push_back(-1); break; } len[s]=bl; s=-2-b; }
    if(!way.empty()&&way.back()==-1){ way.pop_back(); land[way.back()]=end; len[way.back()]=el; way.pop_back(); }
    for(int q=(int)way.size()-1;q>=0;q--){ land[way[q]]=end; el+=len[way[q]]; len[way[q]]=el; } }
  w->sl.clear(); for(size_t c=0;c<N;c++){ int i=(int)c/w->ny,j=(int)c%w->ny; for(int f=w->off[c];f<w->off[c+1];f++){ if(w->fl[f].tag==-1) continue; int had=-1; for(int k=0;k<4;k++){ int x=i+DX[k],y=j+DY[k]; if(x<0||y<0||x>=w->nx||y>=w->ny) continue; int c2=x*w->ny+y; if(step(w,f,c2)>=0) continue; float z2; int u=under((int)c,c2,w->fl[f].z,z2); if(u>=-1) continue; int g=land[-2-u]; if(g<0||g==had||w->fl[f].z-w->fl[g].z>14||w->fl[f].z-w->fl[g].z<-0.3f) continue; had=g; w->sl.push_back({f,g,(float)w->cs+len[-2-u]}); } } }
  w->back=w->sl; sort(w->back.begin(),w->back.end(),[](const Slide&a,const Slide&b){ return a.to<b.to; }); }
// Over what is no higher than HOP and no wider than a yard one jumps without thinking: a root across the path, a kerb, a low fence, a bank. Kept beside the slides (from, to, yards).
static void hops(World*w){ size_t N=(size_t)w->nx*w->ny; for(size_t c=0;c<N;c++){ int i=(int)c/w->ny,j=(int)c%w->ny; for(int f=w->off[c];f<w->off[c+1];f++){ const Floor&a=w->fl[f]; if(a.tag==-1) continue;
    for(int k=0;k<8;k++){ double u=w->cs*(k<4?1:1.41421); for(int n=1;n*u<=1.6;n++){ int x=i+n*DX[k],y=j+n*DY[k]; if(x<0||y<0||x>=w->nx||y>=w->ny) break; int c2=x*w->ny+y; if(n==1&&step(w,f,c2)>=0) break;
        float top=-1e9f,ce=1e9f; for(int r=w->first[c2];r>=0;r=w->pool[r].next){ if(w->pool[r].hi>a.z+HOP){ ce=w->pool[r].lo; break; } top=w->pool[r].hi; } if(ce<max(top,a.z)+HEAD) break;
        int g=-1; for(int e=w->off[c2];e<w->off[c2+1];e++) if(fabsf(w->fl[e].z-top)<0.01f) g=e; if(g<0) continue; if(a.side*w->fl[g].side<0||top<a.z-1.6) break;
        w->sl.push_back({f,g,(float)(n*u)+1}); break; } } } }
  sort(w->sl.begin(),w->sl.end(),[](const Slide&a,const Slide&b){ return a.f<b.f; }); w->back=w->sl; sort(w->back.begin(),w->back.end(),[](const Slide&a,const Slide&b){ return a.to<b.to; }); }
// The land is laid in last. Inside a room (over a floor of a building's inside and under its roof) there is none: the game neither shows nor feels it there
// (many a cave's or hive's way runs through a steep bank of the land, without a hole in it).
static void lay(World*w){ if(w->lfirst.empty()) return; size_t N=(size_t)w->nx*w->ny; vector<array<float,2>> in; auto dry=[&](int g){ return g>1&&g<(int)w->dry.size()&&(w->dry[g]||w->pierce>1); };
  for(size_t c=0;c<N;c++){ if(w->lfirst[c]<0) continue; in.clear(); bool room=false; for(int r=w->first[c];r>=0;r=w->pool[r].next){ const Raw&q=w->pool[r]; if(q.uz>-1e8f||q.dz>-1e8f) room=q.uz>q.dz-0.3f&&dry(q.ug); if(!room) continue;
      bool roof=false; for(int e=q.next;e>=0;e=w->pool[e].next) if(w->pool[e].lg){ roof=w->pool[e].lg>0; break; } if(!roof) continue; in.push_back({q.hi,q.next>=0?w->pool[q.next].lo:1e9f}); }
    for(int l=w->lfirst[c];l>=0;l=w->land[l].next){ const Land&t=w->land[l]; float lo=t.lo,hi=t.hi; bool whole=true; for(auto&g:in){ if(g[0]>=hi||g[1]<=lo) continue; whole=false; w->cut++; if(t.walk&&hi<g[1]&&hi>g[0]) w->cutfl++;
          if(lo<g[0]) add(w,(int)c,lo,min(hi,g[0]),0,0); lo=g[1]; if(lo>=hi) break; } if(whole||lo<hi) add(w,(int)c,lo,hi,0,t.walk); } }
  vector<Land>().swap(w->land); vector<int>().swap(w->lfirst); }
void w_hop(void*p,int on){ ((World*)p)->hop=on; }   // 1: jumping over low things counts as a way
void w_sheet(void*p,int on){ ((World*)p)->sheet=on!=0; }
void w_pierce(void*p,int on){ ((World*)p)->pierce=on; }   // 0: the land is solid everywhere, 1: not inside rooms, 2: nor under the roofs of what is open to the air
void w_cuts(void*p,long*o){ World*w=(World*)p; o[0]=w->cut; o[1]=w->cutfl; }
long w_done(void*p){ World*w=(World*)p; lay(w); size_t N=(size_t)w->nx*w->ny; w->off.assign(N+1,0); w->fl.clear(); if(w->burns.empty()) w->burns.assign(N,0);
  for(size_t c=0;c<N;c++){ w->off[c]=(int)w->fl.size(); float zw=w->water[c]; float swum=-1e9f; bool prevwalk=false; float prevhi=-1e9f; bool room=false; int own=-1; if(!w->wets.empty()){ auto it=w->wet.find((int)c); if(it!=w->wet.end()) own=it->second; }
    for(int r=w->first[c];r>=0;r=w->pool[r].next){ Raw&q=w->pool[r]; float ceil=q.next>=0?w->pool[q.next].lo:1e9f; bool walk=q.walk||(prevwalk&&q.hi-prevhi<=0.6f); prevwalk=q.walk; prevhi=q.hi;
      if(q.tag!=1) room=q.tag>0&&q.tag<(int)w->dry.size()&&w->dry[q.tag];          // (a thing stands where the floor under it belongs)
      float top=-1e9f; bool burn=false; if(!room&&zw>-1e8f&&zw>q.hi){ top=zw; burn=w->burns[c]; }
      bool dryroom=q.tag>1&&q.tag<(int)w->dry.size()&&w->dry[q.tag];
      for(int k=own;k>=0;k=w->wets[k].next){ const Wet&t=w->wets[k]; if(t.z<=q.hi||t.z<=top) continue; if(ceil<t.z-0.05f){ // under the bed of that water: a hollow of the same pool, or a room of its own
          int bed=-1; for(int e=q.next;e>=0&&w->pool[e].hi<t.z;e=w->pool[e].next) bed=w->pool[e].tag; if(t.z-q.hi>15||(dryroom&&bed!=q.tag&&bed!=-1)) continue; } top=t.z; burn=t.burns; }
      if(top>-1e8f){ if(burn){ if(top>q.hi+0.15f) continue; }
        else if(q.hi<top-SWIM){ float s=(float)(top-SWIM); if(ceil>s+0.3f&&swum!=s&&ceil-s>=0.9f){ w->fl.push_back({s,ceil,-1}); swum=s; } continue; } }   // you swim over it; or a hollow under water
      if(walk&&ceil-q.hi>=HEAD) w->fl.push_back({q.hi,ceil,q.tag}); }
    }
  w->off[N]=(int)w->fl.size();
  if(w->sheet){ vector<Floor> fl; fl.reserve(w->fl.size()); for(size_t c=0;c<N;c++){ int a=w->off[c],b=w->off[c+1]; w->off[c]=(int)fl.size(); float hi=w->terr[c],lo=w->terl[c]; for(int f=a;f<b;f++){ Floor u=w->fl[f]; if(hi>-1e8f&&u.tag!=-1){ if(u.tag==0||hi<=u.z+0.6f) u.side=1; else if(lo>=u.z+1.2f) u.side=-1; else continue; } fl.push_back(u); } } w->fl.swap(fl); w->off[N]=(int)w->fl.size(); }
  cracks(w); slides(w); if(w->hop) hops(w); vector<Raw>().swap(w->pool); return (long)w->fl.size(); }
long w_count(void*p){ return ((World*)p)->fl.size(); }
void w_get(void*p,int* off,float* z,float* ceil,int* tag){ World*w=(World*)p; memcpy(off,w->off.data(),w->off.size()*4); for(size_t i=0;i<w->fl.size();i++){ z[i]=w->fl[i].z; ceil[i]=w->fl[i].ceil; tag[i]=w->fl[i].tag; } }
long w_slides(void*p){ return (long)((World*)p)->sl.size(); }
void w_slidesget(void*p,int* ft,float* len){ World*w=(World*)p; long n=0; for(auto&e:w->sl){ ft[2*n]=e.f; ft[2*n+1]=e.to; len[n++]=e.len; } }
void* w_load(double x0,double y0,int nx,int ny,double cs,const int* off,const float* z,const float* ceil,const int* tag){ World*w=new World; w->x0=x0;w->y0=y0;w->nx=nx;w->ny=ny;w->cs=cs; size_t N=(size_t)nx*ny; w->off.assign(off,off+N+1); w->fl.resize(off[N]); for(int i=0;i<off[N];i++) w->fl[i]={z[i],ceil[i],tag[i]}; return w; }
static inline int cellOf(World*w,double x,double y){ int i=(int)floor((x-w->x0)/w->cs),j=(int)floor((y-w->y0)/w->cs); return (i<0||j<0||i>=w->nx||j>=w->ny)?-1:i*w->ny+j; }
static inline int step(World*w,int f,int c2,double climb){       // the floor of cell c2 you walk onto from floor f, or -1
  const Floor&a=w->fl[f]; int best=-1; double bd=climb; for(int g=w->off[c2];g<w->off[c2+1];g++){ const Floor&b=w->fl[g]; double d=fabs(b.z-a.z); if(a.side*b.side>=0&&d<=bd&&min(a.ceil,b.ceil)-max(a.z,b.z)>=HEAD-0.2) { bd=d; best=g; } } return best; }
int w_at(void*p,double x,double y,double z,double lim){ World*w=(World*)p; int c=cellOf(w,x,y); if(c<0) return -1; int best=-1; double bd=lim; for(int g=w->off[c];g<w->off[c+1];g++){ double d=fabs(w->fl[g].z-z); if(d<=bd){ bd=d; best=g; } } return best; }
int w_floors(void*p,double x,double y,double* out,int cap){ World*w=(World*)p; int c=cellOf(w,x,y); if(c<0) return 0; int n=0; for(int g=w->off[c];g<w->off[c+1]&&n<cap;g++){ out[3*n]=w->fl[g].z; out[3*n+1]=w->fl[g].ceil; out[3*n+2]=w->fl[g].tag; n++; } return n; }
int w_info(void*p,int f,double* out){ World*w=(World*)p; if(f<0||f>=(int)w->fl.size()) return 0; int c=(int)(upper_bound(w->off.begin(),w->off.end(),f)-w->off.begin())-1; out[0]=w->x0+(c/w->ny+0.5)*w->cs; out[1]=w->y0+(c%w->ny+0.5)*w->cs; out[2]=w->fl[f].z; out[3]=w->fl[f].ceil; out[4]=w->fl[f].tag; return 1; }
// one step of `yards` (0.5 or less) straight in a direction, from floor f at x, y -> 1 walked, 2 fell, 0 blocked; x, y, f updated
static int move(World*w,double&x,double&y,int&f,double ux,double uy,double yards,double* fell){
  int c=cellOf(w,x,y); double nx=x+ux*yards,ny=y+uy*yards; int c2=cellOf(w,nx,ny); if(c2<0) return 0; if(c2==c){ x=nx;y=ny; return 1; }
  int g=step(w,f,c2);
  if(g>=0){ int i=c/w->ny,j=c%w->ny,i2=c2/w->ny,j2=c2%w->ny; if(i!=i2&&j!=j2){ int s1=step(w,f,i2*w->ny+j),s2=step(w,f,i*w->ny+j2); if(s1<0&&s2<0) return 0; } x=nx;y=ny;f=g; return 1; }
  // nothing to step onto: open air ahead? then down you go
  const Floor&a=w->fl[f]; int best=-1; for(int h=w->off[c2];h<w->off[c2+1];h++){ const Floor&b=w->fl[h]; if(b.z<a.z-CLIMB&&b.ceil>=a.z+HEAD-0.3&&(best<0||b.z>w->fl[best].z)) best=h; }
  if(best>=0){ if(fell) *fell=a.z-w->fl[best].z; x=nx;y=ny;f=best; return 2; }
  if(!w->sl.empty()){ auto e=lower_bound(w->sl.begin(),w->sl.end(),f,[](const Slide&t,int v){ return t.f<v; }); double most=0; int to=-1; for(;e!=w->sl.end()&&e->f==f;++e){ int c3=(int)(upper_bound(w->off.begin(),w->off.end(),e->to)-w->off.begin())-1; double dx=(c3/w->ny-c/w->ny),dy=(c3%w->ny-c%w->ny),l=sqrt(dx*dx+dy*dy),q=l>0?(dx*ux+dy*uy)/l:0; if(q>0.5&&q>most){ most=q; to=e->to; } }
    if(to>=0){ if(fell) *fell=max(0.0f,a.z-w->fl[to].z); int c3=(int)(upper_bound(w->off.begin(),w->off.end(),to)-w->off.begin())-1; x=w->x0+(c3/w->ny+0.5)*w->cs; y=w->y0+(c3%w->ny+0.5)*w->cs; f=to; return 2; } }
  return 0; }
int w_run(void*p,double* xy,int* f,double tx,double ty,double yards,int mayfall,double* fell){ // straight at (tx,ty), sliding along what is in the way -> how far it went (in 1/1000 yd); *fell: yards dropped
  World*w=(World*)p; double x=xy[0],y=xy[1]; int g=*f; double left=yards,made=0; *fell=0; int c0; (void)c0;
  while(left>1e-6){ double s=min(left,0.25); double dx=tx-x,dy=ty-y,l=sqrt(dx*dx+dy*dy); if(l<0.05) break; dx/=l;dy/=l; int ok=0; static const double T[9]={0,0.35,-0.35,0.7,-0.7,1.05,-1.05,1.35,-1.35};
    for(int k=0;k<9&&!ok;k++){ double cs=cos(T[k]),sn=sin(T[k]); double ux=dx*cs-dy*sn,uy=dx*sn+dy*cs; double ax=x,ay=y; int ag=g; double fd=0; int r=move(w,ax,ay,ag,ux,uy,s*max(0.35,cs),&fd); if(r==1||(r==2&&(mayfall||fd<1.6))){ // (a wall's edge counts: the shoulder must fit too)
          x=ax;y=ay;g=ag; made+=s*max(0.35,cs); if(r==2) *fell+=fd; ok=1; } }
    if(!ok) break; left-=s; }
  xy[0]=x;xy[1]=y;*f=g; return (int)(made*1000); }
// What it takes to walk to the goals, from everywhere within `lim` yards of walk. Kept in w->D.
void w_shy(void*p,double v){ World*w=(World*)p; w->shy=v; if(v<=0||w->rim.size()==w->fl.size()) return; size_t F=w->fl.size(); w->rim.assign(F,0);
  for(int pass=0;pass<2;pass++) for(int c=0;c<w->nx*w->ny;c++){ int i=c/w->ny,j=c%w->ny; for(int f=w->off[c];f<w->off[c+1];f++){ if(w->rim[f]) continue; bool bad=false,by=false; for(int k=0;k<8&&!bad;k++){ int a=i+DX[k],b=j+DY[k]; if(a<0||b<0||a>=w->nx||b>=w->ny) continue; int g=step(w,f,a*w->ny+b); if(g<0) bad=true; else if(w->rim[g]==2) by=true; } if(pass==0&&bad) w->rim[f]=2; if(pass==1&&by) w->rim[f]=1; } } }
long w_field(void*p,int ng,const int* goals,double lim){ World*w=(World*)p; w->D.assign(w->fl.size(),1e9f); typedef pair<float,int> P; priority_queue<P,vector<P>,greater<P>> q; for(int i=0;i<ng;i++) if(goals[i]>=0){ w->D[goals[i]]=0; q.push({0,goals[i]}); } long n=0;
  vector<int> cellof(w->fl.size()); for(size_t c=0;c+1<w->off.size();c++) for(int g=w->off[c];g<w->off[c+1];g++) cellof[g]=(int)c;
  while(!q.empty()){ auto [d,f]=q.top(); q.pop(); if(d>w->D[f]) continue; n++; int c=cellof[f],i=c/w->ny,j=c%w->ny; int side[4]; for(int k=0;k<8;k++){ int a=i+DX[k],b=j+DY[k]; if(a<0||b<0||a>=w->nx||b>=w->ny){ if(k<4) side[k]=-1; continue; } int g=step(w,f,a*w->ny+b); if(k<4) side[k]=g; if(g<0) continue; if(k>=4){ int s1=side[DX[k]>0?0:1],s2=side[DY[k]>0?2:3]; if(s1<0||s2<0) continue; } double sw=w->fl[g].tag==-1||w->fl[f].tag==-1?1.48:1.0; if(w->shy>0) sw*=1+w->shy*0.5*w->rim[g]; float nd=d+(float)(w->cs*(k<4?1:1.41421)*sw); if(nd<w->D[g]&&nd<=lim){ w->D[g]=nd; q.push({nd,g}); } }
    // and who comes down onto this floor by a jump off the ledge beside it
    for(int k=0;k<4;k++){ int a=i+DX[k],b=j+DY[k]; if(a<0||b<0||a>=w->nx||b>=w->ny) continue; int c2=a*w->ny+b; for(int h=w->off[c2];h<w->off[c2+1];h++){ const Floor&u=w->fl[h]; if(u.z<w->fl[f].z+1.6||u.z>w->fl[f].z+9||w->fl[f].ceil<u.z+HEAD-0.3||step(w,h,c)>=0) continue; bool other=false; for(int e=w->off[c];e<w->off[c+1];e++) if(w->fl[e].z>w->fl[f].z+0.1&&w->fl[e].z<u.z-CLIMB&&w->fl[e].ceil>=u.z+HEAD-0.3) other=true; if(other) continue; float nd=d+(float)w->cs+4; if(nd<w->D[h]&&nd<=lim){ w->D[h]=nd; q.push({nd,h}); } } }
    for(auto e=lower_bound(w->back.begin(),w->back.end(),f,[](const Slide&t,int v){ return t.to<v; });e!=w->back.end()&&e->to==f;++e){ float nd=d+e->len+3; if(nd<w->D[e->f]&&nd<=lim){ w->D[e->f]=nd; q.push({nd,e->f}); } } }
  return n; }
// the same without jumping off ledges
long w_walk(void*p,int ng,const int* goals,double lim){ World*w=(World*)p; w->D.assign(w->fl.size(),1e9f); typedef pair<float,int> P; priority_queue<P,vector<P>,greater<P>> q; for(int i=0;i<ng;i++) if(goals[i]>=0){ w->D[goals[i]]=0; q.push({0,goals[i]}); } long n=0;
  vector<int> cellof(w->fl.size()); for(size_t c=0;c+1<w->off.size();c++) for(int g=w->off[c];g<w->off[c+1];g++) cellof[g]=(int)c;
  while(!q.empty()){ auto [d,f]=q.top(); q.pop(); if(d>w->D[f]) continue; n++; int c=cellof[f],i=c/w->ny,j=c%w->ny; int side[4]; for(int k=0;k<8;k++){ int a=i+DX[k],b=j+DY[k]; if(a<0||b<0||a>=w->nx||b>=w->ny){ if(k<4) side[k]=-1; continue; } int g=step(w,f,a*w->ny+b); if(k<4) side[k]=g; if(g<0) continue; if(k>=4){ int s1=side[DX[k]>0?0:1],s2=side[DY[k]>0?2:3]; if(s1<0||s2<0) continue; } double sw=w->fl[g].tag==-1||w->fl[f].tag==-1?1.48:1.0; float nd=d+(float)(w->cs*(k<4?1:1.41421)*sw); if(nd<w->D[g]&&nd<=lim){ w->D[g]=nd; q.push({nd,g}); } }
  }
  return n; }
int w_down(void*p,int f,double yards,double* out){ // along the shortest way from floor f: where you are after so many yards -> floor number there
  World*w=(World*)p; if(f<0||w->D.empty()||w->D[f]>1e8f) return -1; float want=w->D[f]-(float)yards; int c=(int)(upper_bound(w->off.begin(),w->off.end(),f)-w->off.begin())-1; double z0=w->fl[f].z,hi=0,lo=0,gone=0; while((w->shy>0?gone<yards-0.2:w->D[f]>want)&&w->D[f]>0){ int i=c/w->ny,j=c%w->ny,b=-1,bc=-1; float bd=w->D[f]; for(int k=0;k<8;k++){ int a=i+DX[k],e=j+DY[k]; if(a<0||e<0||a>=w->nx||e>=w->ny) continue; int g=step(w,f,a*w->ny+e); if(g<0&&k<4){ int c2=a*w->ny+e; const Floor&u=w->fl[f]; for(int x=w->off[c2];x<w->off[c2+1];x++){ const Floor&v=w->fl[x]; if(v.z<u.z-CLIMB&&v.z>=u.z-9&&v.ceil>=u.z+HEAD-0.3&&(g<0||v.z>w->fl[g].z)) g=x; } } if(g<0) continue; if(w->D[g]<bd){ bd=w->D[g]; b=g; bc=a*w->ny+e; } }
    if(!w->sl.empty()) for(auto e=lower_bound(w->sl.begin(),w->sl.end(),f,[](const Slide&t,int v){ return t.f<v; });e!=w->sl.end()&&e->f==f;++e) if(w->D[e->to]+e->len<bd){ bd=w->D[e->to]+e->len; b=e->to; bc=(int)(upper_bound(w->off.begin(),w->off.end(),b)-w->off.begin())-1; if(w->shy>0) gone+=e->len; }
    if(b<0) break; if(w->shy>0) gone+=w->cs*((bc/w->ny!=i&&bc%w->ny!=j)?1.41421:1.0); f=b;c=bc; hi=max(hi,(double)w->fl[f].z-z0); lo=min(lo,(double)w->fl[f].z-z0); } out[0]=w->x0+(c/w->ny+0.5)*w->cs; out[1]=w->y0+(c%w->ny+0.5)*w->cs; out[2]=w->fl[f].z; out[3]=hi; out[4]=lo; return f; }
float w_left(void*p,int f){ World*w=(World*)p; return f<0||w->D.empty()?1e9f:w->D[f]; }
void w_fieldcopy(void*p,float*out){ World*w=(World*)p; memcpy(out,w->D.data(),w->D.size()*4); }
// Somebody who looks round: of all the spots they can walk to within `far` yards of steps, the one that is best on the arrow's word: farthest
// along (ux,uy), up or down as its nose says (tilt), not up or down stairs it says nothing about. -> the way there (x,y pairs)
static double BIG=9.0; void w_big(double v){ BIG=v; }          // how deep somebody jumps whose arrow points down
int w_plan(void*p,double x,double y,int f,double ux,double uy,double dist,double tilt,double far,double wz,double* out,int cap){ World*w=(World*)p; static thread_local vector<float> d; static thread_local vector<int> from,seen; if(d.size()!=w->fl.size()){ d.assign(w->fl.size(),1e9f); from.assign(w->fl.size(),-1); seen.clear(); } for(int s:seen) d[s]=1e9f; seen.clear();
  static thread_local vector<pair<int,int>> at; typedef pair<float,int> P; priority_queue<P,vector<P>,greater<P>> q; if(f<0||f>=(int)w->fl.size()) return 0; int c0=(int)(upper_bound(w->off.begin(),w->off.end(),f)-w->off.begin())-1; static thread_local vector<int> cell; if(cell.size()!=w->fl.size()) cell.assign(w->fl.size(),-1); cell[f]=c0; d[f]=0; from[f]=-1; seen.push_back(f); q.push({0,f}); double z0=w->fl[f].z,best=-1e18; int bi=f;
  while(!q.empty()){ auto [dd,g]=q.top(); q.pop(); if(dd>d[g]) continue; int c=cell[g],i=c/w->ny,j=c%w->ny; double px=w->x0+(i+0.5)*w->cs-x,py=w->y0+(j+0.5)*w->cs-y,pz=w->fl[g].z-z0; double along=px*ux+py*uy, side=fabs(-px*uy+py*ux); if(along>dist) along=2*dist-along; double s=along-0.45*side-0.12*dd; s+= tilt>0.05? wz*min(1.0,tilt*3)*pz : tilt<-0.05? -wz*min(1.0,-tilt*3)*pz : -0.5*max(0.0,fabs(pz)-0.35*sqrt(px*px+py*py)); if(s>best){ best=s; bi=g; }
    int sidef[4]; for(int k=0;k<8;k++){ int a=i+DX[k],b=j+DY[k]; if(a<0||b<0||a>=w->nx||b>=w->ny){ if(k<4) sidef[k]=-1; continue; } int c2=a*w->ny+b; int h=step(w,g,c2); if(k<4) sidef[k]=h; if(h<0) continue; if(k>=4){ int s1=sidef[DX[k]>0?0:1],s2=sidef[DY[k]>0?2:3]; if(s1<0||s2<0) continue; } float nd=dd+(float)(w->cs*(k<4?1:1.41421)); if(nd<=far&&nd<d[h]){ if(d[h]>1e8f) seen.push_back(h); d[h]=nd; from[h]=g; cell[h]=c2; q.push({nd,h}); } }
    for(int k=0;k<4;k++){ if(sidef[k]>=0) continue; int a=i+DX[k],b=j+DY[k]; if(a<0||b<0||a>=w->nx||b>=w->ny) continue; int c2=a*w->ny+b; const Floor&u=w->fl[g]; int h=-1; for(int e=w->off[c2];e<w->off[c2+1];e++){ const Floor&v=w->fl[e]; if(v.z<u.z-CLIMB&&v.ceil>=u.z+HEAD-0.3&&(h<0||v.z>w->fl[h].z)) h=e; } if(h<0) continue; double drop=u.z-w->fl[h].z; if(drop>(tilt<-0.05?BIG:2.5)) continue; float nd=dd+(float)w->cs+2+(float)drop*0.3f; if(nd<=far&&nd<d[h]){ if(d[h]>1e8f) seen.push_back(h); d[h]=nd; from[h]=g; cell[h]=c2; q.push({nd,h}); } }
    if(!w->sl.empty()) for(auto e=lower_bound(w->sl.begin(),w->sl.end(),g,[](const Slide&t,int v){ return t.f<v; });e!=w->sl.end()&&e->f==g;++e){ int h=e->to; double drop=w->fl[g].z-w->fl[h].z; if(drop>(w->fl[g].tag>1?2.5:tilt<-0.05?14.0:4.0)) continue; float nd=dd+e->len+1+(float)drop*0.2f; if(nd<=far&&nd<d[h]){ if(d[h]>1e8f) seen.push_back(h); d[h]=nd; from[h]=g; cell[h]=(int)(upper_bound(w->off.begin(),w->off.end(),h)-w->off.begin())-1; q.push({nd,h}); } } }
  vector<int> way; for(int g=bi;g>=0&&g!=f;g=from[g]) way.push_back(g); reverse(way.begin(),way.end()); int n=0; for(int g:way){ if(n>=cap) break; int c=cell[g]; out[3*n]=w->x0+(c/w->ny+0.5)*w->cs; out[3*n+1]=w->y0+(c%w->ny+0.5)*w->cs; out[3*n+2]=w->fl[g].z; n++; } return n; }
// everything one can get to on foot from these floors and back again (steps only, no falls) -> out[floor] = 1
long w_reach(void*p,int n,const int* from,uint8_t* out){ World*w=(World*)p; size_t F=w->fl.size(); memset(out,0,F); vector<int> cellof(F); for(size_t c=0;c+1<w->off.size();c++) for(int g=w->off[c];g<w->off[c+1];g++) cellof[g]=(int)c; vector<int> st; for(int i=0;i<n;i++) if(from[i]>=0&&!out[from[i]]){ out[from[i]]=1; st.push_back(from[i]); } long k=0;
  while(!st.empty()){ int f=st.back(); st.pop_back(); k++; int c=cellof[f],i=c/w->ny,j=c%w->ny; for(int q=0;q<4;q++){ int a=i+DX[q],b=j+DY[q]; if(a<0||b<0||a>=w->nx||b>=w->ny) continue; int g=step(w,f,a*w->ny+b); if(g>=0&&!out[g]){ out[g]=1; st.push_back(g); } } } return k; }
// the same, jumping onto ledges of a yard and a half too
long w_reachhop(void*p,int n,const int* from,uint8_t* out){ World*w=(World*)p; size_t F=w->fl.size(); memset(out,0,F); vector<int> cellof(F); for(size_t c=0;c+1<w->off.size();c++) for(int g=w->off[c];g<w->off[c+1];g++) cellof[g]=(int)c; vector<int> st; for(int i=0;i<n;i++) if(from[i]>=0&&!out[from[i]]){ out[from[i]]=1; st.push_back(from[i]); } long k=0;
  while(!st.empty()){ int f=st.back(); st.pop_back(); k++; int c=cellof[f],i=c/w->ny,j=c%w->ny; for(int q=0;q<4;q++){ int a=i+DX[q],b=j+DY[q]; if(a<0||b<0||a>=w->nx||b>=w->ny) continue; int g=step(w,f,a*w->ny+b,HOP); if(g>=0&&!out[g]){ out[g]=1; st.push_back(g); } } } return k; }
void w_atmany(void*p,long n,const double* xyz,double lim,int* out){ for(long i=0;i<n;i++) out[i]=w_at(p,xyz[3*i],xyz[3*i+1],xyz[3*i+2],lim); }
// from each point straight on for `yards` (no falls, a little sliding): where you end -> out: x, y, z, floor, how far as the crow flies
void w_outmany(void*p,long n,const int* f,const double* xy,const double* dir,double yards,double* out){ World*w=(World*)p; for(long i=0;i<n;i++){ double q[2]={xy[2*i],xy[2*i+1]}; int g=f[i]; double fell=0; double*o=out+5*i; o[3]=-1; o[4]=0; if(g<0) continue; w_run(p,q,&g,q[0]+dir[2*i]*yards*2,q[1]+dir[2*i+1]*yards*2,yards,0,&fell); o[0]=q[0];o[1]=q[1];o[2]=w->fl[g].z;o[3]=g; o[4]=sqrt((q[0]-xy[2*i])*(q[0]-xy[2*i])+(q[1]-xy[2*i+1])*(q[1]-xy[2*i+1])); } }
// how many other floors marked in `ok` lie over or under each of these within the same column, `apart` yards off or more -> out
void w_others(void*p,long n,const int* f,const uint8_t* ok,double apart,uint8_t* out){ World*w=(World*)p; for(long i=0;i<n;i++){ out[i]=0; if(f[i]<0) continue; int c=(int)(upper_bound(w->off.begin(),w->off.end(),f[i])-w->off.begin())-1; int k=0; for(int g=w->off[c];g<w->off[c+1];g++) if(g!=f[i]&&ok[g]&&fabs(w->fl[g].z-w->fl[f[i]].z)>=apart) k++; out[i]=(uint8_t)min(k,255); } }
// which polygon each floor belongs to. V: corners (x,y,z) in the world; start[np+1], idx: the corners of each. A floor belongs to the polygon whose surface lies within `tol` of it, up to `grow` yards beyond its edge -> lab[floor] = polygon+1 or 0
void w_label(void*p,int np,const int* start,const int* idx,const double* V,double grow,double tol,int* lab){ World*w=(World*)p; size_t F=w->fl.size(); memset(lab,0,F*4); vector<float> best(F,1e9f);
  for(int q=0;q<np;q++){ int n=start[q+1]-start[q]; if(n<3) continue; const int*I=idx+start[q]; double lx=1e18,hx=-1e18,ly=1e18,hy=-1e18; for(int k=0;k<n;k++){ const double*a=V+3*I[k]; lx=min(lx,a[0]);hx=max(hx,a[0]);ly=min(ly,a[1]);hy=max(hy,a[1]); }
    int i0=max(0,(int)floor((lx-grow-w->x0)/w->cs)),i1=min(w->nx-1,(int)floor((hx+grow-w->x0)/w->cs)),j0=max(0,(int)floor((ly-grow-w->y0)/w->cs)),j1=min(w->ny-1,(int)floor((hy+grow-w->y0)/w->cs));
    double A=0; for(int k=0;k<n;k++){ const double*a=V+3*I[k],*b=V+3*I[(k+1)%n]; A+=a[0]*b[1]-b[0]*a[1]; } double sg=A>0?1:-1;
    for(int i=i0;i<=i1;i++) for(int j=j0;j<=j1;j++){ double x=w->x0+(i+.5)*w->cs,y=w->y0+(j+.5)*w->cs; bool in=true; double bd=1e18,bx=x,by=y,bz=0; 
      for(int k=0;k<n;k++){ const double*a=V+3*I[k],*b=V+3*I[(k+1)%n]; double ex=b[0]-a[0],ey=b[1]-a[1]; double cr=(ex*(y-a[1])-ey*(x-a[0]))*sg; if(cr<0) in=false; double l=ex*ex+ey*ey,t=l>0?((x-a[0])*ex+(y-a[1])*ey)/l:0; t=min(1.0,max(0.0,t)); double px=a[0]+t*ex,py=a[1]+t*ey,d=(px-x)*(px-x)+(py-y)*(py-y); if(d<bd){ bd=d;bx=px;by=py;bz=a[2]+t*(b[2]-a[2]); } }
      double dist=in?0:sqrt(bd); if(dist>grow) continue; double z=bz;
      if(in){ const double*o=V+3*I[0]; double got=-1e18; for(int k=1;k+1<n;k++){ const double*a=V+3*I[k],*b=V+3*I[k+1]; double d00=a[0]-o[0],d01=b[0]-o[0],d10=a[1]-o[1],d11=b[1]-o[1],det=d00*d11-d01*d10; if(fabs(det)<1e-9) continue; double u=((x-o[0])*d11-d01*(y-o[1]))/det,v=(d00*(y-o[1])-(x-o[0])*d10)/det; double m=min(u,min(v,1-u-v)); if(m>got){ got=m; z=o[2]+u*(a[2]-o[2])+v*(b[2]-o[2]); } } }
      int c=i*w->ny+j; for(int g=w->off[c];g<w->off[c+1];g++){ double dz=fabs(w->fl[g].z-z); if(dz>tol) continue; float s=(float)(dz+dist*1.5); if(s<best[g]){ best[g]=s; lab[g]=q+1; } } } } }
// the floors without a polygon that hang together (walking) -> comp[floor] = number+1 (0: has a polygon or not in ok); returns how many; size[n], edge[n]: touches the rim
int w_comps(void*p,const int* lab,const uint8_t* ok,int* comp,int cap,int* size,uint8_t* edge){ World*w=(World*)p; size_t F=w->fl.size(); memset(comp,0,F*4); vector<int> cellof(F); for(size_t c=0;c+1<w->off.size();c++) for(int g=w->off[c];g<w->off[c+1];g++) cellof[g]=(int)c; int n=0; vector<int> st;
  for(size_t f0=0;f0<F;f0++){ if(comp[f0]||lab[f0]||!ok[f0]) continue; n++; int sz=0; bool e=false; comp[f0]=n; st.push_back((int)f0); while(!st.empty()){ int f=st.back(); st.pop_back(); sz++; int c=cellof[f],i=c/w->ny,j=c%w->ny; if(i==0||j==0||i==w->nx-1||j==w->ny-1) e=true; for(int q=0;q<4;q++){ int a=i+DX[q],b=j+DY[q]; if(a<0||b<0||a>=w->nx||b>=w->ny) continue; int g=step(w,f,a*w->ny+b); if(g>=0&&!comp[g]&&!lab[g]&&ok[g]){ comp[g]=n; st.push_back(g); } } } if(n<=cap){ size[n-1]=sz; edge[n-1]=e; } } return n; }
// Can one get over this side (or from this spot to that one)? seg: rows of ax,ay,az,bx,by,bz (the side; a joint is a side of no length), la, lb: the polygon on either hand
// (labels as from w_label), from any floor of la within `near` yards of the side to any of lb, by steps over any floor, `far` yards of way at most.
// -> out rows: how many floors of la are near, of lb, yards of the shortest way or -1; what: tag of what stands at the middle of the side when there is no way (-2: nothing seen)
void w_passes(void*p,const int* lab,long n,const double* seg,const int* la,const int* lb,double near,double far,double hop,double* out){ World*w=(World*)p; size_t F=w->fl.size(); vector<float> d(F,1e9f); vector<int> seen; vector<pair<int,int>> A,B; typedef pair<float,int> P;
  unordered_map<int,int> cell; for(long i=0;i<n;i++){ const double*s=seg+6*i; double lx=min(s[0],s[3])-near,hx=max(s[0],s[3])+near,ly=min(s[1],s[4])-near,hy=max(s[1],s[4])+near; int i0=max(0,(int)floor((lx-w->x0)/w->cs)),i1=min(w->nx-1,(int)floor((hx-w->x0)/w->cs)),j0=max(0,(int)floor((ly-w->y0)/w->cs)),j1=min(w->ny-1,(int)floor((hy-w->y0)/w->cs));
    A.clear(); B.clear(); double ex=s[3]-s[0],ey=s[4]-s[1],l=ex*ex+ey*ey; for(int a=i0;a<=i1;a++) for(int b=j0;b<=j1;b++){ double x=w->x0+(a+.5)*w->cs,y=w->y0+(b+.5)*w->cs,t=l>0?((x-s[0])*ex+(y-s[1])*ey)/l:0; t=min(1.0,max(0.0,t)); double qx=x-(s[0]+t*ex),qy=y-(s[1]+t*ey); if(qx*qx+qy*qy>near*near) continue; int c=a*w->ny+b;
        for(int f=w->off[c];f<w->off[c+1];f++){ if(lab[f]==la[i]+1) A.push_back({f,c}); else if(lab[f]==lb[i]+1) B.push_back({f,c}); } }
    out[3*i]=(double)A.size(); out[3*i+1]=(double)B.size(); out[3*i+2]=-1; if(A.empty()||B.empty()) continue;
    for(int f:seen) d[f]=1e9f; seen.clear(); cell.clear(); priority_queue<P,vector<P>,greater<P>> q; for(auto&a:A){ d[a.first]=0; cell[a.first]=a.second; seen.push_back(a.first); q.push({0,a.first}); }
    while(!q.empty()){ auto [dd,f]=q.top(); q.pop(); if(dd>d[f]) continue; if(lab[f]==lb[i]+1){ bool in=false; for(auto&b:B) if(b.first==f){ in=true; break; } if(in){ out[3*i+2]=dd; break; } } int c=cell[f],x=c/w->ny,y=c%w->ny; int side[4]; for(int k=0;k<8;k++){ int a=x+DX[k],b=y+DY[k]; if(a<0||b<0||a>=w->nx||b>=w->ny){ if(k<4) side[k]=-1; continue; }
        if(k>=4&&(side[DX[k]>0?0:1]<0||side[DY[k]>0?2:3]<0)) continue; int g=step(w,f,a*w->ny+b,hop); if(k<4) side[k]=g; if(g<0) continue; float nd=dd+(float)(w->cs*(k<4?1:1.41421)); if(nd<=far&&nd<d[g]){ if(d[g]>1e8f){ seen.push_back(g); cell[g]=a*w->ny+b; } d[g]=nd; q.push({nd,g}); } } } } }
// Does a polygon hang together where it stands? For each of the np polygons its floors (lab) in the lumps one can walk in, over any floor not more than `grow` steps off it
// -> lump[floor] = number of its lump in its polygon (1 the biggest; 0 no polygon); size[polygon*4..]: how many floors the four biggest have
void w_lumps(void*p,const int* lab,int np,int grow,int* lump,int* size){ World*w=(World*)p; size_t F=w->fl.size(); memset(lump,0,F*4); memset(size,0,(size_t)np*16); vector<int> cell(F); for(size_t c=0;c+1<w->off.size();c++) for(int f=w->off[c];f<w->off[c+1];f++) cell[f]=(int)c;
  vector<vector<int>> of(np); for(size_t f=0;f<F;f++) if(lab[f]) of[lab[f]-1].push_back((int)f); vector<int> mark(F,0),dist(F,0); int round=0;
  for(int q=0;q<np;q++){ vector<vector<int>> L; for(int f0:of[q]){ if(lump[f0]) continue; round++; vector<int> st={f0}; mark[f0]=round; dist[f0]=0; vector<int> own; for(size_t h=0;h<st.size();h++){ int f=st[h]; if(lab[f]==q+1&&!lump[f]){ lump[f]=(int)L.size()+1; own.push_back(f); } int c=cell[f],i=c/w->ny,j=c%w->ny;
          for(int k=0;k<4;k++){ int a=i+DX[k],b=j+DY[k]; if(a<0||b<0||a>=w->nx||b>=w->ny) continue; int g=step(w,f,a*w->ny+b,HOP); if(g<0) continue; int e=lab[g]==q+1?0:dist[f]+1; if(e>grow) continue; if(mark[g]==round&&dist[g]<=e) continue; mark[g]=round; dist[g]=e; st.push_back(g); } }
        L.push_back(own); }
    vector<int> o(L.size()); for(size_t i=0;i<o.size();i++) o[i]=(int)i; sort(o.begin(),o.end(),[&](int a,int b){ return L[a].size()>L[b].size(); }); for(size_t i=0;i<o.size();i++){ for(int f:L[o[i]]) lump[f]=(int)i+1; if(i<4) size[4*q+i]=(int)L[o[i]].size(); } } }
// where one steps from a floor with a polygon onto one without (of a component that counts) -> out rows: polygon, floor, floor without, component
long w_contacts(void*p,const int* lab,const uint8_t* ok,const int* comp,const uint8_t* counts,int* out,long cap){ World*w=(World*)p; long n=0; for(int c=0;c<w->nx*w->ny;c++){ int i=c/w->ny,j=c%w->ny; for(int f=w->off[c];f<w->off[c+1];f++){ if(!lab[f]||!ok[f]) continue; for(int q=0;q<4;q++){ int a=i+DX[q],b=j+DY[q]; if(a<0||b<0||a>=w->nx||b>=w->ny) continue; int g=step(w,f,a*w->ny+b); if(g<0||lab[g]||!ok[g]||!comp[g]||!counts[comp[g]-1]) continue; if(n<cap){ out[4*n]=lab[f]-1; out[4*n+1]=f; out[4*n+2]=g; out[4*n+3]=comp[g]-1; } n++; } } } return n; }
// how many of each polygon's floors are ok -> has[polygon], all[polygon]
void w_covered(void*p,const int* lab,const uint8_t* ok,int* has,int* all){ World*w=(World*)p; for(size_t f=0;f<w->fl.size();f++) if(lab[f]){ all[lab[f]-1]++; if(ok[f]) has[lab[f]-1]++; } }
// from floor f of the outside (component k) on away from everything with a polygon: the floor within `yards` walk that lies farthest from any -> floor
int w_away(void*p,const int* lab,const int* comp,int f,double yards){ World*w=(World*)p; int k=comp[f]; int R=(int)(yards/w->cs); unordered_map<int,int> seen; vector<pair<int,int>> q; auto cell=[&](int g){ return (int)(upper_bound(w->off.begin(),w->off.end(),g)-w->off.begin())-1; }; q.push_back({f,cell(f)}); seen[f]=0; int best=f; double bd=-1; for(size_t h=0;h<q.size();h++){ int g=q[h].first,c=q[h].second,s=seen[g],i=c/w->ny,j=c%w->ny; double d=1e9; for(int a=max(0,i-8);a<=min(w->nx-1,i+8);a++) for(int b=max(0,j-8);b<=min(w->ny-1,j+8);b++){ int cc=a*w->ny+b; for(int o=w->off[cc];o<w->off[cc+1];o++) if(lab[o]&&fabs(w->fl[o].z-w->fl[g].z)<3) d=min(d,hypot(a-i,b-j)); } if(d>bd+1e-6){ bd=d; best=g; } if(s>=R) continue; for(int t=0;t<4;t++){ int a=i+DX[t],b=j+DY[t]; if(a<0||b<0||a>=w->nx||b>=w->ny) continue; int cc=a*w->ny+b,o=step(w,g,cc); if(o>=0&&comp[o]==k&&!seen.count(o)){ seen[o]=s+1; q.push_back({o,cc}); } } } return best; }
// which polygons one steps from into which: rows (a, b) with a<b -> n, x, y, z of the middle of where they touch
long w_pairs(void*p,const int* lab,const uint8_t* ok,int* ab,double* out,long cap){ World*w=(World*)p; unordered_map<long long,array<double,4>> m; for(int c=0;c<w->nx*w->ny;c++){ int i=c/w->ny,j=c%w->ny; for(int f=w->off[c];f<w->off[c+1];f++){ if(!lab[f]||!ok[f]) continue; for(int q=0;q<4;q++){ int a=i+DX[q],b=j+DY[q]; if(a<0||b<0||a>=w->nx||b>=w->ny) continue; int g=step(w,f,a*w->ny+b); if(g<0||!lab[g]||lab[g]==lab[f]||!ok[g]) continue; int u=min(lab[f],lab[g])-1,v=max(lab[f],lab[g])-1; auto&e=m[((long long)u<<32)|v]; e[0]+=1; e[1]+=w->x0+(0.5*(i+a)+.5)*w->cs; e[2]+=w->y0+(0.5*(j+b)+.5)*w->cs; e[3]+=0.5*(w->fl[f].z+w->fl[g].z); } } }
  long n=0; for(auto&k:m){ if(n<cap){ ab[2*n]=(int)(k.first>>32); ab[2*n+1]=(int)(k.first&0xffffffff); double t=k.second[0]; out[4*n]=t; out[4*n+1]=k.second[1]/t; out[4*n+2]=k.second[2]/t; out[4*n+3]=k.second[3]/t; } n++; } return n; }
// Floors without a polygon that lie between polygons (the components marked in `isle`): which polygons one gets from into which over them, by the
// shortest way. -> rows ab (a<b), and for each `K` numbers: yards, how many points n, then n times x,y,z from a's side to b's (the way, at most (K-2)/3 points)
long w_bridge(void*p,const int* lab,const uint8_t* ok,const int* comp,const uint8_t* isle,double most,int* ab,double* out,int K,long cap){ World*w=(World*)p; size_t F=w->fl.size(); vector<int> cellof(F); for(size_t c=0;c+1<w->off.size();c++) for(int g=w->off[c];g<w->off[c+1];g++) cellof[g]=(int)c;
  unordered_map<int,float> d; unordered_map<int,int> from,own; typedef pair<float,int> P; priority_queue<P,vector<P>,greater<P>> q;
  auto in=[&](int g){ return !lab[g]&&ok[g]&&comp[g]&&isle[comp[g]-1]; };
  for(int c=0;c<w->nx*w->ny;c++){ int i=c/w->ny,j=c%w->ny; for(int f=w->off[c];f<w->off[c+1];f++){ if(!lab[f]||!ok[f]) continue; for(int k=0;k<4;k++){ int a=i+DX[k],b=j+DY[k]; if(a<0||b<0||a>=w->nx||b>=w->ny) continue; int g=step(w,f,a*w->ny+b); if(g<0||!in(g)) continue; float nd=(float)w->cs; auto it=d.find(g); if(it==d.end()||nd<it->second){ d[g]=nd; from[g]=f; own[g]=lab[f]; q.push({nd,g}); } } } }
  struct Best{ float l; int f,g; }; unordered_map<long long,Best> m;
  auto meet=[&](int f,int g){ int a=own[f],b=lab[g]?lab[g]:own[g]; if(a==b) return; float l=d[f]+(lab[g]?0:d[g])+(float)w->cs; if(l>most) return; int x=f,y=g; if(a>b){ swap(a,b); swap(x,y); } auto key=((long long)a<<32)|b; auto it=m.find(key); if(it==m.end()||l<it->second.l) m[key]={l,x,y}; };
  while(!q.empty()){ auto [dd,f]=q.top(); q.pop(); if(dd>d[f]) continue; int c=cellof[f],i=c/w->ny,j=c%w->ny; int side[4]; for(int k=0;k<8;k++){ int a=i+DX[k],b=j+DY[k]; if(a<0||b<0||a>=w->nx||b>=w->ny){ if(k<4) side[k]=-1; continue; } int g=step(w,f,a*w->ny+b); if(k<4) side[k]=g; if(g<0||!in(g)) continue; if(k>=4){ int s1=side[DX[k]>0?0:1],s2=side[DY[k]>0?2:3]; if(s1<0||s2<0) continue; } float nd=dd+(float)(w->cs*(k<4?1:1.41421)); auto it=d.find(g); if(it==d.end()||nd<it->second-1e-6){ d[g]=nd; from[g]=f; own[g]=own[f]; q.push({nd,g}); } } }
  for(auto&e:d){ int f=e.first,c=cellof[f],i=c/w->ny,j=c%w->ny; for(int k=0;k<4;k++){ int a=i+DX[k],b=j+DY[k]; if(a<0||b<0||a>=w->nx||b>=w->ny) continue; int g=step(w,f,a*w->ny+b); if(g<0||!(lab[g]?ok[g]:in(g))) continue; meet(f,g); } }
  long n=0; for(auto&e:m){ if(n<cap){ ab[2*n]=(int)(e.first>>32)-1; ab[2*n+1]=(int)(e.first&0xffffffff)-1; double*o=out+(size_t)K*n; vector<int> way; for(int f=e.second.f;;){ way.push_back(f); if(lab[f]) break; f=from[f]; } reverse(way.begin(),way.end()); for(int f=e.second.g;;){ way.push_back(f); if(lab[f]) break; f=from[f]; }
      int M=(K-2)/3,L=(int)way.size(),np=min(M,max(2,L)); o[0]=e.second.l; o[1]=np; for(int t=0;t<np;t++){ int f=way[np<2?0:(int)llround((double)t*(L-1)/(np-1))],c=cellof[f]; o[2+3*t]=w->x0+(c/w->ny+.5)*w->cs; o[3+3*t]=w->y0+(c%w->ny+.5)*w->cs; o[4+3*t]=w->fl[f].z; } } n++; } return n; }
// Pieces the land comes up through: for each piece, the squares of it where its own floor can be stood on, and those where one stands on the land over (or
// under) it instead; and the straight line that parts the two best. out, 8 a piece: squares of its own, squares of land, direction (of 128, towards
// the land), how far along it the line lies, squares on the wrong side of it, how far the land's squares reach beyond it, mean height of the land over the piece, 0
void w_buried(void*p,const int* lab,const uint8_t* ok,int np,const int* st,const int* ix,const double* V,double lo,double hi,double* out){
  World*w=(World*)p; vector<array<double,2>> A,B;
  for(int q=0;q<np;q++){ double*o=out+8*q; for(int k=0;k<8;k++) o[k]=0; int a=st[q],n=st[q+1]-a; if(n<3) continue; double x0=1e18,x1=-1e18,y0=1e18,y1=-1e18,cx=0,cy=0,cz=0,nx=0,ny=0,nz=0;
    for(int k=0;k<n;k++){ const double*u=V+3*ix[a+k],*v=V+3*ix[a+(k+1)%n]; x0=min(x0,u[0]);x1=max(x1,u[0]);y0=min(y0,u[1]);y1=max(y1,u[1]); cx+=u[0]/n;cy+=u[1]/n;cz+=u[2]/n; nx+=(u[1]-v[1])*(u[2]+v[2]); ny+=(u[2]-v[2])*(u[0]+v[0]); nz+=(u[0]-v[0])*(u[1]+v[1]); }
    if(fabs(nz)<1e-9) continue; A.clear(); B.clear(); int i0=max(0,(int)floor((x0-w->x0)/w->cs)),i1=min(w->nx-1,(int)floor((x1-w->x0)/w->cs)),j0=max(0,(int)floor((y0-w->y0)/w->cs)),j1=min(w->ny-1,(int)floor((y1-w->y0)/w->cs)); double hs=0;
    for(int i=i0;i<=i1;i++) for(int j=j0;j<=j1;j++){ double x=w->x0+(i+0.5)*w->cs,y=w->y0+(j+0.5)*w->cs; bool in=true; int sg=0; for(int k=0;k<n&&in;k++){ const double*u=V+3*ix[a+k],*v=V+3*ix[a+(k+1)%n]; double c=(v[0]-u[0])*(y-u[1])-(v[1]-u[1])*(x-u[0]); int s=c>1e-9?1:c<-1e-9?-1:0; if(s){ if(sg&&s!=sg) in=false; sg=s; } } if(!in) continue;
        double z=cz-(nx*(x-cx)+ny*(y-cy))/nz; int c=i*w->ny+j; bool own=false,land=false; double lz=0; for(int f=w->off[c];f<w->off[c+1];f++){ if(!ok[f]) continue; if(lab[f]==q+1) own=true; else if(w->fl[f].tag==0||w->fl[f].tag==-1){ double d=w->fl[f].z-z; if(d>=lo&&d<=hi){ land=true; lz=d; } } }
        if(own) A.push_back({x,y}); else if(land){ B.push_back({x,y}); hs+=lz; } }
    o[0]=A.size(); o[1]=B.size(); if(B.empty()||A.empty()) { if(!B.empty()) o[6]=hs/B.size(); continue; } o[6]=hs/B.size();
    double best=1e18; vector<pair<double,int>> t; for(int k=0;k<128;k++){ double ux=cos(k*M_PI/64),uy=sin(k*M_PI/64); t.clear(); for(auto&e:A) t.push_back({(e[0]-cx)*ux+(e[1]-cy)*uy,0}); for(auto&e:B) t.push_back({(e[0]-cx)*ux+(e[1]-cy)*uy,1}); sort(t.begin(),t.end());
      double bad=A.size(); /* line before all: every own one is beyond */ if(bad<best){ best=bad; o[2]=k; o[3]=t[0].first-0.25; } for(size_t m=0;m<t.size();m++){ bad+=t[m].second?1:-1; if(m+1<t.size()&&t[m+1].first-t[m].first<1e-6) continue; if(bad<best-1e-9){ best=bad; o[2]=k; o[3]=m+1<t.size()?(t[m].first+t[m+1].first)/2:t[m].first+0.25; } } }
    o[4]=best; double ux=cos(o[2]*M_PI/64),uy=sin(o[2]*M_PI/64),far=0; for(auto&e:B) far=max(far,(e[0]-cx)*ux+(e[1]-cy)*uy-o[3]); o[5]=far; o[3]+=cx*ux+cy*uy; } }
// Floors of a building that belong to no piece (too far off its flat shape, a sill, a small step) go to the piece one walks to them from, up to `yards` of way -> out: lab, with those added
void w_spread(void*p,const int* lab,const uint8_t* ok,double yards,int* out){ World*w=(World*)p; size_t F=w->fl.size(); memcpy(out,lab,F*4); vector<int> cell(F); for(size_t c=0;c+1<w->off.size();c++) for(int f=w->off[c];f<w->off[c+1];f++) cell[f]=(int)c; vector<float> d(F,1e9f); typedef pair<float,int> P; priority_queue<P,vector<P>,greater<P>> q; for(size_t f=0;f<F;f++) if(lab[f]&&ok[f]){ d[f]=0; q.push({0,(int)f}); }
  while(!q.empty()){ auto [dd,f]=q.top(); q.pop(); if(dd>d[f]) continue; int c=cell[f],i=c/w->ny,j=c%w->ny; for(int k=0;k<4;k++){ int a=i+DX[k],b=j+DY[k]; if(a<0||b<0||a>=w->nx||b>=w->ny) continue; int g=step(w,f,a*w->ny+b); if(g<0||!ok[g]||lab[g]||w->fl[g].tag<2) continue; float nd=dd+(float)w->cs; if(nd<=yards&&nd<d[g]){ d[g]=nd; out[g]=out[f]; q.push({nd,g}); } } } }
// From floor f on foot (steps only, no hops, no falls), over floors without a polygon as they are, over the others at `toll` times the way, `yards` at most: what it takes
// to get to each of these n spots (x, y, height that starts over at `wrap` yards, within `lim` of it; the best floor within r yards) -> out[n], 1e9: no way
void w_near(void*p,int f,const int* lab,double toll,double yards,int n,const double* xyh,double wrap,double lim,double r,double* out){ World*w=(World*)p; static thread_local vector<float> d; static thread_local vector<int> seen,cell; if(d.size()!=w->fl.size()){ d.assign(w->fl.size(),1e9f); cell.assign(w->fl.size(),0); seen.clear(); } for(int s:seen) d[s]=1e9f; seen.clear();
  typedef pair<float,int> P; priority_queue<P,vector<P>,greater<P>> q; cell[f]=(int)(upper_bound(w->off.begin(),w->off.end(),f)-w->off.begin())-1; d[f]=0; seen.push_back(f); q.push({0,f});
  while(!q.empty()){ auto [dd,a]=q.top(); q.pop(); if(dd>d[a]) continue; int c=cell[a],i=c/w->ny,j=c%w->ny; int side[4]; for(int k=0;k<8;k++){ int x=i+DX[k],y=j+DY[k]; if(x<0||y<0||x>=w->nx||y>=w->ny){ if(k<4) side[k]=-1; continue; } if(k>=4&&(side[DX[k]>0?0:1]<0||side[DY[k]>0?2:3]<0)) continue; int g=step(w,a,x*w->ny+y); if(k<4) side[k]=g; if(g<0) continue; float nd=dd+(float)(w->cs*(k<4?1:1.41421)*(lab[g]?toll:1)); if(nd<=yards&&nd<d[g]){ if(d[g]>1e8f){ seen.push_back(g); cell[g]=x*w->ny+y; } d[g]=nd; q.push({nd,g}); } } }
  int R=(int)ceil(r/w->cs); for(int m=0;m<n;m++){ out[m]=1e9; double x=xyh[3*m],y=xyh[3*m+1],h=xyh[3*m+2]; int i=(int)floor((x-w->x0)/w->cs),j=(int)floor((y-w->y0)/w->cs); for(int a=max(0,i-R);a<=min(w->nx-1,i+R);a++) for(int b=max(0,j-R);b<=min(w->ny-1,j+R);b++){ if((a-i)*(a-i)+(b-j)*(b-j)>r*r/(w->cs*w->cs)+1e-9) continue; int c=a*w->ny+b; for(int g=w->off[c];g<w->off[c+1];g++){ if(d[g]>1e8f) continue; double e=w->fl[g].z-h; e-=wrap*floor(e/wrap+0.5); if(fabs(e)<=lim&&d[g]<out[m]) out[m]=d[g]; } } } }
// Floors beyond a polygon's edge belong to it (lab) only as far as one gets to them from a floor on it (in) in so many steps, hops too: not through a wall, not down from a deck
// -> lab, with the others taken out; a polygon without a floor on it keeps them
void w_grown(void*p,int np,const uint8_t* in,int steps,int* lab){ World*w=(World*)p; size_t F=w->fl.size(); vector<uint8_t> has(np+1,0),ok(F,0); vector<int> cell(F),d(F,-1),q; for(size_t c=0;c+1<w->off.size();c++) for(int f=w->off[c];f<w->off[c+1];f++) cell[f]=(int)c;
  for(size_t f=0;f<F;f++) if(lab[f]&&in[f]){ has[lab[f]]=1; ok[f]=1; d[f]=0; q.push_back((int)f); }
  for(size_t h=0;h<q.size();h++){ int f=q[h],c=cell[f],i=c/w->ny,j=c%w->ny; if(d[f]>=steps) continue; for(int k=0;k<4;k++){ int a=i+DX[k],b=j+DY[k]; if(a<0||b<0||a>=w->nx||b>=w->ny) continue; int g=step(w,f,a*w->ny+b,HOP); if(g<0||lab[g]!=lab[f]||d[g]>=0) continue; d[g]=d[f]+1; ok[g]=1; q.push_back(g); } }
  for(size_t f=0;f<F;f++) if(lab[f]&&!ok[f]&&has[lab[f]]) lab[f]=0; }
}
