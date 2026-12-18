import {companySheets} from './dist/companyFrames.js';
// Portable release for direct opening. No remote imports, dynamic code, or CDN.
import {readFileSync as read,writeFileSync as write} from 'node:fs';
import {Script} from 'node:vm';
import assert from 'node:assert/strict';
const output=process.argv[2];
if(!output||!output.endsWith('.html'))throw Error('Specify a separate destination HTML file.');
const text=name=>read('dist/'+name,'utf8');
const image=key=>'data:image/webp;base64,'+read('dist/art/'+key+'.webp').toString('base64');
let html=text('index.html').replace('<script src="realm.min.js"></script>','').replace('<script src="pixi.min.js"></script>','').replace('｜月門之誓 V24.4','｜月門之誓 V24.4 離線版');
const css=text('style.css').replace('art/stone.webp',()=>image('stone')).replace('art/dusk.webp',()=>image('dusk'));
const images=Object.fromEntries([...companySheets,'silverGuard','estates','guilds','patrol','land','units','rear','ui','props','clans','town','valley','frost','delta','keeps','trades','harbor','march','widevalley','widefrost','widedelta','citadel','ironfang','quarry','sigils','portraits','renown','fleet','musterD','nobles','aides','groves','walls','faces','highland','pass','works','ridge','ridgeHero','ridgeAid','ridgeSky','ridgeSea','forge0','forge1','forge2','forge3','forge4','forge5','forge6','forge7','forge8','forge9','forge10','forge11','ironpass','stoneford','sentinel','legion0','legion1','legion2','grounding'].map(k=>[k,image(k)]));
const sounds=Object.fromEntries(['field','river','canopy','greyvale','calls'].map(k=>[k,'data:audio/mpeg;base64,'+read('dist/sound/'+k+'.mp3').toString('base64')]));
const groups=[];
for(const name of ['data','tiled','worlds','systems','map','sea','technology','combat','opponent','mission','engine','saves','scenery','grid','highland','patrolFrames','brush','retinue','heraldry','companyFrames','company','patrol','atlas','atmosphere','diorama','depth','ranks','forged','foundry','animation','valley','motion','moor','field','scale','render','icons','calls','cues','audio','ford','app']){
 let src=text(name+'.js').replace("import './kit.js';",'').replace("new URL('./art/'+key+'.webp',import.meta.url).href","pictures[key]").replace("new URL('./sound/'+key+'.mp3',import.meta.url).href","sounds[key]");
 src=src.replace(/^import \{(.+?)\} from ['"]\.\/(\w+)\.js['"];/gm,(_,bindings,source)=>'const {'+bindings.replace(/\s+as\s+/g,':')+'}=libs.'+source+';');
 src=src.replace(/^export \* from .*;$/gm,'');
 const names=[...src.matchAll(/^export (?:async )?(?:function|const|class) (\w+)/gm)].map(a=>a[1]);
 if(name==='map')names.push('H','T','MAX_SELECTED');
 if(name==='scenery')names.push('dark','timber','oak','wood','white','stone','RED');
 src=src.replace(/^export /gm,'');
 groups.push('libs.'+name+'=(()=>{\n'+src+'\nreturn {'+(name==='engine'?'...libs.map,':'')+names.join(',')+'};\n})();')
}
const script='(()=>{"use strict";const pictures='+JSON.stringify(images)+',sounds='+JSON.stringify(sounds)+',libs={};\n'+groups.join('\n')+'\n})();';
new Script(script);
assert(!script.includes('import.meta')&&!script.includes('new URL('));
const notices=read('dist/THIRD-PARTY.txt').toString('base64');
const all=[text('realm.min.js'),text('pixi.min.js'),text('kit.js'),script].join('\n;\n').replace(/<\/script/ig,'<\\/script');
new Script(all);
html=html.replace('href="THIRD-PARTY.txt"',()=>'href="data:text/plain;charset=utf-8;base64,'+notices+'"');
html=html.replace('<link rel="stylesheet" href="style.css">',()=>'<style>'+css+'</style>').replace('<script type="module" src="app.js"></script>',()=>'<script>'+all+'</script>');
assert(!/<(?:link|script|img)\b[^>]*\b(?:src|href)=/i.test(html));
assert.equal(html.match(/data:image\/webp;base64,/g).length,64+companySheets.length); // Includes the Pixi WebP feature probe.
assert.equal(html.match(/<\/script>/g).length,1);
assert.equal(html.match(/data:audio\/mpeg;base64,/g).length,5);
write(output,html);
console.log('Offline build OK. Embedded '+(63+companySheets.length)+' images and 5 audio tracks. Size:', Buffer.byteLength(html));
