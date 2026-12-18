"""Blender 4.3 / Kingdom Frontier. Build 12 editable jointed miniatures, then
sample their keyed part transforms into the offline renderer's local mesh format.
Coordinates: Z-up, Y forward. The camera looks toward the origin from +Y.
Run from repository root with blender -b -t 6 -P studio/foundry/forge.py -- /tmp/forge.
"""
import bpy, os, sys, struct, math
from math import pi,cos,sin
from mathutils import Vector as V, Matrix as M
out=sys.argv[sys.argv.index('--')+1]
os.makedirs(out,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.frame_end=24
scene.render.fps=14
scene.unit_settings.system='METRIC'
def tr(p):return M.Translation(V(p))
def rot(a,k):return M.Rotation(a,4,k)
def at(p,r):return tr(p)@r@tr(-V(p))
I=M.Identity(4)
palette=dict(ink='191726', iron='394252', gun='657184',steel='96b2c8',silver='edf7ff',gold='f3b035',copper='ba6625', ivory='ffdea1',wood='99522b', hide='653326',belt='382126',blue='1148e6',navy='132589',azure='299bff',crim='941327',red='e81c19',flame='ff611b',ash='51414d',coal='241f2e',moss='6ca632',pine='355c29',sage='99c653',skin='f0a15c',clay='bc6539',soil='83452e',scar='7c2e1a',glow='ffce2a',magic='28ebff',blood='ad1718',plum='571e3c',bone='fff3cd',mail='506480',dusk='2e2550',purple='9835be',cream='f5e6ca')
# Low-chroma metal, dark wool and rawhide in the same palette as the cold river.
palette.update(ink='171b1a',iron='3f4444',gun='69675e',steel='969d9b',silver='d1cfc1',
 gold='c69450',copper='936039',ivory='d4bc91',wood='784f36',hide='634538',
 belt='362b24',blue='245a97',navy='1d3656',azure='5297b8',crim='611e1c',red='ac3021',
 flame='fe7c21',ash='665953',coal='272421',moss='78815a',pine='414932',sage='8e9261',
 skin='bc8764',clay='96816b',soil='755646',bone='e6d5b2',magic='69c6e3',mail='54616a',cream='cfb993')
mats={}
def material(k):
 if k not in mats:
  hex=palette[k]; m=bpy.data.materials.new(k);m.diffuse_color=[(v/255)**2.2 for v in bytes.fromhex(hex)]+[1]
  m.metallic=.62 if k in ['iron','steel','gun','gold','silver','mail','copper'] else .05
  m.roughness=.31 if m.metallic>.3 else .65
  mats[k]=m
 return mats[k]
def mesh(k,vs,fs,smooth=False):
 me=bpy.data.meshes.new(k)
 # Keep feet on the world plane and reduce head, limb and shoulder bulk.
 points=[]
 for x,y,z in vs:
  if part=='head':
   head_scale=.91 if giant else .82 if red else .77
   x*=head_scale;y=(y-.046)*head_scale+.046;z=(z-1.415)*head_scale+1.415
  if not part.startswith('hoof') and part!='horse':
   x*=.89 if giant else .86 if red else .786
   y*=.97 if giant else .88
   if not rider:z+=.076*min(.9,z)
  points.append((x,y,z))
 me.from_pydata(points,[],fs);me.update()
 if smooth:
  for p in me.polygons:p.use_smooth=True
 me.materials.append(material(k))
 ob=bpy.data.objects.new(part+' '+k,me)
 collection.objects.link(ob);ob.parent=joints[part]
 parts.append(ob)
def group(key):
 global part
 part=key
 if key not in joints:
  ob=bpy.data.objects.new(key,None);ob.empty_display_type='PLAIN_AXES';ob.empty_display_size=.12;collection.objects.link(ob)
  ob.parent=root;joints[key]=ob
def loft(k,rings,n=12,sm=False,ofs=0):
 v=[];f=[]
 for i,(x,y,z,a,b) in enumerate(rings):
  for j in range(n):
   t=2*pi*j/n+ofs
   v.append((x+a*cos(t),y+b*sin(t),z))
   if i:
    a0=(i-1)*n+j;b0=(i-1)*n+(j+1)%n
    f.append((a0,b0,b0+n,a0+n))
 f+=[tuple(reversed(range(n))),tuple(range(len(v)-n,len(v)))]
 mesh(k,v,f,sm)
def orb(k,p,r,n=12,m=8):
 x,y,z=p;a,b,c=(r,r,r) if type(r)!=tuple else r
 loft(k,[(x,y,z+c*sin(t),max(a*cos(t),.001),max(b*cos(t),.001)) for t in [(i/m-.5)*pi for i in range(m+1)]],n,True)
def rod(k,p,q,r,s=None,n=9):
 if s==None:s=r
 d=(V(q)-V(p)).normalized();a=d.cross(V((0,0,1)) if abs(d.z)<.92 else V((0,1,0))).normalized();b=d.cross(a)
 v=[V(c)+f*(cos(2*pi*i/n)*a+sin(2*pi*i/n)*b) for c,f in [(p,r),(q,s)] for i in range(n)]
 f=[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
 f.extend([tuple(reversed(range(n))),tuple(range(n,2*n))]);mesh(k,v,f)
def curve(k,pts,n=10):
 for i in range(len(pts)-1):
  a,b=pts[i:i+2];rod(k,a[:3],b[:3],a[3],b[3],n)
  if i and a[3]>.025:orb(k,a[:3],a[3]*.99,n,5)
def panel(k,pts,vec):
 n=len(pts);vs=list(pts)+[V(p)+V(vec) for p in pts]
 fs=[tuple(range(n)),tuple(reversed(range(n,2*n)))]
 fs.extend((i,i+n,n+(i+1)%n,(i+1)%n) for i in range(n));mesh(k,vs,fs)
def box(k,p,r):
 x,y,z=p;a,b,c=r
 panel(k,[(x-a,y-b,z-c),(x+a,y-b,z-c),(x+a,y+b,z-c),(x-a,y+b,z-c)],(0,0,c*2))
def band(k,z,rx,ry,h,y=0,x=0):
 loft(k,[(x,y,z-h/2,rx,ry),(x,y,z+h/2,rx,ry)],14)
def jewel(x,y,z,s,k='magic'):
 orb('gold',(x,y,z),(s*1.25,s*.72,s*1.44),8,5);orb(k,(x,y+s*.42,z),(s*.9,s*.65,s),7,5)
def cloak():
 group('mantle')
 for side in range(5):
  a=(side-2.5)*.4;b=a+.41
  def v(t,h):
   return (t*(.49-.13*h),-.51+.29*h+.08*t*t+.036*cos(5*pi*t),.38+.085*abs(t)+h*.94)
  panel(team if side%2==0 else dark,[v(a,0),v(b,0),v(b,1),v(a,1)],(0,-.04,.015))
  panel('gold',[v(a,.045),v(b,.045),v(b,.092),v(a,.092)],(0,-.056,0))
 panel('gold',[(0,-.487,.59),(.12,-.459,.87),(0,-.43,1.07),(-.12,-.459,.87)],(0,-.04,0))
def shield(x,y,z,s):
 def kite(k,offset,r):
  pts=[(-.33,.3),(0,.42),(.33,.3),(.29,-.08),(0,-.45),(-.29,-.08)]
  for d in (-1,1):
   panel(k,[(x+d*abs(a)*r*s,y+(offset-abs(a)*.5)*s,z+b*r*s) for a,b in pts[1:5]],(0,-.036,0))
 kite('iron',.16,1.05);kite('gold',.21,1);kite(team,.244,.84)
 for a in (-1,1):
  panel('bone',[(x,y+.29*s,z-.23*s),(x+a*.19*s,y+.21*s,z+.19*s),(x,y+.29*s,z+.09*s)],(0,-.026,0))
 jewel(x,y+.3*s,z+.06*s,.067*s,'azure')
def blade(x,y,z):
 rod('belt',(x,y,z-.26),(x,y,z+.22),.05)
 orb('gold',(x,y,z-.24),.073)
 curve('gold',[(x,y-.21,z+.16,.045),(x,y,z+.23,.069),(x,y+.21,z+.16,.045)])
 for a in [-1,1]:
  ps=[(x,y,z+.2),(x,y+a*.095,z+.29),(x,y+a*.068,z+.94),(x,y,z+1.19)]
  mesh('silver' if a<0 else 'steel',ps+[(x+.048,y,z+.29),(x-.048,y,z+.29)],[(0,1,2,3),(0,4,1),(4,3,2,1),(0,5,1),(5,1,2,3)])
 jewel(x+.041,y,z+.24,.048)
def axe(x,y,z):
 rod('wood',(x,y,z-.33),(x,y,z+.91),.061,.046)
 for a in (-.26,.55,.84):
  rod('gold',(x,y,z+a),(x,y,z+a+.063),.073)
 for s in (1,-1):
  if s<0 and not lord:continue
  def wing(k,r,scale):
   pts=[(.015,.62),(.21,.56),(.39,.4),(.47,.77),(.39,1),(.13,.86),(.015,.85)]
   panel(k,[(x-r,y+v*s*scale,z+w) for v,w in pts],(2*r,0,0))
  wing('silver',.047,1);wing('gun',.062,.8)
  orb('red',(x,y+.14*s,z+.74),.084)
 rod('steel',(x,y,z+.86),(x,y,z+1.09),.082,.001)
def maul(x,y,z):
 rod('wood',(x,y,z-.3),(x,y,z+.71),.08,.125)
 rod('gold',(x,y,z-.32),(x,y,z-.21),.112)
 rod('hide',(x,y,z+.45),(x,y,z+1.08),.16,.225)
 for l in [.52,.86,1.055]:rod('iron',(x,y,z+l-.065),(x,y,z+l+.035),.21 if l<.8 else .25)
 for l in [.62,.99]:rod('red',(x,y,z+l-.037),(x,y,z+l+.024),.22)
 for i in range(6):
  a=pi*i/3
  rod('ivory',(x+.16*cos(a),y+.16*sin(a),z+.84),(x+.395*cos(a),y+.395*sin(a),z+.94),.077,.001)
 rod('gun',(x,y,z+1.08),(x,y,z+1.31),.12,.001)
def staff(x,y,z):
 rod('wood',(x,y,z-.85),(x,y,z+1.04),.044,.06)
 for h in (.56,.81,.98):rod('gold',(x,y,z+h),(x,y,z+h+.064),.083)
 for s in [-1,1]:
  curve('bone' if red else 'gold',[(x,y,z+.9,.045),(x,y+s*.19,z+1.06,.058),(x,y+s*.14,z+1.32,.005)])
 orb('flame' if red else 'magic',(x,y,z+1.14),(.146,.14,.18),9,6)
def spear(x,y,z):
 rod('wood',(x,y,z-.76),(x,y,z+.95),.037)
 for h in (.65,.79):rod('red',(x,y,z+h),(x,y,z+h+.09),.061)
 rod('steel',(x,y,z+.87),(x,y,z+1.3),.115,.001,5)
def bow(x,y,z):
 for side in [-1,1]:
  curve('wood',[(x,y,z,.037),(x,y-.045,z+.32*side,.04),(x,y-.28,z+.63*side,.033),(x,y-.29,z+.78*side,.004)])
  rod('gold',(x,y-.22,z+.55*side),(x,y-.27,z+.62*side),.04)
  rod('cream',(x,y-.29,z+.74*side),(x,y-.38,z),.009)
 rod('wood',(x,y-.48,z),(x,y+.38,z),.017)
 rod('steel',(x,y+.34,z),(x,y+.49,z),.05,.001)
def face():
 # Engine miniatures need a clear brow, jaw and team-colored outline.
 group('head')
 if red:
  sy=.14 if giant else .105
  s='clay' if giant else 'moss'
  orb(s,(0,sy,1.645),(.31,.285,.314) if giant else (.28,.26,.288))
  orb(s,(0,sy+.15,1.52),(.302,.237,.18) if giant else (.238,.212,.156))
  orb('belt',(0,sy+.316,1.553),(.215,.064,.048))
  for a in (-1,1):
   if not giant:
    rod('moss',(a*.18,.07,1.66),(a*.478,-.08,1.81),.112,.001,6)
    orb('ink',(a*.105,.331,1.719),(.108,.066,.066))
    orb('glow',(a*.108,.383,1.72),(.05,.031,.032))
    rod('pine',(a*.012,.393,1.746),(a*.242,.278,1.81),.05,.038)
   curve('bone',[(a*.15,sy+.286,1.45,.059),(a*.188,sy+.351,1.57,.047),(a*.21,sy+.365,1.71 if giant else 1.67,.002)])
  if giant:
   orb('ink',(0,.389,1.782),(.187,.075,.146))
   orb('glow',(0,.427,1.795),(.145,.074,.086))
   for a in [-1,1]:
    rod('soil',(0,.481,1.849),(a*.224,.328,1.921),.047,.078)
    rod('clay',(a*.03,.489,1.859),(a*.219,.351,1.959),.042,.066)
    rod('soil',(a*.115,.429,1.679),(a*.223,.299,1.716),.03,.047)
    for j in range(3):rod('ivory',(a*(.04+j*.042),.478,1.527),(a*(.03+j*.046),.49,1.591),.027,.005,6)
   orb('flame',(0,.49,1.8),.069)
   orb('ink',(0,.56,1.803),(.041,.032,.059))
   orb('silver',(-.022,.586,1.843),.009)
   band('iron',1.926,.249,.228,.06,.096)
   for i in [-1,1]:
    curve('bone',[(.217*i,.075,1.87,.098),(.394*i,.021,1.95,.079),(.45*i,.005,2.14,.003)])
   orb('clay',(0,.424,1.654),(.1,.082,.059))
  else:
   orb(s,(0,.383,1.63),(.087,.068,.07))
   if caster or lord:
    for a in [-1,1]:curve('ivory',[(a*.208,.01,1.803,.1),(a*.349,-.03,1.956,.08),(a*.312,.03,2.196,.003)])
   for i in range(6):
    rod(team if i%2==0 else dark,(0,.26-i*.073,1.84),(0,.17-i*.099,2.069-.039*i),.102,.029)
   band(dark if worker else team,1.841,.229,.235,.058,.083)
  return
 if scout or caster or worker:
  cap='wood' if worker else team
  orb(cap,(0,-.046,1.69),(.31,.303,.32))
  orb('ink',(0,.135,1.661),(.237,.173,.237))
  orb('skin',(0,.204,1.636),(.2,.122,.165))
  for a in (-1,1):
   rod('belt',(a*.028,.333,1.699),(a*.145,.302,1.727),.025,.019)
   orb('ink',(a*.081,.32,1.673),.022)
  curve('silver' if caster else dark if scout else 'hide',[(0,.241,1.569,.167),(0,.313,1.405,.118),(0,.304,1.193,.001 if caster else .02)])
  if worker:
   band('wood',1.84,.349,.322,.071,.02);band('blue',1.896,.257,.232,.07)
  else:
   rod(cap,(0,.068,1.85),(0,-.29,2.041),.217,.034)
   if caster:jewel(0,.236,1.89,.073)
  return
 loft('steel',[(0,0,1.536,.241,.228),(0,0,1.737,.305,.293),(0,0,1.857,.289,.273),(0,0,1.991,.168,.177),(0,0,2.067,.041,.043)],12)
 for i in [-1,1]:
  rod('gold',(0,.291,1.802),(i*.213,.191,1.827),.02,.026)
  panel('gun',[(i*.282,.063,1.734),(i*.285,.077,1.48),(i*.184,.238,1.38),(i*.237,.24,1.696)],(i*.026,0,0))
 band('ink',1.69,.298,.308,.152)
 loft('steel',[(0,.03,1.406,.16,.134),(0,.066,1.508,.26,.269),(0,.074,1.654,.297,.307)])
 band('gold',1.787,.31,.313,.056)
 curve('gold',[(0,-.3,1.75,.025),(0,-.273,1.86,.023),(0,-.201,1.943,.022),(0,-.048,2.035,.02)])
 rod('gold',(0,.31,1.81),(0,.375,1.596),.047,.023,6)
 for a in (-1,1):
  orb('magic',(a*.09,.29,1.708),(.067,.029,.025))
  rod('gold',(a*.29,0,1.59),(a*.29,0,1.836),.044)
  for i in range(2):
   box('ink',(a*(.084+i*.059),.354-i*.026,1.57),(.012,.018,.042))
  if lord or rider:
   for j in range(3):rod('gold',(a*.226,.036,1.745+j*.043),(a*(.534-j*.062),-.156,2.011+j*.093),.064,.002,6)
 orb('gold',(0,0,2.022),(.104,.138,.064))
 for j in range(4):
  curve(team if j%2==0 else dark,[(0,.06,2.036,.041),(.012*j,.03,2.126+.046*j,.042),(.008*j,-.242,2.111+.046*j,.047),(.008*j,-.473-.05*j,1.901+.054*j,.026),(0,-.58-.05*j,1.691+.047*j,.001)])

def horse():
 group('horse')
 orb('hide',(0,0,.9),(.405,.913,.446))
 for a in (-1,1):
  orb('blue',(a*.265,0,.897),(.165,.68,.375))
  rod('gold',(a*.395,-.5,.696),(a*.396,.5,.677),.041)
  jewel(a*.377,.496,.885,.079)
 rod('hide',(0,.475,.975),(0,.94,1.557),.379,.237)
 orb('navy',(0,.621,1.245),(.284,.24,.38))
 curve('ink',[(0,-.71,1.061,.115),(0,-1.03,.854,.163),(0,-1.322,.346,.033)])
 rod('hide',(0,.993,1.519),(0,1.363,1.225),.258,.148)
 rod('ink',(0,1.283,1.275),(0,1.39,1.199),.156)
 orb('steel',(0,.969,1.594),(.279,.332,.199))
 rod('gold',(0,1.227,1.644),(0,1.411,1.313),.065,.035)
 for d in [-1,1]:
  rod('hide',(d*.133,.929,1.591),(d*.183,.876,1.899),.086,.003)
  orb('ink',(d*.203,1.165,1.501),.073)
  orb('bone',(d*.235,1.19,1.51),.044)
  curve('gold',[(d*.205,1.271,1.34,.03),(d*.306,.89,1.15,.03),(d*.349,.38,1.485,.03)])
  for side in (-1,1):
   group('hoof'+str(d)+'_'+str(side))
   x,y=d*.236,side*.556
   orb('hide',(x,y,.726),(.178,.188,.352))
   rod('hide',(x,y,.55),(x,y+.061,.094),.111,.07)
   rod('iron',(x,y+.079,.035),(x,y+.04,.189),.129,.103)
def torso():
 group('armor')
 broad=1.19 if giant else 1.05 if red else 1
 orb('belt',(0,0,.848),(.35,.234,.235))
 fabric='clay' if giant else 'moss' if red and not caster else 'steel' if heavy else team
 loft(fabric,[(0,0,.786,.268,.222),(0,0,1.16,.411*broad,.299),(0,0,1.382,.464*broad,.259),(0,0,1.497,.245,.183)],12)
 for a in [-1,1]:
  orb(fabric,(a*.172,.187,1.283),(.226*broad,.148,.158))
  if giant or red or scout or worker:
   rod('hide',(a*.24,.27,1.39),(-a*.193,.25,.94),.048)
  if not rider:
   group('boot'+str(a))
   x=a*(.227 if giant else .186)
   rod('hide' if red else 'navy',(x,0,.81),(x,.088,.405),.156,.117)
   rod('gun' if heavy or red else 'wood',(x,.074,.48),(x,.031,.132),.158,.114)
   orb('belt',(x,.104,.122),(.164,.236,.128))
   loft('iron' if red else 'steel' if heavy else 'hide',[(x,.146,.081,.176,.222),(x,.174,.163,.154,.185),(x,.118,.222,.127,.115)],9)
   for j in range(2):band('copper' if red else 'iron',.202+.097*j,.147,.154,.042,.05,x)
   band(team,.36,.151,.155,.071,.064,x)
   if heavy:loft('gun',[(x,.137,.337,.091,.082),(x,.152,.491,.166,.113),(x,.125,.556,.112,.065)],8)
  else:
   group('armor')
   rod('navy',(a*.173,0,.788),(a*.464,.181,.591),.173,.137)
   rod('steel',(a*.464,.181,.591),(a*.507,.089,.301),.143,.102)
   orb('belt',(a*.514,.148,.254),(.137,.184,.12))
  group('armor')
  if scout and not red:
   for i in range(3):
    rod('wood',(.161+i*.073,-.264,1.36),(.32+i*.09,-.28,1.96-i*.078),.025)
    orb('ivory',(.32+i*.09,-.28,1.96-i*.078),(.04,.046,.088))
  if not caster and not rider:
   panel(team,[(a*.234,.204,.91),(a*.01,.239,.882),(a*.041,.271,.529),(a*.203,.206,.63)],(0,-.06,0))
 if caster:
  loft(team,[(0,0,.123,.462,.367),(0,0,.34,.394,.327),(0,0,1,.28,.201)])
  band('gold',.19,.46,.369,.07)
  panel('cream' if not red else 'ink',[(-.11,.23,.933),(.11,.23,.933),(.126,.397,.135),(-.126,.397,.135)],(0,.013,0))
 if red and not caster:
  for a in [-1,1]:
   rod('hide',(a*.242,-.188,1.406),(-a*.22,-.21,.954),.061)
   if giant:orb('gold',(a*.243,-.215,1.373),.052)
  jewel(0,-.285,1.199,.061,'flame')
 if giant:
  for side in (-1,1):
   for r in range(3):
    orb('clay',(.132*side,.309,1.174-r*.087),(.122,.044,.074))
   rod('hide',(.359*side,.193,1.419),(.158*side,.258,.908),.071,.055)
   for i in range(3):
    orb('gold',(.342*side-.062*side*i,.269+.02*i,1.377-.142*i),.029)
  orb('clay',(0,.079,1.077),(.412,.291,.241))
 band('belt',.881,.359,.284,.145)
 box('gold',(0,.282,.881),(.106,.04,.078))
 if not giant:band(team,1.496,.31,.263,.117)
 if not caster and not worker:
  for i in range(12):
   t=(i+.5)*pi/6
   def hem(angle,z,r):
    return (.396*r*cos(angle),.302*r*sin(angle),z)
   panel('gun' if red else 'mail',[hem(t-.24,.834,.932),hem(t+.24,.834,.932),hem(t+.215,.619,1.11),hem(t,.554,1.12),hem(t-.215,.619,1.11)],(0,0,-.024))
   orb('gold',hem(t,.78,1.03),.024,7,4)
   orb('steel' if red else 'gold',hem(t,.882,.982),.024,7,4)
  if heavy:
   for j in range(3):
    h=1.044+j*.12
    for side in [-1,1]:
     panel('gun' if j==0 else 'steel',[(0,.332,h-.072),(.357*side,.155,h+.061),(.37*side,.187,h+.172),(0,.346,h+.098)],(0,.023,.006))
     rod('gold',(0,.351,h-.063),(.367*side,.181,h+.066),.014,.016,5)
  if red:
   for side in (-1,1):
    rod('iron',(.289*side,.238,1.454),(.122*side,.325,1.028),.079,.05)
    for j in range(3):
     orb('copper',((.284-.052*j)*side,.322+.028*j,1.398-.127*j),.034,7,4)
    rod('iron',(.31*side,-.24,1.39),(-.204*side,-.255,.929),.044)
 if not worker:jewel(0,.337,1.327,.079,'flame' if red else 'azure')
 if (not red and not worker) or lord or caster:cloak()
def arms():
 for a in [-1,1]:
  x=a*(.513 if giant else .437)
  group('arm'+str(a))
  bare='clay' if giant else 'moss' if red else 'skin'
  metal='iron' if red else 'steel'
  size=1.26 if giant else .92 if scout or worker else 1
  elbow=(x*1.29,.066,.924);p=(x*1.252,.419,1.032)
  if scout and not red:p=(x*.6,.614,1.22) if a==1 else (x*.4,.234,1.235)
  rod(metal if heavy else bare,(x,0,1.301),elbow,.155*size,.128*size)
  orb(metal if heavy else bare,elbow,.149*size)
  rod('hide' if not heavy else 'gun',elbow,p,.14*size,.101*size)
  orb('belt' if not red else bare,p,(.133*size,.144*size,.141*size))
  if not worker:
   # Overlapping hammered pauldrons, studded rims, mail below.
   for j in range(3):
    l=1.107+.111*j
    a1=(.24+.022*j)*size
    loft(team if j==1 else dark if j==0 else metal,[(x,0,l,a1*.97,a1),(x,0,l+.042,a1*1.045,a1*1.03),(x,0,l+.153,a1*.79,a1*.814)],10)
    band('gun' if red else 'gold',l+.018,a1,a1*1.034,.023,0,x)
    for i in range(6):
     orb('gold' if not red else 'steel',(x+a*a1*cos((i-2.5)*.52),a1*sin((i-2.5)*.52),l+.05),.023,6,4)
   band('gold' if not red else 'copper',1.267,.273*size,.276*size,.053,0,x)
   if not scout and not caster:
    loft(metal,[(x,0,1.382,.273*size,.266*size),(x,0,1.493,.188*size,.204*size),(x,0,1.535,.091*size,.082*size)],10)
    if red:
     for i in (-1,0,1):
      rod('ivory',(x+a*.076,i*.123,1.469),(x+a*(.257 if i==0 else .185),i*.21,1.715 if i else 1.842),.073,.001)
    else:orb('gold',(x,-.04,1.534),(.102,.115,.047))
    if not red:
     for i in (-1,0,1):
      orb('gold',(x+i*.117,.198-.037*abs(i),1.324),.032)
   elif caster:orb('ivory',(x,0,1.389),(.198,.193,.121))
  else:
   orb(team,(x,0,1.288),(.176,.188,.14))
  orb(team,(x*1.28,.284,1.002),(.152*size,.083*size,.149*size))
  if giant:
   rod('iron',(x*1.29,.187,.959),(x*1.275,.31,1.014),.205,.191)
   for q in [-1,1]:
    rod('bone',(x*1.29+.14*q,.198,1.035),(x*1.29+.252*q,.219,1.21),.055,.008)
  if a==1:
   if scout and not red:bow(*p)
   elif heavy and not red:shield(*p,.87 if rider else 1)
   elif red and not worker and not scout and not caster:
    orb('iron',(p[0],p[1]-.076,p[2]),(.184,.129,.171))
   continue
  group('weapon')
  if worker:
   xx,yy,zz=p
   rod('wood',(xx,yy,zz-.267),(xx,yy,zz+.703),.041)
   curve('steel',[(xx,yy-.38,zz+.535,.006),(xx,yy,zz+.681,.085),(xx,yy+.405,zz+.51,.006)])
  elif caster:staff(*p)
  elif scout:
   if red:spear(*p)
  elif giant:maul(*p)
  elif red:axe(*p)
  else:blade(*p)
def setj(name,m,f):
 if name not in joints:return
 ob=joints[name];ob.matrix_basis=m
 for k in ('location','rotation_euler','scale'):ob.keyframe_insert(data_path=k,frame=f+1)
def keypose(f):
 phase=(f-1)*pi*.25
 walk=1<=f<=8
 stride=sin(phase) if walk else 0
 load=[.18,.45,.78,1,.85,.35][f-9] if 9<=f<15 else 0
 hit=[.16,.73][f-13] if 13<=f<15 else [1,.93,.69,.39,.14][f-15] if 15<=f<20 else 0
 breath=[.026,.052,.027][f-21] if f>=21 else 0
 recoil=f==20
 bob=(.052*abs(cos(phase)) if walk else breath)-.082*hit-.04*load
 back=tr((0,0,bob))@at((0,0,.87),rot(.147*load-.239*hit+.26*recoil,'X')@rot(.156*stride+.526*load-.47*hit,'Z'))
 if rider:
  gallop=tr((0,0,bob))@at((0,0,.85),rot(.074*load-.067*hit,'X'))
  setj('horse',gallop,f)
  for d in [-1,1]:
   for l in [-1,1]:
    setj('hoof'+str(d)+'_'+str(l),at((.229*d,.57*l,.804),rot(.545*stride*d*l,'X')),f)
  back=gallop@tr((0,-.106,.64))@M.Scale(.882,4)@back
 setj('armor',back,f)
 setj('head',back@at((0,.1,1.62),rot((.155 if giant else .07)-.06*load-.12*hit,'X')@rot(-.1*stride-.38*load+.32*hit+2*breath,'Z')),f)
 setj('mantle',back@at((0,-.214,1.33),rot(-.37*abs(stride)-.19*load-1.3*breath,'X')),f)
 for a in [-1,1]:
  foot=tr((0,.04*a,.12*max(0,-cos(phase)*a) if walk else 0))@at((.203*a,0,.782),rot(.529*a*stride,'X'))
  setj('boot'+str(a),foot,f)
  x=(.513 if giant else .437)*a
  turn=-.403*a*stride
  if a==-1:turn+=.977*load-.312*hit if not caster else .645*load+.164*hit
  else:turn+=.24*load+.156*hit
  arm=back@at((x,0,1.31),rot(turn,'X'))
  if scout and not red:
   arm=back@tr((0,-.225*load if a<0 else .18*load,.093*load))@at((x,0,1.31),rot(.125*turn,'X'))
  setj('arm'+str(a),arm,f)
  if a==-1:
   angle=-.304-.206*stride+.235*load-.922*hit
   if giant:angle=.142-.116*stride-.123*load-1.231*hit
   if caster:angle=-.15-.13*stride-.51*hit
   if scout:angle=-.45-1.05*hit-.339*load
   setj('weapon',arm@at((x*1.252,.419,1.032),rot(angle,'X')@rot((-.32 if giant else .07)+(.496 if giant else .135)*hit,'Y')),f)
def export(name):
 # one joint matrix per pose, and one geometry block per material
 with open(out+'/'+name+'.kf3','wb') as fp:
  def put(fmt,*args):fp.write(struct.pack('<'+fmt,*args))
  bones=list(joints);put('3I',len(bones),24,len(parts))
  for f in range(24):
   scene.frame_set(f+1)
   for b in bones:put('12f',*(v for row in list(joints[b].matrix_basis)[:3] for v in row))
  for ob in parts:
   me=ob.data;me.calc_loop_triangles();mat=me.materials[0];key=mat.name
   put('4I4B',bones.index(ob.parent.name.split('.')[0]),len(me.vertices),len(me.loop_triangles),int(me.polygons[0].use_smooth),*bytes.fromhex(palette[key]),2 if key in ('glow','magic','flame') else int(mat.metallic>.4))
   for v in me.vertices:put('6f',*v.co,*v.normal)
   for tri in me.loop_triangles:put('3I',*tri.vertices)
def make(name,i):
 global joints,collection,root,parts,red,lord,giant,rider,scout,worker,caster,heavy,team,dark
 red=name.endswith('R');lord=name.startswith('hero');giant=name.startswith('cyclops');rider=name=='rider'
 scout=name in ('ranger','spearR');worker=name.startswith('worker');caster=name in ('shamanR','cleric');heavy=not red and not (caster or worker or scout)
 team='red' if red else 'blue';dark='crim' if red else 'navy'
 collection=bpy.data.collections.new(name);scene.collection.children.link(collection)
 joints={};parts=[];root=bpy.data.objects.new(name,None);collection.objects.link(root)
 root.location=(((i%4)-1.5)*3.5,(i//4-1)*3.55,0);root.empty_display_size=.2
 if rider:horse()
 torso();arms();face()
 for f in range(24):keypose(f)
 export(name)
 print('forged',name,len(parts),flush=True)
for i,name in enumerate(['guard','raiderR','cyclopsR','rider','ranger','spearR','hero','heroR','cleric','shamanR','worker','workerR']):make(name,i)
scene.frame_set(1)
for frame,label in [(1,'Guard'),(2,'March'),(10,'Wind up'),(16,'Impact'),(21,'Recoil'),(22,'Breathe')]:scene.timeline_markers.new(label,frame=frame)
bpy.ops.object.camera_add(location=(1,19,16))
cam=bpy.context.object;cam.rotation_euler=(V((0,0,1))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type='ORTHO';cam.data.ortho_scale=16;scene.camera=cam
bpy.ops.object.light_add(type='SUN',location=(4,5,10));sun=bpy.context.object;sun.data.energy=2.8;sun.rotation_euler=(.39,-.54,.14)
scene.world=bpy.data.worlds.new('Indigo');scene.world.color=(.25,.32,.47)
scene.render.resolution_x=1280;scene.render.resolution_y=900;scene.render.engine='CYCLES';scene.cycles.samples=4
bpy.ops.wm.save_as_mainfile(filepath=out+'/IronPass.blend',compress=True)

