const ink='#171424',shade='#1c1726a6',glow='#fff6d6',ivory='#fffefa',obsidian='#161525';
const steel=['#495879','#effffe','#a1bac7','#4b6180','#222639'];
const light=['#fdfef9','#d0e4eb','#7391a6','#3f465c','#222336'];
const copper=['#ffc576','#aa5228','#653125','#341a20'];
const leather=['#ba6d38','#6b3623','#3d2430','#211827'];
const gold=['#fff7b4','#f7b53e','#ad5520','#5d3023'];
const wool=['#fffbdd','#ccbaa1','#867f80','#414154'];
const pine=['#85c787','#329078','#14505a','#102437'];
const azure=['#85ddff','#348bec','#194ab4','#182663','#17172f'];
const crimson=['#ffad62','#ef4e33','#b11e2b','#671731','#271326'];
const skin=['#ffeab3','#f4b471','#bf613c','#70302a','#391c28'];
const moss=['#e0ee8c','#a0c44e','#51803f','#30563b','#1e2229'];
const sage=['#bed97c','#69ad77','#2a7466','#254554','#152231'];
// Canvas paths and palettes are shared by the sprite baker and the live army.
export function brush(c,Path2D,red,troll=false){
const cloth=red?crimson:azure,flesh=red?(troll?sage:moss):skin;
const G=(x,y,u,v,stops)=>{
 const g=c.createLinearGradient(x,y,u,v);
 stops.forEach((s,i)=>g.addColorStop(i/(stops.length-1),s));return g
};
function P(path,colour,edge=ink,w=.64){
 const p=new Path2D(path);
 if(colour){c.fillStyle=colour;c.fill(p)}
 if(edge){c.lineWidth=w;c.strokeStyle=edge;c.stroke(p)}
}
function L(path,col,w=.45){P(path,null,col,w)}
function E(x,y,w,h,col,edge=null,width=.5,tilt=0){
 c.beginPath();c.ellipse(x,y,w,h,tilt,0,2*Math.PI);c.fillStyle=col;c.fill();
 if(edge){c.strokeStyle=edge;c.lineWidth=width;c.stroke()}
}
function local(x,y,fn,angle=0,sx=1,sy=1){
 c.save();c.translate(x,y);if(angle)c.rotate(angle);c.scale(sx,sy);fn();c.restore()
}
function dot(x,y,k,r=.37){E(x,y,r,r,k)}
function plate(x,y,w){
 E(x,y,w,w*.9,G(x,y-w,x+.2,y+w,gold),ink,.3);dot(x-.22*w,y-.4*w,glow,w*.26)
}
function humanoid(d,archer){
 const profile=d===2;
 E(0,0,4.6,5.2,G(-4,-4,3,3,archer?copper:leather),ink,.7);
 if(d<2)return;
 const turn=profile?2.5:d===3?1.2:0;
 local(turn,0,()=>{
  P('M-4 -3Q0 -6 3.8 -3L4 .1L3.4 3.6L1.2 5L-.9 5Q-4 3 -4 -3Z',G(-1,-3,1,6,skin),'#522531',.42);
  if(!profile){
   E(-3.9,1.2,1,1.4,'#d4804b','#682c24',.38);
   dot(-3.55,2.3,'#ffe681',.4)
  }
  for(const s of profile?[-1]:[-1,1])local(s*(profile?-.55:1.7),.4,()=>{
   P('M-1.3 .05Q0 -.8 1.22 -.22Q.6 .9 -1.1 .5Z','#fff4ca',ink,.36);
   E(.1,.2,.52,.68,'#142031');
   dot(-.06,0,ivory,.16);
   L('M-1.55 -.87Q-.3 -.92 1.36 -1.55','#492022',.7)
  },0,s);
  if(profile)P('M2.6 -.2L4.6 1.5L2.8 1.9','#f4ab66','#813f2a',.36);
  else P('M.2 .1L1 1.8L-.55 1.8','#ffca83','#b66547',.3);
  if(archer){
   L('M-.85 2.95Q.3 3.65 1.64 2.78','#923834',.34);
   P('M-4.4 -2Q-2 -4 2 -3Q-3 -1 -2.9 2.8L-4.9 5Q-3.8 2.4 -4.4 -2Z',G(-4,-3,-2,4,copper),'#431a28',.42);
   L('M-3.5 -1Q-4 2 -4 3.5','#f6b462',.36)
  }else{
   P('M-4.3 -.3Q-3.2 3 -1 1.9Q.8 1.2 3.7 2L4 4.3L2.3 5.9L2.5 5L.1 6.4L-3 5L-2.7 5.6Q-5 4 -4.3 -.3Z',G(-2,1.7,.6,6,copper),'#461f21',.43);
   L('M-1 3.2Q.83 2.8 2 3.45','#451624',.55);
   L('M-3.2 2.3L-2.1 3.8M-.7 4.1L-.2 5.4M1 1.94L2.2 2.45','#f3a856',.4)
  }
 },0,profile?.78:1)
}
function farmer(d,swing){
 humanoid(d,false);
 local(-.55,-3.8,()=>{
  P('M-6 0L-4.3 -3.4Q-.8 -6 4 -3.6L5.9 .4Z',G(-4,-4,3,.3,['#ffeda3','#efae48','#8b4222']));
  L('M-3.9 -3.2Q-1 -4.6 2 -3.65','#fff1ac',.46);
  P('M-5.1 -2Q.8 -.8 4.87 -2L5.45 -.12Q0 1.9 -5.8 0Z',G(-5,-2,4,0,cloth),'#40222b',.25);
  P('M-5 -.4Q-10 .7 -8.3 2Q-.7 4 8.3 1.9Q10 .56 5 -.6Q0 1 -5 -.4Z',G(-3,-1,1,2.9,['#fffabb','#ffd369','#b56024','#6c3724']));
  L('M-8.1 1.34Q-2 2.55 6.4 1.48','#ffeca5',.42);
  for(let i=-6;i<7;i+=1.25)L('M'+i+' .4l'+i*.08+' .66','#98522e',.18);
 },swing*.03+(d===2?.025:-.05))
}
function hood(d,swing){
 const back=d<2;
 P('M-6.2 3Q-6.8 -5.8 -.7 -6.2Q5 -7 6.1 1.5L7 6Q-2 8 -7 4Z',G(-2,-6,3,5,pine));
 if(!back){
  humanoid(d,true);
  P('M-6.8 5Q-9 -3 -2.7 -6Q1 -7.1 4.7 -4L6 -1.7Q-1 -4.2 -3.7 1Q-4.6 4 -2.3 5.6L-5 7Z',G(-4,-6,0,4,pine));
  L('M6 -1.7Q-.8 -4.45 -3.8 1L-4.2 3.5','#eac36e',.55);
  L('M-5.6 -1.8Q-2 -5.7 .5 -5.55','#b8d98b',.47)
 }else{
  P('M-6 2Q-2 -5 1 -6Q-1 -1 2 3L-2 2L-1 5Z',G(-3,-5,1,4,pine),null);
  L('M-5 4Q1 1 5.2 4','#22735c',.8)
 }
 local(-5,0,()=>{
  P('M0 0Q-5 -4 -3.2 -8.7Q1 -6.8 .2 -3.7L-.9 -4.2L.4 -2.8Z',G(-3,-8,-1,0,gold),ink,.4);
  L('M0 0Q-2 -3 -3 -7.5',glow,.35);plate(0,-.25,1)
 },swing*.09)
}
function helm(d,swing){
 local(-.6,-5,()=>{
  P('M1 0Q-2 -5 -6 -2Q-8 -1 -10 1Q-9 -3 -7.7 -4.3L-9.4 -4Q-5.9 -8 -1 -6Q2 -5 1 0Z',G(-4,-7,-5,0,cloth));
  L('M-8 -3.2Q-2.8 -7.6 .65 -1',cloth[0],.67);
  L('M-6 -2.7Q-1 -6 .6 -.2',cloth[2],.6);
 },swing*.12);
 P('M-6 .8Q-6.1 -6.5 .3 -6.45Q6 -6 6.2 .8L5.2 5Q0 6.7 -4.9 4.6Z',G(-5,-4,4,4,steel),ink,.85);
 L('M-5 -.8Q-4 -5.5 .1 -5.6',ivory,.56);
 E(-2.3,-3.5,.8,.58,ivory);
 const t=[0,4,3,1.5,0][d];
 P('M-.8 -6Q'+(t-1)+' -4 '+(t-.58)+' -1L'+(t+.72)+' -1Q'+(t+1)+' -4 .45 -6.34Z',G(0,-6,t,-1,gold),'#514035',.33);
 if(d>=2){
  local(t,.5,()=>{
   P('M-5.1 -1L.3 -1.4L5.2 -1L4.8 2.9L1 5.3L-4.5 3.5Z','#191d2b');
   L('M-3 .18L-.75 .4M1 .4L3.6 .14','#ffdf84',.45);
   P('M-5 1L.3 1.6L5.2 .85L5 3.7L.3 6L-4.6 4Z',G(-3,.8,1,5.4,steel));
   L('M-4.1 1.6L.3 2.2L4.7 1.45',ivory,.43);
   for(let i=-3;i<=3;i++)if(i)L('M'+i+' 2.42l.08 '+(2.36-Math.abs(i)*.42),ink,.43);
   L('M.3 1.5L.3 5.35','#e2e6d2',.5)
  },-.06,d===2?.69:1)
 }else{
  L('M-4 2Q0 3 5 2',ink,1);L('M-4 2Q0 3 5 2','#8197b2',.4);
  for(let i=-4;i<=4;i+=2)dot(i,3.8,'#c5cfd3',.31)
 }
 P('M-6.3 -1.2Q0 -2.7 6 -1.7L6.5 -.6Q2 -1 -6.15 .3Z',G(-6,-1,6,-1,steel),ink,.45);
 plate(t,-1.17,.76);
 if(d>=1&&d<4){
  P('M-5 -.4L-2 -.5L-1.3 4.6L-4 5.6L-5.2 3Z',G(-5,.1,-2,3,steel),ink,.46);plate(-3.54,.85,.59)
 }
}
function feral(d,swing,role){
 const fighter=role==='raider',long=role==='spear';
 const shift=[0,.7,2.7,1.3,0][d];
 for(const s of [-1,1])local(-shift,0,()=>{
  P('M4 -.3L'+(long?11:9)+' -3Q8 1.7 4 2.4Z',G(6,-3,6,2,flesh));
  L('M5 .35L7.5 -.9',flesh[3],.6);E(6,1.2,.65,.91,'#431c1c','#ffc554',.45)
 },0,s);
 E(0,0,5.9,5.6,G(-2,-5,2,5,flesh),ink,.72);
 if(d>=2)local(shift,.2,()=>{
  for(const s of (d===2?[-1]:[-1,1]))local(0,0,()=>{
   P('M.55 -.4L4.5 -1.25L3.7 .6L1.2 1Z',obsidian);
   E(2.35,.05,.79,.49,'#ffdb58',null,0,-.3);
   L('M.3 -.55L4.6 -1.6',flesh[1],.67)
  },0,s);
  P('M-4 2Q.5 .1 4.4 1.9L4 4.9Q.5 7 -3.5 4.6Z',G(-1,1,0,6,flesh),flesh[4],.52);
  P('M-.7 .2L-1.6 1.83Q.3 2.85 1.96 1.68L1.1 .13',G(0,0,0,2.3,flesh),flesh[3],.33);
  dot(-.68,1.67,ink);dot(.8,1.67,ink);
  L('M-3.45 2.45Q-.5 4 4 2.4','#3d1421',.92);
  for(const s of [-1,1])local(0,0,()=>{
   P('M2.4 3.8Q3.8 4.4 4.26 .9L4.62 3.1Q4.34 4.1 2.4 3.8',G(3,1,4,4,[ivory,'#ead68a']),ink,.37)
  },0,s);
  L('M-1.26 4.68Q.3 5 1.8 4.37',flesh[1],.5)
 },0,d===2?.85:1);
 if(fighter){
  P('M-6 -1.7Q-4 -9.4 2.4 -6.5Q6 -5.2 6.7 -1.6L2.3 -1L-1.8 -1.6Z',G(-4,-7,2,-1,steel));
  L('M-5.7 -2.3L2 -1.7L6 -2.1','#ffb138',1);
  P('M-2 -6Q-3 -10 3 -9L1 -8Q5 -8 5 -6.1L3 -6.6Q2 -7 -2 -6',G(0,-10,0,-6,cloth));
  for(const s of [-1,1])local(5*s-shift,-3,()=>{
   P('M0 2Q4 .1 4.6 -6Q2 -2.8 -.9 -1Z',G(2,-5,3,1,[ivory,'#fff3c1','#b1743a','#573426']));
   L('M-.5 -1L.5 1.8','#f5be40',.88)
  },0,s)
 }else{
  if(long)local(-.6,-3,()=>{
   P('M-4 0Q-6 -5 -4 -9L-3.2 -7Q-.6 -10 .4 -10L0 -8Q4.5 -9 5 -7Q2 -7 3.3 -3L2 -1Z',G(-1,-10,0,0,cloth));
   L('M-3 -.4Q-3 -6 0 -8M-.5 -1Q-1 -5 2 -7',cloth[1],.57)
  },swing*.08);
  else P('M-6 -2Q-5 -7 0 -6.5Q4.6 -6.4 6 -2Z',G(-2,-7,1,-2,cloth));
  P('M-6 -4Q0 -3 6 -3.7L6 -1.7Q0 -1.1 -6 -1.8Z',G(-5,-4,4,-1,cloth));
  P('M-5 -3Q-8 -5 -10 -3L-9 -2.8L-11 .4Q-8 .8 -5 -3Z',G(-9,-4,-8,.6,cloth));
  plate(-5,-2.9,.81)
 }
}
function boot(x,y,tx,ty,side,mail,lying=false){
 const a=Math.atan2(y-ty,x-tx);
 L('M'+x+' '+y+'L'+tx+' '+(ty-2),ink,5.85);
 L('M'+x+' '+y+'L'+tx+' '+(ty-2),G(tx-2,ty-5,tx+2,ty-4,mail?steel:leather),4.6);
 local(tx,ty,()=>{
  P('M-2.5 -6L2.4 -6L2.6 -3Q5.9 -2 5 -.5Q3 1 -2.5 .1Z',G(-1,-4,1,1,mail?steel:leather));
  L('M-2 .1Q3 1 5 -.5',ink,.91);L('M1 -2.6L3.5 -2','#f4d08a',.38);
  P('M-3 -7.3Q-1 -8 2.9 -7L2.54 -4.7Q-.35 -3.6 -2.7 -4.5Z',G(-2,-7.5,2,-4.4,mail?light:copper));
  L('M-2.6 -6.7L1 -6.96',mail?ivory:'#f8ae5d',.4)
 },lying?-1.32:Math.cos(a)*.06,side)
}
function chest(x,y,d,role,wave){
 const guard=role==='guard',back=d<2,worker=role==='worker',arch=role==='ranger';
 local(x,y,()=>{
  if(!worker)local(-1,1,()=>{
   P('M-4 -3Q1 -5 4 -2L6.4 12L8 14Q3 11 2 15Q-5 12 -10 15Q-5 3 -4 -3Z',G(-6,-2,0,15,cloth));
   P('M-4 2L-7.6 12L-3 11L-2 13L2 8L1 2Z',G(-7,9,-4,14,cloth),null);
   L('M-8.8 14L-5.8 13M.4 13L2.1 14L4.7 12',gold[1],.53)
  },(d===1||d===2?.29:0)-wave*.105);
  P('M-6 -.5Q-3 -4 5 -.5L4.8 7L7.1 11L2 12.7L1 10L.55 13L-7.2 11L-5 7Z',G(-6,-2,3,12,cloth));
  L('M-6.37 10.5L-.3 12L1 9.42L2.3 12L6 10.9',gold[1],.67);
  if(!back||worker){
   P('M-7 0Q-.7 -6 7 -.2L5.1 5L2 7L-5 5.2Z',G(-4,-2.8,3,6,guard?steel:arch?pine:worker?cloth:flesh),ink,.59);
   if(guard){
    L('M-4.5 1Q.7 3.6 5.4 1M.67 1.2L.63 5.5',ivory,.45);
    L('M-4 4L.7 5.75L4.4 4','#314964',.69)
   }else{
    L('M-4.4 -1.7L3.6 6.7',ink,2.76);L('M-4.4 -1.7L3.6 6.7',G(-3,-1,-1,6,copper),1.96);
    L('M-3 -1.3L3 4.78','#ffd88a',.39)
   }
   L('M-5.6 6.3Q.4 7.7 5.7 6.3',ink,3.2);
   L('M-5.6 6.3Q.4 7.7 5.7 6.3','#753621',1.93);
   L('M-5.5 5.7L4.3 6.14','#d78c49',.42);
   if(!back)plate(d===2?3.8:d===3?1.85:0,6.8,1.52)
  }else{
   P('M-6 -1L6 -1Q4 7 8 12L-7 14Q-4 6 -6 -1Z',G(-4,-1,4,14,cloth));
   L('M-3 1L-4.8 11M2 2L1 8',cloth[1],.8);
   if(guard)P('M0 1L1.2 4L4.4 5L1.1 6L0 10L-1 6L-4 5L-1.1 4Z',glow,'#b6752a',.35)
  }
  if(!worker){
   P('M-6 -2L5 -2L4 .5L.5 2L-4 .3Z',G(-3,-2,1,2,cloth));
   plate(-2.6,.6,.84)
  }
 },0,d===2?.91:1)
}
function arm(x,y,u,v,mail,worker){
 const a=x+(u-x)*.34-1,b=Math.max(y+2,(v+y)*.5+2);
 const joint='M'+x+' '+y+'L'+a+' '+b+'L'+u+' '+v;
 L(joint,ink,5.5);L(joint,G(x-2,y-1,a+3,b,mail?steel:flesh),4.45);
 L('M'+a+' '+b+'L'+u+' '+v,G(a,b-2,u,v+2,mail?steel:leather),4.4);
 local(x,y,()=>{
  P('M-4 1.6Q-4 -3.6 .5 -3.7Q3.6 -3.6 4 .5L2 2.4Q-1 1 -4 2Z',G(-2,-3,1,2,mail?steel:worker&&!red?wool:red?copper:leather));
  L('M-3.3 .8Q-2 -.4 3 .8',worker?wool[0]:gold[1],.7);
  if(!worker){plate(-2,-.48,.5);plate(1.8,-.58,.56)}
  if(red&&!worker)P('M-3 -2L-4 -5L-.8 -3.5Z',glow,ink,.39)
 })
}
function fist(x,y,mail){
 E(x,y,2.63,2.33,G(x-.8,y-2,x+.85,y+2,mail?steel:flesh),ink,.65);
 for(const j of [-1,0,1])L('M'+(x+j)+' '+(y-.5)+'l-.3 1.2',shade,.32);
 E(x-1.55,y-.86,1,.91,mail?light[0]:flesh[1],shade,.36)
}
function blade(x,y,vx,vy,role,tool){
 local(x,y,()=>{
  const sword=role==='guard',top=role==='worker'?11:14;
  L('M0 4V-'+top,ink,3);L('M0 4V-'+top,G(-1,-2,1,-2,copper),1.92);
  plate(0,4,.96);
  if(sword){
   P('M-2.1 -3L-1.6 -14L0 -18.6L1.6 -14L1.9 -3Z',G(-2,-8,2,-8,steel));
   P('M0 -18L0 -3.8L-1.44 -4L-1.1 -14Z',G(0,-18,0,-4,[ivory,'#d8f3f9','#7ea6c5']),null);
   L('M-.34 -16L-.4 -5',ivory,.36);
   P('M-4.36 -5L-2.6 -3.9L2.6 -3.9L4.5 -5L4 -2.6L1 -1.9L-4.45 -2.7Z',G(-1,-5,0,-2,gold));
   plate(0,-3,1.36);dot(0,-3,'#2c6ed5',.74)
  }else if(tool==='pick'&&role==='worker'){
   P('M-6 -8.7Q-.5 -15.76 6.7 -9.3Q-.25 -11 -6 -8.7Z',G(0,-12.5,0,-9,light));
   L('M-4.3 -10.3Q0 -13.7 5.36 -10',ivory,.44);plate(0,-11,.97)
  }else if(tool==='hammer'){
   P('M-5 -12.5H4.4V-8.2H-5Z',G(0,-12.5,0,-8,light));
   L('M0 -12.6V-8.2','#945324',1.86)
  }else local(0,-top,()=>{
   P('M-3.6 -2L1 -2Q4 -2.6 5.6 -5.4Q8.2 -.6 5.6 5.5Q3 1.56 -.2 1.5L-4 2.5Z',G(0,-4,2,4,steel));
   P('M5.6 -5Q8 -.6 5.6 5L4.34 3.7Q5.86 -.58 4.24 -3.3Z',G(4,-4,5,4,light),ink,.28);
   L('M5.6 -4Q7.4 -.6 5.6 4',ivory,.52);plate(0,0,1.47);plate(0,0,.71)
  },0,role==='worker'?.83:1,role==='worker'?.78:1)
 },Math.atan2(vx,-vy))
}
function shield(x,y,d){
 local(x,y,()=>{
  P('M-7 -4L0 -7L7 -4L6.7 2Q6.4 6 .4 9Q-5.9 6 -6.7 2Z',G(-6,-6,2,9,gold),ink,.94);
  P('M-5.65 -3.1L0 -5.6L5.6 -3L5.26 2Q5 5 0 7.35Q-4 5 -5.36 2Z',G(-4,-5,2,7,azure));
  L('M-6.18 2L-6.5 -3.7L0 -6.44L5.95 -3.84',glow,.48);
  P('M0 -4.16L1.32 -.91L4.65 .24L1.25 1.35L0 5.66L-1.26 1.3L-4.6 .3L-1.2 -.89Z',G(-1,-4,1,5,[ivory,'#fff7ba','#eda938']),'#472831',.4);
  L('M0 -3V4M-3 .3H3',ivory,.49);plate(0,.26,.93);
  for(const s of [-1,1]){dot(5.71*s,-3.77,glow);dot(5.68*s,2,glow)}
 },-.12,d===2?.87:1)
}
function bow(x,y,pull,slant,shot,d){
 local(x,y,()=>{
  const cord=-5.7-pull;
  L('M-5.8 -13.5L'+cord+' 0L-5.75 13.5','#fff1c6',.45);
  for(const s of [1,-1])local(0,0,()=>{
   const line='M0 0Q2 -6 -3 -9.7Q-6.4 -12 -5.9 -14.3';
   L(line,ink,2.36);L(line,G(-4,-14,0,0,[glow,'#ac4f1d','#ffc659','#87421e']),1.39);
   L('M.63 -1Q2 -6 -2 -9',glow,.39);plate(-5.47,-12.64,.7)
  },0,1,s);
  if(shot)local(cord,0,()=>{
   L('M-1 0H18',ink,1.1);L('M-1 -.25H18',glow,.6);
   P('M16.5 -1.68L20 0L16.6 1.47L17 0Z',ivory,ink,.4);
   P('M-1 0L-3 -1.3H.4L2 0Z',azure[1])
  },(d-2)*.16)
 },slant*.56)
}
function javelin(x,y,rx,ry){
 local(x,y,()=>{
  L('M0 11V-15',ink,2.6);L('M0 11V-15',G(-1,0,1,0,copper),1.78);
  P('M0 -20L3 -13L0 -11L-2.8 -13Z',G(-3,-15,3,-15,steel));
  L('M0 -18V-12',ivory,.5);
  P('M.7 -11Q3 -12 6 -8L3 -9L4 -7L-.5 -9Z',G(0,-11,1,-7,crimson));
  plate(0,-10.7,.98)
 },Math.atan2(rx,-ry))
}
function pack(x,y,tool){
 local(x,y,()=>{
  if(tool==='wood'){
   for(const [i,j] of [[1,1],[4,4],[0,6]])local(i,j,()=>{
    P('M-2 -12H2V0H-2Z',G(-2,0,2,0,copper));
    E(0,0,2,1.45,'#f5c374',ink,.59);dot(0,0,'#965135',.89);
    L('M-1 -9V-4','#f5b860',.42)
   },.44)
  }else{
   P('M-2 -7L-4 -11L3 -10L1 -7Q9 1 2 3Q-4 5 -5 2Q-7 0 -2 -7Z',G(-4,-6,2,5,['#fff6be','#d69747','#88502d','#4b2924']));
   L('M-3 -7L2 -7',ink,1.3);plate(-1,-1.4,2.6);dot(-1,-1.4,'#ffe26a',1.7)
  }
 })
}
function quiver(x,y){
 local(x,y,()=>{
  for(let i=-1;i<=1;i++)local(i*2,i%2*1.43,()=>{
   L('M0 -7V4','#edbd71',.89);
   P('M0 -5L-1 -6L-1 -9L0 -8L1 -9L1 -6Z',ivory,ink,.31)
  });
  P('M-3.5 -3H3.5L2.8 10H-2.6Z',G(-3,0,3,0,copper));
  L('M-3 -2H3M-3 -1H3',gold[1],.7)
 },-.45)
}
function head(x,y,d,role,sway){
 local(x,y,()=>{
  if(red)feral(d,sway,role);
  else if(role==='guard')helm(d,sway);
  else if(role==='worker')farmer(d,sway);
  else hood(d,sway)
 },.045*sway)
}
return {ink,shade,glow,ivory,obsidian,steel,light,copper,leather,gold,wool,pine,azure,crimson,skin,moss,sage,cloth,flesh,G,P,L,E,local,dot,plate,humanoid,farmer,hood,helm,feral,boot,chest,arm,fist,blade,shield,bow,javelin,pack,quiver,head}
}
