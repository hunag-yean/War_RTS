import {createCanvas,Path2D,loadImage} from '@napi-rs/canvas';
import {createHash} from 'node:crypto';
import assert from 'node:assert/strict';
import {art,paintArtIcon} from './dist/atlas.js';
import {UNIT,nameOf,trees} from './dist/map.js';
import {paintActor,paintedActor,drawHeight} from './dist/animation.js';
import {patrolGallery,patrolPose} from './dist/patrol.js';
import {corpsSizes} from './dist/retinue.js';
import {motion} from './dist/motion.js';
import {keyframe} from './dist/foundry.js';
globalThis.Path2D=Path2D;
globalThis.document={createElement:()=>createCanvas(1,1)};
Object.assign(art,{paintedUnits:true,ready:true,patrol:await loadImage('dist/art/patrol.webp'),sentinel:await loadImage('dist/art/sentinel.webp')});
const cv=createCanvas(180,156),c=cv.getContext('2d');
c.translate(90,116);
const book=createCanvas(1000,540),icon=createCanvas(144,144);
icon.classList={add(){}};
const seen=new Set();
let count=0,total=0;
for(const orc of [false,true]){
 const army=Object.keys(trees[+orc]).filter(k=>UNIT[k]||k==='elite');
 assert.equal(army.length,11);
 for(const slot of army){
  const type=slot==='elite'?(orc?'cyclops':'rider'):slot;
  const u={type,orc,elite:slot==='elite',heading:1,wait:0,path:[],id:1,stride:1};
  assert(paintedActor(u)&&drawHeight(u)>26);
  assert(paintArtIcon(icon,slot,orc));
  for(const a of [0,1,2])patrolGallery(book.getContext('2d'),art,u,730,a,nameOf(u));
  total++;
  if(!corpsSizes[type])continue;
  const draw=pose=>{
   c.clearRect(-90,-116,180,156);
   assert(paintActor(c,u,0,pose));
   const px=cv.data();let solid=0;
   for(let i=3;i<px.length;i+=4)if(px[i]>160)solid++;
   assert(solid>44,[type,pose,u.heading,solid].join('/'));
   return createHash('sha256').update(px).digest('base64')
  };
  const dir=new Set();
  for(let h=0;h<8;h++){
   u.heading=h;
   const poses=Array.from({length:28},(_,n)=>draw(n));
   dir.add(poses[0]);count+=poses.length;
   assert.notEqual(poses[14],poses[15],type+' contact');
   assert.notEqual(poses[27],poses[0],type+' recovery');
   assert(new Set(poses.slice(1,9)).size>=4,type+' gait');
   if(type==='tanker'){u.carry=40;assert.notEqual(draw(0),poses[0]);u.carry=0}
   if(type==='catapult'){u.empty=true;assert.notEqual(draw(0),poses[0]);u.empty=false}
  }
  assert.equal(dir.size,8,type+' directions');
  u.heading=1;seen.add(draw(0));
  const frame=()=>{const m=motion(u,2);return patrolPose(u,2,m,keyframe(u,2,m))};
  u.wind={duration:.2,left:.02};assert.equal(frame(),14);u.wind=null;u.swing=.28;assert.equal(frame(),15);
  u.swing=0;u.stun=2.1;assert.equal(frame(),20)
 }
}
assert.equal(total,22);assert.equal(seen.size,16);
art.paintedUnits=false;
for(const type of Object.keys(UNIT))assert(!paintedActor({type}));
console.log('V24.2: '+total+' costumes, '+count+' new poses, headings, motion timing, gallery, icons and comparison passed');
