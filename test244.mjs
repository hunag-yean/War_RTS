import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {createCanvas,loadImage} from '@napi-rs/canvas';
import {art,paintArtIcon} from './dist/atlas.js';
import {UNIT,trees,nameOf} from './dist/map.js';
import {paintActor} from './dist/animation.js';
import {patrolGallery,patrolPose} from './dist/patrol.js';
import {companyFrames,companySheets} from './dist/companyFrames.js';
import {companyPose} from './dist/company.js';
import {motion} from './dist/motion.js';
import {keyframe} from './dist/foundry.js';

const canvas=createCanvas(160,150),c=canvas.getContext('2d');
const gallery=createCanvas(1000,540),icon=createCanvas(144,144);icon.classList={add(){}};
for(const name of ['silverGuard','patrol','sentinel',...companySheets])art[name]=await loadImage('dist/art/'+name+'.webp');
Object.assign(art,{ready:true,company:true,regalia:true,paintedUnits:true,forge:true});
const seen=new Set(),cells=new Set(),portraits=new Set();
const hash=cv=>createHash('sha256').update(cv.data()).digest('hex');
function render(u,n){
 const p=companyPose(u,n);
 if(u.type!=='guard'){
  assert(p&&art[p.sheet]);cells.add([p.sheet,p.row,p.col].join('.'));
  assert(p.x>=0&&p.y>=0&&p.x+p.w<=art[p.sheet].width&&p.y+p.h<=art[p.sheet].height);
  assert(p.dx>=-79&&p.dx+p.w*p.k<=79&&p.dy>=-113&&p.dy+p.h*p.k<=35)
 }
 c.clearRect(0,0,160,150);c.save();c.translate(80,114);
 assert(paintActor(c,u,0,n));c.restore();
 assert(canvas.data().some((x,i)=>i%4===3&&x>202));
 return hash(canvas)
}
for(const orc of [false,true])for(const slot of Object.keys(trees[+orc]).filter(k=>UNIT[k]||k==='elite')){
 const type=slot==='elite'?(orc?'cyclops':'rider'):slot;
 const u={type,orc,elite:slot==='elite',heading:1,path:[],wait:0,stride:0};
 assert(paintArtIcon(icon,slot,orc));portraits.add(hash(icon));
 seen.add(render(u,0));
 const directions=new Set();
 for(let h=0;h<8;h++){
  u.heading=h;
  const frames=Array.from({length:28},(_,n)=>render(u,n));
  directions.add(frames[0]);
  assert.notEqual(frames[0],frames[27]);
  if(type!=='tanker')assert.notEqual(frames[14],frames[15],slot+' release');
  if(type==='tanker')assert.notEqual(frames[0],render({...u,carry:40},0));
  if(type==='worker'){
   for(const n of [1,5])assert.notEqual(render({...u,carry:32,carryType:'gold'},n),render({...u,carry:32,carryType:'wood'},n));
   for(const n of [13,15])assert.notEqual(render({...u,order:'build'},n),frames[n])
  }
 }
 assert.equal(directions.size,8);
 const pose=()=>{const m=motion(u,1);return patrolPose(u,1,m,keyframe(u,1,m))};
 u.wind={duration:.13,left:.01};assert.equal(pose(),14);
 u.wind=null;u.swing=.28;assert.equal(pose(),15);
 for(const action of [0,1,2,3])patrolGallery(gallery.getContext('2d'),art,u,action===3?840:500,action,nameOf(u))
}
assert.equal(seen.size,22);assert.equal(portraits.size,22);
assert.equal(companySheets.length,20);
assert.equal(cells.size,Object.values(companyFrames).flat(2).length);
console.log('V24.4 OK: 22 costumes, 22 portraits, 8 headings, all '+cells.size+' new atlas cells, release timing, work, hauling and falls.');
