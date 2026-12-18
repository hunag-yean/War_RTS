import {art} from './atlas.js';
import {T,noise} from './map.js';
// Parallel projection of a 3-D world. A ground tile projects to 32 × 23.8.
// Billboard textures contain their own height component at the matching elevation.
export const elevation=48*Math.PI/180;
const sinE=Math.sin(elevation),cosE=Math.cos(elevation);
export function pitch(v){return art.relief&&!v?.grid?sinE:1}
export function toScreen(v,p){
 const z=v.scale*T;
 return {x:(p.x-v.x)*z,y:((p.y-v.y)*pitch(v)-(p.z||0)*cosE)*z}
}
export function onGround(v,x,y){
 const z=v.scale*T;
 return {x:v.x+x/z,y:v.y+y/(pitch(v)*z)}
}
export function stand(c,y){
 c.translate(0,y);c.scale(1,1/sinE);c.translate(0,-y)
}
// A single sun, high on the left. Project the joints of an articulated proxy
// onto the ground, with local coordinates rotated by the unit heading.
export function cast(c,u,m,h,fast){
 const x=(u.drawX??u.x)*T,y=(u.drawY??u.y)*T+8;
 if(u.type==='warship'||u.type==='tanker')return;
 const big=u.type==='cyclops',rider=u.type==='rider',fly=u.type==='flier';
 const w=h*(big?.22:rider?.2:.174);
 const step=m.moving?Math.sin(m.stride*Math.PI*2):0;
 const joint=(side,reach,height)=>{
  const z=height*h+(fly?18:0),dx=reach*h*m.fx-side*w*m.fy,dy=reach*h*m.fy+side*w*m.fx;
  return [x+dx+z*.55,y+dy+z*.47]
 };
 c.save();c.fillStyle=fly?'#191c2359':'#211a2380';c.beginPath();
 function disk(a,r,s=r){
  c.moveTo(a[0]+r,a[1]);c.ellipse(...a,r,s,0,0,Math.PI*2)
 }
 function limb(a,b,r){
  const phi=Math.atan2(b[1]-a[1],b[0]-a[0]),dx=Math.sin(phi)*r,dy=-Math.cos(phi)*r;
  c.moveTo(a[0]+dx,a[1]+dy);c.lineTo(b[0]+dx,b[1]+dy);
  c.lineTo(b[0]-dx,b[1]-dy);c.lineTo(a[0]-dx,a[1]-dy);c.closePath();
  disk(a,r);disk(b,r)
 }
 const core=joint(0,0,.44),head=joint(0,big?.1:.02,.93);
 limb(core,joint(0,0,.69),w*1.23);disk(head,w*.77);
 for(const i of [-1,1]){
  if(!fly)limb(joint(i*.62,step*i*.11,0),core,w*.47);
  const arm=joint(i*1.11,.11+.15*m.strike,.55+.24*m.wind);
  if(!fast)limb(joint(i*.7,0,.69),arm,w*.46);
  if(i===1&&!fast&&!fly){
   if(big)limb(arm,joint(1.35,.26+.28*m.strike,.17+.85*m.wind),w*.41);
   else limb(arm,joint(1.3,.36+.23*m.strike,.69+.42*m.wind),w*.16)
  }
  if(rider||fly)limb(joint(i*(fly?1.9:.5),-.21,.45),joint(0,.33,.57),w*.63)
 }
 if(!fast){
  c.strokeStyle='#261e2321';c.lineWidth=2.3;c.stroke()
 }
 c.fill();c.restore()
}
export function houseShadow(c,o,w){
 const x=o.x*T,y=(o.gy+o.h)*T-5,span=o.h*T*.53;
 const h=o.type==='tower'?w*1.4:o.type==='hall'?w*.84:w*.65;
 const k=h*(o.progress??1);
 c.save();c.translate(x,y);
 // Compact irregular footprints keep directional shadows away from nearby roads.
 const g=c.createLinearGradient(0,-span*.56,k*.5,k*.45);
 g.addColorStop(0,'#1a131b9a');g.addColorStop(.83,'#201b2265');g.addColorStop(1,'#2a1d2613');
 c.fillStyle=g;c.beginPath();c.moveTo(-.41*w,-span*.35);
 c.lineTo(-.22*w,0);c.lineTo(-.17*w+k*.38,k*.28);c.lineTo(.12*w+k*.44,k*.23);
 c.lineTo(.22*w+k*.53,k*.39);c.lineTo(.4*w+k*.55,k*.23);c.lineTo(.39*w+k*.39,k*.03);
 c.lineTo(.43*w+k*.33,k*.19-span*.65);c.lineTo(.34*w,-span);c.closePath();c.fill();c.restore()
}
// Small tufts in front of the boots bind land units to their current terrain.
export function blades(c,u,g){
 if(['warship','flier','tanker'].includes(u.type)||g.map[Math.floor(u.y)]?.[Math.floor(u.x)]!=='grass'||g.board==='frost')return;
 const x=u.drawX??u.x,y=u.drawY??u.y;
 c.save();c.translate(x*T,y*T+10);
 for(let i=0;i<6;i++){
  const a=noise(i,u.id),b=(i-2.5)*3.7;
  c.strokeStyle=i%2?'#b9a04faa':'#5e6e25b5';c.lineWidth=.85;
  c.beginPath();c.moveTo(b,1.5);c.lineTo(b+3*a-1,1-a*4);c.stroke()
 }
 c.restore()
}

// Shared illumination over ground, props and troops, prior to the fog mask.
export function sunlight(c,g,v,t){
 const x=(v.x+v.width*.5)*T,y=(v.y+v.height*.5)*T;
 const shift=Math.sin(t*.092)*46;
 const cloud=c.createLinearGradient(x-292+shift,y-180,x+315+shift,y+172);
 if(art.forge){
  cloud.addColorStop(0,'#e6c9940e');cloud.addColorStop(.38,'#dddcc704');cloud.addColorStop(.87,'#06102321');
  c.save();c.fillStyle=cloud;c.fillRect(v.x*T-2,v.y*T-2,v.width*T+4,v.height*T+4);c.restore();return
 }
 const snow=g.board==='frost';
 cloud.addColorStop(0,snow?'#dbeaff14':'#ffc75c21');
 cloud.addColorStop(.25,'#ffdca208');cloud.addColorStop(.51,'#ffe7b909');
 cloud.addColorStop(.79,snow?'#14254222':'#15223721');cloud.addColorStop(1,'#0c16210e');
 c.save();c.fillStyle=cloud;c.fillRect(v.x*T-2,v.y*T-2,v.width*T+4,v.height*T+4);c.restore()
}
