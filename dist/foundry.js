import {reflect} from './diorama.js';
import {forged} from './forged.js';
import {art} from './atlas.js';

// Anchor every pose to the projected model origin. Feet no longer slide when the
// extent of a weapon changes. All eight directions are baked independently.
export function model(u){
 if(!art.forge)return;
 const entry=forged[u.type+(u.orc?'R':'')]||forged[u.type]||forged[u.type+'R'];
 return entry&&art[entry.key]?entry:null
}
export function keyframe(u,t,m){
 if(u.swing>0)return 15+Math.min(4,Math.max(0,Math.floor((1-m.strike)*5)));
 if(u.wind||m.work&&m.wind>0)return 9+Math.max(0,Math.min(5,Math.floor(6*m.wind)));
 if(t-u.recoil?.at>=0&&t-u.recoil?.at<.1)return 20;
 if(m.moving)return 1+(Math.floor(m.stride*8)&7);
 return [0,21,22,23][Math.floor(t*2.14+(u.id||0)*.893)%4]
}
export function marchPreview(action,t){
 return action===1?1+Math.floor(t/84)%8:action===2?[0,9,10,11,12,13,14,15,16,17,18,19,0,0,0,0][Math.floor(t/70)%16]:[0,21,22,23][Math.floor(t/433)%4]
}
function unitScale(u,height){return height/({rider:78,cyclops:70,raider:69,worker:66,hero:78}[u.type]||74)}
export function drawShadow(c,u,t,m,height){
 if(art.realm&&globalThis.MoonGate?.has(u))return true;
 const entry=model(u);
 if(!entry||!art.grounding)return false;
 const frame=keyframe(u,t,m)*8+(u.heading??(u.face<0?4:0));
 const k=unitScale(u,height)*4;
 const x=(u.drawX??u.x)*32+m.dx,y=(u.drawY??u.y)*32+8+m.dy;
 c.drawImage(art.grounding,(frame%48)*48,(Number(entry.key.slice(5))*4+Math.floor(frame/48))*48,48,48,x-19*k,y-22*k,k*48,k*48);return true
}
export function drawFrame(c,u,pose,height){
 if(art.realm&&globalThis.MoonGate?.draw(c,u,pose,height))return true;
 const entry=model(u);if(!entry)return false;
 const sheet=art[entry.key],k=unitScale(u,height)/entry.d;
 const r=entry.cuts[pose*8+(u.heading??(u.face<0?4:0))];
 // UI, offline video exporter and the renderer-independent tests share the same draw list.
 if(reflect(c,sheet,r,k,u.heat)||art.drawSprite?.(c,sheet,r,k))return true;
 c.drawImage(sheet,r[0],r[1],r[2],r[3],r[4]*k,r[5]*k,r[2]*k,r[3]*k);return true
}

// PixiJS Legacy canvas backend: shares a single surface with the terrain, spell
// and fog passes. Cache texture views, the ticker and sprite instances across matches.
export function startStage(canvas,tick){
 const P=globalThis.PIXI;
 const renderer=new P.CanvasRenderer({view:canvas,width:canvas.width,height:canvas.height,
  clearBeforeRender:false,backgroundAlpha:1,resolution:1,autoDensity:false});
 const sprites=new WeakMap(),bases=new WeakMap();
 const stage=new P.Container(),clock=new P.Ticker();
 let draw;
 stage._renderCanvas=()=>draw();
 art.drawSprite=(c,image,r,k)=>{
  if(c.canvas!==canvas)return false;
  let sprite=sprites.get(r);
  if(!sprite){
   let base=bases.get(image);
   if(!base){base=P.BaseTexture.from(image,{scaleMode:P.SCALE_MODES.LINEAR});bases.set(image,base)}
   const [x,y,w,h]=r;
   sprite=new P.Sprite(new P.Texture(base,new P.Rectangle(x,y,w,h)));
   sprites.set(r,sprite)
  }
  const m=c.getTransform(),a=m.a*k,b=m.b*k,d=m.d*k,e=m.c*k;
  sprite.worldTransform.set(a,b,e,d,m.e+a*r[4]+e*r[5],m.f+b*r[4]+d*r[5]);
  sprite.worldAlpha=c.globalAlpha;
  c.save();sprite.renderCanvas(renderer);c.restore();return true
 };
 // The software Canvas backend must also run in displays with a throttled
 // compositor. Drive one Pixi Ticker with a single deadline and yield each frame.
 clock.add(()=>tick(performance.now()));
 function pump(){
  const now=performance.now();
  clock.update(now);
  const idle=document.hidden||!document.getElementById('titleScreen').hidden;
  setTimeout(pump,idle?100:Math.max(1,1000/60-(performance.now()-now)))
 }
 setTimeout(pump,0);
 return {resize:(w,h)=>renderer.resize(w,h),render(fn){draw=fn;renderer.render(stage)}}
}
