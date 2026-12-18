import {createCanvas} from '@napi-rs/canvas';
import {Game} from './dist/engine.js';
import assert from 'node:assert/strict';
import './dist/realm.min.js';
globalThis.document={createElement:()=>createCanvas(1,1)};
await MoonGate.init();
const g=new Game('normal');
const guard=g.addUnit(0,'guard',8,9),foe=g.addUnit(1,'raider',8,10);
guard.order='hold';g.fog[0].fill(2);
g.impact(foe,guard,10,'slash');
assert(g.effects.some(e=>e.braced));g.impact(foe,guard,999,'slash');
const fallen=g.effects.find(e=>e.kind==='fall');
assert.equal(fallen.figure.type,'guard');
const cv=createCanvas(300,300),c=cv.getContext('2d');c.translate(150,174);
function pose(fall){
 c.clearRect(-150,-174,300,300);
 assert(MoonGate.draw(c,fallen.figure,20,96,{axis:fallen.axis,fall,quality:144,pose:[20,0,.22]}));
 return cv.toBuffer('image/png')
}
assert.notDeepEqual(pose(0),pose(1.43));assert.deepEqual(pose(0),pose(0));
console.log('Brace and directional knockout passed')
