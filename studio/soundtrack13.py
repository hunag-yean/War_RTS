"""Mix the crossing13.cjs event log with the game's Foley and ambience. Requires FFmpeg and NumPy."""
import json,numpy as np,subprocess as sp,sys
from pathlib import Path
cues=json.loads(Path("dist/cues.js").read_text().split("export const cues=")[1].split(";")[0])
def track(name):
 return np.frombuffer(sp.check_output(['ffmpeg','-v','error','-i','dist/sound/'+name+'.mp3','-ar','44100','-ac','1','-f','f32le','-']),np.float32)
f=track('field');n=round(397/30*44100);out=np.zeros((n,2),float)
for k,vol in [('river',.035),('canopy',.014)]:
 a=np.resize(track(k),n);out+=a[:,None]*(vol/max(abs(a).max(),1e-4))
def hit(t,name,x,vol=1):
 if name not in cues:return
 off,secs,amp=cues[name][int(t*21)%len(cues[name])]
 start=round(t*44100);a=f[round(off*44100):round(off*44100)+round(secs*44100)][:n-start];pan=np.clip((x-24.55)/10,-.8,.8)
 if len(a):out[start:start+len(a)]+=a[:,None]*amp*vol*np.sqrt([1-pan,1+pan])
for i in range(8):
 hit(1.28+i*.25,'stomp',21+i*.53,.51);hit(1.4+i*.25,'foot',20+i*.56,.34)
 if i>=3:hit(1.43+i*.25,'hoof',28-(i-3)*.54,.35)
for t,kind,cue,actor,heavy,x,y in json.load(open(sys.argv[1]+'.json')):
 name='smash' if actor=='cyclops' and kind=='slash' else kind
 hit(t,name,x,{'smash':.89,'slash':.54,'spark':.28,'grace':.25}.get(name,.42))
out=np.tanh(out*1.32);out[:4410]*=np.linspace(0,1,4410)[:,None];out[-22050:]*=np.linspace(1,0,22050)[:,None]
out*=.91/max(.001,abs(out).max())
sp.run(['ffmpeg','-v','error','-y','-i',sys.argv[1],'-f','f32le','-ar','44100','-ac','2','-i','pipe:0','-c:v','copy','-c:a','aac','-b:a','160k','-movflags','+faststart',sys.argv[2]],input=out.astype('<f4').tobytes(),check=True)

