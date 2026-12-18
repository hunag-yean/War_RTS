import {Economy} from './technology.js';
import {UNIT,BUILD,distance,faceToward} from './map.js';
const bow=type=>type==='ranger'||type==='spear';
export const isMage=u=>u&&['hero','shaman','cleric'].includes(u.type);
export function spell(u){
 if(!isMage(u))return;
 const hero=u.type==='hero',i=(hero?0:2)+Number(u.orc);
 return {name:['日冕守護','碎地雷鳴','淨泉','焰隕'][i],icon:'x'+(8+i),range:hero?7:6,cost:hero?40:35,radius:hero?2.8:2.2,cd:hero?12:9,
 info:['友軍恢復生命，護甲 +4，持續 6 秒。','對敵方地面部隊與船艦造成傷害，暈眩 1.6 秒。','範圍內友軍恢復 60 生命，解除暈眩。','對範圍內陸海空敵軍造成 65 傷害。'][i]}
}
export class Combat extends Economy {
 level(u){return u.xp>=8?3:u.xp>=3?2:1}
 reward(o){
  for(const u of this.units)if(u.hp>0&&u.team!==o.team&&u.type==='hero'&&distance(o,u)<=8&&this.level(u)<3){
   const before=this.level(u);u.xp++;
   if(this.level(u)>before){
    this.heal(u,60);u.mana=100;
    if(this.visible(u))this.effects.push({kind:'promotion',x:u.x,y:u.y,level:this.level(u),life:1.32,max:1.32,red:u.orc});
    if(!u.team){this.note('英雄晉升至等級 '+this.level(u));this.onEffect({x:u.x,y:u.y,kind:'ready',cue:'research'})}
   }
  }
 }
 range(u){return u.beacon?6.4:(UNIT[u.type]||BUILD[u.type]).range+(bow(u.type)&&this.studies[u.team].has('aim')?.6:0)}
 damage(u){
  const k=u.type,s=this.studies[u.team];let dmg=(UNIT[k]||BUILD[k]).dmg;
  if(['guard','raider','rider','cyclops'].includes(k))dmg+=(s.has('blade1')?3:0)+(s.has('blade2')?4:0);
  if(k==='warship'&&s.has('keel'))dmg+=8;
  if(k==='catapult'&&s.has('fire'))dmg+=16;
  if(k==='hero')dmg+=(this.level(u)-1)*5;
  if(bow(k)&&s.has('aim'))dmg+=4;
  return dmg
 }
 armor(u){
  if(u.kind!=='unit')return 0;
  const s=this.studies[u.team];
  return (this.nav(u.type)===this.water&&s.has('keel')?3:0)+(u.type==='worker'?0:2*Number(s.has('armor1'))+2*Number(s.has('armor2')))+(u.ward>this.t?4:0)
 }
 canHit(u,e){
  if(u.type==='tanker')return false;
  if(e.type==='flier')return bow(u.type)||['tower','cleric','shaman','flier'].includes(u.type);
  return !['tanker','warship','rig'].includes(e.type)||this.range(u)>2
 }
 prepareAttack(u,e){
  // Telegraph contact, preserving the interval between consecutive attacks.
  const duration=({cyclops:7,catapult:2,rider:4,hero:5,warship:3}[u.type]||(this.range(u)>2?3:4))/30;
  faceToward(u,e.x-u.x,e.y-u.y);
  u.wind={duration,left:duration,target:e}
 }
 fire(u,e,windTime=0){
  const type=u.type,stone=type==='catapult',shot=this.range(u)>2;
  faceToward(u,e.x-u.x,e.y-u.y);u.swing=.28;
  u.cd=(stone?3.15:type==='cyclops'?1.35:type==='warship'?1.75:shot?1.26:1)*(u.haste>this.t?.75:1);
  if(windTime)u.cd=Math.max(.2,u.cd-windTime);
  const dmg=this.damage(u);
  if(!shot){
   this.impact(u,e,dmg,'slash');
   if(type==='cyclops'&&this.visible(e))this.effects.push({kind:'quake',x:e.x,y:e.y,elite:u.elite,life:.61,max:.61});
   if(type==='cyclops'&&u.elite){
    this.wave(e,1.65,'thunder');
    for(const v of this.units)if(v!==e&&v.team!==u.team&&v.type!=='flier'&&distance(e,v)<=1.65)this.impact(u,v,dmg*(this.studies[u.team].has('spirit')?.75:.5),'spark')
   }
   return
  }
  const time=stone?.76:.25;
  const fx={actor:u.type,x:u.x,y:u.y,tx:e.x,ty:e.y,target:e,kind:stone?'stone':'bolt',life:time,max:time,team:u.team,dmg,magic:isMage(u)||u.type==='flier',red:u.orc};
  this.effects.push(fx);if(this.visible(u))this.onEffect(fx)
 }
 wave(p,radius,kind){
  if(this.fog[0][this.cell(p.x,p.y)]!==2)return;
  const fx={x:p.x,y:p.y,radius,kind,life:.76,max:.76};
  this.effects.push(fx);this.onEffect(fx)
 }
 heal(u,n){
  const gain=Math.min(n,u.maxHp-u.hp);u.hp+=gain;
  if(gain>0&&this.visible(u))this.effects.push({kind:'heal',amount:gain,x:u.x,y:u.y,life:.8,max:.8})
 }
 support(u,dt){
  const priest=u.type==='cleric',shaman=u.type==='shaman';
  if(isMage(u))u.mana=Math.min(100,u.mana+dt*3);
  if(u.aura>this.t||!(shaman||priest||u.type==='rider'&&u.elite))return;
  const boost=this.studies[u.team].has('spirit');
  const friends=this.units.filter(v=>v.team===u.team&&v.hp>0&&distance(u,v)<=(priest||shaman?4:3));
  if(shaman){
   for(const v of friends)v.haste=this.t+(boost?4:3);
   u.aura=this.t+5;return
  }
  const v=friends.sort((a,b)=>(b.maxHp-b.hp)-(a.maxHp-a.hp))[0];
  if(v&&v.hp<v.maxHp){this.heal(v,priest?(boost?54:36):(boost?32:22));u.aura=this.t+(priest?4:5)}
  else u.aura=this.t+.25
 }
 spellBlock(u){
  if(!isMage(u)||u.hp<=0)return '請選取英雄或施法者';
  if(u.stun>this.t)return '暈眩中';
  if(u.spellUntil>this.t)return '冷卻中，剩 '+Math.ceil(u.spellUntil-this.t)+' 秒';
  return u.mana<spell(u).cost?'魔力不足':''
 }
 validCast(u,p){return isMage(u)&&this.inside(p.x,p.y)&&distance(u,p)<=spell(u).range&&this.fog[u.team][this.cell(p.x,p.y)]===2}
 cast(u,p){
  const bad=this.spellBlock(u),info=spell(u),fail=s=>{if(!u?.team)this.note(s);return false};
  if(bad||!this.validCast(u,p))return fail(bad||'請點選射程和視野內的位置');
  const hero=u.type==='hero',bonus=(this.level(u)-1)*12;
  let count=0;
  for(const v of this.units){
   if(v.hp<=0||(v.team===u.team)===u.orc||distance(p,v)>info.radius||u.orc&&hero&&v.type==='flier')continue;
   count++;
   if(u.orc){this.impact(u,v,hero?48+bonus:65,'spark');if(hero)v.stun=this.t+1.6}
   else{this.heal(v,hero?45+bonus:60);if(hero)v.ward=this.t+6;else v.stun=0}
  }
  if(!count)return fail('範圍內沒有可作用的'+(u.orc?'敵軍':'友軍'));
  u.mana-=info.cost;u.spellUntil=this.t+info.cd;u.swing=.3;u.wind=null;faceToward(u,p.x-u.x,p.y-u.y);this.record[u.team].casts++;
  if(hero&&this.visible(u))this.effects.push({kind:'sigil',red:u.orc,x:p.x,y:p.y,life:1.1,max:1.1,extent:info.radius});
  this.wave(p,info.radius,u.orc?(hero?'thunder':'meteor'):'grace');
  if(!u.team)this.note(info.name+' 已施放');
  return true
 }
}
