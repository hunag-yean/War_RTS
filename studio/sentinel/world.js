// The gameplay solver is renderer-independent. Babylon owns the 3D rig, camera,
// transforms and quaternion blending. A freestanding WebAssembly material pass
// projects the triangles with the same fidelity on GPU-limited laptops.
import { NullEngine } from '@babylonjs/core/Engines/nullEngine.js';
import { Scene } from '@babylonjs/core/scene.js';
import { TransformNode } from '@babylonjs/core/Meshes/transformNode.js';
import { FreeCamera } from '@babylonjs/core/Cameras/freeCamera.js';
import { Camera } from '@babylonjs/core/Cameras/camera.js';
import { Matrix, Vector3, Quaternion } from '@babylonjs/core/Maths/math.vector.js';
import { Logger } from '@babylonjs/core/Misc/logger.js';
import {architecture} from './keeps.js';
import {grow} from './trees.js';
import common from './warm.json';
import { packed, wasm, keys } from './supplies.js';
const bytes=x=>Uint8Array.from(atob(x),c=>c.charCodeAt(0));
const rigs=new Map(),views=new Map(),turns=new Map();
const forward=new Vector3(0,0,1);
let engine,scene,cam,soft,matrices,used=0,ready=false;
const id=(u)=>u.type+(u.orc?'R':'');
const tau=Math.PI*2;
const snap=(v,n)=>Math.round(v*n)/n;
let timberOffset;
function initModels(buf){
 const words=new Int32Array(buf),floats=new Float32Array(buf),src=new Uint8Array(buf);
 let j=0,out=0;
 for(const key of keys){
  const nj=words[j++],nf=words[j++],np=words[j++];
  if(nj>32||nf!==24||np<30||np>600)throw Error('Invalid rig '+key);
  const root=new TransformNode(key,scene);root.rotationQuaternion=Quaternion.Identity();
  const nodes=Array.from({length:nj},(_,i)=>{
   const n=new TransformNode(key+'.'+i,scene);
   n.parent=root;n.rotationQuaternion=Quaternion.Identity();return n
  });
  const poses=Array.from({length:nf},()=>nodes.map(()=>{
   let m=Matrix.FromValues(floats[j],floats[j+4],floats[j+8],0,
      floats[j+1],floats[j+5],floats[j+9],0,floats[j+2],floats[j+6],floats[j+10],0,
      floats[j+3],floats[j+7],floats[j+11],1);
   j+=12;
   const p=Vector3.Zero(),q=Quaternion.Identity(),s=Vector3.One();
   if(!m.decompose(s,q,p))throw Error('Invalid bone matrix');
   return {p,q,s}
  }));
  const k=j-1;words[k]=np;
  for(let i=0;i<np;i++){
   const bone=words[j],nv=words[j+1],nt=words[j+2];
   if(bone>=nj||nv>1600||nt>4000||nv<3||nt<1)throw Error('Invalid geometry');
   j+=5+6*nv+3*nt
  }
  const piece=src.subarray(k*4,j*4);
  if(out+piece.length>6291456)throw Error('Figure buffer full');
  new Uint8Array(soft.memory.buffer,soft.storage()+out,piece.length).set(piece);
  rigs.set(key,{root,nodes,poses,offset:out});out+=piece.length
 }
 timberOffset=out;
 if(j!==words.length)throw Error('Truncated model stream')
}
async function init(){
 if(ready)return true;
 Logger.LogLevels=Logger.ErrorLogLevel;
 engine=new NullEngine({renderWidth:384,renderHeight:384,textureSize:512,deterministicLockstep:true,lockstepMaxSteps:4});
 scene=new Scene(engine);
 cam=new FreeCamera('月門',new Vector3(0,1,1),scene);
 cam.mode=Camera.ORTHOGRAPHIC_CAMERA;cam.upVector.set(0,0,1);
 cam.orthoTop=cam.orthoRight=2.285714;cam.orthoLeft=cam.orthoBottom=-2.285714;
 const stream=new Blob([bytes(packed)]).stream().pipeThrough(new DecompressionStream('gzip'));
 soft=(await WebAssembly.instantiate(bytes(wasm))).instance.exports;
 matrices=new Float32Array(soft.memory.buffer,soft.poses(),32*16);
 initModels(await new Response(stream).arrayBuffer());
 ready=true;return true
}
let lastPitch=-1,cs,sn;
function orient(angle){
 if(lastPitch===angle)return;
 lastPitch=angle;
 const theta=angle*Math.PI/180;
 cam.position.set(0,6*Math.cos(theta),6*Math.sin(theta));cam.setTarget(Vector3.Zero());
 const basis=cam.getViewMatrix(true).m;
 sn=Math.abs(basis[10]);cs=Math.abs(basis[6]);
 if(!Number.isFinite(sn)||sn<.05||cs<.05)throw Error('Invalid view')
}
function solve(r,angle,first,next,f,fall=0,axis=0){
 Quaternion.RotationAxisToRef(forward,angle,r.root.rotationQuaternion);
 if(fall){
  const tilt=Quaternion.RotationAxis(new Vector3(-Math.sin(axis),Math.cos(axis),0),fall);
  tilt.multiplyToRef(r.root.rotationQuaternion,r.root.rotationQuaternion);
 }
 r.root.position.z=fall?.18*Math.sin(fall):0;
 r.root.computeWorldMatrix(true);
 for(let i=0;i<r.nodes.length;i++){
  const j=r.nodes[i],a=r.poses[first][i],b=r.poses[next][i];
  Vector3.LerpToRef(a.p,b.p,f,j.position);Vector3.LerpToRef(a.s,b.s,f,j.scaling);
  Quaternion.SlerpToRef(a.q,b.q,f,j.rotationQuaternion);
  matrices.set(j.computeWorldMatrix(true).m,i*16)
 }
}
// The fixed battlefield camera allows instances to share a depth-tested
// view. Other camera angles and falling trees are projected from the mesh.
const meshes=new Map(),forestViews=new Map();
function treeView(kind,seed,snow,yaw,pitch=48,fall=0,wind=0){
 if(!ready)return null;
 const species=[kind,seed,snow].join('/'),code=[species,yaw,pitch,fall,wind].join('/');
 if(forestViews.has(code))return forestViews.get(code);
 if(wind){
  if(budget<4||windBuilt)return null;
  windBuilt=true
 }
 const start=performance.now();
 let mesh=meshes.get(species);
 if(!mesh){
  mesh=grow(kind,seed,snow);
  if(mesh.length+timberOffset>6291456)throw Error('Forest geometry overflow');
  meshes.set(species,mesh)
 }
 new Uint8Array(soft.memory.buffer,soft.storage()+timberOffset,mesh.length).set(mesh);
 orient(pitch);
 const pose=Matrix.RotationZ(yaw).multiply(Matrix.RotationY(fall));
 matrices.set(fall?pose.multiply(Matrix.Scaling(.54,.54,.54)).m:pose.m);
 if(wind){
  // Wind bends the crown, leaving the root fixed in model space.
  matrices[8]+=wind*.039;matrices[9]+=wind*.012
 }
 const size=256;
 soft.paint(timberOffset,size*2,sn,cs,0,0,0,1,0);
 // Separate shadow and solid samples before antialiasing. Ground shadows
 // belong below the infantry, not in the depth-sorted canopy layer.
 const raw=new Uint8Array(soft.memory.buffer,soft.output(),size*size*16);
 for(let i=3;i<raw.length;i+=4)if(raw[i]<255)raw[i]=0;
 soft.resolve();
 const img=document.createElement('canvas');img.width=img.height=size;
 const ctx=img.getContext('2d'),pixels=ctx.createImageData(size,size);
 pixels.data.set(raw.subarray(0,size*size*4));ctx.putImageData(pixels,0,0);
 if(wind)budget-=performance.now()-start;
 if(forestViews.size>=148)forestViews.delete(forestViews.keys().next().value);
 forestViews.set(code,img);return img
}
const structures=new Map();
function keepView(type,red=false,age=1,stage=3,open=false,yaw=-.43,pitch=36){
 if(!ready)return null;
 const key=[type,red,age,stage,open,yaw,pitch].join('/');
 if(structures.has(key))return structures.get(key);
 const mesh=architecture(type,red,age,stage,open);
 if(mesh.length+timberOffset>6291456)throw Error('Keep buffer full');
 new Uint8Array(soft.memory.buffer,soft.storage()+timberOffset,mesh.length).set(mesh);
 orient(pitch);
 const k=type==='hall'||type==='tower' ? .84 : 1;
 matrices.set(Matrix.RotationZ(yaw).multiply(Matrix.Scaling(k,k,k)).m);
 const size=type==='hall'?384:256;
 soft.paint(timberOffset,size*2,sn,cs,0,0,0,1,0);
 const raw=new Uint8Array(soft.memory.buffer,soft.output(),size*size*16);
 for(let i=3;i<raw.length;i+=4)if(raw[i]<255)raw[i]=0;
 soft.resolve();
 const cv=document.createElement('canvas');cv.width=cv.height=size;
 const ctx=cv.getContext('2d'),pixels=ctx.createImageData(size,size);
 pixels.data.set(raw.subarray(0,size*size*4));ctx.putImageData(pixels,0,0);
 let l=size,t=size,r=0,b=0;
 for(let y=0;y<size;y++)for(let x=0;x<size;x++)if(raw[4*(y*size+x)+3]){
  l=Math.min(l,x);t=Math.min(t,y);r=Math.max(r,x);b=Math.max(b,y)
 }
 const result=[cv,[l,t,r-l+1,b-t+1]];
 if(structures.size>72)structures.delete(structures.keys().next().value);
 structures.set(key,result);return result
}
// Keep the Schmitt-like turn accumulator outside the simulation so replay,
// saving and collision code remain independent of frame rate.
function direction(u,t){
 let goal=((u.heading??2)-2)*Math.PI/4;
 // Face the actual next waypoint between compass headings while marching.
 if(u.journey?.moving&&!u.wind&&!u.swing&&u.path?.length){
  const dx=u.path[0].x-u.x,dy=u.path[0].y-u.y;
  if(dx*dx+dy*dy>.018)goal=Math.atan2(-dx,dy)
 }
 if(!u.id||t==null)return goal;
 const last=turns.get(u.id);
 let a=goal;
 if(last&&t>=last.t&&t-last.t<.42){
  const delta=Math.atan2(Math.sin(goal-last.a),Math.cos(goal-last.a));
  const amount=(t-last.t)*(u.type==='cyclops'?8.6:15);
  a=last.a+Math.max(-amount,Math.min(amount,delta));
  if(Math.abs(delta)<.06)a=goal
 }
 turns.set(u.id,{a,t});return a
}
function phase(u,p,t){
 const m=u.journey;
 if(!m)return [p,p,0];
 if(u.swing>0){
  // Hold contact briefly, then ease out of the follow-through.
  const s=Math.max(0,1-m.strike-.085)/.915;
  const a=15+Math.min(4.999,s*s*(3-2*s)*5);return [Math.min(19,Math.floor(a)),a>=19?0:Math.floor(a)+1,a%1]}
 if(u.wind||m.work&&m.wind>0){const a=9+Math.min(5.999,m.wind*6);return [Math.floor(a),Math.floor(a)+1,a%1]}
 if(u.recoil&&t>=u.recoil.at&&t-u.recoil.at<(u.recoil.heavy?.25:.16)){
  const age=(t-u.recoil.at)/(u.recoil.heavy?.25:.16);
  return [0,20,age<.2?age*5:1-((age-.2)/.8)**2]
 }
 if(m.moving){const a=8*(m.stride%1);return [1+Math.floor(a),1+(Math.floor(a)+1)%8,a%1]}
 const idle=[0,21,22,23,0],a=(t*1.84+(u.id%5)*.84)%4;
 return [idle[Math.floor(a)],idle[Math.floor(a)+1],a%1]
}
// Keep rendering in the command loop bounded. Under load substitute the
// nearest precomputed view of the very same mesh, not the older sprite set.
let budget=Infinity,available,scratch,windBuilt=false;
function beginFrame(art,limit){budget=limit;available=art;windBuilt=false}
function cached(c,key,u,pose,angle,extent){
 const data=common[key];if(!data)return false;
 const [size,slots]=data;
 const j=((Math.round(angle*4/Math.PI)+2)%8+8)%8;
 const [page,x,y,w,h,l,t]=slots[pose*8+j],sheet=available['legion'+page];
 if(!sheet)return false;
 const k=extent/size,dx=(l-size*.5)*k,dy=(t-size*.694444)*k;
 if(u.flash>0||u.heat?.warm>.12){
  if(!scratch){scratch=document.createElement('canvas');scratch.width=320;scratch.height=320}
  const d=scratch.getContext('2d');
  d.clearRect(0,0,w,h);d.drawImage(sheet,x,y,w,h,0,0,w,h);
  d.globalCompositeOperation='source-atop';
  if(u.flash>0)d.fillStyle='#ffe0b64a';
  else{
   const px=w*(.5+u.heat.side*.55);
   const sun=d.createRadialGradient(px,h*.25,0,px,h*.25,w*.92);
   sun.addColorStop(0,'rgba(255,152,47,'+(.47*u.heat.warm)+')');sun.addColorStop(1,'rgba(255,109,31,0)');d.fillStyle=sun
  }
  d.fillRect(0,0,w,h);d.globalCompositeOperation='source-over';
  c.drawImage(scratch,0,0,w,h,dx,dy,w*k,h*k)
 }else c.drawImage(sheet,x,y,w,h,dx,dy,w*k,h*k);
 return true
}
function draw(c,u,p,height,detail={}){
 const key=id(u),r=rigs.get(key)||rigs.get(u.type);
 if(!common[key])return false;
 const t=u.epoch??0,portrait=detail.yaw!==undefined;
 let [a,b,f]=detail.pose||phase(u,p,t),angle=detail.yaw??direction(u,u.epoch);
 const factor=height/(u.type==='rider'?2.02:u.type==='cyclops'?1.98:2.02);
 const extent=factor*4.57143,zoom=Math.abs(c.getTransform().a);
 if(!ready||!r)return !!available&&cached(c,key,u,f>.49?b:a,angle,extent);
 const quality=detail.quality||(portrait?384:extent*zoom>294?320:extent*zoom>186?216:extent*zoom>112?168:128);
 const alpha=detail.pitch||48;
 if(!portrait){
  f=snap(f,zoom>1.45?(u.swing||u.wind?6:4):u.journey?.moving?3:2);
  if(f===1){a=b;f=0}
  angle=snap(angle/tau,zoom>1.45?72:48)*tau
 }
 const fire=snap((u.heat?.warm||0),7),side=snap(u.heat?.side||0,3);
 const hit=u.flash>0?.68:0;
 const cloud=snap(u.cover??1,10);
 const code=[key,detail.fall||0,detail.axis||0,a,f?b:0,f,Math.round(angle*2000),alpha,quality,fire,side,hit,cloud,!!u.fast].join('/');
 let image=views.get(code);
 if(!image){
  const dynamic=!portrait&&available&&(u.journey||detail.fall);
  if(dynamic&&detail.fall&&budget<=0)return false;
  if(dynamic&&(u.fast||(!detail.fall&&(budget<=0||zoom<.89)))&&cached(c,key,u,f>.49?b:a,angle,extent))return true;
  const start=dynamic?performance.now():0;
  orient(alpha);solve(r,angle,a,b,f,detail.fall,detail.axis);
  const aa=portrait||(!u.fast&&zoom>1.1);
  soft.paint(r.offset,aa?quality*2:quality,sn,cs,fire,side,hit,cloud,t);
  if(aa)soft.resolve();
  const data=new Uint8ClampedArray(soft.memory.buffer,soft.output(),quality*quality*4);
  image=document.createElement('canvas');image.width=image.height=quality;
  const d=image.getContext('2d',{willReadFrequently:true}),pixels=d.createImageData(quality,quality);
  pixels.data.set(data);d.putImageData(pixels,0,0);
  if(!portrait){
   if(dynamic)budget-=performance.now()-start;
   views.set(code,image);used+=quality*quality*4;
   while(used>33554432){
    const k=views.keys().next().value,l=views.get(k).width;
    used-=l*l*4;views.delete(k)
   }
  }
 }else {views.delete(code);views.set(code,image)}
 c.drawImage(image,-extent*.5,-extent*.694444,extent,extent);
 return true
}
globalThis.MoonGate={init,treeView,keepView,draw,beginFrame,has:u=>!!common[id(u)],reset:()=>turns.clear(),
 get ready(){return ready},get engine(){return ready?'Babylon.js '+NullEngine.Version+' · WASM':'月門 · 8 向快取'},get count(){return rigs.size}};

