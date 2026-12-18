import {distance,freeNear,tileDistance} from './map.js';

// The chapter uses the same economy as skirmish, with scripted reinforcements.
export function setupChapter(g){
 if(g.chapter===3){setupBlockade(g);return}
 if(g.chapter===2){setupCrossing(g);return}
 const tower=g.addBuilding(0,'tower',19+g.dx,12+g.dy,true);
 tower.beacon=true;tower.hp=tower.maxHp={easy:1120,normal:960,hard:960}[g.difficulty];
 g.mission={x:tower.x,y:tower.y,towerId:tower.id,radius:2.72,guards:0,lit:0,elapsed:0,wave:0};
 g.addUnit(0,'hero',16.5+g.dx,15.5+g.dy);
 for(const y of [15.5,16.5])g.addUnit(0,g.orcs[0]?'spear':'ranger',(g.fortified?17.5:15.5)+g.dx,y+g.dy);
}
function wave(g,m){
 const red=g.orcs[1],foot=red?'raider':'guard',ranged=red?'spear':'ranger',heavy=red?'cyclops':'rider';
 const types=[[foot,foot,ranged],[foot,ranged,foot,ranged],[heavy,foot,ranged,foot,'catapult']][m.wave];
 if(g.difficulty==='easy')types.pop();
 if(g.difficulty==='normal'&&m.wave)types.splice(3,1);
 if(g.difficulty==='hard'&&m.wave===2)types.push(heavy);
 const spots=freeNear(g,31.5+g.dx,17.5+g.dy).map(g.center).filter(p=>p.x>=30+g.dx&&!g.units.some(u=>distance(p,u)<.9));
 m.wave++;
 for(const [i,id] of types.entries()){
  const p=spots[i];if(!p)break;
  const u=g.addUnit(1,id,p.x,p.y);u.wave=m.wave;g.move(u,m.x,m.y,true)
 }
 g.note((['烽火已燃！第一波敵軍抵達東岸','第二波敵軍正在過橋','最後一波！守住烽火臺'])[m.wave-1]);
 g.onEffect({kind:'ready',cue:'alarm',x:m.x,y:m.y})
}
export function chapterStep(g,dt){
 if(g.chapter===3){blockadeStep(g);return}
 if(g.chapter===2){crossingStep(g,dt);return}
 const m=g.mission,tower=g.buildings.find(b=>b.id===m.towerId);
 if(!tower){g.end='defeat';return}
 if(!g.hall(1)){g.end='victory';m.conquest=true;return}
 if(!m.wave){
  m.guards=g.units.filter(u=>!u.team&&g.nav(u.type)===g&&u.type!=='worker'&&distance(u,m)<=m.radius).length;
  m.lit=m.guards>=2?Math.min(5,m.lit+dt):0;
  if(m.lit>=5)wave(g,m);
  return
 }
 m.elapsed+=dt;
 if(m.wave<3&&m.elapsed>=m.wave*30)wave(g,m);
 if(g.tick%15===0)for(const u of g.units){
  if(!u.team&&u.order==='idle'&&u.type!=='worker'&&distance(u,m)<4.5){
   const attacker=g.units.find(v=>v.wave&&v.target===tower&&distance(v,m)<6.6&&g.visible(v));
   if(attacker)g.attack(u,attacker)
  }
  if(!u.wave||u.order==='attack')continue;
  if((u.order==='idle'||u.type==='catapult')&&g.visible(tower,1)&&g.canHit(u,tower))g.attack(u,tower);
  else if(u.order==='idle')g.move(u,tower.x,tower.y,true)
 }
 if(m.elapsed>=90){
  for(const y of [10.5,11.5,12.5]){const p=freeNear(g,16.5+g.dx,y+g.dy).map(g.center).find(p=>!g.units.some(u=>distance(p,u)<.85));if(p)g.addUnit(0,g.orcs[0]?'cyclops':'rider',p.x,p.y)}
  g.end='victory'
 }
}

// Chapter II. The west bank is home. The standard can pass from one escort
// to another only after being dropped. It does not reveal unexplored terrain.
function setupCrossing(g){
 g.mission={x:25.5+g.dx,y:13.5+g.dy,radius:1.85,lit:0,carrier:0,phase:'seek',guards:0,raid:0,recovered:0,limit:0};
 const red=g.orcs[0];
 for(const [type,x,y] of [['hero',16.5,15.5],[red?'cyclops':'rider',g.fortified?17.5:15.5,16.5],[red?'spear':'ranger',g.fortified?17.5:15.5,15.5],[red?'spear':'ranger',16.5,13.5]])g.addUnit(0,type,x+g.dx,y+g.dy);
 const defenders=[[red?'guard':'raider',25.5,11.5],[red?'ranger':'spear',24.5,14.5],[red?'guard':'raider',26.5,14.5],[red?'rider':'cyclops',25.5,15.5]];
 for(const [type,x,y] of defenders.slice(0,{easy:2,normal:3,hard:4}[g.difficulty]))g.addUnit(1,type,x+g.dx,y+g.dy)
}
function pursuit(g,m){
 const red=g.orcs[1];
 for(const [i,[x,y]] of [[30.5,9.5],[31.5,24.5]].entries()){
  const spots=freeNear(g,x+g.dx,y+g.dy,4).map(g.center).filter(p=>p.x>=30+g.dx&&g.units.every(u=>distance(u,p)>.85));
  const ids=[red?'raider':'guard',red?'spear':'ranger',red?'cyclops':'rider'];
  const n={easy:1,normal:2,hard:3}[g.difficulty];
  for(const [k,type] of ids.slice(0,n).entries()){
   if(!spots[k])continue;
   const u=g.addUnit(1,type,spots[k].x,spots[k].y);u.hunter=true;
   g.move(u,25.5+g.dx,(i?24.5:9.5)+g.dy,true)
  }
 }
 m.raid++;g.onEffect({kind:'ready',cue:'alarm',x:m.x,y:m.y})
}
function crossingStep(g,dt){
 const m=g.mission;
 if(!g.hall(1)){m.conquest=true;g.end='victory';return}
 if(m.limit&&g.t>=m.limit){g.end='defeat';return}
 if(m.carrier){
  const u=g.units.find(u=>u.id===m.carrier);
  if(!u){
   m.phase='recover';m.carrier=0;m.lit=0;g.note('旗手倒下！派地面戰士回金圈撿起軍旗')
  }else{
   m.x=u.x;m.y=u.y;
   if(g.fortified?tileDistance(u,g.hall(0))<1.55:distance(u,g.hall(0))<3.12){g.end='victory';return}
  }
 }else{
  const troops=g.units.filter(u=>!u.team&&u.type!=='worker'&&g.nav(u.type)===g&&distance(u,m)<=m.radius);
  m.guards=troops.length;
  m.lit=troops.length?m.lit+dt:0;
  if(m.lit>0&&!m.raid){pursuit(g,m);g.note('敵軍從兩座橋趕來！堅守金圈 12 秒')}
  if(m.lit>=(m.limit?1:12)){
   const holder=troops.sort((a,b)=>b.hp-a.hp)[0];
   m.carrier=holder.id;m.phase='carry';m.x=holder.x;m.y=holder.y;
   if(!m.limit){m.limit=g.t+{easy:120,normal:90,hard:65}[g.difficulty];g.onEffect({kind:'ready',cue:'ready',x:m.x,y:m.y})}
   else m.recovered++;
   g.note('已奪旗！點上方任務選旗手，再右鍵點西岸主堡')
  }
 }
 if(m.raid&&g.tick%15===0)for(const u of g.units){
  if(!u.hunter||u.order==='attack')continue;
  const carrier=g.units.find(v=>v.id===m.carrier);
  if(carrier&&g.visible(carrier,1))g.attack(u,carrier);
  else if(u.order==='idle')g.move(u,(m.limit?13.5:25.5)+g.dx,(m.limit?16.5:13.5)+g.dy,true)
 }
}

function setupBlockade(g){
 g.addBuilding(0,'mill',11+g.dx,12+g.dy,true);g.research(0,'age2');
 const dock=g.addBuilding(0,'dock',19+g.dx,17+g.dy,true);
 const vessel=g.addUnit(0,'tanker',21.5+g.dx,17.5+g.dy);
 g.addUnit(0,g.orcs[0]?'spear':'ranger',20.5+g.dx,15.5+g.dy);
 const field=g.resources.find(o=>o.type==='oil');
 g.mission={x:field.x,y:field.y,dock:dock.id,ship:vessel.id,goal:{easy:200,normal:280,hard:360}[g.difficulty],raiders:[],wave:0,launched:false,due:0};
}
function blockadeStep(g){
 const m=g.mission,oil=g.record[0].oil;
 if(!g.buildings.find(b=>b.id===m.dock)){g.end='defeat';return}
 if(!g.hall(1)){g.end='victory';m.conquest=true;return}
 if(g.units.some(u=>!u.team&&u.type==='warship'))m.launched=true;
 if(!m.due&&(oil>=80||g.t>48)){
  m.due=g.t+13;
  g.note('敵艦即將進入北河道，請選船塢建造戰艦！');
  g.onEffect({kind:'ready',cue:'alarm',x:20+g.dx,y:18+g.dy})
 }
 const waves=g.difficulty==='hard'?2:1;
 if(m.due&&g.t>=m.due&&m.wave<waves){
  const entry=m.wave?[25,30]:[25,4];
  const p=freeNear(g.water,entry[0]+g.dx,entry[1]+g.dy,3).map(g.center).find(p=>g.units.every(u=>distance(p,u)>.9));
  if(p){
   const ship=g.addUnit(1,'warship',p.x,p.y);
   ship.hp=ship.maxHp=g.difficulty==='easy'?115:205;
   m.raiders.push(ship.id);m.wave++;m.due=g.t+25;
   g.note(m.wave===1?'封鎖艦從北方駛入！':'第二艘封鎖艦從南方駛入！')
  }
 }
 m.raiders=m.raiders.filter(id=>g.units.some(u=>u.id===id));
 if(g.tick%15===0)for(const u of g.units)if(m.raiders.includes(u.id)&&u.order==='idle')g.move(u,21.5+g.dx,18.5+g.dy,true);
 if(oil>=m.goal&&m.launched&&m.wave===waves&&!m.raiders.length)g.end='victory'
}
