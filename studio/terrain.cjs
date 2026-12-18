// Offline terrain renderer. Run with Node and @napi-rs/canvas from the project root.
const {createCanvas,loadImage}=require('@napi-rs/canvas'),fs=require('node:fs');
(async()=>{
 const {noise,clamp}=await import('../dist/map.js'),{roads,bridges,layout,channels,roadDistance}=await import('../dist/worlds.js');
 const {landmark,props}=await import('../dist/atlas.js');
 const [land,objects,grass]=await Promise.all(['dist/art/land.webp','dist/art/props.webp','studio/meadow.webp'].map(x=>loadImage(x)));
 const large=process.argv.includes('--large'),W=large?104:52,H=large?68:34,m=large?36:48,w=W*m,h=H*m;
 function value(x,y){
  const i=Math.floor(x),j=Math.floor(y),u=x-i,v=y-j;
  return (noise(i,j)*(1-u)+noise(i+1,j)*u)*(1-v)+(noise(i,j+1)*(1-u)+noise(i+1,j+1)*u)*v
 }
 for(const key of (large?['valley','frost','delta']:['frost','delta'])){
  const green=key==='valley',ice=key==='frost',g=layout(key,large),routes=roads(key,large),cv=createCanvas(w,h),c=cv.getContext('2d');
  for(let j=0;j<h;j+=806)for(let i=0;i<w;i+=806){
   c.save();const a=i/806%2,b=j/806%2;c.translate(i+a*806,j+b*806);c.scale(1-2*a,1-2*b);c.drawImage(grass,0,0,806,806);c.restore()
  }
  const pixels=c.getImageData(0,0,w,h),d=pixels.data;
  const res=6,road=new Float32Array((W*res+1)*(H*res+1)),rs=W*res+1;
  for(let y=0;y<=H*res;y++)for(let x=0;x<=W*res;x++)road[x+y*rs]=roadDistance(routes,x/res,y/res);
  for(let j=0;j<h;j++){
   const y=j/m,bands=channels(key,y,large);
   for(let i=0;i<w;i++){
    const x=i/m,p=4*(j*w+i),n=value(x*1.16,y*1.16),a=value(x*4.4,y*4.4),b=value(x*.37,y*.37),f=noise(i,j,5);
    const gx=i*res/m,gy=j*res/m,k=Math.floor(gx)+Math.floor(gy)*rs,u=gx%1,v=gy%1;
    const gap=((1-u)*road[k]+u*road[k+1])*(1-v)+((1-u)*road[k+rs]+u*road[k+rs+1])*v;
    const jitter=(n-.5)*.34+(a-.5)*.26+(f-.5)*.15;
    const trail=large?Math.min(gap-.64,Math.hypot(x-22.5,(y-33.5)*1.14)-2.3,Math.hypot(x-83.5,(y-33.5)*1.14)-2.3,Math.hypot(x-27.5,(y-37)*1.28)-1.9,Math.hypot(x-80.5,(y-37)*1.28)-1.9):Math.min(gap-.63,Math.hypot(x-13.5,(y-17)*1.14)-2.18,Math.hypot(x-40.5,(y-17)*1.14)-2.18,Math.hypot(x-18.4,(y-20)*1.35)-1.93,Math.hypot(x-37.5,(y-20)*1.3)-1.93);
    const bed=clamp(.4-(trail+jitter)*3,0,1);
    const grain=(d[p+1]-99)*.51+20*(f-.5)+12*(a-.5)+19*(n-.5)+26*(b-.5);
    const snow=ice?clamp((n*.41+a*.23+b*.46+f*.1-.52)*5.4,0,1):0;
    let R=ice?70+snow*89:161+31*b,G=ice?108+snow*75:92+26*b,B=ice?124+snow*75:41+13*b;
    const over=clamp((value(x*.86,y*.86)-.64)*3,0,1);
    if(!ice){R-=57*over;G+=3*over;B-=6*over}
    if(green){R=57+29*b+10*n;G=93+34*b+8*n;B=12+14*b+15*over}
    R+=((ice?146:green?181:223)-R)*bed;G+=((ice?133:green?126:157)-G)*bed;B+=((ice?122:green?68:85)-B)*bed;
    let dep=-100;
    for(const [l,r] of bands)dep=Math.max(dep,Math.min(x-l,r-x));
    dep+=jitter*.61;
    const edge=clamp((dep+.41)*3.8,0,1);
    R+=(ice?190-R:245-R)*edge;G+=(ice?207-G:193-G)*edge;B+=(ice?210-B:126-B)*edge;
    const earth=grain*(1-.4*bed)+Math.sin((gap+f*.06)*18)*bed*4;
    if(dep<-.055){R+=earth;G+=earth;B+=earth*.94}
    else{
     const z=clamp(dep*1.03,0,1),wav=value(x*4,y*23)*17+f*12+a*7+n*21;
     const foam=Math.max(0,1-Math.abs(dep-.04)*10)*(.5+.5*f);
     R=4+wav*.55+53*(1-z)+165*foam;G=(ice?49:65)+wav+73*(1-z)+112*foam;B=(ice?83:82)+wav+53*(1-z)+108*foam;
     if(dep<0){R*=.62;G*=.72;B*=.63}
    }
    d[p]=R;d[p+1]=G;d[p+2]=B
   }
  }
  c.putImageData(pixels,0,0);c.scale(m/32,m/32);
  function dot(x,y,r,s,color){c.beginPath();c.ellipse(x,y,r,s,0,0,Math.PI*2);c.fillStyle=color;c.fill()}
  for(let i=0;i<(large?46400:11600);i++){
   const x=noise(i,19)*W,y=noise(i,55)*H,X=x*32,Y=y*32,a=noise(i,13);
   let gap=Math.min(...channels(key,y,large).map(([l,r])=>Math.max(l-x,x-r)));
   if(gap<.02)continue;
   if(gap<.3||a<.08||roadDistance(routes,x,y)<.76){
    const sz=gap<.3?2.1+3*a:.85+.91*a;
    dot(X+1,Y+1,sz,sz*.57,'#1a172090');dot(X,Y,sz*.86,sz*.53,ice?'#79838c':green?'#847967':'#ad6b3d');
    dot(X-.45,Y-.38*sz,sz*.57,sz*.14,ice?'#e5faff':'#ffdd94')
   }else if(a>.88)for(let j=0;j<4;j++){
    const xx=X+noise(i,j)*8,yy=Y+noise(j,i)*6;
    c.fillStyle=ice?'#26444ea6':green?'#1e4809':'#673507b5';c.fillRect(xx,yy,1.5,3);
    c.fillStyle=ice?'#91c5b7':green?'#99b544':'#dba949';c.fillRect(xx+1,yy-1,1.2,2.6);
    if(a>.97){c.fillStyle=ice?'#eefaff':'#ffe38e';c.fillRect(xx,yy-1,2,1.3)}
   }
  }
  for(const [top,count,idx] of bridges(key,large)){
   const banks=channels(key,top+count/2,large)[idx],l=banks[0]*32-10,r=banks[1]*32+10,y=top*32,s=count*32;
   c.fillStyle='#08152594';c.fillRect(l+5,y+8,r-l,s);
   c.fillStyle=ice?'#3c4958':'#39281c';c.fillRect(l,y,r-l,s);
   const step=ice?17:6.6;
   for(let j=0;j<s;j+=ice?12:s)for(let i=l-(ice&&j%24?8:0);i<r;i+=step){
    let q=noise(i,j),left=Math.max(i,l),width=Math.min(r,i+step)-left-.75;if(width<.2)continue;
    const z=Math.min(ice?12:s,s-j)-.9;
    c.fillStyle=ice?(q>.5?'#919295':'#7c8390'):(q>.57?'#b87536':'#cb8a4c');
    c.fillRect(left,y+j,width,z);
    c.fillStyle=ice?'#bcc2c6':'#f8b467';c.fillRect(left,y+j,ice?width:1.1,ice?1.2:z);
    c.fillStyle=ice?'#4e525b':'#623218';c.fillRect(left+width*.58,y+j+q*3,.84,z*.46);
   }
   for(const yy of [y,y+s]){
    c.fillStyle='#282125';c.fillRect(l-2,yy-3,r-l+4,6);
    c.fillStyle=ice?'#617182':'#9d562b';c.fillRect(l,yy-2,r-l,3);
    c.fillStyle=ice?'#dde8f4':'#ffbb65';c.fillRect(l,yy-3,r-l,1.35);
    const n=ice?6:3;
    for(let i=0;i<=n;i++){
     const x=l+(r-l)*i/n;
     c.fillStyle='#25212a';c.fillRect(x-4.8,yy-9,9.6,14);
     c.fillStyle=ice?'#7d8892':'#8f4c21';c.fillRect(x-3.5,yy-8,7,12);
     c.fillStyle=ice?'#d5e8f2':'#ffc577';c.fillRect(x-4,yy-10,8,3);
     c.fillStyle='#44362e';c.fillRect(x-4,yy-5,8,2);
     if(i===0||i===n){dot(x,yy-12,2.9,4.5,'#cf4819');dot(x,yy-13,1.9,3.3,'#fff592')}
    }
   }
  }
  function sprite(img,rect,x,y,size){
   const high=rect[3]/rect[2]*size;dot(x,y-2,size*.53,size*.16,'#1b142e60');c.drawImage(img,...rect,x-size*.5,y-high,size,high)
  }
  for(let y=0;y<H;y++)for(let x=0;x<W;x++)if(g.tiles[y][x]==='#')sprite(land,landmark[10],(x+.5)*32,(y+1)*32,36+noise(x,y)*9);
  for(const [x,y] of (large?[[42,30],[62,40],[35,11],[69,56],[21,40],[83,41],[27,33],[75,35]]:ice?[[19,16],[32,19],[14,9],[40,24]]:[[18,10],[20,23],[32,10],[30,23]]))sprite(objects,props[9],x*32,y*32,21);
  fs.writeFileSync('dist/art/'+(large?'wide':'')+key+'.webp',cv.toBuffer('image/webp',81));
 }
})()
