// Produce native Godot 4 SpriteFrames resources. No JavaScript runtime or
// external paths are required by the game, including on Windows exports.
import {copyFileSync,writeFileSync,mkdirSync} from 'node:fs';
import {companyPose} from '../dist/company.js';
import {silverView} from '../dist/heraldry.js';
import {nameOf} from '../dist/map.js';

for(const path of ['godot/art','godot/units'])mkdirSync(path,{recursive:true});
// Read the guard's original source and destination through its drawing API.
function guardPose(u,n){
 let p;
 const target={save(){},restore(){},scale(){},drawImage(sheet,x,y,w,h,dx,dy,width){
  p={sheet,x,y,w,h,dx,dy,k:width/w}
 }};
 silverView(target,'silverGuard',u,n,1);
 return p
}
const types=[['worker'],['guard','raider'],['ranger','spear'],['rider','cyclops'],['rider','cyclops'],['hero'],['cleric','shaman'],['catapult'],['warship'],['flier'],['tanker']];
const rows=[];
for(const orc of [false,true])for(const [i,pair] of types.entries()){
 const type=pair[+orc]||pair[0],elite=i===4,u={orc,type,elite};
 const id=(orc?'red_':'blue_')+(elite?'elite':type);
 const cycles=[
  ['idle',type==='flier'?[1,2,3,4,5,6,7,8]:[0,21,22,23],type==='flier'?11:3,true],
  ['walk',[1,2,3,4,5,6,7,8],type==='cyclops'?9:type==='flier'?14:12,true],
  ['attack',[0,9,11,13,14,15,16,17,18,19,0],type==='cyclops'?10:15,false],
  ['fall',[20,24,25,26,27],10,false]
 ];
 if(type==='worker'){
  for(const carryType of ['wood','gold'])cycles.push([carryType,cycles[1][1],10,true,{carryType,carry:32}]);
  cycles.push(['build',cycles[2][1],14,true,{order:'build'}])
 }
 if(type==='tanker')cycles.push(['oil',cycles[1][1],9,true,{carry:40}]);
 const sheets=new Map(),tiles=new Map(),anims=[];
 let k;
 for(const [action,frames,speed,loop,extra] of cycles){
  for(const [heading,dir] of [[0,'e'],[1,'se'],[2,'s'],[7,'ne'],[6,'n']]){
   const ids=frames.map(n=>{
    const figure={...u,...extra,heading};
    const p=type==='guard'?guardPose(figure,n):companyPose(figure,n);
    k=p.k;
    if(!sheets.has(p.sheet))sheets.set(p.sheet,sheets.size+1);
    const ix=sheets.get(p.sheet);
    // Transparent margins put the ground pivot at the exact centre. Only the
    // source rectangle consumes texture memory, regardless of virtual padding.
    const mx=256+Math.round(p.dx/k),my=320+Math.round(p.dy/k);
    const tile='atlas = ExtResource("'+ix+'")\nregion = Rect2('+[p.x,p.y,p.w,p.h].join(', ')+')\nmargin = Rect2('+[mx,my,512-p.w,640-p.h].join(', ')+')\nfilter_clip = true';
    if(!tiles.has(tile))tiles.set(tile,tiles.size+1);
    return tiles.get(tile)
   });
   const pics=ids.map(index=>'{"duration": 1.0, "texture": SubResource("frame_'+index+'")}');
   anims.push('{"frames": ['+pics.join(', ')+'], "loop": '+loop+', "name": &"'+action+'_'+dir+'", "speed": '+speed+'.0}')
  }
 }
 const out=['[gd_resource type="SpriteFrames" format=3]'];
 for(const [file,num] of sheets){
  copyFileSync('dist/art/'+file+'.webp','godot/art/'+file+'.webp');
  out.push('[ext_resource type="Texture2D" path="res://art/'+file+'.webp" id="'+num+'"]')
 }
 for(const [body,num] of tiles)out.push('[sub_resource type="AtlasTexture" id="frame_'+num+'"]\n'+body);
 out.push('[resource]\nresource_name = "'+nameOf(u)+'"\nanimations = ['+anims.join(',\n')+']\nmetadata/pixel_size = '+(k/36).toFixed(7)+'\n');
 writeFileSync('godot/units/'+id+'.tres',out.join('\n\n'));
 rows.push(id)
}
console.log('Exported',rows.length,'SpriteFrames resources');
