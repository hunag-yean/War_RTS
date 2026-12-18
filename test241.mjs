import assert from 'node:assert/strict';
import {createCanvas,loadImage} from '@napi-rs/canvas';
import {readFileSync} from 'node:fs';
import {runInNewContext} from 'node:vm';
import {paintedActor,paintActor,drawHeight} from './dist/animation.js';
import {art,paintArtIcon} from './dist/atlas.js';
import {patrolCut,patrolGallery} from './dist/patrol.js';
import {nameOf} from './dist/map.js';

art.patrol=await loadImage('dist/art/patrol.webp');
art.sentinel=await loadImage('dist/art/sentinel.webp');
Object.assign(art,{forge:true,realm:true,ready:true,paintedUnits:true});
const cv=createCanvas(170,174),c=cv.getContext('2d'),book=createCanvas(1000,540);
c.translate(85,124);c.scale(2.2,2.2);
let count=0;
function check(u,n){
 const [x,y,w,h]=patrolCut(u,n);
 assert(x>=0&&y>=0&&w>0&&h>0&&x+w<=art.patrol.width&&y+h<=art.patrol.height);
 c.clearRect(-39,-57,78,80);
 assert(paintActor(c,u,0,n));count++;
 const data=cv.data();
 let solid=0;
 for(let i=3;i<data.length;i+=4)if(data[i]>190)solid++;
 assert(solid>590);
 return Buffer.from(data)
}
for(const [i,type] of ['worker','guard','ranger','worker','raider','spear'].entries()){
 const u={type,orc:i>=3,heading:1};
 assert(paintedActor(u));assert(drawHeight(u)>=32);
 const directions=new Set();
 for(let h=0;h<8;h++){
  u.heading=h;
  const poses=Array.from({length:28},(_,n)=>check(u,n));
  directions.add(poses[0].toString('base64'));
  for(const n of [1,3,14,15,20,27])assert(!poses[0].equals(poses[n]));
  if(type==='worker'){
   for(const resource of [{type:'gold'},{type:'wood'}]){
    for(let n=0;n<9;n++)check({...u,carry:12,carryType:resource.type},n);
    for(let n=8;n<20;n++)check({...u,order:'gather',resource},n);
   }
   for(let n=8;n<20;n++)check({...u,order:'build'},n);
   const wood=check({...u,order:'gather',resource:{type:'wood'}},15);
   assert(!poses[15].equals(wood));
   assert(!check({...u,order:'build'},15).equals(wood))
  }
 }
 assert.equal(directions.size,8);
 const icon=createCanvas(144,144);icon.classList={add(){}};
 assert(paintArtIcon(icon,type,u.orc));
 for(let n=0;n<3;n++)patrolGallery(book.getContext('2d'),art,u,3150,n,nameOf(u))
}
assert(paintedActor({type:'hero'}));
const source=readFileSync('dist/app.js','utf8');
const ui={},prefs=new Map();
const context={art,styleMode(mode){art.estate=mode==='estate'},view:{},game:null,drawIcon(){},MoonGate:{ready:true,beginFrame(){}},
 $:k=>ui[k]??={setAttribute(){},firstChild:{}},
 document:{body:{classList:{toggle(){}}},querySelector:()=>({style:{setProperty(){}}}),querySelectorAll:()=>[]},
 localStorage:{setItem:(k,v)=>prefs.set(k,v)},selectionKey:null,queueKey:null,commandKey:null};
art.ironpass={src:''};
runInNewContext(source.slice(source.indexOf('function uniform(mode,'),source.indexOf('function initRanks()')),context);
context.uniform('realm');assert(!paintedActor({type:'guard'}));
context.uniform('company');context.styleMode('estate');assert(paintedActor({type:'guard'}));
context.toggleEdition();assert(paintedActor({type:'guard'}));assert(art.estate&&art.regalia&&!art.company);assert.equal(ui.turnMode.value,'regalia');
context.toggleEdition();assert(paintedActor({type:'ranger'}));assert(art.regalia&&art.estate);assert.equal(prefs.get('frontier.view.24.4'),'company');
console.log(count+' painted renders, six units, eight headings, actions, portraits, cargo and edition switching passed');
