import assert from 'node:assert/strict';
import {readFileSync as read} from 'node:fs';
import {createCanvas,loadImage} from '@napi-rs/canvas';
import {model,keyframe,drawShadow} from './dist/foundry.js';
import {paintActor,drawHeight} from './dist/animation.js';
import {motion} from './dist/motion.js';
import {art} from './dist/atlas.js';
import {forged} from './dist/forged.js';
import {Game} from './dist/engine.js';
import {postAtFord} from './dist/ford.js';
import {onGround,toScreen} from './dist/depth.js';
const files=read('dist/index.html','utf8');
assert(!files.includes('phaser'));assert(files.includes('pixi.min.js'));
Object.assign(art,{ready:true,forge:true,stoneD:false,grounding:await loadImage('dist/art/grounding.webp')});
const cv=createCanvas(288,288),c=cv.getContext('2d');
let count=0;
for(const [k,q] of Object.entries(forged)){
 const texture=art[q.key]=await loadImage('dist/art/'+q.key+'.webp');
 assert.equal(q.cuts.length,192);
 const u={id:3,type:k.replace('R',''),orc:k.endsWith('R'),x:4.5,y:5,path:[],stride:0};
 assert.equal(model(u),q);
 const height=drawHeight(u);assert(height>25);
 for(let pose=0;pose<24;pose++)for(u.heading=0;u.heading<8;u.heading++){
  const [x,y,w,h]=q.cuts[pose*8+u.heading];
  assert(x>0&&y>0&&x+w<texture.width&&y+h<texture.height&&w>22&&h>30);
  c.resetTransform();c.clearRect(0,0,288,288);
  assert(drawShadow(c,u,1,motion(u,1),height));
  c.translate(144,160);
  assert(paintActor(c,u,0,pose));
  assert(c.getImageData(104,100,80,60).data.some((v,i)=>i%4===3&&v>=220),k+' '+pose+' '+u.heading);
  count++;
 }
}
assert.equal(count,2304);
const unit={id:1,type:'cyclops',path:[],stride:0,wait:0,wind:{duration:7/30,left:7/30}};
for(let j=0;j<7;j++){
 unit.wind.left=(7-j)/30;
 const q=keyframe(unit,0,motion(unit,0));assert(q>=9&&q<=14);
}
unit.wind=null;unit.swing=.28;
assert.equal(keyframe(unit,1,motion(unit,1)),15);
unit.swing=0;unit.path=[5];
const walk=new Set();
for(let i=0;i<24;i++){unit.stride=i/12;walk.add(keyframe(unit,0,motion(unit,0)))}
assert.equal(walk.size,8);
for(const large of [false,true])for(const red of [false,true]){
 const g=new Game('normal',undefined,undefined,red,true,'valley',false,large,true);
 const squad=postAtFord(g);
 const v={x:g.dx+14,y:g.dy+5,scale:2.24};
 for(const u of squad){
  const p=toScreen(v,u);art.forge=false;
  const c=onGround(v,p.x,p.y);art.forge=true;
  assert(Math.hypot(u.x-c.x,u.y-c.y)<1e-5)
 }
 g.formation(squad,{x:g.dx+29.5,y:g.dy+13.5},true);
 let hits=0,walks=0;
 for(let i=0;i<360;i++){
  g.step(1/30);
  for(const u of g.units)if(model(u)){
   const pose=keyframe(u,g.t,motion(u,g.t));assert(Number.isInteger(pose)&&pose>=0&&pose<24);
   if(pose===15)hits++;
   if(pose>0&&pose<=8)walks++;
  }
 }
 assert(hits>0&&walks>0);
}
console.log('Pixi build, '+count+' atlas frames, strike timing, directional stride, 4 ford battles and F2 projection checks passed.');
