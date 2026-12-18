// Pack the renderer's RGBA framebuffer tightly with a two-pixel gutter.
const fs=require('node:fs'),{createCanvas,ImageData}=require('@napi-rs/canvas');
const root=process.argv[2],idx={};
const names=['guard','raiderR','ranger','spearR','cyclopsR','rider','hero','heroR','cleric','shamanR','worker','workerR'];
const plate=createCanvas(1280,12*124),b=plate.getContext('2d');
b.fillStyle='#41483f';b.fillRect(0,0,1280,plate.height);
for(const [j,name] of names.entries()){
 const fname=root+'/'+name+'.rgba';
 if(!fs.existsSync(fname))throw Error('Missing '+fname);
 const pixels=fs.readFileSync(fname);
 const d=pixels.length===192*192*192*4?1:2,L=192*d;const groups=[];let clips=0;
 for(let i=0;i<192;i++){
  const a=new Uint8ClampedArray(pixels.buffer,pixels.byteOffset+i*L*L*4,L*L*4);
  let x1=L,y1=L,x2=0,y2=0;
  for(let r=0;r<L;r++)for(let c=0;c<L;c++)if(a[(r*L+c)*4+3]>0){
   x1=Math.min(x1,c);x2=Math.max(x2,c);y1=Math.min(y1,r);y2=Math.max(y2,r)
  }
  if(x1<=2||x2>=L-3||y1<=2||y2>=L-3)clips++;
  const cv=createCanvas(L,L);cv.getContext('2d').putImageData(new ImageData(a,L,L),0,0);
  const slot=[0,1,2,3,4,5,6,7,12*8+1,15*8+1].indexOf(i);
  if(slot>=0)b.drawImage(cv,slot*128-32,j*124-36,192,192);
  groups.push({i,cv,x1,y1,w:x2-x1+1,h:y2-y1+1})
 }
 let x=2,y=2,h=0;
 const key='forge'+j;idx[name]={key,d,cuts:[]};
 for(const o of groups.sort((a,b)=>b.h-a.h)){
  if(x+o.w>1536*d-2){x=2;y+=h+4;h=0}
  o.x=x;o.y=y;idx[name].cuts[o.i]=[x,y,o.w,o.h,o.x1-96*d,o.y1-134*d];x+=o.w+4;h=Math.max(h,o.h)
 }
 const cv=createCanvas(1536*d,y+h+2),c=cv.getContext('2d');
 for(const p of groups)c.drawImage(p.cv,p.x1,p.y1,p.w,p.h,p.x,p.y,p.w,p.h);
 fs.writeFileSync('dist/art/'+key+'.webp',cv.toBuffer('image/webp',91));
 if(clips)throw Error('Edge clipping for '+name);console.log(name,clips,'clipped frames',cv.height)
}
fs.writeFileSync(root+'/roster.png',plate.toBuffer('image/png'));
if(Object.keys(idx).length===12)fs.writeFileSync('dist/forged.js','// Blender model-space anchor offsets in pixels. See studio/foundry.\nexport const forged='+JSON.stringify(idx)+';\n')
