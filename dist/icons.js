import {paintArtIcon} from "./atlas.js";
// Original low-resolution command symbols. Draw once at native scale.
export function icon(cv,type,enemy=false){
 if(paintArtIcon(cv,type,enemy))return;
 cv.width=cv.height=24;
 const c=cv.getContext('2d'),D='#171729',G='#f6bd41',L='#ffeb92',B='#9b5425',R='#e24034',S='#b6cbd9',H='#f2faf6',A='#53637c',W='#955027',M='#d58946',P=enemy?'#e14934':'#2982ea',N=enemy?'#762429':'#193d94',F=enemy?'#9dcb66':'#f8b470';
 const r=(x,y,w,h,col)=>{c.fillStyle=col;c.fillRect(x,y,w,h)};
 function line(x,y,X,Y,col,size=1){let n=Math.max(Math.abs(x-X),Math.abs(y-Y),1);for(let i=0;i<=n;i++)r(Math.round(x+(X-x)*i/n),Math.round(y+(Y-y)*i/n),size,size,col)}
 function poly(pts,col){
  for(let y=0;y<24;y++){let cuts=[];
   for(let i=0;i<pts.length;i+=2){let j=(i+2)%pts.length,x=pts[i],Y=pts[i+1],X=pts[j],z=pts[j+1];if((Y>y)!==(z>y))cuts.push(x+(X-x)*(y-Y)/(z-Y))}
   cuts.sort((a,b)=>a-b);for(let i=0;i<cuts.length;i+=2)r(Math.round(cuts[i]),y,Math.round(cuts[i+1])-Math.round(cuts[i]),1,col)
  }
 }
 const shield=(x,y,s=1)=>{let pts=[1,3,10,0,19,3,18,12,15,17,10,21,5,17,2,12];let draw=(sc,col)=>poly(pts.map((n,i)=>(i%2?y:x)+Math.round(((n-10)*sc+10)*s)),col);
 draw(1,D);draw(.93,G);draw(.77,B);draw(.66,P);poly([x+10*s,y+4*s,x+16*s,y+6*s,x+15*s,y+12*s,x+10*s,y+17*s],N)};
 function coin(x,y){r(x+1,y,7,6,D);r(x,y+1,9,4,D);r(x+1,y+1,7,4,B);r(x+1,y+1,6,3,G);r(x+2,y,5,2,L);r(x+3,y+1,3,1,'#e08b26');r(x+2,y,2,1,H)}
 function log(x,y){line(x,y,x+8,y-5,D,7);line(x+1,y,x+8,y-5,W,6);line(x+1,y,x+8,y-5,M,3);line(x+2,y,x+8,y-4,'#ffc670');r(x,y,6,6,B);r(x,y+1,6,4,'#e7a961');r(x+1,y,4,6,'#dfa057');r(x+2,y+2,2,2,B);r(x+1,y+1,3,1,L)}
 function hammer(){line(5,18,14,8,D,4);line(5,18,15,8,M,2);line(6,19,15,9,W);poly([6,5,12,1,21,10,17,15],D);poly([7,5,12,2,20,10,17,13],A);line(9,5,16,12,S,2);line(11,3,18,10,H);line(6,18,7,19,G)}
 function person(x,y,color){r(x+1,y+7,10,6,D);r(x+2,y+6,8,6,color);r(x+3,y+4,6,4,W);r(x+2,y,8,6,D);r(x+3,y+1,6,5,F);r(x+3,y,6,2,M);r(x+3,y+1,4,1,L);r(x+3,y+3,1,2,B);r(x+7,y+3,1,1,D);r(x+3,y+7,4,2,H)}
 function flag(col){r(5,3,3,19,D);r(6,3,1,18,G);r(5,2,3,3,L);poly([8,4,14,3,22,6,19,10,22,15,15,13,8,14],N);poly([8,4,14,3,21,6,17,8,21,13,14,11,8,13],col);r(9,5,2,7,'#ffffff48');r(12,7,4,1,L);r(13,6,1,4,L)}
 switch(type){
 case 'crest':case 'hold':
  shield(2,2);line(5,7,11,5,L);line(12,5,19,7,G);
  poly([6,9,10,11,12,7,14,11,18,9,16,15,8,15],G);r(8,14,8,1,L);r(11,10,2,3,L);r(9,16,6,1,B);break;
 case 'gold':for(let i=0;i<3;i++){coin(8,11-i*3);coin(2,15-i*2)}coin(13,14);coin(10,16);r(18,4,1,6,L);r(16,6,5,1,H);break;
 case 'wood':log(1,13);log(8,15);log(4,8);break;
 case 'people':person(1,6,M);person(12,5,'#6eaa55');person(6,9,P);break;
 case 'clock':case 'idle':
  r(5,2,14,2,G);r(5,20,14,2,G);r(6,4,2,16,W);r(16,4,2,16,W);
  poly([8,4,16,4,16,8,13,12,16,16,16,20,8,20,8,16,11,12,8,8],S);
  poly([8,7,16,7,12,12],G);poly([8,19,12,15,16,19],G);r(11,12,1,4,L);break;
 case 'pause':r(5,4,5,16,'#ffe5ae');r(14,4,5,16,'#ffe5ae');break;
 case 'play':poly([6,3,21,12,6,21],L);break;
 case 'sound':case 'mute':
  poly([2,9,6,9,12,4,12,20,6,15,2,15],'#ffe3a4');
  if(type==='sound'){r(15,9,2,6,G);r(19,7,2,10,G);r(18,5,2,3,G);r(18,16,2,3,G)}
  else{line(15,9,21,15,R,2);line(21,9,15,15,R,2)}break;
 case 'gear':
  for(let i=0;i<8;i++){const a=i*Math.PI/4;r(10+Math.round(8*Math.cos(a)),10+Math.round(8*Math.sin(a)),4,4,'#efcf90')}
  for(let y=0;y<24;y++)for(let x=0;x<24;x++){let d=Math.hypot(x-11.5,y-11.5);if(d<=7.5&&d>3.3)r(x,y,1,1,'#efcf90')}break;
 case 'flag':case 'redflag':flag(type==='flag'?P:R);break;
 case 'move':
  poly([2,18,11,9,7,5,21,3,20,18,16,14,7,23],D);poly([3,18,13,9,9,6,20,4,19,16,16,12,7,21],'#4bb744');line(4,18,14,8,'#bff782',2);line(10,6,19,5,'#deffae');line(19,5,18,15,'#72d74d');break;
 case 'attack':case 'guard':case 'raider':
  for(let k=0;k<(type==='attack'?2:1);k++){
   if(k){c.translate(24,0);c.scale(-1,1)}
   line(3,18,15,6,D,4);line(4,18,11,11,M,2);
   poly([6,13,17,2,22,1,21,7,11,18],D);poly([7,13,17,3,21,2,20,6,10,17],S);line(8,13,18,3,H);line(11,15,20,6,A);line(5,12,11,18,B,3);line(5,12,11,18,L,2);r(3,18,3,3,G)}
  if(type!=='attack')shield(9,8,.72);break;
 case 'stop':
  for(let i=0;i<4;i++)r(4+i*4,7-Math.min(i,2)*2+(i===3?4:0),3,10,F);
  r(5,10,14,7,'#e7995e');r(6,12,11,6,F);line(3,11,7,16,F,3);r(8,17,9,3,M);r(7,19,11,3,P);r(9,12,6,2,L);break;
 case 'gather':
  line(4,18,14,7,W,4);line(4,18,15,7,M,2);poly([4,5,12,3,18,6,21,12,21,17,17,11,12,7],D);poly([4,5,12,3,18,6,21,12,21,15,17,10,12,6],S);line(6,4,12,3,H);line(16,6,19,9,H);coin(13,16);break;
 case 'build':case 'forge':hammer();break;
 case 'return':case 'back':
  poly([1,9,10,2,10,7,17,7,22,11,22,18,16,21,12,21,17,17,17,13,10,13,10,17],G);line(3,9,9,4,L,2);r(10,7,7,2,L);if(type==='return')coin(5,16);break;
 case 'army':person(0,6,P);person(12,6,P);shield(5,6,.75);break;
 case 'rally':flag(P);break;
 case 'worker':case 'workerIdle':case 'portrait':{
  r(0,0,24,24,'#172948');for(let j=0;j<20;j++)for(let i=0;i<24;i++)if((13-i)**2+(j-11)**2<121)r(i,j,1,1,j<11?'#426392':'#2a4a78');
  poly([1,24,2,20,8,16,16,16,22,20,24,24],N);r(5,18,14,6,P);r(7,17,10,4,'#ece0be');r(9,15,6,5,W);
  r(6,8,13,8,W);r(8,8,11,8,M);r(10,9,8,8,F);r(7,11,3,3,F);r(16,12,4,2,'#ffd397');r(10,10,4,1,W);r(16,10,3,1,W);r(12,11,2,2,D);r(17,11,1,2,D);
  r(11,14,7,4,B);r(14,15,3,1,L);r(10,15,3,2,W);r(11,17,5,1,M);
  r(5,5,13,4,B);r(7,3,10,4,G);r(6,5,13,3,G);r(8,3,6,1,L);r(5,7,14,2,N);r(5,7,9,1,P);r(2,8,20,2,M);r(3,8,18,1,L);r(7,5,2,1,L);
  r(6,19,3,5,M);r(17,20,2,4,W);r(7,21,2,2,G);break}
 case 'hall':case 'tower':case 'barracks':case 'farm':
  r(4,10,16,11,A);r(5,10,12,10,S);r(10,14,5,7,D);r(5,11,14,1,H);
  poly([2,11,12,2,22,11],type==='farm'?M:P);poly([12,2,22,11,12,11],type==='farm'?B:N);
  if(type==='hall'||type==='tower')for(let x of [2,16]){r(x,7,6,14,A);r(x,7,4,13,S);poly([x-1,8,x+3,1,x+7,8],P);r(x+2,11,1,4,D)}
  if(type==='barracks'){r(3,3,2,14,W);r(5,3,6,4,P)}break;
 case 'ranger':line(3,6,9,3,M,2);line(9,3,15,4,M,2);line(15,4,20,10,G,2);line(20,10,19,17,G,2);line(19,17,16,21,M,2);line(4,6,16,21,H);line(3,20,18,5,S,2);poly([14,3,21,2,20,10],H);break;
 case 'rider':poly([3,21,12,14,12,10,6,15,2,12,11,3,12,1,15,4,20,11,22,21],M);r(10,6,3,2,D);r(7,20,14,2,G);line(15,5,20,12,W,3);break;
 case 'catapult':line(6,16,15,5,M,3);r(13,3,7,5,S);r(2,14,20,5,W);r(3,14,18,2,G);for(let x of [4,15]){r(x,16,6,6,D);r(x+1,17,4,4,M);r(x+2,18,2,2,B)}break;
 case 'patrol':flag('#6fbd60');break;
 default:person(6,5,P);
 }
}
export function paintIcons(){document.querySelectorAll('[data-icon]').forEach(cv=>icon(cv,cv.dataset.icon))}


// Single-stroke silhouettes for the command grid only, on a 24-unit grid.
const swordPath='M8 14 18 4 21 3 20 8 10 17M5 12 12 19M8 16 3 21';
const shieldPath='M12 3 20 6V11Q20 17 12 21Q4 17 4 11V6Z';
const firePath='M12 21C2 21 3 11 8 8L9 12Q14 9 11 2Q20 8 20 14Q20 21 12 21Z';
const shipPath='M2 14H22L18 20H6Z';
const helmPath='M4 12V10A8 8 0 0 1 20 10V12ZM6 13V18L10 21V16M18 13V18L14 21V16';
const paths={
 wall:'M2 5H22V19H2ZM2 10H22M2 15H22M8 5V10M16 5V10M12 10V15M8 15V19M16 15V19',
 gate:'M3 21V5H7V8H10V4H14V8H17V5H21V21H16V15A4 4 0 0 0 8 15V21Z',
 openGate:'M4 21V3H20V21M4 4L14 7V21L4 18ZM10 13H11',
 shutGate:'M5 10H19V21H5ZM8 10V7A4 4 0 1 1 16 7V10M12 14V17',
 reinforce:shieldPath+'M9 12H15M12 9V15',
 siege:'M3 20H21M5 20V12H9V15H14V12H19V20M3 5Q12 1 16 9M13 8L16 10L18 6',

 move:'M12 21S5 14 5 9A7 7 0 1 1 19 9Q19 13 12 21ZM15 9A3 3 0 1 1 9 9A3 3 0 1 1 15 9',
 attack:swordPath,stop:'M5 5H19V19H5Z',hold:shieldPath,
 gather:'M4 20 17 7M6 4Q18 3 20 17L14 10Z',
 build:'M3 18 13 8 16 11 6 21ZM9 5Q13 1 17 5L21 9 17 13Z',
 return:'M3 7 12 3 21 7 12 11ZM3 7V17L12 21 21 17V7M12 11V21',
 idle:'M5 3H19M5 21H19M7 3V7L17 17V21M17 3V7L7 17V21',
 army:'M15 7A3 3 0 1 1 9 7A3 3 0 1 1 15 7M6 20V18A6 5 0 0 1 18 18V20M5 6A3 3 0 0 0 5 12M2 18Q2 15 5 15M19 6A3 3 0 0 1 19 12M22 18Q22 15 19 15',
 hall:'M3 21V5H7V9H10V3H14V9H17V5H21V21H14V16A2 2 0 0 0 10 16V21Z',
 rally:'M5 21V3M5 4H20L17 8 20 12H5',
 crest:'M9 3H15V8H9ZM12 8V12M5 16V12H19V16M2 16H8V21H2ZM16 16H22V21H16Z',
 advanced:'M3 7 12 3 21 7 12 11ZM3 12 12 16 21 12M3 17 12 21 21 17',
 back:'M9 4 3 10 9 16M3 10H15A5 5 0 0 1 15 20H12',
 worker:'M3 12H21M5 12V10A7 7 0 0 1 19 10V12M12 3V8M6 15A6 6 0 0 0 18 15',
 farm:'M2 11 12 3 22 11M5 10V21H19V10M9 21V14H15V21',
 barracks:'M9 3 21 20H3L15 3M9 20 12 14 15 20',
 guard:helmPath,raider:'M3 21 18 3M11 7 20 15Q23 10 21 6L17 3Z',
 mill:'M12 2 5 11H8L3 18H21L16 11H19ZM12 18V22',
 ranger:'M5 3Q29 12 5 21L10 12ZM4 12H21M18 9 21 12 18 15',
 spear:'M3 21 15 9M12 7 21 3 17 12Z',
 forge:'M2 6H22V10H18Q12 15 18 20H6Q10 16 8 12Q3 11 2 6Z',
 tower:'M5 3V9L8 12 6 21H18L16 12 19 9V3H15V6H9V3ZM8 12H16',
 dock:'M12 8V21M7 11H17M3 14Q12 27 21 14M15 5A3 3 0 1 1 9 5A3 3 0 1 1 15 5',
 age2:'M4 11 12 5 20 11M4 19 12 13 20 19',
 age3:'M5 8 12 3 19 8M5 14 12 9 19 14M5 20 12 15 19 20',
 stable:'M5 3H10V13A2 2 0 0 0 14 13V3H19V14A7 7 0 0 1 5 14Z',
 rider:'M5 21Q5 16 11 12L5 14 3 11 10 4 10 2Q21 4 19 21ZM9 8H10',
 cyclops:'M2 12Q12 -2 22 12Q12 26 2 12ZM15 12A3 3 0 1 1 9 12A3 3 0 1 1 15 12',
 workshop:'M4 21 2 18 12 8Q12 2 18 3L15 6 18 9 21 6Q22 12 15 12Z',
 catapult:'M3 15H21M7 14 17 5M14 3 20 7M9 18A3 3 0 1 1 3 18A3 3 0 1 1 9 18M21 18A3 3 0 1 1 15 18A3 3 0 1 1 21 18',
 blade1:swordPath,blade2:swordPath+'M3 7 7 3M7 7 11 3',
 armor1:shieldPath,armor2:shieldPath+'M8 9 12 12 16 9M8 13 12 16 16 13',
 aim:'M20 12A8 8 0 1 1 4 12A8 8 0 1 1 20 12M12 2V8M12 16V22M2 12H8M16 12H22',
 warship:shipPath+'M12 14V2L20 11H12M9 5 4 11H9Z',
 hero:'M3 6 8 11 12 3 16 11 21 6 19 18H5ZM6 21H18',
 shrine:'M2 8 12 3 22 8ZM6 11V18M12 11V18M18 11V18M3 21H21',
 cleric:'M9 3H15V9H21V15H15V21H9V15H3V9H9Z',
 shaman:'M5 21 15 11M15 2 21 8 15 14 9 8ZM15 7V9',
 elite:'M6 3H18L15 10H9ZM18 15A6 6 0 1 1 6 15A6 6 0 1 1 18 15M12 13V17',
 fire:firePath,spirit:'M12 2 15 9 22 12 15 15 12 22 9 15 2 12 9 9Z',
 aerie:'M3 4Q10 5 12 12Q14 5 21 4L19 13 12 20 5 13Z',
 flier:'M3 20 16 7M7 16V10L14 3H21V10L14 17Z',
 tanker:shipPath+'M5 14V8H10V14M13 14V5H19V14',
 rig:'M5 21 10 4H14L19 21M7 15H17M8 10H16M4 4H20',
 refinery:'M3 21V11L10 7V12L15 9 16 3H20L21 21ZM7 17H9M14 17H16',
 oil:'M12 2Q5 11 5 14A7 7 0 0 0 19 14Q19 11 12 2ZM9 14Q9 17 12 17',
 keel:shipPath+'M5 10H19M9 6H15',
 x8:shieldPath+'M12 8V15M9 11H15',x9:'M14 2 4 14H11L10 22 20 9H13Z',
 x10:'M12 2Q4 11 4 14A8 7 0 0 0 20 14Q20 11 12 2ZM9 14H15M12 11V17',x11:firePath
};
export function commandIcon(id){
 const d=paths[id]||paths.crest;
 return '<svg aria-hidden="true" viewBox="0 0 24 24" fill="'+(id==='stop'?'currentColor':'none')+'" stroke="currentColor" stroke-width="1.85" stroke-linecap="round" stroke-linejoin="round"><path d="'+d+'"/></svg>'
}
