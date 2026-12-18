import {companyFrames} from './companyFrames.js';

// Five painted directions share a mirrored western arc. All entries use
// simulation keyframes: 1..8.5 locomotion, 9..14 wind, 15 release, 24..27 fall.
const bearing=[2,1,0,1,2,3,4,3],tau=Math.PI*2;
const machine={catapult:'engines',warship:'fleet',tanker:'haulers'};
const base={ranger:'ranger',spear:'spear',raider:'raider',cleric:'cleric',shaman:'shaman'};
const height={farmer:34,peon:34,lord:47,chief:47,ranger:38,spear:41,raider:41,cleric:43,shaman:44,rider:54,paladin:57,cyclops:68,tempest:72,engines:38,fleet:45,haulers:40};
const strideRows=[1,1,1,0,2,2,2,0];
const flapRows=[0,1,1,0,2,2,2,0];
export function companyKey(u){
 switch(u.type){
  case 'worker':return u.orc?'peon':'farmer';
  case 'hero':return u.orc?'chief':'lord';
  case 'rider':return u.elite?'paladin':'rider';
  case 'cyclops':return u.elite?'tempest':'cyclops';
  case 'flier':return u.orc?'drake':'eagle';
  default:return machine[u.type]||base[u.type]
 }
}

// Position from the measured torso centre, never the tip of a sword or spear.
// Use one world scale per costume, including its raised-weapon and fallen poses.
export function companyPose(u,n=0){
 const key=companyKey(u);
 if(!key)return;
 const type=u.type,h=u.heading??(u.face<0?4:0),col=bearing[h],flip=h>2&&h<6;
 const vehicle=!!machine[type],ship=type==='warship'||type==='tanker',bird=type==='flier';
 const home=vehicle&&u.orc?3:0,frames=companyFrames['unit_'+key];
 const ref=frames[home][1];
 const k=bird?(u.orc?58:55)/ref[2]:height[key]/ref[3];
 const moving=n>=1&&n<9,phase=moving?(n-1)/8:0,step=Math.floor(phase*8);
 const wind=n>=9&&n<15,hit=n>=15&&n<19,down=n>=24;
 const swing=wind?(n-8)/6:0,force=hit?(19-n)/4:0;
 let sheet='unit_'+key,row=0,dx=0,dy=0;
 if(down){
  row=n===24?0:vehicle?2:5;
  dy=n===24?1.2:ship?(n-25)*3:0
 }else if(vehicle){
  if(type==='tanker')row=+(u.carry>0);
  if(type==='warship')row=+(n===15||n===16);
  if(type==='catapult')row=+(hit||!!u.empty);
  dy=ship?(moving?.65*Math.sin(tau*phase):0)+.65*row:moving?-.48*Math.abs(Math.sin(tau*phase*2)):swing*.75
 }else if(bird){
  row=wind?3:hit?4:moving?flapRows[step]:0;
  dy=moving?1.8*Math.sin(phase*tau):-swing*2.6+force*3.1
 }else{
  const loaded=type==='worker'&&u.carry>0&&!wind&&!hit;
  const building=type==='worker'&&u.order==='build'&&(wind||hit);
  const mounted=type==='rider',big=type==='cyclops';
  if(loaded||building){
   sheet=u.orc?'unit_laborers':'unit_porters';
   row=building?(hit?5:4):(u.carryType==='wood'?0:2)+(step>=4?1:0)
  }else if(wind||hit)row=hit?4:3;
  else if(moving)row=mounted?(step<4?1:2):strideRows[step];
  if(moving){
   const lift=mounted?Math.sin(phase*Math.PI)**2:Math.sin(phase*tau)**2;
   dy=-lift*(mounted?2.8:loaded?.68:big?1.55:1.03);
   dx=Math.sin(phase*tau)*(big?.73:loaded?.48:.28)
  }else if(n===20){dx=-.94;dy=.55}
  else if(wind||hit)dy=force*(big?1.45:.6)-Math.sin(swing*Math.PI)*.85;
  else dy=-([0,.23,.43,.18][n-20]||0)
 }
 row+=home;
 const [x,y,w,hgt,pivot]=companyFrames[sheet][row][col];
 const bodyX=vehicle||down&&n>24?w/2:pivot;
 const bodyY=bird&&!down?hgt*.51:down&&n>24&&!vehicle?hgt*.77:hgt-2;
 // Keep a flier's body at the same altitude even as the wing span changes.
 if(bird&&!down)dy-=18;
 return {sheet,row,col,x,y,w,h:hgt,flip,k,dx:dx-bodyX*k,dy:dy-bodyY*k}
}

export function companySprite(c,art,u,n,scale){
 const p=companyPose(u,n);
 if(!p||!art[p.sheet])return false;
 c.save();
 if(p.flip)c.scale(-1,1);
 c.imageSmoothingEnabled=true;c.imageSmoothingQuality=scale>1?'high':'medium';
 c.drawImage(art[p.sheet],p.x,p.y,p.w,p.h,p.dx*scale,p.dy*scale,p.w*p.k*scale,p.h*p.k*scale);
 c.restore();return true
}
export function companyPortrait(c,art,u){
 const p=companyPose(u);
 if(!p||!art[p.sheet])return false;
 const whole=machine[u.type]||u.type==='flier',k=whole?136/Math.max(p.w,p.h):u.type==='rider'?169/p.h:197/p.h;
 c.save();c.translate(72,whole?72-p.h*k/2:8);
 if(p.flip)c.scale(-1,1);
 c.imageSmoothingEnabled=true;c.imageSmoothingQuality='high';
 c.drawImage(art[p.sheet],p.x,p.y,p.w,p.h,-p.w*k/2,0,p.w*k,p.h*k);
 c.restore();return true
}
