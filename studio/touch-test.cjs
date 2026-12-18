const vm=require('node:vm'),assert=require('assert/strict'),src=require('fs').readFileSync('dist/app.js','utf8');
let orders=0,selects=0,obj,units=[];
const c={canvas:{style:{},setPointerCapture(){},focus(){}},hideTip(){},frozen:()=>false,view:{x:0,y:0},zoom:1,mouse:null,hover:null,pan:null,drag:null,mode:null,changeZoom:z=>c.zoom=z,limit(){},pos:e=>({x:e.clientX/c.zoom+c.view.x,y:e.clientY/c.zoom+c.view.y}),distance:(a,b)=>Math.hypot(a.x-b.x,a.y-b.y),hit:()=>obj,select:()=>selects++,order:()=>orders++,workers:()=>units.filter(u=>u.type==='worker'),army:()=>units};
vm.runInNewContext(src.slice(src.indexOf('const fingers='),src.indexOf('canvas.oncontextmenu')),c);
function touch(name,id,x){c.canvas['onpointer'+name]({pointerType:'touch',pointerId:id,button:0,clientX:x,clientY:10})}
touch('down',1,20);touch('down',2,40);touch('move',2,60);assert.equal(c.zoom,2);assert.equal(c.view.x,10);
touch('up',1,20);touch('move',2,50);touch('up',2,50);assert.equal(orders+selects,0);
touch('down',1,20);touch('down',2,40);touch('cancel',2,40);touch('up',1,20);assert.equal(orders+selects,0);
for(const [type,kind,target] of [['tanker','resource','oil'],['tanker','building','dock'],['tanker','building','rig'],['worker','building','hall'],['worker','building','farm']]){
 units=[{type,carry:10}];obj={kind,type:target,team:0,progress:target==='farm'?.4:1};touch('down',1,30);touch('up',1,30)
}
assert.equal(orders,5);console.log('Touch tests passed')
