import {createCanvas} from '@napi-rs/canvas';
import {current,margins} from './dist/valley.js';
import {Game} from './dist/engine.js';
import assert from 'node:assert/strict';
import './dist/realm.min.js';
globalThis.document={createElement:()=>createCanvas(1,1)};
await MoonGate.init();
const plate=MoonGate.treeView(0,1,false,0);
assert.notDeepEqual(plate.data(),MoonGate.treeView(0,1,false,0,48,0,1).data());
for(const board of ['valley','delta','frost']){
 const g=new Game('normal',undefined,undefined,false,true,board),v={x:0,y:0,width:g.W,height:g.H};
 const cv=createCanvas(52*32,34*32),c=cv.getContext('2d');
 const tiles=JSON.stringify(g.map);
 current(c,g,1,v,[{plate,x:25*32,y:400,h:58}],[]);
 assert(cv.data().some((b,i)=>i%4===3&&b));
 margins(c,g);assert.equal(tiles,JSON.stringify(g.map))
}
console.log('River, vegetation and wind checks passed')
