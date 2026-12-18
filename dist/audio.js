import {channels} from './worlds.js';
import {calls} from './calls.js';
import {cues} from './cues.js';
import {clamp} from './map.js';
// The same mix graph is used online and offline. Times here are real seconds, not game ticks.
const defaults={effects:82,voice:66,nature:38,music:0,muted:false,subtitles:true},storage='greyvale.mix.1';
const steps={foot:.18,hoof:.26,wing:.37,stomp:.32,spray:.38};
const work={mine:.21,chop:.19,hammer:.18,gold:.39,wood:.35};
const combat=new Set(['slash','spark','smash','magic','bolt','thunder','meteor','grace','stone','broadside','blast','collapse']);
const notices=new Set(['ready','built','research','alarm','victory','defeat','humanStart','orcStart']);
const fixed=new Set([...notices,'gold','mystic','grace']);
const file=key=>new URL('./sound/'+key+'.mp3',import.meta.url).href;
async function readTrack(key){
 const uri=file(key);
 if(uri.startsWith('data:')){
  const str=atob(uri.slice(uri.indexOf(',')+1)),bytes=new Uint8Array(str.length);
  for(let i=0;i<str.length;i++)bytes[i]=str.charCodeAt(i);
  return bytes.buffer
 }
 const response=await fetch(uri);
 if(!response.ok)throw Error(key+' '+response.status);
 return response.arrayBuffer()
}
export function effectName(e){
 if(e.kind==='oil')return 'spray';
 if(e.kind==='strike')return e.building?'hammer':'mine';
 if(e.kind==='slash'&&e.actor==='cyclops')return 'smash';
 if(e.kind==='bolt')return e.actor==='warship'?'broadside':e.magic?'magic':'bolt';
 if(e.kind==='ready')return e.cue||'ready';
 return e.kind
}
export function selectionName(u){
 if(!u||u.team===1)return 'click';
 if(u.kind==='building')return u.type==='dock'?'spray':u.type==='shrine'?'mystic':'click';
 return {worker:'worker',cyclops:'giant',rider:'hoof',catapult:'wood',warship:'spray',tanker:'spray',flier:'wing',hero:u.orc?'orc':'soldier',raider:'orc',spear:'orc',cleric:'mystic',shaman:'mystic'}[u.type]||'soldier'
}
export function speaker(u){
 if(!u||u.kind!=='unit'||u.team)return null;
 if(u.type==='worker')return u.orc?'labor':'worker';
 return ({cyclops:'giant',ranger:'bow',cleric:'seer',shaman:'shaman',rider:'lord',hero:u.orc?'raider':'lord',catapult:'captain',warship:'captain',tanker:'captain'})[u.type]||(u.orc?'raider':'guard')
}
function gain(c,out,v=1){const g=c.createGain();g.gain.value=v;g.connect(out);return g}
function ramp(param,value,t,fade=.04){
 param.cancelScheduledValues(t);param.setTargetAtTime(value,t,fade)
}
export class Feedback {
 constructor(){
  this.level={...defaults};
  try{
   const prev=JSON.parse(localStorage.getItem(storage));
   for(const k of ['effects','voice','nature','music'])if(Number.isFinite(prev?.[k]))this.level[k]=clamp(prev[k],0,100);
   this.level.muted=prev?.muted===true;this.level.subtitles=prev?.subtitles!==false
  }catch{}
  this.until=0;this.amplitude=0;this.assets={};this.loading={};this.failed=new Set();
  this.loops={};this.voices=new Set();this.lastVariant={};this.stamps={};this.steps=new Map();
  this.scene='title';this.generation=0;this.hidden=false;this.river=0;this.duckUntil=0;this.nextBird=0;this.nextMix=0;this.nextMove=0;
 }
 get enabled(){return !this.level.muted}
 get available(){return !!(window.AudioContext||window.webkitAudioContext)}
 set(key,value){
  if(key==='muted'||key==='subtitles')this.level[key]=Boolean(value);
  else this.level[key]=clamp(+value,0,100);
  try{localStorage.setItem(storage,JSON.stringify(this.level))}catch{}
  if(!this.enabled)this.silence();
  this.mix()
 }
 // Loading must never prevent the match from starting, even on devices without sound.
 async load(key){
  if(this.assets[key])return this.assets[key];
  if(this.loading[key])return this.loading[key];
  this.loading[key]=(async()=>{
   try{
    const bytes=await readTrack(key);
    const decoder=this.decoder||this.ctx;
    if(!decoder)return;
    const sample=await decoder.decodeAudioData(bytes);
    this.assets[key]=sample;this.failed.delete(key);this.mix();return sample
   }catch(e){
    console.warn('音訊載入失敗',key,e);this.failed.add(key)
   }finally{this.onStatus?.()}
  })();
  return this.loading[key]
 }
 prepare(){
  try{
   const C=window.OfflineAudioContext||window.webkitOfflineAudioContext;
   if(C){this.decoder=new C(1,1,32000);this.load('field');this.load('calls');this.load('canopy');this.load('river')}
  }catch{}
 }
 unlock(){
  if(!this.available)return;
  try{
   if(!this.ctx){
    const {Howl,Howler}=globalThis.KF;
    const sprite={};
    for(const [kind,list] of Object.entries(cues))list.forEach(([s,d],i)=>{sprite[kind+i]=[s*1000,(d+.04)*1000]});
    // Keep the ambience and dialogue buses alive between short sound effects.
    Howler.autoSuspend=false;
    this.sprites=new Howl({src:[file('field')],format:['mp3'],sprite,pool:21});
    const C=window.AudioContext||window.webkitAudioContext,c=this.ctx=Howler.ctx||new C({latencyHint:'interactive'});
    const limiter=c.createDynamicsCompressor();
    limiter.threshold.value=-13;limiter.knee.value=10;limiter.ratio.value=7;
    limiter.attack.value=.003;limiter.release.value=.18;limiter.connect(c.destination);
    this.master=gain(c,limiter,0);
    this.speech=gain(c,this.master,0);this.fx=gain(c,this.master,0);this.nature=gain(c,this.master,0);this.score=gain(c,this.master,0);
    this.load('field');this.load('calls');this.load('canopy');this.load('river');
    if(Howler.ctx===c&&Howler.masterGain){
     Howler.masterGain.disconnect();Howler.masterGain.connect(this.fx);this.useHowler=true
    }
    this.mix()
   }
   if(this.ctx.state!=='running'&&!this.hidden)this.ctx.resume().catch(()=>this.onStatus?.())
  }catch(e){console.warn('無法啟動音訊',e);this.onStatus?.()}
 }
 visibility(hidden){
  this.hidden=hidden;
  if(!this.ctx)return;
  if(hidden){this.silence();this.ctx.suspend().catch(()=>{})}
  else this.unlock();
  this.mix()
 }
 silence(){
  this.generation++;this.lastCall=null;this.hush();this.sprites?.stop();this.playing?.clear();
  // A very short fade prevents clicks when skipping from one preview to the next.
  for(const {src,trim} of this.voices){
   const now=this.ctx.currentTime;
   trim.gain.setTargetAtTime(0,now,.003);
   src.stop(now+.018)
  }
  this.voices.clear();this.stamps={}
 }
 transition(scene){
  if(scene===this.scene)return;
  this.silence();this.scene=scene;this.steps.clear();this.nextMix=0;this.nextMove=0;this.duckUntil=0;
  this.nextBird=(this.ctx?.currentTime||0)+5+Math.random()*5;
  this.mix()
 }
 loop(key,dest,vol,pan=0){
  const c=this.ctx,t=c.currentTime;
  if(!this.loops[key]&&vol>0){
   if(!this.assets[key]){this.load(key);return}
   const src=c.createBufferSource();src.buffer=this.assets[key];src.loop=true;
   const node=gain(c,dest,0),spatial=c.createStereoPanner?.();
   if(spatial){src.connect(spatial);spatial.connect(node)}else src.connect(node);
   src.start();this.loops[key]={src,node,spatial}
  }
  const l=this.loops[key];if(!l)return;
  if(l.spatial)ramp(l.spatial.pan,pan,t,.42);
  ramp(l.node.gain,vol,t,vol? .52:.09)
 }
 mix(){
  if(!this.master)return;
  const t=this.ctx.currentTime,live=this.scene==='field',test=this.scene==='mix';
  const quiet=t<this.duckUntil&&live,room=test ? .56:this.river;
  ramp(this.master.gain,this.enabled&&!this.hidden ? .92:0,t,.012);
  ramp(this.speech.gain,this.level.voice/100,t,.026);
  ramp(this.fx.gain,this.level.effects/100*(this.line&&this.level.voice ? .73:1),t,.024);
  ramp(this.nature.gain,this.level.nature/100*(quiet ? .45:1),t,.1);
  ramp(this.score.gain,this.level.music/100*(quiet ? .5:1),t,.15);
  const active=(test||live)&&this.enabled&&!this.hidden;
  this.loop('canopy',this.nature,active&&this.level.nature ? .215:0,-.18);
  this.loop('river',this.nature,active&&this.level.nature ? .38*room:0,test ? .38:this.panRiver||0);
  const score=(active||this.scene==='title'&&this.enabled&&!this.hidden)&&this.level.music>0;
  this.loop('greyvale',this.score,score ? .72:0);
  this.onStatus?.()
 }
 play(kind,pan=0,volume=1,preview=false){
  const c=this.ctx,bank=this.assets.field,pool=cues[kind];
  if(!c||!this.enabled||!pool||this.hidden)return;
  if(!bank){
   const gen=this.generation;
   if(preview||notices.has(kind)||kind==='click')this.load('field').then(a=>{if(a&&this.generation===gen)this.play(kind,pan,volume,preview)});
   return
  }
  const nature=kind==='bird';
  if(!this.level[nature?'nature':'effects'])return;
  const t=c.currentTime;
  const category=kind in steps?'move':kind in work?'economy':combat.has(kind)?'fight':'cue';
  const gap=steps[kind]||work[kind]||({thunder:.34,slash:.091,blast:.18,collapse:.45,alarm:4,giant:.58,orc:.44,ready:.4,spark:.105,smash:.18})[kind]||.085;
  if(!preview&&t-this.stamps[kind]<gap)return;
  let family=0;
  for(const v of this.voices)if(v.category===category)family++;
  for(const cat of this.playing?.values()||[])if(cat===category)family++;
  const cap={move:3,economy:5,fight:11,cue:6}[category];
  if(!preview&&!notices.has(kind)&&(family>=cap||this.voices.size+(this.playing?.size||0)>=21))return;
  const idx=pool.length===1?0:((this.lastVariant[kind]??Math.floor(Math.random()*pool.length))+1+Math.floor(Math.random()*(pool.length-1)))%pool.length;
  this.lastVariant[kind]=idx;this.stamps[kind]=t;
  const [start,duration,level]=pool[idx];
  const rate=fixed.has(kind)||preview?1:.939+Math.random()*.122;
  if(!nature&&this.useHowler&&this.sprites.state()==='loaded'){
   const bank=this.sprites,id=bank.play(kind+idx);
   if(id!=null){
    const active=this.playing??=new Map();active.set(id,category);
    bank.volume(clamp(level*volume/Math.sqrt(1+family*(category==='fight'?.39:.29)),0,1),id);
    bank.rate(rate,id);bank.stereo(clamp(pan,-.91,.91),id);
    if(!this.monitor){
     this.monitor=true;
     for(const event of ['end','stop','playerror'])bank.on(event,n=>active.delete(n))
    }
    return
   }
  }
  const src=c.createBufferSource();src.buffer=bank;
  src.playbackRate.value=rate;
  const trim=gain(c,nature?this.nature:this.fx,level*volume/Math.sqrt(1+family*(category==='fight' ? .39:.29)));
  let spatial;
  if(pan&&c.createStereoPanner){
   spatial=c.createStereoPanner();spatial.pan.value=clamp(pan,-.91,.91);src.connect(spatial);spatial.connect(trim)
  }else src.connect(trim);
  const voice={src,trim,category,preview};
  this.voices.add(voice);
  src.onended=()=>{src.disconnect();spatial?.disconnect();trim.disconnect();this.voices.delete(voice)};
  src.start(t,start,Math.min(duration+.04,bank.duration-start));
 }
 hush(){
  const active=this.line;if(!active)return;
  this.line=null;
  const now=this.ctx.currentTime;
  active.trim.gain.setTargetAtTime(0,now,.006);
  active.src.stop(now+.035)
 }
 // Keep a single voice in focus. Warnings always take precedence over orders.
 say(role,command,preview=false){
  const pool=calls[role]?.[command];if(!pool||this.hidden)return;
  if(preview){
   this.unlock();this.silence();
   if(!this.enabled)this.set('muted',false);
   if(!this.level.voice)this.set('voice',defaults.voice)
  }
  const c=this.ctx,now=performance.now(),last=this.lastCall;
  const priority=preview?5:['base','troops'].includes(command)?4:role==='watch'?3:command==='select'?1:2;
  const key=role+'_'+command;
  if(!preview&&last){
   const age=now-last.now;
   if((priority<=last.priority&&age<Math.max(900,1000*last.length-145))||(key===last.key&&age<2450))return
  }
  const index=((this.lastVariant[key]??-1)+1)%pool.length;
  this.lastVariant[key]=index;
  const [offset,length,text]=pool[index];
  const request=this.lastCall={key,now,length,priority};
  if(!preview&&this.level.subtitles)this.caption?.(text,length,role,command);
  if(c&&this.enabled&&this.level.voice){
   const play=bank=>{
    if(!bank||this.lastCall!==request||this.hidden||!this.level.voice||!this.enabled||(!preview&&performance.now()-now>680))return;
    this.hush();
    const src=c.createBufferSource(),trim=gain(c,this.speech,1.17);
    src.buffer=bank;src.connect(trim);
    const clip=this.line={src,trim};
    src.onended=()=>{src.disconnect();trim.disconnect();if(this.line===clip){this.line=null;this.mix()}};
    this.mix();src.start(c.currentTime,offset,length)
   };
   if(this.assets.calls)play(this.assets.calls);else this.load('calls').then(play)
  }
  return text
 }
 test(kind){
  this.unlock();this.silence();
  if(!this.enabled)this.set('muted',false);
  if(this.level.effects===0)this.set('effects',defaults.effects);
  this.play(kind,0,1,true)
 }
 event(e,v){
  const name=effectName(e),inside=e.x>=v.x&&e.x<v.x+v.width&&e.y>=v.y&&e.y<v.y+v.height;
  if(!inside&&!notices.has(name))return;
  const pan=inside?((e.x-v.x)/v.width-.5)*1.55:0;
  if(this.ctx&&combat.has(name)){
   const t=this.ctx.currentTime;
   const already=t<this.duckUntil;this.duckUntil=t+2.5;
   if(!already)this.mix()
  }
  // Area attacks have their own impact. Don't stack one hit sample per victim.
  if(!(e.kind==='spark'&&e.area))this.play(name,pan,notices.has(name)?1:1-.27*Math.abs(pan));
  const a={thunder:3.5,meteor:2.5,slash:1.8,smash:2.6,stone:2,broadside:2.2,blast:3.4,collapse:4.3}[name];
  if(!inside||!a||matchMedia('(prefers-reduced-motion: reduce)').matches)return;
  const now=performance.now();
  if(this.until>now&&this.amplitude*(this.until-now)/this.duration>a)return;
  this.amplitude=a;this.duration=name==='blast'?210:110;this.until=now+this.duration
 }
 ambient(game,v){
  if(!this.ctx||!this.enabled||this.scene!=='field')return;
  const now=this.ctx.currentTime;
  if(now>=this.nextMix){
   this.nextMix=now+.37;
   const cx=v.x+v.width/2,cy=v.y+v.height/2,offset=channels(game.board,cy,game.large).map(([l,r])=>(l+r)/2-cx).sort((a,b)=>Math.abs(a)-Math.abs(b))[0];
   this.river=clamp(1-Math.abs(offset)/(v.width*.57+3),0,1);
   this.panRiver=clamp(offset/v.width*1.4,-.75,.75);
   if(now>=this.nextBird){
    if(now>=this.duckUntil)this.play('bird',Math.random()*1.5-.75,.72);
    this.nextBird=now+11+Math.random()*16
   }
   this.mix()
  }
  if(now<this.nextMove)return;
  this.nextMove=now+.084;
  for(const u of game.units){
   if(!u.path.length||u.wait>.12||u.x<v.x||u.x>v.x+v.width||u.y<v.y||u.y>v.y+v.height||game.fog[0][game.cell(u.x,u.y)]!==2)continue;
   const kind=({cyclops:'stomp',rider:'hoof',warship:'spray',tanker:'spray',flier:'wing',catapult:'stomp'})[u.type]||'foot';
   const phase=Math.floor(u.stride/(kind==='foot' ? .81:1.18));
   if(this.steps.get(u)===phase)continue;
   this.steps.set(u,phase);
   this.play(kind,((u.x-v.x)/v.width-.5)*1.55,(u.type==='worker' ? .42:.89)*(this.duckUntil>now ? .42:1))
  }
  if(this.steps.size>96)this.steps.clear()
 }
 shake(t){
  if(t>this.until||!this.duration)return {x:0,y:0};
  const a=this.amplitude*(this.until-t)/this.duration;
  return {x:a*Math.cos(t*.12),y:a*Math.sin(t*.15)}
 }
}
