// Render the game's two sets of town halls for reviewing at the same size.
const {createCanvas,loadImage}=require('@napi-rs/canvas'),fs=require('node:fs');
(async()=>{
 const {art,structureArt}=await import('../dist/atlas.js');
 const {trees}=await import('../dist/map.js');
 const file=process.argv[2];
 if(!file?.endsWith('.png'))throw Error('Supply the output path ending in .png');
 for(const name of ['valley','stone','keeps','trades','town','land'])art[name]=await loadImage('dist/art/'+name+'.webp');
 const cv=createCanvas(1472,650),c=cv.getContext('2d');
 c.imageSmoothingQuality='high';
 const text=(str,x,y,size,fill='#ffde98',style='serif')=>{
  c.font=(style==='serif'?'bold '+size+'px "Noto Serif CJK TC"':size+'px "Noto Sans CJK TC"');
  c.textBaseline='middle';c.textAlign='center';
  c.fillStyle='#080607';c.fillText(str,x+1,y+2);c.fillStyle=fill;c.fillText(str,x,y)
 };
 const rect=(x,y,w,h,col)=>{c.fillStyle=col;c.fillRect(x,y,w,h)};
 const frame=(x,y,w,h,col='#ac8148')=>{c.lineWidth=2;c.strokeStyle=col;c.strokeRect(x,y,w,h)};
 rect(0,0,1472,650,'#0c1019');c.globalAlpha=.22;c.fillStyle=c.createPattern(art.stone,'repeat');c.fillRect(0,0,1472,650);c.globalAlpha=1;
 frame(9,9,1454,632);frame(14,14,1444,622,'#55432f');
 text('主堡',81,62,28);
 for(let i=0;i<2;i++){
  const x=146+656*i;
  const grad=c.createLinearGradient(x,0,x+624,0),col=i?'#742319':'#163d74';
  grad.addColorStop(0,col+'08');grad.addColorStop(.5,col+'ff');grad.addColorStop(1,col+'08');
  rect(x,28,624,62,grad);
  text(i?'赤牙氏族':'星鐵王國',x+312,58,35);
  for(const k of [-1,1]){
   rect(x+312+k*192-70,58,140,2,'#927345');
   c.save();c.translate(x+312+k*113,59);c.rotate(Math.PI*.25);rect(-5,-5,10,10,'#efcf8c');c.restore()
  }
  for(const modern of [false,true]){
   const y=modern?342:103;
   if(!i){text(modern?'新版':'舊版',81,y+87,29,modern?'#ffda85':'#e2dccc');text(modern?'v0.8':'v0.7',81,y+131,23,'#d6c6a7','sans')}
   c.drawImage(art.valley,610,610,180,63,x,y,624,218);
   const wash=c.createLinearGradient(0,y,0,y+218);wash.addColorStop(0,'#05081680');wash.addColorStop(.45,'#0f1e1810');wash.addColorStop(1,'#05091688');rect(x,y,624,218,wash);
   frame(x,y,624,218,modern?'#d5aa61':'#71634b');
   for(let n=0;n<3;n++){
    const mid=x+104+n*208;
    const [img,r]=structureArt({type:'hall',age:n+1,orc:!!i},modern);
    const k=Math.min((172+n*10)/r[2],186/r[3]),w=r[2]*k,h=r[3]*k;
    c.save();c.translate(mid,y+200);
    c.fillStyle='#130b06a0';c.beginPath();c.ellipse(2,-18,w*.52,24,0,0,Math.PI*2);c.fill();
    c.drawImage(img,...r,-w/2,-h,w,h);c.restore();
    if(modern)text(['Ⅰ','Ⅱ','Ⅲ'][n]+'  '+trees[i][['hall','age2','age3'][n]].label,mid,598,24,'#f5e3bf');
   }
  }
 }
 fs.writeFileSync(file,cv.toBuffer('image/png'))
})()
