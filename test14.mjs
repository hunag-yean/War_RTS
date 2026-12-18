import assert from 'node:assert/strict';
import {createCanvas,loadImage} from '@napi-rs/canvas';
import {Game} from './dist/engine.js';
import {postAtFord} from './dist/ford.js';
import {serialize,portable} from './dist/saves.js';
import {art} from './dist/atlas.js';
import {drawHeight} from './dist/animation.js';
import './dist/realm.min.js';
await MoonGate.init();
assert.equal(MoonGate.count,12);
assert.match(MoonGate.engine,/Babylon.js/);
globalThis.document={createElement:()=>createCanvas(1,1)};
const cv=createCanvas(440,440),c=cv.getContext('2d');
c.translate(220,305);
let n=0;
for(const orc of [true,false]){
 const g=new Game('normal',undefined,undefined,orc,true,'valley',false,true,true);
 const squad=postAtFord(g);
 const snap=serialize(g,{groups:{},center:{x:51,y:30},selection:squad.map(o=>o.id),speed:1,zoom:3.6},1);
 const clone=portable(snap).game;
 assert.deepEqual(clone.water.solid,g.water.solid);
 for(const b of g.buildings.filter(o=>o.type==='dock'))for(let i=b.gx;i<b.gx+b.w;i++)for(let j=b.gy;j<b.gy+b.h;j++)assert.equal(g.map[j][i]==='water',false);
 for(const r of g.resources.filter(o=>o.type==='oil'))assert.equal(g.map[r.gy][r.gx],'water');
 for(const type of orc?['worker','hero','raider','spear','shaman','cyclops']:['worker','hero','guard','ranger','cleric','rider']){
  const u={type,orc,id:100+n};assert.ok(MoonGate.has(u));
  const draw=(yaw,pitch,pose)=>{
   c.clearRect(-220,-305,440,440);
   assert(MoonGate.draw(c,u,0,180,{yaw,pitch,pose}));
   const data=c.getImageData(0,0,440,440).data;
   assert(data.reduce((v,p,i)=>v+(i%4===3&&p>175),0)>1500);
   return cv.data().toString('base64')
  };
  const base=draw(.4,26,[0,1,0]);
  assert.notEqual(draw(.4,26,[0,1,.57])===base,true);
  assert.notEqual(draw(2.17,26,[0,1,0])===base,true);
  assert.notEqual(draw(.4,52,[0,1,0])===base,true);
  assert(draw(.4,26,[0,1,0])===base);
  n++
 }
}
Object.assign(art,{realm:true,forge:true});
for(let i=0;i<12;i++)art['forge'+i]=true;
assert(drawHeight({type:'cyclops',orc:true})>1.8*drawHeight({type:'guard'}));
assert(!MoonGate.has({type:'flier'}));
console.log('Babylon.js + WebAssembly OK. '+n+' rigs, 60 views, pose blending, camera, restored navigation, size and zoom.');


const warm=JSON.parse((await import('node:fs')).readFileSync('studio/sentinel/warm.json','utf8'));
for(let j=0;j<3;j++)art['legion'+j]=await loadImage('dist/art/legion'+j+'.webp');
MoonGate.beginFrame(art,0);
for(const [key,[size,slots]] of Object.entries(warm)){
 assert.equal(slots.length,192);
 for(const [pg,x,y,w,h,l,t] of slots){
  const p=art['legion'+pg];
  assert(x>=0&&y>=0&&x+w<=p.width&&y+h<=p.height&&l+w<=size&&t+h<=size);
 }
 const u={type:key.replace('R',''),orc:key.endsWith('R'),id:20,fast:true,heading:2,journey:{moving:true,stride:.68},heat:{warm:.18,side:.35}};
 c.clearRect(-220,-305,440,440);
 assert(MoonGate.draw(c,u,1,125));
 assert(cv.data().some((p,i)=>i%4===3&&p>128))
}
console.log('2304 cached frames in bounds, 12 render-budget fallbacks OK.');
