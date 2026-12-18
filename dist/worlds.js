// The same geometry drives navigation, scenery, AI lanes and the map selector.
import {sheets} from './tiled.js';
import {valley} from './data.js';
export const boards={
 valley:{title:'灰石谷',hint:'雙橋夾擊',lanes:[13,24],description:'北橋狹窄，南橋寬闊。守住另一側的渡口，避免敵軍包抄。'},
 frost:{title:'霜松渡',hint:'單橋攻防',lanes:[17],description:'中央石橋是唯一陸路。兩翼的金礦能支撐長期攻防。'},
 delta:{title:'赤砂洲',hint:'沙洲爭奪',lanes:[9,24],description:'雙河環抱富礦。搶先登上沙洲，或從另一端繞過敵人。'}
};
export const fronts={
 valley:{hint:'四橋迂迴',lanes:[30,41,10,57],description:'四座橋樑橫跨蜿蜒河谷，沿南北林道繞襲對岸，或搶占兩翼金礦。'},
 frost:{hint:'三線雪道',lanes:[34,11,55],description:'中央石橋最寬，兩條雪徑通往側翼窄橋。越過冰磧山脊可找到金礦。'},
 delta:{hint:'雙河富礦',lanes:[26,41,10,57],description:'兩座外橋通往敵後，中央四座短橋通往富礦沙洲。派艦隊控制分流。'}
};
export function channels(board,y,large=false){
 if(large){
  const dy=y-17;
  if(board==='delta'&&Math.abs(y-34)>=14){
   const d=Math.abs(y-34)-14,shift=Math.sin((dy-17)*.33)*.65+Math.sin(d*.28)*2.2;
   return [[46.95+shift,55.9+shift]]
  }
  const turn=Math.sin(Math.max(0,Math.abs(y-34)-13)*.22)*(board==='delta'?0:2.5);
  return channels(board,dy).map(([a,b])=>[a+26+turn,b+26+turn])
 }
 if(board==='delta'){
  const k=Math.max(0,Math.min(1,(Math.abs(y-17)-9)/5));
  const d=Math.sin((y-17)*.33)*.65;
  return [[20.95+d,24+k*2.35],[27-k*2.35,29.9+d]]
 }
 const f=board==='frost';
 const x=f?25.3+.9*Math.sin((y-17)*.29):25.5+.68*Math.sin((y-.5)*.31+.35);
 const w=f?3.42+.92*Math.cos((y-18)*.31):2.5+1.55*Math.sin((y-13.5)*Math.PI/11.5)**2;
 return [[x-w,x+w]]
}
export function bridges(board,large=false){
 if(large)return [...bridges(board).map(([y,h,i])=>[y+17,h,i]),...(board==='frost'?[[11,1,0],[55,1,0]]:[[10,2,0],[57,2,0]])];
 if(board==='frost')return [[16,3,0]];
 if(board==='delta')return [[9,1,0],[9,2,1],[23,2,0],[24,1,1]];
 return [[13,1,0],[24,2,0]]
}
export function roads(board,large=false){
 if(large){
  const lines=[];
  for(const east of [false,true]){
   const side=points=>lines.push(points.map(([x,y])=>[east?104-x:x,y]));
   side([[3,35],[12,35],[22,34],[28,33],[34,35],[41,34]]);
   side([[11,9],[16,13],[21,21],[19,27],[22,34],[21,42],[15,51],[12,57]]);
   side([[16,13],[25,10],[36,12],[40,18],[39,24],[41,34],[38,42],[41,51],[35,56],[25,57],[15,51]]);
   side([[28,33],[32,26],[39,24]]);side([[28,33],[33,41],[38,42]]);
   side([[9,27],[14,29],[22,34],[27,38]]);side([[22,34],[17,40],[10,44]]);
   side([[35,56],[39,62]]);side([[36,12],[41,6]]);
  }
  for(const [i,y] of fronts[board].lanes.entries()){
   const outer=y<16||y>50,cy=y+(board==='frost'?.5:outer?1:board==='delta'?(i===0?.65:.3):i?.9:.5);
   const start=outer?(y<16?[36,12]:[35,56]):[41,34];
   lines.push([start,[44,cy],[52,cy],[60,cy],[104-start[0],start[1]]])
  }
  if(board==='delta')lines.push([[51.5,25],[51.5,43]]);
  return lines
 }
 const routes=[[[8,14],[11,18],[14,18],[18,17]],[[43,13],[40,18],[34,17]]];
 if(board==='frost')return [...routes,[[1,19],[9,18],[18,17],[25,17.5],[34,17],[43,19],[51,18]],[[18,17],[19,11],[15,6]],[[17,18],[17,24],[13,28]],[[34,17],[35,10],[39,6]],[[34,17],[34,24],[40,28]]];
 return [...routes,[[13,17],[16,14],[19,9.5],[25,9.5],[31,10],[35,13],[39,17]],[[13,18],[15,22],[20,24],[26,24],[31,24.5],[34,21],[40,17]],[[25.5,9.5],[26,18],[25.5,24]],[[3,22],[12,18],[17,17]],[[42,17],[48,22]]]
}
function roadGap(x,y,a,b){
 const dx=b[0]-a[0],dy=b[1]-a[1];
 const f=Math.max(0,Math.min(1,((x-a[0])*dx+(y-a[1])*dy)/(dx*dx+dy*dy)));
 return Math.hypot(a[0]+dx*f-x,a[1]+dy*f-y)
}
export function roadDistance(routes,x,y){
 let d=99;
 for(const line of routes)for(let i=1;i<line.length;i++)d=Math.min(d,roadGap(x,y,line[i-1],line[i]));
 return d
}
const ridges={
 frost:[[15,8,3,2],[17,9,1,2],[32,8,3,2],[33,9,1,2],[18,23,2,3],[31,24,2,2],[8,23,2,2],[46,15,2,1]],
 delta:[[17,5,2,2],[18,6,1,2],[32,5,3,2],[18,27,3,1],[32,27,2,2],[16,11,1,2],[33,22,1,1],[6,22,2,1],[45,23,2,2]]
};
export function layout(board,large=false,chapter=0){
 if(large)return playable(board,chapter);
 if(board==='valley')return valley;
 const routes=roads(board),spans=bridges(board);
 const tiles=Array.from({length:34},(_,y)=>Array.from({length:52},(_,x)=>{
  const k=channels(board,y+.5).findIndex(([a,b])=>x+.5>=a&&x+.5<b);
  if(k!==-1)return spans.some(([top,h,idx])=>idx===k&&y>=top&&y<top+h)?'=':'~';
  return roadDistance(routes,x+.5,y+.5)<.76?'.':' '
 }));
 for(const [x,y,w,h] of ridges[board])for(let i=x;i<x+w;i++)for(let j=y;j<y+h;j++)tiles[j][i]='#';
 const objects=valley.objects.filter(o=>!o.amount).map(o=>({...o}));
 for(const u of objects)if(u.x===29.5&&u.y===13.5){u.x=31.5;u.y=15.5}
 const ore=board==='frost'?[[8,14],[43,13],[14,6],[39,6],[12,28],[40,28]]:[[8,14],[43,13],[25,17],[7,28],[45,28]];
 for(const [i,[x,y]] of ore.entries())objects.push({x,y,type:'gold',amount:i<2?4200:board==='delta'&&i===2?7600:2850});
 for(let y=0;y<34;y++)for(let x=0;x<52;x++){
  if(tiles[y][x]!==' '||ore.some(([a,b])=>Math.abs(x+.5-a)<2&&Math.abs(y+.5-b)<2))continue;
  const edge=x===0||x===51||y===0||y===33;
  const seed=Math.sin(138.85*x+54.17*y+board.length)*9283,random=seed-Math.floor(seed);
  const grove=(a,b,w,h)=>((x-a)/w)**2+((y-b)/h)**2<.75+random*.47;
  const north=(y<6&&random>.24&&board==='frost')||grove(6,7,6,5)||grove(45,6,6,5);
  const south=grove(7,29,7,4)||grove(44,30,6,3)||grove(21,30,4,2)||grove(31,30,4,2);
  const near=grove(4,19,3,4)||grove(48,19,2.8,3.6)||grove(9,9,2.4,2.4)||grove(39,8,3,3)||grove(12,25,3,1.7)||grove(40,25,3,1.7);
  if(!edge&&!(near||north||south))continue;
  if(!edge&&((x>=7&&x<=44&&y>=11&&y<=23)||(x>=20&&x<=31&&y>=7&&y<=26)))continue;
  objects.push({type:'wood',x:x+.5,y:y+.5,amount:board==='frost'?192:144})
 }
 return {objects,tiles:tiles.map(a=>a.join(''))}
}


// Terrain is identical for the long march and campaign. Only starting parties
// and their home mines move forward in the scripted scenarios.
export function frontier(board,chapter,startsOnly=false){
 const W=104,H=68,ice=board==='frost',river=board==='delta',spans=bridges(board,true),routes=roads(board,true);
 const tiles=Array.from({length:H},(_,y)=>{
  const bands=channels(board,y+.5,true);
  return Array.from({length:W},(_,x)=>{
   const band=bands.findIndex(([a,b])=>x+.5>=a&&x+.5<b);
   if(band>=0)return spans.some(([t,h,i])=>i===band&&y>=t&&y<t+h)?'=':'~';
   return roadDistance(routes,x+.5,y+.5)<.78?'.':' '
  })
 });
 const offsets=chapter?[26,26]:[9,43];
 const objects=layout(board).objects.filter(o=>!o.amount).map(o=>({...o,x:o.x+offsets[o.team],y:o.y+17}));
 const gold=[[8+offsets[0],31],[43+offsets[1],30]];
 if(river)gold.push([51,34]);
 for(const east of [false,true]){
  for(const [x,y] of [[10,9],[11,56],[35,16],[35,52],[42,6],[41,62]])gold.push([east?104-x:x,y]);
  if(chapter)gold.push([east?86:17,31])
 }
 for(const [i,[x,y]] of gold.entries())objects.push({x,y,type:'gold',amount:i<2?6400:x===51?9600:i%2?3800:4200});
 if(startsOnly)return objects;
 const patches=[[1,14,8,8],[7,2,11,4],[22,2,9,5],[34,3,5,4],[46,2,5,4],[14,20,5,4],[27,17,5,3],
  [7,28,5,7],[16,25,4,3],[22,26,3,2.5],[31,27,4,3],[38,26,3,2],[4,39,5,8],[12,41,3,3],[21,45,6,3],
  [29,48,4,6],[40,46,4,3],[6,55,5,8],[15,62,7,6],[26,63,6,4],[43,66,7,3],[46,15,3,3],[46,52,3.7,3]];
 const rock=[[9,21,4,3],[23,15,4,2],[30,21,3,2],[41,21,3,3],[11,48,3,2],[21,51,3,3],[31,59,3,2],[38,50,2,2],[22,60,2,2],[34,7,2,2],[5,30,2,2]];
 if(ice)rock.push([44,19,2,5],[43,44,2,4],[7,16,3,2],[24,44,4,2]);
 const random=(x,y)=>{const u=Math.sin(113.3*x+47.81*y+(ice?73:river?42:7))*87239;return u-Math.floor(u)};
 for(let y=0;y<H;y++)for(let x=0;x<W;x++){
  if(tiles[y][x]!==' ')continue;
  const lx=Math.min(x,W-1-x),r=random(x,y),edge=!x||!y||x===W-1||y===H-1;
  if(gold.some(([a,b])=>Math.abs(x+.5-a)<2&&Math.abs(y+.5-b)<2))continue;
  if(y>=28&&y<=41&&lx>=14||lx>=45&&y>=23&&y<=44)continue;
  if(rock.some(([a,b,w,h])=>lx>=a&&lx<a+w&&y>=b&&y<b+h)&&r>.11){tiles[y][x]='#';continue}
  const cluster=patches.some(([a,b,w,h])=>((lx-a)/w)**2+((y-b)/h)**2<.67+r*.51);
  if(edge||cluster)objects.push({type:'wood',x:x+.5,y:y+.5,amount:ice?192:144})
 }
 return {objects,tiles:tiles.map(t=>t.join(''))}
}
// Maps use embedded Tiled tilesets. Share the same GIDs on all runtimes.
const parsed=new Map();
function playable(board,chapter){
 if(!parsed.has(board)){
  const raw=sheets[board];
  if(!raw)throw Error('缺少戰場資料 '+board);
  const layer=name=>raw.layers.find(l=>l.name===name).data;
  const ground=layer('Terrain'),obstacles=layer('Obstacles'),woods=[],tiles=[];
  for(let y=0;y<68;y++){
   let row='';
   for(let x=0;x<104;x++){
    const i=y*104+x,gid=obstacles[i];
    row+=gid===5?'#':'  .~='[ground[i]];
    if(gid===6)woods.push({type:'wood',x:x+.5,y:y+.5,amount:board==='frost'?192:144})
   }
   tiles.push(row)
  }
  parsed.set(board,{tiles,woods})
 }
 const {tiles,woods}=parsed.get(board);
 return {tiles,objects:frontier(board,chapter,true).concat(woods)}
}
