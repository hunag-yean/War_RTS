import {gridTerrain,entityBlock,resourceBlock,routes} from './grid.js';
import {W,H,T,cell,noise,inside} from './map.js';
import {R,at,oval,block,path,team,ink,timber,wood,white,oak,stone,rock,bar,tree,mine,building,banner,BLUE,RED} from './scenery.js';
import {terrain as basic} from './scenery.js';
import {art} from './atlas.js';
import {pitch} from './depth.js';
import {spell} from './combat.js';
import {paintField,ghost} from './field.js';
import {vignette} from './atmosphere.js';
let surface;
export function terrain(g){miniBack=miniGame=null;return art.ready?(surface=art[(g.large?'wide':'')+g.board]):basic(g)}
function unit(c,u,sel,t){
 const a=team(u),walk=u.path.length?Math.round(Math.sin(t*14+u.id)*2):0;
 at(c,u.x*T,u.y*T,()=>{
  oval(c,1,7,12,5,'#1b331ca0');
  if(sel){oval(c,0,6,14,7,'#1c4e22',3.6);oval(c,0,6,14,7,'#57ff39',2.2)}
  c.save();c.scale(u.face,1);
  if(u.type==='catapult'){
   block(c,-13,-6,26,14,ink);R(c,-11,-4,22,10,oak);R(c,-11,-4,22,4,a[1]);
   for(let x of [-12,4]){block(c,x,1,10,10,ink);block(c,x+1,2,8,8,wood);R(c,x+3,4,4,4,timber)}
   path(c,[-8,0,0,-13,8,0],ink,4);path(c,[-8,0,0,-13,8,0],wood,2);
   let end=u.swing>0?9:-9;path(c,[6,0,end,-16],ink,6);path(c,[6,0,end,-16],oak,4);rock(c,end,-16,11);
  }else{
   if(u.type==='rider'){
    block(c,-14,-5,26,12,timber);block(c,7,-11,10,11,oak);
    R(c,-10,5,4,6+walk,ink);R(c,6,5,4,6-walk,ink);c.translate(-2,-6)
   }else for(let k of [-1,1]){R(c,k*4-2,3,5,6+walk*k,ink);R(c,k*4-1,4,4,3+walk*k,timber)}
   block(c,-9,-8,18,14,ink);R(c,-7,-7,14,11,a[1]);R(c,-6,-7,7,10,a[2]);R(c,-7,1,14,2,a[0]);R(c,-1,1,3,2,white);
   R(c,-10,-4,4,6,ink);R(c,-9,-3,4,4,a[2]);R(c,7,-5,4,7,timber);
   const skin=u.team?'#99cc5b':'#ffbb71';
   block(c,-6,-16,14,12,ink);R(c,-4,-14,11,8,skin);R(c,-5,-11,3,5,timber);R(c,4,-11,2,2,ink);
   if(u.type==='worker'){
    R(c,-8,-17,14,5,timber);R(c,-6,-19,11,5,'#f2ad36');R(c,-5,-19,9,2,'#ffe973');R(c,-7,-16,14,2,a[1]);R(c,-10,-14,20,3,timber);R(c,-9,-14,18,2,'#ffd751');
    if(u.carry){block(c,-12,-10,7,10,timber);R(c,-11,-9,6,7,u.carryType==='wood'?wood:'#ffdc40')}
    else{R(c,9,-11,2,14,timber);R(c,6,-12,8,3,stone)}
   }else if(u.type==='ranger'){
    block(c,-9,-17,16,8,a[0]);R(c,-7,-17,12,5,a[1]);R(c,-5,-18,9,3,a[2]);R(c,-6,-15,12,2,'#9dde59');R(c,-3,-7,9,3,a[0]);
    path(c,[9,-13,14,-7,14,-2,9,5],timber,3);path(c,[9,-13,13,-7,13,-2,9,5],wood,1);R(c,9,-12,1,17,white);
   }else{
    block(c,-7,-18,15,7,ink);R(c,-5,-17,12,5,stone);R(c,-3,-17,8,2,'#edeed6');R(c,-7,-13,15,2,a[1]);R(c,-2,-21,5,5,a[2]);
    if(u.team){R(c,-10,-14,4,5,skin);R(c,5,-8,2,4,white)}
    block(c,-11,-7,11,13,ink);R(c,-10,-6,9,10,a[2]);R(c,-9,-5,7,9,a[1]);R(c,-6,-4,2,6,white);R(c,-8,-2,6,2,white);
    c.save();c.translate(9,0);c.rotate(u.swing?1.6*Math.sin(u.swing*10):.18);R(c,-2,-16,5,16,ink);R(c,-1,-15,3,13,stone);R(c,-1,-14,1,11,white);R(c,-4,-3,9,2,wood);c.restore();
   }
  }
  if(u.flash>0)R(c,-7,-12,14,16,'#fff6bc80');
  c.restore();
  if(sel||u.hp<u.maxHp)bar(c,-12,-26,24,Math.max(0,u.hp/u.maxHp),u.team);
 });
}
function effect(c,fx){
 if(['ruin','quake','promotion','timberfall','cavein','sigil'].includes(fx.kind))return;
 const f=1-fx.life/fx.max;
 let x=fx.x*T,y=fx.y*T;
 if(fx.kind==='stone'||fx.kind==='bolt'){
  x+=(fx.tx-fx.x)*T*f;y+=(fx.ty-fx.y)*T*f;
  if(fx.kind==='stone'){
   oval(c,x,y+5,6,3,'#15221e80');rock(c,x,y-8-Math.sin(f*3.14)*58,13);
  }else path(c,[x,y-5,x-(fx.tx-fx.x)*2,y-(fx.ty-fx.y)*2-5],white,2);
 }else if(fx.kind==='gold'||fx.kind==='wood'){
  c.font='bold 13px monospace';c.fillStyle=ink;c.fillText('+'+fx.amount,x-9,y-17-f*15);c.fillStyle=fx.kind==='gold'?'#ffed5d':'#ffdaaa';c.fillText('+'+fx.amount,x-10,y-18-f*15);
 }else{
  c.globalAlpha=1-f;
  if(fx.kind==='ring'||fx.kind==='target'){oval(c,x,y,4+f*21,4+f*21,fx.kind==='ring'?'#8cff4b':'#ff793e',2);oval(c,x,y,1+f*13,1+f*13,'#fffab8',1)}
  else{
   let n=fx.kind==='blast'?34:14;
   if(fx.kind==='slash')path(c,[x-10,y+4,x,y-9,x+11,y-14],white,3);
   if(n===34)oval(c,x,y,n*f,n*f,'#ffbc56',5);
   for(let i=0;i<11;i++)R(c,x+Math.cos(i*6.93)*n*f,y+Math.sin(i*6.93)*n*f-7,3,4,i%2?'#ffde5a':'#ff8134')
  }
  c.globalAlpha=1;
 }
}
function fog(c,g){
 const {W,H,inside,cell}=g;
 const f=g.fog[0],m=c.getTransform();c.save();c.resetTransform();
 for(let j=0;j<H;j++){
  for(let i=0;i<W;){
   const state=f[j*W+i];let k=i+1;while(k<W&&f[j*W+k]===state)k++;
   if(state<2){
    const l=Math.round(m.a*i*T+m.e),r=Math.round(m.a*k*T+m.e),top=Math.round(m.d*j*T+m.f),bottom=Math.round(m.d*(j+1)*T+m.f);
    R(c,l,top,r-l,bottom-top,state?'#30333db5':'#000000');
   }
   i=k;
  }
 }
 c.restore();
}
export function render(c,g,bg,v,sel,mode,p,drag,shake){
 const {W,H,inside,cell}=g;
 const z=v.scale*T;c.imageSmoothingEnabled=false;c.fillStyle='#000';c.fillRect(0,0,c.canvas.width,c.canvas.height);
 c.save();c.translate(Math.round(-v.x*z+shake.x),Math.round(-v.y*z*pitch(v)+shake.y));c.scale(v.scale,v.scale*pitch(v));
 const rich=art.ready&&!v.grid;
 if(rich)paintField(c,g,bg,v,sel,v.over);
 else{
 if(v.grid)gridTerrain(c,g);else c.drawImage(bg,0,0);
 for(const o of g.resources){
  if(!g.known.get(o.id))continue;
  if(v.grid)resourceBlock(c,o);else if(o.type==='gold')mine(c,o);else tree(c,o);
 }
 for(let j=0;j<H;j++)for(let i=0;i<W;i++)if(g.map[j][i]==='water'&&noise(i,j)<.5){
  let a=2+((g.t*8+i*17)%14);R(c,i*T+a,j*T+10,10,1,'#9cdfd9');R(c,i*T+a+6,j*T+12,7,1,'#7fccc9')
 }
 const entities=[...g.buildings,...g.units].filter(o=>g.visible(o)).sort((a,b)=>a.y-b.y);
 if(v.grid)routes(c,sel);
 for(const o of entities)if(v.grid)entityBlock(c,o,sel.includes(o),g.t);else if(o.kind==='building')building(c,o,sel.includes(o),g.t);else unit(c,o,sel.includes(o),g.t);
 for(let fx of g.effects)if(!['ring','target','hurt'].includes(fx.kind))effect(c,fx);
 fog(c,g);
 }
 if(g.mission)beaconMark(c,g,T,T,false);
 for(let fx of g.effects)if(['ring','target'].includes(fx.kind))effect(c,fx);
 for(let b of sel)if(b.rally&&b.team===0)banner(c,b.rally.x*T,b.rally.y*T,b.orc?RED:BLUE,g.t);
 if(mode?.build&&p&&inside(p.x,p.y)){
  const d=mode.spec,plan=mode.build==='wall'?g.wallPlan(drag?.a||p,p):[{x:Math.floor(p.x),y:Math.floor(p.y)}];
  const ok=plan.every(o=>g.canPlace(mode.build,o.x,o.y))&&(mode.build!=='wall'||g.banks[0].gold>=5*plan.length&&g.banks[0].wood>=15*plan.length);
  for(const {x,y} of plan){
  if(rich)ghost(c,mode.build,x*T,y*T,d.w*T,d.h*T,g.orcs[0]);
  R(c,x*T,y*T,d.w*T,d.h*T,ok?'#75ee7088':'#e8553e88');c.lineWidth=2;c.strokeStyle=ok?'#c1ff84':'#ff9a78';c.strokeRect(x*T,y*T,d.w*T,d.h*T);
  }
 }
 if(mode?.caster&&p){
  const u=mode.caster,s=spell(u),ok=g.validCast(u,p);
  oval(c,u.x*T,u.y*T,s.range*T,s.range*T,'#ffe499aa',1.3);
  oval(c,p.x*T,p.y*T,s.radius*T,s.radius*T,ok?'#fff59252':'#ff433d48');
  oval(c,p.x*T,p.y*T,s.radius*T,s.radius*T,ok?'#ffea8d':'#fa735d',1.8)
 }
 if(drag&&!mode){const {a,b}=drag;c.strokeStyle='#92ff68';c.fillStyle='#73fc5933';c.lineWidth=1.5/v.scale;
  c.fillRect(a.x*T,a.y*T,(b.x-a.x)*T,(b.y-a.y)*T);c.strokeRect(a.x*T,a.y*T,(b.x-a.x)*T,(b.y-a.y)*T)}
 c.restore();if(rich&&!v.fast)vignette(c);
}
let miniBack,miniMask,miniFog,miniReport,miniGame;
function miniGround(c,g,w,h){
 const {W,H,inside,cell}=g;
 const width=c.canvas.width,height=c.canvas.height;
 if(!miniBack||miniBack.width!==width||miniBack.height!==height){
  miniBack=document.createElement('canvas');miniMask=document.createElement('canvas');
  miniBack.width=miniMask.width=width;miniBack.height=miniMask.height=height;
  const context=miniBack.getContext('2d');context.imageSmoothingQuality='high';
  context.drawImage(surface,0,0,width,height);miniFog=null
 }
 if(miniGame!==g||!miniFog||miniReport!==g.treeVersion||g.fog[0].some((s,i)=>miniFog[i]!==s)){
  const dst=miniMask.getContext('2d');dst.drawImage(miniBack,0,0);
  for(const r of g.resources)if(g.known.get(r.id)&&r.type==='wood')R(dst,r.gx*w,r.gy*h,r.w*w,r.h*h,'#265c2e');
  for(let y=0;y<H;y++)for(let x=0;x<W;){
   const s=g.fog[0][y*W+x];let j=x+1;
   while(j<W&&g.fog[0][y*W+j]===s)j++;
   if(s<2)R(dst,x*w,y*h,(j-x)*w,h,s?'#2228359c':'#000');
   x=j
  }
  miniReport=g.treeVersion;miniFog=g.fog[0].slice();miniGame=g
 }
 c.drawImage(miniMask,0,0);
 for(const r of g.resources)if((r.type==='gold'||r.type==='oil')&&g.known.get(r.id)){
  for(let y=r.gy;y<r.gy+r.h;y++)for(let x=r.gx;x<r.gx+r.w;x++){
   const s=g.fog[0][cell(x,y)];if(s)R(c,x*w,y*h,w,h,r.type==='oil'?(s===2?'#ef91ff':'#865291'):s===2?'#ffdc3b':'#766534')
  }
 }
}
export function minimap(c,g,v){
 const {W,H,inside,cell}=g;
 const w=c.canvas.width/W,h=c.canvas.height/H;
 c.fillStyle='#000';c.fillRect(0,0,c.canvas.width,c.canvas.height);
 if(surface&&!v.grid)miniGround(c,g,w,h);
 else{
 for(let y=0;y<H;y++)for(let x=0;x<W;x++){
  const s=g.fog[0][cell(x,y)];if(!s)continue;
  const col={road:'#c9aa69',water:'#329cd9',rock:'#929582',bridge:'#9e8149'}[g.map[y][x]]||'#6d9e40';
  R(c,x*w,y*h,w,h,col);
 }
 for(let r of g.resources)if(g.known.get(r.id))R(c,r.gx*w,r.gy*h,r.w*w,r.h*h,r.type==='oil'?'#ef91ff':r.type==='gold'?'#ffdc3b':'#265c2e');
 for(let i=0;i<W*H;i++)if(g.fog[0][i]<2)R(c,(i%W)*w,Math.floor(i/W)*h,w,h,g.fog[0][i]?'#2228359c':'#000');
 }
 for(let o of [...g.buildings,...g.units])if(g.visible(o)){
  const dot=g.large?3.5:5;
  let a=o.w?w*o.w:dot,b=o.h?h*o.h:dot;
  R(c,o.x*w-a/2-1,o.y*h-b/2-1,a+2,b+2,ink);R(c,o.x*w-a/2,o.y*h-b/2,a,b,o.orc?'#ff4738':'#47a4ff')
 }
 if(g.mission)beaconMark(c,g,w,h,true);
 if(v.alert&&g.t-v.alert.t<7){
  const p=(g.t-v.alert.t)%1;
  oval(c,v.alert.x*w,v.alert.y*h,6+14*p,6+14*p,'rgba(255,62,29,'+(1-p)+')',3)
 }
 c.strokeStyle='#fff8c6';c.lineWidth=2;c.strokeRect(Math.max(1,v.x*w),Math.max(1,v.y*h),v.width*w-2,v.height*h-2);
}

function beaconMark(c,g,w,h,mini){
 const m=g.mission;
 if(g.chapter===3){
  if(g.record[0].oil<m.goal)oval(c,m.x*w,m.y*h,mini?7:28+Math.sin(g.t*4)*2,mini?6:20,'#ffe576',mini?1.6:2.2);
  return
 }
 if(g.chapter===2){
  const held=!!m.carrier,r=mini?10:held?16:m.radius*w;
  c.save();c.translate(m.x*w,m.y*h);
  c.beginPath();c.arc(0,0,r,0,Math.PI*2);
  c.strokeStyle='#673619';c.lineWidth=mini?4:3;c.stroke();c.lineWidth=mini?2.5:1.6;c.strokeStyle='#ffdc59';c.stroke();
  if(!held&&m.lit){c.beginPath();c.arc(0,0,r,-Math.PI/2,-Math.PI/2+Math.PI*2*m.lit/(m.limit?1:12));c.strokeStyle='#96ff80';c.lineWidth=4;c.stroke()}
  if(!mini){
   c.translate(held?10:0,held?-44:0);path(c,[0,5,0,-42],'#251420',4);path(c,[0,5,0,-43],'#f4c571',2);
   const f=Math.sin(g.t*6)*2;
   path(c,[1,-41,14,-39,28,-40+f,22,-31,28,-23+f,11,-22,1,-24],'#391c0b');
   path(c,[1,-40,14,-38,26,-39+f,20,-31,26,-24+f,11,-23,1,-25],'#ffbf29');
   path(c,[11,-37,16,-31,11,-26,6,-31],'#a43725');oval(c,0,-42,3.3,3.3,'#fff6ae')
  }else{
   R(c,-3,-3,6,6,'#ffda41');
   if(held){const to=g.hall(0);if(to){c.setLineDash([5,4]);path(c,[0,0,(to.x-m.x)*w,(to.y-m.y)*h],'#ffe487',1.5)}}
  }
  c.restore();return
 }
 if(!g.buildings.some(b=>b.beacon))return;
 const beat=Math.sin(5*g.t),lit=m.wave>0;
 c.save();c.translate(m.x*w,m.y*h);
 const r=mini?10+2*beat:m.radius*w;
 c.beginPath();c.arc(0,0,r,0,Math.PI*2);
 c.strokeStyle='#5c2c08be';c.lineWidth=mini?5:3;c.stroke();
 c.strokeStyle=lit?'#ff962f':'#ffed77';c.lineWidth=mini?3:1.7;
 if(!mini)c.setLineDash([9,6]);c.stroke();c.setLineDash([]);
 if(!mini){
  if(!lit&&m.lit>0){c.beginPath();c.arc(0,0,r,-Math.PI/2,-Math.PI/2+Math.PI*2*m.lit/5);c.strokeStyle='#9dff9c';c.lineWidth=4;c.stroke()}
  c.translate(0,-74+3*beat);
  if(lit){
   const light=c.createRadialGradient(0,0,1,0,0,32);light.addColorStop(0,'#ffff97');light.addColorStop(.5,'#ff7315af');light.addColorStop(1,'#ff4f0000');c.fillStyle=light;c.fillRect(-33,-33,66,66);
   for(let i=0;i<14;i++){
    const f=(g.t*1.8+i*.142)%1;
    c.fillStyle=i%2?'#ffe884':'#ff7821';c.fillRect(8*Math.sin(f*6+i),12-f*36,4*(1-f),8*(1-f))
   }
  }else{
   c.rotate(Math.PI/4);c.fillStyle='#593305';c.fillRect(-10,-10,20,20);c.fillStyle='#ffda51';c.fillRect(-8,-8,16,16);c.fillStyle='#7e390e';c.fillRect(-4,-4,8,8)
  }
 }
 c.restore()
}
