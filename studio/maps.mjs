import {frontier} from '../dist/worlds.js';
import {createCanvas} from '@napi-rs/canvas';
import {mkdirSync,readFileSync as read,writeFileSync as write} from 'node:fs';
import assert from 'node:assert/strict';
const w=104,h=68,output={},reset=process.argv.includes('--reset');
if(reset){
 mkdirSync('maps',{recursive:true});
 const cv=createCanvas(192,32),c=cv.getContext('2d');
 for(const [i,color] of ['#689443','#be975d','#2a749e','#9a693c','#646974','#1b522d'].entries()){
  c.fillStyle=color;c.fillRect(i*32,0,32,32);c.strokeStyle='#17171330';c.strokeRect(i*32,0,32,32);
  if(i>3){
   c.fillStyle=i===4?'#afb9c1':'#80b740';c.beginPath();c.moveTo(i*32+16,4);c.lineTo(i*32+29,25);c.lineTo(i*32+3,25);c.fill()
  }
 }
 write('maps/tiles.png',cv.toBuffer('image/png'))
}
for(const board of ['valley','frost','delta']){
 const file='maps/'+board+'.tmj',region=frontier(board,false);
 const ground=Array.from(region.tiles.join(''),k=>({'.':2,'~':3,'=':4})[k]||1);
 const blockers=Array.from(region.tiles.join(''),k=>k==='#'?5:0);
 for(const o of region.objects)if(o.type==='wood')blockers[Math.floor(o.x)+Math.floor(o.y)*w]=6;
 const layer=(id,name,data,locked)=>({id,name,width:w,height:h,opacity:1,visible:true,x:0,y:0,type:'tilelayer',locked,data});
 if(reset)write(file,JSON.stringify({type:'map',version:'1.10',orientation:'orthogonal',infinite:false,renderorder:'right-down',compressionlevel:-1,
   width:w,height:h,tilewidth:32,tileheight:32,nextlayerid:3,nextobjectid:1,
   layers:[layer(1,'Terrain',ground,true),layer(2,'Obstacles',blockers,false)],
   tilesets:[{firstgid:1,name:'Kingdom',image:'tiles.png',imagewidth:192,imageheight:32,tilewidth:32,tileheight:32,tilecount:6,columns:6,margin:0,spacing:0,
   tiles:['grass','road','water','bridge','rock','forest'].map((type,id)=>({id,type}))}]}));
 const data=JSON.parse(read(file,'utf8')),layers=data.layers;
 assert(data.width===w&&data.height===h&&data.tilewidth===32&&data.tileheight===32&&!data.infinite,'Use a finite 104x68 map with 32px tiles');
 assert.equal(data.tilesets.length,1);assert.equal(data.tilesets[0].firstgid,1);assert.equal(data.tilesets[0].image,'tiles.png');
 assert.equal(layers.length,2);
 for(const l of layers)assert(Array.isArray(l.data)&&l.data.length===w*h&&!l.x&&!l.y&&l.width===w&&l.height===h,'Use JSON tile arrays (CSV in Tiled), no layer shifts');
 assert.deepEqual(layers.find(l=>l.name==='Terrain').data,ground,'Keep the river and road layer locked');
 const changes=layers.find(l=>l.name==='Obstacles').data;
 for(const [i,id] of changes.entries()){
  const x=i%w,y=Math.floor(i/w);
  assert([0,5,6].includes(id),'Obstacles accepts only rocks and trees');
  if(!id||id===blockers[i])continue;
  assert(ground[i]===1&&!(x>=14&&x<90&&y>=28&&y<=41),'Reserved travel or spawn tile '+x+','+y);
  assert(!region.objects.some(o=>o.type==='gold'&&Math.abs(o.x-x-.5)<1&&Math.abs(o.y-y-.5)<1),'Gold mine at '+x+','+y)
 }
 output[board]=data;
 console.log(board,changes.filter(t=>t===5).length,'rocks,',changes.filter(t=>t===6).length,'trees')
}
write('dist/tiled.js','// Generated from maps/*.tmj by studio/maps.mjs\nexport const sheets='+JSON.stringify(output)+';\n');
