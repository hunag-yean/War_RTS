import {W,H,T,cell,noise} from './map.js';
const TAU=Math.PI*2;
let fogLayer,previous,previousGame,fade,grid,cache,im;
// Interpolate a dark halo inside the boundary, never reveal actors in the unknown.
export function haze(c,g,now){
 const {W,H,cell}=g;
 const f=g.fog[0],m=g.large?3:5,w=W*m,h=H*m;
 if(previousGame!==g){
  previousGame=g;previous=null;fade=null;fogLayer=document.createElement('canvas');fogLayer.width=w;fogLayer.height=h;
  grid=new Float32Array(w*h);cache=new Float32Array(w*h);im=fogLayer.getContext('2d').createImageData(w,h)
 }
 if(!previous||f.some((s,i)=>s!==previous[i])){
  const b=fogLayer.getContext('2d'),d=im.data;
  // Two separable, weighted blurs soften the edge toward already visible cells.
  // Map unknown cells to opaque black even when just one corner is unvisited.
  for(let y=0;y<h;y++)for(let x=0;x<w;x++){
   const state=f[cell(x/m,y/m)];grid[y*w+x]=state===2?0:state===1?.295:1
  }
  for(let pass=0;pass<2;pass++){
   for(let y=0;y<h;y++)for(let x=0;x<w;x++){
    const i=y*w+x;
    cache[i]=(grid[i]*6+4*((x?grid[i-1]:1)+(x<w-1?grid[i+1]:1))+(x>2?grid[i-3]:1)+(x<w-3?grid[i+3]:1))/16
   }
   for(let y=0;y<h;y++)for(let x=0;x<w;x++){
    const i=y*w+x;
    grid[i]=(cache[i]*6+4*((y?cache[i-w]:1)+(y<h-1?cache[i+w]:1))+(y>2?cache[i-w*3]:1)+(y<h-3?cache[i+w*3]:1))/16
   }
  }
  for(let y=0;y<h;y++)for(let x=0;x<w;x++){
   const i=y*w+x,k=i*4,state=f[cell(x/m,y/m)];
   const val=grid[i]+(noise(x,y,5)-.5)*.009;
   const a=state===0?1:Math.max(state===1?.64:0,Math.min(1,val*2.35));
   const grey=Math.max(0,Math.min(1,(.41-val)*9));
   d[k]=25*grey;d[k+1]=32*grey;d[k+2]=43*grey;d[k+3]=255*a;
  }
  b.putImageData(im,0,0);previous=f.slice();
 }
 c.save();c.imageSmoothingEnabled=true;
 c.drawImage(fogLayer,0,0,W*T,H*T);
 c.restore()
}
export function shade(c,x,y,rx,ry,weight=.67){
 c.save();c.translate(x,y);c.scale(rx,ry);
 const shadow=c.createRadialGradient(0,0,0,0,0,1);
 shadow.addColorStop(0,'rgba(19,17,13,'+weight+')');shadow.addColorStop(.6,'rgba(20,18,13,'+weight*.79+')');shadow.addColorStop(1,'rgba(19,20,12,0)');
 c.fillStyle=shadow;c.fillRect(-1,-1,2,2);c.restore()
}
export function pointLight(c,x,y,r,color){
 const light=c.createRadialGradient(x,y,0,x,y,r);
 light.addColorStop(0,color);light.addColorStop(1,'rgba(255,167,53,0)');
 c.save();c.globalCompositeOperation='lighter';c.fillStyle=light;c.fillRect(x-r,y-r,r*2,r*2);c.restore();
}
export function smoke(c,x,y,t,count=7,fire=false){
 c.save();
 for(let i=0;i<count;i++){
  const a=(t*.42+i/count)%1,b=3.2+a*10;
  c.globalAlpha=(1-a)*.49;
  const px=x+a*a*23+1.7*Math.sin(7*a+t),py=y-a*(fire?41:27);
  const grad=c.createRadialGradient(px,py,0,px,py,b);
  grad.addColorStop(0,fire?'#141117':'#c7c5b6');grad.addColorStop(1,fire?'#14111700':'#c7c5b600');
  c.fillStyle=grad;c.fillRect(px-b,py-b,2*b,2*b);
 }
 c.restore();
 if(fire){
  pointLight(c,x,y,18,'#ff6a11ab');
  for(let i=0;i<13;i++){
   const k=(t*1.03+i*.11)%1;
   c.fillStyle=k>.6?'#ff6324':'#ffdb59';c.fillRect(x+Math.sin(t*5+i*42)*4+k*4,y-k*18,1.8,2.4)
  }
 }
}
export function birdsAndLeaves(c,t,v,g){
 const {W,H}=g;
 c.save();
 for(let i=0;i<76;i++){
  const x=(noise(i,95)*W+t*.34)%W,y=(noise(i,93)*H+t*.12+Math.sin(i+t)*.13)%H;
  if(x<v.x||x>v.x+v.width||y<v.y||y>v.y+v.height)continue;
  c.globalAlpha=.27+.25*Math.sin(i+t*1.8);
  c.fillStyle='#fffca8';c.fillRect(x*T,y*T,1.7,1.35)
 }
 const a=(t*.04+.02)%1;
 if(a<.7)for(let i=0;i<3;i++){
  let x=(a*(W+1)+i*.68)*T,y=(H*.56-a*14+Math.sin(t*.28)+i*.49)*T;
  const k=Math.sin(10*t+i*.84)*2.3;
  c.globalAlpha=.35;c.strokeStyle='#191c21';c.lineWidth=1.5;c.beginPath();c.moveTo(x-5,y+k);c.lineTo(x-2,y-1);c.lineTo(x,y);c.lineTo(x+2,y-1);c.lineTo(x+5,y+k);c.stroke()
 }
 c.restore()
}
export function vignette(c){
 const {width:w,height:h}=c.canvas;
 if(!fade||fade.w!==w||fade.h!==h){
  const edge=document.createElement('canvas');edge.width=w;edge.height=h;const ec=edge.getContext('2d');
  const gradient=ec.createRadialGradient(w/2,h*.46,Math.min(w,h)*.28,w/2,h*.46,Math.hypot(w,h)*.55);
  gradient.addColorStop(0,'rgba(5,11,13,0)');gradient.addColorStop(.55,'rgba(5,11,13,.07)');gradient.addColorStop(1,'rgba(5,11,13,.47)');
  ec.fillStyle=gradient;ec.fillRect(0,0,w,h);fade={w,h,edge}
 }
 c.drawImage(fade.edge,0,0)
}
