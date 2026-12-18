// Art-direction proof using the gameplay renderer and its native scale.
const {createCanvas,loadImage}=require('@napi-rs/canvas'),fs=require('node:fs');
(async()=>{
 const {art}=await import('../dist/atlas.js'),{lineup}=await import('../dist/scale.js');
 for(const key of ['widevalley','ironfang','citadel','quarry','march','sigils','stone'])art[key]=await loadImage('dist/art/'+key+'.webp');
 art.ready=true;
 const cv=createCanvas(1424,1156),c=cv.getContext('2d');
 c.fillStyle=c.createPattern(art.stone,'repeat');c.fillRect(0,0,cv.width,cv.height);
 c.fillStyle='#060d17d9';c.fillRect(0,0,cv.width,cv.height);c.imageSmoothingQuality='high';
 const gold='#edc885',paper='#f5edd7';
 function label(s,x,y,px,color=paper,align='left',font='Noto Serif CJK TC'){
  c.textAlign=align;c.fillStyle=color;c.font='bold '+px+'px "'+font+'"';c.fillText(s,x,y)
 }
 label('王 國 邊 境',40,69,48,gold);label('實戰比例',339,67,35);
 label('KINGDOM FRONTIER     /     WEB  1.1',1384,61,26,gold,'right','DejaVu Serif');
 for(const [i,orc] of [false,true].entries()){
  const y=170+i*520;
  const row=createCanvas(1344,416);lineup(row.getContext('2d'),orc);
  c.fillStyle=orc?'#492122':'#142f4c';c.fillRect(40,y-60,1344,60);
  label(orc?'赤牙氏族':'星鐵王國',63,y-18,30);
  label(orc?'苦工　／　戰士　／　獨眼巨魔':'農民　／　步兵　／　騎士',946,y-19,23,paper,'right');
  const s=art.sigils.width/6;
  for(let n=0;n<6;n++){
   const x=966+n*69;c.strokeStyle='#ae8e59';c.lineWidth=2;
   c.drawImage(art.sigils,n*s+4,i*s+4,s-8,s-8,x,y-56,52,52);c.strokeRect(x,y-56,52,52)
  }
  c.drawImage(row,40,y);c.lineWidth=2;c.strokeStyle='#b79459';c.strokeRect(39,y-61,1346,477);
  for(const [j,[x,name]] of [[103,'三階主堡　5 × 5'],[255,'兵營　3 × 2'],[352,'警戒塔'],[438,orc?'野豬牧場':'農舍']].entries()){
   const cx=x*2+40;c.fillStyle='#0a120eba';const w=j===0?244:j===1?168:135;
   c.fillRect(cx-w/2,y+14,w,40);label(name,cx,y+43,23,paper,'center')
  }
 }
 fs.writeFileSync(process.argv[2]||'scale.png',cv.toBuffer('image/png'))
})()
