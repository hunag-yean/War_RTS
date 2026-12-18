import {blitUnit,patrolSizes} from './patrol.js';
import {model,drawFrame} from './foundry.js';
import {cells} from './highland.js';
import {stature} from './map.js';
import {roster,scales} from './ranks.js';
import {art} from './atlas.js';
const index=new Map(roster.map((s,i)=>[s,i]));
export function angleIndex(u){
 const id=u.type+(u.orc?'R':'')+(u.elite?'E':'');
 return index.get(id)??index.get(u.type)??index.get(u.type+'R')
}
export function beat(u,t,m){
 if(m.wind>.08)return 5;
 if(u.swing>0)return u.swing>.135?6:7;
 if(m.moving)return 1+(Math.floor(m.stride*4)%4);
 if(u.type==='flier'||u.type==='warship'||u.type==='tanker')return 1+(Math.floor(t*(u.type==='flier'?8:3)+u.id)%4);
 if(m.work&&u.effort>0)return 7;
 return 0
}
const nativeHeights={worker:35,guard:40,raider:38,ranger:36,spear:38,hero:39,rider:50,cleric:39,shaman:39,cyclops:41,catapult:37,warship:44,tanker:38,flier:28};
// Height at 1x camera, with the boot line anchored to the logical position.
// Animation uses distinct drawings. Heading calculations in the simulation stay eight-way.
const company={
 guard:['musterD',0,42],ranger:['musterD',1,39],raider:['musterD',2,44],cyclops:['musterD',3,81],
 hero:['nobles',0,50],worker:['nobles',2,35],spear:['aides',0,42],cleric:['aides',1,44],
 shaman:['aides',2,46],rider:['aides',3,61]
};
const steep={musterD:'ridge',nobles:'ridgeHero',aides:'ridgeAid'};
const projected={guard:36,ranger:34,raider:38,cyclops:68,hero:42,worker:30,spear:35,cleric:38,shaman:39,rider:48};
export function usesHighland(u){
 const a=company[u.type];return !!(art.epic&&a&&art[a[0]])
}
const forgedHeight={guard:33,raider:34,worker:27,hero:39,ranger:31,spear:32,cleric:35,shaman:35,rider:47,cyclops:61};
export function paintedActor(u){
 return !!(art.paintedUnits&&art.patrol&&patrolSizes[u.type])
}
export function drawHeight(u){
 if(paintedActor(u))return patrolSizes[u.type]+(u.elite?4:0);
 if(art.realm&&model(u))return {guard:40,raider:41,hero:46,ranger:36,spear:37,shaman:41,cleric:41,worker:31,rider:53,cyclops:76}[u.type]+(u.elite?4:0);
 if(model(u))return forgedHeight[u.type]+(u.elite?(u.type==='cyclops'?7:4):0);
 return usesHighland(u)?(art.relief?projected[u.type]:company[u.type][2])+(u.elite?(u.type==='cyclops'?7:4):0):stature(u)
}
export function drawPose(c,u,pose,flip=false){
 const [base,n]=company[u.type],use=art.relief&&art[steep[base]],sheet=use?steep[base]:base,index=(use?6:5)*(n+((u.type==='worker'||u.type==='hero')&&u.orc?1:0));
 const cut=cells[sheet][index+pose],scale=drawHeight(u)/cells[sheet][index][3],w=cut[2]*scale,h=cut[3]*scale;
 const shift=use?(pose===3?(u.type==='spear'?.13:u.type==='rider'?.06:.11):pose===1||pose===2?-.025:0):pose===3?(u.type==='spear'?.24:u.type==='hero'?.13:.07):u.type==='hero'&&pose!==4?-.06:0;
 c.save();if(flip)c.scale(-1,1);
 if(sheet==='nobles'&&n===0&&u.orc&&pose>=3){
  const p=pose===3?[[0,0],[338,0],[338,100],[285,146],[285,252],[0,252]]:[[43,0],[254,0],[254,278],[0,278],[0,135],[43,90]];
  c.beginPath();for(const [x,y] of p)c.lineTo(w*(-.5+shift)+scale*x,-h+scale*y);c.closePath();c.clip()
 }
 c.drawImage(art[sheet],...cut,w*(-.5+shift),-h,w,h);
 c.restore()
}
function vehicle(c,u,frame){
 const ship=u.type==='warship'||u.type==='tanker',fly=u.type==='flier';
 const sheet=ship?'ridgeSea':'ridgeSky',d=u.heading??0;
 if((!ship&&!fly&&u.type!=='catapult')||!art[sheet])return false;
 const width=ship?5:6,row=(ship?u.type==='tanker':!fly)?2:0;
 let pose=ship?[2,1,0,1,2,3,4,3][d]:[1,0,2,0,1,4,5,4][d];
 if(!ship&&frame===6)pose=3;
 else if(fly&&(d===0||d===4)&&frame<5)pose=[0,1,0,2,0][frame];
 const slot=(row+(u.orc?1:0))*width,rect=cells[sheet][slot+pose];
 const scale=(fly?49:ship?u.type==='tanker'?46:55:42)/Math.max(...cells[sheet][slot].slice(2));
 const w=rect[2]*scale,h=rect[3]*scale;
 c.save();if([3,4,5].includes(d))c.scale(-1,1);
 c.drawImage(art[sheet],...rect,-w/2,fly?-h*.5-14:-h+3,w,h);c.restore();return true
}
export function paintActor(c,u,frame,forgeFrame){
 if(paintedActor(u))return blitUnit(c,art.patrol,u,forgeFrame??[0,1,3,5,7,12,15,18][frame]??0,1,art.regalia&&art.silverGuard);
 if(model(u))return drawFrame(c,u,forgeFrame??[0,1,3,5,7,12,15,18][frame]??0,drawHeight(u));
 if(art.relief&&vehicle(c,u,frame))return true;
 if(usesHighland(u)){
  const dir=u.heading??(u.face<0?4:0),left=dir===4||dir===5||dir===3||(dir===2||dir===6)&&u.face<0;
  const pose=frame===6||frame===7||frame===5&&['ranger','worker','spear','shaman','cleric'].includes(u.type)?3:
   dir>=5?4:frame>0&&frame<5?[0,1,0,2,0][frame]:0;
  const back=art.relief&&dir===6&&pose===4&&art[steep[company[u.type][0]]];
  drawPose(c,u,back?5:pose,left);return true
 }
 const i=angleIndex(u);
 if(i===undefined||!art.march)return false;
 const sx=(i%5*8+u.heading)*96,sy=(Math.floor(i/5)*8+frame)*96;
 const k=stature(u)/nativeHeights[u.type]/scales[i];
 const f=art.frames?.get(sy/96*(art.march.width/96)+sx/96);
 c.drawImage(art.march,f?.cutX??sx,f?.cutY??sy,96,96,-48*k,-66*k,96*k,96*k);return true
}
