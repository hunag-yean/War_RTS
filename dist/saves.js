import {Game,UNIT,BUILD,geometry} from './engine.js';
import {addOil} from './sea.js';
import {boards} from './worlds.js';

const mutable=['t','tick','id','rev','nextRaid','treeVersion','banks','messages','map','effects','tactics','mission','record','since','atFord','formationStyle'];
const prefix='kingdom.frontier.web.07.';
function checksum(str){
 let hash=2166136261;
 for(let i=0;i<str.length;i++)hash=Math.imul(hash^str.charCodeAt(i),16777619);
 return hash>>>0
}
// Copy entity records once. Orders, projectiles and rally points may share
// references, including mutual targets and targets just removed by combat.
export function serialize(g,ui={},savedAt=Date.now()){
 if(g.end)throw Error('已結束的戰局無法儲存');
 const entities=[...g.units,...g.buildings,...g.resources].map(o=>({...o}));
 const roots=new Set(entities);
 const state={};
 for(const k of mutable)state[k]=g[k];
 const payload=JSON.stringify({entities,state,studies:g.studies.map(a=>[...a]),known:[...g.known],fog:g.fog.map(a=>[...a]),ui},(k,v)=>{
  if(v?.id&&['building','unit','resource'].includes(v.kind)&&!roots.has(v))return {$ref:v.id};
  return v
 });
 const meta={version:11,large:g.large,fortified:g.fortified,chapter:g.chapter,difficulty:g.difficulty,red:g.orcs[0],ford:!!g.atFord,drill:g.isDrill,board:g.board,story:!!g.mission,t:g.t,savedAt};
 return JSON.stringify({meta,payload,hash:checksum(JSON.stringify(meta)+payload)})
}
function decode(text){
 const {meta,payload,hash}=JSON.parse(text);
 if(![7,8,10,11].includes(meta?.version)||(meta.version===11&&typeof meta.large!=='boolean')||!Object.hasOwn(boards,meta.board)||!['easy','normal','hard'].includes(meta.difficulty)||hash!==checksum(JSON.stringify(meta)+payload))throw Error('損壞或版本不符');
 return {meta,payload}
}
export function restore(text,onMessage,onEffect){
 const {meta,payload}=decode(text);
 const data=JSON.parse(payload),table=new Map(data.entities.map(o=>[o.id,o]));
 function link(o){
  if(!o||typeof o!=='object')return o;
  if(o.$ref)return table.get(o.$ref)||{id:o.$ref,hp:0,amount:0};
  for(const k of Object.keys(o))o[k]=link(o[k]);
  return o
 }
 link(data.entities);link(data.state);
 const g=new Game(meta.difficulty,onMessage,onEffect,meta.red,meta.drill,meta.board,meta.chapter||meta.story,meta.version===11&&meta.large,meta.version===11&&!!meta.fortified);
 for(const k of mutable)if(Object.hasOwn(data.state,k))g[k]=data.state[k];
 for(const kind of ['unit','building','resource'])g[kind+'s']=data.entities.filter(o=>o.kind===kind);
 g.known=new Map(data.known);g.studies=data.studies.map(a=>new Set(a));g.fog=data.fog.map(a=>new Uint8Array(a));
 if(!g.hall(0)||!g.hall(1)||table.size!==data.entities.length)throw Error('戰局資料不完整');
 if(meta.version===7){g.since=g.t;for(const u of g.units)u.heading=u.up?(u.face>0?7:5):u.face>0?0:4}
 if(meta.version<10){
  addOil(g);
  for(const t of [0,1]){
   g.banks[t].oil=0;g.record[t].oil=0;
   for(const b of g.buildings.filter(b=>b.team===t))for(const q of b.queue)if(q.type==='warship')q.legacy=true;
  }
  // A v0.8 vessel may have been parked on a newly discovered oil site.
  for(const r of g.resources.filter(r=>r.type==='oil'))for(const u of g.units.filter(u=>u.type==='warship'&&Math.floor(u.x)===r.gx&&Math.floor(u.y)===r.gy)){
   for(const dx of [-1,1])if(!g.water.blocked(u.x+dx,u.y)){u.x+=dx;u.path=[];break}
  }
  g.vision()
 }
 if(g.atFord)for(let i=0;i<g.water.solid.length;i++)g.water.solid[i]=+!['bridge','water'].includes(g.map[Math.floor(i/g.W)][i%g.W]);
 g.rebuild();g.rev=data.state.rev;
 return {game:g,ui:data.ui}
}
export function slots(){
 return [0,1,2,3].map(id=>{
  const raw=localStorage.getItem(prefix+id);
  try{return raw?decode(raw).meta:null}catch{return {broken:true}}
 })
}
export function saveSlot(id,g,ui){
 const text=serialize(g,ui);
 localStorage.setItem(prefix+id,text)
}
export function readSlot(id,onMessage,onEffect){
 return restore(localStorage.getItem(prefix+id),onMessage,onEffect)
}

// Portable saves use the same snapshot as local slots. Verify shape before
// considering it for import. Loading never writes to any manual slot.
export function portable(text,onMessage,onEffect){
 const reject=()=>{throw Error('無法驗證存檔，請選用本遊戲匯出的 JSON')};
 if(!text||text.length>3000000)reject();
 const {meta,payload}=decode(text);
 const {W,H}=geometry(meta.large,meta.chapter);
 if(![10,11].includes(meta.version)||typeof meta.red!=='boolean'||![0,1,2,3].includes(meta.chapter))reject();
 const data=JSON.parse(payload,(k,v)=>{
  if(['__proto__','constructor','prototype'].includes(k)||typeof v==='number'&&!Number.isFinite(v)||typeof v==='string'&&(/[<>]/.test(v)||v.length>500))reject();
  return v
 });
 const {entities,state,ui,fog,studies}=data;
 if(!Array.isArray(entities)||entities.length>W*H+1300||!ui||!state||!Number.isFinite(state.t)||state.t<0||
   !Array.isArray(ui.selection)||ui.selection.length>9||!ui.selection.every(Number.isSafeInteger)||
   ![.5,1,1.5,2].includes(ui.speed)||!(ui.zoom>=(meta.large?.4:.7)&&ui.zoom<=3.6)||!Number.isFinite(ui.zoom)||
   !Number.isFinite(ui.center?.x)||!Number.isFinite(ui.center?.y)||!ui.groups||
   !Object.values(ui.groups).every(a=>Array.isArray(a)&&a.every(Number.isSafeInteger)))reject();
 if(!!state.atFord!==!!meta.ford||state.atFord&&(state.atFord!==true||!meta.drill||meta.chapter||meta.board!=='valley'))reject();
 if(!Array.isArray(fog)||fog.length!==2||!fog.every(a=>Array.isArray(a)&&a.length===W*H&&a.every(i=>[0,1,2].includes(i)))||
   state.map.length!==H||!state.map.every(row=>row.length===W)||studies.length!==2||!studies.every(Array.isArray)||
   !!meta.chapter!==!!state.mission||!Array.isArray(state.effects)||state.effects.length>3000)reject();
 for(const e of entities){
  if(!Number.isSafeInteger(e.id)||!Number.isFinite(e.x)||!Number.isFinite(e.y)||e.x<0||e.y<0||e.x>=W||e.y>=H)reject();
  if(e.kind==='resource'){
   if(!['oil','gold','wood'].includes(e.type)||!Number.isFinite(e.amount))reject();
   continue
  }
  if(![0,1].includes(e.team)||!Number.isFinite(e.hp)||e.hp<=0||!Number.isFinite(e.maxHp))reject();
  if(e.kind==='unit'){
   if(!Object.hasOwn(UNIT,e.type)||!Array.isArray(e.path)||e.path.length>W*H)reject()
  }else if(e.kind!=='building'||!Object.hasOwn(BUILD,e.type)||!Array.isArray(e.queue)||e.queue.length>6)reject()
 }
 const saved=restore(text,onMessage,onEffect),g=saved.game;
 for(const b of g.buildings)for(const q of b.queue)if(g.tech[b.team][q.type]?.producer!==b.type)reject();
 for(let i=0;i<2;i++){
  if(!['gold','wood','oil'].every(k=>Number.isFinite(g.banks[i][k]))||!Object.values(g.record[i]).every(Number.isFinite))reject()
 }
 return saved
}
