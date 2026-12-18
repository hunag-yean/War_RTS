import {geometry,clearance,UNIT,BUILD,nameOf,clamp,distance,around,tileDistance,faceToward,makeMap,freeNear,pickNine,findPath} from './map.js';
export * from './map.js';
import {Battalion} from './systems.js';
import {Combat} from './combat.js';
import {opponent} from './opponent.js';
import {setupChapter,chapterStep} from './mission.js';
import {addOil,seaGrid,extract,sailing,unload,oilSource} from './sea.js';
// Separation moves many bodies repeatedly. Keep a local grid for these
// passes only. Preserve the original square query and unit-array order.
function separationGrid(units,width){
 const radius=1.65,stride=Math.ceil(width/radius)+2,cells=[],keys=[],hits=[];
 const key=u=>Math.floor(u.y/radius)*stride+Math.floor(u.x/radius);
 function move(i){
  const next=key(units[i]),old=keys[i];
  if(next===old)return;
  if(old!==undefined)cells[old].delete(i);
  (cells[next]??=new Set()).add(i);keys[i]=next
 }
 for(let i=0;i<units.length;i++)move(i);
 return {move,after(i){
  const a=units[i],k=keys[i];hits.length=0;
  for(let row=k-stride;row<=k+stride;row+=stride){
   for(let n=row-1;n<=row+1;n++){
    const cell=cells[n];if(!cell)continue;
    for(const j of cell)if(j>i){
     const b=units[j];
     if(b.x>=a.x-radius&&b.x<=a.x+radius&&b.y>=a.y-radius&&b.y<=a.y+radius)hits.push(j)
    }
   }
  }
  return hits.sort((a,b)=>a-b)
 }}
}
export class Game extends Combat {
 constructor(difficulty='normal',onMessage=()=>{},onEffect=()=>{},red=false,drill=false,board='valley',story=false,large=false,fortified=large){
  super();this.chapter=story===3?3:story===2?2:story?1:0;this.board=this.chapter===3?'valley':this.chapter===2?'delta':story?'frost':board;this.tactics={raids:0,known:[],orders:[],lanes:[]};if(story)drill=false;
  this.corps=new Battalion();this.fortified=!!fortified;
  const grid=geometry(!!large,this.chapter);Object.assign(this,grid);
  this.configure(red);this.isDrill=drill;
  this.difficulty=difficulty;this.onMessage=onMessage;this.onEffect=onEffect;
  this.t=0;this.tick=0;this.end=null;this.id=1;this.rev=0;
  this.units=[];this.buildings=[];this.resources=[];this.effects=[];this.messages=[];
  this.banks=[{gold:600,wood:350,oil:0},{gold:600,wood:350,oil:0}];
  this.nextRaid={easy:180,normal:110,hard:60}[difficulty];
  this.fog=[new Uint8Array(this.W*this.H),new Uint8Array(this.W*this.H)];
  this.record=[0,1].map(()=>({gold:0,wood:0,oil:0,trained:0,built:0,kills:0,razed:0,losses:0,casts:0}));this.since=0;
  this.treeVersion=0;this.known=new Map();this.solid=new Uint8Array(this.W*this.H);
  this.loading=true;makeMap(this);this.loading=false;this.rebuild();
  const domain=fly=>{
   const solid=new Uint8Array(this.W*this.H);
   if(!fly)for(let i=0;i<solid.length;i++)solid[i]=+!['bridge','water'].includes(this.map[Math.floor(i/this.W)][i%this.W]);
   return {...grid,fortified:this.fortified,solid,blocked:(x,y)=>!this.inside(x,y)||!!solid[this.cell(x,y)]}
  };
  this.water=domain(false);this.air=domain(true);
  addOil(this);seaGrid(this);
  if(drill)this.drill();else if(story)setupChapter(this);
  this.vision();
  if(drill)for(const [i,u] of this.units.filter(u=>!u.team&&u.type==='worker').entries())this.gather(u,this.nearestResource(u,i<2?'gold':'wood'));
 }
 nav(type){return type==='flier'?this.air:(type==='warship'||type==='tanker')?this.water:this}
 note(s){this.messages.unshift(s);this.messages.length=Math.min(this.messages.length,6);this.onMessage(s)}
 addResource(type,gx,gy,w,h,amount){
  this.resources.push({id:this.id++,kind:'resource',type,gx,gy,w,h,x:gx+w/2,y:gy+h/2,amount});
 }
 addUnit(team,type,x,y){
  const d=UNIT[type],u={id:this.id++,kind:'unit',team,type,x,y,hp:d.hp,maxHp:d.hp,order:'idle',target:null,path:[],cd:0,repath:0,work:0,carry:0,carryType:null,heading:team?4:0,face:team?-1:1,stride:0,up:false,flash:0,swing:0,wait:0};
  Object.assign(u,{orc:this.orcs[team],elite:['rider','cyclops'].includes(type)&&this.studies[team].has('elite'),xp:0,mana:100,spellUntil:0,stun:0,haste:0,ward:0,aura:0});
  this.units.push(u);return u;
 }
 footprint(type){return type==='hall'&&this.fortified?{...BUILD.hall,w:5,h:5}:BUILD[type]}
 addBuilding(team,type,gx,gy,ready=false){
  const d=this.footprint(type),b={id:this.id++,kind:'building',team,type,gx,gy,w:d.w,h:d.h,x:gx+d.w/2,y:gy+d.h/2,hp:ready?d.hp:Math.ceil(d.hp*.18),maxHp:d.hp,progress:ready?1:0,queue:[],rally:null,cd:0,flash:0};
  b.orc=this.orcs[team];b.age=1;this.buildings.push(b);
  this.effects=this.effects.filter(e=>e.kind!=='ruin'||Math.abs(e.x-b.x)>=(e.w+b.w)/2||Math.abs(e.y-b.y)>=(e.h+b.h)/2);
  if(!this.loading)this.rebuild();return b;
 }
 rebuild(){
  const line=this.buildings.filter(b=>b.hp>0&&(b.type==='wall'||b.type==='gate'));
  this.defenses=line;
  const cells=new Set(line.map(b=>this.cell(b.x,b.y)));
  for(const b of line){
   const x=b.gx,y=b.gy;
   b.vertical=cells.has(this.cell(x,y+1))||cells.has(this.cell(x,y-1));
  }
  seaGrid(this);this.rev++;this.solid.fill(0);
  for(let y=0;y<this.H;y++)for(let x=0;x<this.W;x++)if(['water','rock'].includes(this.map[y][x]))this.solid[this.cell(x,y)]=1;
  for(const o of [...this.buildings,...this.resources])if((o.hp>0||o.amount>0)&&!(o.type==="gate"&&o.open))
   for(let j=o.gy;j<o.gy+o.h;j++)for(let i=o.gx;i<o.gx+o.w;i++)this.solid[this.cell(i,j)]=1;
  // A diagonal move requires both adjacent cells. Four-way components thus
  // cover the same reachable cells as the eight-way A* search.
  this.regions=new Int32Array(this.W*this.H);
  for(let i=0;i<this.W*this.H;i++){
   if(this.solid[i]||this.regions[i])continue;
   const stack=[i];this.regions[i]=i+1;
   while(stack.length){
    const at=stack.pop(),x=at%this.W;
    for(const next of [at-this.W,at+this.W,x?at-1:-1,x<this.W-1?at+1:-1]){
     if(next<0||next>=this.W*this.H||this.solid[next]||this.regions[next])continue;
     this.regions[next]=i+1;stack.push(next);
    }
   }
  }
 }
 reachable(u,i){const zone=this.nav(u.type);if(zone!==this)return !zone.solid[i];return this.regions[i]!==0&&this.regions[i]===this.regions[this.cell(u.x,u.y)]}
 vision(){
  for(const f of this.fog)for(let i=0;i<f.length;i++)if(f[i]===2)f[i]=1;
  for(const u of [...this.units,...this.buildings]){
   if(u.hp<=0)continue;
   const r=u.progress<1?3:({hall:10.6,tower:9,farm:6.6,barracks:7.2,worker:6.1,flier:10,warship:8.5,spear:8.5,ranger:8.5,catapult:8.1}[u.type]||7.3);
   for(let y=Math.max(0,Math.floor(u.y-r));y<=Math.min(this.H-1,Math.floor(u.y+r));y++)
    for(let x=Math.max(0,Math.floor(u.x-r));x<=Math.min(this.W-1,Math.floor(u.x+r));x++)
     if((x+.5-u.x)**2+(y+.5-u.y)**2<=r*r)this.fog[u.team][this.cell(x,y)]=2;
  }
  // Scouts of both armies report the northern crossing for the opening 30 s.
  if(this.atFord&&this.t<30){
   for(let y=-9;y<=9;y++)for(let x=-10;x<=10;x++)if(this.large||x*x+y*y<=90){
    const i=this.cell(this.dx+24+x,this.dy+13+y);this.fog[0][i]=this.fog[1][i]=2
   }
  }
  // Only scout reports change remembered terrain. Mobile enemies leave no markers.
  for(const o of this.resources)if(this.visible(o)){
   if(o.type==='wood'&&!!this.known.get(o.id)!==!!o.amount)this.treeVersion++;
   if((o.type==='gold'||o.type==='oil')&&this.known.get(o.id)!==o.amount&&(!o.amount||!this.known.has(o.id)))this.treeVersion++;
   this.known.set(o.id,o.amount)
  }
 }
 visible(o,team=0){
  if(o.team===team)return true;
  if(o.kind==='unit')return this.fog[team][this.cell(o.x,o.y)]===2;
  for(let y=o.gy;y<o.gy+o.h;y++)for(let x=o.gx;x<o.gx+o.w;x++)if(this.fog[team][this.cell(x,y)]===2)return true;
  return false;
 }
 hall(t){return this.buildings.find(b=>b.team===t&&b.type==='hall'&&b.hp>0)}
 population(t){return this.units.filter(u=>u.team===t&&u.hp>0).length}
 capacity(t){return 6+this.buildings.filter(b=>b.team===t&&b.type==='farm'&&b.progress===1&&b.hp>0).length*6}
 blocked(x,y){return !this.inside(x,y)||!!this.solid[this.cell(x,y)]}
 canPlace(type,x,y,team=0,debug=false){
  let d=this.footprint(type);if(!d||type==='rig')return false;
  for(let j=y;j<y+d.h;j++)for(let i=x;i<x+d.w;i++)
   if(!this.inside(i,j)||(!debug&&this.fog[team][this.cell(i,j)]!==2)||this.blocked(i,j)||this.map[j][i]==='bridge'||this.units.some(u=>u.type!=='flier'&&Math.floor(u.x)===i&&Math.floor(u.y)===j))return false;
  if(this.buildings.some(b=>b.open&&b.type==='gate'&&b.hp>0&&b.gx>=x&&b.gx<x+d.w&&b.gy>=y&&b.gy<y+d.h))return false;
  const site={gx:x,gy:y,w:d.w,h:d.h};
  if((type==='dock'||type==='refinery')&&!around(this.water,site,.51).some(i=>this.map[Math.floor(i/this.W)][i%this.W]==='water'))return false;
  return around(this,site).length>0;
 }
 wallPlan(a,b){
  const x=Math.floor(a.x),y=Math.floor(a.y),dx=Math.floor(b.x)-x,dy=Math.floor(b.y)-y;
  const horizontal=Math.abs(dx)>=Math.abs(dy),n=Math.min(8,1+Math.max(Math.abs(dx),Math.abs(dy)));
  return Array.from({length:n},(_,i)=>({x:x+(horizontal?Math.sign(dx)*i:0),y:y+(horizontal?0:Math.sign(dy)*i)}))
 }
 // Reserve the entire line before charging. Flood-fill the proposed terrain
 // so a wall cannot strand its builders on the wrong side midway through.
 buildWall(workers,a,b){
  const lead=workers[0];if(!lead||lead.type!=='worker'||lead.hp<=0)return '請選取工人';
  const t=lead.team,plan=this.wallPlan(a,b),n=this.tech[t].wall,bank=this.banks[t];
  if(plan.length*n.wood>bank.wood||plan.length*n.gold>bank.gold)return '整段城牆需要 '+plan.length*n.gold+' 金、'+plan.length*n.wood+' 木';
  if(!plan.every(p=>this.canPlace('wall',p.x,p.y,t)))return '城牆需要連續空地，不能蓋在橋上或部隊腳下';
  const solid=this.solid.slice(),visited=new Set(),stack=[this.cell(lead.x,lead.y)];
  for(const p of plan)solid[this.cell(p.x,p.y)]=1;
  while(stack.length){
   const k=stack.pop();if(solid[k]||visited.has(k))continue;
   visited.add(k);
   if(k>=this.W)stack.push(k-this.W);
   if(k+this.W<solid.length)stack.push(k+this.W);
   if(k%this.W)stack.push(k-1);
   if(k%this.W<this.W-1)stack.push(k+1)
  }
  if(!plan.every(p=>around(this,{gx:p.x,gy:p.y,w:1,h:1}).some(i=>visited.has(i))))return '工人無法到達整段城牆';
  this.spend(t,n,plan.length);
  this.loading=true;
  const sites=plan.map(p=>this.addBuilding(t,'wall',p.x,p.y));
  this.loading=false;this.rebuild();
  const crew=workers.filter(u=>u.team===t&&u.hp>0&&u.type==='worker'&&visited.has(this.cell(u.x,u.y)));
  for(let i=0;i<crew.length;i++){
   const u=crew[i],start=Math.floor(i*sites.length/crew.length);
   const tasks=sites.slice(start).concat(sites.slice(0,start));
   if(this.assist(u,tasks[0]))u.wallJobs=tasks.slice(1).map(b=>b.id)
  }
  if(!t)this.note('城牆動工 · '+sites.length+' 段');
  return ''
 }
 toggleGate(b){
  if(b?.type!=='gate'||b.hp<=0||b.progress!==1)return '城門尚未完工';
  if(b.open&&this.units.some(u=>u.hp>0&&this.nav(u.type)===this&&tileDistance(u,b)<(u.type==='cyclops'?.36:.27)))return '門下有部隊，請先移開';
  b.open=!b.open;this.rebuild();return ''
 }
 reinforce(b){
  if(!b||b.hp<=0||b.progress!==1||!['wall','tower','gate'].includes(b.type)||b.beacon||b.reinforced)return false;
  const bank=this.banks[b.team];if(bank.gold<30||bank.wood<35)return false;
  bank.gold-=30;bank.wood-=35;b.reinforced=true;b.hp+=150;b.maxHp+=150;return true
 }
 path(u,x,y){let o=this.buildings.find(b=>b.x===x&&b.y===y);return findPath(this,u,o?around(this,o):freeNear(this,x,y).slice(0,1))}
 route(u,goals,avoid=false){
  let costs;
  if(avoid){
   costs=new Float32Array(this.W*this.H);
   for(const a of this.units)if(a!==u&&this.nav(a.type)===this.nav(u.type)){
    costs[this.cell(a.x,a.y)]+=a.path.length?.4:4;
    // Spread workers around a resource before they enter the last tile.
    if(a.path.length&&a.team===u.team&&a.type==='worker'&&u.type==='worker'){
     const dest=a.path[a.path.length-1];costs[this.cell(dest.x,dest.y)]+=3.3
    }
   }
  }
  u.path=findPath(this.nav(u.type),u,goals,costs);u.repath=.52;u.rev=this.rev;u.wait=0;
  return !!u.path.length;
 }
 move(u,x,y,attackMove=false){
  if(u.kind!=='unit'||!this.inside(x,y))return;
  const nav=this.nav(u.type),direct=this.cell(x,y);
  const n=this.reachable(u,direct)?direct:freeNear(nav,x,y,nav===this.water?this.W:6).find(i=>this.reachable(u,i));if(n===undefined)return;
  this.stop(u);u.order=attackMove?'attackmove':'move';u.goal=this.center(n);
  this.route(u,[n]);
 }
 // Project the requested formation onto reachable tiles. Melee units take
 // the forward ranks, artillery and casters the rear. Reserve every berth.
 deploy(squad,p,attack,nav,spots){
  const n=squad.length,shape=this.formationStyle;
  const mean={x:squad.reduce((s,u)=>s+u.x,0)/n,y:squad.reduce((s,u)=>s+u.y,0)/n};
  const bearing=Math.round(Math.atan2(p.y-mean.y,p.x-mean.x)*4/Math.PI)*Math.PI/4;
  const fx=Math.cos(bearing),fy=Math.sin(bearing),slots=[];
  const stride=squad.some(u=>u.type==='cyclops')?1.8:1.18;
  const cols=Math.ceil(Math.sqrt(n)),rows=Math.ceil(n/cols);
  for(let i=0;i<n;i++){
   const row=Math.floor(i/cols),side=Math.ceil(i/2),count=Math.min(cols,n-row*cols);
   const across=shape==='line'?i-(n-1)/2:shape==='wedge'?side*(i%2?-1:1):i%cols-(count-1)/2;
   const forward=shape==='line'?0:shape==='wedge'?Math.floor(n/2)*.5-side:(rows-1)*.5-row;
   slots.push({x:p.x+(fx*forward-fy*across)*stride,y:p.y+(fy*forward+fx*across)*stride,forward})
  }
  const used=[],orders=[];
  const rank=u=>['catapult','cleric','shaman','worker'].includes(u.type)?2:this.range(u)>2?1:0;
  for(const slot of slots){
   let best,score=Infinity;
   for(const i of spots){
    const at=this.center(i),crowded=used.some(d=>distance(d,at)<stride*.81);
    const cost=(at.x-slot.x)**2+(at.y-slot.y)**2+(crowded?9:0);
    if(cost<score){score=cost;best=i}
   }
   if(best===undefined)break;
   const dest=this.center(best),rel={x:mean.x+dest.x-p.x,y:mean.y+dest.y-p.y};
   squad.sort((a,b)=>(shape==='line'?0:(rank(a)-rank(b))*32)+distance(a,rel)-distance(b,rel));
   orders.push([squad.shift(),dest]);used.push(dest);spots.splice(spots.indexOf(best),1)
  }
  const costs=new Float32Array(this.W*this.H);
  for(const a of this.units)if(this.nav(a.type)===nav&&!a.path.length)costs[this.cell(a.x,a.y)]=1.25;
  for(const [u,dest] of orders){
   const route=findPath(nav,u,[this.cell(dest.x,dest.y)],costs);
   if(!route.length)continue;
   this.stop(u);u.order=attack?'attackmove':'move';u.goal=dest;
   u.path=route;u.repath=.45;u.rev=this.rev;
   for(const point of route){
    const j=this.cell(point.x,point.y);costs[j]=Math.min(2,costs[j]+.29)
   }
  }
 }
 formation(arr,p,attack=false){
  const squad=pickNine(arr);if(!squad.length)return;
  const regions=new Map();
  for(const u of squad){
   const id=this.nav(u.type)===this?this.regions[this.cell(u.x,u.y)]:u.type;
   if(!regions.has(id))regions.set(id,[]);
   regions.get(id).push(u);
  }
  if(regions.size>1){for(const group of regions.values())this.formation(group,p,attack);return}
  const nav=this.nav(squad[0].type);
  let spots=freeNear(nav,p.x,p.y).filter(i=>this.reachable(squad[0],i));
  if(nav===this.water&&spots.length<squad.length)spots=freeNear(nav,p.x,p.y,this.W);
  if(squad.length>1&&['box','line','wedge'].includes(this.formationStyle)){
   if(spots.length<squad.length)spots=freeNear(nav,p.x,p.y,12).filter(i=>this.reachable(squad[0],i));
   return this.deploy(squad,p,attack,nav,spots)
  }
  // Assign farthest slots first, using members on the same side of the formation.
  const chosen=[];
  const spread=squad.some(o=>o.type==='cyclops');
  const gap=!this.fortified||squad.every(o=>o.type==='cyclops')?1.5:1.38;
  for(const i of spots){
   if(!spread||chosen.every(k=>distance(this.center(k),this.center(i))>=gap))chosen.push(i);
   if(chosen.length===squad.length)break
  }
  if(chosen.length<squad.length)for(const i of spots)if(chosen.length<squad.length&&!chosen.includes(i))chosen.push(i);
  const mean={x:squad.reduce((a,u)=>a+u.x,0)/squad.length,y:squad.reduce((a,u)=>a+u.y,0)/squad.length};
  chosen.sort((a,b)=>distance(this.center(b),mean)-distance(this.center(a),mean));
  for(const idx of chosen){
   const dest=this.center(idx),rel={x:dest.x-p.x+mean.x,y:dest.y-p.y+mean.y};
   squad.sort((a,b)=>distance(a,rel)-distance(b,rel));
   this.move(squad.shift(),dest.x,dest.y,attack);
  }
 }
 stop(u){delete u.wallJobs;u.wind=null;u.effort=0;u.resume=null;u.anchor=null;u.order='idle';u.target=null;u.path=[];u.goal=null;u.wait=0;u.work=0;u.lastSeen=null}
 idleWorkers(t=0){return this.units.filter(u=>u.team===t&&u.hp>0&&u.type==='worker'&&u.order==='idle')}
 // One deliberate command. Never reassign a worker who already has a job.
 dispatch(){
  const count={gold:0,wood:0},added={gold:0,wood:0};
  for(const u of this.units)if(!u.team&&u.type==='worker'&&u.resource&&['gather','return'].includes(u.order))count[u.resource.type]++;
  const idle=this.idleWorkers(),hall=this.hall(0);
  if(!hall)return added;
  const mines=this.resources.filter(r=>r.type==='gold'&&r.amount&&this.visible(r));
  const best=u=>Math.min(...mines.map(r=>distance(u,r)),1e4);
  idle.sort((a,b)=>best(a)-best(b));
  for(const u of idle){
   const kind=count.gold<=count.wood?'gold':'wood';
   for(const type of [kind,kind==='gold'?'wood':'gold']){
    // Include the return trip when choosing a reachable resource.
    const resource=this.nearestResource(u,type,null,hall);
    if(resource&&this.gather(u,resource)){count[type]++;added[type]++;break}
   }
  }
  return added
 }
 rallyAt(b,p,resource){
  if(b.type==='dock'&&resource?.type==='rig'&&resource.team===b.team)resource=this.resources.find(r=>r.id===resource.seam);
  const job=(b.type==='hall'&&resource?.type!=='oil'||b.type==='dock'&&resource?.type==='oil')&&resource?.kind==='resource'&&resource.amount&&this.visible(resource,b.team);
  b.rally=job?{x:resource.x,y:resource.y,resource}:{x:p.x,y:p.y};
  return job?resource.type:null
 }
 finishSite(u){
  const jobs=u.wallJobs;
  while(jobs?.length){
   const id=jobs.shift(),site=this.defenses.find(o=>o.id===id&&o.hp>0&&o.progress<1&&o.team===u.team);
   if(site&&this.assist(u,site)){u.wallJobs=jobs;return}
  }
  const r=u.resume;
  this.stop(u);
  if(!r)return;
  const next=r.amount?r:this.nearestResource(u,r.type);
  if(next&&this.gather(u,next))return;
  if(u.carry)this.returnCargo(u)
 }
 nearestResource(u,type,exclude=null,hall=null){
  if(type==='oil')return u.type==='tanker'?oilSource(this,u):undefined;
  return this.resources.filter(r=>r!==exclude&&r.type===type&&r.amount>0&&this.visible(r,u.team)&&around(this,r).some(i=>this.reachable(u,i)))
   .sort((a,b)=>distance(a,u)-distance(b,u)+(hall?1.5*(distance(a,hall)-distance(b,hall)):0))[0];
 }
 gather(u,r){
  if(r?.type==='oil')return extract(this,u,r);
  if(u.type!=='worker'||!r||r.amount<=0)return false;
  if(r.type==='wood'&&!around(this,r).some(i=>this.reachable(u,i))){
   const edge=this.resources.filter(o=>o.type==='wood'&&o.amount&&distance(o,r)<7&&this.visible(o,u.team)&&around(this,o).length)
     .sort((a,b)=>distance(a,r)+distance(a,u)*.45-distance(b,r)-distance(b,u)*.45);
   r=edge.find(o=>findPath(this,u,around(this,o)).length);
   if(!r)return false;
  }
  if(!around(this,r).some(i=>this.reachable(u,i)))return false;
  this.stop(u);u.resource=r;
  if(u.carry){this.returnCargo(u);return true}
  u.order='gather';if(!this.route(u,around(this,r),true)){this.stop(u);return false}return true;
 }
 returnCargo(u,port){
  if(u.type==='tanker'){if(u.carry)return unload(this,u,port);return}
  let h=this.hall(u.team);if(!h){this.stop(u);return}
  delete u.wallJobs;u.wind=null;u.resume=null;u.effort=0;u.order='return';u.target=h;this.route(u,around(this,h),true);
 }
 attack(u,target,keep=false){
  if(u.kind!=='unit'||!target||target.team===u.team||!this.visible(target,u.team))return;
  if(!this.canHit(u,target))return;
  if(!keep)u.goal=null;
  delete u.wallJobs;u.wind=null;u.resume=null;u.effort=0;
  u.order='attack';u.target=target;u.path=[];u.repath=0;u.lastSeen={x:target.x,y:target.y};
 }
 assist(u,b){
  if(u.type!=='worker'||b.type==='rig'||u.team!==b.team||b.progress>=1||b.hp<=0)return false;
  const points=around(this,b);if(!points.some(i=>this.reachable(u,i)))return false;
  const resume=['gather','return'].includes(u.order)?u.resource:u.resume;
  this.stop(u);u.resume=resume;u.order='build';u.target=b;
  return this.route(u,points,true)
 }
 closestEnemy(o,r){
  let best=null,limit=r;
  for(const e of this.indexed?this.corps.nearby(o,r):[...this.units,...this.buildings]){
   if(e.team===o.team||e.hp<=0||!this.canHit(o,e))continue;
   let d=tileDistance(o,e);
   if(d<=limit&&this.visible(e,o.team)){limit=d;best=e}
  }
  return best;
 }

 // Local separation. On narrow lanes brake only for the agent in front.
 walkable(x,y,u,r=.26){
  const nav=this.nav(u.type);
  if(u.type==='cyclops')r=Math.max(.35,r);
  return !nav.blocked(x-r,y-r)&&!nav.blocked(x-r,y+r)&&!nav.blocked(x+r,y-r)&&!nav.blocked(x+r,y+r);
 }
 follow(u,dt){
  const p=u.path[0];if(!p)return;
  if(this.nav(u.type).blocked(p.x,p.y)){u.path=[];u.repath=0;return}
  const dx=p.x-u.x,dy=p.y-u.y,d=Math.hypot(dx,dy);
  if(d<.055){u.path.shift();return}
  let vx=dx/d,vy=dy/d,speed=UNIT[u.type].speed;
  for(const v of this.indexed?this.corps.nearby(u,1.83):this.units){
   if(v.kind!=='unit'||v===u||this.nav(v.type)!==this.nav(u.type))continue;
   const x=v.x-u.x,y=v.y-u.y,dist=Math.hypot(x,y);
   const space=clearance(u)+clearance(v);
   if(dist>space+.32||dist<.001)continue;
   const forward=(x*vx+y*vy)/dist;
   if(forward<=.26)continue;
   const lateral=(x*vy-y*vx)/dist;
   const parallel=v.path.length&&((v.path[0].x-v.x)*vx+(v.path[0].y-v.y)*vy)>.05;
   if(parallel&&forward>.85){
    speed=Math.min(speed,Math.max(0,(dist-space)*12));
   }else{
    const side=Math.abs(lateral)<.05?1:Math.sign(lateral);
    let push=(space+.34-dist)*2.4*side;
    if(this.walkable(u.x-vy*push*.4,u.y+vx*push*.4,u)){let ox=vx;vx-=vy*push;vy+=ox*push}
   }
  }
  let step=Math.min(d,speed*dt)/Math.hypot(vx,vy),nx=u.x+step*vx,ny=u.y+step*vy;
  if(!this.walkable(nx,ny,u)){
   if(this.walkable(nx,u.y,u))ny=u.y;
   else if(this.walkable(u.x,ny,u))nx=u.x;
   else{nx=u.x;ny=u.y}
  }
  if(Math.hypot(nx-u.x,ny-u.y)>.004)faceToward(u,nx-u.x,ny-u.y);
  u.stride+=Math.hypot(nx-u.x,ny-u.y);
  if(d-distance(p,{x:nx,y:ny})<.005)u.wait+=dt;else u.wait=Math.max(0,u.wait-dt);
  u.x=nx;u.y=ny;
  if(distance(p,u)<(u.path.length>1?.27:.095))u.path.shift();
  if(!u.anchor||this.t-u.anchor.t>.85){
   if(u.anchor&&distance(u,u.anchor)<.2)u.wait=1;
   u.anchor={x:u.x,y:u.y,t:this.t};
  }
  if(u.wait>.72){u.path=[];u.repath=0;u.wait=0}
 }
 separate(){
  const largeGroup=this.units.length>=32;
  const grid=largeGroup&&separationGrid(this.units,this.W);
  for(let pass=0;pass<(this.fortified?10:3);pass++){
   let settled=true;
   for(let i=0;i<this.units.length;i++){
    const a=this.units[i],near=largeGroup?grid.after(i):this.units;
    for(let j=largeGroup?0:i+1;j<near.length;j++){
   const index=largeGroup?near[j]:j,b=this.units[index];
   let dx=b.x-a.x,dy=b.y-a.y,d=Math.hypot(dx,dy);
   const space=clearance(a)+clearance(b);
   if(d>=space-(this.fortified?.000001:0)||this.nav(a.type)!==this.nav(b.type))continue;
   if(space-d>.0003)settled=false;
   if(d<.00001){dx=.00001;dy=0;d=.00001}
   const x=dx/d*(space-d),y=dy/d*(space-d);
   let wa=.5;
   if(a.path.length&&!b.path.length)wa=.3;
   if(b.path.length&&!a.path.length)wa=.7;
   if(!this.walkable(b.x+x*(1-wa),b.y+y*(1-wa),b))wa=1;
   if(!this.walkable(a.x-x*wa,a.y-y*wa,a))wa=0;
   if(this.walkable(a.x-x*wa,a.y-y*wa,a)){a.x-=x*wa;a.y-=y*wa}
   if(this.walkable(b.x+x*(1-wa),b.y+y*(1-wa),b)){b.x+=x*(1-wa);b.y+=y*(1-wa)}
   if(largeGroup){grid.move(i);grid.move(index)}
    }
   }
   if(settled&&this.fortified)break
  }
 }
 impact(source,target,dmg,kind){
  if(target.hp<=0)return;
  dmg=Math.max(1,Math.round(dmg)-this.armor(target));target.hp-=dmg;
  if(target.hp<=0){
   if(target.kind==='unit'){this.record[target.team].losses++;this.reward(target)}
   if(source.team!=null&&source.team!==target.team)this.record[source.team][target.kind==='unit'?'kills':'razed']++
  }
  target.flash=.16;
  const dx=target.x-source.x,dy=target.y-source.y,mag=Math.hypot(dx,dy)||1;
  const heavy=source.type==='cyclops'||source.kind==='stone'||source.type==='hero';
  // Preserve the stronger impulse during simultaneous impacts. Accumulate the HP trail.
  const prev=target.recoil,age=prev?this.t-prev.at:Infinity;
  const loss=dmg+(age<.48?prev.loss*(1-age/.48):0);
  if(prev?.heavy&&!heavy&&age<.15)prev.loss+=dmg;
  else target.recoil={at:this.t,x:dx/mag,y:dy/mag,heavy,loss};
  const e={nx:dx/mag,ny:dy/mag,heavy,kind,x:target.x,y:target.y,tx:target.x,ty:target.y,life:kind==='blast'?.48:.19,max:kind==='blast'?.48:.19,team:source.team,actor:source.type||source.actor,area:source.kind==='stone'||(kind==='spark'&&['hero','cyclops','shaman'].includes(source.type))};
  e.braced=target.hp>0&&['guard','hero','rider'].includes(target.type)&&(target.order==='hold'||this.armor(target)>0);
  if(this.visible(target))this.onEffect(e);
  this.effects.push(e);
  if(this.visible(target)){
   this.effects.push({...e,kind:'hurt',amount:dmg,life:.65,max:.65});
   if(target.hp<=0){
    const fallen={...e,kind:target.kind==='building'?'collapse':'fall',life:.78,max:.78};
    if(target.kind==='unit'){
     fallen.figure={type:target.type,heading:target.heading,orc:target.orc,elite:target.elite};
     fallen.axis=Math.round(Math.atan2(dy,dx)*4/Math.PI)*Math.PI/4+(target.id%3-1)*.26
    }
    if(target.kind==='building'){
     fallen.life=fallen.max=1.05;
     this.effects.push({kind:'ruin',x:target.x,y:target.y,w:target.w,h:target.h,orc:target.orc,age:target.age,type:target.type,progress:target.progress,life:36,max:36})
    }
    this.effects.push(fallen);this.onEffect(fallen)
   }
  }
  if(target.hp<=0&&target.kind==='building'&&this.visible(target))this.note(nameOf(target)+' 已被摧毀');
 }
 effectsStep(dt){
  const live=this.effects;this.effects=[];
  for(const fx of live){
   fx.life-=dt;if(fx.life>0){this.effects.push(fx);continue}
   if(fx.kind==='bolt')this.impact(fx,fx.target,fx.dmg,'spark');
   if(fx.kind==='stone'){
    const p={x:fx.tx,y:fx.ty};
    for(const o of [...this.units,...this.buildings])if(o.hp>0&&o.team!==fx.team&&o.type!=='flier'&&tileDistance(p,o)<1.35)
     this.impact(fx,o,fx.dmg*(['wall','gate'].includes(o.type)?3:o.kind==='building'?2.5:1),'spark');
    const blast={...p,life:.47,max:.47,kind:'blast'};
    this.effects.push(blast);if(this.fog[0][this.cell(p.x,p.y)]===2)this.onEffect(blast);
   }
  }
 }
 buildingStep(b,dt){
  b.flash=Math.max(0,b.flash-dt);if(b.progress<1)return;
  b.cd-=dt;
  if(b.queue.length){
   const q=b.queue[0];q.left=Math.max(0,q.left-dt);
   if(!q.left)this.finish(b,q);
  }
  if(b.type==='tower'&&b.cd<=0){
   let e=this.closestEnemy(b,this.range(b));if(e)this.fire(b,e);
  }
 }
 workStep(u,dt){
  const o=u.order==='gather'?u.resource:u.target;
  if(u.order==='gather'&&(!o||!o.amount)){
   const next=this.nearestResource(u,o?.type);
   if(!next||!this.gather(u,next))this.stop(u);return;
  }
  if(u.order==='build'&&o?.progress===1){this.finishSite(u);return}
  if(!o||o.hp<=0){if(u.wallJobs)this.finishSite(u);else this.stop(u);return}
  if(tileDistance(u,o)>.92){
   if(!u.path.length&&u.repath<=0&&!this.route(u,around(this,o),true)){
    if(u.order==='gather'){
     const fallback=this.nearestResource(u,o.type,o);
     if(fallback&&this.gather(u,fallback))return
    }
    this.stop(u);return
   }
   this.follow(u,dt);return;
  }
  u.path=[];faceToward(u,o.x-u.x,o.y-u.y);
  if(u.order!=='return'){
   u.effort=(u.effort||0)+dt;
   if(u.effort>=.15&&u.cd<=0){
    u.swing=.24;u.cd=.66;
    if(this.visible(u)){
     const hit={building:u.order==='build',kind:o.type==='wood'?'chop':'strike',x:clamp(u.x,o.gx,o.gx+o.w),y:clamp(u.y,o.gy,o.gy+o.h),life:.34,max:.34};
     if(hit.kind==='chop'){hit.x=o.x;hit.y=o.y+.22}
     this.effects.push(hit);this.onEffect(hit)
    }
   }
  }
  if(u.order==='gather'){
   u.work+=dt;
   if(u.work>=1.65){
    u.work=0;u.carry=Math.min(32,o.amount);o.amount-=u.carry;u.carryType=o.type;
    if(!o.amount){
     this.rebuild();
     if(this.visible(o)){
      const fx={kind:o.type==='wood'?'timberfall':'cavein',life:.8,max:.8,x:o.x,y:o.y,id:o.id,side:u.x>o.x?-1:1};
      this.effects.push(fx);this.onEffect({...fx,kind:o.type==='gold'?'collapse':'chop'});
      if(o.type==='gold')this.note('金礦已枯竭，請確認採金路線')
     }
    }
    this.returnCargo(u);
   }
  }else if(u.order==='return'){
   this.banks[u.team][u.carryType]+=u.carry;this.record[u.team][u.carryType]+=u.carry;
   if(!u.team){
    const drop={kind:u.carryType,amount:u.carry,x:u.x,y:u.y,life:1.1,max:1.1};this.effects.push(drop);this.onEffect(drop)
   }
   u.carry=0;
   const r=u.resource?.amount?u.resource:this.nearestResource(u,u.carryType);
   if(!r||!this.gather(u,r))this.stop(u);
  }else{
   let inc=Math.min(1-o.progress,dt/BUILD[o.type].time);
   o.progress+=inc;o.hp=Math.min(o.maxHp,o.hp+o.maxHp*.82*inc);
   if(o.progress>=1){this.record[o.team].built++;o.completedAt=this.t;if(!o.team){this.note(nameOf(o)+' 施工完成');this.onEffect({kind:'ready',cue:'built',x:o.x,y:o.y})}this.finishSite(u)}
  }
 }
 unitStep(u,dt){
  const range=this.range(u);u.cd-=dt;u.repath-=dt;u.flash=Math.max(0,u.flash-dt);u.swing=Math.max(0,u.swing-dt);
  if(u.stun>this.t){u.wind=null;return}
  if(u.type==='tanker'&&(u.order==='gather'||u.order==='return')){sailing(this,u,dt);return}
  if(u.wind){
   const w=u.wind,target=w.target;
   w.left-=dt;
   if(target.hp<=0||!this.visible(target,u.team)||tileDistance(u,target)>range+.16)u.wind=null;
   else{
    if(w.left<=1e-6){u.wind=null;this.fire(u,target,w.duration)}
    return
   }
  }
  this.support(u,dt);
  if(u.rev!==this.rev&&u.path.length){u.path=[];u.repath=0}
  if((u.order==='idle'||u.order==='attackmove')&&u.type!=='worker'&&u.type!=='tanker'&&this.tick%4===u.id%4){
   const breach=u.type==='catapult'&&this.defenses.find(b=>b.team!==u.team&&b.hp>0&&tileDistance(u,b)<=range&&this.visible(b,u.team));
   const e=breach||this.closestEnemy(u,Math.max(range,u.order==='idle'?4.6:6.5));
   // An escort holding the island must not chase the enemy across the far bridge.
   const defending=this.fortified&&this.chapter===2&&!u.team&&!this.mission.carrier&&distance(u,this.mission)<4;
   if(e&&(!defending||distance(e,this.mission)<3.4||tileDistance(u,e)<=range))this.attack(u,e,u.order==='attackmove');
  }
  if(u.order==='hold'){const e=this.closestEnemy(u,range);if(e&&u.cd<=0)this.prepareAttack(u,e);return}
  if(u.order==='move'||u.order==='attackmove'){
   if(!u.path.length){
    if(distance(u,u.goal)<.55){this.stop(u);return}
    if(u.repath>0)return;
    const n=freeNear(this.nav(u.type),u.goal.x,u.goal.y).find(i=>this.reachable(u,i));
    if(n===undefined||!this.route(u,[n],true)){this.stop(u);return}
    u.goal=this.center(n);
   }
   this.follow(u,dt);
  }else if(['build','return','gather'].includes(u.order))this.workStep(u,dt);
  else if(u.order==='attack'){
   const o=u.target;
   if(!o||o.hp<=0||!this.visible(o,u.team)){
    const goal=u.goal,seen=u.lastSeen;this.stop(u);
    if(goal)this.move(u,goal.x,goal.y,true);
    else if(o?.hp>0&&seen)this.move(u,seen.x,seen.y,true);
    return;
   }
   u.lastSeen={x:o.x,y:o.y};
   if(tileDistance(u,o)<=range){
    u.path=[];if(u.cd<=0)this.prepareAttack(u,o);
   }else{
    if(u.repath<=0){
     const zone=this.nav(u.type),goals=[],radius=Math.ceil(range+2);
     for(let y=Math.max(0,Math.floor(o.y)-radius);y<=Math.min(this.H-1,Math.floor(o.y)+radius);y++)
      for(let x=Math.max(0,Math.floor(o.x)-radius);x<=Math.min(this.W-1,Math.floor(o.x)+radius);x++){
       const i=this.cell(x,y);if(zone.solid[i]||!this.reachable(u,i))continue;
       const d=tileDistance(this.center(i),o);
       if(d<=range&&(o.kind!=='unit'||d>.49||zone!==this.nav(o.type)))goals.push(i)
      }
     if(!goals.length){
      const barrier=this.defenses.filter(b=>b.team!==u.team&&b.hp>0&&!b.open&&this.visible(b,u.team)&&around(this,b).some(i=>this.reachable(u,i)))
       .sort((a,b)=>distance(a,u)-distance(b,u))[0];
      if(barrier&&barrier!==o){this.attack(u,barrier,true);return}
      const next=u.goal;this.stop(u);if(next)this.move(u,next.x,next.y,true);return}
     this.route(u,goals,true);
    }
    this.follow(u,dt);
   }
  }
 }
 ai(){opponent(this)}
 step(dt){
  if(this.end)return;
  this.t+=dt;this.tick++;this.effectsStep(dt);
  for(const b of this.buildings)if(b.hp>0)this.buildingStep(b,dt);
  const living=this.corps.sync(this);this.indexed=true;
  for(const u of living)if(u.hp>0){this.unitStep(u,dt);this.corps.moved(u)}
  this.indexed=false;
  this.units=this.units.filter(u=>u.hp>0);
  if(this.buildings.some(b=>b.hp<=0)){this.buildings=this.buildings.filter(b=>b.hp>0);this.rebuild()}
  this.separate();if(this.tick%3===0)this.vision();if(this.tick%15===0)this.ai();
  if(!this.hall(0))this.end='defeat';else if(this.mission)chapterStep(this,dt);else if(!this.hall(1))this.end='victory';
 }
}
