import assert from 'node:assert/strict';
import {Game} from './dist/engine.js';
import {postAtFord} from './dist/ford.js';
import {serialize,portable} from './dist/saves.js';
import {cells} from './dist/highland.js';
import {art,structureArt} from './dist/atlas.js';
import {toScreen,onGround,pitch} from './dist/depth.js';
import {drawHeight,paintActor} from './dist/animation.js';
import {loadImage,createCanvas} from '@napi-rs/canvas';
for(const key of ['musterD','nobles','aides','groves','walls','works','pass','ridge','ridgeAid','ridgeHero','ridgeSea','ridgeSky','faces','highland','citadel','ironfang','quarry','march']){
 const img=art[key]=await loadImage('dist/art/'+key+'.webp');
 for(const [x,y,w,h] of cells[key]||[])assert(x>=0&&y>=0&&x+w<=img.width&&y+h<=img.height&&h>120&&w>70)
}
for(const orc of [true,false])for(const type of ['stable','workshop','shrine','aerie','dock','refinery','gold','rig']){
 assert.equal(structureArt({type,orc})[0],art.works)
}
const c=createCanvas(140,140).getContext('2d');c.translate(70,100);
for(const orc of [true,false])for(const type of ['hall','age2','age3','farm','barracks','tower','mill','forge']){
 const o={orc,type};assert.equal(structureArt(o)[0],art.walls);assert.equal(structureArt(o,true,true,false)[0],orc?art.ironfang:art.citadel)
}
let count=0;
for(const iso of [true,false]){
 art.relief=iso;
 for(const grid of [false,true])for(const scale of [.4,1.5,2.4]){
  const v={x:14.14,y:6.15,scale,grid};
  assert.equal(pitch(v)<1,iso&&!grid);
  for(const p of [{x:23.1,y:17.3},{x:67.4,y:49.5}]){
   const s=toScreen(v,p),q=onGround(v,s.x,s.y);
   assert(Math.abs(p.x-q.x)+Math.abs(p.y-q.y)<1e-8)
  }
 }
 for(const id of ['cyclopsR','worker','workerR','guard','spearR','rider','raiderR','ranger','cleric','shamanR','hero','heroR','flier','flierR','warship','warshipR','catapult','catapultR','tanker','tankerR']){
 for(let i=0;i<8;i++)for(let f=0;f<8;f++){
  count++;const u={type:id.replace('R',''),heading:i,orc:id.endsWith('R')};
  c.clearRect(-70,-100,140,140);assert(paintActor(c,u,f));
  assert(c.getImageData(0,0,140,140).data.some((x,i)=>i%4===3&&x>128))
 }
}
}
art.relief=true;
assert(drawHeight({type:'cyclops'})>1.8*drawHeight({type:'guard'}));
const advance=(g,t)=>{for(let i=0;i<30*t&&!g.end;i++)g.step(1/30)};
let runs=0;
for(const large of [false,true])for(const red of [false,true])for(const difficulty of ['easy','normal','hard']){
 const g=new Game(difficulty,undefined,undefined,red,true,'valley',false,large,true),squad=postAtFord(g);
 assert.equal(squad.length,9);assert.throws(()=>postAtFord(g));
 for(const u of g.units)assert(!g.nav(u.type).blocked(u.x,u.y),[u.type,u.x,u.y].join('/'));
 assert(g.population(0)<=g.capacity(0)&&g.population(1)<=g.capacity(1));
 const edge=g.cell(g.dx+32.5,g.dy+13.5);
 assert.equal(g.fog[0][edge],2);
 advance(g,3);
 assert(squad.every(u=>u.hp===u.maxHp&&u.order==='idle'));
 assert(g.units.filter(u=>u.team&&u.type!=='worker').every(u=>u.hp===u.maxHp),'no free opening shot');
 const snap=serialize(g,{groups:{},center:{x:g.dx+24.5,y:g.dy+13.5},selection:squad.map(u=>u.id),speed:1,zoom:2.4},1);
 const copy=portable(snap).game;
 assert(copy.atFord);
 advance(g,2);advance(copy,2);
 assert.equal(serialize(g,{},1)===serialize(copy,{},1),true,'resume');
 g.formation(squad,{x:g.dx+29.5,y:g.dy+13.5},true);
 advance(g,10);assert(g.units.some(u=>u.hp<u.maxHp)||g.record.some(r=>r.kills>0),'bridge contact');
 copy.ai=()=>{};advance(copy,26);
 assert(copy.fog[0][edge]<2,'scout sight expires');
 runs++
}
console.log(runs+' ford starts, movement, contact, visibility, save/resume and '+count+' sprite renders OK');
