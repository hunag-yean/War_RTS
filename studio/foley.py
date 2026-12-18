"""Greyvale sound workshop. Generate original, dry, mono one-shots with safe guard bands."""
from pathlib import Path
import json, subprocess, numpy as np
from scipy import signal
from scipy.io import wavfile
from math import pi
R=32000
rng=np.random.default_rng(1807)
U=rng.uniform
dst=Path(__file__).resolve().parents[1]/'dist'/'sound'
dst.mkdir(exist_ok=True)
parts=[];marks={};levels={}
def samples(s): return int(round(s*R))
def times(s): return np.arange(samples(s))/R
def buf(s):return np.zeros(samples(s))
def rms(a):return np.sqrt(np.mean(a*a)+1e-12)
def norm(a):return a/rms(a)
def sine(f,t,ph=0):return np.sin(2*pi*f*t+ph)
def phase(f):return np.cumsum(f)*2*pi/R
def filt(y,lo,hi,n=2):
 return signal.sosfilt(signal.butter(n,[lo,hi],fs=R,output='sos',btype='bandpass'),y)
def noise(s,lo,hi):return norm(filt(rng.normal(size=samples(s)),lo,hi))
def put(a,p,b,g=1):
 i=samples(p);n=min(len(a)-i,len(b))
 if n>0:a[i:i+n]+=b[:n]*g
def burst(s,lo,hi,rise=.001,decay=None):
 t=times(s);return noise(s,lo,hi)*np.minimum(1,t/rise)*np.exp(-t/(decay or s*.205))
def knock(f=76,s=.33):
 t=times(s)
 body=np.sin(phase(f*(1+2.15*np.exp(-t/.014))))*.9*np.exp(-t/(s*.22))
 body+=burst(s,55,360)*.48+burst(s,650,5100,decay=.008)*.26
 return body
def modal(freqs,s=.4,decay=.09):
 t=times(s);a=buf(s)
 for i,f in enumerate(freqs):
  a+=sine(f*U(.989,1.011),t,U(0,6.28))*np.exp(-t/(decay*U(.75,1.3)/(1+.1*i)))/(1+.28*i)
 return a*np.minimum(1,t/.0015)/np.sqrt(len(freqs))
def swish(s=.18,bass=False):
 t=times(s);x=t/s
 a=noise(s,70,580)*.58+noise(s,450,2400)*.44+noise(s,2000,8000)*.16
 if bass:a=.63*a+noise(s,40,170)*.85
 return a*np.sin(pi*x)**2
def gravel(s=.23,n=30,base=850):
 a=buf(s)
 for i in range(n):
  p=U(0,1);fr=base*U(.35,2.3)
  g=(1-p)**1.4*U(.13,.7)
  put(a,p*s,burst(U(.016,.07),fr*.6,min(13000,fr*5)),g)
  put(a,p*s,modal([fr,fr*1.8],.06,.009),g*.6)
 return a
def metal(f=820,s=.67):
 freqs=np.array([1,1.43,1.458,2.51,2.58,3.18,4.12,5.4,6.28])*f
 return modal(freqs,s,s*.24)+.42*burst(s,1700,10400,decay=.033)
def plank(s=.31):
 f=U(205,327)
 return .83*knock(126,s)+modal([f,f*1.55,f*2.7,f*3.83,f*5.85],s,.036)+burst(s,900,5400,decay=.022)*.55
def growl(s=1.1,root=56):
 t=times(s);p=t/s
 # Glottal pulses with uneven subharmonic vibration and 3 vocal-tract resonances.
 f=root*(.89+.37*np.sin(pi*p*1.19)+.045*sine(27,t)+.036*noise(s,6,45))
 v=phase(f);src=signal.sawtooth(v,.93)+.34*np.sin(v*.5)+.17*noise(s,200,3000)
 a=sum(g*norm(filt(src,f1,f2)) for g,f1,f2 in [(1.,66,205),(.84,295,520),(.69,650,910),(.31,1050,1470),(.13,1950,3600)])
 return np.tanh(.83*a)*np.sin(pi*p**.76)**1.32*(.83+.19*np.sin(v*.4))
def horn(f,s,fall=0):
 t=times(s);x=t/s;ev=(1-np.exp(-t/.056))*np.minimum(1,(1-x)*4)
 v=phase(f*(1-.062*np.exp(-t/.04)+.0026*sine(5,t)+fall*x*x))
 a=sum(np.sin(i*v)*g*ev**(.36*i) for i,g in enumerate([0,.85,.78,.57,.34,.21,.12,.07,.03]) if i)
 return ev*(.72*a+noise(s,220,790)*.037)
def drum(f=70,s=.83):
 return knock(f,s)*.77+modal([f,f*1.48,f*1.64,f*2.24,f*3.12],s,.18)+.18*burst(s,120,1900)
def glitter(a,notes,spacing=.11,tail=1.4):
 for i,f in enumerate(notes):
  t=times(tail)
  v=(sine(f,t)+.52*sine(f*2.003,t)+.18*sine(f*3.02,t)+.1*sine(f*5.52,t))*np.exp(-t/(tail*.21))*np.minimum(1,t/.008)
  put(a,i*spacing,v,.72/(1+i*.11))
def echo(a,life=.52):
 t=times(life);ir=noise(life,180,5500)*np.exp(-t/(life*.19))*np.minimum(1,t/.021)
 ir=ir/np.linalg.norm(ir)*.21
 for at,g in [(.028,.072),(.047,.09),(.091,.057)]:ir[samples(at)]+=g
 return a+signal.fftconvolve(a,ir)[:len(a)]
def save(key,a,level=.5,room=.45):
 a=filt(a,38,13600)
 if room:a=echo(a,room)
 a=np.tanh(a/np.max(np.abs(a))*1.63)
 n=min(len(a)//3,samples(.042));a[-n:]*=np.linspace(1,0,n)**1.4;a[:8]*=np.linspace(0,1,8)
 a*=.68/np.max(np.abs(a))
 # Anchor the loudest 100 ms of each sound. Gain is separate so a quiet hit keeps its detail.
 q=np.pad(a,(0,3200-len(a)%3200)).reshape(-1,3200)
 peakRms=np.max(np.sqrt(np.mean(q*q,axis=1)))
 gain=min(1.15,level*.15/max(.048,peakRms))
 start=sum(len(p) for p in parts)/R
 marks.setdefault(key,[]).append([round(start,5),round(len(a)/R,5),round(gain,4)])
 parts.extend([a,buf(.104)])
def emit(dstpath,data,rate):
 cmd=['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(R),'-ac','1','-i','pipe:','-map_metadata','-1','-codec:a','libmp3lame','-b:a',rate,str(dstpath)]
 subprocess.run(cmd,input=np.float32(data).tobytes(),check=True)
def work():
 for _ in range(4):
  a=buf(.5);put(a,0,swish(.09),.23);put(a,.055,plank(),1);put(a,.064,gravel(.22,39,1470),.54)
  put(a,.054,burst(.32,168,605),.41);save('chop',a,.48)
  a=buf(.62);put(a,.003,knock(149),.78);put(a,0,burst(.16,1100,9900),.8)
  put(a,.007,metal(U(1030,1220),.53),.62);put(a,.046,gravel(.27,28,2160),.42);save('mine',a,.44)
  a=buf(.4);put(a,0,plank());put(a,0,metal(U(690,810),.26),.46);put(a,.061,plank(.16),.32);save('hammer',a,.52)
 for _ in range(2):
  a=buf(.66);put(a,0,knock(110),.63);put(a,.018,burst(.24,360,2300),.35)
  for i,p in enumerate([.013,.045,.076,.135,.174,.205,.262]):
   f=U(1770,2870);put(a,p,modal([f,f*1.32,f*2.06,f*2.6],.32,.067),U(.23,.56))
  save('gold',a,.52)
  a=buf(.58)
  for p,g in [(0,1),(.068,.82),(.155,.43),(.244,.25)]:put(a,p,plank(),g)
  put(a,.04,gravel(.39,47,580),.4);save('wood',a,.48)
  a=buf(.75);put(a,0,knock(77,.58));put(a,.043,gravel(.48,54),.8);put(a,.14,plank(.36),.6);save('place',a,.85)
def fight():
 for _ in range(5):
  a=buf(.82);put(a,0,swish(.126),.56);put(a,.067,metal(U(514,855)),.87)
  put(a,.067,knock(U(88,126)),1.15);put(a,.08,burst(.29,370,2600),.65)
  put(a,.10,metal(U(985,1350),.33),.44);put(a,.109,gravel(.23,14),.36);save('slash',a,.99)
  a=buf(.61);put(a,0,swish(.108),.33);put(a,.05,knock(U(65,135),.35),1)
  put(a,.056,burst(.2,270,1750),.45);put(a,.062,gravel(.2,25),.34);save('spark',a,.62)
 for _ in range(3):
  a=buf(1.13);put(a,0,swish(.174,True),.5);put(a,.085,knock(52,.72),1.3);put(a,.083,drum(83),.82)
  put(a,.09,burst(.42,180,1750),.91);put(a,.123,plank(),.68);put(a,.11,gravel(.51,58),.62)
  put(a,.124,noise(.62,36,122)*np.exp(-times(.62)*5),.89);save('smash',a,1.32,.92)
  a=buf(.46);put(a,0,burst(.21,665,5900),.8);put(a,.008,modal([177,358,737,1426],.18,.029),.67)
  put(a,.024,swish(.215),.56);t=times(.19);put(a,.03,sine(1330-785*t,t)*np.sin(pi*t/.19)**2,.1);save('bolt',a,.56)
  a=buf(.94);put(a,0,plank());put(a,.019,knock(72,.55),1.28);put(a,.04,swish(.48,True),.72)
  for j in range(8):put(a,.015+j*.019,modal([188+45*j,530+48*j],.07,.022),.65)
  save('stone',a,1.05)
  a=buf(.93);put(a,0,swish(.42),.82);t=times(.35)
  put(a,0,np.sin(phase(840*np.exp(-t*4)))*np.sin(t/.35*pi),.51);put(a,.04,metal(755,.54),.39);save('magic',a,.72)
  a=buf(1.12);put(a,0,burst(.37,230,5150),1.25);put(a,.007,knock(54,.84),1.32)
  put(a,.032,burst(.9,49,355),1.12);put(a,.095,burst(.65,240,1450),.45);save('broadside',a,1.09,.8)
  a=buf(1.88);put(a,.003,burst(.31,420,8050),.96);put(a,0,knock(U(48,66),.8),1.38)
  put(a,.022,burst(1.24,50,450),1.3);put(a,.038,burst(1.55,42,109,.02,.36),1.04)
  put(a,.105,gravel(.82,110,680),.95);put(a,.176,gravel(1.29,60,1630),.52);save('blast',a,1.36,1.24)
  a=buf(.9);put(a,0,swish(.31),.4);put(a,.156,knock(85,.46));put(a,.184,gravel(.39,23),.54);put(a,.179,metal(625,.39),.45);save('fall',a,.72)
  a=buf(2.46);put(a,.01,burst(1.89,50,370,.18,.6),.77)
  for j in range(14):
   p=U(0,1.5);put(a,p,plank(),.88-p*.44);put(a,p+.015,knock(U(56,107),.42),1-p*.39)
  put(a,.05,gravel(1.47,200,645),.64);put(a,.65,burst(1.4,42,115),1.1);put(a,.65,gravel(1.68,165,980),.81);save('collapse',a,1.26,1.29)

def magic():
 for j in range(2):
  a=buf(2.24);put(a,0,burst(.53,740,6600),.9);put(a,.016,knock(66,.88),1.19)
  for i in range(10):put(a,U(0,.36),burst(U(.03,.26),170,5500),U(.24,.84))
  put(a,.062,burst(1.83,45,180,.093,.46),1.24);put(a,.37,burst(1.33,53,280,.13,.39),.85)
  put(a,.035,metal(372,1.4),.58);save('thunder',a,1.33,1.4)
  a=buf(1.87);put(a,.002,swish(.54,True),1.1);put(a,.27,burst(1.23,97,2780),1.13)
  put(a,.27,knock(50,.89),1.62);put(a,.32,gravel(1.21,160,1370),.7);save('meteor',a,1.24,1.32)
 a=buf(2.18);glitter(a,[587.33,880,1174.66,1318.51,1760,2349.32],.083,1.61);put(a,0,swish(1.18),.13)
 t=times(2);put(a,0,sum(sine(f,t) for f in [293.67,440,659.25])*np.sin(pi*t/2)**1.7,.13);save('grace',a,.85,1.6)
def interaction():
 for j in range(3):
  a=buf(.19);put(a,0,plank(.072));put(a,.018,metal(811,.13),.34);save('click',a,.37,.21)
  a=buf(.39);put(a,0,burst(.19,235,1280,.014),.48);put(a,.027,knock(151,.14));put(a,.048,plank(.16),.57);save('order',a,.53)
  a=buf(.58);put(a,0,swish(.125),.44);put(a,.043,metal(755,.47),.86);put(a,.052,knock(97,.25));save('attack',a,.69)
  a=buf(.45);put(a,0,plank(.21),.64);put(a,.09,plank(.23));put(a,.092,gravel(.27,23),.54);save('worker',a,.57)
  a=buf(.66);put(a,0,swish(.22),.35);put(a,.05,metal(580,.38),.47);put(a,.144,knock(116,.31));put(a,.155,metal(705,.42),.62);save('soldier',a,.65)
  a=buf(.36);put(a,0,knock(U(84,127),.14),.71);put(a,.002,burst(.23,120,990),.64);put(a,.015,gravel(.19,19),.38);save('foot',a,.32,.22)
  a=buf(.51);put(a,.002,knock(60,.34),1.11);put(a,.01,gravel(.23,24,465),.55);save('stomp',a,.59)
  a=buf(.45);put(a,0,plank(.14));put(a,.092,plank(.18));put(a,.096,knock(103,.22));save('hoof',a,.48)
  a=buf(.66);put(a,0,swish(.41,True));put(a,.071,swish(.27),.57);save('wing',a,.43)
  a=buf(.9);put(a,.002,burst(.71,180,2800,.076,.23));put(a,.063,gravel(.61,78,620),.58);save('spray',a,.45)
  a=buf(1.39);put(a,0,growl(1.09,U(55,64)));put(a,.012,burst(.89,68,410,.15,.38),.26);put(a,.003,knock(62,.62),.74);save('giant',a,.89,.97)
  a=buf(.87);put(a,0,growl(.58,U(84,94)));put(a,.05,metal(555,.36),.44);save('orc',a,.65)
 for key,notes in [('ready',[587.33,880]),('built',[440,587.33,880]),('research',[293.66,440,659.25,880]),('mystic',[440,659.25])]:
  a=buf(1.65);glitter(a,notes,.106,1.23)
  if key=='built':put(a,0,plank(.23),.67)
  if key=='mystic':put(a,0,swish(.71),.32)
  save(key,a,.62,.9)
 for key in ['humanStart','orcStart','alarm','victory','defeat']:
  a=buf(3.68 if key in ['victory','defeat'] else 2.06)
  if key=='humanStart':notes=[(0,146.83,.46),(.36,220,1.14)]
  if key=='orcStart':notes=[(.08,110,1.44),(.41,109.3,1.19)]
  if key=='alarm':notes=[(0,220,.32),(.36,220,.59)]
  if key=='victory':notes=[(0,146.83,.36),(.29,220,.37),(.58,293.66,1.92),(.58,185,1.75),(.58,110,1.93)]
  if key=='defeat':notes=[(0,146.83,.89),(.68,130.81,.88),(1.35,110,1.56)]
  for p,f,s in notes:put(a,p,horn(f,s,-.07 if key in ['defeat','orcStart'] else 0),.55)
  if key!='alarm':
   for p in ([0,.215,.6,.88] if key=='orcStart' else [0,notes[-1][0]]):put(a,p,drum(68),.72)
  save(key,a,.79,1.41)
def wild():
 for j in range(4):
  a=buf(1.76)
  for i in range(3+j):
   t=times(.186);f=U(2000,2700);p=t/.186
   y=np.sin(phase(f*(.91+U(.21,.52)*np.sin(p*pi*1.15)+.04*sine(34,t))))*np.sin(p*pi)**2
   put(a,.21*i,y,U(.28,.69))
  save('bird',a,.28,1.1)
def landscape(key,length):
 n=length+2;t=times(n)
 if key=='wind':
  breeze=(1+.21*sine(.16,t)+.22*sine(.29,t)+.15*sine(.091,t))
  a=noise(n,67,370)*breeze+noise(n,340,1450)*.35
  a+=noise(n,1560,5150)*.135*(1+.57*sine(.19,t))
  for i in range(160):put(a,U(0,n-.4),gravel(.43,13,1700),U(.04,.32))
 else:
  a=noise(n,96,500)*.72+noise(n,450,1620)*.62+noise(n,1750,7150)*.23
  for i in range(2450):
   p=times(.063);f=U(490,1900)
   put(a,U(0,n-.1),sine(f*(1+p*U(1.6,4.7)),p)*np.exp(-p*93)*np.minimum(p*1350,1),U(.1,1.62))
 w=times(2)/2*pi/2
 a[:len(w)]=a[:len(w)]*np.sin(w)+a[-len(w):]*np.cos(w)
 return norm(a[:samples(length)])*.118
if __name__=='__main__':
 work();fight();magic();interaction();wild()
 bank=np.hstack(parts)
 emit(dst/'field.mp3',bank,'112k')
 emit(dst/'canopy.mp3',landscape('wind',16),'80k')
 emit(dst/'river.mp3',landscape('river',12),'80k')
 print(len(marks),'families',sum(map(len,marks.values())),'cues',len(bank)/R,'seconds')
 (dst.parent/'cues.js').write_text('// Start, duration (seconds), calibrated playback gain. Generated by studio/foley.py.\nexport const cues='+json.dumps(marks,separators=(',',':'))+';\n')

