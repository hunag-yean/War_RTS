import {Game} from '../dist/engine.js';
import {performance} from 'node:perf_hooks';
import assert from 'node:assert/strict';
for(const n of [24,120,240]){
 const g=new Game('normal',undefined,undefined,true,true,'valley',false,true,true);
 g.ai=()=>{};
 for(let x=14;x<45&&g.units.length<n;x++)for(let y=28;y<42&&g.units.length<n;y++){
  if(g.blocked(x,y)||g.units.some(u=>Math.hypot(u.x-x-.5,u.y-y-.5)<.8))continue;
  const u=g.addUnit(0,'raider',x+.5,y+.5);g.move(u,62.5,30.5)
 }
 assert.equal(g.units.length,n);
 const started=performance.now();
 for(let i=0;i<300;i++)g.step(1/30);
 const elapsed=performance.now()-started;
 assert(g.corps.scans>0&&g.searches>0);assert(g.units.every(u=>!g.nav(u.type).blocked(u.x,u.y)));
 console.log(n,'units, 300 simulation ticks without AI or rendering, mean', (elapsed/300).toFixed(2),'ms/tick,',g.corps.scans,'spatial queries,',g.searches,'land paths')
}
