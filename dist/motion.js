import {art} from './atlas.js';
import {noise,T,clamp} from './map.js';
import {oval,path} from './scenery.js';
import {pointLight} from './atmosphere.js';
const tau=2*Math.PI;
// Frame choice and small rigid displacements, all keyed to real game events.
// Nothing here changes the simulation, hit boxes, or line of sight.
export function motion(u,t){
 const moving=u.path.length>0&&u.wait<.17;
 const work=u.type==='worker'&&(u.order==='gather'||u.order==='build')&&!moving&&u.effort>0;
 const wind=u.wind?1-u.wind.left/u.wind.duration:work?(u.effort<.15?u.effort/.15:clamp(1-u.cd/.17,0,1)):0;
 const strike=clamp(u.swing/(work ? .24:.28),0,1);
 const ship=u.type==='warship'||u.type==='tanker',cat=u.type==='catapult',big=u.type==='cyclops',horse=u.type==='rider';
 const ranged=['spear','ranger','cleric','shaman','flier'].includes(u.type);
 const stride=u.stride*(big ? .77:horse ? .62:1);
 const bounce=!art.forge&&moving&&!ship&&!cat&&u.type!=='flier'?Math.abs(Math.sin(stride*tau))*(horse?2.15:big?1.2:1.5):0;
 const hit=u.recoil;
 const elapsed=hit?t-hit.at:1;
 const kick=elapsed>=0&&elapsed<.23?Math.sin(Math.sqrt(elapsed/.23)*Math.PI)*(1-elapsed/.23)*(hit.heavy?6:3.4):0;
 const start=wind*wind*(big?4.2:2.4);
 const reach=(ship||cat?-4:ranged?-1.7:big?6:4)*strike*strike-start;
 const angle=(u.heading??(u.face>0?0:4))*Math.PI/4,fx=Math.cos(angle),fy=Math.sin(angle);
 const dx=reach*fx+kick*(hit?.x||0),dy=-bounce+fy*reach*.83+kick*(hit?.y||0)*.7;
 return {dx,dy,wind,strike,work,moving,stride,fx,fy,angle}
}
export function flag(c,x,y,t,red,s=1){
 c.save();c.translate(x,y);c.scale(s,s);
 path(c,[0,0,0,-24],'#29140f',2.6);path(c,[0,0,0,-25],'#bd8935',1);
 path(c,[-2,-24,0,-29,2,-24,0,-22],'#ffdf83');
 const a=red?['#641728','#b21927','#e53b29','#ff6c38']:['#08256b','#103fba','#1f74f8','#6bcbff'];
 const Y=i=>-22+Math.sin(i*.43-t*5)*i*.12+.04*i;
 for(let i=0;i<19;i++){
  const y=Y(i),h=11-Math.max(0,i-10)*.86;
  const lum=Math.sin(i*.43-t*5+1);
  c.fillStyle=a[lum>.48?2:lum<-.56?0:1];
  c.fillRect(i,y,1.3,h);
  c.fillStyle=a[3];c.fillRect(i,y,1.2,.8);
  c.fillStyle='#e2a241';c.fillRect(i,y+h,1.2,1)
 }
 const m=Y(6)+5.3;
 path(c,[3,m,6,m-4,9,m,6,m+4],'#ffeea4');
 c.restore()
}
export function timbers(c,x,y,w,h,o,t){
 const p=o.progress,span=w*.44,l=x-span,r=x+span,top=y-h*clamp(p+.2,.33,1);
 const stroke=(a,b,d,e)=>{
  path(c,[a,b,d,e],'#361e14',3.6);
  path(c,[a,b-1,d,e-1],'#ac7136',2);
  path(c,[a,b-1.3,d,e-1.3],'#ffcf74',.65)
 };
 for(const i of [l,r])stroke(i,y,i,top-2);
 const width=Math.min(15,w*.19);
 for(const i of [l,r-width]){
  stroke(i,y-3,i+width,y-19);stroke(i,y-19,i+width,y-3);
  if(p>.35)stroke(i,top,i+width,top+13)
 }
 stroke(l-3,top+4,r+3,top+4);
 for(let i=l-1;i<=r+2;i+=7){
  c.fillStyle='#21180c';c.fillRect(i,top+3,1.5,1.5)
 }
 for(const i of [l,r]){
  for(let j=0;j<3;j++)path(c,[i-2,top+2+j*1.7,i+2,top+3+j*1.7],'#754625',.9)
 }
 if(p>.32){
  const lift=top+7+(y-top-13)*(.5+.48*Math.cos(t*3));
  path(c,[r-7,top+3,r-7,lift],'#422114',1.6);
  oval(c,r-7,lift,3,2.8,'#7e5025');path(c,[r-10,lift-1,r-4,lift-1],'#edbd64',1.5)
 }
}
export function workChips(c,e,x,y,f){
 const bark=e.kind==='chop',metal=e.building,n=bark?7:metal?8:10;
 const palette=bark?['#643319','#cb8538','#fdca72','#769139']:metal?['#f09237','#fff299','#fffadc']:['#d28b1b','#ffdf44','#ffffa5'];
 c.save();c.globalAlpha=1-f*f;
 if(!bark)pointLight(c,x,y,8+8*(1-f),metal?'#ffdba5a6':'#ffca1ca6');
 for(let i=0;i<n;i++){
  const vx=44*(noise(i,Math.floor(x))-.5),vy=9+noise(i,Math.floor(y),3)*17;
  const px=x+vx*f,py=y+8*f-vy*f*(1-f)*3.2;
  if(metal)path(c,[px,py,px-vx*.12,py-(8+vy*3.2*(2*f-1))*.12],palette[i%3],1);
  else{
   c.save();c.translate(px,py);c.rotate(f*(5+i));c.fillStyle=palette[i%palette.length];
   c.fillRect(-1.4,-.7,bark?4:2.7,bark?1.5:2.2);c.restore()
  }
 }
 c.restore()
}
export function contact(c,e,x,y,f){
 const heavy=e.heavy,r=heavy?27:19;
 c.save();c.translate(x,y);c.rotate(Math.atan2(e.ny??0,e.nx??1));
 c.translate(-r*.68,0);
 // A tapered arc across the leading edge, facing the actual target.
 for(let i=0;i<9;i++){
  const a=-1.52+f*1.08+i*.22;
  c.beginPath();c.arc(0,0,r,a,a+.25);
  c.lineWidth=(.3+Math.sin((i+1)*.3)*2.9)*(heavy?1.35:1);
  c.strokeStyle=i<3?'#ff921b':i<5?'#ffdf6d':'#fffaee';c.stroke()
 }
 c.restore()
}
export function shock(c,e,x,y,f,fast){
 c.save();c.globalAlpha=1-f;
 const r=(e.kind==='blast'?48:32)*Math.sqrt(f);
 oval(c,x,y+5,r,r*.52,'#fff5afae',1.3);
 if(!fast)for(let i=0;i<9;i++){
  const a=i*2.4,q=(.61+noise(i,3)*.45)*r;
  const pt=(d,b)=>[x+Math.cos(a+b)*q*d,y+5+Math.sin(a+b)*q*d*.58];
  path(c,[...pt(.12,0),...pt(.46,.08),...pt(.58,-.14),...pt(.93,.03)],'#37170dd9',1.55);
  path(c,[...pt(.1,0),...pt(.46,.08),...pt(.57,-.14)],'#ffae2d',.7)
 }
 c.restore()
}
// The route uses only the player's current waypoints. It never marks hidden opponents.
export function trail(c,u,t){
 if(!u?.path?.length||u.team||u.order==='attack')return;
 const dots=u.path;
 let last=u;
 const color=u.order==='attackmove'?'#ff9461':u.order==='gather'||u.order==='return'?'#ffda61':'#abff83';
 c.save();c.globalAlpha=.78;
 for(let i=0;i<dots.length;i++){
  const p=dots[i],q=(t*2.4)%1;
  const x=(last.x+(p.x-last.x)*q)*T,y=(last.y+(p.y-last.y)*q)*T+6;
  oval(c,x,y,2.2,1.9,'#1e2418');oval(c,x,y,1.55,1.35,color);last=p
 }
 oval(c,last.x*T,last.y*T+6,6,3.3,color,1.2);c.restore()
}
