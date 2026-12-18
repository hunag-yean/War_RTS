import {build} from 'esbuild';
import {readFileSync,writeFileSync,existsSync,readdirSync} from 'node:fs';
import {gzipSync} from 'node:zlib';
const base='studio/sentinel/',dir=process.argv[2];
const bundle=base+'rigs.json';
if(dir){
 const keys=readdirSync(dir).filter(v=>v.endsWith('.kf3')).sort().map(v=>v.slice(0,-4));
 if(keys.length!==12)throw Error('Expected 12 rigs');
 const packed=gzipSync(Buffer.concat(keys.map(k=>readFileSync(dir+'/'+k+'.kf3'))),{level:9}).toString('base64');
 writeFileSync(bundle,JSON.stringify({keys,packed})+'\n')
}
const rigs=readFileSync(bundle,'utf8'),wasm=readFileSync(base+'iron.wasm').toString('base64');
const bit=readFileSync('dist/THIRD-PARTY.txt','utf8').split('\n\nBabylon.js ')[0];
const license=readFileSync('node_modules/@babylonjs/core/license.md','utf8').replace(/[ \t]*\r?\n/g,'\n').trimEnd()+'\n';
writeFileSync('dist/THIRD-PARTY.txt',bit+'\n\nBabylon.js 8.30.0\nCopyright (c) Microsoft Corporation and contributors\n'+license);
await build({entryPoints:[base+'world.js'],bundle:true,outfile:'dist/realm.min.js',format:'iife',minify:true,target:'es2020',legalComments:'inline',
 plugins:[{name:'forge',setup(b){
  b.onResolve({filter:/supplies\.js$/},()=>({path:'all',namespace:'actors'}));
  b.onLoad({filter:/.*/,namespace:'actors'},()=>({contents:'export const wasm="'+wasm+'";export const {keys,packed}='+rigs}))
 }}]});
console.log('Babylon rig runtime bundled');

