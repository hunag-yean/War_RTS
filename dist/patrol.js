import {companySprite} from './company.js';
import {silverView} from './heraldry.js';
import {corpsSizes,retinueSprite} from './retinue.js';
import {patrolFrames,patrolScale} from './patrolFrames.js';
// Five painted bearings (N, NE, E, SE, S) share the westward mirrors.
// All cels use the same boot pivot, including the cropped combat poses.
export const patrolSizes={worker:34,guard:40,ranger:37,raider:39,spear:40,...corpsSizes};
export function roleRow(u){
 switch(u.type){
  case 'worker':return u.orc?18:0;
  case 'guard':return 6;
  case 'ranger':return 12;
  case 'raider':return 24;
  case 'spear':return 30;
 }
}
export function patrolCut(u,frame){
 let row=roleRow(u);
 if(u.type==='worker'&&frame<24){
  const pair=u.orc?1:0;
  if(u.carry&&!(frame>=9&&frame<=20)){
   row=48+4*pair+(u.carryType==='wood'?2:0);if(frame>8)frame=0
  }else if(frame>=8&&frame<=19){
   const work=u.order==='build'?1:u.resource?.type==='wood'&&u.order==='gather'?0:-1;
   if(work>=0){row=36+6*pair+work*3;frame-=8}
  }
 }
 const h=u.heading??(u.face<0?4:0);
 const bearing=(h>2&&h<6?4-h:h>5?h-8:h)+2;
 return [...patrolFrames[row*25+frame*5+bearing],h>2&&h<6]
}
export function blitUnit(c,sheet,u,frame=0,scale=1,art){
 if(art?.regalia&&u.type==='guard'&&art.silverGuard)return silverView(c,art.silverGuard,u,frame,scale);
 if(art?.company&&companySprite(c,art,u,frame,scale))return true;
 if(corpsSizes[u.type])return retinueSprite(c,u,frame,scale);
 const [x,y,w,h,dx,dy,left]=patrolCut(u,frame),k=scale/patrolScale;
 c.save();
 if(left)c.scale(-1,1);
 c.imageSmoothingEnabled=true;
 c.imageSmoothingQuality='medium';
 c.drawImage(sheet,x,y,w,h,dx*k,dy*k,w*k,h*k);
 c.restore();return true
}

// Combat supplies the release time. Travel uses distance, while wings and
// the rocking hull keep their rhythm even when a unit is stationary.
export function patrolPose(u,t,m,base){
 const cycle=t+(u.id||0)*.137;
 if(u.stun>t)return 20;
 if(u.swing>0)return base;
 if(u.wind){
  const p=Math.min(1,m.wind+1/(30*u.wind.duration));
  return 9+Math.min(5,Math.floor(p*6))
 }
 if(base===20)return base;
 if(u.type==='flier')return 1+Math.floor(cycle*(m.moving?28:19))%16/2;
 if(u.type==='tanker'&&!m.moving&&u.order==='gather'&&u.work>0)
  return Math.min(19,9+Math.floor(u.work*11/1.65));
 if(u.type==='tanker'||u.type==='warship')return 1+Math.floor(cycle*(m.moving?9:5))%16/2;
 if(m.moving&&corpsSizes[u.type])return 1+(Math.floor(m.stride*16)%16)/2;
 return base
}
const galleryCompany={worker:47,ranger:46,spear:49,raider:50,hero:58,rider:72,cyclops:87,cleric:52,shaman:55,catapult:51,warship:51,flier:62,tanker:47};
const gallerySize={hero:61,rider:62,cyclops:85,cleric:52,shaman:52,catapult:47,warship:57,flier:62,tanker:52};
export function portraitPlacement(u){
 const [height,k,shift]=({rider:[56,3.85,1],cyclops:[65,2.88,0],hero:[46,4.37,0],shaman:[41,4.5,1.7],cleric:[41,4.5,0],flier:[40,2.25,0],catapult:[41,2.92,1.72],warship:[50,2.42,0],tanker:[45,2.8,0]})[u.type]||[patrolSizes[u.type],5,1.2];
 return [72+(u.orc?1:-1)*shift*k,height*k+10,k]
}
// Compare the main pose and all eight headings without changing a battle.
export function patrolGallery(c,art,u,clock,action,label){
 const dirs=['東','東南','南','西南','西','西北','北','東北'];
 const work=action===2&&u.type==='worker',task=Math.floor(clock/2240)%3;
 const carry=art.company&&work&&task<2&&clock%2240>1380;
 const fallen=action===3;
 const oil=u.type==='tanker',bird=u.type==='flier',ship=oil||u.type==='warship';
 const span=u.type==='cyclops'?105:u.type==='catapult'?102:70;
 const stage=Math.floor(clock/span)%16;
 const frame=fallen?[0,20,24,25,26,27,27,27][Math.min(7,Math.floor(clock%2050/128))]:
  carry?1+Math.floor(clock/90)%8:action===2?[0,9,10,11,12,13,14,15,16,17,18,19,0,0,0,0][stage]:
  (action===1||bird||ship)?(corpsSizes[u.type]?1+Math.floor(clock/(action===0?bird?63:174:bird?35:48))%16/2:1+Math.floor(clock/96)%8):
  [0,21,22,23][Math.floor(clock/433)%4];
 const unit=work?{...u,order:task===2?'build':'gather',resource:{type:task?'wood':'gold'},carry:carry?32:0,carryType:task?'wood':'gold'}:
  oil?{...u,carry:action===1||action===2&&stage>=7?40:0}:
  u.type==='catapult'?{...u,empty:action===2&&stage>=7&&stage<14}:u;
 const size=art.regalia&&u.type==='guard'?48:art.company?galleryCompany[u.type]:gallerySize[u.type]||41;
 c.save();c.drawImage(art.sentinel,483,247,570,306,0,0,1000,540);
 const bg=c.createRadialGradient(238,298,40,238,298,608);
 bg.addColorStop(0,'#1a312e54');bg.addColorStop(.54,'#091821bc');bg.addColorStop(1,'#07101cef');
 c.fillStyle=bg;c.fillRect(0,0,1000,540);
 const stamp=(x,y,h,k)=>{
  c.save();c.translate(x,y);
  c.fillStyle='#0607109e';c.beginPath();c.ellipse(0,-.5*k,11*k,2.65*k,0,0,Math.PI*2);c.fill();
  if(art.company){
   const a=h*Math.PI/4;
   const reach=frame>=9&&frame<=14?-2.4*((frame-8)/6)**2:frame>=15&&frame<=19?
    (ship||u.type==='catapult'?-4:['spear','ranger','cleric','shaman'].includes(u.type)?-1.7:u.type==='cyclops'?6:4)*((19-frame)/4)**2:0;
   c.translate(k*reach*Math.cos(a),k*reach*Math.sin(a)*.83)
  }
  blitUnit(c,art.patrol,{...unit,heading:h},frame,k,art);c.restore()
 };
 c.fillStyle='#efd190';c.font='bold 22px "Noto Serif CJK TC",serif';c.textAlign='left';
 c.fillText(u.orc?'赤牙氏族':'星鐵王國',40,53);
 c.fillStyle='#fff2d5';c.font='bold 39px "Noto Serif CJK TC",serif';c.fillText(label,38,107);
 stamp(u.heading>2&&u.heading<6?254:210,404,u.heading,Math.min(6.8,277/size));
 c.textAlign='center';c.fillStyle='#ffebbe';c.font='24px "Noto Sans CJK TC",sans-serif';
 c.fillText((fallen?(ship?'沉沒':u.type==='catapult'?'損毀':'倒下'):carry?(task?'搬木材':'搬黃金'):work?['採金','伐木','施工'][task]:oil?['待命','運油','裝卸'][action]:bird?['盤旋','飛行','攻擊'][action]:ship?['待命','航行','砲擊'][action]:['待命','行進','攻擊'][action])+'　·　左右拖曳轉向',230,499);
 c.font='22px "Noto Sans CJK TC",sans-serif';
 for(let h=0;h<8;h++){
  const a=h*Math.PI/4,x=714+189*Math.cos(a),y=273+177*Math.sin(a);
  const active=u.heading===h;
  c.strokeStyle=active?'#f8d380':'#dfc2804f';c.lineWidth=active?2:1;
  c.beginPath();c.ellipse(x,y+26,36,9,0,0,2*Math.PI);c.stroke();
  stamp(x,y+26,h,Math.min(2.15,87/size));
  c.fillStyle=active?'#ffdb8b':'#e3ded2';c.fillText(dirs[h],x,y+61)
 }
 c.fillStyle='#dcb879';c.font='bold 24px "Noto Serif CJK TC",serif';c.fillText('八方向',718,276);
 c.restore()
}
