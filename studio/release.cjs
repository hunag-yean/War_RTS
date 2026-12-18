// Capture a genuine frame of Chapter III without browser chrome.
const {createCanvas,loadImage}=require('@napi-rs/canvas'),fs=require('node:fs');
globalThis.document={createElement:()=>createCanvas(1,1)};
(async()=>{
 const {Game}=await import('../dist/engine.js'),{render,terrain}=await import('../dist/render.js'),{art}=await import('../dist/atlas.js');
 for(const name of fs.readdirSync('dist/art/'))if(name.endsWith('.webp'))art[name.slice(0,-5)]=await loadImage('dist/art/'+name);
 art.ready=true;
 const g=new Game('normal',undefined,undefined,false,false,'valley',3);
 const u=g.units.find(u=>!u.team&&u.type==='tanker'),dock=g.buildings.find(b=>b.id===g.mission.dock);
 g.dispatch();g.gather(u,g.nearestResource(u,'oil'));
 const ships=()=>g.units.filter(o=>!o.team&&o.type==='warship');
 let orders=0;
 for(let n=0;n<30*(+process.argv[3]||33)&&!g.end;n++){
  if(n%15===0&&orders<2&&g.train(dock,'warship'))orders++;
  if(n%15===0)for(const ship of ships()){
   const enemy=g.units.find(e=>g.mission.raiders.includes(e.id)&&g.visible(e));
   if(enemy&&ship.target!==enemy)g.attack(ship,enemy)
  }
  g.step(1/30)
 }
 const cv=createCanvas(1440,810),c=cv.getContext('2d'),v={x:5.9,y:6.72,width:26.4,height:14.85,scale:45/26.4,time:g.t,fast:false};
 render(c,g,terrain(g),v,ships(),null,null,null,{x:0,y:0});
 fs.writeFileSync(process.argv[2]||'blacktide.png',cv.toBuffer('image/png'))
})().catch(e=>{console.error(e);process.exitCode=1})
