// Dependency compilation is local; neither version needs a CDN.
import {build} from 'esbuild';
import {readFileSync as read,writeFileSync as write,existsSync} from 'node:fs';
const get=n=>read('node_modules/'+n,'utf8');
const license=['pixi.js-legacy','@pixi/utils/node_modules/eventemitter3','earcut','ismobilejs','url','easystarjs','heap','rbush','quickselect','bitecs','howler','yuka'].map(name=>{
 const f=name+'/LICENSE';
 const notice=name==='heap'?get('heap/README.md').split('Ported by').at(-1):get(existsSync('node_modules/'+f)?f:f+'.md');
 return name+' '+JSON.parse(get(name+'/package.json')).version+'\n'+notice
}).join('\n\n');
const source=JSON.parse(get('bitecs/dist/core/index.mjs.map'));
if(!source.sourcesContent?.every(Boolean))throw Error('Missing bitECS source');
const notices=license+'\n\nbitECS 0.4.0 / MPL-2.0 / original core sources follow.\n'+source.sources.map((s,i)=>'\n'+s+'\n'+source.sourcesContent[i]).join('\n');
write('dist/THIRD-PARTY.txt',notices);
write('dist/pixi.min.js',get('pixi.js-legacy/dist/pixi-legacy.min.js').split('//# sourceMappingURL=')[0]);
await build({stdin:{contents:`
import EasyStar from 'easystarjs';
import RBush from 'rbush';
import {createWorld,addEntity,addComponent,removeEntity,query} from 'bitecs';
import {Howl,Howler} from 'howler';
import {State,StateMachine} from 'yuka';
globalThis.KF={Star:EasyStar.js,RBush,ecs:{createWorld,addEntity,addComponent,removeEntity,query},Howl,Howler,State,StateMachine};
`,resolveDir:process.cwd()},bundle:true,format:'iife',minify:true,target:'es2020',outfile:'dist/kit.js',
 banner:{js:'/*! Dependencies & MPL-2.0 source in THIRD-PARTY.txt */'}});
console.log('Vendor bundle and notices ready');
