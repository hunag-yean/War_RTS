import {UNIT,BUILD,around,distance,findPath,trees,factions} from './map.js';
export function price(n){return [n.gold&&n.gold+' 金',n.wood&&n.wood+' 木',n.oil&&n.oil+' 油',n.time&&n.time+' 秒'].filter(Boolean).join('  ·  ')}
export class Economy {
 configure(red){
  this.orcs=[!!red,!red];this.tech=this.orcs.map(x=>trees[+x]);
  this.studies=[new Set(),new Set()];this.factions=this.orcs.map(x=>factions[+x]);
 }
 age(t=0){return this.studies[t].has('age3')?3:this.studies[t].has('age2')?2:1}
 has(t,type){
  return this.studies[t].has(type)|| (['worker','tanker'].includes(type)?this.units.some(u=>u.team===t&&u.type===type&&u.hp>0):
   this.buildings.some(b=>b.team===t&&b.type===type&&b.progress===1&&b.hp>0))
 }
 pending(t,id){return this.buildings.some(b=>b.team===t&&b.hp>0&&(b.type===id&&b.progress<1||b.queue.some(q=>q.type===id)))}
 reserved(t){return this.buildings.reduce((sum,b)=>sum+(b.team===t&&b.hp>0?b.queue.filter(q=>q.kind==='unit').length:0),0)}
 missing(t,n){
  return [...n.requires,...(n.producer?[n.producer]:[])].filter(id=>!this.has(t,id))
 }
 why(t,id,b=null){
  const n=this.tech[t][id],bank=this.banks[t];
  if(!n||n.kind==='root')return '無法生產';
  if(b&&(b.type!==n.producer||b.progress<1||b.hp<=0||b.team!==t))return '找不到可用的生產建築';
  if(this.studies[t].has(id))return '已完成研究';
  if(id==='hero'&&this.units.some(u=>u.team===t&&u.type==='hero'&&u.hp>0))return '每方限一位英雄';
  if((id==='hero'||['age','research'].includes(n.kind))&&this.pending(t,id))return '已在佇列中';
  const missing=this.missing(t,n);if(missing.length)return '尚需 '+missing.map(x=>this.tech[t][x].label).join('、');
  if(b?.queue.length>=6)return '佇列已滿';
  if(n.kind==='unit'&&this.population(t)+this.reserved(t)>=this.capacity(t))return '人口已滿，請增建'+this.tech[t].farm.label;
  if((bank.oil||0)<(n.oil||0))return '缺少石油，派油輪採油（O）';
  if(bank.gold<n.gold||bank.wood<n.wood)return '資源不足，需 '+price(n);
  return '';
 }
 spend(t,n,factor=1){this.banks[t].gold-=factor*n.gold;this.banks[t].wood-=factor*n.wood;if(n.oil)this.banks[t].oil-=factor*n.oil}
 build(u,type,x,y){
  if(u?.type!=='worker'||u.hp<=0||!BUILD[type]||type==='hall'||type==='rig')return false;
  const t=u.team,n=this.tech[t][type],d=BUILD[type];
  if(this.why(t,type)||!this.canPlace(type,x,y,t))return false;
  const outline={gx:x,gy:y,w:d.w,h:d.h};
  if(!findPath(this,u,around(this,outline)).length)return false;
  this.spend(t,n);const b=this.addBuilding(t,type,x,y);this.assist(u,b);
  if(!t)this.note(n.label+' 已動工');return true
 }
 train(b,type){
  if(!b||b.kind!=='building'||this.why(b.team,type,b))return false;
  const n=this.tech[b.team][type];this.spend(b.team,n);
  b.queue.push({type,kind:n.kind,left:n.time,total:n.time});return true
 }
 cancelQueue(b,i){
  if(b?.team!==0||!b.queue[i]||b.hp<=0)return;
  const q=b.queue.splice(i,1)[0],n=this.tech[0][q.type];this.spend(0,q.legacy?{...n,oil:0}:n,-1)
 }
 research(t,id){
  if(this.studies[t].has(id))return;
  this.studies[t].add(id);
  if(id==='age2'||id==='age3'){
   const h=this.hall(t),increase=id==='age2'?350:450;
   if(h){h.age=this.age(t);h.maxHp+=increase;h.hp+=increase}
  }
  if(id==='elite')for(const u of this.units)if(u.team===t&&['cyclops','rider'].includes(u.type))u.elite=true
 }
 finish(b,q){
  const t=b.team,n=this.tech[t][q.type];
  if(n.kind==='unit'){
   if(this.population(t)>=this.capacity(t))return;
   const nav=this.nav(q.type);
   const p=around(nav,b).map(this.center).filter(p=>this.units.every(u=>this.nav(u.type)!==nav||distance(p,u)>.77)).sort((a,c)=>c.y-a.y)[0];
   if(!p)return;
   const u=this.addUnit(t,n.id,p.x,p.y);this.record[t].trained++;
   if(u.type==='tanker'&&b.rally?.resource?.type==='oil'&&b.rally.resource.amount)this.gather(u,b.rally.resource);
   else if(b.rally){
    const old=b.rally.resource;
    const r=old&&u.type==='worker'?(old.amount?old:this.nearestResource(u,old.type)):null;
    if(!r||!this.gather(u,r))this.move(u,b.rally.x,b.rally.y)
   }
  }else this.research(t,n.id);
  b.queue.shift();b.completedAt=this.t;
  if(!t){this.note(n.label+(n.kind==='unit'?' 已就緒':' 升級完成'));this.onEffect({kind:'ready',cue:n.kind==='unit'?'ready':'research',x:b.x,y:b.y})}
 }
 drill(){
  for(const t of [0,1]){
   const dx=this.bases[t],dy=this.dy;
   if(!t){
    const front=this.units.filter(u=>!u.team&&u.type!=='worker');
    front.forEach((u,i)=>Object.assign(u,{x:(this.fortified?16.5:15.6)+i*1.21+dx,y:17.5+dy}));
    Object.assign(this.units.find(u=>!u.team&&u.type==='worker'&&u.x>19+dx),{x:10.5+dx,y:14.5+dy});
   }
   const r=this.orcs[t];this.banks[t]={gold:1350,wood:950,oil:120};
   for(const [id,x,y] of (t?[
    ['farm',44,17],['mill',37,12],['forge',39,21],['stable',32,18],['shrine',32,12],['dock',30,19],['aerie',45,this.board==='frost'?12:14],['workshop',36,22]
   ]:[
    ['farm',9,17],['mill',11,12],['forge',13,21],['stable',this.board==='delta'?17:16,12],['shrine',16,22],this.board==='frost'?['dock',20,20]:['dock',19,17],['aerie',9,11],['workshop',14,19]
   ])){
    const a=x+(id==='dock'?this.dx:dx);if(this.canPlace(id,a,y+dy,t,true))this.addBuilding(t,id,a,y+dy,true)
   }
   for(const id of ['age2','age3'])this.research(t,id);
   for(const [id,x,y] of [[r?'cyclops':'rider',t?32:19,15],['hero',t?33:17,15],[r?'shaman':'cleric',t?33:this.fortified?16:15,t?15:14],['flier',t?32:19,12],['warship',t?27:22,t?22:17]]){
    this.addUnit(t,id,x+.5+(id==='warship'?this.dx:dx),y+.5+dy)
   }
  }
  this.nextRaid={easy:95,normal:60,hard:35}[this.difficulty]
 }
}
