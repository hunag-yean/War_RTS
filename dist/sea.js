import {around,distance,faceToward,findPath,tileDistance} from './map.js';
// The offshore resource reserves one water tile. The sea opens again after depletion.
const seams={
 valley:[[22,15],[28,21],[25,6],[25,29]],
 delta:[[21,14],[28,21],[25,2],[25,31]],
 frost:[[22,14],[28,20],[25,6],[24,28]]
};
export function addOil(g){
 for(const [x,y] of seams[g.board])g.addResource('oil',x+g.dx,y+g.dy,1,1,960);
 if(g.large)for(const [x,y] of [[49,3],[54,16],[51,49],[50,64]])g.addResource('oil',x,y,1,1,1440)
}
export function seaGrid(g){
 if(!g.water)return;
 for(const r of g.resources)if(r.type==='oil')g.water.solid[g.cell(r.x,r.y)]=Number(r.amount>0)
}
export function rigAt(g,r){
 return g.buildings.find(b=>b.type==='rig'&&b.hp>0&&b.seam===r.id)
}
export function shore(g,u){
 return g.buildings.filter(b=>b.team===u.team&&b.hp>0&&b.progress===1&&['dock','refinery'].includes(b.type))
 .sort((a,b)=>tileDistance(u,a)-tileDistance(u,b)).find(b=>findPath(g.water,u,around(g.water,b)).length)
}
export function oilSource(g,u){
 const nearby=g.resources.filter(r=>r.type==='oil'&&r.amount>0&&g.visible(r,u.team)&&[undefined,u.team].includes(rigAt(g,r)?.team));
 return nearby.sort((a,b)=>Number(!!rigAt(g,b))-Number(!!rigAt(g,a))||distance(a,u)-distance(b,u)).find(r=>findPath(g.water,u,around(g.water,r)).length)
}
function halt(g,u,msg){
 g.stop(u);if(!u.team)g.note(msg);return false
}
export function unload(g,u,port){
 const b=port||shore(g,u);
 if(!b)return halt(g,u,'沒有卸油港，請在岸邊建造船塢或煉油廠');
 u.order='return';u.target=b;u.work=0;
 return g.route(u,around(g.water,b),true)||halt(g,u,'航道受阻，請指定另一座港口')
}
export function extract(g,u,r){
 if(!r||u.type!=='tanker'||r.type!=='oil'||r.amount<=0||!g.visible(r,u.team))return false;
 const b=rigAt(g,r);
 if(b&&b.team!==u.team)return false;
 g.stop(u);u.resource=r;u.assignedRig=b?.id||0;
 if(u.carry)return unload(g,u);
 u.order='gather';
 return g.route(u,around(g.water,r),true)||halt(g,u,'找不到通往這座油田的航道')
}
export function sailing(g,u,dt){
 const out=u.order==='gather',o=out?u.resource:u.target,t=u.team;
 if(!out&&(!o||o.hp<=0))return unload(g,u);
 if(out&&(!o||!o.amount))return halt(g,u,'油田已耗盡，請另選油田');
 if(tileDistance(u,o)>.94){
  if(!u.path.length&&u.repath<=0&&!g.route(u,around(g.water,o),true))return halt(g,u,'航道受阻');
  g.follow(u,dt);return
 }
 u.path=[];faceToward(u,o.x-u.x,o.y-u.y);
 if(!out){
  const amount=u.carry*(g.has(t,'refinery')?1.25:1);
  g.banks[t].oil+=amount;g.record[t].oil+=amount;u.carry=0;
  if(!t){
   const e={kind:'oil',x:u.x,y:u.y,amount,life:1.15,max:1.15};g.effects.push(e);g.onEffect(e)
  }
  if(u.resource?.amount){
   const b=rigAt(g,u.resource);
   if((b&&b.team===t)||(!b&&!u.assignedRig)){
    if(extract(g,u,u.resource))return;
    return halt(g,u,'油田已離開視野，請再派船偵察')
   }
   return halt(g,u,'平台已毀，右鍵點油田可重建')
  }
  return halt(g,u,'本處石油已採完，請派油輪探勘其他水域')
 }
 let b=rigAt(g,o);
 if(b&&b.team!==t)return halt(g,u,'敵軍已佔領這座油田');
 if(!b){
  if(u.assignedRig)return halt(g,u,'平台已毀，右鍵點油田可重建');
  const n=g.tech[t].rig;
  if(g.why(t,'rig'))return halt(g,u,'建平台需要 60 金和 40 木，備妥後再採油');
  g.spend(t,n);b=g.addBuilding(t,'rig',o.gx,o.gy);b.seam=o.id;
  if(!t){g.note('採油平台施工中');g.onEffect({kind:'ready',cue:'place',x:b.x,y:b.y})}
 }
 u.assignedRig=b.id;
 if(b.progress<1){
  const inc=Math.min(1-b.progress,dt/g.tech[t].rig.time);
  b.progress+=inc;b.hp=Math.min(b.maxHp,b.hp+inc*.82*b.maxHp);
  if(b.progress===1){
   g.record[t].built++;b.completedAt=g.t;
   if(!t){g.note('採油平台完工，油輪開始運輸');g.onEffect({kind:'ready',cue:'built',x:b.x,y:b.y})}
  }
  return
 }
 u.work+=dt;
 if(u.work>=1.65){
  u.carry=Math.min(40,o.amount);u.carryType='oil';o.amount-=u.carry;
  if(!o.amount){b.hp=0;seaGrid(g);if(!t)g.note('油田枯竭，平台已拆除')}
  unload(g,u)
 }
}
