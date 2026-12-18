import {stand} from './depth.js';
import {art} from './atlas.js';
import {cells} from './highland.js';
import {shade} from './atmosphere.js';
import {T,noise} from './map.js';
let moonscape,fordTexture,detail,stoneford;
export function passSurface(g,c,view){
 if(!art.forge||!art.stoneford||g.board!=='valley')return;
 const x=g.dx+14.48,y=g.dy+5.37;
 if(view.x>x+20.4||view.y>y+17.8||view.x+view.width<x||view.y+view.height<y)return;
 if(art.realm&&art.sentinel){
  if(!moonscape)moonscape=stamp(0,0,1536,1024,.074,art.sentinel);
  c.save();c.imageSmoothingQuality='high';c.drawImage(moonscape,(g.dx+14.6)*T,(g.dy+5.75)*T,19.9*T,17.85*T);c.restore();return
 }
 if(!stoneford){
  // Keep the arches straight and match the river bend and both docks away from the deck.
  const src=art.stoneford,plate=document.createElement('canvas');
  plate.width=src.width;plate.height=src.height;
  const b=plate.getContext('2d');
  const anchors=[[0,578,910,602,1138],[132,573,906,551,1158],[295,576,924,567,1024],
   [387,563,968,563,981],[425,563,968,563,968],[596,563,968,563,968],
   [680,578,954,536,1019],[763,566,958,495,1116],[868,578,970,521,1152],[1024,587,927,649,1125]];
  for(let j=0;j<plate.height;j++){
   const i=anchors.findIndex(a=>a[0]>j),a=anchors[i-1],z=anchors[i];
   let u=(j-a[0])/(z[0]-a[0]);u*=u*(3-2*u);
   const [,L,R,l,r]=a.map((v,h)=>Math.round(v+(z[h]-v)*u));
   b.drawImage(src,0,j,L,1,0,j,l,1);b.drawImage(src,L,j,R-L,1,l,j,r-l,1);
   b.drawImage(src,R,j,plate.width-R,1,r,j,plate.width-r,1)
  }
  stoneford=stamp(0,0,plate.width,plate.height,.14,plate)
 }
 c.save();c.imageSmoothingQuality='medium';
 c.drawImage(stoneford,x*T,y*T,20.29*T,17.53*T);
 c.restore()
}
// Only visual ground dressing. No phantom wood resources or new collision cells.
export function relic(c,i,x,y,h,flip=false){
 if(!art.groves)return;
 const rect=cells.groves[i],w=h*rect[2]/rect[3];
 c.save();if(art.relief&&i!==8)stand(c,y);c.translate(x,y);if(flip)c.scale(-1,1);
 if(i!==8){
   if(art.relief){
    c.save();if(flip)c.scale(-1,1);c.translate(h*.2,h*.09);c.rotate(.45);shade(c,0,0,w*.55+h*.22,h*.143,.61);c.restore()
   }
   shade(c,3,-h*.07,w*.68,h*.14,.64)
  }
 if(art.forge&&i<4)c.filter='saturate(.46) brightness(.68)';
 c.drawImage(art.groves,...rect,-w/2,-h,w,h);
 c.restore()
}
function stamp(sx,sy,w,h,fade,source=art.pass){
 const tile=document.createElement('canvas');tile.width=w;tile.height=h;
 const c=tile.getContext('2d');
 c.drawImage(source,sx,sy,w,h,0,0,w,h);c.globalCompositeOperation='destination-in';
 for(const [a,b] of [[w,0],[0,h]]){
  const g=c.createLinearGradient(0,0,a,b);
  g.addColorStop(0,'transparent');g.addColorStop(fade,'black');g.addColorStop(1-fade,'black');g.addColorStop(1,'transparent');
  c.fillStyle=g;c.fillRect(0,0,w,h)
 }
 return tile
}
export function dressTerrain(c,g){
 if(!art.epic||!art.pass||!art.groves)return;
 const {W,H,dx,dy}=g,ice=g.board==='frost';
 const n=(x,y)=>noise(x,y,119);
 if(art.forge){
  if(!ice){
   c.save();c.globalAlpha=.82;
   const meadow=stamp(74,182,369,216,.18,art.stoneford);
   for(let y=0;y<H;y+=2)for(let x=0;x<W;x+=3){
    if(g.map[y][x]!=='grass'||g.map[y]?.[x+1]!=='grass'||g.map[y+1]?.[x]!=='grass')continue;
    const size=(3.9+n(x,y)*1.9)*T;
    c.save();c.translate((x+.48)*T,(y+.6)*T);
    c.scale(n(y,x)>.51?-1:1,n(x,y+7)>.5?-1:1);
    c.drawImage(meadow,-size*.5,-size*.316,size,size*.632);c.restore()
   }
   c.restore()
  }
  const track=stamp(89,436,347,110,.23,art.stoneford);
  c.save();c.globalAlpha=ice?.32:.68;
  for(let y=1;y<H-1;y++)for(let x=1;x<W-1;x++){
   if(g.map[y][x]!=='road')continue;
   c.save();c.translate((x+.5)*T,(y+.5)*T);
   if(g.map[y][x+1]!=='road'&&g.map[y][x-1]!=='road')c.rotate(Math.PI/2);
   else if(g.map[y-1][x+1]==='road'&&g.map[y][x+1]!=='road')c.rotate(-.56);
   else if(g.map[y+1][x+1]==='road'&&g.map[y][x+1]!=='road')c.rotate(.56);
   if(n(x,y)>.55)c.scale(-1,1);
   const hw=34+n(x+2,y)*19;c.drawImage(track,-hw,-19,hw*2,38);c.restore()
  }
  c.restore();return
 }
 c.save();
 if(!detail)detail={grass:stamp(180,120,330,308,.2),water:stamp(700,38,250,345,.22),road:stamp(339,475,232,75,.22)};
 c.imageSmoothingQuality='low';
 if(!ice){
  c.fillStyle='#46371535';c.fillRect(0,0,W*T,H*T);
  for(let j=1;j<H-1;j+=2)for(let i=1;i<W-1;i+=2){
   const type=g.map[j][i];
   if(type!=='grass'&&type!=='water')continue;
   const water=type==='water',w=(3.5+n(i,j))*T;
   c.globalAlpha=water?.67:.46;
   const inside=g.map[j-1][i]===type&&g.map[j+1][i]===type&&g.map[j][i+1]===type&&g.map[j][i-1]===type;
   const span=inside?w:1.65*T;
   c.drawImage(detail[type],(i+.5)*T-span/2,(j+.5)*T-span/2,span,span)
  }
  for(let j=1;j<H-1;j++)for(let i=1;i<W-1;i++)if(g.map[j][i]==='road'){
   c.save();c.globalAlpha=.73;c.translate((i+.5)*T,(j+.5)*T);
   if(g.map[j][i+1]!=='road'&&g.map[j][i-1]!=='road')c.rotate(Math.PI/2);
   c.drawImage(detail.road,-44,-24,88,48);c.restore()
  }
  c.globalAlpha=1;
 }
 if(g.board==='valley'){
  if(!fordTexture)fordTexture=stamp(0,0,art.pass.width,art.pass.height,.16);
  c.imageSmoothingQuality='high';
  c.drawImage(fordTexture,(dx+12.5)*T,(dy+5.5)*T,24*T,16*T);
  // An old aqueduct flanks the approach without covering the bridge.
  const props=[[4,18.25,10.48,95],[5,20.1,10.26,48],[7,21.55,9.68,26],[4,30.84,10.08,101,1],[6,28.97,10.4,35],[5,30.55,17.6,49],[6,18.31,16.94,35],[11,31.5,15.38,26],[8,18.55,10.62,23],[8,28.4,10.58,19]];
  for(const [id,x,y,size,flip] of props)relic(c,id,(x+dx)*T,(y+dy)*T,size,flip);
  if(g.atFord)for(const t of [0,1])relic(c,g.orcs[t]?10:9,(dx+(t?30.68:18.27))*T,(dy+12.63)*T,70,!!t)
 }
 for(let y=1;y<H;y++)for(let x=1;x<W;x++){
  const tile=g.map[y][x],q=n(x,y);
  if(tile==='rock'&&q>.8&&!ice)relic(c,q>.93?5:7,(x+.5)*T,(y+1)*T,q>.93?49:29,x%2===0);
  if(tile==='grass'&&q>.922&&!ice)relic(c,8,(x+.5)*T,(y+.75)*T,9+noise(x,y)*12,!!(x%2))
 }
 c.restore()
}
