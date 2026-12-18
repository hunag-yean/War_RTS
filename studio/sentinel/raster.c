/* Moon Gate. A Z-buffer and light-space depth buffer per figure.
 * Babylon supplies joint world matrices and a camera basis in rig space.
 * C99, freestanding, no fetches or imports. */
typedef unsigned char byte;
typedef unsigned uint;
typedef struct {float x,y,z;} V;
typedef struct {float b[16];} M;
typedef struct {V p,n;} Vert;
typedef struct {int a,b,c;} Tri;
typedef struct {int bone,nv,nt,sm;byte rgbm[4];} Part;
typedef struct {V p,n,world,lp;} TV;
typedef struct {V n; uint albedo;} G;
#define MAX 768
#define L 128
#define LIM (MAX*MAX)
static G g[LIM];
static float depth[LIM],light[L*L];
static TV tf[1600];
static byte out[LIM*4];
static byte blob[6291456];
static M joint[32];
static int W;
static float rate,heel,sy,cy;
#define API(name) __attribute__((export_name(#name)))
API(storage) byte* storage(){return blob;}
API(poses) M* poses(){return joint;}
API(output) byte* output(){return out;}
static inline float min(float a,float b){return a<b?a:b;}
static inline float max(float a,float b){return a>b?a:b;}
static inline float sat(float a){return max(0,min(1,a));}
static inline V sub(V a,V b){return (V){a.x-b.x,a.y-b.y,a.z-b.z};}
static inline V mul(V a,float b){return (V){a.x*b,a.y*b,a.z*b};}
static inline V add(V a,V b){return (V){a.x+b.x,a.y+b.y,a.z+b.z};}
static inline float dot(V a,V b){return a.x*b.x+a.y*b.y+a.z*b.z;}
static inline V normalize(V a){return mul(a,1/__builtin_sqrtf(max(.00000001f,dot(a,a))));}
static inline V cross(V a,V b){return (V){a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-b.x*a.y};}
static inline V point(float *m,V p,float w){
 return (V){p.x*m[0]+p.y*m[4]+p.z*m[8]+w*m[12],p.x*m[1]+p.y*m[5]+p.z*m[9]+w*m[13],p.x*m[2]+p.y*m[6]+p.z*m[10]+w*m[14]};
}
static inline V lamp(V w){return (V){(w.x+.49f*w.z)*21+52,(w.y+.64f*w.z)*21+42,w.z};}
static inline void tri(TV *a,TV *b,TV *c,int sm,int shadow,uint mat){
 V A=shadow?a->lp:a->p,B=shadow?b->lp:b->p,C=shadow?c->lp:c->p;
 V u=sub(B,A),v=sub(C,A);
 float det=u.x*v.y-u.y*v.x;
 if(__builtin_fabsf(det)<.043f)return;
 int size=shadow?L:W;
 int x0=(int)max(1,min(A.x,min(B.x,C.x))),x1=(int)min(size-2,max(A.x,max(B.x,C.x)));
 int y0=(int)max(1,min(A.y,min(B.y,C.y))),y1=(int)min(size-2,max(A.y,max(B.y,C.y)));
 V nor;
 if(!sm&&!shadow){
  nor=normalize(cross(sub(b->world,a->world),sub(c->world,a->world)));
  if(nor.y*cy+nor.z*sy<0)nor=mul(nor,-1);
 }
 const float inv=1/det,rx=v.y*inv,ry=-v.x*inv,sx=-u.y*inv,sy0=u.x*inv;
 float *zBuffer=shadow?light:depth;
 for(int y=y0;y<=y1;y++){
  float r=(x0+.5f-A.x)*rx+(y+.5f-A.y)*ry,s=(x0+.5f-A.x)*sx+(y+.5f-A.y)*sy0;
  for(int x=x0;x<=x1;x++,r+=rx,s+=sx){
   if(r<0||s<0||r+s>1.00001f)continue;
   int idx=y*size+x;
   float z=A.z+r*u.z+s*v.z;
   if(z<=zBuffer[idx])continue;
   zBuffer[idx]=z;
   if(!shadow){
    g[idx].n=sm?add(mul(a->n,1-r-s),add(mul(b->n,r),mul(c->n,s))):nor;
    g[idx].albedo=mat;
   }
  }
 }
}
static inline float pow4(float a){a*=a;return a*a;}
static inline float sparkle(float a){a=pow4(a);return pow4(a);}
static inline float power(float a){float b=sparkle(a);return b*b;}
static inline float zSample(int j,float z){return light[j]>z;}
static inline float cast(V l,float bias){
 int x=(int)l.x,y=(int)l.y;
 if(x<2||y<2||x>=L-2||y>=L-2)return 0;
 float z=l.z+bias;
 int j=x+y*L;
 return (.3f*zSample(j,z)+.175f*(zSample(j-L,z)+zSample(j+L,z)+zSample(j-1,z)+zSample(j+1,z)));
}
static inline byte encode(float a){return (byte)min(255,max(0,a));}
static inline float fin(float a){return a>208?208+(a-208)*50/(50+(a-208)):a;}
API(paint) void paint(uint offset,int size,float s,float cs,float fire,float side,float flash,float cover,float t){
 byte *cursor=blob+offset;
 int parts=*((int*)cursor);cursor+=4;
 sy=s;cy=cs;
 W=size;heel=W*.694444f;rate=W*.21875f;
 V eye={0,cy,sy},sun=normalize((V){-.49f,-.64f,1}),back=normalize((V){.78f,-.46f,.49f}),half=normalize(add(eye,sun)),warm=normalize((V){side,-.71f,.39f}),fireHalf=normalize(add(eye,warm));
 for(int i=0;i<W*W;i++)depth[i]=-99;
 for(int i=0;i<L*L;i++)light[i]=-99;
 for(int q=0;q<parts;q++){
  Part *p=(Part*)cursor;cursor+=sizeof(Part);
  Vert *v=(Vert*)cursor;cursor+=p->nv*sizeof(Vert);
  Tri *f=(Tri*)cursor;cursor+=p->nt*sizeof(Tri);
  float *m=joint[p->bone].b;
  for(int i=0;i<p->nv;i++){
   V w=point(m,v[i].p,1);
   tf[i]=(TV){{W*.5f+w.x*rate,heel+(w.y*sy-w.z*cy)*rate,dot(w,eye)},point(m,v[i].n,0),w,lamp(w)};
  }
  uint mat=*(uint*)p->rgbm;
  for(int i=0;i<p->nt;i++){
   TV *a=&tf[f[i].a],*b=&tf[f[i].b],*c=&tf[f[i].c];
   tri(a,b,c,p->sm,1,mat);tri(a,b,c,p->sm,0,mat);
  }
 }
 int offsets[]={1,-1,W,-W,3,-3,-3*W,3*W,4+4*W,-4+4*W,4-4*W,-4-4*W};
 for(int y=0;y<W;y++)for(int x=0;x<W;x++){
  int j=y*W+x;byte *o=out+4*j;
  float d=depth[j],wx=(x+.5f-W*.5f)/rate,wy=(y+.5f-heel)/rate;
  if(d<-30){
   if(wy>-.6f&&wy<1.23f&&wx>-1.32f){
    V a=lamp((V){wx,wy/sy,0});float k=cast(a,.015f);
    o[0]=3;o[1]=8;o[2]=16;o[3]=(byte)(k*112*sat((1.23f-wy)*2.2f)*sat((wy+.6f)*6)*sat((wx+1.32f)*4));
   }else *(uint*)o=0;
   continue;
  }
  V w={wx,wy*sy+d*cy,d*sy-wy*cy},n=normalize(g[j].n);
  float nv=dot(n,eye);if(nv<0){nv=-nv;n=mul(n,-1);}
  float occ=0,edge=0;
  if(j>5*W&&j<W*(W-5)){
   for(int i=0;i<12;i++){
    float z=depth[j+offsets[i]]-d;
    if(z>(i<4?.037f:i<8?.091f:.145f))occ+=.047f;
    if(i<4&&z<-.071f)edge+=.11f;
   }
  }
  byte *p=(byte*)&g[j].albedo;
  int metal=p[3]==1;
  float shade=1-.83f*cast(lamp(w),.06f);
  float graze=pow4(1-nv);
  float occlusion=(1-occ)*(.53f+.47f*sat(w.z*1.4f));
  float sunlit=max(dot(n,sun),0)*shade,h=max(0,dot(n,half)),rim=max(0,dot(n,back));
  uint hash=(uint)((w.x+6)*131)*971857u^(uint)((w.y+5)*128)*185387u^(uint)((w.z+1)*117)*614791u;
  hash=(hash^(hash>>13))*781017u;
  float grain=((hash%151)*.00666f-.5f);
  float gloss=metal?1.0f:.14f;
  float sky=1-__builtin_fabsf(2*nv*n.z-sy-.09f);
  float shine=(pow4(sat(sky))*19+power(sat(sky))*104+edge*64)*gloss;
  float spec=(power(h)*186+sparkle(h)*48)*shade*gloss;
  float frost=(sparkle(rim)*64+pow4(rim)*18+graze*(32+gloss*72))*(.53f+.55f*max(n.z,0));
  float glint=fire*(max(0,dot(warm,n))*.87f+power(max(0,dot(fireHalf,n)))*gloss*1.3f);
  float rough=1+grain*(metal?.32f:.186f);
  float env=.5f+.195f*n.z;
  if(metal)env*=.7f+.28f*sat(sky)+.16f*sat(n.z);
  float apply=occlusion*rough*cover;
  float high=(shine*.88f+spec)*rough;
  V rgb;
  rgb.x=(p[0]*(env*.84f+sunlit*.87f)+high*.82f+frost*.41f+glint*177)*apply+5;
  rgb.y=(p[1]*(env+.75f*sunlit)+high*.96f+frost*.81f+glint*74)*apply+7;
  rgb.z=(p[2]*(env*1.12f+.69f*sunlit)+high+frost+glint*17)*apply+9;
  if(p[3]==2)rgb=(V){p[0]*1.33f,p[1]*1.38f,p[2]*1.37f};
  o[0]=encode(fin(rgb.x+flash*73));o[1]=encode(fin(rgb.y+flash*53));o[2]=encode(fin(rgb.z+flash*39));o[3]=255;
 }
}


// Resolve four geometry samples per pixel in premultiplied space. This keeps
// the thin edges of horns and weapons clean against the darkest rocks.
API(resolve) void resolve(){
 int n=W/2;
 for(int y=0;y<n;y++)for(int x=0;x<n;x++){
  byte *a=out+8*(y*W+x),*b=a+4,*c=a+4*W,*d=c+4,*dst=out+4*(y*n+x);
  uint u=a[3],v=b[3],s=c[3],t=d[3],alpha=u+v+s+t;
  if(!alpha){*(uint*)dst=0;continue;}
  for(int i=0;i<3;i++)dst[i]=(u*a[i]+v*b[i]+s*c[i]+t*d[i]+alpha/2)/alpha;
  dst[3]=(alpha+2)>>2;
 }
}
