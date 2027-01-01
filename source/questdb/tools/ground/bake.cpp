// The ground bake, any number of surfaces a cell: slot 0 is the ground you mostly walk, the extras are caves, tunnels, bridges' undersides, floors.
#include <vector>
#include <queue>
#include <cmath>
#include <cstdint>
#include <algorithm>
#include <array>
#include <cstdio>
using namespace std;
static const int DX[8]={1,-1,0,0,1,1,-1,-1}, DY[8]={0,0,1,-1,1,-1,1,-1};
extern "C" {
// rep0[N]: slot 0 node or -1. exNode[]: nodes chosen as extras (count returned). links as (from rep index, dir, to rep index); rep index = cell for slot 0, N+i for extra i
long bake2(int n,int GX,int GY,const int* gx,const int* gy,const int8_t* val,const uint8_t* cover,const uint8_t* keep,const float* z,long m,const int* s,const int* d,const int* w,double tauO,double tauD,double same,int openx,int nforce,const int* force,
   int* rep0,int* exNode,int excap,int* nex,uint8_t* m00,int* la,uint8_t* lk,int* lb,long lcap){
  const double cs=1600.0/3/67; long N=(long)GX*GY; vector<int> fs(n+1,0),fd(m),fw(m);
  for(long i=0;i<m;i++) fs[s[i]+1]++; for(int i=0;i<n;i++) fs[i+1]+=fs[i]; { vector<int> a(fs.begin(),fs.end()-1); for(long i=0;i<m;i++){int p=a[s[i]]++; fd[p]=d[i]; fw[p]=w[i];} }
  vector<int> cs0(N+1,0),cn; for(int u=0;u<n;u++) if(val[u]&&keep[u]) cs0[(long)gx[u]*GY+gy[u]+1]++; for(long i=0;i<N;i++) cs0[i+1]+=cs0[i]; cn.resize(cs0[N]); { vector<int> a(cs0.begin(),cs0.end()-1); for(int u=0;u<n;u++) if(val[u]&&keep[u]) cn[a[(long)gx[u]*GY+gy[u]]++]=u; }
  auto deg=[&](int u){int k=0; for(int e=fs[u];e<fs[u+1];e++) if(keep[fd[e]]&&!((fw[e]&65535)&&!(fw[e]&131072))) k++; return k;};
  vector<float> D(n,1e18f); vector<int> touched; typedef pair<float,int> P;
  auto bounded=[&](int src,double lim){ for(int t:touched) D[t]=1e18f; touched.clear(); priority_queue<P,vector<P>,greater<P>> q; D[src]=0; touched.push_back(src); q.push({0,src}); while(!q.empty()){ auto [dd,u]=q.top(); q.pop(); if(dd>D[u]) continue; for(int e=fs[u];e<fs[u+1];e++){ int c=fw[e]&65535; if(c&&!(fw[e]&131072)) continue; int v=fd[e]; float nd=dd+(c?c:hypot(gx[u]-gx[v],gy[u]-gy[v])*cs); if(nd<=lim&&nd<D[v]){ if(D[v]>1e17f) touched.push_back(v); D[v]=nd; q.push({nd,v}); } } } };
  vector<int> repOf(n,-1); *nex=0; vector<uint8_t> must(n,0); for(int i=0;i<nforce;i++) must[force[i]]=1;
  for(long c=0;c<N;c++){ rep0[c]=-1; int a=cs0[c],b=cs0[c+1]; if(a==b) continue; vector<pair<int,int>> v; for(int i=a;i<b;i++){ int u=cn[i]; int sc=deg(u)+(val[u]==1?100:0)+(cover[u]?0:1000); v.push_back({-sc,u}); } sort(v.begin(),v.end()); vector<int> got; got.push_back(v[0].second); rep0[c]=v[0].second; repOf[v[0].second]=c;
    for(size_t i=1;i<v.size();i++){ int u=v[i].second; if(must[u]){ if(*nex>=excap) return -1; got.push_back(u); repOf[u]=N+*nex; exNode[(*nex)++]=u; continue; } if(val[u]==2) continue; if(!cover[u]&&!openx) continue; if(deg(u)<2) continue; bounded(u,same); bool dup=false; for(int g:got) if(D[g]<1e17f&&fabs(z[g]-z[u])<=4) dup=true; if(dup) continue; if(*nex>=excap) return -1; got.push_back(u); repOf[u]=N+*nex; exNode[(*nex)++]=u; } }
  long L=0; int total=*nex; auto cellOf=[&](int u){return (long)gx[u]*GY+gy[u];};
  auto doit=[&](int u,int id){ vector<array<int,2>> more;
    // what it steps onto straight, however steep, and then what lies a step's walk away
    for(int e=fs[u];e<fs[u+1];e++){ if((fw[e]&65535)&&!(fw[e]&131072)) continue; int t=fd[e],r=repOf[t]; if(r<0) continue; int dx=gx[t]-gx[u],dy=gy[t]-gy[u]; if(abs(dx)>1||abs(dy)>1||(!dx&&!dy)) continue; int k=0; while(DX[k]!=dx||DY[k]!=dy) k++; if(id<N&&r<N) m00[id]|=1<<k; else more.push_back({k,r}); }
    bounded(u,max(tauO,tauD)); for(int t:touched){ int r=repOf[t]; if(r<0||t==u) continue; int dx=gx[t]-gx[u],dy=gy[t]-gy[u]; if(abs(dx)>1||abs(dy)>1||(!dx&&!dy)) continue; int k=0; while(DX[k]!=dx||DY[k]!=dy) k++; if(D[t]>(k<4?tauO:tauD)) continue; if(fabs(z[t]-z[u])>(k<4?cs:cs*1.4143)*3) continue; /* no floor to floor through a mountain */ if(fabs(z[t]-z[u])>3&&D[t]>(k<4?cs:cs*1.4143)*1.3+0.5) continue; if(id<N&&r<N) m00[id]|=1<<k; else more.push_back({k,r}); }
    sort(more.begin(),more.end()); more.erase(unique(more.begin(),more.end()),more.end()); for(auto&q:more){ if(L>=lcap) return; la[L]=id; lk[L]=q[0]; lb[L]=q[1]; L++; } };
  for(long c=0;c<N;c++) if(rep0[c]>=0) doit(rep0[c],c); for(int i=0;i<total;i++) doit(exNode[i],N+i);
  return L; }
}
