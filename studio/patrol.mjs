import {brush} from '../dist/brush.js';
// Painted costumes for Kingdom Frontier. Drawn in ground-space points with a
// shared boot pivot. Paths, highlights and occlusion are baked into sprite cels.
import {createCanvas,Path2D} from '@napi-rs/canvas';
import {createHash} from 'node:crypto';
import {writeFileSync} from 'node:fs';
const S=3.25,W=100*S,H=88*S,X=48*S,Y=60*S;
const page=createCanvas(W,H),c=page.getContext('2d');
let boot,chest,arm,fist,blade,shield,bow,javelin,pack,quiver,head,local;
// Quarter-point steps allow small variations without blurring long stationary holds.
const round=x=>Math.round(x*4)/4;
function figure(role,d,frame,tool='pick'){
 const worker=role==='worker',guard=role==='guard',raider=role==='raider',archer=role==='ranger',spear=role==='spear';
 const step=frame>=1&&frame<=8?Math.sin((frame-1)*Math.PI/4):0;
 const lift=frame>=1&&frame<=8?Math.cos((frame-1)*Math.PI/4):0;
 const wind=frame>=9&&frame<=14?(frame-8)/6:0,hit=frame>=15&&frame<=19?[1,.98,.81,.55,.22][frame-15]:0;
 const hurt=frame===20,down=frame>=24?frame-23:0;
 const loaded=tool==='wood'||tool==='gold',back=d<2,profile=d===2;
 const fx=[0,.7,1,.7,0][d],fy=[-1,-.7,0,.7,1][d];
 const lean=round((hit*3-wind*2-(hurt?2:0))*fx);
 if(down>=3){
  const sink=down===4,level=sink?-2:-4;
  for(const side of [-1,1])boot(1,level,15+side*2,level+side*2,1,guard,true);
  local(-7,level,()=>chest(0,0,3,role,0),-1.52,.74,1);
  arm(-4,level,-1,level+4,guard,worker);
  fist(0,level+4,guard);
  head(-10,level-(sink?1:5),d,role,0);
  if(guard)local(6,level+3,()=>shield(0,0,d),.08,1,.48);
  return
 }
 const x=lean+round(step*.9*fy)-down,y=(worker?-19.5:archer?-21.5:-22)+
  (frame===22||frame===23?-1:round(1-Math.abs(lift))*(step?1:0))+
  (hurt||hit>.5||loaded?1:0)+[0,3,6,10,12][down];
 const sway=round(step+wind-hit);
 const hatY=y-(worker?6.5:guard||spear?6.8:7)+round(hit*1.6)+(hurt?1:0);
 const hx=x+round(fx*(1+hit*2-hurt))-down*2;
 const legs=[-1,1].map(s=>({
  s,lift:round(Math.max(0,lift*s*4)),spread:(profile?3:1.45)*s+s*step*4.6+hit*3*s
 }));
 for(const {s,lift,spread} of legs){
  boot(x+2*s,y+9,round((profile?0:s*3.8)+fx*spread)+down*2,
      round(fy*spread*.72-fx*s)-lift-1-down,profile||d===3||d===1?1:s,guard)
 }
 const satchel=()=>pack(x+(profile?-10:back?-5:-11),y+8,tool);
 if(loaded&&!back)satchel();
 const arrows=()=>quiver(x-(back?2:8),y-1);
 if(archer&&!back)arrows();
 const lead=round((archer?4:3)*hit),off=round(step*2);
 const reach=archer?round(12+(wind+hit)*3):round((raider||guard?10:9)+fx*lead);
 const aimY=y+round(4-wind*5-hit*3+fy*(wind+hit)*3)+off;
 const gx=x+reach+(archer?0:round(wind)+off);
 const heldY=archer?aimY:y+round(7-(raider?10:13)*wind+hit*2+fy*hit*3)-off;
 const weapon=()=>{
  const px=archer?gx:gx-(spear?round(wind*5):0),py=heldY-(spear?round(hit*6):0);
  arm(x+5,y,px,py,guard,worker);
  if(!loaded&&down<3){
   if(archer)bow(px,py,round(wind*7),step*.34+.55*(1-wind-hit),wind>0,d);
   else if(spear){
    if(!hit||hit<.3)javelin(px,py,Math.sin(.34+wind*1.15),-Math.cos(.34+wind*1.15))
   }else{
    const angle=.24+(guard?-.1:.04)+step*.13-wind*.46+hit*(1.44+.65*fy);
    blade(px,py,Math.sin(angle),-Math.cos(angle),role,tool)
   }
  }
  fist(px,py,guard)
 };
 const offhand=()=>{
  const ax=archer&&wind>0?gx-5-round(wind*7):x-(profile?-1:6)-off+round((wind+hit)*(guard?-2:5));
  const ay=archer&&wind>0?aimY:y+7+off-round((wind+hit)*3);
  arm(x-(profile?2:6),y+1,ax,ay,guard,worker);
  if(guard&&down<3)shield(ax-1,ay,d);
  else fist(ax,ay,guard)
 };
 if(d<=2)weapon();
 if(back)offhand();
 chest(x,y,d,role,step);
 if(back&&archer)arrows();
 if(back&&loaded)satchel();
 if(d>2)weapon();
 if(!back)offhand();
 head(hx,hatY,d,role,sway);

}
const packed=[],cache=new Map(),index=[];
function strip(row,role,orc,length,tool,offset=0){
 ({boot,chest,arm,fist,blade,shield,bow,javelin,pack,quiver,head,local}=brush(c,Path2D,orc,role==='spear'));
 for(let i=0;i<length;i++)for(let dir=0;dir<5;dir++){
  c.clearRect(0,0,W,H);c.save();c.translate(X,Y);c.scale(S,S);
  c.lineJoin='round';c.lineCap='round';
  figure(role,dir,i+offset,tool);c.restore();
  const frame=c.getImageData(0,0,W,H),a=frame.data;
  const hash=createHash('sha256').update(a).digest('hex');
  if(!cache.has(hash)){
   let l=W,t=H,r=0,b=0;
   for(let p=3;p<a.length;p+=4)if(a[p]){
    const x=(p>>2)%W,y=Math.floor((p>>2)/W);
    l=Math.min(l,x);t=Math.min(t,y);r=Math.max(r,x);b=Math.max(b,y)
   }
   if(!l||!t||r>=W-1||b>=H-1)throw Error([role,dir,i,tool,l,t,r,b].join(' '));
   const rect=[0,0,r-l+1,b-t+1,l-X,t-Y];
   cache.set(hash,rect);
   packed.push({rect,clip:c.getImageData(l,t,rect[2],rect[3])})
  }
  index[row*25+i*5+dir]=cache.get(hash)
 }
}
for(const [i,role] of ['worker','guard','ranger','worker','raider','spear'].entries())strip(6*i,role,i>=3,28);
for(const r of [0,1]){
 strip(36+6*r,'worker',!!r,12,'axe',8);
 strip(39+6*r,'worker',!!r,12,'hammer',8);
 strip(48+4*r,'worker',!!r,9,'gold');
 strip(50+4*r,'worker',!!r,9,'wood')
}
packed.sort((a,b)=>b.rect[3]-a.rect[3]);
const width=4096;
let x=2,y=2,h=0;
for(const {rect} of packed){
 if(x+rect[2]+2>width){x=2;y+=h+4;h=0}
 rect[0]=x;rect[1]=y;x+=rect[2]+4;h=Math.max(h,rect[3])
}
console.log(packed.length,width,y+h+2);
const atlas=createCanvas(width,y+h+2),ctx=atlas.getContext('2d');
for(const {rect,clip} of packed)ctx.putImageData(clip,rect[0],rect[1]);
writeFileSync('dist/art/patrol.webp',atlas.toBuffer('image/webp',90));
writeFileSync('dist/patrolFrames.js','// Generated by studio/patrol.mjs\nexport const patrolFrames='+JSON.stringify(index)+';\nexport const patrolScale='+S+';\n');
