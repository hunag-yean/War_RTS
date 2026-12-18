const {createCanvas,ImageData}=require('@napi-rs/canvas'),fs=require('node:fs');
const roster=JSON.parse(fs.readFileSync('dist/forged.js','utf8').split('export const forged=')[1].split(';')[0]);
const cv=createCanvas(48*48,48*48),c=cv.getContext('2d');
for(const [name,row] of Object.entries(roster)){
 const buffer=fs.readFileSync(process.argv[2]+'/'+name+'.shade'),slot=+row.key.slice(5);
 for(let i=0;i<192;i++){
  const alpha=new Uint8ClampedArray(48*48*4);
  for(let j=0;j<48*48;j++){
   const idx=96*96*i+(j%48)*2+Math.floor(j/48)*192;
   alpha.set([5,10,14,Math.round((buffer[idx]+buffer[idx+1]+buffer[idx+96]+buffer[idx+97])*.133)],j*4)
  }
  c.putImageData(new ImageData(alpha,48,48),i%48*48,(slot*4+Math.floor(i/48))*48)
 }
}
fs.writeFileSync('dist/art/grounding.webp',cv.toBuffer('image/webp',92))
