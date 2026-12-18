import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {runInNewContext} from 'node:vm';
import {createCanvas,Path2D,loadImage} from '@napi-rs/canvas';
import {BUILD,nameOf,trees} from './dist/map.js';
import {art,structureArt,paintArtIcon} from './dist/atlas.js';
import {paintActor,paintedActor} from './dist/animation.js';
import {patrolGallery} from './dist/patrol.js';
import {lineup} from './dist/scale.js';
globalThis.Path2D=Path2D;globalThis.document={createElement:()=>createCanvas(1,1)};
const source=readFileSync('dist/app.js','utf8');
const html=readFileSync('dist/index.html','utf8');
assert.match(html,/id="buildArt"><option value="estate"/);
assert.match(html,/id="turnMode"><option value="company"/);
for(const key of ['silverGuard','estates','guilds','patrol','sentinel','citadel','ironfang','quarry','works','walls','stoneford','valley','harbor','ironpass']){
 art[key]=await loadImage('dist/art/'+key+'.webp')
}
Object.assign(art,{ready:true,forge:true,regalia:true,estate:true,paintedUnits:true});
const icon=createCanvas(144,144);icon.classList={add(){}};
const unique=new Set();
function inside(img,[x,y,w,h]){
 assert(x>=0&&y>=0&&w>0&&h>0&&x+w<=img.width&&y+h<=img.height);
}
for(const orc of [false,true]){
 for(const type of [...Object.keys(BUILD).filter(k=>!['wall','gate'].includes(k)),'age2','age3','gold','pit']){
  const subject={type,orc},[img,rect]=structureArt(subject);
  assert(img===art.estates||img===art.guilds);inside(img,rect);
  unique.add(rect);
  if(type.startsWith('age'))assert.equal(structureArt({type:'hall',orc,age:+type[3]})[1],rect);
  const [old]=structureArt(subject,true,true,true,{estate:false});
  assert(old!==img);
  if(type!=='pit'&&type!=='gold'){
   assert(paintArtIcon(icon,type,orc));
   assert.equal(structureArt({...subject,progress:.17})[0],art.quarry);
   assert.equal(structureArt({...subject,progress:.27})[0],orc?art.ironfang:art.citadel);
  }
 }
}
assert.equal(unique.size,32);
const cv=createCanvas(152,152),ctx=cv.getContext('2d');
function draw(type,heading,frame){
 ctx.clearRect(0,0,152,152);ctx.save();ctx.translate(76,108);
 assert(paintActor(ctx,{type,heading},0,frame));ctx.restore();
 assert(cv.data().some((v,i)=>i%4===3&&v>220));
 return cv.toBuffer('image/png').toString('base64')
}
const headings=new Set();
for(let h=0;h<8;h++){
 const frames=Array.from({length:28},(_,n)=>draw('guard',h,n));
 headings.add(frames[0]);
 assert.equal(new Set([0,1,5,12,15,27].map(n=>frames[n])).size,6)
}
assert.equal(headings.size,8);
const ranger=draw('ranger',1,0);
art.regalia=false;
assert(!headings.has(draw('guard',1,0)));
assert.equal(ranger,draw('ranger',1,0));
art.regalia=true;assert(paintArtIcon(icon,'guard'));
const book=createCanvas(1000,540);
for(let i=0;i<3;i++)patrolGallery(book.getContext('2d'),art,{type:'guard',heading:1},350,i,'王國盾衛');

// Exercise the real menu handlers with in-memory settings and canvas elements.
const prefs=new Map([['frontier.art.20','keep'],['frontier.view.24.1','realm']]);
const stub=()=>({children:[],firstChild:{},style:{},setAttribute(){},querySelectorAll(){return []},
 append(...v){this.children.push(...v)},add(){},replaceChildren(){this.children=[]},showModal(){this.open=true},close(){this.open=false}});
const ui={turntable:Object.assign(book,{setAttribute(){},style:{}})},$=key=>ui[key]??=stub();
const tabs=Array.from({length:7},(_,i)=>({...stub(),dataset:{set:i}}));
const context={art,structureArt,trees,lineup,paintedActor,nameOf,drawIcon(){},$,game:null,red:false,view:{},
 document:{body:{classList:{toggle(){}}},querySelector:()=>({style:{setProperty(){}}}),querySelectorAll:q=>q==='[data-set]'?tabs:[],
  createElement:tag=>tag==='canvas'?Object.assign(createCanvas(1,1),{setAttribute(){}}):stub()},
 MoonGate:{ready:true,beginFrame(){}},audio:{play(){}},selectionKey:null,commandKey:null,queueKey:null,
 performance,Option:class{},cancelAnimationFrame(){},requestAnimationFrame(){},
 localStorage:{getItem:k=>prefs.get(k),setItem:(k,v)=>prefs.set(k,v)}};
runInNewContext(source.slice(source.indexOf('let groupIndex=')),context);
context.initBook();context.initRanks();
assert(art.company&&art.regalia&&art.estate&&!art.keep3D);
$('openAtlas').onclick();
for(const b of tabs){
 b.onclick();
 assert($('atlasRows').children.length>=2);
 if(!ui.previousArt.hidden){ui.previousArt.onclick();ui.switchClan.onclick();ui.previousArt.onclick()}
}
$('openRanks').onclick();assert.equal(ui.rankSelect.value,2);
ui.showStyle.onclick();assert(!art.company&&art.regalia&&art.estate);
ui.otherTeam.onclick();ui.showStyle.onclick();assert(art.company);
ui.otherTeam.onclick();ui.rankSelect.value='1';ui.rankSelect.onchange();
ui.showStyle.onclick();assert(art.paintedUnits&&!art.regalia);
ui.showStyle.onclick();assert(art.company&&art.estate);
context.toggleEdition();assert(!art.company&&art.estate);
context.initBook();context.initRanks();assert(!art.company&&art.regalia&&art.estate);
context.toggleEdition();assert(art.company&&art.estate);
ui.turnMode.onchange({target:{value:'realm'}});assert(art.realm&&!art.paintedUnits&&art.estate);
ui.buildArt.onchange({target:{value:'fort'}});assert(!art.estate);
ui.applyArt.onclick();assert(art.estate&&!art.paintedUnits);
console.log('V24.3 OK. Shield guard poses, 8 directions, 30 structures, 2 mine states, galleries, comparison and saved preferences.');
