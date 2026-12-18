import './kit.js';
const {Star,RBush,ecs,State,StateMachine}=globalThis.KF;
// Each navigation domain owns its grid. Rows are views of the live occupancy
// array, so a felled tree, new tower or depleted oil well is visible immediately.
const solvers=new WeakMap();
export function singlePath(g,start,n,penalty){
 if(!(n>=0&&n<g.solid.length)||g.solid[n])return [];
 let entry=solvers.get(g);
 if(!entry||entry.solid!==g.solid){
  const solver=new Star();
  solver.enableSync();solver.enableDiagonals();solver.disableCornerCutting();
  solver.setGrid(Array.from({length:g.H},(_,y)=>g.solid.subarray(y*g.W,(y+1)*g.W)));
  solver.setAcceptableTiles([0]);entry={solver,solid:g.solid};solvers.set(g,entry)
 }
 const s=entry.solver;s.removeAllAdditionalPointCosts();
 if(penalty)for(let i=0;i<penalty.length;i++)if(penalty[i])s.setAdditionalPointCost(i%g.W,Math.floor(i/g.W),1+penalty[i]);
 let result;
 s.findPath(Math.floor(start.x),Math.floor(start.y),n%g.W,Math.floor(n/g.W),p=>{result=p});
 s.calculate();g.searches=(g.searches||0)+1;
 return result?result.slice(1).map(p=>({x:p.x+.5,y:p.y+.5})):[]
}
// Keep the save format independent of internal ECS ids. Stable insertion order
// is important when two opponents stand at exactly the same distance.
export class Battalion{
 constructor(){
  this.world=ecs.createWorld();this.position={x:[],y:[]};this.mobile={};
  this.ids=new Map();this.body=[];this.tree=new RBush();this.scans=0
 }
 sync(g){
  const {world,position,mobile,ids,body}=this,all=g.units.concat(g.buildings);
  const keep=new Set(all);
  for(const [o,id] of ids)if(!keep.has(o)){
   ecs.removeEntity(world,id);ids.delete(o);body[id]=null
  }
  for(let i=0;i<all.length;i++){
   const o=all[i];let id=ids.get(o);
   if(id===undefined){
    id=ecs.addEntity(world);ids.set(o,id);ecs.addComponent(world,id,position);
    if(o.kind==='unit')ecs.addComponent(world,id,mobile);
    body[id]={o}
   }
   position.x[id]=o.x;position.y[id]=o.y;body[id].order=i
  }
  const boxes=[];
  for(const id of ecs.query(world,[position])){
   const b=body[id],o=b.o,w=o.kind==='building'?o.w/2:0,h=o.kind==='building'?o.h/2:0;
   b.minX=position.x[id]-w;b.maxX=position.x[id]+w;
   b.minY=position.y[id]-h;b.maxY=position.y[id]+h;boxes.push(b)
  }
  this.tree.clear().load(boxes);
  return Array.from(ecs.query(world,[position,mobile]),id=>body[id]).sort((a,b)=>a.order-b.order).map(b=>b.o)
 }
 nearby(o,r){
  this.scans++;
  return this.tree.search({minX:o.x-r,minY:o.y-r,maxX:o.x+r,maxY:o.y+r}).sort((a,b)=>a.order-b.order).map(b=>b.o)
 }
 moved(o){
  const id=this.ids.get(o),b=this.body[id];
  if(!b||b.minX===o.x&&b.minY===o.y)return;
  this.tree.remove(b);b.minX=b.maxX=this.position.x[id]=o.x;b.minY=b.maxY=this.position.y[id]=o.y;
  this.tree.insert(b)
 }
}
class Strategy extends State{
 constructor(action){super();this.action=action}
 execute(context){context[this.action]()}
}
const minds=new WeakMap();
export function chooseTactic(g,mode,actions){
 let ai=minds.get(g);
 if(!ai){
  ai=new StateMachine({});
  for(const name of ['guard','raid','regroup'])ai.add(name,new Strategy(name));
  minds.set(g,ai)
 }
 ai.owner=actions;
 if(ai.currentState?.action!==mode)ai.changeTo(mode);
 ai.update();g.tactic=mode;ai.owner={}
}
