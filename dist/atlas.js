import {companySheets} from './companyFrames.js';
import {companyPortrait} from './company.js';
import {estateView} from './heraldry.js';
import {portraitPlacement,blitUnit,patrolSizes} from './patrol.js';
import {valley,book} from './data.js';
import {cells} from './highland.js';
import {trees} from './map.js';
export const art={ready:false,classic:true,turn:true,castles:true,epic:true,stoneD:true,relief:true};
const harbor=[[27,7,362,402],[435,0,389,417],[847,107,397,283],[14,418,391,406],[420,437,423,388],[910,428,273,397],[13,839,379,405],[413,839,427,408],[860,841,374,413]];
const keeps=[[17,25,271,271],[327,30,281,268],[637,14,294,293],[958,34,282,267],[10,363,288,239],[361,331,190,276],[626,374,300,224],[956,353,284,246],[10,657,289,247],[323,646,290,264],[635,640,298,276],[955,656,290,254],[10,984,292,236],[356,954,216,276],[625,958,303,269],[950,967,295,259]];
const trades=[[10,47,287,261],[319,54,298,248],[657,7,257,305],[963,66,269,243],[5,352,301,266],[323,354,294,264],[635,365,297,242],[950,428,296,167],[8,634,296,290],[316,673,297,230],[635,666,298,247],[951,656,290,250],[8,975,298,267],[321,998,296,202],[637,1045,294,155],[961,1026,269,182]];
const rects=xs=>xs.map(({x,y,w,h})=>[x,y,w,h]);
export const props=rects(valley.props);
export const landmark=rects(valley.landmark);
export const south=rects(valley.south);
export const north=rects(valley.north);
export const clans=rects(book.clans);
export const fleet=rects(book.fleet);
const renown=rects(book.renown),town=rects(book.town);
const goods={gold:0,wood:1,people:2,clock:3};
export const actor={worker:0,guard:1,ranger:2,raider:3,rider:4,catapult:5};
const panels={crest:6,hold:6,army:3,move:8,attack:9,stop:10,gather:11,build:12,return:13,idle:14,rally:15,redflag:15,advanced:7,back:10};
export async function loadArt(){
 await Promise.all([...companySheets,'silverGuard','estates','guilds','patrol','land','units','ui','rear','props','clans','fleet','town','portraits','renown','valley','frost','delta','keeps','trades','harbor','march','widevalley','widefrost','widedelta','citadel','ironfang','quarry','sigils','musterD','nobles','aides','groves','walls','faces','highland','pass','works','ridge','ridgeHero','ridgeAid','ridgeSky','ridgeSea','forge0','forge1','forge2','forge3','forge4','forge5','forge6','forge7','forge8','forge9','forge10','forge11','ironpass','stoneford','sentinel','legion0','legion1','legion2','grounding'].map(async key=>{
  const img=new Image();img.src=new URL('./art/'+key+'.webp',import.meta.url).href;
  await img.decode();art[key]=img
 }));
 art.ready=true;document.body.classList.add('painted')
}
// Hand-checked original atlas bounds. Ground anchors use the lower midpoint.
const cuts=boxes=>boxes.map(([x,y,r,b])=>[x,y,r-x,b-y]);
const forts=[
 cuts([[4,35,304,295],[318,2,616,300],[631,0,936,309],[945,31,1249,307],[5,332,301,613],[351,308,568,613],[620,329,933,601],[947,329,1248,601],[3,638,310,926],[319,635,616,915],[631,626,931,931],[946,629,1247,932],[5,951,302,1247],[320,946,620,1239],[630,956,934,1229],[946,969,1249,1224]]),
 cuts([[17,43,307,286],[326,10,617,297],[627,0,939,302],[946,15,1251,305],[17,354,310,606],[360,306,582,625],[626,345,935,604],[944,320,1251,608],[3,626,310,925],[318,627,619,923],[624,623,938,932],[944,626,1252,930],[3,951,309,1238],[318,938,618,1235],[625,942,938,1236],[942,989,1250,1232]])
];
const terrainCuts=cuts([[0,0,414,392],[420,2,828,391],[839,76,1253,388],[18,410,406,842],[432,400,826,840],[860,505,1232,763],[13,897,391,1212],[419,887,818,1208],[831,860,1251,1216]]);
const strongholds={barracks:3,farm:4,tower:5,mill:6,forge:7,stable:8,workshop:9,shrine:10,aerie:11,dock:12,refinery:13,site:14,ruin:15};
export function structureArt(o,classic=art.classic,castles=art.castles,high=art.stoneD,style=art){
 if(high&&style.estate){
  const painted=estateView(art,o);if(painted)return painted
 }
 const r=+!!o.orc;
 if(o.type==='wall'||o.type==='gate'){
  if(globalThis.MoonGate?.ready){
   const stage=o.progress<1?Math.min(2,Math.floor(o.progress*3)):3;
   return MoonGate.keepView(o.type,!!r,1,stage,!!o.open,o.vertical?1.42:-.08,42)
  }
  return [art.land,landmark[3+4*r]]
 }
 if(style.keep3D&&high&&globalThis.MoonGate?.ready&&['hall','farm','barracks','stable','mill','shrine','workshop','tower','aerie','forge','dock','refinery','rig','age2','age3'].includes(o.type)){
  const upgrade=o.type==='age2'||o.type==='age3';
  const step=o.progress<1?Math.min(2,Math.floor(o.progress*3)):3;
  return MoonGate.keepView(upgrade?'hall':o.type,!!r,upgrade?Number(o.type[3]):o.age||1,step,!!o.open)
 }
 if(classic&&castles&&art.citadel&&art.ironfang&&art.quarry){
  const id=o.progress<1?(o.progress<.2?'earth':'site'):o.type;
  if(high&&art.works&&id==='gold')return [art.works,cells.works[o.amount<=600?15:7]];
  if(high&&art.works&&id==='rig')return [art.works,cells.works[8*r+6]];
  const ground={gold:o.amount<=600?1:0,pit:2,rig:3+r,seam:5,stump:6,clearing:7,earth:8}[id];
  if(ground!==undefined)return [art.quarry,terrainCuts[ground]];
  const slot=id==='hall'?(o.age||1)-1:id==='age2'?1:id==='age3'?2:strongholds[id];
  if(high&&art.walls&&slot>=0&&slot<8)return [art.walls,cells.walls[slot+8*r]];
  if(high&&art.works&&slot>=8&&slot<=13)return [art.works,cells.works[slot-8+8*r]];
  if(slot!==undefined)return [r?art.ironfang:art.citadel,forts[r][slot]]
 }
 const port={rig:r,refinery:3+r,seam:2,oil:5,tanker:6+r,keel:8}[o.type];
 if(port!==undefined&&art.harbor&&!(o.progress<1))return [art.harbor,harbor[port]];
 if(classic&&art.keeps&&art.trades){
  if(o.progress<1)return [art.trades,trades[6]];
  const slot={hall:(o.age||1)-1,age2:1,age3:2,barracks:3,farm:4,tower:5,mill:6,forge:7}[o.type];
  if(slot!==undefined)return [art.keeps,keeps[slot+8*r]];
  const n={stable:0,workshop:1,shrine:2,aerie:3,dock:4}[o.type];
  if(n!==undefined)return [art.trades,trades[n+8*r]];
  if(['gold','pit','stump','clearing','ruin'].includes(o.type))return [art.trades,trades[{gold:5,pit:7,clearing:15,stump:15,ruin:13+r}[o.type]]]
 }
 if(o.progress<1)return [art.land,landmark[11]];
 if(o.type==='gold')return [art.land,landmark[9]];
 const k=o.type==='hall'&&o.age>1?'age'+o.age:o.type;
 if(k==='dock'||k==='aerie')return [art.renown,renown[(k==='dock'?0:2)+r]];
 const idx={age2:r*2,age3:r*2+1,mill:4+r,stable:6+r,shrine:8+r,forge:10+r,workshop:12+r}[k];
 if(idx!==undefined)return [art.town,town[idx]];
 return [art.land,landmark[{hall:0,barracks:1,farm:2,tower:3}[k]+4*r]]
}
const sigilMap={worker:[0,6],idle:[0,6],guard:1,raider:7,ranger:2,spear:8,rider:3,cyclops:9,elite:[4,10],hero:[5,11],army:[1,7],cleric:12,shaman:13,flier:[14,15],warship:[16,17],x8:18,x9:19,x10:20,x11:21,catapult:22,advanced:23,move:24,attack:25,stop:26,gather:27,build:28,return:29,hold:30,armor1:30,armor2:18,blade1:25,blade2:31,aim:32,fire:33,spirit:[20,34],rally:35,redflag:35};
export function paintArtIcon(cv,type,red=false){
 if(!art.ready)return false;
 const figure={type:type==='elite'?(red?'cyclops':'rider'):type,elite:type==='elite',orc:red,heading:red?3:1};
 if(art.paintedUnits&&art.patrol&&patrolSizes[figure.type]){
  cv.width=cv.height=144;cv.classList.add('paint');
  const c=cv.getContext('2d'),bg=c.createRadialGradient(68,60,8,72,72,105);
  bg.addColorStop(0,red?'#b55b38':'#4277a5');bg.addColorStop(1,'#0a1021');
  c.fillStyle=bg;c.fillRect(0,0,144,144);
  if(art.company&&companyPortrait(c,art,figure))return true;
  const [x,y,k]=portraitPlacement(figure);c.save();c.translate(x,y);
  blitUnit(c,art.patrol,figure,0,k,art);c.restore();return true
 }
 let img,rect,full=false;
 const node=trees[+!!red][type],good=type in goods||type==='oil';
 let code=node?.icon||(/^x\d+$/.test(type)?type:type in panels?'u'+panels[type]:'');
 if(type==='army'&&red)code='p0';
 if(type==='crest'&&red)code='p1';
 if(type==='idle'&&red)code='p3';
 const iconId=sigilMap[type],slot=Array.isArray(iconId)?iconId[+!!red]:iconId;
 const portrait=[0,1,2,8,12,3,4,5,6,9,13,7,10,11,14,15][slot];
 if(!art.forge&&art.epic&&art.faces&&portrait!==undefined){
  const s=art.faces.width/4;
  img=art.faces;rect=[portrait%4*s+4,Math.floor(portrait/4)*s+4,s-8,s-8];full=true
 }
 else if(art.sigils&&Number.isInteger(slot)){
  const s=art.sigils.width/6;
  img=art.sigils;rect=[slot%6*s+4,Math.floor(slot/6)*s+4,s-8,s-8];full=true
 }
 else if(art.harbor&&['rig','refinery','tanker','keel','oil'].includes(type)){[img,rect]=structureArt({type,orc:red})}
 else if(art.classic&&['build','root','age'].includes(node?.kind)){[img,rect]=structureArt({type,orc:red})}
 else if(good){img=art.props;rect=props[goods[type]]}
 else if(code){
  const i=+code.slice(1);
  switch(code[0]){
   case 'x':img=art.renown;rect=renown[i];break;
   case 'f':img=art.fleet;rect=fleet[i];break;
   default:img=code[0]==='p'?art.portraits:art.ui;
    const s=img.width/4;rect=[i%4*s+5,Math.floor(i/4)*s+5,s-10,s-10];full=true
  }
 }else if(node)[img,rect]=structureArt({type,orc:red});
 else return false;
 cv.width=cv.height=144;cv.classList.add('paint');
 const c=cv.getContext('2d');c.imageSmoothingQuality='high';
 if(!good&&!full){
  const bg=c.createRadialGradient(70,75,0,70,75,115);
  bg.addColorStop(0,red?'#923e25':'#436b93');bg.addColorStop(1,'#050816');c.fillStyle=bg;c.fillRect(0,0,144,144)
 }
 const size=(good||full?144:134)/Math.max(rect[2],rect[3]),w=rect[2]*size,h=rect[3]*size;
 c.drawImage(img,...rect,72-w/2,72-h/2,w,h);return true
}
