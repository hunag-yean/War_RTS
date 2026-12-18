// Warm the game's 8 common azimuths with the real .kf3 geometry. Store only
// occupied pixels. The unit's on-screen size and world anchor stay identical.
import {createCanvas} from '@napi-rs/canvas';
import {writeFileSync,readFileSync} from 'node:fs';
import '../../dist/realm.min.js';
globalThis.document={createElement:()=>createCanvas(1,1)};
await MoonGate.init();
const keys=JSON.parse(readFileSync('studio/sentinel/rigs.json','utf8')).keys,atlas={};
const width=3584,rowMax=3370;
let page=0,x=0,y=0,h=0,sheet=createCanvas(width,3584),c=sheet.getContext('2d');
const save=()=>{
 const buf=createCanvas(width,y+h+2);buf.getContext('2d').drawImage(sheet,0,0);
 writeFileSync('dist/art/legion'+page+'.webp',buf.toBuffer('image/webp',92));
 console.log(page,y+h);page++;x=y=h=0;c.clearRect(0,0,width,3584)
};
for(const key of keys){
 const u={type:key.replace('R',''),orc:key.endsWith('R')},size=key==='cyclopsR'?268:key==='rider'?218:key.startsWith('worker')?124:158;
 const target=createCanvas(size,size),d=target.getContext('2d'),arr=[];
 atlas[key]=[size,arr];
 for(let a=0;a<24;a++)for(let j=0;j<8;j++){
  d.resetTransform();d.clearRect(0,0,size,size);
  d.translate(size*.5,size*.694444);
  MoonGate.draw(d,u,a,size*(u.type==='cyclops'?1.98:2.02)/4.57143,{quality:size,yaw:(j-2)*Math.PI/4,pitch:48,pose:[a,a,0]});
  const bytes=target.data();
  let l=size,t=size,r=0,b=0;
  for(let i=0,k=3;i<size;i++)for(let m=0;m<size;m++,k+=4)if(bytes[k]>4){
   if(m<l)l=m;if(m>r)r=m;if(i<t)t=i;if(i>b)b=i
  }
  if(r<=l||b<=t)throw Error('No pixels in '+key);
  const w=r-l+1,h0=b-t+1;
  if(x+w+3>width){y+=h+4;h=x=0}
  if(y+h0>rowMax)save();
  c.drawImage(target,l,t,w,h0,x+2,y+2,w,h0);
  arr.push([page,x+2,y+2,w,h0,l,t]);x+=w+4;h=Math.max(h,h0)
 }
 console.log(key)
}
save();
writeFileSync('studio/sentinel/warm.json',JSON.stringify(atlas)+'\n');

