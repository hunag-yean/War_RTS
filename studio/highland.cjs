// Optional importer. The compiled atlases and rectangle tables ship with the game.
// node studio/highland.cjs /path/to/source-pngs (musterD.png, nobles.png, aides.png, groves.png, walls.png, faces.png, highland.png, pass.png, works.png, ridge.png, ridgeHero.png, ridgeAid.png, ridgeSky.png, ridgeSea.png)
const fs=require('node:fs'),path=require('node:path');
const {createCanvas,loadImage}=require('@napi-rs/canvas');
const folder=process.argv[2];
const layouts={musterD:[5,4],nobles:[5,4],aides:[5,4],groves:[4,3],walls:[4,4],works:[4,4],faces:null,highland:null,pass:null,ridge:[6,4],ridgeHero:[6,4],ridgeAid:[6,4],ridgeSky:[6,4],ridgeSea:[5,4]};
function bounds(pixels,w,h,cols,rows){
 const cells=[];
 const occupied=(x,y)=>pixels[(y*w+x)*4+3]>115;
 const gap=(v,r,cost)=>{
  let best=Infinity,k=Math.round(v);
  for(let i=Math.round(v-r);i<=v+r;i++){
   const value=cost(i)*10+Math.abs(i-v)*.11;
   if(value<best){best=value;k=i}
  }
  return k
 };
 for(let j=0;j<rows;j++){
  const edges=[0];
  for(let n=1;n<cols;n++)edges.push(gap(w*n/cols,w/cols*.23,x=>{
   let count=0;for(let y=Math.floor((j+.06)*h/rows);y<(j+.94)*h/rows;y++)count+=occupied(x,y);
   return count
  }));
  edges.push(w);
  for(let i=0;i<cols;i++){
   const l=edges[i],r=edges[i+1],line=k=>gap(h*k/rows,h/rows*.18,y=>{
    let count=0;for(let x=l;x<r;x++)count+=occupied(x,y);return count
   });
   const top=j===0?0:line(j),bottom=j===rows-1?h:line(j+1);
   let x0=r,x1=l,y0=bottom,y1=top;
   for(let y=top;y<bottom;y++)for(let x=l;x<r;x++)if(occupied(x,y)){
    x0=Math.min(x,x0);x1=Math.max(x,x1);y0=Math.min(y,y0);y1=Math.max(y,y1)
   }
   const a=Math.max(l,x0-2),b=Math.max(top,y0-2);
   cells.push([a,b,Math.min(r,x1+3)-a,Math.min(bottom,y1+3)-b])
  }
 }
 return cells
}
(async()=>{
 const tables={};
 for(const [name,layout] of Object.entries(layouts)){
  let file=path.join(folder,name+'.png');if(!fs.existsSync(file))continue;
  let img=await loadImage(file),w=img.width,h=img.height,canvas=createCanvas(w,h),ctx=canvas.getContext('2d');
  ctx.drawImage(img,0,0);
  if(layout){
   const rgba=ctx.getImageData(0,0,w,h);
   if(name==='ridgeAid')for(let i=3;i<rgba.data.length;i+=4){
    const data=rgba.data;
    if(data[i]<239&&data[i-3]>190&&data[i-2]>184&&data[i-1]>180)data[i]=0;
    else data[i]=Math.max(0,Math.min(255,(data[i]-219)*9))
   }
   tables[name]=bounds(rgba.data,w,h,...layout);
   if(name==='ridgeAid'){tables[name][4]=[1090,25,165,222];tables[name][3]=[789,42,293,201]}
   // The chieftain's axe projects into the next grid column above the rear cape.
   if(name==='nobles'){
    tables[name][8]=[833,292,338,252];
    tables[name][9]=[1143,281,254,278]
   }
   // Remove faint alpha noise in the sprite gutters before texture compression.
   for(let i=3;i<rgba.data.length;i+=4)if(rgba.data[i]<50)rgba.data[i]=0;
   ctx.putImageData(rgba,0,0);
  }
  fs.writeFileSync('dist/art/'+name+'.webp',canvas.toBuffer('image/webp',name==='highland'?88:94));
 }
 if(Object.keys(tables).length===11)fs.writeFileSync('dist/highland.js','// Packed by studio/highland.cjs\nexport const cells='+JSON.stringify(tables,null,0)+';\n');
 else console.log('Missing sheets',Object.keys(layouts).filter(k=>!fs.existsSync(path.join(folder,k+'.png'))));
})().catch(e=>{console.error(e);process.exit(1)})
