// Reproducible offline orthographic sprite baker. Game clients only blit the atlas.
// Object coordinates: X to the right of the screen in front view, Y forward, Z up.
const {createCanvas}=require('@napi-rs/canvas'),fs=require('node:fs');
const {sin,cos,PI,sqrt,min,max,round,floor,abs}=Math;
const plus=(a,b)=>[a[0]+b[0],a[1]+b[1],a[2]+b[2]],mul=(a,k)=>[a[0]*k,a[1]*k,a[2]*k],sub=(a,b)=>plus(a,mul(b,-1)),unit=a=>mul(a,1/(Math.hypot(...a)||1));
const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]],mix=(a,b,k)=>plus(a,mul(sub(b,a),k));
const ink=0x211827,leather=0x86452a,oak=0xb56329,maple=0xd58338,iron=0x5c6075,silver=0xb0c4e1,gold=0xffb339,bone=0xffe3a6,white=0xf9f6dc,skin=0xf5a558,green=0x80ae33,blue=0x2364f6,scarlet=0xe72a22;
const steel=new Set([iron,silver,gold]);
let faces=[],team,red,shade,flesh,stage,phase,wind,hit,back,zbase,wave;
function tri(a,b,c,col,n1,n2,n3){
 if(!n1)n1=n2=n3=unit(cross(sub(b,a),sub(c,a)));
 faces.push([a,b,c,col,n1,n2,n3])
}
function quad(a,b,c,d,col){tri(a,b,c,col);tri(c,d,a,col)}
function ell(c,x,y,z,col,n=12){
 const steps=n/2;
 let prev;
 for(let j=0;j<=steps;j++){
  const h=PI*(j/steps-.5),ring=[];
  for(let i=0;i<n;i++){
   const p=i*2*PI/n,a=cos(h)*cos(p),b=cos(h)*sin(p),d=sin(h);
   ring.push([plus(c,[x*a,y*b,z*d]),unit([a/x,b/y,d/z])])
  }
  if(prev)for(let i=0;i<n;i++){
   const k=(i+1)%n,[a,na]=prev[i],[b,nb]=prev[k],[q,nq]=ring[k],[d,nd]=ring[i];
   if(j>1)tri(a,b,q,col,na,nb,nq);if(j<steps)tri(q,d,a,col,nq,nd,na)
  }
  prev=ring
 }
}
function ball(c,r,col){ell(c,r,r,r,col,8)}
function rod(a,b,r,col,s=r,n=9){
 const up=unit(sub(b,a)),x=unit(cross(up,abs(up[2])>.95?[1,0,0]:[0,0,1])),y=cross(up,x);
 let ap,bp;
 for(let i=0;i<=n;i++){
  const az=i*2*PI/n,v=plus(mul(x,cos(az)),mul(y,sin(az))),p=plus(a,mul(v,r)),q=plus(b,mul(v,s));
  if(i){tri(a,p,ap,col);if(s)tri(b,bp,q,col);tri(ap,p,bp,col);if(s)tri(p,q,bp,col)}
  ap=p;bp=q
 }
}
function box(c,w,l,h,col){
 const p=(a,b,z)=>plus(c,[w*a/2,l*b/2,h*z/2]);
 for(const q of [-1,1]){
  quad(p(q,-1,-1),p(q,q*q,-1),p(q,1,1),p(q,-1,1),col);
  quad(p(-1,q,-1),p(1,q,-1),p(1,q,1),p(-1,q,1),col);
  quad(p(-1,-1,q),p(-1,1,q),p(1,1,q),p(1,-1,q),col)
 }
}
function band(a,b,r,col,t=.65,len=.14){rod(mix(a,b,t),mix(a,b,t+len),r,col)}
function shaft(a,b,r,col){rod(a,b,r,col);ball(a,r,col);ball(b,r,col)}
function banner(base,len=10){
 const top=plus(base,[0,0,len]);rod(base,top,.49,oak);ball(top,.8,gold);
 for(let i=0;i<6;i++){
  const p=j=>plus(top,[sin(j+wave)*1.55,-j*1.8,-1+.46*cos(j+wave)]);
  const a=p(i),b=p(i+1);quad(a,b,plus(b,[0,0,-4+i*.48]),plus(a,[0,0,-4.5+i*.48]),i===0?gold:team)
 }
}
// Depth-buffered Gouraud rasterizer with cel ramps, metallic highlights, edge ink and contact shade.
const S=96,ss=2,N=S*ss;
let depth=new Float32Array(N*N),color=new Uint32Array(N*N),ids=new Uint32Array(N*N);
function rasterize(ctx,left,top,angle,scale){
 const cs=cos(angle),sn=sin(angle),el=.47,up=sqrt(1-el*el);
 const project=p=>[p[0]*cs-p[1]*sn,(p[0]*sn+p[1]*cs)*el-p[2]*up,(p[0]*sn+p[1]*cs)*up+p[2]*el];
 const zoom=scale*ss,cache=new Map();
 function projectCached(p){
  if(cache.has(p))return cache.get(p);
  const [x,y,d]=project(p),pt=[x*zoom+48*ss,y*zoom+66*ss,d];
  cache.set(p,pt);return pt
 }
 function light(n,h){
  let [x,y,d]=project(n);
  if(d<-.000001){x=-x;y=-y;d=-d}
  const lambert=-.48*x-.78*y+.38*d,L=-.28*x-.5*y+.82*d;
  return (.43+.68*max(0,lambert)+.11*lambert)+(h?.88:.25)*max(0,L)**(h?12:17)
 }
 depth.fill(-1000);color.fill(0);
 for(const [a,b,c,clr,na,nb,nc] of faces){
  const [ax,ay,az]=projectCached(a),[bx,by,bz]=projectCached(b),[cx,cy,cz]=projectCached(c);
  const x1=bx-ax,x2=cx-ax,y1=by-ay,y2=cy-ay,det=x1*y2-x2*y1;
  if(abs(det)<.00001)continue;
  const xl=max(0,Math.ceil(min(ax,bx,cx))),xr=min(N-1,floor(max(ax,bx,cx))),yl=max(0,Math.ceil(min(ay,by,cy))),yr=min(N-1,floor(max(ay,by,cy)));
  const metal=steel.has(clr),la=light(na,metal),lb=na===nb?la:light(nb,metal),lc=na===nc?la:light(nc,metal);
  for(let y=yl;y<=yr;y++)for(let x=xl;x<=xr;x++){
   const u=((x-ax)*y2-(y-ay)*x2)/det,v=((y-ay)*x1-(x-ax)*y1)/det;
   if(u<-.0001||v<-.0001||u+v>1.0001)continue;
   const i=y*N+x,z=az+(bz-az)*u+(cz-az)*v;if(depth[i]>z)continue;
   depth[i]=z;ids[i]=clr;
   const shade=round((la+(lb-la)*u+(lc-la)*v)*8)/8;
   const spec=max(0,shade-1)*95;
   const r=min(255,(clr>>16)*shade+spec),g=min(255,(clr>>8&255)*shade+spec),b=min(255,(clr&255)*(shade*.9+.1)+spec);
   color[i]=(r<<16)|(g<<8)|b
  }
 }
 const img=ctx.createImageData(S,S),data=img.data,nei=[-1,1,N,-N];
 for(let y=0;y<S;y++)for(let x=0;x<S;x++){
  let r=0,g=0,b=0,n=0;
  for(let dy=0;dy<ss;dy++)for(let dx=0;dx<ss;dx++){
   const i=(y*ss+dy)*N+x*ss+dx,d=depth[i];
   if(d===-1000){
    if(!nei.some(j=>depth[i+2*j]>-1000))continue;
    n++;r+=27;g+=17;b+=22;continue
   }
   let k=1;
   for(const j of nei){
    const diff=depth[i+j*2]-d;
    if(diff>3.8)k*=.62;else if(diff>1.85&&ids[i]!==ids[i+2*j])k*=.82;
    if(diff<-900)k*=.72;
   }
   n++;const col=color[i];r+=(col>>16)*k;g+=(col>>8&255)*k;b+=(col&255)*k
  }
  if(n){
   const i=(x+y*S)*4;data[i]=r/n;data[i+1]=g/n;data[i+2]=b/n;data[i+3]=255*n/(ss*ss);
   if(x*y===0||x===S-1||y===S-1)throw Error('Frame clipped '+[left,top,angle,x,y,scale,depth[0],depth[2],depth[2*N]])
  }
 }
 for(let i=0;i<S;i++)baked.data.set(data.subarray(i*S*4,(i+1)*S*4),((top+i)*40*S+left)*4);
 return img
}
const sides=[-1,1];
function horse(){
 ell([0,0,12],6,12,6.2,0x95502d);
 ell([0,-8,12],5.9,6.2,6,oak);
 ell([0,0,14],6.8,8.5,4.8,team);
 for(const s of sides){
  for(const front of sides){
   const step=phase*front*s;
   const a=[s*3.2,front*7,11],knee=[s*3.4,7*front+step*3,6+abs(step)],hoof=[s*3.75,front*8+step*4,1+max(0,step)*2.5];
   shaft(a,knee,2,leather);rod(knee,hoof,1.65,oak,1.3);
   ell(hoof,1.75,2.2,1.4,ink,8);band(knee,hoof,1.7,bone,.56,.22)
  }
  box([s*6.4,-1,12],.7,10,8,team);box([s*6.6,-1,8],1.05,10,1.3,gold);
  ball([s*6.9,-1,12],1.3,gold)
 }
 const head=[0,13,21+phase];
 shaft([0,8,13],head,4.2,oak);shaft([0,6,14],[0,10,23+phase],2.2,ink);
 ell(head,4.3,5,4.6,oak);ell(plus(head,[0,4.3,-2]),3.6,4,3.2,leather);
 for(const s of sides){
  rod(plus(head,[s*2,0,3]),plus(head,[s*2.6,-.6,7]),1.6,leather,0);
  ball(plus(head,[s*3.5,2.4,.8]),.95,ink);rod(plus(head,[s*4,3,0]),[s*5,0,21],.42,leather)
 }
 band(head,plus(head,[0,8,-4]),4.2,team,.45,.16);
 shaft([0,-11,14],[phase*2,-17,6],2.4,ink);
}
function person(type,elite){
 const giant=type==='cyclops',knight=type==='rider',hero=type==='hero',mage=['cleric','shaman'].includes(type);
 const plate=type==='guard'||knight||hero&&!red;
 const archer=type==='ranger',spear=type==='spear',worker=type==='worker',rogue=archer||spear;
 const cloth=mage&&!red?white:worker&&!red?bone:plate?silver:red?leather:team;
 if(knight)horse();
 const z=knight?11:0,lean=hit*3-wind*1.55+back,sz=giant?1.27:1;
 const p=(x,y,h)=>[x*sz,y*sz+lean*max(0,(h-9)/23),z+h*(knight?.92:1)];
 const torso=p(0,0,17);
 if(!knight&&!mage)for(const s of sides){
  const f=s*phase;
  const knee=p(3.8*s,f*2+1,8+max(0,f)),foot=p(s*4,3.6*f+1,2+max(0,-f)*1.8);
  shaft(p(s*3,0,13),knee,2.8,plate?iron:shade);
  rod(knee,foot,2.75,plate?silver:leather,2.2);band(knee,foot,2.91,plate?gold:oak,.14);
  ell(foot,2.95,4,2.1,plate?iron:0x512918,10)
 }
 if(knight)for(const s of sides){
  shaft(p(3*s,0,9),p(6*s,2,7),2.2,iron);shaft(p(6*s,2,7),p(7*s,3,1),2.45,silver);ell(p(7*s,4,1),2.5,3.2,1.8,iron)
 }
 if(mage){
  rod(p(0,0,1),p(0,0,15),8,cloth,4.1);rod(p(0,0,1),p(0,0,3),8.45,team,7.8);
  box(p(0,6.4,6),4.6,1.4,9,team);box(p(0,7.1,4),2,.5,3,gold)
 }
 if(hero||knight||archer||mage){
  for(let i=0;i<6;i++){
   const point=(x,v)=>p(x,-4-v*(knight?.52:.29)-sin(x*2.3)*.75,v===0?22:max(1,6+cos(x+wave)));
   const a=-8+i*2.7,b=a+2.7;quad(point(a,0),point(a,15),point(b,15),point(b,0),i%2?team:shade)
  }
 }
 ell(torso,7.05*sz,5.45*sz,7.6,giant?green:cloth);
 rod(p(0,0,10.5),p(0,0,15),6.4*sz,team,5.95*sz);
 rod(p(0,0,13.8),p(0,0,15.85),6.47*sz,leather,6.6*sz);
 box(p(0,6.51,14.75),3.7,.9,2.7,gold);
 if(plate||mage){
  box(p(0,5.3,19.85),4,1.15,7,team);ball(p(0,5.92,20),1.25,gold)
 }else{
  shaft(p(4.4,3,22.8),p(-4.5,3,14.8),1.18,leather);ball(p(0,5.36,18),1.45,gold)
 }
 const helm=type==='guard'||knight||hero,hood=archer||mage;
 const head=p(0,1,27.4),q=(x,y,h)=>plus(head,[x,y,h]);
 const size=giant?8.4:6.6;
 ell(head,size,6.18,6.82,hood?team:flesh);
 if(hood){
  ell(q(0,3.8,-.2),5.55,3.35,5.6,red?0x454023:ink);
  rod(q(0,-1,4),q(0,-8.7,3),5,team,.65)
 }
 if(helm||red&&!worker&&!mage&&!spear){
  const rgb=hero?gold:plate?silver:iron;
  ell(q(0,-1,3),size+.75,6.72,5.29,rgb);
  rod(q(0,-.48,1.2),q(0,-.48,2.75),size+1.05,hero||plate?gold:team,size+.85);
  if(plate)ell(q(0,4,-.2),5.84,2.91,4.1,ink);
  if(plate)for(const s of sides)ell(q(s*5.15,3,-1.3),1.3,2.1,3.9,silver);
  if(red||hero)for(const s of sides){
   rod(q(s*5,0,3),q(s*(size+2),1,5),2.33,bone,1.5);
   rod(q(s*(size+2),1,5),q(s*(size+2.8),2,9),1.7,white,0)
  }
  if(!red||giant){
   rod(q(0,0,6.7),q(0,-2,10),1.5,gold);
   shaft(q(0,-2,10),q(1,-7,9.8),2.1,team);rod(q(1,-7,10),q(wave,-11.2,6.7),2.1,team,0)
  }
 }else if(!hood){
  if(!red){
   ell(q(0,-1,3),7.1,6.58,4.3,0xd78022);
   for(const s of sides)ell(q(s*4.98,.5,.8),2.28,4.48,3.67,0xe99c29)
  }else{
   rod(q(0,-1,5),q(0,-5,10),2.72,team,.5);
   ell(q(0,0,3.2),7.25,6.1,2,team)
  }
 }
 if(red&&!giant)for(const s of sides)rod(q(s*5,.1,-1),q(11*s,-1,2.8),2.4,green,0);
 if(!plate&&!hood){
  ell(q(0,4.6,-3.3),red?5.35:3.7,3.4,3.7,red?green:leather);
  shaft(q(-3,7.5,-3.5),q(3,7.5,-3.5),.57,ink);
  if(red)for(const s of sides)rod(q(3.3*s,7,-4.1),q(4.4*s,8.47,-.6),1.13,bone,0)
 }
 if(giant){
  ell(q(0,7.9,1.42),5,2.35,4.57,ink);
  ell(q(0,9.25,1.55),4.48,2.2,3.86,0xfff4d9);
  ell(q(0,10.93,1.9),2.66,1.23,2.8,elite?0x2ee8ff:0xff9821);
  ell(q(0,11.8,2.04),1.38,.83,2.05,ink);
  ball(q(-.77,12.44,2.97),.74,white);
  for(const s of sides)rod(q(3.5*s,7.3,-4),q(5*s,9.5,-.52),1.2,bone,.08)
 }else for(const s of sides){
  ell(q(2.55*s,hood?6.98:6.16,0),1.35,.89,1.01,plate||hood?(red?0xffac37:0x75edff):ink,8);
  if(!plate&&!hood)shaft(q(1.1*s,6.8,.96),q(4*s,5.87,1.8),.61,red?ink:leather)
 }
 if(plate)rod(q(0,5.4,-4.6),q(0,6,.5),2.22,silver,.93);
 if(hero&&!red)rod(q(0,5.4,-4),q(0,5.9,-8),3.27,bone,0);
 for(const s of sides){
  const weapon=s<0,arm=giant?3.5:2.54;
  const shoulder=p(s*7,0,21),hand=p(s*(archer?(weapon?2.7:4.6):9.1),weapon?4.1+hit*9-wind*3.2+phase*1.8:archer?11:5-phase*1.9,weapon?15+wind*10+hit*1.8+back*2:archer?19:16);
  const elbow=mix(shoulder,hand,.43);elbow[0]+=s*1.7;elbow[2]-=2;
  shaft(shoulder,elbow,arm,cloth);shaft(elbow,hand,arm,plate?iron:flesh);
  band(elbow,hand,arm+.33,plate||giant?gold:leather,.37,.31);ball(hand,arm+.12,plate?iron:flesh);
  if(!worker&&!rogue){
   ell(shoulder,arm+2.44,arm+1.7,arm+1.53,elite||hero?gold:team);
   ell(plus(shoulder,[0,0,1]),arm+2.24,arm+1.65,arm+1.3,elite?0x64dcff:plate?silver:red?iron:bone);
   if(red||elite)rod(plus(shoulder,[s*2,0,2.3]),plus(shoulder,[s*4,0,7]),1.76,bone,0)
  }
  if(!weapon){
   if(plate||type==='raider'){
    const at=(x,y,z)=>plus(hand,[x+1,y+2,z]);
    const rim=elite||hero||plate?gold:iron;
    rod(at(0,-1,0),at(0,1,0),6.55,rim,6.55,8);
    rod(at(0,.86,0),at(0,1.41,0),5.6,team,5.42,8);
    if(plate){box(at(0,1.68,0),1.65,.9,8.8,gold);box(at(0,1.71,1),7.33,.9,1.55,bone)}
    else ball(at(0,1.6,0),2.36,silver)
   }
   if(archer){
    const at=(y,z)=>plus(hand,[0,y,z]);for(const l of sides){shaft(at(0,0),at(-1,6*l),.82,maple);shaft(at(-1,6*l),at(-4,10*l),.72,gold);rod(at(-4,10*l),at(-6-wind*5,0),.23,bone)}
   }
   continue
  }
  const direction=unit([-.22,archer?1:(spear?.65:.33)+hit*1.7-wind*1.06,archer?0:1-hit*1.64]);
  const pt=(k,x=0,y=0)=>plus(plus(hand,mul(direction,k)),[x,y,0]);
  rod(pt(-4),pt(mage?17:archer?12:12),1.03,leather);
  if(plate||archer||spear){
   const n=spear?20:knight?19:16;
   if(plate){shaft(pt(3,-3),pt(3,3),1,gold);ball(pt(-4),1.47,gold)}
   if(spear)rod(pt(-10),pt(n-5),.77,maple);
   rod(pt(plate?3:spear?n-6:10),pt(n),plate?1.9:1.67,silver,.14,6);
   if(!archer)rod(pt(n-6),pt(n+2),1.46,white,0)
  }else if(mage){
   ball(pt(17),3.05,gold);ball(pt(18),2.66,red?0xff4822:0x40dfff);
   for(const sign of sides)rod(pt(14),pt(21,4*sign),1.18,gold,.15)
  }else if(giant){
   rod(pt(6),pt(16),3.15,elite?iron:oak,4.9,8);
   for(const k of [8,13,16])rod(pt(k-1),pt(k+.62),k===8?4.09:5.06,elite?0x67dbff:iron);
   for(const o of [-1,1])rod(pt(13,3*o),pt(13,7.4*o),1.5,bone,0)
  }else{
   const at=(d,w)=>plus(pt(d),[0,w*direction[2],-w*direction[1]]);
   shaft(at(9,-3),at(9,3),1.65,iron);
   for(const q of (worker?[1]:[-1,1])){
    rod(at(9,2*q),at(9,5.3*q),1.92,silver,4.1,6);
    rod(at(9,5.33*q),at(9,5.92*q),4.14,white,3.71,6)
   }
  }
 }
}
function ship(cargo){
 const prow=hit*1.7;
 for(let i=0;i<4;i++){
  const z=i*1.7;ell([0,0,z],8.8+i*.45,18+i*1.1,2.64,[leather,oak,shade,maple][i],16)
 }
 for(const s of sides){
  shaft([s*7,-14,7],[s*9.4,5,7],1.35,leather);
  shaft([s*9.4,5,7],[s*1.1,21,8],1.25,gold);
  for(const j of [-9,-3,4]){
   rod([s*7.6,j,5],[s*10,j,5],2.25,gold);rod([s*10,j,5],[s*10.3,j,5],1.84,team)
  }
  if(red)rod([s*4,15,7],[s*4.66,21,14],1.86,bone,0)
 }
 if(cargo)for(const s of [-1,1])for(const y of [5,11]){
  const a=[s*3.1,y,7],b=[s*3.1,y,13];rod(a,b,2.99,0x524443);band(a,b,3.1,gold,.1);band(a,b,3.1,gold,.77);rod(b,[b[0],b[1],13.4],2.43,leather)
 }
 else{
  box([0,9,9],10,10,4,iron);
  for(const s of [-1,1]){
   const a=[s*2.65,11,12],b=[s*2.65,20-prow,12];
   rod(a,b,2.3,iron);band(a,b,2.58,gold,.81);rod(b,[b[0],b[1]+.2,12],1.58,ink)
  }
 }
 const h=cargo?24:31;
 rod([0,-3,6],[0,-3,h+4],1.14,oak);banner([0,-3,h-2],10);
 const w=cargo?9:12;
 for(let i=0;i<8;i++)for(let j=0;j<6;j++){
  const point=(x,y)=>[(x/4-1)*w*(1-.12*y/6),-3+sin(y*PI/6)*(4+.75*wave)+.34*cos(x*2+wave),h-y*(cargo?1.82:2.68)+.4*sin(wave+x)];
  const badge=i===3||i===4||j===2&&i>=2&&i<=5;
  quad(point(i,j),point(i+1,j),point(i+1,j+1),point(i,j+1),badge&&!cargo?(red?gold:white):i%3===0?shade:team)
 }
 rod([-w-1,-3,h],[w+1,-3,h],.64,maple);
 box([0,-13,8],11,5,3.5,team);box([0,-14,10],11,2,1,gold)
}
function engine(){
 box([0,0,7],16,25,4,oak);
 for(const s of sides){
  box([s*6,0,9],3,26,3,leather);box([s*6,0,11],3,7,3,team);
  for(const j of [-7,7]){
   const a=[s*8,j,5],b=[s*11,j,5];rod(a,b,5.5,iron,5.5,12);rod(b,plus(b,[s*.2,0,0]),4.1,oak);
   for(let l=0;l<6;l++){const v=l*PI/3+wave*.62;rod(plus(b,[s*.23,0,0]),plus(b,[s*.24,cos(v)*4,sin(v)*4]),.64,leather)}
   ball(b,1.73,gold)
  }
  for(const j of [-10,10])shaft([s*6,j,11],[s*6,1,20],1.71,maple)
 }
 const b=[0,1,20],end=[0,-11-wind*4.8+hit*19,26-wind*8+hit*7];
 rod([-8,1,20],[8,1,20],2.2,iron);shaft(b,end,2,oak);ell(end,5.4,5.4,2.3,leather);
 if(!hit&&!back)ball(plus(end,[0,0,2.4]),4.73,iron);
 banner([6,-9,10],15)
}
function flier(){
 const hide=red?0xa3301f:0x96501d,head=red?team:white;
 ell([0,0,8],5.13,10.6,5.8,hide);
 rod([0,-6,8],[0,-20+phase,6],4,red?team:bone,red?1.44:2.5);
 if(red){
  rod([0,-20+phase,6],[4+phase*1.5,-28,11],1.56,team,.22);
  for(let i=-2;i>=-21;i-=3)rod([0,i,i<-12?8:11],[0,i-1.5,i<-12?11:15],1.3,gold,0)
 }
 shaft([0,6,9],[0,10+hit*2,13+wind*4-hit*3],3.45,head);
 ell([0,10+hit*2,14+wind*3-hit*3],4.82,5,4.55,head);
 rod([0,13,14+wind*3-hit*3],[0,19+hit,12+wind*4-hit*3],3.1,red?leather:gold,.55);
 for(const s of sides){
  ball([3*s,13.4+hit*2,14.9+wind*3-hit*3],1.03,ink);
  if(red)rod([s*3,9+hit*2,16+wind*4-hit*3],[s*5,4,21+wind*4-hit*3],1.28,bone,0);
  rod([s*3,3,6],[s*4,6,1],1.4,gold,.45);
  const elbow=[s*11.5,4,13+phase*6],tip=[s*(24-abs(phase)*4.8),1,11+phase*13];
  shaft([0,0,11],elbow,2.54,team);shaft(elbow,tip,1.6,hide);
  for(let i=0;i<8;i++){
   const t=i/7,a=t<.5?mix([s*2,0,10],elbow,t*2):mix(elbow,tip,(t-.5)*2);
   const b=plus(a,[s*(5+t*2),-13+5*t,-3+phase*4*t]);
   rod(a,b,3.5-t*1.5,red?i%2?shade:team:i>3?bone:team,0,7)
  }
 }
 ball([0,-2,13],4.29,team);rod([0,-4,13],[0,-5,18],1,gold)
}
const roster=['worker','workerR','guard','raiderR','ranger','spearR','rider','cyclopsR','riderE','cyclopsRE','hero','heroR','cleric','shamanR','catapult','catapultR','warship','warshipR','flier','flierR','tanker','tankerR'];
const atlas=createCanvas(40*S,40*S),out=atlas.getContext('2d');
const baked=out.createImageData(40*S,40*S),one=createCanvas(S,S),pen=one.getContext('2d');
const inspect=createCanvas(8*94,roster.length*74),v=inspect.getContext('2d');v.fillStyle='#546927';v.fillRect(0,0,inspect.width,inspect.height);
const zooms=[];
for(const [i,key] of roster.entries()){
 if(process.env.ONLY&&!process.env.ONLY.split(',').includes(key))continue;
 const type=key.replace(/[RE]/g,''),elite=key.includes('E');
 red=key.includes('R');team=red?scarlet:blue;shade=red?0xa91418:0x133990;flesh=red?green:skin;
 let scale=1.6;
 const anim=[];
 for(stage=0;stage<8;stage++){
  faces=[];phase=[0,1,.25,-1,-.25,0,.4,-.18][stage];wave=[.5,1,.15,-.9,-.32,.7,-.74,.4][stage];
  wind=+(stage===5);hit=+(stage===6);back=+(stage===7);
  if(type==='warship'||type==='tanker')ship(type==='tanker');else if(type==='catapult')engine();else if(type==='flier')flier();else person(type,elite);
  anim.push(faces);
  for(const f of faces)for(const [x,y,z] of f.slice(0,3)){
   const r=Math.hypot(x,y);
   scale=min(scale,45/r,63/max(.01,.884*z+.47*r),27/max(.01,.47*r-.883*z))
  }
 }
 zooms.push(+scale.toFixed(4));
 for(stage=0;stage<8;stage++){
  faces=anim[stage];
  for(let h=0;h<8;h++){
   const x=(i%5*8+h)*S,y=(floor(i/5)*8+stage)*S;
   const pic=rasterize(out,x,y,h*PI/4-PI/2,scale);
   if(stage===(h===0?6:h===4?5:0)){pen.putImageData(pic,0,0);v.drawImage(one,0,0,S,S,h*94+47-48/scale*1.51,i*74+57-66/scale*1.51,S/scale*1.51,S/scale*1.51)}
  }
 }
}
if(!process.env.ONLY){
 out.putImageData(baked,0,0);
 fs.writeFileSync('dist/art/march.webp',atlas.toBuffer('image/webp',94));
 fs.writeFileSync('dist/ranks.js','// Generated by studio/muster.cjs.\nexport const roster='+JSON.stringify(roster)+';\nexport const scales='+JSON.stringify(zooms)+';\n')
}
if(process.argv[2])fs.writeFileSync(process.argv[2],inspect.toBuffer('image/png'));
