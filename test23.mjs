import assert from 'node:assert/strict';
import {Game} from './dist/engine.js';
import {serialize,portable} from './dist/saves.js';
for(const shape of ['box','line','wedge']){
 const g=new Game('normal',undefined,undefined,false,false,'valley',false,true,true);
 g.formationStyle=shape;g.ai=()=>{};
 const group=[];
 for(let i=0;i<9;i++)group.push(g.addUnit(0,i<3?'ranger':'guard',41.5+i%3,28.5+Math.floor(i/3)*2));
 g.formation(group,{x:62.5,y:30.5});
 assert.equal(new Set(group.map(u=>g.cell(u.goal.x,u.goal.y))).size,9);
 assert(group.every(u=>u.path.length&&!g.blocked(u.goal.x,u.goal.y)));
 const clone=portable(serialize(g,{selection:[],groups:{},center:{x:49,y:31},zoom:1,speed:1},1)).game;
 assert.equal(clone.formationStyle,shape);
 for(let i=0;i<900;i++)g.step(1/30);
 assert(group.every(u=>u.x>55),shape+' crossing')
}
const g=new Game('hard');g.nextRaid=0;
for(let i=0;i<5;i++)g.addUnit(1,'raider',35+i,16.5);
g.ai();
const order=g.tactics.orders[0],u=g.units.find(u=>u.id===order.id);
u.hp=1;u.x=25.5;u.y=13.5;g.t=1;g.ai();assert(u.regrouped);
console.log('Three formations crossed, saved and restored. AI withdrew.')
