// Alternate deployment for a regular valley drill. No second simulation or victory rules.
export function postAtFord(g){
 if(!g.isDrill||g.board!=='valley'||g.t!==0||g.atFord)throw Error('渡口布陣僅適用於新開的灰石谷演練');
 const units=[];
 for(const team of [0,1]){
  const red=g.orcs[team],side=g.units.filter(u=>u.team===team),inf=side.filter(u=>u.type===(red?'raider':'guard'));
  const rank=(type)=>side.find(u=>u.type===type);
  const place=(u,x,y)=>{
   const pos={x:g.dx+(team?Math.max(y<13||y>=15?28.25:27.35,49-x):x),y:g.dy+y};
   if(g.blocked(Math.floor(pos.x),Math.floor(pos.y)))throw Error('無法布陣 '+u.type+JSON.stringify(pos));
   Object.assign(u,pos);
   if(g.large||y<13.6||u.type==='hero')u.heading=team?3:1;
   if(!team)units.push(u)
  };
  if(g.large){
  place(rank(red?'cyclops':'rider'),21.12,13.64);
  place(rank('hero'),19.04,14.31);
  place(inf[0],18.1,11.1);place(inf[1],19.18,16.14);place(inf[2],19.05,12.64);
  place(rank(red?'shaman':'cleric'),17.64,14.22);
  for(const [x,y] of [[19.51,11.19],[17.34,12.69],[17.62,15.98]]){
   const u=g.addUnit(team,red?'spear':'ranger',0,0);place(u,x,y)
  }
  }else{
   place(rank(red?'cyclops':'rider'),21.55,13.45);
   place(rank('hero'),20.1,14.15);
   place(inf[0],20.24,11.27);place(inf[1],21.36,14.94);place(inf[2],20.36,12.72);
   place(rank(red?'shaman':'cleric'),19.12,13.4);
   for(const [x,y] of [[21.75,11.03],[19.45,15.38],[21.35,16.28]]){
    const u=g.addUnit(team,red?'spear':'ranger',0,0);place(u,x,y)
   }
  }
  // Keep air and naval reserves clear of the crossing and outside automatic firing range.
  const air=rank('flier'),ship=rank('warship');
  Object.assign(air,{x:g.bases[team]+(team?39:12),y:g.dy+17.45});
  Object.assign(ship,{x:g.dx+(team?27.5:23.5),y:g.dy+(team?3.5:23.5)})
 }
 g.atFord=true;
 if(g.large){
  for(const b of g.buildings.filter(o=>o.type==='dock')){
   const gx=g.dx+(b.team?29:21),gy=g.dy+22;
   Object.assign(b,{gx,gy,x:gx+b.w/2,y:gy+b.h/2})
  }
  for(const r of g.resources.filter(o=>o.type==='oil')){
   const a=r.x-g.dx,b=r.y-g.dy;
   const dest=a===22.5&&b===15.5?[23,21]:a===25.5&&b===6.5?[25,2]:null;
   if(!dest)continue;
   g.water.solid[g.cell(r.x,r.y)]=0;
   const gx=g.dx+dest[0],gy=g.dy+dest[1];Object.assign(r,{gx,gy,x:gx+.5,y:gy+.5})
  }
  g.rebuild()
 }
 g.vision();
 return units
}
