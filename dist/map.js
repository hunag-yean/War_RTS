import {singlePath} from './systems.js';
import {book,valley} from './data.js';
import {layout} from './worlds.js';
// All simulation positions are in tiles. Projection belongs to the view and does not change navigation.
export const W=52,H=34,T=32,MAX_SELECTED=9;
export const clamp=(n,a,b)=>Math.max(a,Math.min(n,b));
export const distance=(a,b)=>Math.hypot(a.x-b.x,a.y-b.y);
export const cell=(x,y)=>Math.floor(y)*W+Math.floor(x);
export const center=i=>({x:i%W+.5,y:Math.floor(i/W)+.5});
export const inside=(x,y)=>x>=0&&y>=0&&x<W&&y<H;
export function noise(x,y,k=0){
 let n=Math.imul(374761393,x+5)+Math.imul(668265263,y+11)+Math.imul(147163,k+19);
 n=Math.imul(n^(n>>>13),1274126177);return ((n^(n>>>16))>>>0)/4294967296;
}
// 8 compass headings in clockwise order, east = 0. Quantize from actual travel.
export function faceToward(u,dx,dy){
 if(Math.hypot(dx,dy)<.001)return;
 const h=(Math.round(Math.atan2(dy,dx)*4/Math.PI)+8)%8;
 if(h!==u.heading){u.heading=h;u.up=h>=5;if(h!==2&&h!==6)u.face=(h>=3&&h<=5)?-1:1}
}
export const trees=[book.human,book.orc].map(nodes=>Object.fromEntries(nodes.map(n=>[n.id,n])));
// Fleet costs are shared by the command panel, AI, research and refunds.
for(const [red,tree] of trees.entries()){
 const add=(id,kind,tier,producer,requires,gold,wood,oil,time,label,shortLabel,effect)=>{
  tree[id]={id,kind,tier,producer,requires,gold,wood,oil,time,label,shortLabel,effect}
 };
 add('wall','build',1,'worker',[],5,15,0,4,red?'鐵木寨牆':'灰石城牆','城牆','單點建一段，直線拖曳最多八段。攔阻雙方地面部隊，投石車可快速破牆。');
 add('gate','build',1,'worker',[],35,45,0,7,red?'赤牙寨門':'星鐵城門','城門','完工時關閉。開門可讓雙方地面部隊通過。門下有人時不能關門。');
 tree.catapult.effect+=' 對建築造成 2.5 倍傷害，對城牆與城門造成 3 倍傷害，能在塔外攻城。';
 tree.dock.effect='建在緊鄰水面的 2 × 2 陸地。可生產油輪、接收石油，二階解鎖戰艦。';
 tree.warship.oil=80;
 add('tanker','unit',1,'dock',[],80,50,0,7,red?'赤牙運油船':'白帆運油船','油輪','右鍵點油田，自動搭建平台、採油並送回船塢或煉油廠。無武裝。');
 add('rig','platform',1,'tanker',[],60,40,0,5,red?'赤牙鑽井臺':'星鐵鑽井臺','採油臺','油輪抵達油田時支付建造費。平台可由多艘油輪共用，耗盡後拆除。');
 add('refinery','build',2,'worker',['age2','dock'],125,90,0,12,red?'赤爐煉油廠':'銅壺煉油廠','煉油廠','建在岸邊。可就近卸油，每趟 40 提升為 50，不重複加成。');
 add('keel','research',2,'dock',['refinery'],115,55,80,14,red?'鐵牙龍骨':'星鐵龍骨','強化艦體','所有己方戰艦和油輪護甲 +3，戰艦攻擊 +8。');
}
export const factions=['星鐵王國','赤牙氏族'];
export const UNIT={};
export const BUILD={};
for(const spec of [...valley.stats,...book.extra,
 {type:'wall',w:1,h:1,speed:0,hp:255,dmg:0,range:0},
 {type:'gate',w:1,h:1,speed:0,hp:385,dmg:0,range:0},
 {type:'tanker',w:1,h:1,speed:2.75,hp:145,dmg:0,range:0},
 {type:'rig',w:1,h:1,speed:0,hp:355,dmg:0,range:0},
 {type:'refinery',w:2,h:2,speed:0,hp:425,dmg:0,range:0}]){
 const n=trees[0][spec.type]||trees[1][spec.type];
 (spec.speed?UNIT:BUILD)[spec.type]={...spec,name:n.label,time:n.time}
}
export function nameOf(o){
 if(o.beacon)return '渡口烽火臺';
 if(o.kind==='resource')return o.type==='oil'?'海底油田':o.type==='gold'?'金礦':'樹木';
 if(o.elite)return o.orc?'雷瞳巨魔':'聖誓騎士';
 const node=o.type==='hall'&&o.age>1?'age'+o.age:o.type;
 return trees[+o.orc]?.[node]?.label||UNIT[o.type]?.name||BUILD[o.type]?.name||o.type;
}
export const pickNine=arr=>[...new Set(arr)].filter(o=>o?.team===0&&o.hp>0&&o.kind==='unit').slice(0,MAX_SELECTED);
// Each running match owns its coordinate transforms, including the two
// extra navigation layers. No shared mutable dimensions when previewing a save.
export function geometry(large,chapter){
 const w=large?104:W,h=large?68:H;
 const dx=(w-W)/2,dy=(h-H)/2;
 return {W:w,H:h,large,dx,dy,bases:large&&!chapter?[9,43]:[dx,dx],
  cell:(x,y)=>Math.floor(y)*w+Math.floor(x),
  center:i=>({x:i%w+.5,y:Math.floor(i/w)+.5}),
  inside:(x,y)=>x>=0&&y>=0&&x<w&&y<h}
}
// Sizes at native camera scale, measured at the planted foot. Clearance is
// separate from the terrain radius so a giant can still walk a narrow bridge.
export const bodyHeight={worker:26,guard:32,raider:34,ranger:30,spear:32,hero:43,rider:47,cleric:33,shaman:35,cyclops:62,catapult:40,warship:55,tanker:39,flier:33};
export function stature(u){
 return (bodyHeight[u.type]||32)+(u.elite?(u.type==='cyclops'?6:2):0)
}
export function clearance(u){
 return u.type==='cyclops'?(u.elite?.75:.7):u.type==='rider'?.5:u.type==='catapult'?.49:.38
}
export function makeMap(g){
 const region=layout(g.board||'valley',g.large,g.chapter);
 g.map=region.tiles.map(s=>Array.from(s,c=>({'~':'water','=':'bridge','.':'road','#':'rock',' ':'grass'})[c]));
 for(const {type,team,x,y,amount} of region.objects){
  const spec=g.footprint(type);
  if(amount){const w=type==='gold'?2:1;g.addResource(type,x-w/2,y-w/2,w,w,amount)}
  else if(spec)g.addBuilding(team,type,x-spec.w/2,y-spec.h/2,true);
  else{
   let sx=x,sy=y;
   if(g.fortified&&team&&type==='worker'){
    if(x===38.5+g.bases[1])sx--;
    if(y===18.5+g.dy)sy++
   }
   g.addUnit(team,type==='worker'?type:g.orcs[team]?'raider':'guard',sx,sy)
  }
 }
}
// A* returns a route to the nearest reachable cell in a set of legal goals.
const DELTAS=[[0,1],[0,-1],[1,0],[-1,0],[1,1],[-1,-1],[-1,1],[1,-1]];
const octile=(dx,dy)=>Math.max(dx,dy)+.41421356*Math.min(dx,dy);
export function findPath(g,start,goals,penalty){
 const {W,H,inside,cell,center}=g;
 if(!goals.length)return [];
 const src=cell(start.x,start.y),goal=new Set(goals);
 if(goal.has(src))return [center(src)];
 if(g.fortified&&goals.length===1)return singlePath(g,start,goals[0],penalty);
 // Assign the closest low-congestion berth first. Use multi-goal A* when
 // reaching that berth requires a long detour around a forest or gate.
 if(g.fortified&&start.type==='worker'&&['return','gather'].includes(start.order)&&penalty&&g.regions){
  const score=n=>octile(Math.abs(src%W-n%W),Math.abs(Math.floor(src/W)-Math.floor(n/W)))+penalty[n];
  const target=goals.filter(n=>g.regions[n]&&g.regions[n]===g.regions[src]).sort((a,b)=>score(a)-score(b))[0];
  if(target!==undefined){
   const route=singlePath(g,start,target,penalty);
   if(route.length&&route.length<=score(target)*1.45+1)return route
  }
 }
 const cost=new Float64Array(W*H).fill(Infinity),prev=new Int32Array(W*H).fill(-1);
 const closed=new Uint8Array(W*H),open=[[src,0]];
 cost[src]=0;
 while(open.length){
  let best=0;
  for(let j=1;j<open.length;j++)if(open[j][1]<open[best][1])best=j;
  const a=open[best][0];open[best]=open[open.length-1];open.pop();
  if(closed[a])continue;
  if(goal.has(a)){
   const result=[];
   for(let n=a;n!==src;n=prev[n])result.push(center(n));
   return result.reverse();
  }
  closed[a]=1;
  const x=a%W,y=Math.floor(a/W);
  for(const [dx,dy] of DELTAS){
   const X=x+dx,Y=y+dy,b=Y*W+X;
   if(!inside(X,Y)||closed[b]||g.solid[b]||(dx&&dy&&(g.solid[a+dx]||g.solid[a+dy*W])))continue;
   const d=cost[a]+(dx&&dy?Math.SQRT2:1)+(penalty?.[b]||0);
   if(cost[b]<=d)continue;
   cost[b]=d;prev[b]=a;
   let h=Infinity;
   for(const n of goals)h=Math.min(h,octile(Math.abs(X-n%W),Math.abs(Y-Math.floor(n/W))));
   open.push([b,d+h]);
  }
 }
 return [];
}
export function tileDistance(p,o){
 if(o.kind==='unit')return distance(p,o);
 return Math.hypot(p.x-clamp(p.x,o.gx,o.gx+o.w),p.y-clamp(p.y,o.gy,o.gy+o.h));
}
export function around(g,o,r=.86){
 const {W,H,cell}=g;
 const list=[];
 for(let y=Math.max(0,o.gy-1);y<=Math.min(H-1,o.gy+o.h);y++)
 for(let x=Math.max(0,o.gx-1);x<=Math.min(W-1,o.gx+o.w);x++)
 if(!g.blocked(x,y)&&tileDistance({x:x+.5,y:y+.5},o)<=r)list.push(cell(x,y));
 return list;
}
export function freeNear(g,x,y,r=6){
 const {W,H,cell,center}=g;
 const list=[];
 for(let j=Math.max(0,Math.floor(y)-r);j<=Math.min(H-1,Math.floor(y)+r);j++)for(let i=Math.max(0,Math.floor(x)-r);i<=Math.min(W-1,Math.floor(x)+r);i++)if(!g.blocked(i,j))list.push(cell(i,j));
 const dist=i=>(i%W+.5-x)**2+(Math.floor(i/W)+.5-y)**2;
 return list.sort((a,b)=>dist(a)-dist(b));
}
