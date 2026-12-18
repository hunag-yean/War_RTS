import {W,H,T,noise} from './map.js';
export const R=(c,x,y,w,h,col)=>{c.fillStyle=col;c.fillRect(Math.round(x),Math.round(y),Math.round(w),Math.round(h))};
export function path(c,p,col,w=0){
 c.beginPath();for(let i=0;i<p.length;i+=2)c[i?'lineTo':'moveTo'](Math.round(p[i]),Math.round(p[i+1]));
 if(!w){c.closePath();c.fillStyle=col;c.fill()}else{c.strokeStyle=col;c.lineWidth=w;c.stroke()}
}
export function oval(c,x,y,rx,ry,col,w=0){
 c.beginPath();c.ellipse(x,y,rx,ry,0,0,Math.PI*2);
 if(w){c.strokeStyle=col;c.lineWidth=w;c.stroke()}else{c.fillStyle=col;c.fill()}
}
export function block(c,x,y,w,h,col,d=2){
 R(c,x+d,y,w-2*d,h,col);R(c,x,y+d,w,h-2*d,col);
}
export function at(c,x,y,fn){c.save();c.translate(Math.round(x),Math.round(y));fn();c.restore()}
export const ink='#202131',dark='#1d3236',timber='#723e25',oak='#b16b36',wood='#d99751',stone='#a9b1ad',white='#fff1c3';
export const BLUE=['#173574','#1e5ad9','#3896ff','#86d3ff'],RED=['#761e2a','#c63229','#ff5a36','#ffb455'];
export const team=o=>o.team?RED:BLUE;
export function terrain(g){
 const {W,H}=g;
 const cv=document.createElement('canvas');cv.width=W*T;cv.height=H*T;
 const c=cv.getContext('2d');c.imageSmoothingEnabled=false;
 const grass=['#6ca843','#72ac45','#68a344','#6ba741','#72ab47','#78b148'];
 for(let j=0;j<H;j++)for(let i=0;i<W;i++){
  const x=i*T,y=j*T,t=g.map[j][i],n=noise(i,j),water=t==='water'||t==='bridge';
  R(c,x,y,T,T,water?'#1676a5':grass[Math.floor(n*grass.length)]);
  if(water){
   for(let k=0;k<18;k++)R(c,x+noise(i,j,k)*22,y+noise(j,i,k+2)*30,3+noise(j,i,k)*7,2,k%4?'#2188b6':'#4aa7c6');
   for(let [dx,dy] of [[1,0],[-1,0],[0,1],[0,-1]]){
    if(['water','bridge'].includes(g.map[j+dy]?.[i+dx]))continue;
    for(let k=0;k<T;k+=4){
     const d=3+Math.floor(noise(i+k,j,43)*3)*2;
     for(let [off,shade] of [[9,'#279cab'],[5,'#4ab6bd'],[2,'#96d3bb'],[0,'#3b5741'],[-2,'#b29054'],[-4,'#87ae46']]){
      let w=Math.max(0,d+off);if(w)R(c,x+(dx===1?T-w:dx?0:k),y+(dy===1?T-w:dy?0:k),dx?w:4,dy?w:4,shade);
     }
    }
   }
  }else{
   for(let k=0;k<11;k++){
    const a=x+Math.floor(noise(i,j,k+4)*28),b=y+Math.floor(noise(j,i,k+10)*29);
    R(c,a,b,2+(k%3),2,k%2?'#578e3975':'#97c75197');
    if(k===3&&n>.47){R(c,a-2,b-2,2,3,'#527e34');R(c,a+1,b-4,2,4,'#95bf42')}
   }
   if(n>.936)for(let k=0;k<4;k++){
    const a=x+5+Math.floor(noise(i,j,k+3)*23),b=y+4+Math.floor(noise(j,i,k)*22);
    R(c,a,b,2,4,'#478035');R(c,a-1,b,3,2,k===1?'#f9aa43':n>.965?'#ffea83':'#fff4d7');
   }
   if(n<.05){block(c,x+8,y+15,9,6,'#4f713c');R(c,x+10,y+15,5,2,'#b3b582');R(c,x+20,y+19,3,2,'#4f713c')}
  }
  if(t==='road'||t==='grass'){
   const near=(a,b)=>g.map[b]?.[a]==='road';
   for(let v=0;v<T;v+=4)for(let u=0;u<T;u+=4){
    const dx=u<16?-1:1,dy=v<16?-1:1,rx=Math.min(u,28-u),ry=Math.min(v,28-v);
    const n=noise(i*8+u/4,j*8+v/4,46);
    let edge=t==='road'?Math.min(near(i+dx,j)?99:rx,near(i,j+dy)?99:ry)
     :-4-Math.min(near(i+dx,j)?rx:99,near(i,j+dy)?ry:99);
    if(t==='road'&&!near(i+dx,j)&&!near(i,j+dy))edge-=(12-rx)*(12-ry)/10;
    edge+=n*12-5;if(edge<-1.4)continue;
    R(c,x+u,y+v,4,4,edge<1?'#96a049':edge<3?'#b49c54':n>.81?'#d6b06b':n<.1?'#bd9050':'#cfa560');
    if(n>.938)R(c,x+u,y+v,3,2,'#a57942');
   }
  }
  if(t==='rock'){rock(c,x+16,y+16,22+Math.floor(n*11));if(n>.5)rock(c,x+5,y+23,11)}
  if(t==='bridge'){
   R(c,x,y,32,32,'#493627');
   for(let z=0;z<32;z+=8){R(c,x+z,y+2,7,28,oak);R(c,x+z+1,y+2,5,25,wood);R(c,x+z+3,y+4,2,14,'#c38343')}
   for(let z of [0,27]){R(c,x,y+z,32,4,timber);R(c,x,y+z,32,2,'#e2a756');R(c,x+3,y+z-3,5,8,dark);R(c,x+4,y+z-3,4,4,wood)}
  }
  R(c,x,y,T,1,'#18392030');R(c,x,y,1,T,'#18392030');
 }
 return cv;
}
export function rock(c,x,y,w){
 block(c,x-w*.5,y-w*.33,w,w*.75,'#36463b',4);
 block(c,x-w*.46,y-w*.39,w*.86,w*.68,'#657071',4);
 block(c,x-w*.44,y-w*.4,w*.72,w*.47,'#979e93',4);
 R(c,x-w*.31,y-w*.4,w*.43,3,'#d0c9a8');R(c,x+w*.2,y-w*.2,2,w*.25,'#525d60');
}
export function tree(c,o){
 const n=noise(o.gx,o.gy,70),x=o.x*T+(n-.5)*7,y=o.y*T+6*noise(o.gy,o.gx,12);
 at(c,x,y,()=>{
  oval(c,2,9,17,8,'#223d297a');R(c,-5,-2,10,15,'#3c3920');R(c,-3,0,5,12,timber);R(c,-3,5,2,6,wood);
  const [a,b,d,e,f]=n<.35?['#113f35','#195734','#217641','#3b9939','#78ba3a']:n<.78?['#1f4529','#286128','#358431','#63a72e','#a3cd3d']:['#244528','#366129','#5a8d2d','#87b634','#c1d749'];
  if(n<.28){
   for(let i=0;i<3;i++){
    let w=16-i*3,h=8-i*9;
    path(c,[-w,h-2,0,h-22,w,h-2,w-5,h-1,w-3,h+3,0,h-1,-w+4,h+2],a);
    path(c,[-w+1,h-4,0,h-21,w-2,h-4,0,h-7],d);
    path(c,[-w+3,h-6,0,h-21,0,h-11,4,h-8,-2,h-10],e);R(c,-2,h-18,3,4,f);
   }
  }else{
   block(c,-17,-15,35,24,a,6);block(c,-12,-23,25,29,a,5);block(c,-15,-15,30,19,b,4);block(c,-12,-22,23,20,d,4);
   block(c,-16,-11,12,12,d,3);block(c,-4,-11,16,12,d,3);block(c,-10,-20,17,13,e,3);
   block(c,-14,-12,10,7,e,2);block(c,3,-14,10,7,e,2);R(c,-9,-18,6,3,f);R(c,-5,-20,7,2,f);
   R(c,-13,-11,4,2,f);R(c,1,-8,6,3,e);R(c,-6,-5,5,3,b);R(c,7,1,4,3,a);
  }
 });
}
export function mine(c,o){
 at(c,o.x*T,o.y*T,()=>{
  oval(c,0,18,35,12,'#30442a92');rock(c,0,0,64);rock(c,-17,6,32);rock(c,16,5,34);
  block(c,-15,-8,30,30,'#35241e',5);R(c,-11,-3,22,25,'#151720');
  for(let x of [-16,11]){R(c,x,-6,6,31,timber);R(c,x+1,-3,3,27,wood);R(c,x-1,11,8,3,dark)}
  R(c,-20,-10,40,9,timber);R(c,-19,-9,38,5,wood);R(c,-17,-9,31,2,'#ffcb78');
  for(let x of [-8,6])R(c,x,17,3,13,stone);R(c,-10,21,20,3,timber);R(c,-12,27,24,3,timber);
  for(let [x,y] of [[-23,7],[-17,-17],[-8,-21],[-1,-16],[15,-20],[10,-15],[21,5],[16,12],[24,14],[-25,15]]){
   block(c,x-5,y-4,11,9,'#7d4c24');block(c,x-4,y-4,9,7,'#e79c1b');R(c,x-3,y-4,6,4,'#ffdb35');R(c,x-3,y-4,3,2,'#fff1ad')
  }
 });
}
function wall(c,x,y,w,h){
 R(c,x,y,w,h,ink);R(c,x+1,y+2,w-3,h-4,'#717883');R(c,x+2,y+2,w-7,h-7,stone);
 for(let r=0;r<h-6;r+=6){
  R(c,x+2,y+3+r,w-6,1,'#858f92');
  for(let j=6+(r%12?4:0);j<w-4;j+=10)R(c,x+j,y+3+r,1,5,'#848883');
 }
 R(c,x+2,y+2,w-6,2,'#e1dbbe');
}
function roof(c,x,y,w,h,a){
 path(c,[x-3,y+3,x+w/2,y-h-2,x+w+3,y+3,x+w+3,y+6,x-3,y+6],ink);
 path(c,[x-2,y+2,x+w/2,y-h,x+w+2,y+2],a[1]);path(c,[x+w/2,y-h,x+w+2,y+2,x+w/2,y+2],a[0]);
 for(let i=1;i<=4;i++){const k=i/4;R(c,x+(1-k)*w/2,y-h+h*k,w*k*.54,2,a[2]);R(c,x+(1-k)*w/2,y-h+h*k,3,2,a[3])}
 R(c,x-1,y+2,w+2,2,a[0]);
}
export function banner(c,x,y,a,t){
 R(c,x-1,y-15,2,18,timber);R(c,x-1,y-17,3,3,'#ffd959');
 let wave=Math.sin(t*4)*2;
 path(c,[x+1,y-14,x+11,y-14+wave,x+19,y-12,x+13,y-9,x+18,y-5,x+8,y-7+wave,x+1,y-6],a[1]);
 R(c,x+2,y-14,8,2,a[2]);R(c,x+4,y-12,3,4,white);
}
function turret(c,x,y,w,h,a){
 wall(c,x,y,w,h);R(c,x-1,y+3,w+2,4,ink);R(c,x,y+3,w,2,stone);
 R(c,x+Math.floor(w*.36),y+10,5,10,ink);R(c,x+Math.floor(w*.36),y+10,2,7,'#485873');
 R(c,x+2,y+h-10,w-4,5,a[0]);R(c,x+2,y+h-10,w-6,3,a[2]);roof(c,x-1,y,w+2,w*.82,a);
}
function door(c,x,y,w,h){
 block(c,x-3,y-3,w+6,h+4,dark,4);block(c,x,y,w,h,'#3a2723',3);
 for(let n=2;n<w-1;n+=4)R(c,x+n,y+4,3,h-4,n<w/2?oak:timber);
 for(let n of [6,h-6])R(c,x,y+n,w,2,ink);
 R(c,x+w/2-1,y+3,2,h-3,ink);R(c,x+w/2-3,y+h*.48,6,2,wood);
}
export function sparkFire(c,b,t){
 for(let j=0;j<2;j++){
  const x=(.26+j*.49)*b.w*T,y=b.h*T*(j?.63:.32);
  for(let k=0;k<6;k++){
   const f=(t*.65+k/6+j*.32)%1;
   c.globalAlpha=.83-f*.72;
   block(c,x+f*10+Math.sin(t*3+f*6)*3-5,y-f*48-9,7+f*10,8+f*10,'#131622',3);
  }
  c.globalAlpha=1;
  for(let k=0;k<5;k++){
   const h=8+6*Math.sin(t*14+k*18+j);
   R(c,x-7+k*3,y-h,4,h+4,'#ff5624');R(c,x-6+k*3,y-h*.6,3,h*.7+2,'#ffcc35');R(c,x+Math.sin(k*45+t)*9,y-((t*29+k*9)%31),2,3,'#ffdb60');
  }
 }
}
export function bar(c,x,y,w,p,enemy=false){
 R(c,x-1,y-1,w+2,6,'#101926');R(c,x,y,w,4,'#522936');R(c,x,y,w*p,4,enemy?'#ff543c':'#4ee85e');R(c,x,y,w*p,1,enemy?'#ffb394':'#baff99');
}
export function building(c,b,sel,t){
 const a=team(b),w=b.w*T,h=b.h*T;
 at(c,b.gx*T,b.gy*T,()=>{
  block(c,2,h-14,w,16,'#23351c88',4);block(c,2,4,w-4,h-4,'#786b3d',4);
  if(b.progress<1){
   block(c,3,5,w-6,h-8,'#ae8951',4);
   for(let i=5;i<w;i+=14){R(c,i,3,5,h-6,timber);R(c,i,2,2,h-6,wood)}
   for(let i=5;i<h;i+=16){R(c,2,i,w-4,5,timber);R(c,2,i,w-4,2,wood)}bar(c,5,h-6,w-10,b.progress);
  }else if(b.type==='hall'){
   wall(c,6,26,84,66);wall(c,24,7,48,50);roof(c,21,8,54,19,a);
   banner(c,48,-9,a,t);turret(c,5,21,20,47,a);turret(c,71,21,20,47,a);
   for(let j=0;j<3;j++){R(c,32+j*13,20,6,13,ink);R(c,33+j*13,21,3,10,'#ffc75c')}
   wall(c,16,44,64,45);roof(c,22,44,52,10,a);
   for(let x of [3,69])turret(c,x,45,24,48,a);
   door(c,36,60,24,30);R(c,32,90,32,3,stone);R(c,30,94,36,2,'#c7c1ac');
   for(let x of [27,61]){R(c,x,53,8,18,a[1]);R(c,x+3,56,2,9,white);R(c,x+1,58,6,2,white)}
  }else if(b.type==='barracks'||b.type==='forge'){
   wall(c,5,18,w-10,h-20);roof(c,3,17,w-6,20,a);door(c,w/2-9,37,18,24);
   for(let x of [9,w-23]){R(c,x,30,13,13,dark);R(c,x+1,32,10,8,b.type==='forge'?'#ff9b36':a[1]);R(c,x+6,30,2,13,timber)}
   for(let x of [5,w-10]){R(c,x,24,5,36,timber);R(c,x,24,2,35,wood)}
   if(b.type==='forge'){wall(c,41,-3,12,18);R(c,39,-5,16,5,ink)}else banner(c,72,9,a,t);
  }else if(b.type==='tower'){turret(c,12,6,40,55,a);banner(c,32,-24,a,t)}
  else{
   R(c,2,3,w-4,h-6,'#855428');
   for(let i=4;i<w-4;i+=6)for(let j=7;j<h-4;j+=8){
    R(c,i,j,3,6,'#d18626');R(c,i,j,4,2,'#ffd152');R(c,i,j-2,2,3,'#ffeb82');
   }
   for(let j of [3,56]){R(c,1,j,62,4,timber);R(c,1,j,62,2,wood);for(let x=1;x<64;x+=15)R(c,x,j-3,4,8,oak)}
   wall(c,5,9,31,27);roof(c,4,9,31,14,a);door(c,14,20,11,15);
  }
  if(b.progress>=1&&b.hp<b.maxHp*.5)sparkFire(c,b,t);
  if(b.flash>0)R(c,3,6,w-6,h-9,'#ffdf9960');
  if(sel){c.strokeStyle='#60ff53';c.lineWidth=2;c.strokeRect(1,1,w-2,h-2)}
  if(sel||b.hp<b.maxHp*.995)bar(c,4,-12,w-8,b.hp/b.maxHp,b.team);
  if(b.queue.length)bar(c,4,h-3,w-8,1-b.queue[0].left/b.queue[0].total);
 });
}
