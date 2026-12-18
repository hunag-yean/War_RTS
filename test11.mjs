import assert from 'node:assert/strict';
import {Game,distance,stature} from './dist/engine.js';
import {serialize,restore,portable} from './dist/saves.js';
const tick=(g,n)=>{for(let i=0;i<n*30&&!g.end;i++)g.step(1/30)};
const failures=[];
function check(test,...detail){if(!test){failures.push(detail);console.error('FAIL',...detail)}}
function valid(g){
 for(const u of g.units)check(!g.nav(u.type).blocked(u.x,u.y),'spawn',g.board,g.chapter,g.large,g.isDrill,u.type,u.x,u.y);
 const occupied=new Set();
 for(const b of g.buildings){
  if(b.type==='hall')assert.equal(b.w*b.h,25);
  for(let x=b.gx;x<b.gx+b.w;x++)for(let y=b.gy;y<b.gy+b.h;y++){
   const n=g.cell(x,y);
   check(!occupied.has(n)&&g.solid[n]===1,'building',g.board,g.chapter,g.large,g.isDrill,b.type,x,y);occupied.add(n)
  }
 }
}
assert.equal(stature({type:'cyclops'}),62);assert.equal(stature({type:'cyclops',elite:true}),68);
for(const large of [false,true])for(const red of [true,false])for(const board of ['valley','delta','frost'])for(const drill of [false,true]){
 const g=new Game('normal',undefined,undefined,red,drill,board,false,large,true);valid(g);
 assert.equal(g.W*g.H,large?7072:1768);
 g.dispatch();tick(g,8);assert(g.searches>0&&g.corps.scans>0&&g.tactic);
 const snap=serialize(g,{groups:{},center:g.hall(0)&&{x:10,y:10},selection:[],speed:1,zoom:1},1);
 const copy=portable(snap).game;tick(g,4);tick(copy,4);
 check(serialize(g,{},1)===serialize(copy,{},1),'resume',board,red,drill,large)
}
console.log('24 openings complete');
for(const dir of [1,-1]){
 const g=new Game('easy',undefined,undefined,true,false,'valley',false,true,true);g.units=[];g.ai=()=>{};
 g.buildings=g.buildings.filter(o=>o.type==='hall');g.rebuild();
 const squad=Array.from({length:9},(_,i)=>g.addUnit(0,['raider','cyclops','spear'][i%3],(dir===1?41.5:56.5)+2*(i%3),28.5+2*Math.floor(i/3)));
 g.formation(squad,{x:dir===1?61.5:41.5,y:30.5});
 let min=100;const bridge=new Set();
 for(let i=0;i<1000;i++){
  g.step(1/30);
  for(const u of squad){
   assert(!g.blocked(u.x,u.y));
   if(g.map[Math.floor(u.y)][Math.floor(u.x)]==='bridge'&&Math.floor(u.y)===30)bridge.add(u);
   for(const v of squad)if(v!==u)min=Math.min(min,distance(u,v))
  }
 }
 console.log('Giant crossing',dir,bridge.size,min.toFixed(3));
 check(bridge.size===9&&min>.73&&squad.every(u=>u.order==='idle'&&(dir===1?u.x>55:u.x<47)),'bridge',dir,squad.map(o=>[o.x.toFixed(1),o.y.toFixed(1),o.order]))
}
let wins=0;
for(const large of [false,true])for(const d of ['easy','normal','hard'])for(const red of [false,true])for(const chapter of [1,2,3]){
 const g=new Game(d,undefined,undefined,red,false,'valley',chapter,large,true);
 valid(g);g.dispatch();
 const squad=()=>g.units.filter(u=>!u.team&&u.type!=='worker');
 if(chapter===1){
  if(d==='hard'){
   const workers=g.units.filter(u=>!u.team&&u.type==='worker');
   for(const [x,y] of [[19,16],[17,17]]){
    check(g.build(workers.pop(),'tower',x+g.dx,y+g.dy),'tower',large,d,red,x,y);
    g.assist(workers.pop(),g.buildings.at(-1))
   }
   tick(g,11);const b=g.buildings.find(b=>!b.team&&b.type==='barracks');
   g.rallyAt(b,{x:19.5+g.dx,y:15.5+g.dy});
   for(let i=0;i<2;i++)g.train(b,red?'raider':'guard')
  }
  g.formation(squad(),{x:20+g.dx,y:13+g.dy});
  if(d==='hard'){
   const b=g.buildings.find(b=>!b.team&&b.type==='barracks');
   for(let n=0;n<110&&!g.end;n++){
    tick(g,1);
    if(n%10===9&&n>=20&&n<80)g.train(b,red?'raider':'guard');
    const artillery=g.units.find(u=>u.wave&&u.type==='catapult'&&g.visible(u));
    // The clan rushes exposed artillery. Kingdom infantry keep their formation.
    if(red&&artillery)for(const u of squad())if(u.target!==artillery&&distance(u,artillery)<10)g.attack(u,artillery)
   }
  }else tick(g,110)
 }else if(chapter===2){
  g.formation(squad(),g.mission,true);
  for(let i=0;i<45*30&&!g.mission.carrier;i++)g.step(1/30);
  g.formation(squad(),g.hall(0));tick(g,40)
 }else{
  const u=g.units.find(v=>!v.team&&v.type==='tanker'),dock=g.buildings.find(b=>b.id===g.mission.dock);
  assert(g.gather(u,g.nearestResource(u,'oil')));let count=0;
  for(let n=0;n<30*150&&!g.end;n++){
   if(n%15===0&&count<2&&g.train(dock,'warship'))count++;
   if(n%15===0)for(const ship of g.units.filter(o=>!o.team&&o.type==='warship')){
    const enemy=g.units.find(e=>g.mission.raiders.includes(e.id)&&g.visible(e));
    if(enemy&&ship.target!==enemy)g.attack(ship,enemy)
   }
   g.step(1/30)
  }
 }
 check(g.end==='victory','chapter',chapter,large,d,red,g.end,g.t.toFixed(1),g.mission.phase,g.mission.wave);
 if(g.end==='victory')wins++
}
console.log(wins,'/ 36 chapter runs won');
assert.equal(failures.length,0)
