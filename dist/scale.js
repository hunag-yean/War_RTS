import {art,structureArt} from './atlas.js';
import {widthOf} from './field.js';
import {paintActor} from './animation.js';
import {shade} from './atmosphere.js';
// One camera scale for every subject, including the bases and the infantry.
export function lineup(c,orc){
 const w=672,h=208;
 c.save();c.scale(c.canvas.width/w,c.canvas.height/h);
 c.imageSmoothingEnabled=true;c.imageSmoothingQuality='high';
 if(art.forge)c.drawImage(art.stoneford,32,128,471,270,0,0,w,h);else c.drawImage(art.widevalley,14*36,28*36,w*36/32,h*36/32,0,0,w,h);
 const gradient=c.createLinearGradient(0,0,0,h);
 gradient.addColorStop(0,'#080f1dc9');gradient.addColorStop(.56,'#16160810');gradient.addColorStop(1,'#0a120eb0');
 c.fillStyle=gradient;c.fillRect(0,0,w,h);
 for(const [x,type] of [[103,'hall'],[255,'barracks'],[352,'tower'],[438,'farm']]){
  const o={type,age:3,orc,w:type==='hall'?5:2},[img,rect]=structureArt(o,true,true);
  const size=widthOf(o),height=size*rect[3]/rect[2];
  shade(c,x+4,168,size*.66,size*.21,.92);
  c.drawImage(img,...rect,x-size/2,189-height,size,height)
 }
 for(const [x,type] of [[503,'worker'],[551,orc?'raider':'guard'],[619,orc?'cyclops':'rider']]){
  c.save();c.translate(x,180);shade(c,1,-3,x>600?31:16,x>600?12:8,.9);
  paintActor(c,{type,heading:3,orc},0);c.restore()
 }
 c.restore()
}
