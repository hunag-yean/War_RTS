// Reproducible in-engine capture, using the actual renderer, deployment and fog.
const fs=require('fs'),{createCanvas,loadImage}=require('@napi-rs/canvas');
globalThis.document={createElement:()=>createCanvas(1,1)};
(async()=>{
 const {Game}=await import('../dist/engine.js'),{render,terrain}=await import('../dist/render.js');
 const {art}=await import('../dist/atlas.js'),{postAtFord}=await import('../dist/ford.js');
 for(const name of fs.readdirSync('dist/art'))if(name.endsWith('.webp'))art[name.slice(0,-5)]=await loadImage('dist/art/'+name);
 const {pitch}=await import('../dist/depth.js');
 art.ready=true;art.relief=!process.argv.includes('flat');
 const g=new Game('normal',()=>{},()=>{},process.argv.includes('red'),true,'valley',false,!process.argv.includes('compact'),true);
 const group=postAtFord(g),home=process.argv.includes('home');
 const w=+(process.argv[3]||1600),h=Math.round(w*.65),cv=createCanvas(w,h),c=cv.getContext('2d');
 const width=home?21:16.8,height=width*h/w/pitch();
 const v={x:(home?g.bases[0]+14:g.dx+24.55)-width/2,y:g.dy+(home?16.4:13.28)-height/2,scale:w/(width*32),time:g.t,width,height,fast:false};
 render(c,g,terrain(g),v,home?[]:process.argv.includes('all')?group:[group[0]],null,null,null,{x:0,y:0});
 fs.writeFileSync(process.argv[2],cv.toBuffer('image/png'))
})().catch(err=>{console.error(err);process.exitCode=1})
