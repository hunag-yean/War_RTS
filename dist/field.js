import {patrolPose} from './patrol.js';
import {isMage,spell} from './combat.js';
import {nightLights,cinders,lightAt,groundLight,verge,mark,masonry,footings} from './diorama.js';
import {model,keyframe,drawShadow} from './foundry.js';
import {stand,cast,houseShadow,blades,sunlight} from './depth.js';
import {cells} from './highland.js';
import {relic,dressTerrain,passSurface} from './moor.js';
import {T,noise} from './map.js';
import {art,actor,structureArt,clans,fleet,landmark,south,north,props} from './atlas.js';
import {shade,pointLight,smoke,birdsAndLeaves,haze} from './atmosphere.js';
import {ripples,margins,current} from './valley.js';
import {oval,path} from './scenery.js';
import {motion,flag,workChips,timbers,contact,shock,trail} from './motion.js';
import {paintedActor,paintActor,beat,drawHeight,usesHighland} from './animation.js';
const tau=Math.PI*2;
const widths={rig:42,refinery:68,hall:119,barracks:104,tower:55,forge:73,dock:74,aerie:71,mill:74,workshop:95,stable:95,shrine:68,farm:86,gold:83};
const village={rig:42,refinery:68,hall:101,barracks:91,tower:55,forge:67,dock:74,aerie:68,mill:72,workshop:91,stable:91,shrine:63,farm:68,gold:74};
const fortified={rig:46,refinery:72,hall:144,barracks:95,tower:46,forge:69,dock:76,aerie:68,mill:74,workshop:91,stable:96,shrine:65,farm:58,gold:78};
export function widthOf(o){
 if(o.type==='wall'||o.type==='gate')return o.vertical?18:35;
 if(art.estate&&o.type==='tower')return 55;
 if(o.type==='hall'&&o.w===5)return [144,158,174][(o.age||1)-1];
 const set=art.classic?(art.castles?fortified:village):widths;
 return set[o.type]+(o.type==='hall'?((o.age||1)-1)*6:0)
}
const heights=[35,39,37,40,48,34];
function asset(c,i,x,y,w,flip=false){
 const rect=landmark[i],h=w*rect[3]/rect[2];
 c.save();c.translate(x,y);if(flip)c.scale(-1,1);
 c.drawImage(art.land,...rect,-w/2,-h,w,h);c.restore();
 return h
}
function towerArt(c,o,x,y,w){
 const [img,rect]=structureArt(o),h=w*rect[3]/rect[2];
 if(img===art.estates||img===art.guilds){
  c.save();c.imageSmoothingEnabled=true;c.imageSmoothingQuality='high';
  c.drawImage(img,...rect,x-w/2,y-h,w,h);c.restore()
 }else if(art.keep3D&&o.type!=='gold')c.drawImage(img,...rect,x-w/2,y-h,w,h);
 else masonry(c,img,rect,x-w/2,y-h,w,h);
 return h
}
function meter(c,x,y,w,k,enemy=false,paint){
 const l=x-w/2;
 if(art.forge){
  c.fillStyle='#080b0bd4';c.fillRect(l-.6,y-.55,w+1.2,3.1);
  c.fillStyle='#3b2924';c.fillRect(l,y,w,1.95);
  c.fillStyle=paint||(enemy?'#d25942':k<.25?'#f17240':k<.5?'#eaa14e':'#85b76a');c.fillRect(l,y,w*k,1.95);return
 }
 c.fillStyle='#110f0c';c.fillRect(l-1,y-1,w+2,5);
 c.fillStyle='#48222a';c.fillRect(l,y,w,3);
 c.fillStyle=paint||(enemy?'#f95435':k<.25?'#ff6431':k<.5?'#ffc52a':'#58eb42');c.fillRect(l,y,w*k,3);
 c.fillStyle='#ffffbe91';c.fillRect(l,y,w*k,.8)
}
function selection(c,x,y,w,h,red=false,hover=false){
 if(art.forge)return mark(c,x,y,w,h,red,hover);
 const color=red?'#ff6039':hover?'#fff1a2':art.epic?'#88fc65':'#54ff32';
 if(art.epic){oval(c,x,y,w,h,'#0b180ec7',2.45);oval(c,x,y,w,h,color,1.18);return}
 oval(c,x,y,w,h,'#121917c9',hover?2.1:3.2);oval(c,x,y,w,h,color,hover?1.2:1.85)
}
function twinkle(c,x,y,a){
 if(a<=0)return;
 c.save();c.translate(x,y);c.globalAlpha=a;
 pointLight(c,0,0,10,'#ffc21e92');c.fillStyle='#fffbd5';
 c.beginPath();
 for(let i=0;i<8;i++){
  const r=i%2?1.25:4+2*a;
  c.lineTo(Math.cos(i*tau/8)*r,Math.sin(i*tau/8)*r);
 }
 c.closePath();c.fill();c.restore()
}
function torch(c,x,y,t){
 c.fillStyle='#391c12';c.fillRect(x-1.5,y-8,3,10);
 c.fillStyle='#c89752';c.fillRect(x-2.5,y-7,5,1.5);
 const a=Math.sin(t*14+x);pointLight(c,x,y-10,14+a*2,'#ffa02399');
 oval(c,x,y-10,2.3,4+a,'#f9601c');oval(c,x,y-10,1.3,3+a*.9,'#fff488')
}
function prop(c,i,x,y,w,flip=false){
 const rect=props[i],h=rect[3]*w/rect[2];
 shade(c,x+1,y-1,w*.61,w*.19,.61);
 c.save();c.translate(x,y);if(flip)c.scale(-1,1);
 c.drawImage(art.props,...rect,-w/2,-h,w,h);c.restore()
}
function flock(c,x,y,t){
 for(let i=0;i<2;i++){
  const phase=(t+i*5.4)%15,dx=phase<5?0:phase<7?(phase-5)*6:phase<13?12:(15-phase)*6;
  const walk=phase>5&&phase<7||phase>13;
  const a=walk?2+Math.floor(t*5)%2:(phase%5>3?0:1);
  prop(c,12+a,x+dx+19*i,y+5*i,14+i,phase>11||phase<2)
 }
}
function structure(c,o,sel,hover,t,fast){
 const x=o.x*T,y=o.y*T,isMine=o.type==='gold',w=widthOf(o),k=o.progress<1?o.w*T: w;
 const bottom=y+o.h*15+2-(o.type==='hall'&&o.w===5?(3-o.age)*6:0);
 const curtain=o.type==='wall'||o.type==='gate';
 if(art.forge&&!curtain)footings(c,o,x,bottom,w);
 shade(c,x+4,bottom-o.h*6,w*.67,o.h*14,art.forge?.55:.84);
 if(sel||hover)selection(c,x,bottom-o.h*6,w*.54,o.h*9,o.team,!sel);
 if(curtain){
  const height=towerArt(c,o,x,bottom,w);
  if(o.progress<1)meter(c,x,bottom-height-4,26,o.progress,false,'#ffc043');
  else{
   if(o.type==='gate'){
    oval(c,x,bottom-1,10,3,o.open?'#95e5a2':'#ecad66',1.5)
   }
   if(o.hp<o.maxHp||hover||sel)meter(c,x,bottom-height-5,24,o.hp/o.maxHp,o.team);
   if(o.reinforced)oval(c,x,bottom-height+4,2,2,'#ffda80')
  }
  return
 }
 if(o.progress<1){
  const d={...o,progress:1},[img,crop]=structureArt(d);
  const h=w*crop[3]/crop[2],reveal=h*o.progress;
  if(art.keep3D){towerArt(c,o,x,bottom,k);timbers(c,x,bottom,k,h,o,t);meter(c,x,bottom-h-6,k*.86,o.progress,false,'#ffc043');return}
  if(o.progress<.44)towerArt(c,o,x,bottom,k);
  if(reveal>.1){
   c.save();c.beginPath();c.rect(x-w/2,bottom-reveal,w,reveal);c.clip();
   c.drawImage(img,...crop,x-w/2,bottom-h,w,h);c.restore()
  }
  timbers(c,x,bottom,k,h,o,t);
  meter(c,x,bottom-h-6,k*.86,o.progress,false,'#ffc043');return
 }
 const ht=towerArt(c,o,x,bottom,k);
 if(art.forge&&o.type==='dock'){
  const sign=o.x>T*.8?-1:1,edge=x+sign*w*.34;
  for(let i=0;i<4;i++){
   const a=Math.sin(t*2+i*6.7);
   c.beginPath();c.ellipse(edge+i*sign*1.2,bottom-6+i*2,11+i*2.35+a,2+a*.37,0,.05,2.94);
   c.strokeStyle='rgba(112,216,255,'+(.26-i*.048)+')';c.lineWidth=.84;c.stroke()
  }
 }
 if(o.type==='refinery')smoke(c,x+(art.estate?(o.orc?.22:.17):o.orc?.18:-.32)*w,bottom-ht*.81,t,fast?3:7);
 if(o.type==='rig'){
  const n=Math.sin(t*4);
  oval(c,x,bottom-5,w*.53,6+n,'#acffff8c',1);
  if(!art.estate){c.fillStyle='#423322';c.fillRect(x-2,bottom-ht*.66,4,7+n*4);c.fillStyle='#ebad60';c.fillRect(x-2,bottom-ht*.52+n*4,4,2)}
 }
 if(art.classic){
  if(isMine){
   for(let i=0;i<4;i++)twinkle(c,x+(art.estate?[16,24,29,-16]:[-16,-4,13,4])[i],bottom-ht*(art.estate?[.39,.22,.29,.48]:[.78,.85,.65,.29])[i],Math.max(0,Math.sin(t*3+i*2.6)**17));
   return
  }
  if(o.type==='forge'){
   const dx=art.castles?(o.orc?.22:-.08)*w:o.orc?-w*.09:-w*.23;
   pointLight(c,x+dx,bottom-ht*.3,16+Math.sin(t*15)*2,'#ff8212b4');smoke(c,x+(art.estate?(o.orc?.19:.03):art.castles&&o.orc?.22:-.22)*w,bottom-ht,t,fast?3:7)
  }
  if(o.type==='hall'&&o.age===1&&!o.orc)smoke(c,x+w*(art.estate?.23:-.31),bottom-ht*.89,t,4);
  if(o.type==='farm'&&!o.orc&&!fast)flock(c,x-17,bottom+5,t);
  if(!art.estate&&o.type==='barracks'&&o.orc)torch(c,x-w*.32,bottom-8,t+o.id);
 }
 if(isMine){
  prop(c,7,x-32,bottom+2,21);
  for(let i=0;i<5;i++)twinkle(c,x+[14,-30,17,4,-15][i],bottom-[53,29,47,19,7][i],Math.max(0,Math.sin(t*3.15+i*2.45)**17));
  pointLight(c,x+2,bottom-16,13,'#ffb51b3b');return
 }
 if(!art.classic&&(o.type==='hall'||o.type==='barracks'||o.type==='tower')){
  flag(c,x+(o.type==='hall'?w*.34:-w*.38),bottom-(o.type==='tower'?9:7),t+o.id,o.orc,o.type==='hall'?1:.76)
 }
 if(!art.classic&&o.orc&&['barracks','farm','stable'].includes(o.type))torch(c,x-w*.29,bottom-5,t+o.id);
 if(o.queue?.length&&!o.team){
  const a=t*4+o.id,rr=16+Math.sin(a)*3;
  pointLight(c,x,bottom-11,rr,'#ffbd54ae');
  if(!fast)for(let i=0;i<4;i++){
   const age=(t+i*.25)%1;
   twinkle(c,x+Math.sin(i*32+age)*w*.18,bottom-6-age*29,Math.sin(age*Math.PI)*.67)
  }
 }
 if(t-o.completedAt<1.2){
  const a=(t-o.completedAt)/1.2;
  c.save();c.globalAlpha=1-a;oval(c,x,bottom-7,w*(.34+a*.37),w*(.13+a*.17),'#ffe276',2);
  for(let j=0;j<9;j++)twinkle(c,x+Math.sin(j*2.4)*w*.42,bottom-ht*(a*.68+noise(j,5)*.4),Math.sin(a*Math.PI));
  c.restore()
 }
 if(o.type==='shrine')pointLight(c,x,bottom-ht*.38,14+4*Math.sin(t*3),o.orc?'#ff533aa0':'#8aeeff95');
 if(!art.classic&&o.type==='hall'){
  if(!o.orc){
   prop(c,6,x-44,bottom+6,21);prop(c,6,x+44,bottom+6,21,true);
   for(const side of [-1,1])pointLight(c,x+side*37,bottom-13,13,'#ffac2396')
  }
  torch(c,x-15,bottom-6,t);torch(c,x+15,bottom-6,t)
 }else if(!art.classic&&o.type==='forge'){
  pointLight(c,x+18,bottom-21,19,'#ff931590');smoke(c,x+18,bottom-ht+5,t);
 }else if(!art.classic&&o.type==='farm'&&!o.orc){
  smoke(c,x-22,bottom-ht+3,t,5);
  prop(c,4,x+42,bottom+2,23);prop(c,4,x+58,bottom-5,23);flock(c,x+28,bottom+11,t)
 }
 else if(!art.classic&&o.type==='barracks'&&!o.orc){
  smoke(c,x+32,bottom-ht+4,t,5);prop(c,5,x-43,bottom+1,24);prop(c,7,x+45,bottom+3,27)
 }
 if(o.flash>0)pointLight(c,x,y,40,'#ffbd657d');
 if(o.hp<o.maxHp/2){
  smoke(c,x-w*.2,y-ht*.28,t,12,true);smoke(c,x+w*.24,y+7,t+.5,10,true)
 }
 const top=bottom-ht-5;
 if(sel||hover||o.hp<o.maxHp)meter(c,x,top,k*.67,o.hp/o.maxHp,o.team);
 if(o.queue?.length&&!o.team){const q=o.queue[0];meter(c,x,top+6,k*.67,1-q.left/q.total,false,'#64d7ff')}
}
function cargo(c,u){
 const wood=u.carryType==='wood';
 if(wood){
  for(let i=0;i<3;i++){
   c.save();c.translate(-13,i*3-12);c.rotate(.28);
   c.fillStyle='#4a2514';c.fillRect(-5,-2,15,4);c.fillStyle='#ba7537';c.fillRect(-5,-1.5,15,1);
   oval(c,-5,0,2,2,'#3e2415');oval(c,-5,0,1.5,1.5,'#ffd18b');c.restore()
  }
 }else{
  oval(c,-10,-10,6,6,'#522b18');oval(c,-10,-10,5,5,'#b56927');
  path(c,[-15,-12,-14,-16,-9,-19,-5,-16,-5,-13,-11,-11],'#ffca13');
  path(c,[-14,-15,-10,-17,-8,-16],'#fff799',1.6);
  pointLight(c,-10,-15,9,'#ffb92266')
 }
}
export function pose(u,t,m=motion(u,t)){
 if(u.type==='tanker')return [art.harbor,[structureArt(u)[1]],0,0,36];
 const cat=u.type==='catapult',walk=!!u.path.length&&u.wait<.17;
 let a=0;
 if(u.swing>0)a=cat?Math.ceil(u.swing*10):3;
 else if(m.wind>0)a=cat?2:m.wind>.5?2:1;
 else if(u.type==='flier')a=[1,0,2,0][Math.floor((t+u.id)*7)%4];
 else if(!cat&&walk)a=[0,1,0,2][Math.floor(m.stride*4)%4];
 else if(cat&&u.cd>.4)a=Math.max(0,Math.ceil((u.cd-1.6)*1.7));
 const red=+u.orc;
 let row={cyclops:+u.elite,spear:2,worker:u.orc?3:undefined,cleric:4,shaman:5}[u.type];
 if(row!==undefined)return [art.clans,clans,row,a,[52,54,40,35,41,42][row]];
 row={hero:red,flier:2+red,warship:4+red}[u.type];
 if(row!==undefined)return [art.fleet,fleet,row,a,[49,51,34,39,51,51][row]];
 row=actor[u.type];return [u.up?art.rear:art.units,u.up?north:south,row,Math.min(3,a),heights[row]]
}
function pawn(c,u,sel,hover,t,fast){
 const m=motion(u,t);
 const [sheet,cuts,row,a]=pose(u,t,m),size=drawHeight(u),rect=cuts[row*4+a],factor=size/cuts[row*4][3];
 const w=rect[2]*factor,h=rect[3]*factor;
 const ship=u.type==='warship'||u.type==='tanker',fly=u.type==='flier',r=u.type==='cyclops'?(u.elite?28:25):ship||fly?22:['catapult','rider','hero'].includes(u.type)?18:u.type==='worker'?11.5:13;
 const x=(u.drawX??u.x)*T,y=(u.drawY??u.y)*T+11;
 const z=fly?15+3*Math.sin(t*4+u.id):ship?Math.sin(t*3+u.id):0;
 if(usesHighland(u)&&!fast&&!art.relief)shade(c,x+size*.13,y+size*.04,r*1.5,r*.65,.45);
 if(model(u)){
  const w=u.type==='rider'?r*1.11:r*.77;
  shade(c,x+m.dx,y-2+m.dy,w*1.18,w*.47,.87);
  shade(c,x+m.dx,y-2+m.dy,w*.72,w*.27,.97)
 }else shade(c,x+2,y-3,r*(art.relief?1.05:1.32),r*(art.relief?.45:.58),fly?.63:.9);
 if(ship)oval(c,x,y-2,r+1.5*Math.sin(t*4),r*.45,'#88edffaa',1.7);
 if(!art.forge&&(u.type==='hero'||u.elite))oval(c,x,y-2,r+2,r*.54,'#fed24f99',1.65);
 if(u.haste>t||u.ward>t)pointLight(c,x,y-6,r*1.65,u.ward>t?'#ffec81ad':'#ff6824a8');
 if(!art.forge&&usesHighland(u)&&!sel&&!hover){
  c.save();c.beginPath();c.ellipse(x,y-2,r,r*.47,0,.68,2.46);
  c.strokeStyle='#191614a6';c.lineWidth=2.4;c.stroke();
  c.strokeStyle=u.orc?'#ef553a':'#6bb7ff';c.lineWidth=1.27;c.stroke();c.restore()
 }
 if(sel||hover)selection(c,x,y-2,r*(art.forge?.93:1)+1,r*(art.forge?.406:.46),u.team,!sel);
 if(m.wind>.18&&!m.work&&!fast){
  pointLight(c,x+m.fx*r*.85,y-z-size*.55+m.fy*9,6+m.wind*7,u.orc?'#ff6633b9':'#8edfffac');
 }
 if(ship&&m.moving&&!fast){
  for(let i=0;i<5;i++){
   const p=(t*.87+i*.2)%1;
   oval(c,x-m.fx*(p*27+11),y-1-m.fy*(p*27+11)*.68,5+p*10,2+p*6,'rgba(185,249,255,'+(.4*(1-p))+')',1.7)
  }
 }
 if(!art.forge&&((sel&&m.moving)||m.wind>0)){
  c.save();c.translate(x,y-2);c.scale(1,.58);c.rotate(m.angle);
  path(c,[r+2,-3,r+7,0,r+2,3],m.wind?'#ffda85':'#a7ff73');c.restore()
 }
 const painted=paintedActor(u),forgedBody=painted||model(u);
 c.save();c.translate(x+m.dx,y-z+m.dy-(forgedBody?2.4:0));
 const roll=ship||fly?0:(m.moving?.055*Math.sin(m.stride*tau)*m.fy:0)+(m.wind*-.09+m.strike*.12)*m.fx;
 const animated=art.turn&&art.march;
 if(usesHighland(u)&&!fast&&!art.forge)c.imageSmoothingQuality='medium';
 c.rotate(animated?0:roll);if(!animated)c.scale(u.face,1);
 const active=m.strike&&m.work?1:0;
 if(!fly&&u.path.length&&u.wait<.17){
  for(let j=0;j<3;j++){
   const p=(t*1.55+u.id*.1+j/3)%1;
   oval(c,-m.fx*(animated?1:u.face)*(4+p*9),-3-p*6+j-m.fy*(4+p*10),2+3*p,1+2*p,(ship?'rgba(186,240,255,':'rgba(236,203,141,')+.23*(1-p)+')')
  }
 }
 if(art.realm&&forgedBody&&!painted)u={...u,epoch:t,journey:m,fast,cover:.96+.087*Math.sin(.4*u.x+.28*u.y+t*.7)};
 else if(u.flash>0)c.filter='brightness(1.52) saturate(.69)';
 let poseId=forgedBody?keyframe(u,t,m):undefined;
 if(painted){
  poseId=patrolPose(u,t,m,poseId);
  if(u.type==='catapult'&&u.cd>1.1)u={...u,empty:true}
 }
 if(!animated||!paintActor(c,u,beat(u,t,m),poseId))c.drawImage(sheet,...rect,-w*.5+active,-h,w,h);
 if(!painted&&u.carry&&u.type!=='tanker'){c.save();if(animated)c.scale(u.face,1);c.translate(0,Math.sin(m.stride*tau)*1.25);cargo(c,u);c.restore()}
 if(painted&&!fast&&isMage(u)&&u.spellUntil>t){
  // Read the existing cooldown to accent the cast without adding combat state.
  const age=spell(u).cd-u.spellUntil+t;
  if(age>=0&&age<.48){
   const f=age/.48,cy=-size*.5;
   c.save();c.globalAlpha=1-f;
   pointLight(c,0,cy,18+f*12,u.orc?'#ff561cd9':'#96eaffd9');
   for(let j=0;j<5;j++){
    const a=j*tau/5+f*1.65;
    twinkle(c,(7+13*f)*Math.cos(a),cy+(9+10*f)*Math.sin(a)-8*f,.8)
   }
   c.restore()
  }
 }
 if(u.elite)twinkle(c,u.type==='cyclops'?3:9,-size*.74,.74+.24*Math.sin(t*5));
 c.restore();
 const clearance=art.company&&poseId>=9&&poseId<15?({worker:10,cyclops:12,guard:7,rider:11,hero:8,catapult:9}[u.type]||5):0;
 const top=y-size-z-5-clearance+(ship&&animated?(painted?-5:7):fly&&painted?-5:0);
 if(m.strike&&u.type!=='worker'&&!fast&&['guard','raider','cyclops','rider','hero'].includes(u.type)){
  c.save();c.translate(x,y-size*.39);c.scale(1,.69);c.rotate(m.angle);c.globalAlpha=m.strike*(art.forge?.5:1);
  const heavy=u.type==='cyclops',arc=1.8*(1-m.strike);
  c.beginPath();c.arc(0,0,r+(heavy?16:12),-1+arc*.6,arc-.06);
  c.strokeStyle=heavy?'#ffad46':'#9cdcff';c.lineWidth=heavy?4:2;c.stroke();c.strokeStyle='#fffde2';c.lineWidth=1;c.stroke();c.restore()
 }
 if(u.stun>t)for(let i=0;i<3;i++)twinkle(c,x+11*Math.cos(t*7+i*2.1),top-6+3*Math.sin(t*7+i*2.1),1);
 const bar=!usesHighland(u)||!u.grouped||hover||u.hp<u.maxHp;
 if(!art.cinema&&bar&&(sel||hover||u.hp<u.maxHp)){
  meter(c,x,top,r*1.8,u.hp/u.maxHp,u.team);
  const age=t-u.recoil?.at;
  if(age>=0&&age<.48){
   const bx=x-r*.9+r*1.8*u.hp/u.maxHp;
   c.fillStyle='#fff3a4';c.fillRect(bx,top,r*1.8*Math.min(u.maxHp-u.hp,u.recoil.loss)/u.maxHp*(1-age/.48),3)
  }
 }
 if(!painted&&u.type==='tanker'&&u.carry&&art.harbor){const [pic,rect]=structureArt({type:'oil'});c.drawImage(pic,...rect,x-5,y-12,10,13)}
 if(sel&&u.order==='gather'&&u.work>0)meter(c,x,y+5,r*1.42,Math.min(1,u.work/1.65),false,u.resource.type==='oil'?'#67edff':u.resource.type==='wood'?'#d6a063':'#ffd346');
 if(sel&&bar&&['hero','cleric','shaman'].includes(u.type))meter(c,x,top+5,r*1.8,u.mana/100,false,'#5ab9ff');
 if(!art.forge&&u.type==='hero')twinkle(c,x-r,top-3,.95)
}
// Retain the atlas resolution until projection, just as we do for buildings.
// Bake the shared masonry grade, then light the crown from the upper left.
const crowns=new Map(),trunks=new WeakMap(),silhouettes=new WeakMap();
function canopy(kind,snow){
 const key=[kind,snow,art.forge].join('/');
 if(crowns.has(key))return crowns.get(key);
 const clip=cells.groves[kind],w=clip[2],h=clip[3];
 const plate=document.createElement('canvas');plate.width=w;plate.height=h;
 const b=plate.getContext('2d');
 masonry(b,art.groves,clip,0,0,w,h);
 const light=b.createLinearGradient(0,0,w*.82,h*.88);
 light.addColorStop(0,snow?'#f4fcffbb':'#ffe2a140');
 light.addColorStop(.52,snow?'#a1c6de54':'#38544712');
 light.addColorStop(1,snow?'#25395277':'#13233375');
 b.globalCompositeOperation='source-atop';b.fillStyle=light;b.fillRect(0,0,w,h);
 if(snow&&b.getImageData){
  // Snow sits on lit branch tips. Keep recesses cool and the bole exposed.
  const frame=b.getImageData(0,0,w,h),d=frame.data;
  for(let i=0;i<d.length;i+=4){
   if(!d[i+3])continue;
   const y=i/(4*w*h),v=(d[i]*.28+d[i+1]*.6+d[i+2]*.12);
   const cover=Math.min(1,Math.max(0,(.91-y)*10));
   const frost=cover*Math.min(1,Math.max(0,(v+65*y-119)/63));
   for(let k=0;k<3;k++)d[i+k]+=(Math.min(255,92+v*.79+k*9)-d[i+k])*frost
  }
  b.putImageData(frame,0,0)
 }
 // A dense shaded interior behind the individual leaf clusters keeps
 // the tiny gaps at the perimeter without letting grass show through the crown.
 const mass=document.createElement('canvas');mass.width=w;mass.height=h;
 const m=mass.getContext('2d');
 m.filter='blur(4px)';
 m.drawImage(plate,0,0);m.filter='none';
 const mask=m.getImageData(0,0,w,h),pixels=mask.data;
 for(let i=0;i<pixels.length;i+=4){
  const a=pixels[i+3],y=i/(4*w*h);
  pixels[i]=10;pixels[i+1]=y>.75?15:28;pixels[i+2]=19;
  pixels[i+3]=Math.min(255,Math.max(0,(a-28)*4))*Math.min(1,Math.max(0,((snow ? .88 : .76)-y)*9))
 }
 m.putImageData(mask,0,0);
 b.globalCompositeOperation='destination-over';b.drawImage(mass,0,0);
 b.globalCompositeOperation='source-atop';
 const volume=b.createRadialGradient(w*.34,h*.23,0,w*.42,h*.33,w*.59);
 volume.addColorStop(0,snow?'#e2faff44':kind===1?'#ffc85355':'#bada5644');
 volume.addColorStop(.59,snow?'#44688315':kind===1?'#c3712512':'#16634440');
 volume.addColorStop(1,'#0615228a');
 b.save();b.beginPath();b.rect(0,0,w,h*.72);b.clip();
 b.fillStyle=volume;b.fillRect(0,0,w,h);b.restore();
 // Warm side light on the bark and roots.
 const bark=b.createLinearGradient(0,h*.69,0,h);
 bark.addColorStop(0,'#cc874900');bark.addColorStop(.68,'#e9a35024');bark.addColorStop(1,'#25161355');
 b.fillStyle=bark;b.fillRect(0,h*.69,w,h*.31);
 const result={plate,mass};
 crowns.set(key,result);return result
}
function timber(o,snow){
 const cached=trunks.get(o),mesh=!!globalThis.MoonGate?.ready;
 if(cached&&cached.mesh===mesh&&cached.snow===snow&&cached.forge===art.forge)return cached;
 const q=noise(o.gx,o.gy),x=o.x*T-4+q*8,y=o.y*T+11+noise(o.gx,o.gy,2)*7;
 const pine=snow||noise(Math.floor(o.x/6),Math.floor(o.y/5),41)>.57;
 const kind=pine?2:q>.89?1:q>.46?3:0;
 const h=(pine?69:kind===1?59:54)+noise(o.gx,o.gy,7)*16;
 const seed=Math.floor(noise(o.gx,o.gy,13)*2);
 const yaw=Math.floor(noise(o.gx,o.gy,19)*5)*Math.PI*.4;
 const w=h*(pine ? .74 : .98);
 const data={x,y,h,w,snow,forge:art.forge,kind,seed,yaw,mesh};
 if(mesh){
  data.plate=MoonGate.treeView(kind,seed,snow,yaw);
  data.mass=silhouettes.get(data.plate);
  if(!data.mass){
   data.mass=document.createElement('canvas');data.mass.width=data.mass.height=128;
   const d=data.mass.getContext('2d');
   d.drawImage(data.plate,0,0,128,128);d.globalCompositeOperation='source-in';
   d.fillStyle='#0a1118';d.fillRect(0,0,128,128);
   silhouettes.set(data.plate,data.mass)
  }
 }else Object.assign(data,canopy(kind,snow));
 trunks.set(o,data);return data
}
// The camera projects the root to (0.5, 0.694444) in the figure buffer.
function drawTimber(c,img,x,y,h,fallen=false){
 const size=h*1.56/(fallen ? .54 : 1);
 c.drawImage(img,x-size*.5,y-size*.694444,size,size)
}
function treeShadow(c,o,snow,fast){
 const {x,y,w,h,mass,mesh}=timber(o,snow);
 shade(c,x,y-2,w*.51,9,.9);
 if(fast)return;
 c.save();c.translate(x,y);c.transform(.92,0,-.53,-.39,0,0);
 c.globalAlpha=.38;
 if(mesh)drawTimber(c,mass,0,0,h);else c.drawImage(mass,-w/2,-h,w,h);
 c.restore()
}
function tree(c,o,hover,snow,alpha=1,time=null){
 if(art.epic&&art.groves){
  const {x,y,w,h,plate,mesh}=timber(o,snow);
  c.save();if(art.relief)stand(c,y);
  c.globalAlpha*=alpha;
  if(hover){c.shadowBlur=5;c.shadowColor='#ffdc83'}
  if(mesh){
   const a=timber(o,snow);
   const breeze=time==null?0:Math.sin(time*1.4-x*.022+y*.009)*.78+Math.sin(time*.72-y*.004)*.26;
   const wind=Math.abs(breeze)>.46?Math.sign(breeze):0;
   const side=wind&&MoonGate.treeView(a.kind,a.seed,snow,a.yaw,48,0,wind);
   if(side&&Math.abs(breeze)<.76){
    drawTimber(c,plate,x,y,h);c.globalAlpha*=Math.max(0,(Math.abs(breeze)-.46)/.30)
   }
   drawTimber(c,side||plate,x,y,h)
  }else c.drawImage(plate,x-w/2,y-h,w,h);
  c.restore();
  if(hover)selection(c,x,y-3,17,8,false,true);
  return
 }
 const q=noise(o.gx,o.gy),x=o.x*T-4+q*8,y=o.y*T+11+noise(o.gx,o.gy,2)*7;
 const pine=snow||noise(Math.floor(o.x/6),Math.floor(o.y/5),41)>.57;
 const i=pine?(q>.4?14:15):(q>.53?12:13);
 const w=pine?36+q*12:42+q*14;
 shade(c,x+4,y-8,w*.72,w*.39,.87);
 asset(c,i,x,y,w,noise(o.gx,o.gy,1)>.5)
}
function burst(c,e,f,x,y,fast){
 if(e.kind==='strike'||e.kind==='chop'){workChips(c,e,x,y,f);return}
 if(e.kind==='blast'||e.kind==='slash'&&e.heavy)shock(c,e,x,y,f,fast);
 const blast=e.kind==='blast'||e.kind==='collapse',n=fast?6:blast?28:e.heavy?17:10;
 c.save();c.globalAlpha=1-f;
 if(e.kind==='slash')contact(c,e,x,y-8,f);
 if(blast){
  pointLight(c,x,y,44+f*25,'#ff902baa');oval(c,x,y,5+f*35,4+f*21,'#ffde997a',2);
  for(let i=0;i<7;i++){
   oval(c,x+Math.cos(i*2.31)*f*27,y-f*(11+noise(i,3)*33),4+f*8,4+f*10,'#382b2a99')
  }
 }else pointLight(c,x,y,16,'#ffb545aa');
 for(let i=0;i<n;i++){
  const a=i*2.4,r=(blast?47:21)*(noise(i,2)*.76+.24)*f,px=x+Math.cos(a)*r,py=y+Math.sin(a)*r-28*f*(1-f);
  const b=blast?3.2:1.8;c.fillStyle=i%2?'#ffb034':'#fff2ac';c.fillRect(px,py,b,b)
 }
 c.restore()
}
function fxPaint(c,g,e,fast=false){
 const f=1-e.life/e.max,fly=e.kind==='stone'||e.kind==='bolt';
 const x=T*(fly?e.x+(e.tx-e.x)*f:e.x),y=T*(fly?e.y+(e.ty-e.y)*f:e.y);
 if(g.fog[0][g.cell(x/T,y/T)]!==2)return;
 if(e.kind==='ruin')return;
 if(e.kind==='fall'&&e.figure&&paintedActor(e.figure)){
  c.save();stand(c,y+8);c.translate(x,y+8);
  c.globalAlpha=Math.min(1,(1-f)*3.6);shade(c,0,0,17,5,.76);
  const frame=24+Math.min(3,Math.floor(f*6));
  const heading=art.company||['flier','warship','tanker','catapult'].includes(e.figure.type)?e.figure.heading:Math.cos(e.axis)>0?3:1;
  paintActor(c,{...e.figure,heading},0,frame);c.restore();return
 }
 if(e.kind==='fall'&&art.realm&&e.figure&&globalThis.MoonGate?.has(e.figure)){
  const h=drawHeight(e.figure),s=Math.min(1,f/.7),tilt=Math.round(10*s*s*(3-2*s))/10;
  c.save();stand(c,y+8);c.translate(x,y+8);c.globalAlpha=Math.min(1,(1-f)*3.6);
  shade(c,0,0,h*.51,6,.72);
  const painted=!fast&&MoonGate.draw(c,e.figure,20,h,{axis:e.axis,fall:tilt*1.48,quality:112,pose:[20,0,.22]});
  if(!painted){
   c.rotate((Math.cos(e.axis)<0?-1:1)*tilt*1.48);c.scale(1,1-tilt*.49);
   MoonGate.draw(c,{...e.figure,fast:true,journey:{}},20,h,{pose:[20,0,0]})
  }
  c.restore();return
 }
 if(e.braced&&f<.94){
  c.save();c.translate(x-e.nx*8,y-e.ny*7-9);
  c.globalAlpha=(1-f)*.91;c.rotate(Math.atan2(-e.ny,-e.nx));
  c.strokeStyle='#e1f4ff';c.lineWidth=1.55;
  c.beginPath();c.arc(0,0,7+f*7,-1.02,1.02);c.stroke();c.restore()
 }
 if(['promotion','sigil','quake','timberfall','cavein'].includes(e.kind)){special(c,g,e,x,y,f,fast);return}
 if(e.radius){
  const bright=e.kind==='grace'?'#ffe078':e.kind==='meteor'?'#ff7041':'#8addff';
  const r=e.radius*T*(.32+.68*Math.sin(f*1.57));
  c.save();c.globalAlpha=1-f;
  pointLight(c,x,y,r,bright+'cc');oval(c,x,y,r,r,bright,2.7);
  if(e.kind==='thunder'){
   const vx=Math.sin(Math.floor(f*10)*53)*15;
   const p=[x+vx,y-115,x-9+vx,y-74,x+6+vx,y-80,x-5,y-39,x+8,y-42,x,y];
   path(c,p,'#3071ff9c',8);path(c,p,bright,4.5);path(c,p,'#ffffff',1.9)
  }
  for(let i=0;i<(fast?6:14);i++){
   const a=i*2.399,px=x+Math.cos(a)*r*.83,py=y+Math.sin(a)*r*.83;
   if(e.kind==='thunder')path(c,[px,py,px-6,py-21,px+6,py-17,px-9,py-54],bright,1.5);
   else if(e.kind==='meteor'){
    const v=Math.min(1,(f*2.5)/(1+noise(i,6)));
    const mx=px+(1-v)*36,my=py-90*(1-v);
    path(c,[mx+10,my-30,mx,my],'#ff532578',5);oval(c,mx,my,4,4,'#ff9c24');oval(c,mx,my,2,2,'#fff790')
   }else twinkle(c,px,py-35*f,.8)
  }
  c.restore();return
 }
 if(fly){
  // Match the release height to the thrower and the arrival to its target.
  // Only the painted arc changes. Visibility and collisions use ground cells.
  const launch=art.company?{ranger:19,spear:26,warship:10,catapult:37,flier:34,shaman:23,cleric:24}:null;
  const origin=launch?.[e.actor]??(art.paintedUnits?({flier:35,shaman:30,cleric:30,catapult:32,warship:9}[e.actor]||14):14);
  const targetHeight=art.paintedUnits&&e.target?.type==='flier'?36:14;
  const altitude=a=>origin+(targetHeight-origin)*a+(e.kind==='stone'?65*Math.sin(a*Math.PI):0);
  if(!fast&&(e.kind==='stone'||e.magic)){
   const stone=e.kind==='stone';
   for(let j=1;j<=7;j++){
    const a=f-j*(stone?.016:.04);if(a<0)break;
    const px=(e.x+(e.tx-e.x)*a)*T,py=(e.y+(e.ty-e.y)*a)*T-altitude(a);
    c.save();c.globalAlpha=.48*(1-j/8);oval(c,px,py,2+j*.5,2+j*.48,stone?'#c9ac8d':e.red?'#ff6728':'#5395ff');c.restore()
   }
  }
  if(art.paintedUnits&&e.actor==='warship'){
   const h=y-origin-Math.sin(f*Math.PI)*13;
   oval(c,x,h,4,3.7,'#17192b');oval(c,x-.67,h-1,2.5,2.26,'#5d7394');oval(c,x-1,h-2,1,.86,'#e8eee2');return
  }
  if(e.magic){const h=y-altitude(f);pointLight(c,x,h,16,e.red?'#ff7324dd':'#74d4ffdd');oval(c,x,h,3.2,3.2,'#fff8b2');return}
  if(e.kind==='stone'){
   const h=y-altitude(f);
   oval(c,x,y+3,6,3,'#1a160e9c');
   c.save();c.translate(x,h);c.rotate(f*11);
   oval(c,0,0,6,5.5,'#1a1619');oval(c,-.6,-1,4.8,4,'#756753');oval(c,-1.6,-3,3,1.5,'#c4b8a2');c.restore()
  }else if(art.company&&(e.actor==='spear'||e.actor==='ranger')){
   const spear=e.actor==='spear',arc=spear?12:5,len=spear?22:14;
   const dx=(e.tx-e.x)*T,dy=(e.ty-e.y)*T+origin-targetHeight;
   // The shaft follows the tangent of the same arc used for its tip.
   c.save();c.translate(x,y-altitude(f)-Math.sin(f*Math.PI)*arc);
   c.rotate(Math.atan2(dy-Math.cos(f*Math.PI)*arc*Math.PI,dx));
   path(c,[-len,0,-3,0],spear?'#713727':'#684220',spear?2.5:1.65);
   path(c,[-len,-.4,-3,-.4],'#efc27c',.65);
   path(c,[-6,-1.9,0,0,-6,1.9,-4.9,0],'#deecf0');
   path(c,[-len,-2,-len+4,0,-len,2],spear?'#c54b2c':'#60a4da');
   c.restore()
  }else{
   c.save();c.translate(x,y-7-(targetHeight-14)*f-Math.sin(f*Math.PI)*6);c.rotate(Math.atan2(e.ty-e.y,e.tx-e.x));
   path(c,[-15,0,0,0],'#4c2a12',1.7);path(c,[-5,-2,1,0,-5,2],'#f9f3ca');c.restore()
  }
 }else if(['gold','wood','oil','heal','hurt'].includes(e.kind)){
  c.save();c.globalAlpha=Math.min(1,(1-f)*3);
  c.font=art.forge?'bold 10px Georgia,serif':'bold 14px Georgia,serif';c.textAlign='center';
  const txt=(e.kind==='hurt'?'−':'+')+Math.round(e.amount);c.lineWidth=2.4;c.strokeStyle='#1b140f';
  c.strokeText(txt,x,y-24-f*21);c.fillStyle=e.kind==='oil'?'#93faff':e.kind==='heal'?'#97ff8f':e.kind==='gold'?'#ffdf40':e.kind==='wood'?'#ffe6b5':'#ffae74';c.fillText(txt,x,y-24-f*21);c.restore()
 }else burst(c,e,f,x,y-4,fast);
}
let landscapeCache;
// Trees and rocks use a separate surface. Rebuild it only after a scouting report
// changes the visible treeline, so the base and the moving objects stay independent.
function forest(g,bg,project){
 const {W,H}=g;
 const same=landscapeCache?.game===g&&landscapeCache.project===project&&landscapeCache.realm===art.realm&&landscapeCache.epic===art.epic&&landscapeCache.forge===art.forge&&landscapeCache.relief===art.relief;
 if(same&&landscapeCache.report===g.treeVersion)return landscapeCache.cv;
 const rows=g.resources.filter(o=>o.type==='wood'&&g.known.get(o.id));
 if(project){
  rows.sort((a,b)=>a.y-b.y||a.x-b.x);
  if(same){Object.assign(landscapeCache,{rows,report:g.treeVersion});return landscapeCache.cv}
 }
 // Only paint newly explored cells while scouting. A depleted tree invalidates
 // the surface once, to restore its ground and all overlapping neighbors.
 if(same&&landscapeCache.rows.every(o=>g.known.get(o.id))){
  const {cv,painted}=landscapeCache,c=cv.getContext('2d');
  for(const o of rows)if(!painted.has(o.id)){tree(c,o,false,g.board==='frost');painted.add(o.id)}
  Object.assign(landscapeCache,{rows,report:g.treeVersion});return cv
 }
 const cv=landscapeCache?.cv||document.createElement('canvas');
 if(cv.width!==bg.width||cv.height!==bg.height){cv.width=bg.width;cv.height=bg.height}
 const c=cv.getContext('2d');c.resetTransform();c.drawImage(bg,0,0);groundLight(c,g.board==='frost');c.scale(cv.width/(W*T),cv.height/(H*T));
 c.imageSmoothingQuality='high';dressTerrain(c,g);if(art.epic)margins(c,g);
 if(!project)for(const o of rows)tree(c,o,false,g.board==='frost');
 landscapeCache={project,realm:art.realm,forge:art.forge,epic:art.epic,relief:art.relief,rows,painted:new Set(rows.map(o=>o.id)),cv,game:g,report:g.treeVersion};return cv
}
let backdrop;
function drawBase(c,g,land,v,x,y,w,h,sx,sy){
 function ground(b){
  b.drawImage(land,x*sx,y*sy,w*sx,h*sy,x*T,y*T,w*T,h*T);
  passSurface(g,b,v);
  if(landscapeCache.project){
   for(const o of landscapeCache.rows){
    if(o.y>v.y+v.height+4)break;
    if(o.y>=v.y-2&&o.x>v.x-3&&o.x<v.x+v.width+2)treeShadow(b,o,g.board==='frost',v.fast)
   }
  }
 }
 // Cache the last viewport (including its 2D river overlay), not live actors.
 if(!art.forge||!c.getTransform||!c.canvas||v.fast){ground(c);return}
 const m=c.getTransform(),width=c.canvas.width,height=c.canvas.height;
 const key=[width,height,m.a,m.d,m.e,m.f,g.treeVersion,g.board,g.large,art.realm,art.epic,art.relief].join('/');
 if(backdrop?.g!==g||backdrop?.key!==key){
  const tile=backdrop?.tile??document.createElement('canvas');
  if(tile.width!==width)tile.width=width;if(tile.height!==height)tile.height=height;
  const b=tile.getContext('2d',{alpha:false,willReadFrequently:true});b.setTransform(m.a,0,0,m.d,m.e,m.f);
  b.imageSmoothingEnabled=true;b.imageSmoothingQuality='low';ground(b);
  backdrop={g,key,tile}
 }
 c.save();c.resetTransform();c.drawImage(backdrop.tile,0,0);c.restore()
}
export function paintField(c,g,bg,v,sel,hover){
 const {W,H}=g;
 const t=v.time??g.t;
 c.imageSmoothingEnabled=true;c.imageSmoothingQuality='low';
 const land=forest(g,bg,!!(art.epic&&art.groves)),sx=land.width/W,sy=land.height/H;
 const x=Math.max(0,Math.floor(v.x)-1),y=Math.max(0,Math.floor(v.y)-1);
 const w=Math.min(W-x,Math.ceil(v.width)+3),h=Math.min(H-y,Math.ceil(v.height)+3);
 drawBase(c,g,land,v,x,y,w,h,sx,sy);if(!v.fast)ripples(c,t,v.y,v.y+v.height,g);
 const within=o=>o.x>v.x-3&&o.x<v.x+v.width+3&&o.y>v.y-3&&o.y<v.y+v.height+(art.relief?9:4);
 const list=[];
 for(const r of g.resources)if(r.type!=='oil'&&within(r)&&g.known.get(r.id)===0){
  const pit=r.type==='gold';
  if(art.trades){const [img,rect]=structureArt({type:pit?'pit':noise(r.gx,r.gy,26)>.6?'clearing':'stump'},true);const w=pit?73:19,h=w*rect[3]/rect[2];c.drawImage(img,...rect,r.x*T-w/2,r.y*T+(pit?18:10)-h,w,h)}
 }
 for(const e of g.effects)if(e.kind==='ruin'&&within(e)&&g.fog[0][g.cell(e.x,e.y)]===2)ruins(c,e,t,v.fast);
 if(art.harbor)for(const r of g.resources)if(r.type==='oil'&&g.known.get(r.id)&&within(r)){
  const [img,rect]=structureArt({type:'seam'}),x=r.x*T,y=r.y*T;
  const occupied=g.buildings.some(b=>b.seam===r.id&&g.visible(b));
  const d=occupied?48:(art.relief?33:41)+Math.sin(t*2)*1.4;
  if(art.relief){c.save();c.globalAlpha=.81}
  c.drawImage(img,...rect,x-d/2,y-d*.33,d,d*.66);
  if(art.relief)c.restore();
  if(!occupied){
   for(let j=0;j<4;j++){
    const a=(t*.67+j*.25)%1;oval(c,x+Math.sin(j*41)*10,y+2-12*a,2.9*a,2.6*a,'#120d21');oval(c,x+Math.sin(j*41)*10-1,y+1-12*a,a,a,'#bf9ded')
   }
   if(hover===r)selection(c,x,y,22,14,false,true)
  }
 }
 if(!art.realm&&art.forge&&g.large&&g.atFord){
  for(const team of [0,1]){
   const x=(g.dx+(team?31.62:17.33))*T,y=(g.dy+10.20)*T;
   shade(c,x,y-1,14,5,.62);
   relic(c,g.orcs[team]?10:9,x,y,60,!!team)
  }
 }
 if(!landscapeCache.project&&hover?.type==='wood')selection(c,hover.x*T,hover.y*T+9,17,8,false,true);
 for(const r of g.resources)if(r.type==='gold'&&within(r)&&g.known.get(r.id))list.push(r);
 for(const b of g.buildings)if(within(b)&&g.visible(b))list.push(b);
 const lights=nightLights(g,list,t);
 if(!v.fast)cinders(c,lights,t,v);
 if(art.realm&&g.board==='valley'&&!v.fast)riverSpray(c,g,v,t);
 if(!art.relief)for(const o of list.sort((a,b)=>a.y-b.y))structure(c,o,sel.includes(o),o===hover,t,v.fast);
 if(sel.length===1&&sel[0].kind==='unit'&&!v.fast)trail(c,sel[0],t);
 if(sel.length>1&&!v.fast){
  c.save();c.lineWidth=.96;c.setLineDash([3,5]);c.lineDashOffset=-t*8;
  for(const u of sel){
   if(u.team||!u.path?.length||!['move','attackmove'].includes(u.order))continue;
   c.strokeStyle=u.order==='move'?'#b3e3bb90':'#ffbf83ae';
   c.beginPath();c.moveTo(u.x*T,u.y*T);
   for(const p of u.path)c.lineTo(p.x*T,p.y*T);
   c.stroke();const d=u.path.at(-1);
   oval(c,d.x*T,d.y*T,4,3,u.order==='move'?'#89c682':'#edaa63')
  }
  c.restore()
 }
 // Keep units legible even behind tall rooftops, especially around resource drop-offs.
 const troops=g.units.filter(u=>within(u)&&g.visible(u)).sort((a,b)=>(a.type==='flier')-(b.type==='flier')||a.y-b.y);
 const snow=g.board==='frost',trees=landscapeCache.project?landscapeCache.rows.filter(within):[];
 if(!v.fast&&art.epic){
  const close=o=>g.map[Math.floor(o.y)+1]?.[Math.floor(o.x)]==='water'||g.map[Math.floor(o.y)+2]?.[Math.floor(o.x)]==='water'||g.map[Math.floor(o.y)]?.[Math.floor(o.x)+1]==='water'||g.map[Math.floor(o.y)]?.[Math.floor(o.x)-1]==='water';
  const shore=trees.filter(close).map(o=>timber(o,snow));
  const reflections=list.filter(o=>o.type==='dock'||o.type==='rig'||close(o)).map(o=>{
   const [img,rect]=structureArt(o),w=widthOf(o);
   return [img,rect,o.x*T,o.y*T+o.h*12,w,w*rect[3]/rect[2]]
  });
  current(c,g,t,v,shore,reflections)
 }
 const depth=o=>o.type==='flier'?1e4:o.kind==='unit'?o.y+.33:o.type==='wood'?timber(o,snow).y/T:o.gy+o.h-.06;
 const compare=(a,b)=>depth(a)-depth(b)||a.id-b.id;
 let layers=trees.length?trees.concat(troops).sort(compare):troops;
 if(art.relief){
  // Ground plane first, then depth sorted upright billboards. A roof can
  // occlude a distant unit but fades if that unit would become hard to select.
  layers=list.concat(trees,troops).sort(compare);
  for(const b of list)houseShadow(c,b,widthOf(b));
  for(const unit of troops){
   const p=v.lastTick?.get(unit.id),a=v.alpha??1;
   const u=p&&g.fog[0][g.cell(p.x,p.y)]===2?{...unit,drawX:p.x+(unit.x-p.x)*a,drawY:p.y+(unit.y-p.y)*a}:unit;
   const m=motion(u,t),height=drawHeight(u);
   if(!paintedActor(u)&&!drawShadow(c,u,t,m,height))cast(c,u,m,height,v.fast)
  }
 }
 for(const u of layers){
  if(u.type==='wood'){
   const {x,y,w,h}=timber(u,snow);
   let opacity=1;
   for(const p of troops){
    if(p.type==='flier'||Math.abs(p.x*T-x)>w*.46+6)continue;
    const gap=y-(p.y+.33)*T;
    if(gap<=0||gap>(art.relief?1.34:1)*h)continue;
    opacity=Math.min(opacity,(sel.includes(p)||p===hover) ? .19 : .48)
   }
   tree(c,u,u===hover,snow,opacity,!v.fast&&v.width<32?t:null);
   if(!v.fast&&!snow&&u.id%4===0){
    const a=(t*.29+noise(u.gx,u.gy,49))%1;
    c.save();c.translate(x+w*(a*.46+.13*Math.sin(a*13)),y-h*.9*(1-a));
    c.rotate(a*14);c.globalAlpha=.85*Math.sin(a*Math.PI);c.fillStyle=u.id%3?'#d19739':'#c1ad55';
    c.beginPath();c.ellipse(0,0,2.4,.9,0,0,tau);c.fill();c.restore()
   }
   continue
  }
  if(u.kind!=='unit'){
   c.save();stand(c,u.y*T+u.h*15+2);
   const w=widthOf(u)/T;
   if(troops.some(p=>(sel.includes(p)||p===hover)&&p.type!=='flier'&&Math.abs(p.x-u.x)<w*.49&&p.y+.33< u.gy+u.h&&p.y>u.gy+u.h-w*(art.forge&&u.type==="dock"?.98:1.42)))c.globalAlpha=.52;
   structure(c,u,sel.includes(u),u===hover,t,v.fast);c.restore();continue
  }
  const p=v.lastTick?.get(u.id),a=v.alpha??1;
  const interpolated=p&&g.fog[0][g.cell(p.x,p.y)]===2?{...u,drawX:p.x+(u.x-p.x)*a,drawY:p.y+(u.y-p.y)*a}:u;
  if(art.relief){c.save();stand(c,(interpolated.drawY??u.y)*T+10)}
  const actor=art.forge?{...interpolated,heat:lightAt(interpolated,t,lights)}:interpolated;
  pawn(c,sel.length>1&&sel.includes(u)?{...actor,grouped:true}:actor,sel.includes(u),u===hover,t,v.fast);
  if(art.relief){if(!v.fast)(art.forge?verge:blades)(c,interpolated,g);c.restore()}
 }
 for(const e of g.effects)if(e.kind!=='ring'&&e.kind!=='target')fxPaint(c,g,e,v.fast);
 if(!v.fast){if(art.relief)sunlight(c,g,v,t);if(g.board==='frost')flurries(c,t,v,g);else birdsAndLeaves(c,t,v,g)}
 haze(c,g,t)
}
export function ghost(c,type,x,y,w,h,orc){
 c.save();if(art.relief)stand(c,y+h);c.globalAlpha=.68;
 towerArt(c,{type,orc},x+w*.5,y+h,widthOf({type}));c.restore()
}

function flurries(c,t,v,{W,H}){
 c.save();c.fillStyle='#fcffff';
 for(let i=0;i<220;i++){
  const f=noise(i,18),x=((i*47+t*(.62+f))%W)+.28*Math.sin(t+i),y=(i*29+t*(.83+f))%H;
  if(x<v.x||x>v.x+v.width||y<v.y||y>v.y+v.height)continue;
  c.globalAlpha=.35+f*.4;c.fillRect(x*T,y*T,1+f*1.5,1+f*1.8)
 }
 c.restore()
}

// Render pieces of a collapsing roof in world space. Falling fragments stop
// at the foundation, which remains passable even while the embers cool.
function ruins(c,e,t,fast){
 const a=e.max-e.life,x=e.x*T,y=e.y*T+e.h*15+2,w=widthOf(e);
 if(e.type==='rig'){
  if(a>=2.5)return;
  c.save();c.globalAlpha=Math.max(0,1-a/2.5);
  for(let i=0;i<3;i++){
   const r=6+((a+i*.3)%1)*21;
   oval(c,x,y-15,r,r*.45,'#d2f6ffb0',1)
  }
  for(let i=0;i<6;i++){
   c.save();c.translate(x+Math.sin(i*4)*(5+11*a),y-16+Math.cos(i*4)*(5+6*a));
   c.rotate(i+Math.sin(i*5)*a);c.fillStyle='#402716';c.fillRect(-4,-2,9,4);
   c.fillStyle='#bc8b4b';c.fillRect(-4,-2,8,1.5);c.restore()
  }
  c.restore();return
 }
 c.save();c.globalAlpha=Math.min(1,e.life/3);
 shade(c,x+2,y-15,w*.61,e.h*10,.84);
 if(art.trades){
  const [r,cut]=structureArt({type:'ruin',orc:e.orc},true),h=w*cut[3]/cut[2];
  c.drawImage(r,...cut,x-w/2,y-h,w,h)
 }
 if(a<1){
  const [img,rect]=structureArt(e),h=w*rect[3]/rect[2];
  const n=fast?3:5;
  for(let j=0;j<n;j++)for(let i=0;i<n;i++){
   const k=noise(i,j),s=Math.max(0,a-.2*k),d=Math.min(1,s*s*2.85),bx=(i+.5)/n-.5,by=(j+.5)/n-1;
   if(d>=1)continue;
   c.save();c.translate(x+bx*w*(1+.32*d),y+by*h*(1-d)-s*24*k);
   c.rotate((k-.5)*d*2.9);c.globalAlpha=1-d**3;
   c.drawImage(img,rect[0]+i*rect[2]/n,rect[1]+j*rect[3]/n,rect[2]/n,rect[3]/n,-w/(2*n),-h/(2*n),w/n+.3,h/n+.3);c.restore()
  }
 }
 if(a<7){
  c.globalAlpha=Math.min(1,(7-a)*.5);
  smoke(c,x-w*.15,y-11,t,fast?4:11,a<4);if(!fast)smoke(c,x+w*.23,y-9,t+.53,7,a<3)
 }
 c.restore()
}
function special(c,g,e,x,y,f,fast){
 c.save();c.translate(x,y);c.globalAlpha=Math.min(1,(1-f)*3);
 if(e.kind==='timberfall'){
  const o=g.resources.find(o=>o.id===e.id);
  if(o&&art.epic&&globalThis.MoonGate?.ready){
   const tree=timber(o,g.board==='frost');
   const fall=e.side*Math.max(1,Math.round(16*Math.min(1,2.25*f*f)))*Math.PI/32;
   const img=MoonGate.treeView(tree.kind,tree.seed,tree.snow,tree.yaw,48,fall);
   c.save();c.translate(tree.x-x,tree.y-y);if(art.relief)stand(c,0);
   drawTimber(c,img,0,0,tree.h,true);c.restore()
  }else if(o){
   c.save();c.translate(0,12);c.rotate(e.side*Math.min(1,2.25*f*f)*1.55);
   c.translate(-x,-y-12);tree(c,o,false,g.board==='frost');c.restore()
  }
  for(let i=0;i<8;i++){
   const a=i*2.4;oval(c,Math.cos(a)*f*24,-10+16*f-Math.sin(Math.PI*f)*14*noise(i,2),2,1,i%2?'#80ac30':'#ce883e')
  }
 }else if(e.kind==='cavein'){
  const [img,cut]=structureArt({type:'gold'}),q=Math.max(.001,1-f*1.6),h=56*q;
  c.drawImage(img,...cut,-35,22-h,70,h);
  for(let i=0;i<10;i++)oval(c,(i-4)*8,15-13*Math.sin(f*3)-noise(i,17)*14,f*11+4,f*10+3,'#c79c6baa')
 }else if(e.kind==='promotion'){
  const tint=e.red?'#ff7c44':'#6df0ff';
  pointLight(c,0,-18,37+12*f,tint+'96');
  for(let i=0;i<12;i++){
   const a=i*2.4+f*4,b=22*Math.cos(a),h=Math.sin(a)*9-(i%3+2)*18*f;
   path(c,[b,h,b,h+14],tint,1.6);twinkle(c,b,h,1-f*.7)
  }
  c.textAlign='center';c.font='bold 14px serif';c.strokeStyle='#2d1607';c.lineWidth=3;
  const msg='Lv. '+e.level;c.strokeText(msg,0,-53-16*f);c.fillStyle='#ffef91';c.fillText(msg,0,-53-16*f)
 }else if(e.kind==='quake'){
  const r=(e.elite?59:40)*Math.sqrt(f);
  for(let i=0;i<(fast?6:14);i++){
   const a=i*2.4,b=Math.cos(a),d=Math.sin(a)*.68,z=4*f*(1-f)*(8+noise(i,7)*18);
   path(c,[0,0,b*r*.51,d*r*.37,b*r*.6,d*r*.66,b*r,d*r],'#332225c9',2.4);
   path(c,[b*r*.21,d*r*.18,b*r*.56,d*r*.49,b*r*.67,d*r*.75],e.elite?'#72e6ff':'#ffc054',1.1);
   oval(c,b*r,d*r-z,1.4+noise(i,1)*2,2,'#4c3626')
  }
  oval(c,0,0,r,r*.68,e.elite?'#99fcff':'#ffd478',2.5*(1-f)+.2)
 }else{
  const r=e.extent*T*(.86+f*.14),ink=e.red?'#ffc079':'#fff5bd';
  c.rotate(f*(e.red?1:-1)*.53);
  for(const d of [1,.91])oval(c,0,0,r*d,r*d,ink,1.1);
  for(let i=0;i<12;i++){
   c.rotate(Math.PI/6);
   path(c,[-4,r*.9,0,r*.78,4,r*.9],ink,1.4);
   if(i%2===0&&!fast)path(c,[0,r*.65,0,r*.22],e.red?'#ff944d9c':'#fffaa7ab',2.2)
  }
 }
 c.restore()
}

// Cold spray travels with the river on both sides of the deck. Its two
// disconnected masks keep every moving highlight out of the masonry.
function riverSpray(c,g,v,t){
 const x0=g.dx+24.51,y0=g.dy+13.62;
 if(v.x>x0+5||v.y>y0+8||v.x+v.width<x0-5||v.y+v.height<y0-8)return;
 c.save();c.translate(x0*T,y0*T);c.globalCompositeOperation='lighter';
 for(let i=0;i<143;i++){
  const q=noise(i,19),p=(q+t*(.29+.11*noise(i,36)))%1,d=noise(i,72),side=i%2?1:-1;
  const y=i<76?-212+p*162:97+p*123,x=i<76?(.5-d)*118+Math.sin(p*7+q)*8:side*(31+45*d+7*Math.sin(p*5+i));
  const s=Math.sin(Math.PI*p);
  c.globalAlpha=s*s*(.13+.33*d);c.strokeStyle='#80c0c7';
  c.beginPath();c.moveTo(x,y);c.quadraticCurveTo(x+.76,y+1,x+1.4*Math.sin(p*7+q),y+d*3.5);
  c.lineWidth=.28+.47*q;c.stroke()
 }
 c.globalAlpha=1;
 for(let i=0;i<8;i++){
  const side=i%2?1:-1,x=side*(57+noise(i,28)*32)+17*Math.sin(t*.52+i*3),y=(i<4?-103:163)+26*Math.cos(t*.47+4*i);
  const glow=c.createRadialGradient(x,y,0,x,y,46+12*Math.cos(t*.74+i));
  glow.addColorStop(0,'#6497ae23');glow.addColorStop(1,'#55718b00');
  c.fillStyle=glow;c.fillRect(x-64,y-64,128,128)
 }
 c.restore()
}
