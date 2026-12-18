import {W,H,T,cell} from './map.js';
import {R,oval,bar,sparkFire,at} from './scenery.js';
export function gridTerrain(c,g){
 const {W,H}=g;
 const tiles={grass:'#609540',road:'#c69454',water:'#2169a1',bridge:'#966139',rock:'#6b7477'};
 R(c,0,0,W*T,H*T,'#233d30');
 for(let y=0;y<H;y++)for(let x=0;x<W;x++)R(c,x*T+1,y*T+1,T-1,T-1,tiles[g.map[y][x]]||tiles.grass);
}
function label(c,x,y,text){
 c.save();c.font='bold 12px sans-serif';c.textAlign='center';c.textBaseline='middle';c.fillStyle='#fff';c.fillText(text,x,y);c.restore();
}
export function resourceBlock(c,o){
 const x=o.gx*T,y=o.gy*T;
 if(o.type==='oil'){R(c,x,y,T,T,'#2c163c');label(c,x+16,y+16,'油田');return}
 if(o.type==='gold'){
  R(c,x+1,y+1,T*o.w-1,T*o.h-1,'#c48215');R(c,x+6,y+6,T*o.w-11,T*o.h-11,'#efae25');
  label(c,o.x*T,o.y*T,'金礦');
 }else{
  R(c,x+1,y+1,T-1,T-1,'#134b2d');R(c,x+6,y+6,T-11,T-11,'#208340')
 }
}
export function routes(c,selected){
 c.save();c.lineWidth=1.75;
 for(const o of selected){
  if(o.team||!o.path?.length)continue;
  c.strokeStyle='#e6ff8b';c.beginPath();c.moveTo(o.x*T,o.y*T);
  for(const p of o.path){c.lineTo(p.x*T,p.y*T);R(c,p.x*T-2,p.y*T-2,4,4,'#fffeb2')}
  c.stroke();
 }
 c.restore();
}
export function entityBlock(c,o,selected,t){
 const col=o.orc?'#d53023':'#215bd0',edge=o.orc?'#66131b':'#0b2261',x=o.x*T,y=o.y*T;
 let tag={rig:'油臺',tanker:'油',refinery:'煉油',hall:'主堡',barracks:'兵營',farm:'農場',forge:'鍛造',mill:'木場',aerie:'空軍',dock:'船塢',shrine:'神殿',stable:'重裝',workshop:'工坊',hero:'將',flier:'空',warship:'船',cyclops:'巨',spear:'矛',shaman:'巫',cleric:'牧',tower:'箭塔',ranger:'弓',guard:'衛',worker:'農',raider:'獸',catapult:'石',rider:'騎'}[o.type];
 if(o.kind==='unit'){
  oval(c,x,y,.38*T,.38*T,edge);oval(c,x,y,.32*T,.32*T,col);
  if(selected)oval(c,x,y,.45*T,.45*T,'#76ff42',2);
  if(o.carry)R(c,x+6,y+6,6,6,o.carryType==='oil'?'#80f5f3':o.carryType==='gold'?'#ffd950':'#c28242');
  if(o.hp<o.maxHp||selected)bar(c,x-11,y-19,22,o.hp/o.maxHp,o.team)
 }else{
  R(c,o.gx*T+1,o.gy*T+1,o.w*T-1,o.h*T-1,selected?'#82ff4e':edge);
  R(c,o.gx*T+4,o.gy*T+4,o.w*T-8,o.h*T-8,col);
  if(o.progress===1&&o.hp<o.maxHp*.5)at(c,o.gx*T,o.gy*T,()=>sparkFire(c,o,t));
  bar(c,o.gx*T+3,o.gy*T+5,o.w*T-6,o.progress<1?o.progress:o.hp/o.maxHp,o.team)
 }
 label(c,x,y,tag)
}
