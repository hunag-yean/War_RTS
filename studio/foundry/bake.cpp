// KF3 offline renderer. Cold sky, warm directional light, per-pose shadow map and worn metal.
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <vector>
#include <array>
#include <string>
#include <cassert>
#include <cstdint>
using namespace std;
using byte_t=unsigned char;
struct V{
 float x=0,y=0,z=0;
 V operator+(V b)const{return {x+b.x,y+b.y,z+b.z};}
 V operator-(V b)const{return {x-b.x,y-b.y,z-b.z};}
 V operator*(float a)const{return {a*x,a*y,a*z};}
 float dot(V b)const{return x*b.x+y*b.y+z*b.z;}
 V cross(V b)const{return {y*b.z-z*b.y,z*b.x-x*b.z,x*b.y-y*b.x};}
 V unit()const{return *this*(1.f/sqrtf(max(.0000000001f,dot(*this))));}
};
struct Mat{
 float m[12];
 V mul(V p,int w)const{return {m[0]*p.x+m[1]*p.y+m[2]*p.z+w*m[3],m[4]*p.x+m[5]*p.y+m[6]*p.z+w*m[7],m[8]*p.x+m[9]*p.y+m[10]*p.z+w*m[11]};}
};
struct Vert{V p,n;};
using Tri=array<int,3>;
struct Part{int bone,nv,nt,smooth;byte_t rgbm[4];vector<Vert> v;vector<Tri> fi;};
struct Fragment{float d=-999;V n;int part=-1;};
#ifndef HD
#define HD 1
#endif
constexpr int W=192*HD, H=192*HD, SS=HD==1?3:2,S=SS*W;
constexpr float sine=.74314f,cose=.66913f;
const V eye={0,cose,sine},sun=V{-.52,-.41,1.0}.unit(),rim=V{.7,.22,.57}.unit(),halfSun=(eye+sun).unit();
#ifndef SHADOW_PASS
int main(int argc,char** argv){
 if(argc<3)return 1;
 auto file=fopen(argv[1],"rb");if(!file)return 2;
 int B,F,P;
 auto read=[&](void*p,size_t n){if(fread(p,1,n,file)!=n)abort();};
 read(&B,4);read(&F,4);read(&P,4);
 vector<Mat> pose(B*F);read(pose.data(),48*B*F);
 vector<Part> parts(P);
 for(auto &p:parts){read(&p,20);p.v.resize(p.nv);p.fi.resize(p.nt);read(p.v.data(),24*p.nv);read(p.fi.data(),12*p.nt);}
 fclose(file);
 string name(argv[1]); bool horse=name.find("rider")!=string::npos;
 const float scale=horse?36.f:43.f;
 vector<byte_t> img(F*8*W*H*4);
 #pragma omp parallel for schedule(dynamic,4)
 for(int i=0;i<F*8;i++){
  float angle=(i%8-2)*.78539816339f,cs=cos(angle),sn=sin(angle);
  auto spin=[&](V p)->V{return {cs*p.x-sn*p.y,sn*p.x+cs*p.y,p.z};};
  auto screen=[&](V t)->V{return {(96+t.x*scale)*SS*HD,(134+(t.y*sine-t.z*cose)*scale)*SS*HD,t.dot(eye)};};
  vector<Fragment> buffer(S*S);
  vector<float> lightZ(S*S,-99.f);
  auto light=[&](V pos)->V{return {(94+(pos.x+.52f*pos.z)*35)*SS*HD,(82+(pos.y+.41f*pos.z)*35)*SS*HD,pos.z};};
  for(int k=0;k<P;k++){
   auto &p=parts[k];const auto &mat=pose[i/8*B+p.bone];
   vector<Vert> verts(p.nv);vector<V> world(p.nv);
   for(int j=0;j<p.nv;j++){
    V w=spin(mat.mul(p.v[j].p,1));world[j]=w;
    verts[j]={screen(w),spin(mat.mul(p.v[j].n,0))};
   }
   for(auto t:p.fi){
    V la=light(world[t[0]]),lb=light(world[t[1]]),lc=light(world[t[2]]);
    V tu=lb-la,tv=lc-la;
    float delta=tu.x*tv.y-tu.y*tv.x;
    if(abs(delta)>.00005f){
     int x0=max(0,(int)min({la.x,lb.x,lc.x})),x1=min(S-1,(int)max({la.x,lb.x,lc.x}));
     int y0=max(0,(int)min({la.y,lb.y,lc.y})),y1=min(S-1,(int)max({la.y,lb.y,lc.y}));
     for(int py=y0;py<=y1;py++)for(int px=x0;px<=x1;px++){
      float xx=(px+.5f-la.x)/delta,yy=(py+.5f-la.y)/delta;
      float r=xx*tv.y-yy*tv.x,q=tu.x*yy-tu.y*xx;
      if(r<0||q<0||r+q>1)continue;
      auto &z=lightZ[py*S+px];z=max(z,la.z+r*tu.z+q*tv.z);
     }
    }
    auto &A=verts[t[0]],&B0=verts[t[1]],&C=verts[t[2]];
    V a=A.p,b=B0.p,c=C.p,u=b-a,v=c-a;
    float det=u.x*v.y-u.y*v.x;
    if(abs(det)<.00005f)continue;
    int lo=max(0,(int)min({a.x,b.x,c.x})),hi=min(S-1,(int)max({a.x,b.x,c.x})),bot=max(0,(int)min({a.y,b.y,c.y})),top=min(S-1,(int)max({a.y,b.y,c.y}));
    V na=(world[t[1]]-world[t[0]]).cross(world[t[2]]-world[t[0]]).unit();
    if(na.dot(eye)<0)na=na*-1;
    float inv=1/det;
    for(int y=bot;y<=top;y++)for(int x=lo;x<=hi;x++){
     float dx=(x+.5f-a.x)*inv,dy=(y+.5f-a.y)*inv,r=dx*v.y-dy*v.x,q=u.x*dy-u.y*dx;
     if(r<0||q<0||r+q>1)continue;
     float depth=a.z+u.z*r+v.z*q;auto& px=buffer[y*S+x];
     if(depth>px.d){
      V n=p.smooth?(A.n*(1-r-q)+B0.n*r+C.n*q).unit():na;
      px={depth,n,k};
     }
    }
   }
  }
  int sft[12]={-1,1,-S,S,-S*4,S*4,-4,4,-S*8-6,-S*8+6,S*8-6,S*8+6};
  for(int y=0;y<H;y++)for(int x=0;x<W;x++){
   V color{};int alpha=0;
   for(int v=0;v<SS;v++)for(int u=0;u<SS;u++){
    int ix=x*SS+u,iy=y*SS+v;if(ix<8||iy<8||ix>=S-8||iy>=S-8)continue;
    int j=iy*S+ix;auto& px=buffer[j];float d=px.d;
    if(px.part<0)continue;
    auto p=parts[px.part].rgbm;V n=px.n;float occlusion=0,edge=0;
    for(int o=0;o<12;o++){
     auto &other=buffer[j+sft[o]];float rel=other.d-d;
     if(rel>(o<4?.026f:o<8?.065f:.129f))occlusion+=.061f;
     if(o<4&&rel<-.11f)edge=.126f;
     if(o>=4&&o<8&&rel<-.25f)edge=max(edge,.092f);
    }
    float sy=((iy+.5f)/(SS*HD)-134)/scale;
    V w={((ix+.5f)/(SS*HD)-96)/scale,sy*sine+d*cose,d*sine-sy*cose};
    V uv=light(w);
    int tx=int(uv.x),ty=int(uv.y);
    float direct=1.f;
    if(tx>2&&tx<S-3&&ty>2&&ty<S-3){
     int dark=0;
     for(int q=-2;q<=2;q+=2)for(int u=-2;u<=2;u+=2)
      dark+=int(lightZ[(ty+q)*S+tx+u]>w.z+.036f);
     direct=1-dark*.093f;
    }
    unsigned hash=(unsigned)((w.x*cs+w.y*sn+6)*63)*76851u ^(unsigned)((w.y*cs-w.x*sn+6)*59)*192791u ^(unsigned)((w.z+1)*67)*545621u;
    hash=(hash^(hash>>12))*18715211u;
    float texture=(hash%151)*.00666f-.5f;
    float l=max(0.f,n.dot(sun)),h=max(0.f,n.dot(halfSun)),r=max(0.f,n.dot(rim));
    float nv=abs(n.dot(eye));
    float metal=p[3]==1?1.f:0.f;
    float spec=(metal*(powf(h,48)*154+powf(h,14)*34)+powf(h,15)*12)*direct;
    float sky=(powf(r,10)*(metal*58+12)+powf(1-nv,3)*(metal*45+17))*(.43f+.69f*max(0.f,n.z));
    float band=1.f-fabsf(2*n.dot(eye)*n.z-sine-.16f);
    sky+=metal*(powf(max(0.f,band),11)*54.f+powf(max(0.f,band),4)*13);
    float shine=sky*(1+.58f*texture);
    float wear=1.f+texture*(metal?.46f:.31f);
    float sunlit=l*direct*wear;
    float ambient=(.465f+.19f*n.z)*wear;
    float crease=(1-edge)*(1-occlusion)*(.72f+.29f*min(1.f,max(0.f,w.z*1.49f)));
    V rgb={
     p[0]*(ambient*.962f+.82f*sunlit)+spec+shine*.74f+5,
     p[1]*(ambient*1.026f+.733f*sunlit)+spec*.869f+shine*.865f+6,
     p[2]*(ambient*1.144f+.62f*sunlit)+spec*.712f+shine+7
    };
    if(p[3]==2){rgb={p[0]*1.08f,p[1]*1.12f,p[2]*1.02f};crease=.99f;}
    color=color+rgb*crease;alpha++;
   }
   if(alpha){
    auto *at=img.data()+((i*H+y)*W+x)*4;
    auto byteColor=[&](float t)->byte_t{return min(255.f,max(0.f,t/alpha));};
    at[0]=byteColor(color.x);at[1]=byteColor(color.y);at[2]=byteColor(color.z);at[3]=255*alpha/(SS*SS);
   }
  }
 }
 auto out=fopen(argv[2],"wb");if(!out)return 4;
 fwrite(img.data(),1,img.size(),out);fclose(out);
}

#endif
