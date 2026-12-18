import {brush} from './brush.js';

// N, NE, E, SE, S. Art is built around the boot line, keel or flight centre.
// All weapon releases occur on frame 15, the simulation's fire event.
const tau=Math.PI*2,sin=Math.sin,cos=Math.cos;
export const corpsSizes={rider:53,cyclops:70,hero:46,cleric:43,shaman:44,catapult:37,flier:36,warship:47,tanker:42};
export function drawRetinue(c,u,d,n){
 const red=!!u.orc,elite=!!u.elite,type=u.type;
 const {ink,shade,glow,ivory,steel,light,copper,leather,gold,wool,azure,crimson,cloth,
  G,P,L,E,local,dot,plate,humanoid,helm,feral,boot,chest,arm,fist,blade,shield}=brush(c,globalThis.Path2D,red);
 const side=[0,.72,1,.72,0][d],depth=[-1,-.71,0,.71,1][d],back=d<2,profile=d===2;
 const walking=n>=1&&n<9,phase=walking?(n-1)*tau/8:0,step=sin(phase),lift=walking?cos(phase):0;
 const wind=n>=9&&n<15?(n-8)/6:0,hit=n>=15&&n<20?[1,.93,.66,.33,.1][n-15]:0;
 const recoil=n===20?1:0,fall=n>=24?(n-23)*.25:0;
 const idle=[0,.77,1,.24][[0,21,22,23].indexOf(n)]||0;
 const lean=hit*2.9-wind*1.74-recoil*1.9,bob=walking?.95-Math.abs(lift)*1.52:-idle*.85;
 const ice=['#f8ffff','#67e8ff','#3788d6','#24265a'],fire=['#fff8ad','#ff8e21','#e63026','#580f23'];
 const power=red?fire:ice,iron=['#8b8b93','#544962','#302f43','#1b192e'];
 const swing=step*.14+wind*.28-hit*.32;
 c.lineCap='round';c.lineJoin='round';
 function beam(x,y,X,Y,r,material=leather){
  const a='M'+x+' '+y+'L'+X+' '+Y;
  L(a,ink,r+1.36);L(a,G(x-r*.35,y-r*.42,X+r*.35,Y+r*.4,material),r)
 }
 function badge(x,y,size=1,light=false){
  local(x,y,()=>{
   P(red?'M-4 -2L-1 -1L0 -4L1 -1L4 -2L1 2L0 4L-1 2Z':'M0 -4L1.1 -1.1L4 0L1.1 1L0 4L-1 1L-4 0L-1 -1Z',light?ivory:G(-1,-4,1,4,gold),'#5e2f29',.42);
   dot(0,0,light?gold[1]:cloth[2],.87)
  },0,size,size)
 }
 function glowOrb(x,y,r,palette=power){
  const g=c.createRadialGradient(x,y,.01,x,y,r*2.5);
  g.addColorStop(0,palette[0]);g.addColorStop(.28,palette[1]+'c8');g.addColorStop(1,palette[2]+'00');
  E(x,y,2.5*r,2.5*r,g);E(x,y,r*.76,r*.76,G(x,y-r,x+.1,y+r,palette),palette[0],.45);dot(x-.26*r,y-.34*r,ivory,r*.25)
 }
 function cape(x,y,w,h){
  local(x,y,()=>{
   P('M-5 0Q-2 -3 4 1Q4 8 6 16L2 14L-1 17L-5 15L-11 17Q-6 12 -5 0Z',G(-6,0,2,16,cloth));
   P('M-4 2Q-3 9 -8 14L-3 13L-.4 4L0 15L3 13L2 5Z',G(-7,9,1,12,[cloth[1],cloth[3],cloth[2]]),null);
   L('M-9.4 15.2L-5 13.6L-1 15.5L2 13L5 14.4','#f9c45d',.68)
  },.15*step+side*.31+wind*.11,w/16,h/17)
 }
 function boots(y,mail){
  for(const s of [-1,1]){
   const spread=s*((profile?3.7:2)+step*5+hit*2.5);
   boot(2*s,y+9,(profile?0:s*4)+side*spread,-1+depth*spread*.66-side*s-Math.max(0,lift*s*4.6),d>0&&d<4?1:s,mail)
  }
 }
 function mantle(x,y,s,scale,spikes=false){
  local(x,y,()=>{
   P('M-5 2Q-2 -6 3 -3L5 2L1 4Z',G(-1,-4,0,4,red?iron:steel));
   L('M-4.5 1.7L1 3.1L4 1.78',gold[1],1);L('M-3 -1Q0 -3.4 2 -2.6',ivory,.4);
   if(spikes)for(let j=0;j<2;j++)local(-1-j*2,-2+j,()=>{
    P('M-1 1L-2.9 -4L1 0Z',G(-2,-4,0,1,wool))
   });
   plate(.1,.1,1.1)
  },-.14,s*scale,scale)
 }
 function crown(){
  P('M-5 -1L-6 -6L-3 -4L-1 -8L1 -4L5 -7L4.7 -1.9Z',G(-1,-7,0,-1,gold));
  L('M-5 -2L1 -1.8L4.6 -2.6',glow,.53);
  plate(.3,-3.3,1.52);dot(.3,-3.3,azure[1],.8)
 }
 function lord(){
  const y=-26+bob+hit*1.6+recoil*2,hx=side*lean;
  boots(y,true);
  const weapon=()=>{
   const ax=11+hit*3+step*2,ay=y+7-wind*12+hit*depth*4,theta=.12+swing*.55-wind*.7+hit*(1.67+depth*.5);
   arm(6,y,ax,ay,true,false);
   local(ax,ay,()=>blade(0,0,sin(theta),-cos(theta),red?'raider':'guard','axe'),0,1.2,1.29);
   fist(ax,ay,true)
  };
  const wall=()=>{
   if(!red){shield(-9+step,y+7-3*wind,d);badge(-10+step,y+7-3*wind,.85,true)}
   else local(-9+step,y+6-wind*3,()=>{
    P('M-6 -3Q0 -7 6 -3L6 5Q0 9 -6 5Z',G(-6,-2,6,5,copper));
    L('M-6 -3L-3 5L.2 -2L3 5L6 -3M-6 4Q0 7 6 4',gold[1],.75);
    E(0,-3,6.3,3,G(-2,-6,1,0,wool),ink,.8);badge(0,-3,.58)
   },step*.14-.25)
  };
  local(hx,0,()=>{
   if(!back)cape(-2,y-2,22,24);
   if(d<=2)weapon();
   if(back)wall();
   local(0,y,()=>chest(0,0,d,'guard',step),0,1.25,1.32);
   if(back)cape(0,y,18,20);
   if(d>2)weapon();
   arm(-6,y,-8,y+8,true,false);
   for(const s of [-1,1])mantle(7*s,y-1,-s,1.26,red);
   if(!back){badge(0,y+2.4,1,true);wall()}
   else badge(-1,y+6,1.05,true);
   local(side*1.4,y-8+hit,()=>{
    if(red){
     feral(d,swing,'raider');
     P('M-4 -5Q-5 -10 -1 -11L-2 -9Q2 -13 5 -10L3 -9Q5 -7 1 -6Z',G(-2,-12,0,-5,crimson));
     badge(.5,-3.5,.74)
    }else{
     P('M-5 4Q-8 -6 -1 -7Q6 -7 6 5L4 4L3 7L-1 4L-4 6Z',G(-4,-5,4,4,gold));
     humanoid(d,false);crown()
    }
   },.16*hit-.14*wind,1.18,1.18)
  })
 }
 function mystic(){
  const y=-24+bob,charge=Math.max(wind,hit),robe=red?iron:wool;
  const rod=()=>{
   const x=10+4*hit+step,a=y+5-6*wind+2*hit;
   arm(5,y,x,a,false,true);
   local(x,a,()=>{
    beam(0,-13,0,16,1.78,copper);
    L('M-.53 -12V14','#ffcf73',.41);
    for(const q of [-10,-8,12])L('M-1.35 '+q+'h2.7',gold[1],.88);
    if(red){
     P('M0 -10Q-7 -13 -4 -20Q-2 -14 0 -15Q3 -14 4 -20Q7 -13 0 -10Z',G(-3,-18,1,-10,wool));
     P('M-2 -16L0 -22L2 -16L0 -13Z',G(0,-21,0,-13,fire))
    }else{
     E(0,-15.2,4.1,4.4,G(-4,-19,1,-11,gold),ink,.73);
     E(0,-15.3,2.98,3.2,'#223f60',glow,.49);
     for(let i=0;i<8;i++)local(0,-15,()=>L('M0 -4V-5.5',glow,.79),i*tau/8)
    }
    glowOrb(0,-15,1.63+charge*1.81);
    plate(0,-10.8,.9)
   },.06+step*.12-wind*.24+hit*(.68+.34*depth));
   fist(x,a,false)
  };
  boots(y,false);
  local(lean*side,0,()=>{
   if(d<=2)rod();
   cape(-1,y,19,21);
   local(0,y,()=>{
    P('M-5 0Q0 -5 6 0L4.5 8L9 21Q1 24 -9 21L-5 8Z',G(-6,4,7,13,robe));
    P('M-3 1L3 1L1.9 9L4 21L0 23L-4 21L-2 10Z',G(-3,5,4,19,cloth));
    L('M-6 7L5 7M-8 20L0 21.7L8 20',gold[1],1.05);
    badge(0,15,.95,true);plate(0,7,1.52)
   },-.07*step);
   const ex=-8+3*side*hit,ey=y+7-step*3-charge*7;
   beam(-5,y,ex,ey,5,robe);fist(ex,ey,false);
   if(charge)glowOrb(ex,ey-2,1.2+charge*2);
   if(d>2)rod();
   for(const s of [-1,1])mantle(5.4*s,y,-s,1,red);
   local(side*1.2,y-7+recoil,()=>{
    if(red){
     feral(d,swing,'shaman');
     P('M-5 -2L-7 -6L-4 -5Q0 -9 4 -5L7 -6L5 -2L2 -2L0 1L-2 -2Z',G(-2,-7,1,0,wool));
     for(const s of [-1,1])E(2.1*s,-3.8,1,.8,ink);
     plate(0,-5.6,1)
    }else{
     P('M-7 5Q-8 -5 0 -9Q7 -6 6 5L2 7L-3 5Z',G(-3,-8,4,5,light));
     if(!back){
      humanoid(d,true);
      P('M-6 5Q-8 -5 -.6 -9Q5 -7 6 -2L.9 -3L-3.4 -.9L-4 5Z',G(-2,-8,0,4,wool));
      L('M-4 4L-3.8 -.9L1 -3.6L6 -2',gold[1],.86)
     }
     badge(-1,-5.36,.67)
    }
   },-.1*wind+.12*hit)
  })
 }
 function giant(){
  const hide=elite?['#a4d9ee','#4b93bd','#435780','#272246']:['#ebd784','#b49949','#896132','#4a322c'];
  const y=-41+bob*1.6+hit*6-wind*3+recoil*3,weight=lean*side*1.62;
  for(const s of [-1,1])local((profile?3:7)*s,0,()=>{
   const dx=side*(2.5+6.3*step+hit*2)*s;
   boot(weight*.35/2,(y+15)/2,dx,(-2-6*Math.max(0,s*lift)+depth*step*s*5)/2,profile?1:s,elite)
  },0,1.86,1.85);
  local(weight,y,()=>{
   const mallet=()=>{
    const x=17+hit*5+step*3+wind*1.3,h=11-wind*18+hit*(2+depth*6);
    beam(8,0,14,5-wind*7,10.8,hide);beam(14,5-wind*7,x,h,8.6,iron);
    local(x,h,()=>{
     beam(0,9,0,-24,4,copper);
     for(let i=0;i<4;i++)L('M-2 '+(-6-i*2)+'l4 -1',gold[1],.81);
     P('M-8 -15L-9 -26L-4 -30L8 -28L10 -17L5 -14Z',G(-5,-29,3,-14,elite?steel:iron),ink,1.1);
     P('M-9 -26L-4 -30L8 -28L3 -24Z',G(-6,-30,2,-24,light));
     P('M3 -24L8 -28L10 -17L5 -14Z',G(4,-27,8,-14,elite?ice:copper));
     L('M-3 -25L-1.4 -14',gold[1],1.54);
     for(let i=-1;i<=1;i++)plate(i*4-2,-20,1.2);
     if(elite){
      L('M-6 -25L-2 -21L-5 -20L2 -16','#65f5ff',1.42);
      glowOrb(6,-21,1.75+wind*1.6,ice)
     }
    },.36+step*.14-.63*wind+hit*(1.23+.58*depth));
    E(x,h,5.6,4.88,G(x-3,h-5,x+1,h+5,hide),ink,.96);
    for(const i of [-2,0,2])L('M'+(x+i)+' '+(h-1)+'l-.2 3',shade,.79)
   };
   if(d<=2)mallet();
   P('M-14 -1Q-8 -8 10 -4Q18 1 10 12L9 18L-11 18L-10 10Q-15 6 -14 -1Z',G(-7,-5,7,17,hide),ink,1.2);
   L('M-11 1L7 16',ink,6.7);L('M-11 1L7 16','#89442c',4.82);
   P('M-11 12L11 12L12 22L7 20L4 25L-3 23L-9 25L-14 21Z',G(-6,12,5,24,cloth),ink,1);
   L('M-11 14L11 14',ink,4.23);L('M-11 14L11 14',gold[2],2.43);badge(0,14,1.56,true);
   if(d>2)mallet();
   const off=-15+6*step+wind*4,oy=13-4*lift-7*wind+hit*2;
   beam(-10,1,-16,7,10,hide);beam(-16,7,off,oy,9,iron);
   E(off,oy,5.6,5,G(off-3,oy-4,off+2,oy+6,hide),ink,1);
   L('M'+(off-5)+' '+(oy-2)+'l10 -2',gold[1],1.4);
   for(const s of [-1,1])mantle(s*12,-1,-s,1.93,true);
   local(2.74*side,-9+hit*2,()=>{
    E(0,0,10.4,10.8,G(-2,-10,4,9,hide),ink,1.14);
    for(const s of [-1,1])local(s*8,-4,()=>{
     P('M-2 -1Q5 -1 6 -9Q8 1 1 4Z',G(2,-8,4,4,wool),ink,.91)
    },0,s);
    if(!back)local(profile?5:d===3?2:0,.3,()=>{
     P('M-7 2Q0 4 7 2L6 9Q0 13 -6 9Z',G(0,2,2,10,hide));
     L('M-5 5Q0 7 6 4',ink,1.83);
     for(const s of [-1,1])local(5*s,4,()=>{
      P('M-1.5 2Q0 -1 0 -3Q2 0 1.6 2Z',glow)
     });
     E(0,-2.5,5.6,4,ivory,ink,1.14);
     E(.52,-2.46,3.34,3.36,G(0,-6,0,1,elite?ice:fire),ink,.55);
     E(.7,-2.55,1.54,2.34,ink);dot(-.4,-3.6,ivory,1);
     L('M-7 -7L-1 -5.9L6 -7.5',ink,1.27);
     if(elite)L('M-5 -1L-7 2L-5 1L-6 4','#83ffff',1.16)
    },0,profile?.79:1);
    P('M-10 -5Q-7 -16 3 -11L10 -6L0 -7Z',G(-2,-12,3,-5,elite?steel:cloth));
    if(elite){badge(0,-9,1.44);glowOrb(0,-9,1.5+wind,ice)}
   },swing*.12)
  })
 }
 function cavalry(){
  const coat=elite?['#fffef6','#efe6c6','#aea9ac','#5b6075']:['#e19851','#9b512c','#5a3024','#301927'];
  const mane=elite?steel:iron;
  const gait=walking?sin(phase*2):idle*.36,trot=-20+1.4*gait+wind*1.5;
  // Alternating diagonal pairs. Each hoof plants before its opposite lifts.
  function hooves(near){
   for(const s of [-1,1]){
    const t=phase+(near===s?0:Math.PI),dx=walking?sin(t)*6:0;
    const x=s*side*9+near*depth*4,y=trot+2+depth*s*5-near*side*3;
    const fx=x+side*(dx+2*s+hit*s*2),fy=-1+depth*s*4-near*side*2+(walking?depth*dx*.55-Math.max(0,cos(t))*5:0);
    const kx=x+(s<0?-1:1)*side*2+dx*.36,ky=(y+fy)*.5-1;
    beam(x,y,kx,ky,4.6,coat);beam(kx,ky,fx,fy-1,3.15,coat);
    local(fx,fy,()=>{
     P('M-2 -3L1.45 -3L3 .1L-2.1 .4Z',G(-2,-3,2,1,iron));L('M-2 -2L1 -2.32',gold[1],.51)
    },-dx*.052)
   }
  }
  hooves(1);
  const tail=()=>local(-side*11,trot-depth*5,()=>{
   P('M1 -1Q-9 -6 -10 5Q-11 12 -16 12Q-12 14 -9 12L-10 15Q-4 13 -4 8Q-2 3 1 3Z',G(-12,0,-5,13,mane));
   L('M-1 -.5Q-8 -2 -8 6Q-9 10 -12 12','#a49183',.56)
  },step*.22,side*.6+.4);
  if(!back)tail();
  function steed(){
   local(side*11,trot+depth*6,()=>{
    P('M-7 3Q-2 -6 -3 -13L1 -19L7 -16Q3 -7 7 -3L6 5L-4 7Z',G(-4,-16,4,6,coat));
    P('M-9 .8Q-4 -12 -2 -17L2 -21L0 -12L-3 -10L-3 -8L-7 0Z',G(-4,-17,-1,-2,mane));
    local(side*3,-13+1.24*gait+hit*3,()=>{
     P('M-4 -2L-6 -9L-1 -6L1 -8L3 -5Q7 -5 7 1L10 6L8 9L4 9L-2 4Z',G(1,-5,6,9,coat));
     P('M-4 -4Q0 -7 5 -4L7 3L4 5L1 1L-3 1Z',G(-3,-5,5,3,steel));
     L('M-3 -3L4 -4L6 2',gold[1],.8);
     if(elite)P('M1 -3L4 -12L3 -3Z',G(1,-8,4,-2,gold));
     if(!back){
      L('M-3 -1Q-5 5 3 7L7 6',leather[2],1.08);
      L('M-12 7Q-3 11 4 6',gold[2],.74);
      E(2,-.75,1.23,.9,ink);dot(2.35,-1.13,glow,.32);
      L('M4 8L9 4',leather[2],1.28);dot(8,6,ink,.55)
     }
     plate(-1,1,1.1)
    },.16*hit-.12*wind,profile?1:.89)
   })
  }
  if(back)steed();
  E(0,trot,9+side*6,8+Math.abs(depth)*3,G(-5,trot-7,3,trot+10,coat),ink,.88);
  hooves(-1);
  local(0,trot,()=>{
   P('M-12 -3L8 -4L10 6L5 11L0 8L-5 11L-12 6Z',G(-4,-4,1,11,cloth));
   L('M-11 5L-5 9.5L0 7L5 9.5L9 5',gold[1],1);badge(-6,3,1.13,true)
  },-.06+step*.06,.72+.28*side);
  if(back)tail();
  const y=trot-14+gait*.75;
  local(lean*side,y,()=>{
   cape(-4,0,16,16);
   chest(0,0,d,'guard',step);boot(-4,7,-3,18,1,true);
   const lance=()=>{
    const x=8+hit*3,ay=5-wind*4;
    arm(5,1,x,ay,true,false);
    local(x,ay,()=>{
     beam(0,8,0,-19,1.9,copper);
     P('M0 -26L2.42 -18L0 -16L-2.4 -18Z',G(-2,-21,2,-21,light));
     L('M0 -24V-17',ivory,.53);
     P('M-1 -17L-10 -15L-7 -13L-11 -10L-1 -12Z',G(-6,-17,-3,-10,cloth));badge(-4,-14.2,.49,true);
     plate(0,-3,1.43)
    },.57+step*.075-wind*.32+hit*(1+.52*depth));
    fist(x,ay,true)
   };
   lance();mantle(-6,1,1,1.14);
   if(!back)shield(-7,6,d);
   local(1,-8,()=>{
    helm(d,step);
    if(elite)for(const s of [-1,1])local(4*s,-2,()=>{
     P('M0 1L3 -4L5 -9L1 -6L-2 -1Z',G(3,-9,0,1,gold))
    },0,s)
   })
  });
  if(!back)steed()
 }
 function wings(){
  // Flight uses its own cycle, so hovering and crossing water never freeze a wing.
  const flap=walking?sin(phase):wind-hit*.56+idle*.36;
  const body=red?['#ffab5b','#e74325','#9a2437','#3c182d']:wool;
  const feather=red?crimson:['#fff7d6','#ffc35c','#b2692a','#593125'];
  const neck=side*(11+hit*4),hy=depth*(10+hit*3)-3+hit*3-wind*4;
  function wing(s){
   // Bend at the elbow, then sweep the primary feathers or membrane spars.
   const angle=-.54*flap+.13*s*side+.05*step;
   local(2*s,-5,()=>{
    const fold=flap*.35+.1*step;
    if(red){
     local(10,-6,()=>{
      P('M-10 3Q-6 -3 0 -3L10 -10Q20 -11 25 4Q17 0 17 8Q10 5 8 14Q2 10 -4 14Z',G(3,-8,10,11,crimson),ink,.97);
      P('M9 -8L14 3L11 5L6 -2L7 10L1 5L-2 7Z','#681a32',null);
      for(const [x,y] of [[23,3],[17,8],[8,14],[-3,13]]){
       const p='M10 -8Q'+(x-1)+' -2 '+x+' '+y;L(p,ink,1.32);L(p,'#ff9555',.54)
      }
      P('M7 -8L9 -15L11 -9Z',G(8,-15,11,-8,wool))
     },fold);
     beam(0,0,10,-7,3.2,leather);
     beam(10,-7,10+10*cos(fold)+9*sin(fold),-6+10*sin(fold)-9*cos(fold),2.86,copper)
    }else{
     local(10,-6,()=>{
      for(let i=6;i>=0;i--)local(5-i*.87,-4+i*.68,()=>{
       P('M-4 -1Q10 -2 20 -6Q15 2 4 3L-4 3Z',G(6,-4,10,3,i<2?light:feather),ink,.61);
       L('M1 .27Q9 .1 16 -3.5',glow,.45)
      },-.24+i*.18,1-i*.047,1);
      P('M-10 7L-2 -2Q5 -9 15 -8L10 -5L12 -4L5 -2L6 1L-1 3L-3 7Z',G(3,-7,6,3,feather));
      L('M-4 2L2 -3L7 -5',ivory,.72)
     },fold);
     P('M-2 -2Q5 -10 14 -12L10 -4L8 .6L3 .2L-.6 5Z',G(3,-10,8,2,feather))
    }
    plate(7,-5,2.2);badge(7,-5,1,true)
   },angle*s,s*(1-side*.25),1)
  }
  const head=()=>local(neck,hy,()=>{
   P('M-9 6Q-4 3 -7 -4Q0 -10 5 -5L7 1L6 3L2 3L0 7L-3 4L-6 7Z',G(1,-7,0,7,body));
   if(red){
    for(let i=0;i<3;i++)local(-3,-3+i*3,()=>P('M0 1L-8 -6L-4 1Z',G(-5,-4,0,2,i?crimson:wool)));
    P('M-4 -5Q-5 -9 -9 -12Q-1 -10 1 -5Z',G(-4,-12,0,-4,wool))
   }
   if(!back){
    if(red){
     P('M1 -1L10 1L11 5L4 6L1 4Z',G(4,0,6,6,crimson));
     L('M4 4L10 3',ink,1.14);dot(8,2,ink,.56);
     P('M5 4L6 7L7 3.8Z',ivory,ink,.25)
    }else P('M2 -.3Q11 -.7 8 6L6 3L2 3Z',G(4,0,7,5,gold));
    L('M-2 -3.8L4 -2.1',ink,1);E(1,-1.8,1.58,1.1,ink);
    dot(1,-1.77,'#fff086',.77);dot(1.36,-1.6,ink,.4)
   }
   if(wind+hit>.05)glowOrb(8,3,1.25+wind*2.3+hit)
  },hit*.2,profile?1:.88,1);
  local(0,-16-flap*1.8+recoil*2,()=>{
   local(-side*6,-depth*7,()=>{
    if(red){
     const a='M0 1Q-12 '+(-15+step*3)+' -19 '+(-3+step*4)+'T-26 '+(4+step*4);
     L(a,ink,4);L(a,crimson[2],2.55);L(a,crimson[1],.71);
     P('M-23 3L-31 0L-28 8Z',G(-25,0,-27,9,crimson))
    }else for(let j=-1;j<=1;j++)local(0,0,()=>{
     P('M-1 1L-3 -13Q0 -17 3 -14L2 1Z',G(0,-14,1,-3,light))
    },-side*1.35+j*.3+(d===0?Math.PI:0))
   },step*.17);
   wing(1);
   if(back)head();
   for(const s of [-1,1])local(3*s+side*3,5+depth*2,()=>{
    L('M-2 0L0 5L3 4',ink,2.9);L('M-2 0L0 5L3 4',gold[1],1.49);
    L('M2 4L3.7 6',ivory,.79)
   },-hit*.7);
   E(0,0,7+4*side,8,G(-4,-8,3,8,body),ink,.85);
   P('M-8 -4Q-2 -9 6 -5L5 2L0 6L-6 3Z',G(-3,-6,2,6,cloth));badge(-1,0,.96,true);
   wing(-1);if(!back)head()
  })
 }
 function pennant(x,y){
  local(x,y,()=>{
   const end=-2+1.5*step-idle;
   P('M0 -1Q-5 -3 -13 '+end+'L-9 1L-13 '+(end+5)+'Q-5 2 0 5Z',G(-9,-2,-5,5,cloth));
   L('M-1 -.64Q-6 -2.7 -11 '+end,glow,.45);
   badge(-4,1.5,.52,true);plate(0,-1.5,1.24)
  })
 }
 function siege(){
  const wheel=(x,y)=>{
   local(x,y,()=>{
    E(0,0,6.6,6.6,G(-4,-6,3,6,red?iron:steel),ink,1.15);
    E(0,0,5.1,5.1,'#301e21',ink);
    for(let i=0;i<6;i++)local(0,0,()=>L('M0 0V-5.6',copper[1],1.52),i*tau/6+(walking?phase:.09));
    plate(0,0,2.1);dot(0,0,ink,.71)
   },0,.62+.38*side,1)
  };
  const front=side*11,z=depth*5;
  local(0,-10+step*.6+hit*1.17,()=>{
   for(const s of [-1,1])wheel(s*front-depth*9,z*s-5*side-1);
   const width=12+side*6;
   P('M-'+width+' -7L0 -13L'+width+' -7V2L0 6L-'+width+' 2Z',G(-6,-11,0,6,copper),ink,1.06);
   for(let i=0;i<4;i++)L('M-'+(width-2)+' '+(-5+i*2)+'l'+width+' 3l'+(width-2)+' -3',leather[2],.55);
   L('M-'+width+' -7L0 -3L'+width+' -7',ink,3.66);L('M-'+width+' -7L0 -3L'+width+' -7',cloth[1],2.51);
   L('M-'+width+' -8L0 -4L'+width+' -8',gold[1],.55);
   beam(-9,-2,1,-16,3.9,copper);beam(1,-16,10,-2,3.9,copper);
   beam(-front-4,-6,-front-4,-23,1.42,leather);pennant(-front-4,-23);
   if(red)for(let i=-1;i<=1;i++)local(i*6+side*6,-5,()=>{
    P('M-2 0L1 -6L2 0Z',G(1,-6,1,0,wool))
   });
   const launch=hit?hit**.53:0,angle=-1.1-.24*wind+launch*1.6;
   local(1,-15,()=>{
    beam(0,7,0,-16,3.48,copper);
    P('M-5 -17Q0 -13 5 -17L4 -13Q1 -11 -4 -13Z',G(0,-18,0,-12,steel));
    L('M-4 -15Q0 -13 4 -15',gold[1],1);
    if(!launch&&!u.empty){
     P('M-4 -17L-5 -21L-2 -25L2 -25L5 -22L4 -17Z',G(-4,-25,0,-16,light));
     L('M-2 -24L1 -22L4 -22',glow,.61)
    }
   },angle,(.66+.34*side),1);
   plate(1,-15,2.7);
   for(const s of [-1,1])wheel(s*front+depth*9,z*s+side*4);
   if(!side)wheel(-depth*9,5);
   local(1,-3,()=>{
    P('M-4 -2L4 -2L4 4L0 7L-4 4Z',G(-3,-2,0,7,cloth));
    badge(0,1.8,.9,true)
   })
  })
 }
 function ship(){
  const oil=type==='tanker',sailing=walking?step:idle*.5,sw=oil?.88:1;
  local(0,-10,()=>{
   const w=16+side*10,roll=depth*side*6;
   // Waterline, carved stem, clinker planks and a foreshortened upper deck.
   P('M-'+w+' -9Q0 -6 '+w+' '+(-9+roll)+'L'+(w-6)+' 5Q3 12 '+(-w+5)+' 5Z',G(0,-10,1,10,red?leather:copper),ink,1.1);
   for(let i=0;i<3;i++)L('M'+(-w+3+i)+' '+(-5+i*3)+'Q0 '+(3+i*3)+' '+(w-3-i)+' '+(-5+i*3+roll*.5),i===0?gold[1]:'#321b27',i===0?1.35:.92);
   E(0,-8,w-1,6,G(-4,-14,1,-1,copper),ink,.8,depth*side*.16);
   P('M-14 -13L-4 -13L-2 -6L-16 -6Z',G(-14,-13,-12,-6,leather));
   const stern=-side*16;
   local(stern,-8-depth*4,()=>{
    P('M-6 -9H6V2H-5Z',G(-4,-9,1,2,copper));
    P('M-7 -8L-3 -12L5 -12L7 -8Z',G(-3,-13,1,-8,cloth));
    L('M-4 -6H4',gold[1],1.38);
    for(let j=-1;j<=1;j++)dot(j*3,-3,glow,.74)
   });
   if(!oil)for(let i=-1;i<=1;i++){
    const px=i*9+2,py=.3+roll*i*.24;
    E(px,py,3,2.52,'#1c1927',gold[2],.66);
    E(px+1,py+.52,1.84,1.72,ink,steel[2],.63)
   }
   const mx=oil?-3:0;
   beam(mx,-9,mx,-38,1.85,copper);pennant(mx,-37);
   local(mx,-29,()=>{
    const sail=red?crimson:oil?wool:light;
    const billow=2+sailing;
    P('M-12 0Q-6 8 -13 19Q1 16 13 20Q'+(18+billow)+' 9 11 0Z',G(-12,1,13,13,sail),ink,.81);
    P('M-7 1Q-1 8 -7 17L-1 16Q4 9 -2 1Z',G(-4,-1,1,17,red?iron:azure),null);
    L('M-11.4 18Q-.7 15 12 19',gold[1],1.02);
    L('M9 1Q'+(14+billow)+' 10 10 16',glow,.63);
    beam(-13,0,13,0,1.14,copper);
    E(3,9,4.4,4.63,G(0,4,4,14,cloth),gold[1],.86);
    badge(3,9,1,true)
   },.067*sailing+depth*.08,.88+.12*Math.abs(depth),oil?.78:1);
   if(side===0&&back){
    // Aft view shows the transom, light ports and rudder.
    P('M-12 -10Q0 -6 12 -10L10 2Q0 7 -10 2Z',G(0,-9,0,5,copper));
    L('M-11 -8Q0 -5 11 -8M-10 1Q0 5 10 1',gold[1],1.2);
    for(let j=-1;j<=1;j++)E(j*6,-3,2,1.6,glow,ink,.73);
    beam(0,2,0,8,3.6,leather)
   }else local(side===0?0:w-4,side===0?-3:-7+roll*.73,()=>{
    P(red?'M-3 9L-6 0L-1 -8L-5 -13L1 -9L4 -14L5 -6L2 -1L5 0Z':'M-4 8L-5 -6L-2 -11L3 -10L6 -6L2 -7L1 1Z',G(-3,-11,3,3,gold),ink,.84);
    dot(.1,-8,red?'#ff5131':ink,.84)
   });
   if(oil){
    const filled=!!u.carry,loading=wind+hit>0;
    beam(8,-3,11,-18,1.7,steel);beam(11,-18,18,-18+hit*4,1.55,steel);
    L('M18 '+(-18+hit*4)+'V-6',glow,.64);
    for(let i=-1;i<=1;i++)local(i*6+4,-4+(i===1&&loading?-8*(wind+hit):0),()=>{
     P('M-3 -3H3Q4 1 3 6Q0 7 -3 6Q-4 1 -3 -3Z',G(-3,1,3,1,filled?iron:copper));
     E(0,-3,3.1,1.22,filled?'#161b32':'#e6ac68',ink,.64);
     L('M-3 -1Q0 0 3 -1M-3 4Q0 5 3 4',filled?'#62e4ff':steel[2],.99)
    })
   }else{
    const barrel=side*10-hit*2,by=-7+depth*3;
    if(!side){
     for(const a of [-1,1]){
      E(9*a,by,2.67,2.16,ink,gold[1],.62);
      if(hit>.45)glowOrb(9*a,by,hit*3.45,fire)
     }
    }else{
    beam(barrel-4,by,barrel+7,by+depth*4,4.4,iron);
    E(barrel+7,by+depth*4,2.16,2.39,ink,gold[1],.89);
    if(hit>.45)glowOrb(barrel+9,by+depth*4,hit*4.6,fire)
    }
   }
   L('M'+(-w+6)+' 6Q0 13 '+(w-6)+' 6','#9ce8f5',1.1)
  },sailing*.043+hit*.064+depth*side*.08,sw,sw)
 }
 // ROSTER
 const paint={hero:lord,cleric:mystic,shaman:mystic,rider:cavalry,cyclops:giant,flier:wings,catapult:siege,warship:ship,tanker:ship}[type];
 if(!paint)return;
 if(!fall){paint();return}
 // Resolve a defeat in the appropriate medium, following the last bearing.
 if(type==='flier'){
  local(0,fall*23-15,paint,fall*.82,1,1-fall*.72);
  for(let i=0;i<4;i++)local((i-2)*fall*18,-22+fall*13+i*2,()=>{
   E(0,0,3,1.14,red?crimson[1]:wool[0],ink,.46,.8*sin(6*fall+i))
  })
 }else if(type==='warship'||type==='tanker'){
  c.save();c.beginPath();c.rect(-60,-80,120,81);c.clip();
  local(0,fall*27,paint,fall*.71);c.restore();
  L('M-22 0Q-17 -4 -9 0T6 1T23 -1','#b9f4ed',1.6);
  for(let j=0;j<7;j++)dot(6*(j-3),-fall*(9+6*cos(17*j)),light[0],.96)
 }else if(type==='catapult'){
  local(0,fall*3,paint,-.42*fall,1,1-fall*.67);
  E(15+9*fall,-3,6,6-4*fall,leather[1],ink,1.3);
  plate(15+9*fall,-3,1.62)
 }else if(fall<.7){
  local(0,0,paint,-fall*.5,1,1-fall*.73)
 }else{
  // Rest the head on the left of the impact, with the weapon on the ground.
  const giant=type==='cyclops',horse=type==='rider',k=giant?1.48:1;
  local(0,-2-(1-fall)*10,()=>{
   if(horse)E(4,-2,19,7.4,G(-6,-10,4,5,elite?light:copper),ink);
   for(const s of [-1,1])boot(0,-2,14+2*s,s*2,1,elite||horse,true);
   local(-8,-3,()=>chest(0,0,3,horse?'guard':'ranger',0),-1.57,.67,1);
   local(-11,-3,()=>{
    if(giant){E(0,0,7,6,'#786342',ink);L('M-4 -2Q0 1 4 -2',ink,1.4)}
    else if(red)feral(3,0,'raider');
    else if(horse)helm(3,0);
    else{humanoid(3,type==='cleric');if(type==='hero')crown()}
   },-1.31);
   if(horse||type==='hero')local(2,1,()=>shield(0,0,3),0,1,.54);
   else beam(-4,3,11,2,2,copper)
  },0,k,k)
 }
}

// Keep only recently seen poses. A shared canvas per pose replaces an atlas
// of thousands of mostly unused frames. Portraits are drawn at full resolution.
const recent=new Map();
const maxBytes=26*1024*1024;
let bytes=0;
export function retinueSprite(c,u,n,scale){
 const h=u.heading??(u.face<0?4:0),mirror=h>2&&h<6;
 const d=(mirror?4-h:h>5?h-8:h)+2;
 const dist=Math.abs(c.getTransform?.().a||1)*scale;
 c.save();c.scale(mirror?-scale:scale,scale);
 if(scale>1||!globalThis.document?.createElement){
  drawRetinue(c,u,d,n);c.restore();return true
 }
 const key=[u.type,+!!u.orc,+!!u.elite,+!!u.carry,+!!u.empty,d,n,dist>3.45].join('/');
 let tile=recent.get(key);
 if(tile)recent.delete(key);
 else{
  const big=u.type==='cyclops',k=dist>3.45?3.5:2.25;
  const x=big?68:48,y=big?94:68,w=x*2,h=y+(u.type==='flier'?36:21);
  const cv=document.createElement('canvas');
  cv.width=Math.ceil(w*k);cv.height=Math.ceil(h*k);
  const p=cv.getContext('2d');
  p.scale(k,k);p.translate(x,y);drawRetinue(p,u,d,n);
  tile={cv,x,y,k,size:4*cv.width*cv.height};
  bytes+=tile.size;
  while(bytes>maxBytes&&recent.size){
   const oldest=recent.keys().next().value;bytes-=recent.get(oldest).size;recent.delete(oldest)
  }
 }
 recent.set(key,tile);
 const {cv,x,y,k}=tile;
 c.imageSmoothingEnabled=true;c.imageSmoothingQuality='low';
 c.drawImage(cv,-x,-y,cv.width/k,cv.height/k);c.restore();return true
}
