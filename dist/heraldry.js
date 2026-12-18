// Source rectangles are measured on the painted silhouettes. Include the soft
// edge pixels without sampling a neighbouring pose or its ground shadow.
const edges=rows=>rows.map(row=>row.map(([x,y,w,h])=>[x-2,y-1,w+4,h+2]));
const guards=edges([
 [[41,22,160,196],[273,23,160,194],[521,24,122,196],[741,24,128,196],[957,22,142,197]],
 [[42,245,162,207],[277,251,154,200],[510,251,123,196],[745,250,112,200],[960,247,136,203]],
 [[45,474,143,203],[284,481,138,192],[518,484,114,186],[753,483,117,191],[963,479,133,196]],
 [[50,693,134,229],[274,693,143,230],[511,693,110,232],[737,694,129,225],[954,693,142,227]],
 [[37,947,164,180],[246,953,215,178],[473,955,209,177],[710,953,199,180],[938,957,198,176]],
 [[22,1210,190,115],[250,1219,186,116],[476,1228,190,107],[705,1222,182,121],[923,1212,198,124]]
]);
// Columns S, SE, E, NE, N. The sword projects well beyond the planted foot.
const pivot=[[74,70,46,51,72],[74,70,55,54,67],[64,66,55,51,65],[66,68,60,52,74],[68,65,66,65,58]];
const poses=[0,1,1,0,0,2,2,0,0, 0,3,3,3,3,3, 4,4,4,4,0, 0,0,0,0, 4,5,5,5];
const lift=[0,0,.22,.58,.35,0,.22,.58,.35,0,.1,.2,.3,.25,.1,0,0,0,0,0,0,.25,.47,.24];
export function silverView(c,img,u,frame,scale){
 const h=u.heading??(u.face<0?4:0),col=[2,1,0,1,2,3,4,3][h];
 const row=poses[frame]??0,rect=guards[row][col],w=rect[2],height=rect[3];
 const x=row===5?w/2:pivot[row][col]+2,y=row===5?height*.73:height-2;
 const k=scale*40/196;
 c.save();
 // Keep the shield on the same side in the south-facing wind-up.
 if((h>2&&h<6)||(h===2&&row===3))c.scale(-1,1);
 c.imageSmoothingEnabled=true;c.imageSmoothingQuality='high';
 c.drawImage(img,...rect,-x*k,-y*k-(lift[frame]||0)*scale,w*k,height*k);
 c.restore();return true
}

const estates=edges([
 [[46,6,289,240],[422,15,303,231],[805,3,304,246],[1190,6,306,243]],
 [[34,266,307,234],[421,254,307,246],[790,256,336,248],[1185,263,314,240]],
 [[34,528,314,225],[407,510,323,239],[840,509,232,243],[1182,514,322,238]],
 [[34,774,313,242],[416,773,319,237],[839,762,229,256],[1184,772,320,240]]
]);
const guilds=edges([
 [[40,7,296,241],[419,9,308,240],[803,10,306,238],[1197,7,295,242]],
 [[32,259,318,238],[403,262,343,234],[795,260,326,236],[1180,263,325,230]],
 [[70,511,239,245],[399,513,338,241],[797,519,324,234],[1197,509,295,249]],
 [[30,779,323,231],[401,775,345,240],[796,774,325,237],[1192,773,305,240]]
]);
const homes={age2:1,age3:2,barracks:3,farm:4,mill:5,tower:6};
const trades={forge:0,stable:1,workshop:2,shrine:3,aerie:4,dock:5,refinery:6,rig:7};
export function estateView(art,o){
 if(o.progress<1)return;
 if(o.type==='gold'||o.type==='pit')return art.estates&&[art.estates,estates[o.type==='pit'?3:2][3]];
 const clan=+!!o.orc;
 const home=o.type==='hall'?Math.min(3,Math.max(1,o.age||1))-1:homes[o.type];
 if(art.estates&&home!==undefined)return [art.estates,estates[clan+(home>=4?2:0)][home%4]];
 const guild=trades[o.type];
 if(art.guilds&&guild!==undefined)return [art.guilds,guilds[clan+(guild>=4?2:0)][guild%4]]
}
