import {around,distance,BUILD} from './map.js';
import {boards,fronts} from './worlds.js';
import {chooseTactic} from './systems.js';
import {isMage} from './combat.js';
// The opponent pays the same prices and observes the same prerequisites.
const locations=[[37,12],[39,21],[44,17],[32,18],[33,12],[35,21],[45,14],[43,22],[38,10],[46,16],[33,16],[42,15],[37,17],[41,21],[39,12],[35,12],[45,19],[36,15],[32,10],[40,10],[31,15]];
function construct(g,workers,type){
 if(g.why(1,type))return false;
 const worker=workers.find(u=>u.order!=='build');if(!worker)return false;
 for(const [x,y] of locations)if(g.build(worker,type,x+g.bases[1],y+g.dy))return true;
 return false
}
export function opponent(g){
 const hall=g.hall(1),base=g.hall(0);if(!hall||!base)return;
 const enemy=g.units.filter(u=>u.team&&u.hp>0),workers=enemy.filter(u=>u.type==='worker');
 const red=g.orcs[1],count=type=>enemy.filter(u=>u.type===type).length;
 const site=id=>g.buildings.find(b=>b.team===1&&b.type===id&&b.progress===1&&b.hp>0&&!b.queue.length);
 for(const [i,u] of workers.entries()){
  if(u.order!=='idle')continue;
  const resource=g.nearestResource(u,i%3===1||i===3?'wood':'gold')||g.nearestResource(u,'gold')||g.nearestResource(u,'wood');
  if(resource)g.gather(u,resource)
 }
 for(const u of enemy)if(isMage(u)&&!g.spellBlock(u)){
  const options=g.units.filter(v=>(v.team===0)===red&&v.hp>0&&g.validCast(u,v)&&(!red?v.hp<v.maxHp-28:u.type!=='hero'||v.type!=='flier'));
  if(options.length)g.cast(u,options[0])
 }
 const limit={easy:11,normal:17,hard:23}[g.difficulty],planned=g.population(1)+g.reserved(1);
 const troop=red?'raider':'guard',ranged=red?'spear':'ranger',heavy=red?'cyclops':'rider',mage=red?'shaman':'cleric';
 if(workers.length<5&&site('hall'))g.train(hall,'worker');
 const plan=['barracks','mill','forge','age2','stable','workshop','blade1','armor1','aim','age3','shrine','elite','aerie','spirit','armor2','fire','blade2'];
 const siege=!g.mission&&g.defenses.some(o=>!o.team&&g.visible(o,1));
 if(siege&&count('catapult')<2&&site('workshop'))g.train(site('workshop'),'catapult');
 // Optional perimeter on developed skirmish bases. Use the normal building
 // cost and worker routes and leave the central approach free.
 if(!g.mission&&!g.isDrill&&g.difficulty!=='easy'&&!g.tactics.rampart&&g.t>95&&g.has(1,'barracks')&&g.banks[1].wood>=170){
  const w=workers.find(u=>u.order!=='build');
  if(w&&g.tick%90===0){
   const x=hall.gx-3;
   for(const y of [hall.gy-3,hall.gy+hall.h]){
    if(!g.buildWall([w],{x,y},{x,y:y+2})){g.tactics.rampart=true;break}
   }
  }
 }
 const next=plan.find(id=>!g.has(1,id));
 if(!workers.some(u=>u.order==='build')){
  const orphan=g.buildings.find(b=>b.team===1&&b.type!=='rig'&&b.progress<1);
  if(orphan&&workers.length)g.assist(workers[0],orphan);
  else if(planned>=g.capacity(1)-1&&g.capacity(1)<limit)construct(g,workers,'farm');
  else if(next&&BUILD[next])construct(g,workers,next)
 }
 if(next&&!BUILD[next])g.train(site(g.tech[1][next].producer),next);
 const homeThreat=g.closestEnemy(hall,9);
 if(planned<limit&&(!next||g.banks[1].gold>=350||planned<9||homeThreat)){
  for(const id of ['hero',heavy,'catapult',mage,'flier',ranged,troop]){
   const max={hero:1,catapult:2,flier:2,[heavy]:3,[ranged]:3,[mage]:1}[id]||6;
   if(count(id)<max&&g.train(site(g.tech[1][id].producer),id))break
  }
 }
 if(!g.mission)navy(g,workers,site,count);
 const patrol=()=>{if(!g.mission)directRaids(g,enemy,base,hall,homeThreat)};
 chooseTactic(g,homeThreat?'guard':!g.mission&&g.t>=g.nextRaid?'raid':'regroup',{
  guard(){
   patrol();
   for(const u of enemy)if(u.order==='idle'&&u.type!=='worker'&&distance(u,hall)<14&&g.canHit(u,homeThreat))g.attack(u,homeThreat)
  },
  raid:patrol,regroup(){if(!g.mission)directRaids(g,enemy,base,hall,null,true)}
 })
}

// Only report units that were scouted. Remember the last location, never a live reference.
function directRaids(g,army,base,hall,threat,patrolOnly=false){
 const state=g.tactics,lanes=(g.large?fronts:boards)[g.board].lanes;
 state.costs=(state.costs||[]).filter(loss=>g.t-loss.at<125);
 const reports=new Map(state.known.filter(r=>g.t-r.t<32).map(r=>[r.id,r]));
 for(const o of [...g.units,...g.buildings])if(!o.team&&g.visible(o,1)){
  reports.set(o.id,{id:o.id,t:g.t,type:o.type,x:o.x,y:o.y})
 }
 state.known=[...reports.values()];
 // A diversion can draw nearby troops home, leaving remote raiders committed.
 state.orders=state.orders.filter(r=>{
  const u=army.find(u=>u.id===r.id);
  if(!u){
   state.costs.push({lane:r.via.y-.5,at:g.t});return false
  }
  if(r.retreat){
   if(distance(u,hall)<7||g.t-r.retreat>26){
    if(u.order==='move')g.stop(u);
    u.restUntil=g.t+10;return false
   }
   if(u.order==='idle')g.move(u,hall.x,hall.y);
   return true
  }
  if(!threat&&g.difficulty!=='easy'&&u.hp<u.maxHp*.29&&!u.regrouped&&distance(u,hall)>11){
   u.regrouped=true;r.retreat=g.t;g.move(u,hall.x,hall.y);return true
  }
  if(threat&&distance(u,hall)<12&&g.canHit(u,threat)){
   if(u.target!==threat)g.attack(u,threat);
   return false
  }
  const barrier=g.defenses.filter(b=>!b.team&&b.hp>0&&!b.open&&g.visible(b,1)&&distance(u,b)<(u.type==='catapult'?9:4.5)).sort((a,b)=>distance(a,u)-distance(b,u))[0];
  if(barrier&&g.nav(u.type)===g&&(u.type==='catapult'||u.order==='idle'||u.x<barrier.x+2&&u.x>barrier.x)){
   if(u.target!==barrier)g.attack(u,barrier,true);
   return true
  }
  if(!r.crossed&&(distance(u,r.via)<1.7||u.x<24+g.dx||u.order==='idle')){
   r.crossed=true;
   if(u.order==='attack')u.goal=r.goal;else g.move(u,r.goal.x,r.goal.y,true)
  }else if(r.crossed&&u.order==='idle'){
   if(distance(u,r.goal)<3.5&&r.harass){
    r.harass=false;r.goal={x:base.x,y:base.y}
   }else if(distance(u,base)<7||g.t-r.start>65)return false;
   g.move(u,r.goal.x,r.goal.y,true)
  }
  return true
 });
 if(threat||patrolOnly)return;
 const candidates=army.filter(u=>u.type!=='worker'&&g.nav(u.type)!==g.water&&u.order==='idle'&&!(u.restUntil>g.t)&&!state.orders.some(r=>r.id===u.id));
 const force=candidates.slice(0,Math.min({easy:3,normal:5,hard:8}[g.difficulty],Math.max(0,candidates.length-1)));
 if(!force.length){g.nextRaid=g.t+5;return}
 const pressure=y=>state.costs.reduce((n,l)=>n+(l.lane===y?1.6*(1-(g.t-l.at)/125):0),0)+state.known.reduce((n,o)=>n+(o.type!=='worker'&&distance(o,{x:21+g.dx,y})<8?(o.type==='tower'?4:1):0),0)+(state.lanes[0]===y?.35:0);
 const sorted=lanes.slice().sort((a,b)=>pressure(a)-pressure(b));
 const split=sorted.length>1&&force.length>=4&&(state.raids%2===1||g.difficulty==='hard'&&pressure(sorted[0])>2);
 const miners=state.known.filter(o=>o.type==='worker'&&o.x<23+g.dx&&g.t-o.t<16);
 state.lanes=split?sorted.slice(0,2):[sorted[0]];state.raids++;
 const goals=around(g,base);
 force.sort((a,b)=>(a.type==='catapult')-(b.type==='catapult')).forEach((u,i)=>{
  const flank=split&&i<Math.floor(force.length*.4),lane=sorted[+flank];
  const via={x:25.5+g.dx,y:lane+.5};
  const worker=(flank||i===0)&&u.type!=='catapult'&&miners.sort((a,b)=>Math.abs(a.y-lane)-Math.abs(b.y-lane))[0];
  const goal=worker?{x:worker.x,y:worker.y}:goals.length?g.center(goals[i%goals.length]):{x:base.x,y:base.y};
  const crossed=u.x<24+g.dx||u.type==='flier',target=crossed?goal:via;
  state.orders.push({id:u.id,via,goal,harass:!!worker,crossed,start:g.t});
  g.move(u,target.x,target.y,true)
 });
 for(const u of army)if(u.type==='warship')g.move(u,22.5+g.dx,sorted[0]+.5,true);
 g.nextRaid=g.t+{easy:105,normal:72,hard:47}[g.difficulty]
}

function navy(g,workers,site,count){
 if(!g.has(1,'mill')||g.t<38)return;
 const dock=site('dock'),cash=g.banks[1];
 const coast=type=>{
  const worker=workers.find(u=>u.order!=='build');
  if(!worker||g.why(1,type)||g.has(1,type)||g.pending(1,type)||workers.some(u=>u.order==='build'))return;
  for(const y of [19,20,18,17,16,21,15,22,14,13,12])for(let x=28;x<=32;x++)if(g.build(worker,type,x+g.dx,y+g.dy))return;
  if(g.large&&!g.has(1,'dock')&&!workers.some(u=>u.order==='move')){
   const scout=workers.find(u=>u.order==='gather'&&!u.carry);
   if(scout)g.move(scout,g.dx+31.5,g.dy+19.5)
  }
 };
 if(!g.has(1,'dock')){coast('dock');return}
 for(const u of g.units)if(u.team&&u.type==='tanker'&&u.order==='idle'){
  if(u.carry)g.returnCargo(u);
  else if(!g.why(1,'rig')||g.has(1,'rig'))g.gather(u,g.nearestResource(u,'oil'))
 }
 if(dock&&!count('tanker')){g.train(dock,'tanker');return}
 if(g.age(1)<2||cash.oil<80)return;
 if(dock&&count('warship')<2&&g.train(dock,'warship'))return;
 if(!g.has(1,'refinery'))coast('refinery');else if(dock)g.train(dock,'keel')
}
