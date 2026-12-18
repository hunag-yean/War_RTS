import {startStage,model,marchPreview} from './foundry.js';
import {Game,trees,geometry,T,clamp,distance,pickNine,UNIT,BUILD,nameOf,tileDistance} from './engine.js';
import {terrain,render,minimap} from './render.js';
import {commandIcon,paintIcons,icon as drawIcon} from './icons.js';
import {loadArt,art,structureArt} from './atlas.js';
import {onGround,pitch} from './depth.js';
import {postAtFord} from './ford.js';
import {patrolGallery} from './patrol.js';
import {paintedActor,paintActor,drawHeight,usesHighland,drawPose} from './animation.js';
import {lineup} from './scale.js';
import {price} from './technology.js';
import {isMage,spell} from './combat.js';
import {Feedback,selectionName,speaker} from './audio.js';
const $=id=>document.getElementById(id),canvas=$('battlefield'),ctx=canvas.getContext('2d',{alpha:false,willReadFrequently:true}),mini=$('minimap'),mc=mini.getContext('2d');
import {boards,fronts,layout} from './worlds.js';
import {slots,saveSlot,readSlot,serialize,portable} from './saves.js';
let large=true,chapter=1,red=false,ford=true,drill=true,story=false,board='valley',autoAt=30,saveWarning=false;
const levelName={easy:'休閒',normal:'標準',hard:'困難'};
const icon=(cv,id,enemy=false)=>drawIcon(cv,id,enemy?!red:red);
const audio=new Feedback(),view={x:0,y:0,scale:1,width:1,height:1};
let stage,game,bg,selected=[],mode=null,drag=null,hover=null,paused=false,speed=1,last=0,acc=0,zoom=1,groups={},page='',menuPause=false,noticeUntil=0,lastUI=0,selectionKey,commandKey,queueKey,orders=[],ended=false,settling=false;
const keys=new Set();
const speech=$('speech'),warning=$('warning');
let speakerUnit,captionTimer,previewText='',previewUntil=0;
function reply(u,cmd){
 const role=speaker(u);
 if(!role||audio.scene!=='field')return;
 speakerUnit=u;audio.say(role,cmd)
}
audio.caption=(text,length,role,cmd)=>{
 if(audio.scene!=='field'||role==='watch')return;
 const u=speakerUnit;if(!u)return;
 clearTimeout(captionTimer);
 icon(speech.firstChild,u.elite?'elite':u.type);
 speech.querySelector('b').textContent=nameOf(u);
 speech.querySelector('span').textContent=text;
 speech.hidden=false;captionTimer=setTimeout(()=>speech.hidden=true,Math.max(1550,length*1000+260))
};
function locateAlert(){
 if(!view.alert){notify('目前沒有遇襲紀錄');return}
 center(view.alert);ring(view.alert,true);canvas.focus({preventScroll:true})
}
warning.onclick=locateAlert;
function react(e){
 audio.event(e,view);
 if(e.kind==='ready'&&['built','research'].includes(e.cue))audio.say('watch',e.cue);
 if(['gold','wood','oil'].includes(e.kind)){
  const box=$(e.kind).parentElement;
  box.classList.remove('deposit');void box.offsetWidth;box.classList.add('deposit')
 }
 if(!game||e.team!==1||!['spark','slash'].includes(e.kind))return;
 const home=game.hall(0),local=home&&distance(home,e)<10;
 const out=e.x<view.x||e.x>=view.x+view.width||e.y<view.y||e.y>=view.y+view.height;
 if(!(local||out))return;
 if(view.alert&&game.t-view.alert.t<8&&(!local||view.alert.local))return;
 view.alert={x:e.x,y:e.y,t:game.t,local};
 audio.play('alarm');audio.say('watch',local?'base':'troops');
 speech.hidden=true;
 const location=e.x<21+game.dx?'西岸':e.x>30+game.dx?'東岸':'河道';
 warning.querySelector('span').textContent=local?'基地遇襲':location+'部隊遇襲';
 warning.hidden=false;
}
function edgePan(t,step){
 if(!mouse||mouse.touch||pan||drag||!started){edgeStart=0;return}
 const r=canvas.getBoundingClientRect(),x=mouse.clientX,y=mouse.clientY;
 const dx=x>=r.right-10?1:x<=r.left+9?-1:0,dy=y>=r.bottom-10?1:y<=r.top+9?-1:0;
 if(!dx&&!dy){edgeStart=0;return}
 if(!edgeStart)edgeStart=t;
 if(t-edgeStart>270){
  view.x+=dx*step;view.y+=dy*step/pitch(view);hideTip()
 }
}
let pan=null,started=false,mouse=null,edgeStart=0,frames=0,frameStart=0,workTotal=0,lastPaint=0;
view.time=0;
view.grid=false;view.fast=false;
function quality(fast){
 view.fast=fast;
 $('quality').value=fast?'fast':'rich';
 resize();notify(fast?'效能優先 · L 切回完整畫質':'完整畫質 · L 切換效能優先')
}
$('quality').onchange=e=>quality(e.target.value==='fast');
function showCinema(active){
 view.cinema=active;art.cinema=active;
 document.body.classList.toggle('cinema',active);
 $('cinema').setAttribute('aria-pressed',String(active));
 $('cinema').textContent=active?'返回　F4':'觀戰　F4';
 if(game)resize()
}
$('cinema').onclick=()=>showCinema(!view.cinema);
function reframe(){
 const old={x:view.x+view.width/2,y:view.y+view.height/2};
 drag=pan=hover=mouse=null;fit();center(old)
}
function gridToggle(){view.grid=!view.grid;reframe();$('grid').setAttribute('aria-pressed',String(view.grid));$('grid').classList.toggle('active',view.grid)}
$('grid').onclick=gridToggle;
const states={idle:'待命',move:'移動中',attack:'交戰中',attackmove:'攻擊移動',gather:'採集中',return:'運送資源',build:'施工中'};
const first=()=>selected[0],own=()=>selected.filter(o=>!o.team&&o.hp>0),army=()=>pickNine(selected),workers=()=>army().filter(u=>u.type==='worker');
const frozen=()=>!game||$('archives').open||!$('titleScreen').hidden||$('mixer').open||$('tech').open||paused||game.end||$('menu').open;
function notify(s){$('notice').textContent=s;$('notice').classList.add('on');noticeUntil=performance.now()+2450}
function fit(){
 const {W,H}=game||geometry(large);
 const w=canvas.clientWidth,h=canvas.clientHeight;
 view.logicalScale=Math.max(w/(T*W),h/(T*H*pitch(view)),Math.min(2,Math.max(.96,Math.min(w/752,h/558)))*zoom);
 view.scale=Math.max(canvas.width/(T*W),canvas.height/(T*H*pitch(view)),view.logicalScale*canvas.width/w);
 view.width=canvas.width/(view.scale*T);view.height=canvas.height/(view.scale*T*pitch(view));
 $('scale').textContent=Math.round(zoom*100)+'%';limit();
}
function limit(){const {W,H}=game||geometry(large);view.x=clamp(view.x,0,Math.max(0,W-view.width));view.y=clamp(view.y,0,Math.max(0,H-view.height))}
function center(p){view.x=p.x-view.width/2;view.y=p.y-view.height/2;limit()}
function resize(){
 if(!canvas.clientWidth||!canvas.clientHeight)return;
 const prev={x:view.x+view.width/2,y:view.y+view.height/2};
 const ratio=view.fast?.75:Math.min(1.5,window.devicePixelRatio||1);
 const w=Math.round(canvas.clientWidth*ratio),h=Math.round(canvas.clientHeight*ratio);
 if(stage)stage.resize(w,h);else{canvas.width=w;canvas.height=h}
 fit();center(prev)
}
function changeZoom(n,p){
 const focus=p||{x:view.x+view.width/2,y:view.y+view.height/2};
 const x=(focus.x-view.x)/view.width,y=(focus.y-view.y)/view.height;
 zoom=clamp(n,game.large?.4:.7,3.6);fit();view.x=focus.x-view.width*x;view.y=focus.y-view.height*y;limit();
}
function pos(e){const r=canvas.getBoundingClientRect();return onGround(view,(e.clientX-r.left)*canvas.width/r.width,(e.clientY-r.top)*canvas.height/r.height)}
function hit(p){
 if(!game.inside(p.x,p.y))return;
 const dp=o=>{
  if(view.grid)return distance(p,o)/.52;
  const height=drawHeight(o)/T/pitch(view),lift=o.type==='flier'?.47/pitch(view):0;
  const y=o.y+.32-lift-height*.49;
  const radius=o.type==='cyclops'?.82:['catapult','rider','warship','tanker','flier'].includes(o.type)?.67:.47;
  return Math.hypot((p.x-o.x)/radius,(p.y-y)/(height*.54+.11))
 };
 const u=game.units.filter(u=>game.visible(u)&&dp(u)<=1).sort((a,b)=>dp(a)-dp(b))[0];
 if(u)return u;
 if(game.fog[0][game.cell(p.x,p.y)]!==2)return;
 const inFootprint=o=>tileDistance(p,o)===0,overRoof=o=>p.x>=o.gx&&p.x<o.gx+o.w&&p.y<o.gy&&p.y>o.gy-(o.type==='hall'||o.type==='tower'?.86:.46)/pitch(view);
 return game.buildings.find(o=>inFootprint(o)&&game.visible(o))||game.resources.find(o=>o.amount&&inFootprint(o))||
  (!view.grid&&(game.buildings.find(o=>overRoof(o)&&game.visible(o))||game.resources.find(o=>o.amount&&overRoof(o))))||null;
}
function hideTip(){$('tip').hidden=true}
function tip(s,x,y){
 const e=$('tip');e.textContent=s;e.hidden=false;
 e.style.left=clamp(x,4,innerWidth-e.offsetWidth-8)+'px';e.style.top=clamp(y,4,innerHeight-e.offsetHeight-8)+'px';
}
function setMode(m=null){
 mode=m;page='';hideTip();$('mode').hidden=!m;canvas.style.cursor=m?'crosshair':'';
 if(m)$('mode').textContent=m.label+' · 右鍵取消';
 commandKey=null;
}
function select(arr,silent=false){
 hideTip();const next=arr.filter(o=>o?.hp>0&&game.visible(o));
 selected=next.length>1?pickNine(next):next;
 if(arr.length>9)notify('已選取 9 人，達到編隊上限');
 selectionKey=commandKey=queueKey=null;setMode();ui();
 if(selected.length&&!silent){
  const actor=army().find(u=>u.type!=='worker')||first();
  audio.play(selectionName(actor),0,speaker(actor)&&audio.level.voice ? .45:1);reply(actor,'select')
 }
}
function home(){const h=game.hall(0);if(h){center(h);select([h])}}
function ring(p,red=false){game.effects.push({kind:red?'target':'ring',x:p.x,y:p.y,life:.54,max:.54})}
function order(p,start=p){
 if(frozen()||!game.inside(p.x,p.y))return;
 let cue='order',o=hit(p),us=army(),ws=workers(),b=own().find(o=>o.kind==='building');
 let speakerForOrder=us.find(u=>u.type!=='worker')||us[0],cmd='move';
 if(mode?.caster){
  cue=null;if(!game.cast(mode.caster,p))return;
  speakerForOrder=mode.caster;cmd='cast'
 }else if(mode?.build==='wall'){
  const reason=game.buildWall(ws,start,p);
  if(reason){notify(reason);return}
  cue='place';speakerForOrder=ws[0];cmd='build'
 }else if(mode?.id==='siege'){
  if(!o||o.kind!=='building'||!o.team)return notify('請指定視野內的敵方建築或城牆');
  const battery=us.filter(u=>u.type==='catapult');
  battery.forEach(u=>game.attack(u,o));cue='attack';speakerForOrder=battery[0];cmd='attack';ring(p,true)
 }else if(mode?.build){
  if(!game.build(ws[0],mode.build,Math.floor(p.x),Math.floor(p.y))){notify(game.why(0,mode.build)||(['dock','refinery'].includes(mode.build)?'港口設施需要緊鄰河水的 2 × 2 陸地':'請選擇視野內可到達的空地'));return}
  cue='place';speakerForOrder=ws[0];cmd='build';const site=game.buildings.at(-1);ws.slice(1).forEach(w=>game.assist(w,site));
 }else if(b&&Object.values(game.tech[0]).some(n=>n.producer===b.type&&n.kind==='unit')&&b.progress===1){
  const job=game.rallyAt(b,p,o);
  notify(job==='oil'?'新油輪將自動採油':job?'新工人將自動'+(job==='wood'?'伐木':'採金'):'集結點已設定');ring(b.rally)
 }else if(!us.length){return}
 else if(!mode&&(o?.type==='oil'||o?.type==='rig'&&!o.team)){
  const field=o.type==='oil'?o:game.resources.find(r=>r.id===o.seam);
  if(!us.filter(u=>u.type==='tanker').map(u=>game.gather(u,field)).some(Boolean))return notify('請選油輪再點油田，按 O 尋找油輪或船塢');
  cue='spray';ring(field)
 }else if(!mode&&o?.team===0&&['dock','refinery'].includes(o.type)&&o.progress===1&&us.some(u=>u.type==='tanker'&&u.carry)){
  for(const u of us)if(u.type==='tanker'&&u.carry)game.returnCargo(u,o);
  ring(o)
 }
 else if(mode?.id==='gather'&&o?.kind!=='resource'){notify('請點選視野內的樹木或金礦');return}
 else if(mode?.id!=='move'&&o?.kind==='resource'&&ws.length&&mode?.id!=='attack'){
  cue='worker';speakerForOrder=ws[0];cmd=o.type;const results=ws.map(u=>game.gather(u,o));
  if(!results.some(Boolean)){notify('目前無法抵達這個資源點');return}
  ring(p)
 }else if(mode?.id!=='move'&&o?.team===1){
  if(!us.some(u=>game.canHit(u,o)))return notify('這支部隊無法攻擊該目標');
  cue='attack';speakerForOrder=us.find(u=>game.canHit(u,o));us.forEach(u=>game.attack(u,o));ring(p,true)
 }else if(o?.team===0&&o.kind==='building'&&o.progress<1&&ws.length){
  if(!ws.map(u=>game.assist(u,o)).some(Boolean))return notify('工人無法抵達工地');
  speakerForOrder=ws[0];cmd='build';ring(p)
 }else if(o?.type==='hall'&&o.team===0&&ws.some(u=>u.carry)){
  speakerForOrder=ws.find(u=>u.carry);ws.filter(u=>u.carry).forEach(u=>game.returnCargo(u));ring(p)
 }else{
  if(mode?.id==='attack')cue='attack';game.formation(us,p,mode?.id==='attack');ring(p,mode?.id==='attack');
 }
 setMode();if(cue)audio.play(cue,0,cue==='worker' ? .48:1);reply(speakerForOrder,cue==='attack'?'attack':cmd);ui()
}
function stop(){reply(army()[0],'stop');army().forEach(u=>game.stop(u));setMode();ui()}
function selectIdle(){
 const list=game.idleWorkers();
 if(!list.length){notify('目前沒有閒置工人');return}
 const u=list[(list.indexOf(first())+1)%list.length];select([u]);center(u);
}
function dispatchIdle(){
 if(frozen())return;
 const idle=game.idleWorkers();if(!idle.length)return notify('目前沒有閒置工人');
 const jobs=game.dispatch();
 if(!jobs.gold&&!jobs.wood)return notify('附近尚無可到達的資源，請先探路');
 setMode();reply(idle[0],'dispatch');
 const places=new Set(idle.filter(u=>u.order==='gather'||u.order==='return').map(u=>u.resource));
 for(const spot of places)ring(spot);
 notify('已分派　採金 '+jobs.gold+' 人　伐木 '+jobs.wood+' 人');
 ui()
}
$('findIdle').onclick=()=>{if(!frozen())selectIdle()};
$('dispatch').onclick=dispatchIdle;
function locateOil(){
 if(frozen())return;
 const ships=game.units.filter(u=>!u.team&&u.type==='tanker'),port=game.buildings.find(b=>!b.team&&b.type==='dock');
 const next=ships[(ships.indexOf(first())+1)%ships.length]||port||game.units.find(u=>!u.team&&u.type==='worker');
 if(next){select([next]);center(next)}
 notify(ships.length?'按 G 就近採油，或右鍵指定油田':port?'船塢按 W 建造油輪':'先造伐木場，再在岸邊陸地蓋船塢')
}
$('oilDock').onclick=locateOil;
$('oilDock').onkeydown=e=>{if(e.key==='Enter')locateOil()};
function autoOil(){
 const vessels=army().filter(u=>u.type==='tanker');
 let count=0;
 for(const u of vessels){
  if(u.carry){game.returnCargo(u);count++;continue}
  const r=game.nearestResource(u,'oil');
  if(r&&game.gather(u,r)){count++;ring(r)}
 }
 notify(count?'油輪已派出，會自動往返卸油':'附近沒有可用油田，請沿河探勘');
 setMode();ui()
}
function pickSoldiers(){
 const arr=game.units.filter(u=>!u.team&&!['worker','tanker'].includes(u.type));if(!arr.length)return notify('尚未訓練軍隊');
 select(arr)
}
function openTech(focus){
 if(!game||game.end||$('tech').open||$('menu').open)return;
 const book=game.tech[0],tree=$('tree'),detail=$('explain');
 keys.clear();drag=pan=hover=mouse=null;hideTip();tree.replaceChildren();
 $('techTitle').textContent=game.factions[0]+' · 科技樹';
 function inspect(id){
  const n=book[id],needs=game.missing(0,n),all=[n.producer,...n.requires].filter(Boolean);
  const active=tree.querySelectorAll('button');
  for(const btn of active){btn.classList.toggle('inspect',btn.dataset.id===id);btn.classList.toggle('path',all.includes(btn.dataset.id))}
  const name=k=>book[k].label,existing=game.buildings.find(o=>o.team===0&&o.type===id&&o.hp>0);
  const prod=game.buildings.find(o=>o.team===0&&o.type===n.producer&&o.progress===1&&o.hp>0);
  const target=existing||prod||(n.id==='rig'&&game.units.find(u=>!u.team&&u.type==='tanker'))||game.units.find(o=>o.type==='worker'&&!o.team);
  const why=game.studies[0].has(id)?'已完成':game.pending(0,id)?'進行中':existing?'已建造':needs.length?'尚缺 '+needs.map(name).join('、'):game.why(0,id)||'可以開始';
  detail.innerHTML='<canvas></canvas><h3>'+n.label+'</h3><small>'+(price(n)||'初始主堡')+'</small><p>'+n.effect+'</p><p>'+(n.producer?(n.kind==='build'?'建造者　':'生產處　')+name(n.producer):'')+(n.requires.length?'<br>前置　'+n.requires.map(name).join('、'):'')+'</p><div>'+why+'</div><button id="locate"></button><footer>金線標出前置項目<br>查看時戰局暫停</footer>';
  const plot=game.footprint(n.kind==='age'?'hall':id);
  if(plot)detail.querySelector('small').textContent+='　·　占地 '+plot.w+' × '+plot.h+' 格';
  icon(detail.firstChild,id);
  const go=$('locate');go.hidden=!target;
  if(target)go.textContent='定位'+nameOf(target);
  go.onclick=()=>{
   closeTech();if(paused)pause(false);center(target);select([target]);
   if(target.type==='worker'&&n.kind==='build'){page=['wall','gate'].includes(id)?'defense':n.tier>1?'advanced':'build';ui()}
  }
 }
 for(let i=1;i<=3;i++){
  const group=document.createElement('section');
  group.innerHTML='<h3 class="'+(game.age()>=i?'lit':'')+'">'+['','一階','二階','三階'][i]+'</h3>';tree.append(group);
  for(const n of Object.values(book).filter(n=>n.tier===i)){
   const btn=document.createElement('button');btn.dataset.id=n.id;
   const state=game.has(0,n.id)?'✓':game.pending(0,n.id)?'…':'';
   btn.classList.toggle('locked',!state&&game.missing(0,n).length>0);
   btn.innerHTML='<canvas></canvas><span>'+n.shortLabel+'</span><i>'+state+'</i>';
   icon(btn.firstChild,n.id);btn.onclick=()=>inspect(n.id);group.append(btn)
  }
 }
 inspect(book[focus]?focus:game.isDrill?'elite':game.orcs[0]?'cyclops':'rider');
 $('tech').showModal();syncScene();$('closeTech').focus()
}
function closeTech(){$('tech').close();syncScene();last=performance.now()}
$('tech').oncancel=e=>{e.preventDefault();closeTech()};
$('closeTech').onclick=closeTech;$('techtoggle').onclick=()=>openTech();
function commandList(){
 const result=[],w=workers()[0],u=army()[0],b=own().find(o=>o.kind==='building'),tech=game.tech[0];
 const add=(name,id,key,desc,fn,unavailable=false)=>result.push({name,id,key,desc,fn,unavailable});
 const target=(name,id,key,desc)=>add(name,id,key,desc,()=>setMode({id,label:desc}));
 const quick=()=>{
  add('閒置','idle','I','選取下一名閒置工人',selectIdle);
  add('軍隊','army','F','選取最多 9 名作戰單位',pickSoldiers);
  add('主堡','hall','H','返回我方主堡',home)
 };
 const item=(n,i)=>{
  const id=n.id,why=game.why(0,id,b),build=n.kind==='build',key=id==='worker'?'W':b?.type==='hall'?({age2:'Q',age3:'E',hero:'R'})[id]:'QWERTY'[i];
  const desc=n.label+'\n'+price(n)+'\n'+n.effect+(why?'\n'+why:'');
  add(n.shortLabel,id,key,desc,()=>{
   if(build)setMode({id,build:id,spec:BUILD[id],label:id==='wall'?'點一下或直線拖曳 · 最多 8 段':['dock','refinery'].includes(id)?'在緊鄰河岸的陸地建造'+n.label:'放置'+n.label});
   else if(game.train(b,id))notify(n.label+' 已排入佇列')
  },!!why);
 };
 if(page&&w){
  const advanced=page==='advanced';
  if(page==='defense')[tech.wall,tech.gate,tech.tower].forEach(item);
  else Object.values(tech).filter(n=>n.kind==='build'&&!['wall','gate'].includes(n.id)&&(n.tier>1)===advanced).forEach(item);
  while(result.length<6)result.push(null);
  add(page!=='build'?'基礎':'進階','advanced','B',page!=='build'?'查看基礎建築':'重型部隊、工坊、神殿與空軍',()=>{page=page==='build'?'advanced':'build'});
  if(page==='defense')add('科技樹','crest','Tab','查看科技樹',openTech);
  else add('城防','wall','D','城牆、城門和警戒塔',()=>{page='defense'});
  add('返回','back','Esc','返回工人指令',()=>setMode())
 }else if(u&&army().every(o=>o.type==='tanker')){
  target('移動','move','M','指定水上航點');
  add('採油','rig','G','自動選油田，新平台需 60 金、40 木。右鍵可指定油田。',autoOil);
  add('停止','stop','S','停止本趟任務',stop);
  add('卸油','oil','R','送回最近的船塢或煉油廠',()=>{if(!army().some(u=>u.carry))return notify('尚未裝油');army().forEach(u=>game.returnCargo(u))});
  add('船塢','dock','D','定位我方船塢',()=>{const b=game.buildings.find(o=>!o.team&&o.type==='dock');if(b){center(b);select([b])}else notify('請先建造船塢')});
  add('科技樹','crest','Tab','查看航運科技',()=>openTech('tanker'));quick()
 }else if(u){
  target('移動','move','M','指定移動位置');target('攻擊','attack','A','指定敵軍或攻擊移動位置');
  add('停止','stop','S','停止目前行動，原地待命',stop);
  const mage=army().find(isMage);
  if(w){
   target('採集','gather','G','選擇樹木或金礦');
   add('建造','build','B','開啟建造選單，再按 B 看進階建築',()=>{setMode();page='build'});
   add('交貨','return','R','把身上的資源送回主堡',()=>{let a=workers().filter(u=>u.carry);if(!a.length)return notify('工人尚未攜帶資源');a.forEach(u=>game.returnCargo(u))})
  }else{
   add('駐守','hold','D','守住目前位置，只攻擊射程內敵人',()=>{stop();army().forEach(u=>u.order='hold')});
  }
  if(mage){
   const s=spell(mage),block=game.spellBlock(mage);
   add(s.name,s.icon,'Z',s.info+'\n消耗 '+s.cost+' 魔力 · 射程 '+s.range+' 格'+(block?'\n'+block:''),()=>setMode({id:s.icon,label:s.name+' · 指定範圍',caster:mage}),!!block)
  }
  if(!w){
   if(army().some(a=>a.type==='catapult')){
    target('攻城','siege','P','投石車集中轟擊指定敵方建築');
    if(result.length===6){quick();return result}
   }
   while(result.length<5)result.push(null);
   add('科技樹','crest','Tab','查看科技樹',openTech)
  }
  if(result.length===7)result.push(null,{name:'主堡',id:'hall',key:'H',desc:'返回我方主堡',fn:home});else quick()
 }else if(b&&b.progress===1){
  if(b.type==='gate')add(b.open?'關門':'開門',b.open?'shutGate':'openGate','G',b.open?'關門前必須淨空通道':'開門後敵我都能通行',()=>{
   const warning=game.toggleGate(b);notify(warning||(b.open?'城門開啟 · 敵我均可通行':'城門關閉'))
  });
  if(['wall','tower','gate'].includes(b.type)&&!b.beacon&&!b.reinforced){
   const enough=game.banks[0].gold>=30&&game.banks[0].wood>=35;
   add('加固','reinforce','R','增加 150 點耐久，每座限一次\n需要 30 金、35 木',()=>game.reinforce(b),!enough)
  }
  const list=Object.values(tech).filter(n=>n.producer===b.type);
  list.forEach(item);
  if(list.some(n=>n.kind==='unit'))add('集結','rally','Y',b.type==='hall'?'設定集結點，指定金礦或樹林可自動採集':'設定集結點',()=>setMode({id:'rally',label:'設定集結點'}));
  if(result.length<6)add('科技樹','crest','Tab','查看科技樹',openTech);
  while(result.length<6)result.push(null);quick()
 }else quick();
 return result;
}
function updateCommands(){
 const next=commandList(),key=next.map(o=>o?o.id+o.desc+o.unavailable:'_').join('|')+mode?.id+page;
 if(commandKey===key)return;
 orders=next;commandKey=key;hideTip();const el=$('commands');el.replaceChildren();
 $('command-context').textContent=page?(page==='defense'?'城防工事':page==='build'?'基礎建築':'進階建築'):first()?.team===0?(first().kind==='unit'?'單位指令':'建築指令'):'快速選取';
 for(let i=0;i<9;i++){
  let opt=orders[i];
  if(!opt){const e=document.createElement('div');e.className='slot';el.append(e);continue}
  let btn=document.createElement('button');btn.className='cmd'+(opt.id===mode?.id?' active':'');
  btn.setAttribute('aria-label',opt.name);btn.setAttribute('aria-disabled',String(opt.unavailable));
  btn.innerHTML=commandIcon(opt.id)+'<span>'+opt.name+'</span><small>'+opt.key+'</small>';
  btn.onpointerenter=()=>{const box=btn.getBoundingClientRect();tip(opt.desc,box.right+6,box.top)};
  btn.onpointerleave=hideTip;
  btn.onclick=()=>run(opt);el.append(btn)
 }
}
function run(opt){
 if(frozen())return;
 if(opt.unavailable){notify(opt.desc.split('\n').at(-1));return}
 hideTip();audio.play('click');opt.fn();ui()
}
function selection(){
 let el=$('selection'),o=first();
 const key=selected.map(u=>[game.studies[u.team].size,u.id,u.open,u.reinforced,u.type==='rig'?game.resources.find(r=>r.id===u.seam)?.amount:0,u.elite,u.age,u.xp,u.rally?.resource?.type,u.resource?.type,!!u.path?.length,u.stun>game.t,Math.floor(u.mana),Math.ceil(u.hp),u.order,u.carry,u.carryType,Math.round(u.progress*100),u.queue?.length].join()).join('|');
 if(key===selectionKey)return;selectionKey=key;
 if(!o){el.title='';el.innerHTML='<canvas class="portrait"></canvas><div class="detail"><b>'+game.factions[0]+'</b><small>左鍵選取單位</small></div>';icon(el.firstChild,'crest');return}
 const hp=selected.reduce((s,a)=>s+Math.ceil(a.hp),0),max=selected.reduce((s,a)=>s+a.maxHp,0);
 const name=selected.length===1?nameOf(o):'編隊 '+selected.length+' / 9';
 let sub=o.kind==='building'?(o.progress<1?'施工 '+Math.floor(o.progress*100)+'%':o.queue.length?'生產中':game.factions[o.team]+'  ·  '+game.age(o.team)+' 階'):o.order==='hold'?'駐守':states[o.order];
 if(o.type==='gate'&&o.progress===1)sub=o.open?'開啟 · 雙方通行':'關閉 · 阻擋通行';
 if(o.reinforced)sub+=' · 已加固';
 if(o.type==='worker'&&o.order==='gather')sub=(o.resource.type==='gold'?'採金':'伐木')+(o.path.length?'途中':'中');
 if(o.type==='tanker'&&o.order==='gather')sub=o.path.length?'駛向油田':'平台作業中';
 if(o.type==='rig'&&o.progress===1)sub='蘊藏量 '+(game.resources.find(r=>r.id===o.seam)?.amount||0);
 if(o.type==='worker'&&o.order==='build')sub='建造'+nameOf(o.target);
 if(o.type==='hall'&&!o.team&&o.rally?.resource&&!o.queue.length)sub=o.rally.resource.type==='wood'?'集結 · 伐木':'集結 · 採金';
 if(isMage(o))sub=(o.type==='hero'?'Lv.'+game.level(o)+'  ':'')+'魔力 '+Math.floor(o.mana)+' / 100';
 if(o.stun>game.t)sub='暈眩中';
 if(o.carry>0)sub=(o.carryType==='oil'?'石油':o.carryType==='gold'?'黃金':'木材')+' × '+o.carry;
 if(selected.length>1)sub=selected.every(a=>a.order===o.order)?states[o.order]||'駐守':'多項指令';
 el.innerHTML='<canvas class="portrait"></canvas><div class="detail"><b>'+name+'</b><small>'+sub+'</small><div class="hp"><i style="width:'+hp/max*100+'%"></i></div><div class="vital">'+hp+' / '+max+'</div></div>';
 const avatar=a=>a.elite?'elite':a.type==='hall'&&a.age>1?'age'+a.age:a.type;
 icon(el.firstChild,selected.length>1?'army':avatar(o),o.team);
 el.querySelector('.hp').classList.toggle('critical',hp/max<.3);
 el.title=selected.length>1?'點擊頭像單獨選取':o.beacon?'點亮後堅守 90 秒，射程 6.4 格。':(o.kind==='unit'?'攻擊 '+game.damage(o)+' · 護甲 '+game.armor(o)+' · 射程 '+game.range(o).toFixed(1)+'\n':'')+game.tech[o.team][avatar(o)].effect;
 if(selected.length>1){
  const group=document.createElement('div');group.className='squad';
  for(const member of selected){
   const b=document.createElement('button');b.title=nameOf(member)+' · '+Math.ceil(member.hp)+' / '+member.maxHp;
   b.setAttribute('aria-label',b.title);b.innerHTML='<canvas></canvas><i style="width:'+member.hp/member.maxHp*100+'%"></i>';
   icon(b.firstChild,avatar(member));b.onclick=()=>select([member]);group.append(b)
  }
  el.firstChild.replaceWith(group)
 }
}
const formations=['auto','box','line','wedge'],formationLabels=['自動','方陣','橫陣','楔形'];
function setFormation(index){
 if(frozen())return;
 game.formationStyle=formations[index];
 notify(formationLabels[index]+'隊形 · 點選目的地移動');queueKey=null;queue()
}
function queue(){
 const b=first(),el=$('queue');
 let q=b?.team===0?b.queue:null;
 const key=[game.formationStyle,b?.id,b?.type&&game.studies[b.team].size,isMage(b)&&game.spellBlock(b),page,mode?.id,q?.map(v=>v.type+Math.ceil(v.left)).join(),selected.length].join(':');
 if(key===queueKey)return;queueKey=key;el.replaceChildren();
 if(!page&&army().length>=2){
  const index=Math.max(0,formations.indexOf(game.formationStyle));
  const btn=document.createElement('button');
  btn.id='formation';btn.textContent='隊形　'+formationLabels[index];btn.title='切換隊形（C） · 下次移動或攻擊移動時生效';
  btn.onclick=()=>setFormation((index+1)%4);el.append(btn);return
 }
 if(q?.length){
  q.forEach((v,i)=>{
   let btn=document.createElement('button');btn.className='queueunit';btn.style.setProperty('--pct',(100-100*v.left/v.total)+'%');
   const label=game.tech[0][v.type].label;
   btn.innerHTML='<canvas></canvas><span></span>';icon(btn.firstChild,v.type);
   btn.lastChild.textContent=v.left>0?Math.ceil(v.left)+'s':'阻塞';
   btn.title=label+(v.left<=0?' · 出口或人口不足':'')+' · 點擊取消並退還資源';
   btn.setAttribute('aria-label',btn.title);btn.onclick=()=>{if(!frozen()){game.cancelQueue(b,i);ui()}};el.append(btn)
  });return
 }
 el.textContent=page?'指向建築查看費用與條件':mode?'左鍵確認 · 右鍵取消':b?.type==='tanker'?'G 就近採油 · 右鍵指定油田':b?.type==='dock'?'Q 造戰艦 · W 造油輪 · 右鍵設航點':b?.type==='worker'?'右鍵點選金礦或樹木採集':isMage(b)?'Z 施法 · '+(game.spellBlock(b)||spell(b).name):b?.kind==='unit'?'攻擊 '+game.damage(b)+'　護甲 '+game.armor(b)+'　射程 '+game.range(b).toFixed(1):b?.type==='hall'&&!b.team?'右鍵點資源可讓新工人自動採集':'Tab 查看科技樹';
}
function ui(){
 const valid=selected.filter(u=>u.hp>0&&game.visible(u));
 if(valid.length!==selected.length){selected=valid;setMode()}
 const update=(id,n)=>{const el=$(id);if(el.textContent!==String(n))el.textContent=n};
 const working={gold:0,wood:0};
 const idle=game.idleWorkers().length;
 for(const u of game.units)if(!u.team&&u.type==='worker'&&u.resource&&['gather','return'].includes(u.order))working[u.resource.type]++;
 update('nIdle',idle);$('labor').hidden=!idle||game.end!==null;
 if(game.end||!view.alert||game.t-view.alert.t>7)warning.hidden=true;
 for(const key of ['gold','wood'])update(key+'Jobs',working[key]);
 update('gold',game.banks[0].gold);update('wood',game.banks[0].wood);
 update('oil',game.banks[0].oil);update('oilJobs',game.units.filter(u=>!u.team&&u.type==='tanker'&&['gather','return'].includes(u.order)).length);
 update('pop',game.population(0)+' / '+game.capacity(0));
 update('time',[Math.floor(game.t/60),Math.floor(game.t)%60].map(n=>String(n).padStart(2,'0')).join(':'));
 const m=game.mission;
 if(game.atFord)update('goal',game.t<30?'渡口偵察　'+Math.ceil(30-game.t)+' 秒':'摧毀'+game.factions[1]+'主堡');
 if(game.chapter===3){
  const held=game.record[0].oil,ship=game.buildings.find(o=>o.id===m.dock)?.queue.some(q=>q.type==='warship');
  const hasFleet=game.units.some(o=>!o.team&&o.type==='warship');
  const hint=!hasFleet&&(!m.launched||m.raiders.length||m.wave<(game.difficulty==='hard'?2:1))?(ship?'造艦中':game.banks[0].oil>=80?'點船塢按 Q 造艦':'油輪按 G 採油'):m.raiders.length?'擊沉封鎖艦':m.wave<(game.difficulty==='hard'?2:1)?'守住港口':'運回石油';
  update('goal','運油 '+held+' / '+m.goal+'　·　'+hint)
 }else if(game.chapter===2){
  const left=Math.max(0,Math.ceil(m.limit-game.t))+' 秒';
  update('goal',m.carrier?'點選旗手　送回主堡 · '+left:m.limit?'取回落旗 · '+left:m.lit?'守住軍旗 · '+Math.ceil(12-m.lit)+' 秒':'奪回軍旗 · 前往金圈')
 }else if(m){
  const hp=Math.ceil(game.buildings.find(o=>o.beacon)?.hp||0);
  update('goal',m.wave?'第 '+m.wave+'／3 波　援軍 '+Math.max(0,Math.ceil(90-m.elapsed))+' 秒　塔血 '+hp:
    m.guards<2?'點燃烽火　地面戰士 '+m.guards+'／2':'點燃烽火　守住 '+Math.ceil(5-m.lit)+' 秒')
 }
 selection();updateCommands();queue();minimap(mc,game,view)
}
canvas.ondblclick=e=>{
 if(frozen()||mode)return;
 const o=hit(pos(e));
 if(o?.kind==='unit'&&!o.team)select(game.units.filter(u=>!u.team&&u.type===o.type&&u.x>=view.x&&u.x<view.x+view.width&&u.y>=view.y&&u.y<view.y+view.height))
};
// Once a second finger lands, consume the gesture until both lift.
const fingers=new Map();
let gesture=null;
function measureTouch(){
 const [a,b]=fingers.values();
 return {clientX:(a.clientX+b.clientX)/2,clientY:(a.clientY+b.clientY)/2,
  span:Math.max(12,Math.hypot(a.clientX-b.clientX,a.clientY-b.clientY))}
}
function endTouch(e){
 fingers.delete(e.pointerId);
 if(!fingers.size)gesture=null
}
canvas.onpointerdown=e=>{
 if(e.pointerType==='touch'&&!frozen()){
  canvas.setPointerCapture(e.pointerId);fingers.set(e.pointerId,e);
  if(fingers.size>=2){
   drag=pan=mouse=hover=null;hideTip();
   const mid=measureTouch();
   gesture={anchor:pos(mid),span:mid.span,zoom};return
  }
 }
 if(e.button===1){
  e.preventDefault();canvas.setPointerCapture(e.pointerId);pan={x:e.clientX,y:e.clientY,a:view.x,b:view.y};canvas.style.cursor='grabbing';hideTip();return
 }
 if(e.button!==0||frozen())return;
 canvas.setPointerCapture(e.pointerId);canvas.focus({preventScroll:true});const p=pos(e);drag={a:p,b:p};hideTip();
};
canvas.onpointermove=e=>{
 if(e.pointerType==='touch'){
  if(!fingers.has(e.pointerId))return;
  fingers.set(e.pointerId,e);
  if(gesture){
   if(fingers.size===2&&!frozen()){
    const mid=measureTouch();
    changeZoom(gesture.zoom*mid.span/gesture.span,gesture.anchor);
    const now=pos(mid);
    view.x+=gesture.anchor.x-now.x;view.y+=gesture.anchor.y-now.y;limit()
   }
   return
  }
 }
 mouse={clientX:e.clientX,clientY:e.clientY,touch:e.pointerType==='touch'};
 if(pan){view.x=pan.a+(pan.x-e.clientX)/view.logicalScale/T;view.y=pan.b+(pan.y-e.clientY)/view.logicalScale/T/pitch(view);limit();hover=null;hideTip();return}
 hover=pos(e);
 if(drag){
  drag.b=hover;
  if(mode?.build==='wall'){
   const n=game.wallPlan(drag.a,hover).length;
   $('mode').textContent='城牆 '+n+' 段 · '+n*5+' 金 '+n*15+' 木 · 放開施工'
  }
  hideTip();return
 }
 const o=hit(hover);
 canvas.style.cursor=mode||o?.team===1?'crosshair':o?'pointer':'';
 if(o&&!mode&&!frozen()){
  let label=o.kind==='resource'?nameOf(o)+' · '+o.amount:nameOf(o)+' · '+Math.ceil(o.hp)+' / '+o.maxHp;
  if(o.kind==='building'&&!o.team&&o.progress===1){
   const options=Object.values(game.tech[0]).filter(n=>n.producer===o.type&&!game.studies[0].has(n.id));
   if(options.length)label+='\n'+options.map(n=>n.shortLabel).join('、')
  }
  if(o.type==='oil')label+='\n選取油輪後右鍵採油 · 建臺 60 金 40 木';
  if(o.type==='rig')label+='\n剩餘石油 '+(game.resources.find(r=>r.id===o.seam)?.amount||0);
  if(o.kind==='resource'&&o.type!=='oil'&&workers().length)label+='\n右鍵派遣 '+workers().length+' 名工人'+(o.type==='wood'?'伐木':'採金');
  if(o.kind==='resource'&&o.type!=='oil'&&own()[0]?.type==='hall')label+='\n右鍵設定新工人的採集點';
  if(o.kind==='building'&&o.progress<1&&!o.team)label+='\n施工 '+Math.floor(o.progress*100)+'%　右鍵派'+(o.type==='rig'?'油輪':'工人')+'協助';
  tip(label,e.clientX+18,e.clientY+15)
 }
 else hideTip();
};
canvas.onpointerleave=()=>{edgeStart=0;mouse=hover=null;hideTip()};
canvas.onpointercancel=e=>{endTouch(e);drag=pan=null;canvas.style.cursor=''};
canvas.onpointerup=e=>{
 if(e.pointerType==='touch'){
  const consumed=gesture||!fingers.has(e.pointerId);
  endTouch(e);if(consumed)return
 }
 if(e.button===1){pan=null;canvas.style.cursor='';return}
 if(e.button!==0||!drag)return;
 let p=pos(e),start=drag.a;drag=null;if(frozen())return;
 if(mode){order(p,start);return}
 if(distance(start,p)>.25){
  let a=game.units.filter(o=>!o.team&&o.x>=Math.min(p.x,start.x)&&o.x<=Math.max(p.x,start.x)&&o.y>=Math.min(p.y,start.y)&&o.y<=Math.max(p.y,start.y));
  select(e.shiftKey?[...new Set([...army(),...a])]:a);
 }else{
  const o=hit(p);
  if(e.pointerType==='touch'&&o?.team===0&&o.kind==='building'&&(
    (workers().length&&o.progress<1&&o.type!=='rig')||
    (o.type==='hall'&&workers().some(u=>u.carry))||
    (o.type==='rig'&&army().some(u=>u.type==='tanker'))||
    (['dock','refinery'].includes(o.type)&&o.progress===1&&army().some(u=>u.type==='tanker'&&u.carry))
  )){order(p);return}
  if(o?.kind==='resource'){if(o.type==='oil'?army().some(u=>u.type==='tanker'):workers().length)order(p);else notify(nameOf(o)+' · '+o.amount);return}
  if(o?.kind==='unit'&&!o.team&&e.shiftKey)select(army().includes(o)?army().filter(u=>u!==o):[...army(),o]);
  else if(e.pointerType==='touch'&&army().length&&(!o||o.team===1))order(p);
  else select(o?[o]:[]);
 }
};
canvas.oncontextmenu=e=>{e.preventDefault();if(fingers.size||e.pointerType==='touch'||frozen())return;if(mode||page){setMode();ui()}else order(pos(e))};
canvas.onwheel=e=>{e.preventDefault();changeZoom(zoom*(e.deltaY<0?1.1:1/1.1),pos(e))};
function miniPoint(e){const {W,H}=game;const r=mini.getBoundingClientRect();return{x:clamp((e.clientX-r.left)/r.width*W,0,W-.01),y:clamp((e.clientY-r.top)/r.height*H,0,H-.01)}}
mini.onpointerdown=e=>{if(e.button===0){if(mode&&['move','attack','rally'].includes(mode.id)){order(miniPoint(e));return}mini.setPointerCapture(e.pointerId);center(miniPoint(e))}};
mini.onpointermove=e=>{if(e.buttons===1&&mini.hasPointerCapture(e.pointerId))center(miniPoint(e))};
mini.oncontextmenu=e=>{e.preventDefault();if(!mode?.build)order(miniPoint(e))};
function pause(value){
 paused=value;syncScene();drag=null;hideTip();$('paused').hidden=!value||game.end||$('menu').open;
 let btn=$('pause');btn.title=value?'繼續（空白鍵）':'暫停（空白鍵）';btn.setAttribute('aria-label',value?'繼續':'暫停');icon(btn.firstChild,value?'play':'pause')
}
function openMenu(){
 if($('menu').open)return;menuPause=paused;keys.clear();$('menu').showModal();$('difficulty').value=game.difficulty;pause(true)
}
function closeMenu(){$('menu').close();pause(menuPause)}
$('settings').onclick=$('help').onclick=openMenu;$('menu').oncancel=e=>{e.preventDefault();closeMenu()};
$('close').onclick=$('resume').onclick=closeMenu;
$('restart').onclick=()=>{autoSave();init($('difficulty').value)};
$('again').onclick=()=>init(game.difficulty);
$('pause').onclick=()=>{if(!game.end)pause(!paused)};$('continue').onclick=()=>pause(false);
// Entering the mixer freezes the battle without changing an explicit user pause.
function syncScene(){
 for(const el of document.querySelectorAll('body > header,body > main'))el.inert=!$('titleScreen').hidden;
 speech.hidden=true;
 audio.transition($('mixer').open?'mix':!game||!$('titleScreen').hidden?'title':game.end?'result':paused||$('archives').open||$('menu').open||$('tech').open?'pause':'field')
}
const sliders=['effects','voice','nature','music'];
let sampleTimer,priorMusic=audio.level.music||34;
function status(){
 if(!$('mixer').open)return;
 const s=!audio.available?'目前瀏覽器不支援音訊。':audio.failed.size?'部分聲音載入失敗，請重新載入遊戲。':!audio.enabled?'已全部靜音':!audio.assets.field?'正在載入音效…':!audio.assets.calls&&audio.level.voice?'正在載入語音…':audio.level.music&&!audio.assets.greyvale?'正在載入配樂…':previewText&&performance.now()<previewUntil?previewText:$('sfxTab').getAttribute('aria-pressed')==='false'?'英文合成語音 · 點擊頭像試聽':!audio.level.effects?'按試聽可重新開啟音效。':'設定自動套用。戰場中按 N 可切換靜音。';
 if($('mixStatus').textContent!==s)$('mixStatus').textContent=s
}
audio.onStatus=status;
function mixUi(){
 for(const k of sliders){
  const value=audio.level[k];
  $('vol-'+k).value=value;$('show-'+k).value=value+'%'
 }
 $('subtitles').checked=audio.level.subtitles;
 const on=audio.enabled;
 for(const key of ['sound','introSound'])drawIcon($(key).firstChild,on?'sound':'mute');
 $('muteAll').textContent=on?'全部靜音':'取消靜音';
 $('muteAll').setAttribute('aria-pressed',!on);
 $('toggleMusic').textContent=audio.level.music?'關閉配樂':'開啟配樂';
 status()
}
function toggleMute(){
 audio.unlock();audio.set('muted',audio.enabled);mixUi();
 if(audio.enabled)audio.play('click');
 if(!$('mixer').open)notify(audio.enabled?'已開啟聲音':'已全部靜音')
}
function openMix(){
 if($('mixer').open)return;
 audio.unlock();keys.clear();drag=pan=hover=mouse=null;hideTip();
 previewText='';$('mixer').showModal();syncScene();mixUi()
}
function closeMix(){
 $('mixer').close();last=performance.now();syncScene();
 if(game&&$('titleScreen').hidden&&!game.end)canvas.focus({preventScroll:true})
}
$('sound').onclick=$('introSound').onclick=openMix;
$('mixer').oncancel=e=>{e.preventDefault();closeMix()};
$('closeMix').onclick=$('doneMix').onclick=closeMix;
$('muteAll').onclick=toggleMute;
function setVolume(key,v){
 audio.unlock();
 if(v>0&& !audio.enabled)audio.set('muted',false);
 if(key==='music'&&v>0)priorMusic=v;
 audio.set(key,v);mixUi()
}
for(const k of sliders)$('vol-'+k).oninput=e=>setVolume(k,+e.target.value);
$('vol-effects').onchange=()=>audio.play('click');
$('toggleMusic').onclick=()=>setVolume('music',audio.level.music?0:priorMusic);
$('resetMix').onclick=()=>{audio.silence();previewText='';audio.set('muted',false);audio.set('effects',82);audio.set('voice',66);audio.set('subtitles',true);audio.set('nature',38);audio.set('music',0);priorMusic=34;mixUi();audio.play('click')};
$('subtitles').onchange=()=>{audio.set('subtitles',$('subtitles').checked)};
function listenTab(voice){
 audio.silence();previewText='';
 $('voiceTab').setAttribute('aria-pressed',voice);$('sfxTab').setAttribute('aria-pressed',!voice);
 $('voiceSamples').hidden=!voice;$('soundSamples').hidden=voice;status()
}
$('voiceTab').onclick=()=>listenTab(true);$('sfxTab').onclick=()=>listenTab(false);
for(const btn of document.querySelectorAll('[data-sample],[data-role]'))btn.onclick=()=>{
 clearTimeout(sampleTimer);document.querySelector('.sounding')?.classList.remove('sounding');
 btn.classList.add('sounding');sampleTimer=setTimeout(()=>btn.classList.remove('sounding'),620);
 if(btn.dataset.role){
  const text=audio.say(btn.dataset.role,btn.dataset.line,true);
  previewText=text?'「'+text+'」':'';previewUntil=performance.now()+2600;setTimeout(status,2650)
 }else audio.test(btn.dataset.sample);
 mixUi()
};
$('speed').onclick=()=>{speed=speed===1?1.5:speed===1.5?2:speed===2 ? .5:1;$('speed').textContent=speed+'×'};
$('zoomout').onclick=()=>changeZoom(zoom-.1);$('zoomin').onclick=()=>changeZoom(zoom+.1);$('scale').onclick=()=>changeZoom(1);
if(!document.fullscreenEnabled)$('wide').hidden=true;
$('wide').onclick=async()=>{
 try{
  if(document.fullscreenElement)await document.exitFullscreen();
  else await document.documentElement.requestFullscreen()
 }catch{notify('目前的瀏覽器限制全螢幕模式')}
};
document.addEventListener('fullscreenchange',()=>{
 const on=!!document.fullscreenElement;
 $('wide').title=on?'退出全螢幕':'全螢幕';$('wide').setAttribute('aria-label',$('wide').title);
 $('wide').classList.toggle('active',on)
});
function begin(){audio.unlock();started=true}
window.addEventListener('pointerdown',begin,{capture:true});
window.addEventListener('keydown',e=>{
 if(!game||!$('titleScreen').hidden||$('menu').open||$('mixer').open||$('archives').open)return;
 if(e.key==='Tab'&&!e.ctrlKey&&!e.metaKey&&!e.altKey){e.preventDefault();if(!e.repeat){if($('tech').open)closeTech();else openTech()}return}
 if($('tech').open)return;
 const k=e.key.toLowerCase();if(k.startsWith('arrow')||k===' ')e.preventDefault();
 keys.add(k);if(e.repeat)return;
 begin();
 if(k==='p'&&!e.ctrlKey&&!e.metaKey&&!e.altKey){openSaves();return}
 if(k==='n'&&!e.ctrlKey&&!e.metaKey&&!e.altKey){toggleMute();return}
 if(k==='l'&&!e.ctrlKey&&!e.metaKey&&!e.altKey){quality(!view.fast);return}
 if(k==='f2'&&!e.ctrlKey&&!e.metaKey&&!e.altKey){e.preventDefault();toggleEdition();return}
 if(k==='f4'&&!e.altKey&&!e.ctrlKey&&!e.metaKey){e.preventDefault();showCinema(!view.cinema);return}
 if(k==='escape'&&view.cinema){showCinema(false);return}
 if(k==='f3'){e.preventDefault();$('stats').hidden=!$('stats').hidden;return}
 if(k==='j'&&!e.ctrlKey&&!e.metaKey){locateAlert();return}
 if(k==='x'&&!e.ctrlKey&&!e.altKey&&!e.metaKey){changeZoom(zoom<.85?1:game.large?.4:.7);return}
 if(k==='v'&&!e.ctrlKey&&!e.metaKey){gridToggle();return}
 if(k===' '&&!game.end){pause(!paused);return}
 if(k==='escape'){if(mode||page){setMode();ui()}else if(selected.length)select([]);else openMenu();return}
 if(frozen())return;
 if(k==='c'&&!e.ctrlKey&&!e.altKey&&!e.metaKey&&!page&&army().length>=2){
  if(!e.repeat)setFormation((Math.max(0,formations.indexOf(game.formationStyle))+1)%4);return
 }
 if(k==='o'&&!e.ctrlKey&&!e.altKey&&!e.metaKey){locateOil();return}
 if(k==='k'&&!e.ctrlKey&&!e.altKey&&!e.metaKey){dispatchIdle();return}
 if(/^\d$/.test(k)){
  if(e.ctrlKey||e.metaKey){
   e.preventDefault();if(army().length){groups[k]=army().map(u=>u.id);notify('已儲存編隊 '+k)}
  }else{
   const list=game.units.filter(u=>groups[k]?.includes(u.id));
   if(list.length){select(list);center(list[0])}
  }
 }else if(!e.ctrlKey&&!e.altKey&&!e.metaKey){
  const a=orders.find(o=>o?.key===k.toUpperCase());
  if(a)run(a);else if(k==='h')home();else if(k==='f')pickSoldiers();else if(k==='i')selectIdle()
 }
});
window.addEventListener('keyup',e=>keys.delete(e.key.toLowerCase()));
window.addEventListener('blur',()=>{keys.clear();fingers.clear();gesture=null;drag=pan=null;mouse=hover=null;hideTip()});
document.addEventListener('visibilitychange',()=>{
 audio.visibility(document.hidden);
 if(document.hidden&&game&&started&&!frozen())pause(true)
});
window.addEventListener('resize',resize);
function init(difficulty='normal',saved=null){
 if(saved){
  ford=!!saved.game.atFord;large=saved.game.large;red=saved.game.orcs[0];drill=saved.game.isDrill;story=!!saved.game.mission;chapter=saved.game.chapter||1;board=saved.game.board;
  $('level').value=difficulty
 }
 if($('archives').open)$('archives').close();
 if($('menu').open)$('menu').close();
 $('end').hidden=true;ended=settling=false;view.time=0;view.alert=null;view.lastTick=new Map();pan=mouse=null;view.over=null;keys.clear();groups={};selected=[];drag=hover=null;
 zoom=speed=1;acc=0;frames=workTotal=0;last=frameStart=performance.now();$('speed').textContent='1×';$('notice').classList.remove('on');
 $('titleScreen').hidden=true;started=true;lastPaint=0;document.body.classList.toggle('red',red);
 warning.hidden=speech.hidden=true;icon($('findIdle').firstChild,'worker');
 game=saved?.game||new Game(difficulty,notify,react,red,drill,board,story?chapter:false,large,true);
 const vanguard=ford&&!saved?postAtFord(game):null;
 if(view.cinema)showCinema(false);
 globalThis.MoonGate?.reset();
 if(vanguard)zoom=clamp(canvas.clientWidth/(32*Math.min(16.7,Math.max(15.65,12.7*canvas.clientWidth/canvas.clientHeight))*Math.min(2,Math.max(.96,Math.min(canvas.clientWidth/752,canvas.clientHeight/558)))),1,3.6);
 const state=saved?.ui;
 if(state){
  zoom=state.zoom;speed=state.speed;groups=state.groups;view.alert=state.alert;
  $('speed').textContent=speed+'×';view.time=game.t;
  if(view.alert&&game.t-view.alert.t<7){
   warning.querySelector('span').textContent=view.alert.local?'基地遇襲':'部隊遇襲';
   warning.hidden=false
  }
 }
 autoAt=game.t+30;saveWarning=false;
 bg=terrain(game);resize();center(state?.center||(vanguard?{x:game.dx+24.55,y:game.dy+(view.height>14?13.42:12.96)}:null)||{x:game.bases[0]+(game.chapter===3?21:game.chapter===2?19.9:story?18:drill?16:14.5),y:game.dy+(game.chapter===3?16:game.chapter===2?14:16.7)});pause(!!saved);
 $('regionName').textContent=(game.atFord?'渡口交鋒':boards[game.board].title)+'　'+game.W+'×'+game.H;
 $('menuTitle').textContent=ford?'灰石谷　渡口交鋒':game.chapter===3?'第三章　黑潮封鎖':game.chapter===2?'第二章　赤砂軍旗':story?'第一章　烽火渡口':boards[game.board].title+'之戰';
 $('instructions').textContent=ford?'開局 30 秒雙方共享北橋視野。按 A 再點對岸進攻，按 H 返回主堡。突破河防並摧毀敵方主堡即可獲勝。按 F2 比較兩族新兵種與 V24.3。':game.chapter===3?'保護西岸船塢與主堡。運回 '+game.mission.goal+' 石油，建造戰艦，殲滅封鎖艦。':game.chapter===2?'在沙洲金圈守住 12 秒。點左上任務選取旗手，限時內將軍旗送回西岸主堡。掉旗時，派一名戰士在原處停留 1 秒即可取回。':story?'按 F 選軍隊，右鍵點金圈內的烽火臺。兩名地面戰士駐守 5 秒後點火，守住主堡與烽火臺 90 秒。也可以直接攻破敵方主堡。':'守住西側主堡，突破河道防線，摧毀東方敵軍的主堡。'+(game.large?fronts:boards)[game.board].description;
 $('objective').classList.toggle('chapter',story);$('objective').title=game.atFord?'定位北橋交戰區':game.chapter===3?'選取油輪、船塢或艦隊並定位敵艦':game.chapter===2?'定位軍旗或選取旗手':story?'定位烽火臺':'定位我方主堡';
 $('objective').onclick=()=>{
  if(frozen())return;center(game.atFord?{x:game.dx+24.55,y:game.dy+(view.height>14?13.42:12.96)}:game.mission||game.hall(0));
  if(game.chapter===3){
   const ships=game.units.filter(u=>!u.team&&u.type==='warship'),dock=game.buildings.find(b=>b.id===game.mission.dock);
   const pick=ships.length?ships:game.banks[0].oil>=80&&dock?[dock]:game.units.filter(u=>!u.team&&u.type==='tanker');
   if(pick.length)select(pick);else if(dock)select([dock]);
   const foe=game.units.find(u=>game.mission.raiders.includes(u.id)&&game.visible(u));
   if(foe&&ships.length){center(foe);ring(foe,true)}else ring(game.mission)
  }else if(game.mission?.carrier)select(game.units.filter(u=>u.id===game.mission.carrier));
  else if(game.chapter===2)ring(game.mission)
 };
 icon(document.querySelector('.brand canvas'),'crest');
 drawIcon(document.querySelector('.objective canvas'),red?'crest':'redflag',false);
 $('goal').textContent='摧毀'+game.factions[1]+'主堡';
 const initial=vanguard?vanguard:state?state.selection.map(id=>[...game.units,...game.buildings].find(o=>o.id===id)):game.chapter===3?game.units.filter(o=>!o.team&&o.type==='tanker'):story?game.units.filter(o=>!o.team&&o.type!=='worker'):[drill?game.units.find(u=>!u.team&&['cyclops','rider'].includes(u.type)):game.units[0]];
 select(initial,true);
 canvas.focus({preventScroll:true});if(!saved)audio.play(red?'orcStart':'humanStart');
 notify(saved?'戰局已讀取，按空白鍵繼續':ford?'已選九人小隊　·　按 A 再點對岸進攻　·　F2 切換造型':game.chapter===3?'已選油輪，按 G 採油。滿 80 油後點船塢按 Q 造艦。':game.chapter===2?'按 A，再點擊金旗。守住 12 秒後將軍旗帶回主堡。':story?'軍隊已選取，右鍵點金圈內的烽火臺':drill?'Tab 查看精銳升級 · 英雄及施法者按 Z 施法':'選取工人後，右鍵點金礦或樹林');
}
function frame(t){
 if(!game||!$('titleScreen').hidden||document.hidden){last=t;return}
 // Reduce background drawing while menus are open or a match is paused.
 if(frozen()&&!settling&&t-lastPaint<145){last=t;return}
 lastPaint=t;
 const timeBegin=performance.now();
 if(t-frameStart>=1000){
  if(!$('stats').hidden)$('stats').textContent=(view.fast?'效能':'畫質')+' · '+Math.round(frames*1000/(t-frameStart))+' FPS · '+(workTotal/Math.max(1,frames)).toFixed(1)+' ms · '+game.W+'×'+game.H+' · '+(art.realm?MoonGate.engine:'PixiJS '+PIXI.VERSION)+' · 單位 '+game.units.length+' · 尋路 '+((game.searches||0)+(game.water.searches||0)+(game.air.searches||0))+' · '+(audio.sprites?.state()==='loaded'?'Howler':'Web Audio');
  frames=0;frameStart=t;workTotal=0
 }
 frames++;
 const dt=clamp((t-last)/1000,0,.35);last=t;
 if(!frozen()){
  view.time+=dt*speed;
  if(started){acc+=dt*speed;audio.ambient(game,view)}
  while(acc>=1/30){
   if(acc<2/30){
    view.lastTick.clear();
    for(const u of game.units)view.lastTick.set(u.id,{x:u.x,y:u.y})
   }
   game.step(1/30);acc-=1/30
  }
  if(!game.end&&game.t>=autoAt){autoSave();autoAt=game.t+30}
  view.alpha=acc*30;
  let step=Math.min(dt,.08)*13/view.logicalScale;edgePan(t,step);
  if(keys.has('arrowleft'))view.x-=step;if(keys.has('arrowright'))view.x+=step;
  if(keys.has('arrowup'))view.y-=step/pitch(view);if(keys.has('arrowdown'))view.y+=step/pitch(view);limit();
 }
 // After the last blow only the visual effects run. No projectile may change the result.
 if(settling){
  view.time+=dt;
  for(const fx of game.effects)fx.life-=dt;
  game.effects=game.effects.filter(fx=>fx.life>0)
 }
 settling=game.end&&!ended&&game.effects.some(fx=>fx.kind==='ruin'&&fx.max-fx.life<1.04);
 if(noticeUntil&&t>noticeUntil){$('notice').classList.remove('on');noticeUntil=0}
 if(mouse&&!pan&&!drag)hover=pos(mouse);
 view.over=hover&&!mode&&!drag&&!frozen()?hit(hover):null;
 if(art.realm)MoonGate.beginFrame(art,view.fast?0:5.8);
 stage.render(()=>render(ctx,game,bg,view,view.cinema?[]:selected,mode,hover,drag,audio.shake(t)));
 if(t-lastUI>(view.fast?145:95)){lastUI=t;ui()}
 if(game.end&&!ended&&!settling){
  syncScene();audio.play(game.end);
  ended=true;setMode();$('end').hidden=false;
  const won=game.end==='victory',signal=game.chapter===1&&!game.mission.conquest;
  $('nextStory').hidden=!(won&&game.chapter>0&&game.chapter<3);$('nextStory').textContent=game.chapter===1?'進入第二章':'進入第三章';drawScore();
  $('result').textContent=signal?(won?'烽火照亮歸途':game.hall(0)?'烽火熄滅':'主堡失守'):won?boards[game.board].title+'大捷':'主堡失守';
  $('summary').textContent=(signal?(won?'援軍抵達，車隊已安全穿越霜松渡。':'援軍未能趕到，車隊被困在風雪中。'):won?game.factions[1]+'主堡已被摧毀':game.factions[0]+'主堡已陷落')+' · '+$('time').textContent;
  if(game.chapter===3&&!game.mission.conquest){
   $('result').textContent=won?'航道重開':game.hall(0)?'西港失守':'主堡失守';
   $('summary').textContent='累計運回 '+game.record[0].oil+' 石油　·　'+$('time').textContent
  }
  if(game.chapter===2&&!game.mission.conquest){
   $('result').textContent=won?'軍旗歸營':game.hall(0)?'軍旗失落':'主堡失守';
   $('summary').textContent=(won?'軍旗已回到西岸。':game.hall(0)?'未能及時撤離沙洲。':'西岸據點被攻破。')+'　'+$('time').textContent
  }
 }
 workTotal+=performance.now()-timeBegin;
}
let lastExtent;
for(const id of ['expanse','compact'])$(id).onclick=()=>{
 large=id==='expanse';choices();audio.play('click')
};
function choices(){
 const regions=large?fronts:boards;
 $('expanse').setAttribute('aria-pressed',large);$('compact').setAttribute('aria-pressed',!large);
 if(art.ready&&lastExtent!==large)drawBoards();
 if(art.ready)drawIcon($('openAtlas').firstChild,'hall',red);
 $('maps').hidden=story;$('chapters').hidden=!story;
 for(const b of document.querySelectorAll('[data-chapter]'))b.setAttribute('aria-pressed',Number(b.dataset.chapter)===chapter);
 for(const [key,state] of Object.entries({human:!red,orc:red,classic:!drill&&!story,ford,drill:drill&&!ford,story}))$(key).setAttribute('aria-pressed',state);
 for(const btn of document.querySelectorAll('[data-board]')){
  btn.setAttribute('aria-pressed',String((story?'frost':board)===btn.dataset.board));
  btn.querySelector('small').textContent=regions[btn.dataset.board].hint;
  btn.title=(story&&btn.dataset.board!=='frost'?'切換至標準開局。':'')+regions[btn.dataset.board].description
 }
 $('brief').textContent=ford?'九人小隊已就位。把握 30 秒渡口視野，突破北橋後摧毀敵方主堡。':story&&chapter===3?'護住西岸船塢，派油輪採油，建造戰艦突破封鎖。':story&&chapter===2?'奪回沙洲上的軍旗，在追兵包圍前護送旗手撤離。':story?'第一章　烽火渡口　·　點亮烽火臺，抵擋三波敵軍。':drill?'三階主堡開局，直接指揮'+(red?'獨眼食人妖巨魔':'王家騎士')+'與陸海空部隊。':regions[board].description;
 $('start').textContent=ford?'出戰渡口':story?'查看任務':'進入戰場'
}
function leave(){
 autoSave();
 if($('menu').open)$('menu').close();
 showCinema(false);$('level').value=game.difficulty;$('titleScreen').hidden=false;syncScene();mouse=hover=drag=pan=null;keys.clear();hideTip();choices()
}
$('backTitle').onclick=$('leave').onclick=leave;
$('start').onclick=()=>{
 begin();if(!story){init($('level').value);return}
 showBriefing()
};
function showBriefing(){
 const sand=chapter===2,sea=chapter===3;
 $('oilOrders').hidden=!sea;
 $('quota').textContent={easy:200,normal:280,hard:360}[$('level').value];
 $('chName').textContent=sea?'第三章　黑潮封鎖':sand?'第二章　赤砂軍旗':'第一章　烽火渡口';
 $('snowOrders').hidden=sand||sea;$('sandOrders').hidden=!sand;
 $('timeLimit').textContent={easy:120,normal:90,hard:65}[$('level').value]+' 秒';
 const img=art[(large?'wide':'')+(sea?'valley':sand?'delta':'frost')];
 document.querySelector('.chapterArt canvas').getContext('2d').drawImage(img,img.width*(large?.38:.26),img.height*(large?(sand?.345:.4675):(sand?.19:.435)),img.width*(large?.235:.47),img.height*(large?.08:.16),0,0,860,190);
 $('chapterSide').textContent=(sea?'灰石谷':sand?'赤砂洲':'霜松渡')+'　·　'+(red?'赤牙氏族':'星鐵王國')+'　·　'+levelName[$('level').value];
 $('briefing').showModal();audio.play('click')
};
$('nextStory').onclick=()=>{leave();ford=drill=false;story=true;chapter=game.chapter+1;choices();showBriefing()};
for(const b of document.querySelectorAll('[data-chapter]'))b.onclick=()=>{chapter=Number(b.dataset.chapter);choices();audio.play('click')};
$('cancelChapter').onclick=()=>$('briefing').close();
$('march').onclick=()=>{$('briefing').close();init($('level').value)};
for(const btn of document.querySelectorAll('[data-board]'))btn.onclick=()=>{
 board=btn.dataset.board;if(board!=='frost')story=false;
 if(ford&&board!=='valley')ford=drill=false;
 choices();audio.play('click')
};
for(const k of ['human','orc','ford','drill','classic','story'])$(k).onclick=()=>{
 if(k==='human'||k==='orc')red=k==='orc';else{ford=k==='ford';if(ford)board='valley';drill=ford||k==='drill';story=k==='story'}
 begin();choices();audio.play(k==='orc'?'giant':k==='human'?'soldier':'click')
};
async function launch(){
 audio.prepare();syncScene();choices();
 for(let i=0;i<32;i++){
  const mote=document.createElement('i');mote.style.cssText='left:'+Math.random()*98+'%;animation-delay:-'+Math.random()*14+'s;animation-duration:'+(6+Math.random()*8)+'s';
  document.querySelector('.embers').append(mote)
 }
 await Promise.all([loadArt(),globalThis.MoonGate?.init().catch(err=>console.warn('3D',err))]);paintIcons();choices();initBook();initRanks();$('loadSave').disabled=false;
 for(const cv of document.querySelectorAll('[data-role-icon]'))drawIcon(cv,cv.dataset.roleIcon,cv.hasAttribute('data-red'));
 drawIcon($('giantIcon'),'cyclops',true);drawIcon($('stormIcon'),'x9',true);mixUi();drawIcon($('human').firstChild,art.epic?'hero':'rider',false);drawIcon($('orc').firstChild,'cyclops',true);
 stage=startStage(canvas,frame);
 $('start').disabled=false;$('loading').remove();
 if(globalThis.location?.hash==='#patrol')$('openRanks').click();
 if(globalThis.location?.hash==='#estates')$('openAtlas').click();
}
launch().catch(e=>{console.error(e);$('loading').textContent='美術載入失敗，請重新整理或開啟完整離線檔。'});

function drawBoards(){
 lastExtent=large;
 const {W,H}=geometry(large);
 for(const btn of document.querySelectorAll('[data-board]')){
  const id=btn.dataset.board,cv=btn.firstChild,region=layout(id,large);
  cv.width=W*8;cv.height=H*8;
  const c=cv.getContext('2d');c.imageSmoothingQuality='high';c.drawImage(art[(large?'wide':'')+id],0,0,cv.width,cv.height);
  for(const o of region.objects)if(o.type==='wood'){
   c.fillStyle=id==='frost'?'#275360c9':'#193917b8';c.beginPath();c.arc(o.x*8,o.y*8,5,0,Math.PI*2);c.fill()
  }
  for(const o of region.objects)if(o.type==='hall'||o.type==='gold'){
   const hall=o.type==='hall',size=hall?(large?17:9):(large?6:4);
   c.save();c.translate(o.x*8,o.y*8);c.rotate(Math.PI/4);
   c.fillStyle=hall?o.team?'#ed432a':'#337aff':'#ffdf5f';c.strokeStyle=hall?'#fff4bf':'#543512';
   c.lineWidth=hall?3:2;c.fillRect(-size,-size,size*2,size*2);c.strokeRect(-size,-size,size*2,size*2);c.restore()
  }
 }
 for(const b of document.querySelectorAll('[data-chapter]')){
  const cv=b.firstChild;cv.width=416;cv.height=272;
  cv.getContext('2d').drawImage(document.querySelector('[data-board="'+(b.dataset.chapter==='3'?'valley':b.dataset.chapter==='2'?'delta':'frost')+'"] canvas'),0,0,416,272)
 }
}
function record(){
 return {speed,zoom,groups,selection:selected.map(o=>o.id),alert:view.alert,center:{x:view.x+view.width/2,y:view.y+view.height/2}}
}
function liveGame(){return game&&!game.end&&$('titleScreen').hidden}
function autoSave(){
 if(!liveGame())return;
 try{saveSlot(0,game,record())}
 catch{if(!saveWarning)notify('自動存檔失敗，請檢查瀏覽器儲存權限及空間');saveWarning=true}
}
window.addEventListener('pagehide',autoSave);
let incoming=null,requestID=0;
function clearImport(){
 requestID++;incoming=null;$('loadFile').value='';$('acceptGame').hidden=true;$('exportGame').hidden=!liveGame()
}
$('exportGame').onclick=()=>{
 clearImport();
 try{
  const blob=new Blob([serialize(game,record())],{type:'application/json'});
  const a=document.createElement('a'),url=URL.createObjectURL(blob);a.href=url;
  a.download='Kingdom-Frontier-'+game.board+'-'+Date.now()+'.json';document.body.append(a);
  a.click();a.remove();setTimeout(()=>URL.revokeObjectURL(url),30000);
  $('saveMsg').textContent='已要求下載本局進度。請保留 JSON 檔供日後匯入。'
 }catch{$('saveMsg').textContent='未能匯出，請改用本機存檔。'}
};
$('importGame').onclick=()=>{clearImport();$('saveMsg').textContent='請選擇自己從 1.0 或 1.1 匯出的 JSON 檔。';$('loadFile').click()};
$('loadFile').onchange=async e=>{
 const file=e.target.files[0],id=requestID;if(!file)return;
 try{
  if(file.size>3000000||!file.name.toLowerCase().endsWith('.json'))throw Error();
  const raw=await file.text();if(requestID!==id||!$('archives').open)return;
  const parsed=portable(raw,notify,react),g=parsed.game;
  const name=boards[g.board].title+' · '+g.factions[0]+' · '+Math.floor(g.t/60)+':'+String(Math.floor(g.t%60)).padStart(2,'0');
  $('saveMsg').textContent=name+(liveGame()?'　載入會離開本局，請先儲存進度。':'　載入後按空白鍵繼續。');
  incoming=parsed;$('acceptGame').hidden=false;$('exportGame').hidden=true
 }catch{if(id===requestID){clearImport();$('saveMsg').textContent='檔案損壞或不相容，請選用本遊戲 1.0 或 1.1 匯出的 JSON。'}}
};
$('acceptGame').onclick=()=>{
 if(!incoming)return;
 const saved=incoming;clearImport();autoSave();begin();init(saved.game.difficulty,saved)
};
function openSaves(){
 keys.clear();drag=pan=mouse=null;hideTip();
 $('saveTitle').textContent=liveGame()?'戰局存檔':'讀取戰局';
 $('archives').showModal();syncScene();fillSlots()
}
function closeSaves(){
 clearImport();
 $('archives').close();syncScene();last=performance.now();
 if(liveGame()&&!$('menu').open)canvas.focus({preventScroll:true})
}
$('saveMenu').onclick=$('loadSave').onclick=$('saveNow').onclick=openSaves;
$('closeSave').onclick=$('doneSave').onclick=closeSaves;
$('archives').oncancel=e=>{e.preventDefault();closeSaves()};
function fillSlots(message='',confirm=''){
 clearImport();
 const list=$('slots'),status=$('saveMsg');list.replaceChildren();status.textContent=message;
 let records;
 try{records=slots()}catch{status.textContent='瀏覽器封鎖了本機儲存，請允許此網頁儲存資料。';return}
 records.forEach((meta,id)=>{
  const el=key=>document.createElement(key),row=el('div'),details=el('div'),title=el('strong'),sub=el('small');
  const label=id?'欄位 '+id:'自動';
  title.textContent=label+'　'+(meta?meta.broken?'無法讀取':(meta.chapter===3?'黑潮封鎖':meta.chapter===2?'赤砂軍旗':meta.story?'烽火渡口':boards[meta.board].title)+' · '+(meta.red?'赤牙':'星鐵')+' · '+levelName[meta.difficulty]:'尚無紀錄');
  if(meta&&!meta.broken){
   const mm=Math.floor(meta.t/60),ss=String(Math.floor(meta.t)%60).padStart(2,'0');
   const date=new Date(meta.savedAt).toLocaleString('zh-TW',{month:'numeric',day:'numeric',hour:'2-digit',minute:'2-digit',hour12:false});
   sub.textContent=(meta.large?'大型 · ':'經典 · ')+(meta.chapter===3?'第三章':meta.chapter===2?'第二章':meta.story?'第一章':meta.ford?'渡口交鋒':meta.drill?'前線演練':'標準開局')+'　'+mm+':'+ss+'　'+date
  }else sub.textContent=meta?'存檔損壞或版本不相容':id?'手動儲存進度':'每 30 秒更新';
  details.append(title,sub);row.append(details);
  function action(key,normal,needs,warning,fn){
   const b=el('button'),sure=confirm===key+id;
   b.textContent=sure?'確認'+normal:normal;b.classList.toggle('confirm',sure);b.setAttribute('aria-label',b.textContent+label);
   b.onclick=()=>{if(needs&&!sure){fillSlots(warning,key+id);return}fn()};row.append(b)
  }
  if(id&&liveGame())action('save',meta?'覆寫':'儲存',!!meta,'再次按確認覆寫，將取代此欄位的舊進度。',()=>{
   try{saveSlot(id,game,record());fillSlots('已儲存至'+label+'。');audio.play('click')}
   catch{status.textContent='儲存失敗，請檢查瀏覽器儲存權限及剩餘空間。'}
  });
  if(meta&&!meta.broken)action('load','讀取',liveGame(),'讀取後會離開本局，請先儲存想保留的進度。',()=>{
   try{
    const saved=readSlot(id,notify,react);if(id)autoSave();
    begin();init(saved.game.difficulty,saved)
   }catch{status.textContent='此戰局讀取失敗，請改用其他欄位。'}
  });
  list.append(row)
 })
}

// The gallery and battlefield share the atlas resolver, including upgrade stages.
let groupIndex=0,compare=false,compareOrc=false;
const bookGroups=[
 ['hall','age2','age3'],['farm','barracks','tower'],['mill','forge','workshop'],['stable','shrine','dock','aerie'],['tanker','rig','refinery','keel'],null,['gold','pit']
];
function showBook(){
 const mines=groupIndex===6;
 if(groupIndex>=5)compare=false;
 $('previousArt').hidden=groupIndex>=5;
 const rows=$('atlasRows');rows.replaceChildren();
 for(const b of document.querySelectorAll('[data-set]'))b.setAttribute('aria-pressed',Number(b.dataset.set)===groupIndex);
 $('previousArt').setAttribute('aria-pressed',compare);
 $('previousArt').textContent=compare?'兩族並排':'比較 V24.2';$('switchClan').hidden=!compare||mines;
 $('switchClan').textContent=compareOrc?'看星鐵王國':'看赤牙氏族';
 if(groupIndex===5){
  for(const orc of [false,true]){
   const caption=document.createElement('h3'),note=document.createElement('small'),cv=document.createElement('canvas');
   caption.className='scaleCaption';caption.textContent=orc?'赤牙氏族':'星鐵王國';
   note.textContent=orc?'苦工　·　戰士　·　獨眼巨魔':'農民　·　盾衛　·　騎士';caption.append(note);
   cv.className='scaleRow';cv.width=1344;cv.height=416;
   cv.setAttribute('aria-label','三階主堡、兵營、塔樓、農舍與三名部隊的實際比例');
   lineup(cv.getContext('2d'),orc);rows.append(caption,cv)
  }
  $('bookHint').textContent='目前套用的外觀與實戰比例。主堡占 5 × 5 格、兵營 3 × 2 格、農舍 2 × 2 格。';return
 }
 $('bookHint').textContent=mines?'兩族共用金礦。左為開採中的礦坑，右為黃金耗盡後的遺址。':compare?'上排為 V24.2，下排為 V24.3。切換陣營可比較另一族的建築。':[
 '主堡從聚落中心升為要塞。比較屋頂、外牆與大門，就能辨識敵方進度。',
 '農舍提供人口、兵營訓練部隊、警戒塔自動防守。訓練場的靶子標示兵營位置。',
 '原木堆旁是鋸木設施，爐火標示鍛造建築，工坊可以生產攻城單位。',
 '重裝部隊、法術支援、海軍與空軍各有專屬據點。',
 '船塢按 W 造油輪。選取油輪按 G 採油，二階可加蓋煉油廠、研究龍骨。'
 ][groupIndex];
 for(const i of [0,1]){
  const orc=compare?compareOrc:!!i,modern=!(compare||mines)||!!i;
  const section=document.createElement('section'),caption=document.createElement('h3');
  caption.textContent=(mines?'金礦':orc?'赤牙氏族':'星鐵王國')+(modern?'　·　V24.3':'　·　V24.2');section.append(caption);
  const line=document.createElement('div');line.className='samples';
  for(const type of bookGroups[groupIndex]){
   const item=document.createElement('figure'),cv=document.createElement('canvas'),label=document.createElement('figcaption');
   const o={type,orc},[img,rect]=structureArt(o,true,true,true,{estate:modern,keep3D:!modern});
   const factor=Math.min(302/rect[2],209/rect[3])*(groupIndex===0?[.78,.9,1][line.children.length]:1);
   const w=rect[2]*factor,h=rect[3]*factor;
   cv.width=360;cv.height=234;
   const c=cv.getContext('2d');c.imageSmoothingQuality='high';
   c.drawImage(art.valley,610,565,180,117,0,0,360,234);
   const vignette=c.createRadialGradient(175,120,15,175,120,210);
   vignette.addColorStop(0,'#272d0800');vignette.addColorStop(1,'#050b14b9');c.fillStyle=vignette;c.fillRect(0,0,360,234);
   c.fillStyle='#100c06a1';c.beginPath();c.ellipse(180,192,w*.53,25,0,0,Math.PI*2);c.fill();
   c.drawImage(img,...rect,(360-w)*.5,218-h,w,h);
   label.textContent=mines?(type==='gold'?'開採中':'已枯竭'):(groupIndex===0?['Ⅰ','Ⅱ','Ⅲ'][line.children.length]+'　':'')+trees[+orc][type].label;
   item.append(cv,label);line.append(item)
  }
  section.append(line);rows.append(section)
 }
}
function styleMode(mode){
 art.estate=mode==='estate';
 art.classic=mode!=='old';art.keep3D=mode==='keep'&&!!globalThis.MoonGate?.ready;art.stoneD=art.estate||mode==='high'||mode==='keep';art.castles=art.stoneD||mode==='fort';
 $('buildArt').value=mode;drawIcon($('openAtlas').firstChild,'hall',red);selectionKey=commandKey=queueKey=null;
 try{localStorage.setItem('frontier.art.24.3',mode)}catch{}
 if(game&&$('titleScreen').hidden)ui()
}
function initBook(){
 let mode='estate';
 try{const old=localStorage.getItem('frontier.art.24.3');if(['new','old','high','fort','keep','estate'].includes(old))mode=old}catch{}
 styleMode(mode);
 $('buildArt').onchange=e=>styleMode(e.target.value);
 const b=$('openAtlas');drawIcon(b.firstChild,'hall',false);b.disabled=false;
 b.onclick=()=>{groupIndex=0;compare=false;compareOrc=red;showBook();$('atlasBook').showModal();audio.play('click')};
 $('closeAtlas').onclick=()=>$('atlasBook').close();
 for(const el of document.querySelectorAll('[data-set]'))el.onclick=()=>{groupIndex=Number(el.dataset.set);showBook();audio.play('click')};
 $('previousArt').onclick=()=>{compare=!compare;showBook()};
 $('switchClan').onclick=()=>{compareOrc=!compareOrc;showBook()};
 $('applyArt').onclick=()=>{styleMode('estate');$('atlasBook').close();audio.play('click')}
}
function drawScore(){
 const box=$('scoreBoard');box.replaceChildren();
 const row=(a,b,c,head=false)=>{
  const el=document.createElement('div');
  for(const text of [a,b,c]){
   const entry=document.createElement(head?'strong':'span');entry.textContent=text;el.append(entry)
  }
  box.append(el)
 };
 row('戰後統計','我方','敵軍',true);
 for(const [key,label] of Object.entries({gold:'採回黃金',wood:'採回木材',oil:'運回石油',trained:'完成訓練',built:'建築完工',kills:'擊敗部隊',losses:'損失部隊',razed:'摧毀建築',casts:'主動施法'})){
  row(label,...game.record.map(stats=>stats[key].toLocaleString('zh-TW')))
 }
 if(game.since){const note=document.createElement('small');note.textContent='舊版進度僅統計首次讀入新版後的戰況。';box.append(note)}
}

function uniform(mode,persist=true){
 if(mode==='realm'&&!globalThis.MoonGate)mode='forge';
 art.company=mode==='company';
 art.regalia=art.company||mode==='regalia';
 art.paintedUnits=art.regalia||mode==='patrol';
 art.realm=(art.paintedUnits||mode==='realm')&&!!globalThis.MoonGate;
 if(art.realm)MoonGate.beginFrame(art,5.8);
 art.forge=mode==='forge'||art.realm||art.paintedUnits;
 document.body.classList.toggle('moon',art.realm);art.relief=art.forge||mode==='ridge';art.epic=art.relief||mode==='epic';art.turn=mode!=='legacy';
 $('titleView').textContent=art.company?'V24.4　兩族部隊':art.regalia?'V24.3　銀甲盾衛':art.paintedUnits?'V24.2　手繪部隊':art.realm?(MoonGate.ready?'月門　即時 3D':'月門　八方向'):art.forge?'v1.3　微縮戰場':art.relief?'v1.2　斜俯視':art.epic?'D　原版視角':art.turn?'v1.1　立體像素':'舊版　手繪';
 $('perspective').textContent=art.company?'B 款部隊':art.regalia?'V24.3':art.paintedUnits?'V24.2':art.realm?(MoonGate.ready?'月門 3D':'月門'):art.forge?'v1.3':art.relief?'v1.2':art.epic?'D 原版':'平面';
 $('perspective').setAttribute('aria-pressed',String(art.company));
 $('turnMode').value=mode;
 if(persist)try{localStorage.setItem('frontier.view.24.4',mode)}catch{}
 document.body.classList.toggle('highlands',art.epic);document.body.classList.toggle('iron',art.forge);
 document.querySelector('.sky').style.setProperty('--highland','url("'+(art.forge?art.ironpass:art.highland).src+'")');
 selectionKey=commandKey=queueKey=null;
 drawIcon($('human').firstChild,art.epic?'hero':'rider',false);drawIcon($('orc').firstChild,'cyclops',true);
 drawIcon($('openRanks').firstChild,art.company?'ranger':art.regalia?'guard':art.paintedUnits?'rider':'cyclops',!art.paintedUnits);
 drawIcon($('giantIcon'),'cyclops',true);
 for(const cv of document.querySelectorAll('[data-role-icon]'))drawIcon(cv,cv.dataset.roleIcon,cv.hasAttribute('data-red'));
 if(game&&$('titleScreen').hidden){reframe();icon($('findIdle').firstChild,'worker');ui()}
}
function toggleEdition(){
 if(view.grid)gridToggle();
 const show=!art.company;
 uniform(show?'company':'regalia');
 if(game&&$('titleScreen').hidden)notify(show?'V24.4　·　兩族 B 款部隊':'V24.3　·　銀甲盾衛與原部隊')
}
function initRanks(){
 const modal=$('ranks'),entry=$('openRanks'),picker=$('rankSelect'),cv=$('turntable'),c=cv.getContext('2d');
 const rows=[['worker'],['guard','raider'],['ranger','spear'],['rider','cyclops'],['rider','cyclops'],['hero'],['cleric','shaman'],['catapult'],['warship'],['flier'],['tanker']];
 let rank=2,orc=false,action=1,freeze=false,clock=0,last=0,raf;
 $('titleView').onclick=$('perspective').onclick=()=>{toggleEdition();audio.play('click')};
 let preset='company';
 try{const v=localStorage.getItem('frontier.view.24.4');if(['legacy','eight','epic','ridge','forge','realm','patrol','regalia','company'].includes(v))preset=v}catch{}
 uniform(globalThis.location?.hash==='#patrol'?'company':preset,false);$('turnMode').onchange=e=>uniform(e.target.value);
 $('showStyle').onclick=()=>{
  // The guard already had its new costume in V24.3. Compare it to V24.2.
  const guard=rank===1&&!orc;
  uniform(guard&&art.regalia?'patrol':!guard&&art.company?'regalia':'company');
  update()
 };
 let yaw=-.55,tilt=29,grip=null,manual=false,bearing=1;
 cv.onpointerdown=e=>{
  if(paintedActor(fighter(rank,0))){
   cv.setPointerCapture(e.pointerId);grip={x:e.clientX,bearing};return
  }
  if(!art.realm||!MoonGate.ready||!MoonGate.has(fighter(rank,0)))return;
  cv.setPointerCapture(e.pointerId);grip={x:e.clientX,y:e.clientY,yaw,tilt};manual=true
 };
 cv.onpointermove=e=>{
  if(!grip)return;
  if(grip.bearing!==undefined){
   bearing=(grip.bearing+Math.round((e.clientX-grip.x)*10/cv.clientWidth)%8+8)%8;return
  }
  yaw=grip.yaw-(e.clientX-grip.x)*.012;
  tilt=clamp(grip.tilt+(e.clientY-grip.y)*.24,14,58)
 };
 cv.onlostpointercapture=()=>grip=null;
 cv.ondblclick=()=>{bearing=orc?3:1;manual=false;yaw=-.55;tilt=29};
 const fighter=(n,h)=>({type:rows[n][+orc]||rows[n][0],orc,heading:h,elite:n===4});
 function update(){
  const illustrated=paintedActor(fighter(rank,0));
  const guard=rank===1&&!orc;
  if(!art.company&&action===3)action=0;
  $('showStyle').textContent=(guard?art.regalia:art.company)?(guard?'比較 V24.2':'比較 V24.3'):'切換 V24.4';
  cv.setAttribute('aria-label',nameOf(fighter(rank,0))+'動作'+(illustrated?'，左右拖曳切換八方向':''));
  cv.style.cursor=illustrated?'ew-resize':'';
  $('unitTitle').textContent=art.company?'兵種動作　·　V24.4':guard&&illustrated?(art.regalia?'王國盾衛　·　B 款':'王國盾衛　·　V24.2'):illustrated?'兵種動作　·　手繪 2D':art.realm?'兵種動作　·　月門之誓':art.forge?'兵種動作　·　鐵誓':art.relief?'兵種動作　·　2.5D':art.epic?'兵種動作　·　高嶺史詩':'兵種動作　·　八方向';
  picker.replaceChildren();
  rows.forEach((_,i)=>picker.add(new Option(nameOf(fighter(i,2)),i)));picker.value=rank;
  $('otherTeam').textContent=orc?'看星鐵王國':'看赤牙氏族';
  for(const b of modal.querySelectorAll('[data-pose]')){
   b.setAttribute('aria-pressed',String(action===+b.dataset.pose));
   if(b.dataset.pose==='3'){b.hidden=!art.company;b.textContent=rank===10||rank===8?'沉沒':rank===7?'損毀':'倒下'}
   if(b.dataset.pose==='2')b.textContent=rank===10?'裝卸':rank===0?'採集':rank===8?'砲擊':'攻擊';
   if(b.dataset.pose==='1')b.textContent=rank===9?'飛行':rank===8||rank===10?'航行':'行進'
  }
  $('freezePose').textContent=freeze?'繼續動作':'暫停動作'
 }
 function draw(t){
  if(!modal.open)return;
  raf=requestAnimationFrame(draw);if(t-last<(art.realm?33:65))return;
  if(!freeze)clock+=Math.min(150,t-last);last=t;
  const fig3=fighter(rank,0);
  if(paintedActor(fig3)){
   patrolGallery(c,art,fighter(rank,bearing),clock,action,nameOf(fig3));return
  }
  if(art.realm&&MoonGate.ready&&MoonGate.has(fig3)){
   const span=action===0?433:action===1?84:70;
   const pose=[marchPreview(action,clock),marchPreview(action,clock+span),clock%span/span];
   if(!manual)yaw=(orc?.56:-.56)+.27*Math.sin(clock*.00085);
   c.save();c.drawImage(art.sentinel,483,247,570,306,0,0,1000,540);
   const ink=c.createRadialGradient(500,364,12,500,319,531);
   ink.addColorStop(0,'#080f162b');ink.addColorStop(.54,'#040b14a0');ink.addColorStop(1,'#02060dec');
   c.fillStyle=ink;c.fillRect(0,0,1000,540);
   c.save();c.translate(500,364);c.scale(1,.25);
   const shadow=c.createRadialGradient(0,0,0,0,0,148);
   shadow.addColorStop(0,'#010407f0');shadow.addColorStop(.46,'#030914a8');shadow.addColorStop(1,'#01020600');
   c.fillStyle=shadow;c.fillRect(-148,-148,296,296);c.restore();
   c.save();c.translate(500,359);
   MoonGate.draw(c,fig3,0,fig3.type==='rider'?207:fig3.type==='cyclops'?222:245,{yaw,pitch:tilt,pose});c.restore();
   c.fillStyle='#e4bd7b';c.font='bold 21px Georgia,serif';c.textAlign='left';c.fillText(orc?'赤牙氏族':'星鐵王國',39,54);
   c.font='bold 37px serif';c.fillStyle='#fff1d3';c.fillText(nameOf(fig3),37,108);
   c.font='21px sans-serif';c.fillStyle='#f2e7d1';c.textAlign='center';c.fillText('左右拖曳旋轉　·　上下調整視角　·　雙擊還原',500,506);
   c.restore();return
  }
  const afloat=rank===8||rank===10;
  if(model(fighter(rank,0)))c.drawImage(art.stoneford,62,184,392,199,0,0,1000,540);else c.drawImage(art.valley,afloat?1143:610,afloat?807:580,afloat?187:190,afloat?105:102,0,0,1000,540);
  c.fillStyle=afloat?'#032b43ac':'#19280d69';c.fillRect(0,0,1000,540);
  const frame=action===0?0:action===1?1+Math.floor(clock/136)%4:[0,5,5,6,6,7,0,0][Math.floor(clock/108)%8];
  const chosen=fighter(rank,0);
  if(usesHighland(chosen)&&!model(chosen)){
   const factor=310/drawHeight(chosen);
   c.fillStyle='#050d16a8';c.fillRect(0,0,1000,540);
   const stamp=(x,y,k,pose,flip=false)=>{
    c.save();c.translate(x,y);c.scale(k,k);c.fillStyle='#100c0b98';c.beginPath();c.ellipse(0,0,drawHeight(chosen)*.36,drawHeight(chosen)*.067,0,0,Math.PI*2);c.fill();
    if(pose===null)paintActor(c,chosen,frame);else drawPose(c,chosen,pose,flip);c.restore()
   };
   stamp(212,372,factor,null);
   c.textAlign='center';c.fillStyle='#ffde98';c.font='bold 36px serif';c.fillText(nameOf(chosen),215,458);
   for(const [j,n] of ['正面','背面','行進','出擊'].entries()){
    const x=555+j%2*270,y=192+Math.floor(j/2)*255;
    stamp(x,y,factor*.51,[0,4,2,3][j]);c.fillStyle='#f8ebc4';c.font='24px sans-serif';c.fillText(n,x,y+45)
   }
   return
  }
  const dirs=['東','東南','南','西南','西','西北','北','東北'];
  for(let j=0;j<8;j++){
   const h=(j+6)%8,x=(j%4)*244+134,y=Math.floor(j/4)*263+177;
   c.save();c.translate(x,y);c.fillStyle='#100e1180';c.beginPath();c.ellipse(0,0,63,20,0,0,Math.PI*2);c.fill();
   const fig=fighter(rank,h),k=model(fig)?125/drawHeight(fig):2.18;
   c.scale(k,k);paintActor(c,fig,frame,marchPreview(action,clock));c.restore();
   c.font='bold 26px sans-serif';c.textAlign='center';c.fillStyle='#120f09';c.fillText(dirs[h],x+2,y+64);c.fillStyle='#fff3ca';c.fillText(dirs[h],x,y+62)
  }
 }
 entry.disabled=false;
 entry.onclick=()=>{orc=red;bearing=orc?3:1;freeze=false;update();modal.showModal();last=performance.now();cancelAnimationFrame(raf);raf=requestAnimationFrame(draw)};
 $('closeRanks').onclick=()=>modal.close();
 $('otherTeam').onclick=()=>{orc=!orc;bearing=(12-bearing)%8;update()};
 picker.onchange=()=>{rank=+picker.value;clock=0;update()};
 $('freezePose').onclick=()=>{freeze=!freeze;update()};
 for(const b of modal.querySelectorAll('[data-pose]'))b.onclick=()=>{action=+b.dataset.pose;freeze=false;clock=0;update()}
}
