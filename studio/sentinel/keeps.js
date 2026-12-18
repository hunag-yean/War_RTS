// Z-up meshes, grouped by material for the same depth and light passes as the rigs.
export function architecture(type,red,age=1,stage=3,open=false){
 const groups=[],byColor=new Map(),tau=2*Math.PI;
 const rock=red?0x775043:0xb4a48c,edge=red?0xad7650:0xe2ceab,basalt=red?0x49332c:0x645e56;
 const wood=0x81502e,oak=0xbd8149,dark=0x33251e,iron=0x45454a,brass=0xd99a43;
 const tile=red?0x6e251a:0x263854,ridge=red?0x933323:0x344b6b,glow=0xffb247;
 function face(k,...vs){
  let g=byColor.get(k);
  if(!g||g.v.length>1450){g={k,v:[],f:[]};byColor.set(k,g);groups.push(g)}
  const n=g.v.length;g.v.push(...vs);
  for(let i=2;i<vs.length;i++)g.f.push(n,n+i-1,n+i)
 }
 function ring(k,a,b){
  face(k,...b);face(k,...a);
  for(let i=0;i<a.length;i++){const j=(i+1)%a.length;face(k,a[i],a[j],b[j],b[i])}
 }
 const rect=(x,y,z,w,d)=>[[-1,-1],[1,-1],[1,1],[-1,1]].map(([u,v])=>[x+u*w*.5,y+v*d*.5,z]);
 const box=(k,x,y,z,w,d,h)=>ring(k,rect(x,y,z,w,d),rect(x,y,z+h,w,d));
 const disk=(x,y,z,r,n)=>Array.from({length:n},(_,j)=>[x+r*Math.sin(tau*(j+.5)/n),y+r*Math.cos(tau*(j+.5)/n),z]);
 const cone=(k,x,y,z,r,s,h,n=10)=>ring(k,disk(x,y,z,r,n),disk(x,y,z+h,s,n));
 function beam(k,p,q,r){
  const [x,y,z]=q.map((a,i)=>a-p[i]),l=Math.hypot(x,y,z),d=Math.hypot(x,y);
  const u=d?[y/d,-x/d,0]:[1,0,0],v=d?[x*z/d/l,y*z/d/l,-d/l]:[0,1,0];
  const end=a=>[[-1,-1],[1,-1],[1,1],[-1,1]].map(([b,c])=>a.map((t,i)=>t+r*(b*u[i]+c*v[i])));
  ring(k,end(p),end(q))
 }
 function pole(x,y,z,s=1){
  cone(brass,x,y,z,.019*s,.013*s,.61*s,6);
  cone(edge,x,y,z+.61*s,.048*s,.002,.119*s,6);
  for(let i=0;i<4;i++){
   const point=(j,a)=>[x+s*j*.112,y+Math.sin(j*1.4)*.043*s,z+s*(a-.017*j)];
   face(i===0?brass:tile,point(i,.59),point(i+1,.59),point(i+1,i===3?.46:.36),point(i,.36))
  }
 }
 function door(x,y,z,s){
  for(const a of [-1,1])box(edge,x+a*.232*s,y,z,.072*s,.094,.49*s);
  box(dark,x,y+.01,z,.411*s,.067,.5*s);
  for(let i=0;i<7;i++)box(i%2?wood:dark,x+(i-3)*.054*s,y+.053,z,.047*s,.035,(.49-.013*Math.abs(i))*s);
  for(let i=0;i<2;i++)box(iron,x,y+.084,z+(.11+i*.25)*s,.4*s,.03,.04*s);
  for(let i=0;i<9;i++){
   const a=i*Math.PI/8;
   box(i===4?brass:edge,x+.224*s*Math.cos(a),y+.034,z+(.451+.15*Math.sin(a))*s,.095*s,.127,.086*s)
  }
 }
 function house(x,y,z,w,d,h,r,k=tile){
  box(rock,x,y,z,w,d,h);box(basalt,x,y,z,w+.06,d+.06,.12);
  for(const a of [-1,1]){
   for(const b of [-1,1])box(red?dark:wood,x+a*(w/2-.018),y+b*(d/2-.018),z,.068,.068,h);
   for(let i=-1;i<=1;i++){
    box(dark,x+a*(w/2+.008),y+i*d*.27,z+h*.46,.034,.108,.209);
    box(glow,x+a*(w/2+.028),y+i*d*.27,z+h*.5,.016,.062,.14)
   }
   box(dark,x+a*w*.29,y+d/2+.019,z+h*.45,.104,.043,.211);
   box(glow,x+a*w*.29,y+d/2+.049,z+h*.5,.05,.02,.126)
  }
  for(let i=0;i<4;i++)for(let j=0;j<3;j++)for(const a of [-1,1]){
   const yy=y+(j-1)*d*.29+(i%2)*.061;
   box((i+j)%3?rock:basalt,x+w*.5*a,yy,z+.14+i*.071,.041,d*.275,.063);
  }
  for(const a of [-1,1]){
   beam(wood,[x+w*.49*a,y+d*.5+.054,z+.26],[x+w*.22*a,y+d*.5+.054,z+h-.03],.029);
   if(red)beam(edge,[x+.42*w*a,y+d*.49,z+h-.12],[x+.71*w*a,y+d*.65,z+h+.41],.052)
  }
  box(wood,x,y,z+h-.073,w+.086,d+.09,.088);
  for(let j=0;j<6;j++){
   const profile=t=>rect(x,y,z+h+r*t,(w+.2)*(1-t)+.07,d+.2-t*.23);
   ring(j%2?k:k===tile?ridge:oak,profile(j/6),profile((j+1)/6));
  }
  for(const a of [-1,1])for(let i=0;i<7;i++)for(let j=0;j<9;j++){
   const p=(u,v)=>[x+a*((1-v)*(w+.2)+.07)*.5,y+u*(d+.18-v*.23),z+h+r*v+.012];
   const u=(j-4.5+(i%2)*.19)/9;
   face((i*5+j*7)%6<3?k:k===tile?ridge:wood,p(u,i/7),p(u+.106,i/7),p(u+.106,(i+1)/7),p(u,(i+1)/7))
  }
  if(!red)box(basalt,x-w*.23,y-d*.21,z+h+r*.44,.14,.15,r*.66);
  box(brass,x,y,z+h+r,.094,d+.055,.053);
  for(const a of [-1,1])beam(edge,[x+a*(w/2+.087),y+d*.5+.115,z+h],[x,y+d*.5,z+h+r+.032],.032);
  door(x,y+d/2,z,Math.min(1,h*1.44,w*1.13))
 }
 function tower(x,y,z,r,h,cap=1){
  const n=red?8:12;
  cone(rock,x,y,z,r,r*.81,h,n);
  for(const [f,w] of [[0,1.09],[.15,1],[.76,.89],[.91,1.04],[1,1.09]])cone(f===1?edge:basalt,x,y,z+f*h,r*w,r*w,.055,n);
  for(let i=0;i<8;i++){
   const a=i*tau/8,X=x+r*.84*Math.sin(a),Y=y+r*.84*Math.cos(a);
   box(dark,X,Y,z+h*.53,.061,.062,h*.18);
   if(!cap)box(red?wood:edge,X,Y,z+h+.04,r*.4,r*.39,.126);
   if(red)cone(edge,X,Y,z+h*.86,.064,.003,r*.93,5)
  }
  for(let j=0;j<6;j++)for(let i=0;i<n;i++){
   const a=(i+j%2*.5)*tau/n,R=r*(1-.19*(j+.45)/6);
   const stone=(ang,l)=>[x+Math.sin(ang)*R,y+Math.cos(ang)*R,z+h*(j+l)/6];
   const k=(j*3+i*5)%8;
   face(k===1?basalt:k===4?edge:rock,stone(a,.04),stone(a+tau/n*.94,.04),stone(a+tau/n*.94,.91),stone(a,.91))
  }
  if(red)for(let i=0;i<5;i++){
   const a=i*tau/5;
   beam(0xe1cb9a,[x+r*Math.sin(a),y+r*Math.cos(a),z+h],[x+r*1.57*Math.sin(a),y+r*1.57*Math.cos(a),z+h+r*.91],r*.085)
  }
  if(cap){
   for(let j=0;j<5;j++)cone(j%2?ridge:tile,x,y,z+h+.05+j*r*.32,r*(1.24-j*.23),r*(.91-j*.226),r*.34,n);
   cone(brass,x,y,z+h+r*1.61,.061,.005,.193,6)
  }
 }
 function fence(x,y,w){
  for(let i=0;i<=6;i++)box(wood,x+w*(i/6-.5),y,.08,.056,.064,.35);
  for(const z of [.18,.32])box(oak,x,y,z,w+.08,.057,.049)
 }
 function wheel(x,y,z,r){
  const p=(a,l)=>[x+r*l*Math.cos(a),y,z+r*l*Math.sin(a)];
  for(let i=0;i<12;i++){
   const a=i*tau/12;
   beam(i%2?oak:wood,p(a,1),p(a+tau/12,1),.044);beam(wood,p(a,0),p(a,1),.022);
   if(type==='mill')box(iron,...p(a,1),.08,.23,.076)
  }
  box(brass,x,y+.051,z,.157,.162,.152)
 }
 function derrick(x,y,z,h){
  for(let j=0;j<4;j++){
   const p=(i,f)=>[x+Math.sin((i+.5)*tau/4)*(.64-.46*f),y+Math.cos((i+.5)*tau/4)*(.64-.46*f),z+h*f];
   beam(dark,p(j,0),p(j,1),.06);
   for(let i=0;i<4;i++){beam(oak,p(j,i/4),p(j+1,(i+1)/4),.026);beam(wood,p(j,i/4),p(j+1,i/4),.04)}
  }
  box(tile,x,y,z+h,.48,.48,.134);beam(iron,[x-.46,y,z+h+.1],[x+.5,y,z+h+.2],.045)
 }
 const fortified=['wall','gate'].includes(type),port=['rig','dock'].includes(type);
 const depth=fortified?.65:1.86;
 box(basalt,0,0,.01,2.34,depth,.12);
 for(let i=0;i<12;i++)box(port?wood:i%3?rock:edge,(i-5.5)*.192,0,.13,.184,depth-.02,.051);
 if(stage<3){
  for(let i=0;i<stage+1;i++)for(let j=-1;j<=1;j++)for(const v of [-1,1]){
   box(i%2?rock:basalt,j*.63,v*depth*.35,.18+i*.16,.613,.208,.15);
   if(stage>0)box(wood,j*.63,v*depth*.35,.21,.088,.088,stage*.66)
  }
  if(stage>0)for(const v of [-1,1]){
   beam(oak,[-.89,v*depth*.35,.22],[.84,v*depth*.35,stage*.63],.049);
   box(wood,0,v*depth*.35,stage*.62,2,.14,.09);
   if(stage===2)for(let j=-1;j<=1;j++)beam(wood,[j*.63,v*depth*.35,1.49],[j*.63,0,2.04],.059)
  }
 }else switch(type){
  case 'wall':
   box(basalt,0,0,.16,2.34,.65,1.1);
   for(let j=0;j<4;j++)for(let i=-2;i<=2;i++)
    box((i+j+4)%3?rock:basalt,i*.46,0,.19+j*.269,.44,.74,.252);
   box(edge,0,0,1.26,2.38,.82,.126);
   for(let i=-2;i<=2;i++){
    box(rock,i*.48,0,1.38,.28,.7,.36);
    if(red)cone(edge,i*.48,0,1.74,.13,.005,.34,5)
   }
   box(tile,0,.39,.63,2.31,.042,.108);break;
  case 'gate':
   for(const a of [-1,1]){
    box(rock,a*.87,0,.12,.55,.76,1.92);
    for(const z of [.18,1,1.85])box(edge,a*.87,0,z,.62,.86,.097);
    cone(tile,a*.87,0,2.04,.61,.024,.75,4);
    cone(brass,a*.87,0,2.79,.07,.003,.19)
   }
   if(!open){
    for(let i=-3;i<=3;i++)box(i%2?wood:dark,i*.165,0,.17,.159,.42,1.37);
    for(const z of [.43,1.14])box(iron,0,.23,z,1.21,.087,.121)
   }
   box(rock,0,0,1.52,1.4,.62,.42);
   for(let i=-3;i<=3;i++)box(iron,i*.174,.256,open?1.39:.16,.046,.052,open?.21:1.48);
   box(tile,0,0,1.96,1.4,.76,.13);
   box(open?0x83d078:brass,0,.36,1.6,.27,.08,.29);break;
  case 'hall':
   house(0,-.17,.18,1.5,1.23,.63+age*.16,.51);
   for(const a of [-1,1]){
    tower(a*.87,.61,.18,.327,.72+age*.17,age>1);
    if(age>1)tower(a*.75,-.63,.18,.32,1.02+age*.19,age===3);
    if(red)for(let i=0;i<3;i++)beam(edge,[a*.82,.37*i-.52,.46],[a*1.31,.37*i-.54,1.04],.07)
   }
   box(rock,0,.6,.18,1.28,.36,.65);door(0,.79,.18,1.03);
   for(let j=-3;j<=3;j++)box(edge,j*.166,.73,.84,.108,.137,.154);
   if(age===3)tower(0,-.24,1.3,.42,1.07);
   pole(0,-.24,age===3?3.07:1.32+age*.16,.86);break;
  case 'tower':
   tower(0,0,.18,.76,2.33,false);pole(0,0,2.54,1.3);door(0,.71,.18,1.2);break;
  case 'barracks':
   house(-.12,-.28,.18,1.65,1,.83,.51);
   for(const a of [-1,1])tower(a*.88,.55,.18,.31,.82,0);
   fence(0,.81,1.11);pole(.65,-.27,1.49);break;
  case 'farm':
   house(-.37,-.14,.18,1.18,1.11,.71,.62,red?tile:oak);
   for(let j=0;j<4;j++)for(let i=0;i<7;i++)cone((i+j)%3?0xc59839:0xe6bc57,.42+j*.185,-.64+i*.21,.18,.074,.037,.24+.09*(i%2),5);
   fence(.65,.82,.9);break;
  case 'mill':
   house(-.35,-.19,.18,1.21,1.1,.98,.54);wheel(.57,.55,.81,.633);
   for(let j=0;j<4;j++)beam(oak,[.33,-.7+j*.19,.3],[1.04,-.7+j*.19,.3],.09);break;
  case 'forge':
   house(.19,-.18,.18,1.39,1.18,.79,.44);
   box(basalt,-.63,.04,.18,.64,.85,1.36);box(iron,-.63,.07,1.49,.49,.52,.57);
   box(edge,-.63,.07,2.05,.58,.63,.132);box(dark,-.63,.48,.22,.46,.076,.49);
   for(let j=-2;j<=2;j++)box(glow,-.63+j*.072,.531,.232,.046,.03,.34-.06*Math.abs(j));break;
  case 'stable':
   house(-.32,-.31,.18,1.46,.96,.77,.42,wood);
   fence(.03,.79,1.98);fence(.73,-.27,.64);
   for(const x of [-.53,.08,.71]){
    box(wood,x,.27,.42,.28,.61,.31);box(oak,x,.52,.58,.227,.219,.392);
    box(wood,x,.642,.832,.214,.235,.162);
    for(const a of [-1,1])for(const b of [-1,1])box(dark,x+a*.09,.27+b*.19,.18,.076,.078,.29)
   }break;
  case 'workshop':
   house(-.39,-.28,.18,1.14,1,.86,.52);
   wheel(-.76,.56,.58,.39);wheel(.41,.45,.7,.48);
   beam(wood,[.44,.21,.24],[.91,-.2,1.82],.088);box(iron,.91,-.2,1.83,.447,.385,.21);break;
  case 'shrine':
   house(0,0,.18,1.08,1.38,1.08,.73);
   for(const a of [-1,1])tower(a*.71,.31,.18,.29,1.38);
   tower(0,-.43,1.22,.333,1.06);
   cone(red?0xff7340:0x60e3ff,0,.73,1.1,.156,.011,.32,6);break;
  case 'aerie':
   tower(0,0,.18,.62,1.38,0);
   for(let j=0;j<3;j++)cone(j%2?oak:wood,0,0,1.59+j*.128,.77+.14*j,.94+.14*j,.16,13);
   for(let i=0;i<19;i++){
    const a=i*tau/19;beam(i%2?wood:dark,[.75*Math.sin(a),.75*Math.cos(a),1.96],[1.12*Math.sin(a+.48),1.12*Math.cos(a+.48),2.13+i%3*.063],.064)
   }
   for(let i=-1;i<=1;i++)cone(edge,i*.33,0,1.93,.184,.052,.428,7);
   pole(-.73,0,1.92);break;
  case 'dock':
   house(-.41,-.33,.18,1.095,.88,.61,.54);
   for(let i=0;i<5;i++)for(const a of [-1,1])cone(wood,a*1.08,(i-2)*.41,0,.068,.071,.44);
   beam(wood,[.64,.03,.18],[.64,.03,1.66],.061);
   beam(oak,[.64,.02,1.5],[.64,.91,1.83],.057);beam(iron,[.64,.91,1.83],[.64,.91,.7],.016);
   box(wood,.64,.87,.36,.4,.34,.34);break;
  case 'rig':pole(.37,.37,.19);derrick(0,0,.18,1.86);break;
  case 'refinery':
   house(-.42,-.2,.18,1.03,1,.72,.53);
   for(let j=0;j<2;j++){
    cone(iron,.593,j*.813-.42,.18,.411,.406,1.02);
    cone(brass,.593,j*.813-.42,1.2,.421,.137,.232);
    for(const z of [.26,.92])cone(wood,.593,j*.813-.42,z,.439,.439,.082)
   }
   cone(basalt,-.72,-.46,.2,.211,.181,1.98);break;
  default:throw Error('Unknown structure '+type)
 }
 if(stage===3&&!fortified&&!port){
  for(const a of [-1,1]){
   for(let j=0;j<7;j++){
    const x=a*(.95+.077*Math.sin(j*4)),y=.84-j*.256;
    cone(j%2?basalt:rock,x,y,.072,.178,.091,.144+.054*Math.sin(j*14),6)
   }
   for(let j=0;j<3;j++)box(j%2?edge:basalt,a*(.41+.179*j),.923,.035,.184,.154,.173)
  }
 }
 const size=1+groups.reduce((sum,g)=>sum+5+g.v.length*6+g.f.length,0);
 const data=new Int32Array(size),floats=new Float32Array(data.buffer);let i=0;
 data[i++]=groups.length;
 for(const {k,v,f} of groups){
  if(v.length>1600||f.length>12000)throw Error('Structure exceeds raster capacity');
  data.set([0,v.length,f.length/3,0,(k>>16)|(k&0xff00)|((k&255)<<16)|((k===glow?2:k===brass||k===iron?1:0)<<24)],i);i+=5;
  for(const p of v){floats.set(p,i);i+=6}
  data.set(f,i);i+=f.length
 }
 return new Uint8Array(data.buffer)
}
