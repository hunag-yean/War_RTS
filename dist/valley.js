import {art} from './atlas.js';
import {W,H,T,clamp,noise} from './map.js';
export const river=y=>25.5+.68*Math.sin((y-.5)*.31+.35);
export const span=y=>2.5+1.55*Math.sin((y-13.5)*Math.PI/11.5)**2;
import {channels} from './worlds.js';
export function ripples(c,t,y0,y1,g){
 const H=g.H;
 c.save();c.lineCap='round';
 for(let i=0;i<(g.large?940:470);i++){
  const y=noise(i,51)*H+Math.sin(i+t*.7)*.045;
  if(y<y0||y>y1)continue;
  const u=noise(i,73),spans=channels(g.board,y,g.large),[l,r]=spans[i%spans.length],x=l+(.06+.86*u)*(r-l);
  if(g.map[Math.floor(y)]?.[Math.floor(x)]!=='water')continue;
  const a=Math.sin(t*1.92+17*i);
  if(a<-.3)continue;
  c.strokeStyle=u<.14||u>.87?'#c2fff6':'#91d9f6';c.globalAlpha=(art.forge?.38:1)*(.09+.36*(a+.3));
  c.lineWidth=.55+noise(i,26)*.9;c.beginPath();c.moveTo(x*T,y*T);c.lineTo(x*T+2+noise(i,37)*5,y*T-.2);c.stroke();
 }
 c.restore()
}

// Permanent detail belongs to the terrain surface. Break up the edge of
// tracks and add small clusters, never another source of wood or obstruction.
export function margins(c,g){
 const ice=g.board==='frost',delta=g.board==='delta';
 c.save();
 for(let j=1;j<g.H-1;j++)for(let i=1;i<g.W-1;i++){
  if(g.map[j][i]!=='grass')continue;
  const q=noise(i,j,337),bank=g.map[j][i-1]==='water'||g.map[j][i+1]==='water';
  const path=g.map[j][i-1]==='road'||g.map[j][i+1]==='road'||g.map[j-1][i]==='road'||g.map[j+1][i]==='road';
  if(!path&&!bank&&q<.82)continue;
  const x=(i+.12+.76*q)*T,y=(j+.12+noise(i,j,338)*.76)*T;
  if(path){
   const wash=c.createRadialGradient(x,y,1,x,y,22);
   wash.addColorStop(0,ice?'#8895a533':'#b98e5733');wash.addColorStop(1,'#a7794800');
   c.fillStyle=wash;c.fillRect(x-22,y-22,44,44)
  }
  c.fillStyle='#1016116e';c.beginPath();c.ellipse(x+2,y,7,2.4,0,0,6.29);c.fill();
  if(ice||q>.91){
   for(let k=0;k<4;k++){
    const r=1+2.4*noise(i+k,j,71),u=x+4*k-6,v=y+Math.sin(8*k);
    c.fillStyle=ice?'#414e60':'#494032';c.beginPath();c.ellipse(u,v,r,r*.7,0,0,6.29);c.fill();
    c.fillStyle=ice?'#ccdfeb':'#a69679';c.fillRect(u-r*.6,v-r*.58,r,.65)
   }
  }else for(let k=0;k<12;k++){
   const dx=(noise(i,j+k,63)-.5)*11,dy=2+noise(i+k,j,42)*(bank?10:5);
   c.fillStyle=(bank?['#4f6538','#829558','#968347']:delta?['#745630','#b18e53','#95783c']:['#465126','#6c762e','#98a453'])[k%3];
   c.beginPath();c.moveTo(x+dx*.73,y+Math.cos(k));c.lineTo(x+dx*1.45,y-dy);c.lineTo(x+dx*.73+1,y);c.fill()
  }
 }
 c.restore()
}

// Clip rippled copies of objects at the actual banks. Fog and actors are
// composed afterwards so a reflection never reveals an unseen enemy.
export function current(c,g,t,v,trees,buildings){
 const start=Math.max(0,Math.floor(v.y)-1),end=Math.min(g.H,Math.ceil(v.y+v.height)+1);
 let seen=false;
 c.save();c.beginPath();
 for(let y=start;y<end;y++)for(const [l,r] of channels(g.board,y+.5,g.large)){
  if(l>v.x+v.width||r<v.x)continue;
  for(let x=Math.max(0,Math.floor(l));x<Math.ceil(r);x++)if(g.map[y]?.[x]==='water'){
   c.rect(x*T,y*T,T,T);seen=true
  }
 }
 if(!seen){c.restore();return}
 c.clip();
 function mirror(img,rect,x,y,w,h){
  const depth=h*.48;
  for(let i=0;i<9;i++){
   const wave=Math.sin(t*2.6+i*1.48+x)*1.7+Math.sin(t*.94-i*3);
   c.globalAlpha=.29*(1-i/9);
   c.drawImage(img,rect[0],rect[1]+rect[3]*(8-i)/9,rect[2],rect[3]/9,x-w*.5+wave,y+depth*i/9,w,depth/9+.6)
  }
 }
 for(const a of trees)mirror(a.plate,[0,0,a.plate.width,a.plate.height],a.x,a.y,a.h*1.56,a.h*1.56);
 for(const b of buildings)mirror(...b);
 c.lineCap='round';
 for(let y=start;y<end;y+=.25)for(const [l,r] of channels(g.board,y,g.large)){
  if(l>v.x+v.width||r<v.x)continue;
  for(const side of [-1,1]){
   const phase=t*1.61+side*4-y*2.74,water=side<0?l:r;
   const x=water*T-side*(4+Math.sin(phase)*3.6),p=y*T+Math.sin(t+y)*1.7;
   c.globalAlpha=.15+.14*Math.sin(phase+.7);
   c.lineWidth=.65+noise(4*y,side)*1.09;c.strokeStyle='#d3faff';
   c.beginPath();c.moveTo(x,p);c.quadraticCurveTo(x-side*2,p+4,x+side*1.3,p+7);c.stroke()
  }
  const k=noise(4*y,87),a=l+.18*(r-l)+k*(r-l)*.64,b=y*T+((t*9+29*k)%25);
  c.globalAlpha=.085+.075*Math.cos(3.1*t+11*y);
  c.strokeStyle='#a3ebef';c.lineWidth=.94;
  c.beginPath();c.moveTo(a*T,b);c.quadraticCurveTo(a*T+2,b+7,a*T-1,b+12);c.stroke()
 }
 c.restore()
}
