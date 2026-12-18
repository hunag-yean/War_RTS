// Reproducible battle capture at 30 Hz, without HUD. No game-state shortcuts.
const fs=require('node:fs'),{createCanvas,loadImage}=require('@napi-rs/canvas'),{spawn}=require('node:child_process'),{once}=require('node:events');

(async()=>{
 await import('../dist/realm.min.js');await MoonGate.init();globalThis.document={createElement:()=>createCanvas(1,1)};
 const {Game}=await import('../dist/engine.js'),{render,terrain}=await import('../dist/render.js');
 const {art}=await import('../dist/atlas.js'),{postAtFord}=await import('../dist/ford.js');
 const {pitch}=await import('../dist/depth.js');
 const file=process.argv[2],video=file.endsWith('.mp4'),red=process.argv.includes('--red'),events=[];
 for(const name of fs.readdirSync('dist/art'))if(name.endsWith('.webp'))art[name.slice(0,-5)]=await loadImage('dist/art/'+name);
 Object.assign(art,{ready:true,realm:!process.argv.includes('--old'),forge:true,stoneD:false,cinema:process.argv.includes('--clean')});
 const g=new Game('normal',undefined,e=>{if(e.x&&Math.abs(e.x-g.dx-24.55)<10)events.push({...e,time:g.t,actor:e.actor?.type||e.actor,target:undefined,source:undefined,unit:undefined})},red,true,'valley',false,true,true);
 const squad=postAtFord(g),bg=terrain(g),w=+process.argv[3]||1280,h=Math.round(w*9/16);
 const cv=createCanvas(w,h),c=cv.getContext('2d'),width=+process.argv[4]||16.7,height=width*h/w/pitch();
 const v={x:g.dx+24.55-width/2,y:g.dy+12.96-height/2,scale:w/(width*32),time:g.t,width,height,fast:false};
 if(process.argv.includes('--base')){v.x=g.bases[0]+15.6-width/2;v.y=g.dy+16.7-height/2}
 const max=video?396:+process.argv[5]||0;
 let ff;
 if(video)ff=spawn('ffmpeg',['-hide_banner','-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgba','-s',w+'x'+h,'-r','30','-i','pipe:0','-pix_fmt','yuv420p','-c:v','libx264','-threads','4','-preset','veryfast','-crf','16','-movflags','+faststart',file],{stdio:['pipe','inherit','inherit']});
 for(let i=0;i<=max;i++){
  if(i===36)g.formation(squad,{x:g.dx+29.5,y:g.dy+13.5},true);
  if(i>0)g.step(1/30);
  if(i!==max&&!video)continue;
  v.time=g.t;
  if(process.argv.includes('--cached'))MoonGate.beginFrame(art,0);
  render(c,g,bg,v,art.cinema?[]:squad.filter(u=>u.hp>0),null,null,null,{x:0,y:0});
  if(video&&!ff.stdin.write(cv.data()))await once(ff.stdin,'drain')
 }
 if(video){ff.stdin.end();const [code]=await once(ff,'exit');if(code)throw Error('ffmpeg '+code);
  fs.writeFileSync(file+'.json',JSON.stringify(events.map(e=>[e.time,e.kind,e.cue,e.actor,e.heavy,e.x-g.dx,e.y-g.dy])));console.log('Events',events.length)
 }else fs.writeFileSync(file,cv.toBuffer('image/png'))
})().catch(e=>{console.error(e);process.exitCode=1})
