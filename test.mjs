import assert from 'node:assert/strict';
import {Game,BUILD,UNIT,W,H} from './dist/engine.js';
const run=(g,t)=>{for(let i=0;i<t*30;i++)g.step(1/30)};
let game=new Game('easy');
let u=game.units.find(u=>u.team===0&&u.type==='worker'), gold=game.resources.find(r=>r.type==='gold'), h=game.hall(0);
let route=game.path(u,game.hall(1).x,game.hall(1).y);
assert.ok(route.length>20,'cross-map path');assert.ok(route.some(p=>game.map[Math.floor(p.y)][Math.floor(p.x)]==='bridge'),'crosses bridge');assert.ok(route.every(p=>!game.blocked(Math.floor(p.x),Math.floor(p.y))),'route avoids obstacles');
game.gather(u,gold);run(game,25);assert.ok(game.banks[0].gold>600,'gold credited by returning worker');
let wood=game.nearestResource(u,'wood');game.gather(u,wood);run(game,25);assert.ok(game.banks[0].wood>350,'wood credited by return');
let worker=game.units.filter(u=>u.team===0&&u.type==='worker')[1];
assert.ok(game.build(worker,'barracks',13,21));run(game,20);let barracks=game.buildings.findLast(b=>b.team===0&&b.type==='barracks');assert.equal(barracks.progress,1,'construction completes');assert.equal(game.train(barracks,'rider'),false,'rider requires a stable');assert.ok(game.train(barracks,'guard'));let n=game.population(0);run(game,8);assert.equal(game.population(0),n+1,'training creates unit');
assert.ok(game.train(h,'worker'));let bank=game.banks[0].gold;game.cancelQueue(h,0);assert.equal(game.banks[0].gold,bank+75,'cancel refunds');
assert.equal(game.canPlace('tower',h.gx,h.gy),false,'reject occupied build placement');
let enemy=game.units.find(a=>a.team===1&&a.type==='raider'), guard=game.units.find(a=>a.team===0&&a.type==='guard');guard.x=enemy.x-1;guard.y=enemy.y;game.vision();let hp=enemy.hp;game.attack(guard,enemy);run(game,1);assert.ok(enemy.hp<hp,'attack deals damage');
let g2=new Game('easy');run(g2,35);assert.ok(g2.units.filter(u=>u.team===1).length>4,'AI trains');
let g3=new Game();g3.hall(1).hp=0;g3.step(1/30);assert.equal(g3.end,'victory');
let g4=new Game();g4.hall(0).hp=0;g4.step(1/30);assert.equal(g4.end,'defeat');
console.log('All simulation checks passed: path, resources, construction, queue, refunds, combat, AI, win/loss.');

import {cell,pickNine,distance} from './dist/map.js';
import {render,minimap,terrain} from './dist/render.js';
import {icon} from './dist/icons.js';
const scout=new Game();
const sentry=scout.units.at(-1),far=cell(sentry.x,sentry.y);
assert.equal(scout.fog[0][far],0);
const v=scout.units[0],org={x:v.x,y:v.y};
v.x=sentry.x-1;v.y=sentry.y;scout.vision();
assert.ok(scout.visible(sentry));assert.equal(scout.fog[0][far],2);
Object.assign(v,org);scout.vision();
assert.equal(scout.fog[0][far],1);assert.ok(!scout.visible(sentry));
scout.attack(v,sentry);assert.notEqual(v.order,'attack');
for(const dir of [1,-1]){
 const g=new Game();g.units=[];g.buildings=g.buildings.filter(o=>!o.team||o.type==='hall');g.rebuild();g.ai=()=>{};
 const squad=Array.from({length:9},(_,i)=>g.addUnit(0,['worker','rider','catapult'][i%3],(dir===1?18.5:29.5)+i%3,12.5+Math.floor(i/3)));
 const extra=g.addUnit(0,'worker',11.5,13.5);
 assert.equal(pickNine([...squad,extra]).length,9);
 g.formation(squad,{x:dir===1?30.5:19.5,y:12.5});
 const crossed=new Set();
 for(let i=0;i<600;i++){
  g.step(1/30);
  for(let a of squad){
   assert.ok(!g.blocked(a.x,a.y));
   if(g.map[Math.floor(a.y)][Math.floor(a.x)]==='bridge'&&Math.floor(a.y)===13)crossed.add(a);
   for(let b of squad)if(a!==b)assert.ok(distance(a,b)>.73);
  }
 }
 assert.equal(crossed.size,9);assert.ok(squad.every(u=>u.order==='idle'&&(dir===1?u.x>26:u.x<22)));
}
const sim=new Game('easy'),ws=sim.units.filter(u=>!u.team&&u.type==='worker');
ws.forEach(w=>sim.gather(w,sim.resources[0]));run(sim,60);
assert.ok(sim.banks[0].gold>1700);
assert.equal(sim.banks[0].gold+ws.reduce((n,w)=>n+w.carry,0),600+4200-sim.resources[0].amount);
const effects=[];
const combat=new Game('easy',()=>{},e=>effects.push(e.kind)),cat=combat.addUnit(0,'catapult',35.5,16.5);
const keep=combat.hall(1);cat.x=35.5;cat.y=16.5;combat.vision();combat.attack(cat,keep);
run(combat,.4);assert.equal(keep.hp,keep.maxHp);
run(combat,.5);assert.ok(keep.hp<keep.maxHp);assert.ok(effects.includes('stone')&&effects.includes('blast'));
const dummy=new Proxy({canvas:{width:1024,height:720},getTransform:()=>({a:1,d:1,e:0,f:0})},{get:(o,k)=>o[k]||(()=>{})});
const fakeCanvas={getContext:()=>dummy};globalThis.document={createElement:()=>fakeCanvas};
const bg=terrain(combat),view={x:0,y:0,scale:1,width:32,height:20};
combat.hall(0).hp=300;combat.fog[0].fill(2);combat.vision();combat.fog[0].fill(2);
for(const type of Object.keys(UNIT))combat.addUnit(0,type,18.5,14.5);
combat.addBuilding(0,'forge',9,16,true);
render(dummy,combat,bg,view,[cat],null,null,null,{x:0,y:0});
minimap(dummy,combat,view);
render(dummy,combat,bg,{...view,grid:true},[cat],null,null,null,{x:0,y:0});
for(const key of [...Object.keys(UNIT),...Object.keys(BUILD),'move','attack','gather','build','people','gold','wood'])icon(fakeCanvas,key);
console.log('Passed three fog states, selection limit, nine mixed units crossing each way, shared mine, projectile delay and Canvas module smoke tests.');

import {readFileSync} from 'node:fs';
import {landmark,north,south,props,actor,art,structureArt,clans,fleet} from './dist/atlas.js';
import {pose} from './dist/field.js';
assert.equal(south.length,Object.keys(actor).length*4);
assert.equal(north.length,south.length);
for(const [key,rects,width,height] of [['land',landmark,1254,1254],['units',south,1024,1536],['rear',north,1024,1536],['props',props,1254,1254],['clans',clans,1024,1536],['fleet',fleet,1024,1536],['ui',[],1254,1254],['valley',[],2496,1632]]){
 const data=readFileSync(new URL('./dist/art/'+key+'.webp',import.meta.url));
 assert.equal(data.subarray(8,12).toString(),'WEBP');
 for(const [x,y,w,h] of rects)assert.ok(x>=0&&y>=0&&w>0&&h>0&&x+w<=width&&y+h<=height,key+' out of bounds');
 art[key]={width,height}
}
for(let type of ['hall','farm','barracks','tower'])assert.notDeepEqual(structureArt({type,orc:false})[1],structureArt({type,orc:true})[1]);
const fxLog=[],play=new Game('easy',()=>{},e=>fxLog.push(e.kind)),miner=play.units[0];
const seenVersion=play.treeVersion;play.vision();assert.equal(play.treeVersion,seenVersion);
play.gather(miner,play.resources[0]);run(play,.3);
assert.ok(miner.up&&miner.stride>0);run(play,10);
assert.ok(fxLog.includes('strike')&&fxLog.includes('gold'));
for(const u of play.units){
 assert.ok(pose(u,0)[2]>=0);
 assert.equal(pose({...u,swing:.28},0)[3],3)
}
const base=play.hall(0),attacker=play.units.find(o=>o.type==='raider');play.impact(attacker,base,1200,'slash');
assert.ok(fxLog.includes('collapse')&&play.effects.find(e=>e.kind==='hurt'));
const context=new Proxy({
 canvas:{width:1110,height:764},getTransform:()=>({a:1,d:1,e:0,f:0}),
 createRadialGradient:()=>({addColorStop(){}}),
 createLinearGradient:()=>({addColorStop(){}}),
 createImageData:(w,h)=>({data:new Uint8ClampedArray(w*h*4)})
},{get:(o,k)=>k in o?o[k]:(()=>{})});
globalThis.document={createElement:()=>({getContext:()=>context})};
art.ready=true;
const stage=new Game('normal');
stage.fog[0].fill(2);
const units=stage.units.filter(u=>!u.team);
stage.addBuilding(0,'forge',11,12,true);stage.hall(0).hp=300;
const camera={...view,width:52,height:34,alert:{x:14,y:18,t:0}};
const origin={x:0,y:0},bgData={width:2496,height:1632};
for(const u of stage.units)u.up=true;
stage.effects.push(...play.effects);
render(context,stage,bgData,camera,units,{build:'tower',spec:BUILD.tower},{x:14,y:10},null,origin);
minimap(context,stage,camera);
console.log('Passed art atlas bounds, front/rear animation, construction preview, effects, deposit sounds, smoke, fog and detailed renderer checks.');

import {trees} from './dist/map.js';
import {spell} from './dist/combat.js';
for(const red of [true,false]){
 const standard=new Game('normal',undefined,undefined,red);standard.ai=()=>{};
 const branch=trees[Number(red)],worker=standard.units[0],heavy=red?'cyclops':'rider';
 assert.equal(Object.keys(branch).length,36);
 assert.equal(standard.tech[0],branch);assert.notEqual(standard.tech[1],branch);
 for(const n of Object.values(branch)){
  assert.ok(!n.producer||branch[n.producer]);assert.ok(n.requires.every(k=>branch[k]));
  if(n.kind==='build')assert.ok(BUILD[n.id]);
  if(n.kind==='unit')assert.ok(UNIT[n.id]);
 }
 assert.ok(standard.why(0,'age2'));assert.ok(standard.why(0,'stable'));assert.ok(standard.why(0,'elite'));
 assert.ok(!standard.canPlace('dock',11,12));assert.ok(standard.canPlace('dock',19,17));
 // Isolate prerequisites, construction and training from economy timing.
 standard.banks[0]={gold:9000,wood:9000};
 let promoted;
 for(const [id,x,y] of [['mill',11,12],['forge',13,21],['age2'],['stable',16,12],[heavy],['age3'],['shrine',16,22],['elite'],[heavy],['spirit']]){
  const n=branch[id],b=standard.buildings.find(b=>!b.team&&b.type===n.producer);
  if(x)assert.ok(standard.build(worker,id,x,y),id);
  else{
   const prev={...standard.banks[0]};
   assert.ok(standard.train(b,id),id);standard.cancelQueue(b,0);assert.deepEqual(standard.banks[0],prev);
   assert.ok(standard.train(b,id));
   if(id!==heavy)assert.ok(!standard.train(b,id));
  }
  run(standard,n.time+8);
  if(id===heavy){promoted=standard.units.at(-1);assert.equal(promoted.type,id);assert.equal(promoted.elite,standard.studies[0].has('elite'))}
  else assert.ok(standard.has(0,id),id);
  if(id==='elite')assert.ok(promoted.elite)
 }
 assert.equal(standard.age(),3);assert.equal(standard.hall(0).maxHp,1950);
 const t=standard.addUnit(1,red?'guard':'raider',20.5,14.5),nearby=standard.addUnit(1,red?'guard':'raider',20.5,15.5);
 if(red){
  assert.equal(standard.damage(promoted),34);standard.fire(promoted,t);assert.equal(nearby.maxHp-nearby.hp,26);
 }else{
  promoted.hp-=45;promoted.aura=0;standard.support(promoted,.05);assert.equal(promoted.maxHp-promoted.hp,13)
 }
 const match=new Game('normal',undefined,undefined,red,true);
 match.ai=()=>{};
 const pick=id=>match.units.find(o=>o.type===id&&!o.team);
 assert.equal(match.capacity(0),18);assert.equal(match.population(0),12);
 assert.ok(match.units.every(u=>!match.nav(u.type).blocked(u.x,u.y)));
 for(const id of ['dock','stable','workshop','aerie','shrine','forge','mill'])assert.ok(match.has(0,id));
 for(const k of ['hero',red?'shaman':'cleric']){
  const caster=pick(k),t=match.addUnit(1,red?'guard':'raider',caster.x+1,caster.y);
  const pos=red?t:caster;caster.hp-=72;
  assert.ok(!match.cast(caster,{x:51,y:0}));
  assert.ok(match.cast(caster,pos));assert.equal(caster.mana,100-spell(caster).cost);assert.ok(!match.cast(caster,pos));
  if(red){assert.ok(t.hp<t.maxHp);if(k==='hero')assert.ok(t.stun>0)}
  else{assert.ok(caster.hp>caster.maxHp-72);if(k==='hero')assert.equal(caster.ward,6)}
 }
 assert.ok(!match.train(match.hall(0),'hero'));
 const ship=pick('warship'),fly=pick('flier'),land=pick(heavy);
 match.units=[ship,fly,land];match.buildings=match.buildings.filter(b=>!b.team||b.type==='hall');match.rebuild();
 match.formation(match.units,{x:30.5,y:11.5});
 assert.ok(ship.path.some(p=>match.map[Math.floor(p.y)][Math.floor(p.x)]==='bridge'));
 assert.ok(fly.path.some(p=>match.map[Math.floor(p.y)][Math.floor(p.x)]==='water'));
 assert.ok(land.path.some(p=>match.map[Math.floor(p.y)][Math.floor(p.x)]==='bridge'));
 run(match,19);
 assert.ok(fly.x>29&&land.x>29&&ship.y<13&&!match.water.blocked(ship.x,ship.y));
 const cpu=new Game('normal',undefined,undefined,red);run(cpu,105);
 assert.ok(cpu.has(1,'age2'));assert.ok(cpu.has(1,'stable'));
}
console.log('Both factions passed. Tech, ages, refund, promotion, spells, AI, mixed ship/air/land navigation.');

// Audio contract tests. Uses the real event mapping and a simulated output for range checks.
import {Feedback,selectionName,effectName} from './dist/audio.js';
import {cues} from './dist/cues.js';
{
 const clips=Object.values(cues).flat().sort(([a],[b])=>a-b);
 assert.equal(Object.keys(cues).length,41);
 assert.equal(clips.length,106);
 let prev=0;
 for(const [off,length,gain] of clips){
  assert.ok(off>=prev&&length>0&&gain>0);
  prev=off+length+.09;
 }
 for(const [event,key] of [[{kind:'strike'},'mine'],[{kind:'strike',building:true},'hammer'],
  [{kind:'slash',actor:'cyclops'},'smash'],[{kind:'bolt',actor:'warship'},'broadside'],
  [{kind:'bolt',magic:true},'magic'],[{kind:'ready',cue:'research'},'research']]){
   assert.equal(effectName(event),key);assert.ok(cues[key])
 }
 assert.equal(selectionName({team:0,type:'cyclops'}),'giant');
 const feedback=new Feedback(),played=[];
 assert.equal(feedback.level.music,0);
 feedback.play=(...args)=>played.push(args);
 const area={x:2,y:0,width:10,height:9};
 feedback.event({x:15,y:3,kind:'chop'},area);
 feedback.event({x:8,y:4,kind:'spark',area:true},area);
 assert.equal(played.length,0);
 feedback.event({x:15,y:3,kind:'ready',cue:'built'},area);
 feedback.event({x:3,y:4,kind:'chop'},area);
 feedback.event({x:11,y:3,kind:'strike'},area);
 assert.deepEqual(played.map(([k])=>k),['built','chop','mine']);
 assert.ok(played[1][1]<0&&played[2][1]>0);
 console.log('Audio OK: 41 families, 106 clips, action mapping, offscreen alerts, stereo positions.');
}
// v0.6. Check real simulation state, not just HUD strings.
import {calls} from './dist/calls.js';
import {speaker} from './dist/audio.js';
import {motion} from './dist/motion.js';
for(const red of [false,true]){
 const match=new Game('easy',()=>{},()=>{},red);
 const workers=match.idleWorkers();
 assert.equal(workers.length,4);
 assert.deepEqual(match.dispatch(),{gold:2,wood:2});
 const types=workers.map(u=>u.resource.type);
 assert.deepEqual(match.dispatch(),{gold:0,wood:0});
 assert.equal(new Set(workers.map(u=>JSON.stringify(u.path.at(-1)))).size,4);
 assert.ok(match.build(workers[0],'mill',13,21));
 const site=match.buildings.at(-1);
 for(const worker of workers.slice(1))assert.ok(match.assist(worker,site));
 assert.deepEqual(match.dispatch(),{gold:0,wood:0});
 run(match,20);
 assert.equal(site.progress,1);
 assert.ok(site.completedAt>0);
 workers.forEach((u,i)=>{assert.ok(['return','gather'].includes(u.order));assert.equal(u.resource.type,types[i])});
 const hall=match.hall(0),ore=match.resources[0];
 assert.equal(match.rallyAt(hall,ore,ore),'gold');
 assert.ok(match.train(hall,'worker'));
 run(match,8);
 const recruit=match.units.find(u=>u.team===0&&u.type==='worker'&&!workers.includes(u));
 assert.equal(recruit.resource.type,'gold');
 assert.ok(['return','gather'].includes(recruit.order));
 match.rallyAt(hall,{x:10.5,y:16.5});
 assert.ok(!hall.rally.resource);
 assert.ok(match.train(hall,'worker'));run(match,10);
 assert.equal(match.idleWorkers().length,1);
 assert.equal(match.banks[0].gold>600,true);
 const ref=workers.map(w=>w.resource);
 match.dispatch();
 workers.forEach((u,i)=>assert.equal(ref[i],u.resource));
 for(const unit of Object.values(UNIT)){
  if(!match.tech[0][unit.type])continue;
  const role=speaker({kind:'unit',type:unit.type,team:0,orc:red});
  for(const command of ['select','move','attack','stop'])assert.ok(calls[role]?.[command]?.length,role+' '+command)
 }
}
{
 const match=new Game('normal',()=>{},()=>{},true,true);
 const giant=match.units.find(u=>!u.team&&u.type==='cyclops');
 const enemy=match.addUnit(1,'guard',giant.x+1,giant.y);
 match.vision();
 const before=enemy.hp;
 match.attack(giant,enemy);run(match,.1);
 assert.ok(giant.wind);assert.equal(enemy.hp,before);
 assert.ok(motion(giant,match.t).wind>0);
 match.stop(giant);assert.equal(giant.wind,null);
 match.attack(giant,enemy);run(match,.3);
 assert.ok(enemy.hp<before);assert.ok(enemy.recoil.heavy);
 assert.equal(speaker(giant),'giant');assert.equal(speaker(enemy),null);
 const check=new Feedback(),messages=[];check.caption=text=>messages.push(text);
 check.set('muted',true);check.say('giant','select');check.say('giant','select');
 check.say('watch','base');check.say('giant','attack');
 assert.equal(messages.length,2);assert.ok(messages.at(-1).includes('基地'));
 check.transition('field');check.set('subtitles',false);check.say('giant','attack');assert.equal(messages.length,2)
}
{
 let end=0;
 const lines=Object.values(calls).flatMap(role=>Object.values(role).flat()).sort(([a],[b])=>a-b);
 assert.equal(lines.length,72);
 for(const [offset,len,text] of lines){
  assert.ok(offset>=end&&len>.2&&text.length);
  end=offset+len
 }
 assert.ok(end<94&&end>90);
 console.log('v0.6 OK: dispatch, multiple builders, job resumption, automatic rally, wind-up, impact, bilingual voice map, muted subtitles and alert priority.')
}

import {boards} from './dist/worlds.js';
import {serialize,restore,portable} from './dist/saves.js';
import {around,findPath} from './dist/map.js';
for(const board of Object.keys(boards))for(const red of [false,true])for(const drill of [false,true]){
 const match=new Game('normal',undefined,undefined,red,drill,board);
 const cross=findPath(match,match.units[0],around(match,match.hall(1)));
 assert.ok(cross.length>15,board+' land path');
 assert.ok(cross.some(p=>match.map[Math.floor(p.y)][Math.floor(p.x)]==='bridge'));
 for(const u of match.units)assert.ok(!match.nav(u.type).blocked(u.x,u.y),board+' spawn '+u.type);
 for(const t of [0,1])if(drill){
  for(const kind of ['dock','aerie','stable','mill','forge','shrine','workshop'])assert.ok(match.has(t,kind),board+' drill '+kind);
  assert.equal(match.age(t),3)
 }
 if(!drill){
  const jobs=match.dispatch();assert.deepEqual(jobs,{gold:2,wood:2});
  match.rallyAt(match.hall(0),match.resources[0],match.resources[0]);
  assert.ok(match.train(match.hall(0),'worker'))
 }
 run(match,1);
 const save=serialize(match,{speed:1.5},1),loaded=restore(save);
 assert.equal(loaded.ui.speed,1.5);assert.equal(loaded.game.board,board);
 assert.ok(serialize(loaded.game,loaded.ui,1)===save,'identical snapshot after load');
 run(loaded.game,3);run(match,3);
 assert.ok(serialize(loaded.game,{},1)===serialize(match,{},1),'equivalent simulation after load');
 assert.throws(()=>restore(save.replace('"version":11','"version":1')))
}
for(const board of Object.keys(boards)){
 const match=new Game('normal',undefined,undefined,false,false,board);
 match.nextRaid=15;run(match,16);
 assert.ok(boards[board].lanes.includes(match.tactics.lanes[0]));
 assert.ok(match.tactics.orders.length);
 let crossed=false;
 for(let i=0;i<25*30;i++){
  match.step(1/30);
  if(match.units.some(o=>o.team&&o.x<21&&o.type!=='worker'))crossed=true
 }
 assert.ok(crossed,'AI can advance beyond the bridge on '+board);
}
{
 const match=new Game('hard');
 for(let i=0;i<5;i++)match.addUnit(1,'raider',35+i,16.5);
 match.nextRaid=0;match.tactics.raids=1;match.tactics.lanes=[13];match.ai();
 assert.deepEqual(match.tactics.lanes,[24,13]);
 assert.equal(new Set(match.tactics.orders.map(r=>r.via.y)).size,2);
 assert.ok(match.tactics.known.every(o=>o.id&&!o.target))
}
for(const red of [false,true])for(const difficulty of ['easy','normal','hard']){
 const match=new Game(difficulty,undefined,undefined,red,false,'valley',true);
 assert.equal(match.board,'frost');match.dispatch();
 if(difficulty==='hard'){
  const workers=match.units.filter(u=>!u.team&&u.type==='worker');
  for(const [x,y] of [[19,16],[17,17]]){
   assert.ok(match.build(workers.pop(),'tower',x,y));assert.ok(match.assist(workers.pop(),match.buildings.at(-1)))
  }
  run(match,11);
  const b=match.buildings.find(b=>!b.team&&b.type==='barracks');
  match.rallyAt(b,{x:19.5,y:15.5});
  for(let i=0;i<2;i++)assert.ok(match.train(b,red?'raider':'guard'))
 }
 assert.equal(match.mission.wave,0);
 match.formation(match.units.filter(u=>!u.team&&u.type!=='worker'),{x:20,y:13});
 run(match,10);
 assert.equal(match.mission.wave,1);
 const save=serialize(match,{},1),restored=restore(save).game;
 for(const u of restored.units)if(u.target?.hp>0)assert.ok([...restored.units,...restored.buildings].includes(u.target));
 run(match,3);run(restored,3);
 assert.ok(serialize(restored,{},1)===serialize(match,{},1),'restored attacks and projectiles yield the same result');
 run(restored,90);
 assert.equal(restored.mission.wave,3);assert.equal(restored.end,'victory',difficulty+' '+red);
 match.buildings.find(o=>o.beacon).hp=0;match.step(1/30);assert.equal(match.end,'defeat')
}
console.log('v0.7 OK: 12 openings, tactical routes, record integrity, deterministic resume, both factions in 3 campaign difficulties and beacon loss.');

import {faceToward} from './dist/map.js';
{
 const u={face:1};
 for(let angle=0;angle<8;angle++){
  faceToward(u,Math.cos(angle*Math.PI/4),Math.sin(angle*Math.PI/4));
  assert.equal(u.heading,angle);
  faceToward(u,0,0);assert.equal(u.heading,angle);
 }
 const slices=new Set();
 for(const key of ['keeps','trades','harbor','march']){
  const data=readFileSync(new URL('./dist/art/'+key+'.webp',import.meta.url));
  assert.equal(data.subarray(8,12).toString(),'WEBP');
  assert.equal(data.subarray(12,16).toString(),'VP8X');
  art[key]={key,width:1+data.readUIntLE(24,3),height:1+data.readUIntLE(27,3)}
 }
 const check=o=>{
  const [img,[x,y,w,h]]=structureArt(o);
  assert.ok(x>=0&&y>=0&&w>0&&h>0&&x+w<=img.width&&y+h<=img.height,o.type+' rectangle');
  slices.add([img.key,x,y].join('/'))
 };
 for(const orc of [false,true]){
  for(const type of ['hall','age2','age3','farm','barracks','tower','mill','forge','workshop','shrine','stable','dock','aerie','ruin'])check({type,orc});
  for(const age of [2,3])assert.deepEqual(structureArt({type:'hall',orc,age}),structureArt({type:'age'+age,orc}))
 }
 for(const type of ['gold','pit','stump'])check({type});
 check({type:'hall',progress:.4});
 assert.equal(slices.size,32);
 for(const orc of [true,false])for(const type of ['rig','tanker','refinery','seam','keel','oil'])check({type,orc});
 assert.equal(slices.size,41)
}
{
 const m=new Game('normal');
 const attacker=m.units.find(u=>u.team),b=m.buildings.find(o=>!o.team&&o.type==='barracks');
 m.impact(attacker,b,5000,'slash');m.step(1/30);
 assert.equal(m.blocked(b.x,b.y),false);
 assert.equal(m.record[1].razed,1);
 assert.ok(m.effects.some(e=>e.kind==='ruin'));
 render(context,m,bgData,camera,[],null,null,null,origin);
 const resumed=restore(serialize(m)).game;
 assert.ok(resumed.effects.some(e=>e.kind==='ruin'));
 resumed.addBuilding(0,b.type,b.gx,b.gy);
 assert.ok(!resumed.effects.some(e=>e.kind==='ruin'))
}
for(const type of ['gold','wood']){
 const m=new Game('easy');m.ai=()=>{};
 const worker=m.units[0],r=m.nearestResource(worker,type),version=m.treeVersion;
 const stock=m.banks[0][type];r.amount=1;
 assert.ok(m.blocked(r.x,r.y)&&m.gather(worker,r));
 for(let i=0;i<600&&r.amount;i++)m.step(1/30);
 assert.equal(m.record[0][type],0,'resources only counted after return');
 assert.ok(m.effects.some(f=>f.kind===(type==='wood'?'timberfall':'cavein')));
 run(m,.12);assert.equal(m.known.get(r.id),0);assert.ok(m.treeVersion>version);
 assert.equal(m.blocked(r.x,r.y),false);
 render(context,m,bgData,camera,[],null,null,null,origin);minimap(context,m,camera);
 for(let i=0;i<600&&!m.record[0][type];i++)m.step(1/30);
 assert.equal(m.record[0][type],1);assert.equal(m.banks[0][type],stock+1);
 const remote=m.resources.find(o=>o.type===type&&!m.visible(o));
 m.known.set(remote.id,45);remote.amount=0;m.vision();
 assert.equal(m.known.get(remote.id),45,'unseen depletion stays hidden')
}
for(const difficulty of ['easy','normal','hard'])for(const red of [true,false]){
 const m=new Game(difficulty,undefined,undefined,red,false,'valley',2);
 assert.equal(m.board,'delta');
 const squad=g=>g.units.filter(u=>!u.team&&u.type!=='worker');
 m.dispatch();m.formation(squad(m),m.mission,true);
 for(let i=0;i<45*30&&!m.mission.carrier;i++)m.step(1/30);
 assert.ok(m.mission.carrier&&m.mission.lit>=12&&m.mission.raid===1);
 const raw=serialize(m,{},1),g=restore(raw).game;
 assert.equal(g.chapter,2);assert.equal(g.mission.carrier,m.mission.carrier);
 render(context,g,bgData,camera,squad(g),null,null,null,origin);minimap(context,g,camera);
 g.formation(squad(g),g.hall(0));run(g,35);assert.equal(g.end,'victory',difficulty+' '+red);
 const timeout=restore(raw).game;timeout.mission.limit=timeout.t+.01;
 timeout.step(1/30);assert.equal(timeout.end,'defeat');
 if(difficulty==='easy'){
  const carrier=m.units.find(u=>u.id===m.mission.carrier),due=m.mission.limit;
  m.impact(m.units.find(u=>u.team),carrier,9000,'slash');m.step(1/30);
  assert.equal(m.mission.phase,'recover');
  const relief=m.addUnit(0,red?'raider':'guard',m.mission.x,m.mission.y);
  m.stop(relief);run(m,1.3);
  assert.ok(m.mission.carrier&&m.mission.recovered===1);
  assert.equal(m.mission.limit,due)
 }
}
console.log('v0.8 OK: 32 sprite regions, 8 headings, two resource types, fog, debris, both factions on all Chapter II difficulties, flag recovery and timeout.');

import {roster} from './dist/ranks.js';
import {paintActor,beat} from './dist/animation.js';
{
 const frames=new Set();
 const c={drawImage(img,x,y,w,h,...dst){
  assert.equal(img,art.march);
  assert.ok(x>=0&&y>=0&&x+w<=img.width&&y+h<=img.height&&dst.every(Number.isFinite));
  frames.add(x+','+y)
 }};
 assert.equal(roster.length,22);
 for(const key of roster)for(let heading=0;heading<8;heading++){
  const u={type:key.replace(/[RE]/g,''),orc:key.includes('R'),elite:key.includes('E'),heading};
  for(let f=0;f<8;f++)assert.ok(paintActor(c,u,f));
  assert.equal(beat(u,0,{wind:.4}),5);
  assert.equal(beat({...u,swing:.18},0,{}),6)
 }
 assert.equal(frames.size,1408)
}
for(const board of Object.keys(boards)){
 const g=new Game('easy',undefined,undefined,board==='frost',true,board);
 g.ai=()=>{};g.units=g.units.filter(u=>!u.team&&u.type!=='worker');g.banks[0].oil=0;
 const dock=g.buildings.find(u=>!u.team&&u.type==='dock');
 assert.ok(dock&&!g.train(dock,'warship'));
 assert.ok(g.train(dock,'tanker'));run(g,8);
 const u=g.units.find(u=>u.type==='tanker'),r=g.nearestResource(u,'oil');
 assert.ok(g.gather(u,r)&&g.water.blocked(r.x,r.y));
 for(let i=0;i<800&&!u.carry;i++)g.step(1/30);
 assert.equal(u.carry,40);assert.equal(g.record[0].oil,0);
 const raw=serialize(g),copy=restore(raw).game;copy.ai=()=>{};
 assert.equal(copy.units.find(v=>v.id===u.id).resource.id,r.id);
 run(g,15);run(copy,15);
 assert.ok(g.record[0].oil>=80&&g.record[0].oil===copy.record[0].oil);
 const balance={...g.banks[0]};assert.ok(g.train(dock,'warship'));assert.equal(g.banks[0].oil,balance.oil-80);
 g.cancelQueue(dock,0);assert.deepEqual(g.banks[0],balance);
 const rig=g.buildings.find(b=>b.seam===r.id);
 g.impact(g.hall(1),rig,9999,'spark');run(g,4);
 assert.ok(!g.has(0,'rig')&&u.order==='idle');
 assert.equal(g.banks[0].gold,balance.gold,'no automatic repurchase');
 assert.ok(g.gather(u,r));r.amount=40;
 const oil=g.record[0].oil;
 assert.ok(!g.train(dock,'keel'));
 let refinery;
 for(let j=1;j<H&&!refinery;j++)for(let i=1;i<25;i++)if(g.canPlace('refinery',i,j,0,true)){
  refinery=g.addBuilding(0,'refinery',i,j,true);break
 }
 assert.ok(refinery);
 run(g,20);
 assert.equal(g.record[0].oil-oil,50);assert.equal(g.water.blocked(r.x,r.y),false);
 assert.ok(!g.has(0,'rig')&&!g.gather(u,r));
 const ship=g.units.find(o=>!o.team&&o.type==='warship'),dmg=g.damage(ship),armor=g.armor(u);
 assert.ok(g.train(dock,'keel'));run(g,15);
 assert.equal(g.damage(ship),dmg+8);assert.equal(g.armor(u),armor+3);
 render(context,g,bgData,camera,[u],null,null,null,origin);minimap(context,g,camera)
}
console.log('v1.0 art and economy OK: 1408 directional slots, 9 sea assets, three maps, tanker cargo reload, oil cost and refund, platform loss, depletion, refinery and keel.');
for(const d of ['easy','normal','hard'])for(const red of [true,false]){
 const g=new Game(d,undefined,undefined,red,false,'valley',3),u=g.units.find(v=>!v.team&&v.type==='tanker'),dock=g.buildings.find(b=>b.id===g.mission.dock);
 g.dispatch();assert.ok(g.gather(u,g.nearestResource(u,'oil')));let count=0;
 for(let n=0;n<30*150&&!g.end;n++){
  if(n%15===0&&count<2&&g.train(dock,'warship'))count++;
  if(n%15===0)for(const ship of g.units.filter(o=>!o.team&&o.type==='warship')){
   const enemy=g.units.find(e=>g.mission.raiders.includes(e.id)&&g.visible(e));
   if(enemy&&ship.target!==enemy)g.attack(ship,enemy)
  }
  g.step(1/30);
  if(n===780){
   const copy=restore(serialize(g)).game;
   assert.deepEqual(copy.mission,g.mission);
   render(context,copy,bgData,camera,[],null,null,null,origin);minimap(context,copy,camera);
   copy.buildings.find(b=>b.id===copy.mission.dock).hp=0;copy.step(1/30);
   assert.equal(copy.end,'defeat')
  }
 }
 assert.ok(g.record[0].oil>=g.mission.goal&&g.mission.launched&&!g.mission.raiders.length);
 assert.equal(g.end,'victory',d+' '+red)
}
console.log('v1.0 Chapter III OK: 6 naval victories and 6 port-loss defeats, both factions on all difficulties.');

{
 const ui={speed:1,zoom:1,groups:{1:[1,2,3]},selection:[],center:{x:20,y:15},alert:null};
 for(const chapter of [0,1,2,3])for(const red of [true,false]){
  const g=new Game('normal',undefined,undefined,red,!chapter,'valley',chapter);
  if(chapter===3){const u=g.units.find(u=>u.type==='tanker');g.gather(u,g.nearestResource(u,'oil'))}
  g.dispatch();run(g,13);
  const raw=serialize(g,ui);
  const save=portable(raw);
  assert.equal(save.game.t,g.t);assert.deepEqual(save.ui,ui);run(save.game,1);
  assert.throws(()=>portable(raw.slice(1)));
  assert.throws(()=>portable(serialize(g,{...ui,speed:0})));
  assert.throws(()=>portable(serialize(g,{...ui,selection:[1,2,'abc']})));
 }
}
console.log('v1.0 portable snapshots OK: all chapters, drills, both sides, corrupt file handling.');
