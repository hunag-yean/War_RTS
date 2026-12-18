import {createCanvas} from '@napi-rs/canvas';
import {BUILD} from './dist/map.js';
import {art,structureArt} from './dist/atlas.js';
import assert from 'node:assert/strict';
import {writeFileSync} from 'node:fs';
import './dist/realm.min.js';
globalThis.document={createElement:()=>createCanvas(1,1)};
await MoonGate.init();art.keep3D=true;
const cv=createCanvas(1120,640),c=cv.getContext('2d');c.fillStyle='#414536';c.fillRect(0,0,1120,640);
for(const orc of [false,true]){
 let i=0;
 for(const type of ['age2','age3',...Object.keys(BUILD)]){
  const [img,rect]=structureArt({type,orc,progress:1});
  const [x,y,w,h]=rect;
  assert(w>30&&h>30&&x>0&&y>0&&x+w<img.width&&y+h<img.height,type+' '+rect);
  const s=Math.min(132/w,145/h);
  c.drawImage(img,...rect,70+i%8*140-s*w/2,(orc?320:0)+Math.floor(i/8)*160+151-s*h,s*w,s*h);
  i++
 }
}
for(const f of [0,.4,.8,1])assert(structureArt({type:'barracks',progress:f})[1][3]>15);
if(process.argv[2])writeFileSync(process.argv[2],cv.toBuffer('image/jpeg',94));
console.log('Buildings and construction stages passed')
