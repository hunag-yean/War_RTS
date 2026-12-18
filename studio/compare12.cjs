// Same game instance, same camera centre and horizontal scale, same selection.
const fs=require('node:fs'),{createCanvas,loadImage}=require('@napi-rs/canvas');
globalThis.document={createElement:()=>createCanvas(1,1)};
(async()=>{
 const {Game}=await import('../dist/engine.js'),{render,terrain}=await import('../dist/render.js');
 const {art}=await import('../dist/atlas.js'),{postAtFord}=await import('../dist/ford.js');
 const {pitch}=await import('../dist/depth.js');
 for(const name of fs.readdirSync('dist/art'))if(name.endsWith('.webp'))art[name.slice(0,-5)]=await loadImage('dist/art/'+name);
 art.ready=true;
 const g=new Game('normal',undefined,undefined,false,true,'valley',false,true,true);
 const squad=postAtFord(g),bg=terrain(g);
 const w=+(process.argv[3]||1120),h=Math.round(w*.64),k=w/1120,bar=Math.round(k*81),pad=Math.round(k*7);
 const output=createCanvas(w*2+pad,h+bar),ctx=output.getContext('2d');
 ctx.fillStyle='#131b20';ctx.fillRect(0,0,output.width,output.height);
 for(const [index,caption] of ['D 原版　平面俯視','2.5D　斜俯視'].entries()){
  const left=index*(w+pad);
  art.relief=index===1;
  const cv=createCanvas(w,h),c=cv.getContext('2d'),width=14.85,height=width*h/w/pitch();
  const v={x:g.dx+24.55-width/2,y:g.dy+13.08-height/2,scale:w/(width*32),time:g.t,width,height,fast:false};
  render(c,g,bg,v,squad,null,null,null,{x:0,y:0});
  ctx.drawImage(cv,left,bar);
  ctx.fillStyle=index?'#f5d397':'#e6e1d9';ctx.font='bold '+Math.round(35*k)+'px "Noto Serif CJK TC",serif';ctx.textAlign='left';
  ctx.fillText(caption,left+30*k,54*k);
  ctx.textAlign='right';ctx.font=Math.round(22*k)+'px "Noto Serif CJK TC",serif';
  ctx.fillStyle='#c3bba9';ctx.fillText('王國邊境    /    灰石谷北橋',left+w-30*k,52*k);
  ctx.fillStyle=index?'#ccaa62':'#768186';ctx.fillRect(left,bar-4*k,w,4*k)
 }
 fs.writeFileSync(process.argv[2],output.toBuffer('image/png'))
})().catch(e=>{console.error(e);process.exitCode=1})

