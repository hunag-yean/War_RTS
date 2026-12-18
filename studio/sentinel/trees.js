// Generate actual indexed Wood and foliage meshes in Moon Gate's Part format.
// Model coordinates are Z-up. Every limb has a tapered cross section in 3D.
export function grow(kind,seed,snow){
 let state=seed+7717*kind+1361;
 const rand=()=>((state=Math.imul(1664525,state)+1013904223>>>0)/4294967296);
 const tau=2*Math.PI,parts=[],batches=new Map();
 const polar=(p,a,r,z)=>[p[0]+Math.cos(a)*r,p[1]+Math.sin(a)*r,p[2]+z];
 const add=(a,b,k)=>a.map((x,i)=>x+b[i]*k);
 const cross=([a,b,c],[d,e,f])=>[b*f-c*e,c*d-a*f,a*e-b*d];
 const unit=a=>a.map(x=>x/Math.hypot(...a));
 function batch(color){
  let part=batches.get(color);
  if(!part||part.v.length>1500){
   part={color,v:[],f:[]};parts.push(part);batches.set(color,part)
  }
  return part
 }
 function tube(p,q,r,s,n=7,color=0x765139){
  const axis=unit(add(q,p,-1)),x=unit(cross(axis,Math.abs(axis[0])<.9?[1,0,0]:[0,1,0])),y=cross(x,axis);
  const {v,f}=batch(color),i=v.length;
  for(let j=0;j<n;j++){
   const a=tau*j/n,d=add(add([0,0,0],x,Math.cos(a)),y,Math.sin(a));
   v.push(add(p,d,r*(.9+rand()*.2)),add(q,d,s));
   const u=i+2*j,w=i+2*((j+1)%n);
   f.push(u,u+1,w,w,u+1,w+1)
  }
 }
 const pine=kind===2,root=[0,0,0],base=[-.065,.03,.77],fork=[.06,.02,1.29];
 const leaf=[[0x273c27,0x3f502c,0x627039,0x848941,0xa5a24d],
 [0x71321a,0x92421d,0xb05d20,0xc38230,0xe2a146],
 [0x163a31,0x215043,0x306448,0x4d8057,0x80a463],
 [0x1d3427,0x334c31,0x4a6036,0x647640,0x8e9149]][kind];
 const tone=k=>leaf[Math.min(4,Math.max(0,Math.floor(k)))];
 for(let j=0;j<9;j++){
  const a=tau*j/9,p=polar(root,a,.265+rand()*.17,.022);
  tube([0,0,.22],p,.108,.016,6,j%2?0x865335:0x563722)
 }
 tube(root,base,.235,.14,11,0xa06a40);tube(base,fork,.153,.12,10,0x976544);
 tube(fork,[0,0,pine?3.42:2.72],.123,.026);
 function tuft(p,r,k){
  // Lobed core, plus folded leaf sprays following its surface normals.
  const {v,f}=batch(tone(k)),start=v.length;
  for(let i=0;i<5;i++)for(let j=0;j<9;j++){
   const a=(j+.4*(i%2))*tau/9,b=Math.PI*(i/4-.5);
   v.push(polar(p,a,r*Math.cos(b)*(.82+.28*rand()),.79*r*Math.sin(b)));
   if(i){
    const u=start+i*9+j,w=start+i*9+(j+1)%9;
    f.push(u-9,w-9,u,w-9,w,u)
   }
  }
  for(let j=0;j<125;j++){
   const a=tau*rand(),z=rand()*1.6-.62,l=r*(.105+rand()*.19);
   const t=polar(p,a,r*Math.sqrt(1-z*z)*(.83+.23*rand()),z*r*.81);
   const b=batch(tone(k+z*.96+rand()*1.8-.73)),i=b.v.length;
   b.v.push(polar(t,a,-l*.6,l*.26),polar(t,a+1.57,l*.52,0),polar(t,a,l,-l*.46),polar(t,a-1.57,l*.58,-l*.21),polar(t,a,l*.24,l*.32));
   b.f.push(i,i+1,i+4,i+1,i+2,i+4,i+2,i+3,i+4,i+3,i,i+4)
  }
 }
 if(!pine){
  for(let j=0;j<12;j++){
   const a=j*2.399+.45*rand(),level=j/12;
   const elbow=polar(fork,a,.46-level*.21,.02+level*.88);
   const end=polar(elbow,a+.42*rand(),.49-level*.32,.39+rand()*.32);
   tube(j<4?base:fork,elbow,.095,.067);tube(elbow,end,.071,.025,6,0x895232);
   const side=polar(elbow,a-1,.34,.29);tube(elbow,side,.05,.017,5);
   tuft(end,.42+.14*rand(),1.08+level*1.84);tuft(side,.32,1+level*1.42)
  }
  tuft([0,0,2.69],.51,3)
 }else{
  for(let layer=0;layer<10;layer++){
   const z=1.09+layer*.248,r=(1-layer*.087)*.85;
   for(let j=0;j<10;j++){
    const a=j*tau/10+layer*2.4+rand()*.18,origin=[0,0,z];
    const end=polar(origin,a,r*(.84+.31*rand()),-.26*r);
    tube(origin,end,.044,.008,4);
    for(let i=0;i<8;i++){
     const l=.19+i*.1,b=add(origin,add(end,origin,-1),l);
     const width=(1.18-l)*r*.43;
     const top=polar(b,a,-.18*r,width+.07);
     for(const side of [-1,1]){
      const part=batch(snow&&i>0&&rand()>.32?[0x7793a6,0xabc1cd,0xe0e7e0][Math.floor(rand()*3)]:tone(layer*.19+rand()*2));
      const n=part.v.length;
      part.v.push(top,polar(b,a+1.1*side,width,.013),polar(b,a+.5*side,.23*r,-.08),polar(b,a,.12*r,.06));
      part.f.push(n,n+1,n+3,n+1,n+2,n+3)
     }
    }
   }
  }
 }
 const words=1+parts.reduce((sum,p)=>sum+5+p.v.length*6+p.f.length,0);
 const data=new Int32Array(words),floats=new Float32Array(data.buffer);let i=0;
 data[i++]=parts.length;
 for(const {color,v,f} of parts){
  if(v.length>1600||f.length>12000)throw Error('Tree batch exceeds raster capacity');
  data.set([0,v.length,f.length/3,0,(color>>16)|(color&0xff00)|((color&255)<<16)],i);i+=5;
  for(const p of v){floats.set(p,i);i+=6}
  data.set(f,i);i+=f.length
 }
 return new Uint8Array(data.buffer)
}
