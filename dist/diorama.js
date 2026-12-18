import {T,noise} from './map.js';
import {art} from './atlas.js';
import {pointLight} from './atmosphere.js';

// All object lighting is in map space. The two coordinates sit at the fire baskets
// on the rear parapet of the north bridge. Local forge lights follow the building.
const braziers=[21.54,27.55];
function flicker(t,x){return .88+.068*Math.sin(12*t+x)+.05*Math.sin(21*t+5*x)}
export function nightLights(g,buildings,t){
 const a=[];
 if(!art.forge)return a;
 if(g.board==='valley')for(const f of (art.realm?[20.43,28.58]:braziers))a.push({x:f+g.dx,y:g.dy+(art.realm?12.05:12.39),k:flicker(t,f),r:art.realm?2.55:2.17,bridge:true});
 for(const o of buildings){
  if(o.type==='forge'&&o.progress>=1)a.push({x:o.x+(o.orc?.42:-.26),y:o.y+.5,k:.75*flicker(t,o.x),r:2.42});
  if(o.hp<o.maxHp*.5&&o.progress>=1)a.push({x:o.x,y:o.y,k:flicker(t,o.x),r:2.78})
 }
 return a
}
export function cinders(c,lamps,t,v){
 for(const l of lamps){
  if(!l.bridge||l.x<v.x-2||l.x>v.x+v.width+2||l.y<v.y-2||l.y>v.y+v.height+2)continue;
  const x=T*l.x,y=T*(l.y-.38);
  pointLight(c,x,y,37*l.k,'#ff7f223c');
  pointLight(c,x,y,12*l.k,'#ff982590');
  for(let j=0;j<14;j++){
   const p=(t*(.32+noise(j,6)*.41)+j*.317+l.x)%1;
   const dx=(noise(j,89)-.5)*6+p*(Math.sin(p*5+j)*4+11),dy=-p*(15+noise(j,2)*31);
   c.save();c.globalAlpha=(1-p)*.87;
   c.fillStyle=j%3===0?'#ffd47d':'#ff8721';
   c.fillRect(x+dx,y+dy,.45+noise(j,4)*.76,1.13);c.restore()
  }
 }
}
export function lightAt(u,t,lights){
 const x=u.drawX??u.x,y=u.drawY??u.y;
 let warm=0,side=0;
 for(const l of lights){
  const dx=l.x-x,dy=l.y-y,q=Math.max(0,1-(dx*dx+dy*dy)/(l.r*l.r));
  if(q*l.k>warm){warm=q*l.k;side=Math.tanh(dx*3)}
 }
 return {warm,side}
}
// Reuse a single tiny buffer only for the models beside a fire.
// Tint inside their actual silhouette so that air between the arms stays clear.
let lit;
export function reflect(c,sheet,r,k,heat){
 if(!heat||heat.warm<.025)return false;
 const [a,b,w,h,dx,dy]=r;
 if(!lit){lit=document.createElement('canvas');lit.width=lit.height=384}
 const d=lit.getContext('2d');
 d.clearRect(0,0,w,h);d.drawImage(sheet,a,b,w,h,0,0,w,h);
 d.globalCompositeOperation='source-atop';
 const g=d.createRadialGradient(w*(.5+heat.side*.67),h*.33,0,w*(.5+heat.side*.67),h*.33,w*.87);
 g.addColorStop(0,'rgba(255,195,97,'+heat.warm*.51+')');g.addColorStop(.5,'rgba(234,105,34,'+heat.warm*.185+')');g.addColorStop(1,'rgba(235,83,8,0)');
 d.fillStyle=g;d.fillRect(0,0,w,h);d.globalCompositeOperation='source-over';
 c.drawImage(lit,0,0,w,h,dx*k,dy*k,w*k,h*k);
 return true
}
// Once per static map load, fit older painted ground into the same lighting range.
// This runs before dressing and before placing the new stone bridge. No per-frame
// readback and no impact on tile IDs, fog, minimap, elevation or pathfinding.
export function groundLight(c,ice){
 if(!art.forge||!c.getImageData)return;
 const {width:w,height:h}=c.canvas;
 for(let j=0;j<h;j+=256){
  const im=c.getImageData(0,j,w,Math.min(h-j,256)),d=im.data;
  for(let i=0;i<d.length;i+=4){
   const r=d[i],g=d[i+1],b=d[i+2],v=r*.32+g*.54+b*.14;
   const wet=Math.min(1,Math.max(0,(b-r)*.024));
   const meadow=Math.min(1,Math.max(0,(g-b)*.017));
   const f=(ice?.65:.57)-.093*wet;
   const q=(v-90)*f+42;
   d[i]=q+.29*(r-v)+7*meadow-3*wet+(ice?6:1);
   d[i+1]=q+.32*(g-v)+5+wet*4;
   d[i+2]=q+.26*(b-v)+8+wet*3+12*(ice?1:0)
  }
  c.putImageData(im,0,j)
 }
}
// Contact cues must be locked to the ground. A step through a tuft briefly
// occludes the lower part of a boot, without dragging the grass along.
export function verge(c,u,g){
 if(g.board==='frost'||['warship','flier','tanker'].includes(u.type))return;
 const x=(u.drawX??u.x)*T,y=(u.drawY??u.y)*T+10;
 if(g.map[Math.floor((y-10)/T)]?.[Math.floor(x/T)]!=='grass')return;
 const width=u.type==='cyclops'?21:12;
 const i0=Math.floor((x-width)/8),i1=Math.floor((x+width)/8),j0=Math.floor(y/6);
 c.save();c.lineCap='round';
 for(let i=i0;i<=i1;i++)for(let j=j0;j<=j0+1;j++){
  const q=noise(i,j,93),xx=i*8+noise(i,j,8)*7,yy=j*6+noise(i,j,12)*5;
  if(q<.29||yy<y-1.5||yy>y+5||Math.abs(x-xx)>width)continue;
  const k=1-Math.min(1,Math.abs(yy-y-1)/4);
  c.globalAlpha=k*.8;
  for(let b=-2;b<=2;b++){
   c.strokeStyle=b%2?'#887249':'#443d25';c.lineWidth=.64;
   c.beginPath();c.moveTo(xx+b*.51,yy);c.lineTo(xx+b*1.1+q,yy-1.7-noise(i+b,j)*3.3);c.stroke()
  }
 }
 c.restore()
}
// Thin, broken selection ellipse to keep the boot contact and stone surface legible.
export function mark(c,x,y,w,h,red,hover){
 c.save();c.lineCap='round';
 for(const phase of [0,Math.PI]){
  c.beginPath();c.ellipse(x,y,w,h,0,phase+.087,phase+Math.PI-.087);
  c.lineWidth=1.91;c.strokeStyle='#060c09a4';c.stroke();
  c.lineWidth=hover?1.2:.83;c.strokeStyle=red?'#fe7958':hover?'#f5da90':'#9fda7fdb';c.stroke()
 }
 c.restore()
}

// Contact skirt. Cache the illuminated stone and wood once for each crop.
const toned=new WeakMap();
export function masonry(c,sheet,clip,x,y,w,h){
 if(!art.forge||!c.filter){c.drawImage(sheet,...clip,x,y,w,h);return}
 let cache=toned.get(sheet);
 if(!cache){cache=new Map();toned.set(sheet,cache)}
 const key=clip.join(',');
 let plate=cache.get(key);
 if(!plate){
  plate=document.createElement('canvas');plate.width=clip[2];plate.height=clip[3];
  const b=plate.getContext('2d');b.filter='saturate(.71) brightness(.84)';
  b.drawImage(sheet,...clip,0,0,plate.width,plate.height);b.filter='none';
  const g=b.createLinearGradient(0,plate.height*.6,0,plate.height);
  g.addColorStop(0,'#221f1700');g.addColorStop(.83,'#20191433');g.addColorStop(1,'#1b1b17aa');
  b.globalCompositeOperation='source-atop';b.fillStyle=g;b.fillRect(0,0,plate.width,plate.height);
  cache.set(key,plate)
 }
 c.drawImage(plate,x,y,w,h)
}
let apron;
export function footings(c,o,x,y,w){
 if(!art.stoneford||o.type==='dock'||o.type==='rig')return;
 if(!apron){
  apron=document.createElement('canvas');apron.width=384;apron.height=144;
  const b=apron.getContext('2d');
  b.drawImage(art.stoneford,76,402,384,144,0,0,384,144);
  b.scale(192,72);b.globalCompositeOperation='destination-in';
  const edge=b.createRadialGradient(1,1,.45,1,1,1);edge.addColorStop(0,'black');edge.addColorStop(1,'transparent');
  b.fillStyle=edge;b.fillRect(0,0,2,2)
 }
 c.drawImage(apron,x-.718*w,y-w*.393,w*1.435,w*.52);
 c.save();c.translate(x,y-w*.146);c.scale(w,w*.392);
 const g=c.createRadialGradient(0,0,.04,0,0,.59);
 g.addColorStop(0,'#060806e4');g.addColorStop(.62,'#060804aa');g.addColorStop(1,'#08080300');
 c.fillStyle=g;c.fillRect(-.6,-.6,1.2,1.2);
 c.restore()
}
