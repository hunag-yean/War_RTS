// Orthographic solid silhouette on Z=0. 48x48 compact shadow with 2x MSAA.
#define SHADOW_PASS
#include "bake.cpp"
int main(int argc,char**argv){
 if(argc!=3)return 1;
 auto f=fopen(argv[1],"rb");if(!f)return 2;
 auto get=[&](void*p,int n){if(fread(p,1,n,f)!=size_t(n))abort();};
 int B,F,P;get(&B,4);get(&F,4);get(&P,4);
 vector<Mat> pose(B*F);get(pose.data(),48*B*F);
 vector<Part> parts(P);
 for(auto &p:parts){get(&p,20);p.v.resize(p.nv);p.fi.resize(p.nt);get(p.v.data(),24*p.nv);get(p.fi.data(),12*p.nt);}
 fclose(f);
 const int R=96;
 vector<byte_t> img(F*8*R*R);
 const float k=string(argv[1]).find("rider")!=string::npos?18:22;
 #pragma omp parallel for
 for(int i=0;i<F*8;i++){
  auto dst=img.data()+R*R*i;
  float dir=(i%8-2)*.78539816339f,C=cos(dir),S=sin(dir);
  for(auto &p:parts){
   auto m=pose[i/8*B+p.bone];
   vector<V> vs(p.nv);
   for(int n=0;n<p.nv;n++){
    V a=m.mul(p.v[n].p,1);
    vs[n]={38+k*(C*a.x-S*a.y+.52f*a.z),44+k*(S*a.x+C*a.y+.41f*a.z),0.f};
   }
   for(auto tri:p.fi){
    V a=vs[tri[0]],b=vs[tri[1]],c=vs[tri[2]],u=b-a,v=c-a;
    int x0=max(1,(int)min({a.x,b.x,c.x})),x1=min(R-2,(int)max({a.x,b.x,c.x}));
    int y0=max(1,(int)min({a.y,b.y,c.y})),y1=min(R-2,(int)max({a.y,b.y,c.y}));
    float det=u.x*v.y-u.y*v.x;if(abs(det)<.00001)continue;
    for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){
     float dx=(x+.5f-a.x)/det,dy=(y+.5f-a.y)/det;
     float r=dx*v.y-dy*v.x,s=dy*u.x-dx*u.y;
     if(r>=0&&s>=0&&r+s<=1)dst[y*R+x]=255;
    }
   }
  }
 }
 auto stream=fopen(argv[2],"wb");if(!stream)return 3;fwrite(img.data(),1,img.size(),stream);fclose(stream);
}
