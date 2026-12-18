"""An original 32-bar, 6/8 cue for Greyvale. Requires libfluidsynth and local GM instruments.
Only the finished stereo performance ships in the game, never the soundfont."""
import numpy as np, ctypes as C, subprocess
from scipy import signal
from foley import R, dst, drum, noise, times, samples, put, rms, burst, norm
lib=C.CDLL('libfluidsynth.so.3')
lib.new_fluid_settings.restype=C.c_void_p
lib.new_fluid_synth.restype=C.c_void_p
settings=C.c_void_p(lib.new_fluid_settings())
lib.fluid_settings_setnum(settings,b'synth.sample-rate',C.c_double(R))
lib.fluid_settings_setnum(settings,b'synth.gain',C.c_double(.69))
lib.fluid_settings_setint(settings,b'synth.chorus.active',0)
lib.fluid_settings_setint(settings,b'synth.reverb.active',0)
synth=C.c_void_p(lib.new_fluid_synth(settings))
sf=lib.fluid_synth_sfload(synth,b'/usr/share/sounds/sf2/TimGM6mb.sf2',1)
assert sf>=0
for c,(program,vol,pan) in enumerate([(46,91,45),(49,68,71),(42,71,84),(73,71,53),(60,63,78),(48,54,37),(45,76,88),(71,63,59)]):
 assert lib.fluid_synth_program_select(synth,c,sf,0,program)==0
 lib.fluid_synth_cc(synth,c,7,vol);lib.fluid_synth_cc(synth,c,10,pan)
rng=np.random.default_rng(47)
events=[]
beat=.42;length=beat*6*32
def note(track,b,d,pitch,dyn):
 start=b*beat+.046+rng.uniform(-.016,.016)
 events.append((samples(start),track,pitch,round(dyn+rng.uniform(-3,3))))
 events.append((samples(start+d*beat),track,pitch,0))
# Root, open fifth and four treble harp tones. D minor with a Dorian turn.
h={
 'd':[38,45,50,57,62,65],'b':[34,41,46,53,62,65],'f':[41,48,53,57,60,65],
 'c':[36,43,48,55,60,64],'g':[31,38,50,55,58,62],'a':[33,40,48,52,57,64],
 'G':[31,38,47,55,59,62],'A':[33,40,49,52,57,64],'s':[33,40,50,52,57,62]}
changes='dbfc'+'dgbc'+'dfcb'+'gdbA'+'dbfc'+'bgds'+'dGfc'+'gbdA'
assert len(changes)==32
motifs=[
 [],[(1,69,1.4),(3,72,1.6),(5,74,.84)],[(0,72,2.6),(3,69,2.6)],[(0,67,3.4),(4,64,1.4)],
 [(0,65,2.4),(3,69,1.52),(5,67,.79)],[(0,65,1.7),(2,62,3.5)],[(0,62,2.4),(3,65,2.6)],[(0,64,3.7)],
 [(0,74,2.74),(3,69,1.48),(5,72,.83)],[(0,77,2.7),(3,76,.9),(4,74,1.75)],
 [(0,72,2.46),(3,67,1.71),(5,69,.86)],[(0,70,2.7),(3,65,2.69)],
 [(0,67,2),(2,69,.79),(3,70,2.48)],[(0,69,2.76),(3,65,1.66),(5,64,.81)],
 [(0,62,2.62),(3,65,2.32)],[(0,64,3.49),(4,61,1.38)],
 [(0,62,4.46),(5,65,.81)],[(0,65,2.58),(3,70,2.64)],[(0,69,4.5)],[(0,67,2.65),(3,64,2)],
 [(0,65,2.7),(3,62,1.46),(5,65,.83)],[(0,67,2.64),(3,70,1.69),(5,67,.75)],
 [(0,69,4.64)],[(0,64,3.57)],[(0,65,2.6),(3,69,1.71),(5,74,.81)],
 [(0,71,2.54),(3,67,2.69)],[(0,69,1.8),(2,72,.88),(3,77,2.7)],[(0,76,1.7),(2,74,.84),(3,72,2.59)],
 [(0,70,2.66),(3,67,1.71),(5,65,.79)],[(0,62,4.66)],[(0,57,2.52),(3,62,2.08)],[(0,61,3.58)]]
perc=np.zeros(samples(length+5))
for i,k in enumerate(changes):
 b=i*6;ch=h[k];full=i>=8 and i<29
 note(2,b,5.65,ch[0],47 if full else 36)
 if i not in (0,31):
  for j in [1,2,3]:note(1,b+.03*j,5.79,ch[j],(44 if full else 32)-j)
 if i>=16 and i<29:
  note(5,b,5.57,ch[4],33)
  for t in [0,3]:note(6,b+t,.85,ch[1 if t else 0]+12,53 if t==0 else 41)
 pattern=[[1,3,4,5,4,3],[2,3,5,4,3,4],[1,3,4,5,3,4],[2,3,4,3,5,3]][i%4]
 for j,n in enumerate(pattern):
  if i in (7,15,23,31) and j>3 or not full and j==4:continue
  note(0,b+j,.95 if j%3 else 1.83,ch[n]+(12 if i in (0,6,14,28) and j>2 else 0),[68,45,52,60,46,38][j])
 for j,p,d in motifs[i]:
  tr=7 if i<8 else 3 if i<16 or 24<=i<30 else 4
  note(tr,b+j,d,p-(12 if tr==4 else 0),60 if j==0 else 53)
 if 16<=i<23:
  note(3,b+3,2.39,ch[4]+12,39)
 if 8<=i<29:
  for j,g in [(0,.92),(3,.48),(5,.23)]:
   if j and i<16: continue
   put(perc,b*beat+beat*j+.05,drum(64 if j==0 else 92),.028*g)
 if i in (7,15,23):
  a=times(2.15);put(perc,b*beat+.39,noise(2.15,2000,7000)*np.sin(a*np.pi/2.15)**3,.0018)
out=np.zeros((len(perc),2),np.float32)
index=0
def render(end):
 global index
 while index<end:
  n=min(8192,end-index);p=C.c_void_p(out[index:].ctypes.data)
  lib.fluid_synth_write_float(synth,n,p,0,2,p,1,2);index+=n
for p,c,k,v in sorted(events):
 render(p)
 if v:lib.fluid_synth_noteon(synth,c,k,v)
 else:lib.fluid_synth_noteoff(synth,c,k)
render(len(out))
lib.delete_fluid_synth(synth);lib.delete_fluid_settings(settings)
mix=out.astype('float64');mix*=.055/rms(mix)
mix+=perc[:,None]
for c in (0,1):
 t=times(3.4)
 ir=noise(3.4,160,4600)*np.exp(-t*2.22)*np.minimum(1,t/.094)
 ir=ir/np.linalg.norm(ir)*.4
 for p,a in [(.047,.13),(.082,.082),(.134,.06)]:ir[samples(p)+c*187]+=a
 mix[:,c]+=signal.fftconvolve(mix.mean(axis=1),ir)[:len(mix)]
size=samples(length);mix[:len(mix)-size]+=mix[size:];mix=mix[:size]
mix=signal.sosfilt(signal.butter(2,[45,11900],fs=R,btype='bandpass',output='sos'),mix,axis=0)
mix=np.tanh(mix*(.122/rms(mix)))*.83
print(length,'seconds. Peak',abs(mix).max(),'RMS',rms(mix))
subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(R),'-ac','2','-i','pipe:','-b:a','128k',str(dst/'greyvale.mp3')],input=np.float32(mix).tobytes(),check=True)

