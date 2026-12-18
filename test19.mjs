import assert from 'node:assert/strict';
import {createCanvas} from '@napi-rs/canvas';
import {createHash} from 'node:crypto';
import './dist/realm.min.js';
globalThis.document={createElement:()=>createCanvas(1,1)};
await MoonGate.init();
const hash=c=>createHash('sha256').update(c.data()).digest('hex');
const actor=()=>{
 const c=createCanvas(220,220),ctx=c.getContext('2d');
 ctx.translate(110,154);
 MoonGate.draw(ctx,{type:'guard'},0,110,{yaw:.6,pitch:39,pose:[1,2,.3]});
 return hash(c)
};
const before=actor();
for(const kind of [0,1,2,3,4]){
 const view=(yaw,pitch,fall=0)=>MoonGate.treeView(kind===4?2:kind,1,kind===4,yaw,pitch,fall);
 const standing=view(0,48),id=hash(standing);
 assert.equal(standing,view(0,48));
 assert.notEqual(id,hash(view(1.1,48)));
 assert.notEqual(id,hash(view(0,35)));
 for(const a of [-1.56,-.9,0,.9,1.56]){
  const img=view(0,48,a),p=img.data(),w=img.width;
  let count=0;
  for(let i=0;i<w*w;i++)if(p[i*4+3]>96){
   const x=i%w,y=Math.floor(i/w);
   assert(x>0&&x<w-1&&y>0&&y<w-1,'clipped trunk or crown');
   count++
  }
  assert(count>700);
 }
}
assert.equal(before,actor(),'tree rendering affected character rig');
console.log('Tree rotation, projection, fall, cache and character isolation passed.');
