"""Author the Silver Star foot guard, bind the plates and bake its actions.
Run from the repository root with Blender 4.3 in background mode.
Coordinates are in metres, Z up. The knight faces -Y in Blender and +Z in Godot.
"""
import sys
sys.dont_write_bytecode = True
from pathlib import Path
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE))
from workshop import *

OUT = HERE.parents[1] / 'godot' / 'guard'
OUT.mkdir(exist_ok=True, parents=True)
biped()
body, sword, shield = Part("Harness"),Part("Dawnblade"),Part("Starshield")
part=select(body)
# Articulated cuirass and its reinforcing ridge.
part.bind('Spine')
loft((0,0,0),[(1.01,.26,.19,BLACK),(1.13,.258,.18,IRON),(1.39,.32,.216,MAIL)],20)
for j in range(3):
    z=1.053+.057*j
    a=.271+j*.012
    b=.192+j*.012
    loft((0,0,0),[(z,a,b,IRON),(z+.012,a+.008,b+.008,PALE),(z+.061,a-.003,b,STEEL),(z+.07,a-.01,b,IRON)],20,
        warp=lambda p,t,i:(p+V((0,0,-.04*max(0,cos(t))**4)),1))
part.bind('Chest')
def breast(p,t,i):
    f=max(0,cos(t))
    p.z-=[.083,.083,.081,.046,.02,0,0][i]*f**6
    p.y-=.03*f**25
    return p, .85+.15*cos(t*4)
loft((0,0,0),[(1.257,.302,.218,IRON),(1.269,.321,.231,PALE),
    (1.30,.327,.24,STEEL),(1.396,.364,.25,STEEL),(1.477,.376,.224,PALE),
    (1.536,.304,.183,STEEL),(1.57,.186,.158,IRON)],32,warp=breast)
for s in [-1,1]:
    sweep([(.025*s,-.276,1.376),(.11*s,-.237,1.414),(.21*s,-.202,1.454),
           (.255*s,-.159,1.467)],[.004,.008,.011,.004],BRASS,6)
    sweep([(.045*s,-.268,1.353),(.119*s,-.239,1.389),(.2*s,-.212,1.424)],
          [.003,.007,.003],PALE,6)
    sweep([(0,-.263,1.195),(.14*s,-.225,1.26),(.273*s,-.144,1.365),(.32*s,-.114,1.50)],.008,BRASS,6)
    sweep([(0,-.261,1.21),(.13*s,-.225,1.277),(.26*s,-.16,1.382)],.006,PALE,6)
    sweep([(0,.235,1.26),(s*.16,.217,1.39),(s*.27,.136,1.495)],.008,PALE)
sweep([(0,-.257,1.185),(0,-.27,1.32),(0,-.277,1.398),(0,-.245,1.49)],.011,PALE)
star(0,-.293,1.399,.048,.063,.015,.013)
band((0,0,0),1.537,.215,.189,.077,BLACK,STEEL)
loft((0,0,0),[(1.47,.224,.215,IRON),(1.48,.237,.22,GOLD),
    (1.50,.23,.221,PALE),(1.56,.21,.194,IRON),(1.599,.192,.186,BLACK)],24,
    warp=lambda p,t,i:(p+V((0,0,-.067*max(0,cos(t))**5*(1-i/4))),1))

# Pauldrons, overlapping lames, elbows, vambraces and segmented gloves.
for s,side in [(-1,'R'),(1,'L')]:
    x=s*.397
    c=(x,0,0)
    part.bind('Upper.'+side)
    loft(c,[(1.113,.103,.10,GAP),(1.23,.125,.121,MAIL),(1.43,.142,.14,BLACK),(1.505,.11,.11,IRON)],12,FABRIC)
    for z,r in [(1.188,.123),(1.257,.143),(1.314,.16)]:
        band(c,z,r,r*.99,.09,IRON,PALE)
        band(c,z,r+.001,r,.016,GOLD if z==1.257 else STEEL,PALE)
    part.bind('Pauldron.'+side)
    def bell(p,t,i):
        p.z-=.042*max(0,s*sin(t))*(1-i/7)
        return p,1
    loft((x,0,0),[(1.367,.18,.195,BLACK),(1.378,.194,.206,IRON),
        (1.39,.2,.214,GOLD),(1.414,.199,.214,PALE),(1.51,.183,.197,STEEL),
        (1.59,.132,.152,PALE),(1.629,.076,.082,PALE),(1.64,.012,.014,STEEL)],20,warp=bell)
    band(c,1.39,.202,.217,.019,GOLD,BRIGHT,20,warp=lambda p,t,i:(p-V((0,0,.035*max(0,s*sin(t)))),1))
    # Narrow engraved shoulder line in a second, darker metal.
    band(c,1.427,.2,.213,.009,BRASS,GOLD,20,warp=lambda p,t,i:(p-V((0,0,.034*max(0,s*sin(t)))),1))
    for t in [-.52,.02,.53,1.1,1.6,2.1,2.61,3.15]:
        stud((x+s*.196*sin(t),-.21*cos(t),1.449-.025*max(0,sin(t))),.012)
    part.bind('Arm.'+side)
    oval((x,0,1.142),(.124,.119,.127),IRON)
    oval((x+s*.091,0,1.14),(.059,.1,.101),STEEL)
    stud((x+s*.144,0,1.14),.021,GOLD)
    loft(c,[(.876,.087,.092,IRON),(.893,.098,.102,PALE),(1.039,.118,.126,STEEL),
            (1.068,.126,.127,PALE),(1.083,.12,.12,IRON)],14)
    band(c,.871,.107,.109,.035,GOLD,BRIGHT,14)
    band(c,1.029,.126,.131,.025,IRON,PALE,14)
    part.bind('Hand.'+side)
    oval((x,0,.797),(.087,.097,.108),BLACK,12,5,FABRIC)
    for i in range(4):
        oval((x+.034*s,.016,.737+i*.037),(.079,.092,.029),STEEL,9,4)
    oval((x-.05*s,-.045,.808),(.039,.072,.048),IRON,9,4)

# Closed sallet with a brow overhang, recessed eyesight and slotted face guard.
part.bind('Helm')
loft((0,0,0),[(1.572,.145,.14,BLACK),(1.648,.192,.174,IRON),(1.719,.202,.213,GAP),
    (1.806,.199,.22,GAP),(1.903,.16,.17,IRON)],24)
def brow(p,t,i):
    f=max(0,cos(t))
    p.z-=.038*f**5*(1-i/8)
    p.y-=.041*f**9*(1-i/8)
    return p,.92+.08*cos(t*6)
loft((0,0,0),[(1.823,.204,.24,IRON),(1.829,.231,.257,GOLD),(1.846,.232,.26,PALE),
    (1.865,.213,.235,STEEL),(1.91,.197,.215,STEEL),(1.955,.157,.172,PALE),
    (1.987,.098,.11,PALE),(1.999,.044,.06,STEEL),(2.005,.012,.015,IRON)],32,warp=brow)
def visor(p,t,i):
    f=max(0,cos(t))
    p.y -= [.026,.029,.061,.074,.073,.045,.03][i]*f**8
    p.z -= [.02,.02,.027,.029,.032,.036,.038][i]*f**6
    p.z += .065*(1-f)*(i/6)
    return p,1.12-.24*f**8
loft((0,0,0),[(1.603,.162,.148,BLACK),(1.616,.181,.176,PALE),
    (1.66,.196,.206,IRON),(1.718,.207,.222,STEEL),(1.763,.21,.228,STEEL),
    (1.773,.207,.228,PALE),(1.775,.198,.212,IRON)],40,warp=visor)
for s in [-1,1]:
    oval((s*.195,.004,1.766),(.033,.075,.084),IRON,12,6)
    stud((s*.226,-.008,1.767),.028,GOLD)
    for i in range(4):
        t=(i*.158+.18)*s
        pts=[]
        for z,b,f in [(1.666,.22,.07),(1.707,.226,.076),(1.73,.227,.077)]:
            pts.append((.211*sin(t),-b*cos(t)-f*cos(t)**8-.004,z-.029*cos(t)**6+.043*(1-cos(t))))
        sweep(pts,[.005,.011,.006],GAP,6,FABRIC,axis=(0,1,0))
    sweep([(s*.044,-.228,1.765),(s*.108,-.19,1.783),(s*.148,-.151,1.79)],.007,BLACK,6)
sweep([(0,-.291,1.684),(0,-.307,1.733),(0,-.293,1.742)],.008,PALE,6,axis=(1,0,0))
sweep([(0,-.30,1.80),(0,-.262,1.866),(0,-.205,1.927),(0,-.105,1.985),
       (0,0,2.004),(0,.138,1.968),(0,.21,1.908),(0,.234,1.84)],.014,BRIGHT,7,axis=(1,0,0))
band((0,.044,0),1.97,.057,.057,.076,GOLD,BRIGHT,12)
part.bind('Crest')
# Split silk crest. Blend the strand roots into the tip bone before export.
for i in range(7):
    a=(i-3)/3
    pts=[(0,.044,2.034),(.023*a,.08,2.135),(.05*a,.169,2.182-.02*a*a),
         (.079*a,.25,2.16-.035*a*a),(.086*a,.33,2.086-.035*a*a),
         (.125*a,.425,2.047-.064*a*a),(.145*a+.022,.545-.046*a*a,2.074-.105*a*a+.013*sin(i*4))]
    color=[NAVY,ROYAL,BLUE,SILK,BLUE,ROYAL,NAVY][i]
    sweep(pts,[.018,.035,.048,.045,.043,.028,.003],[NAVY,color,color,color,BLUE,color,ROYAL],8,FABRIC,flat=.66)

# Waist, alternating fluted textile panels and leather fittings.
part.bind('Pelvis')
def folds(p,t,i):
    a=cos(12*t)
    p.x *= 1+.043*a
    p.y *= 1+.043*a
    p.z += (.016*sin(5*t)+.014*a)*(1-i/5)
    return p,.86+.18*a
skirt_start=len(part.verts)
loft((0,0,0),[(.695,.393,.315,BRASS),(.701,.404,.323,GOLD),(.731,.393,.31,BRIGHT),
     (.754,.387,.307,BLUE),(.928,.322,.239,ROYAL),(1.062,.256,.194,NAVY)],60,FABRIC,folds)
for j in range(1,8):
    a=tau*j/8
    sweep([(.413*sin(a),-.332*cos(a),.717),(.367*sin(a),-.283*cos(a),.85),
           (.292*sin(a),-.215*cos(a),1.014)],[.011,.009,.007],GOLD,6,FABRIC,axis=(0,1,0))
skirt_end=len(part.verts)
band((0,0,0),1.003,.303,.222,.094,HIDE,SEAM,24,FABRIC)
for z in (1.01,1.076):
    band((0,0,0),z,.306,.224,.011,BRASS,GOLD,24)
def plaque(cx,y,z,w,h,color,edge,mat=METAL):
    panel([(cx-w,y,z-h),(cx+w,y,z-h),(cx+w,y,z+h),(cx-w,y,z+h)],color,mat,.028,.12,edge)
plaque(0,-.242,1.05,.089,.062,GOLD,BRIGHT)
plaque(0,-.253,1.05,.064,.041,HIDE,BRASS,FABRIC)
plaque(0,-.269,1.05,.029,.023,GOLD,BRIGHT)
for s in [-1,1]:
    for t in [.46,.87,1.29,1.78,2.25,2.72]:
        stud((.301*s*sin(t),-.223*cos(t),1.046),.011,GOLD)
    x=.31*s
    oval((x,.024,.915),(.086,.111,.128),HIDE,10,6,FABRIC)
    band((x,.024,0),.933,.09,.115,.032,SEAM,BRASS,12,FABRIC)
    stud((x+s*.085,.024,.925),.016,GOLD)
part.bind('Tabard')
for f,dy,col,border in [(1,0,GOLD,BRASS),(.885,-.009,BLUE,ROYAL)]:
    pts=[(-.124*f,-.372+dy,.632+(1-f)*.25),(.124*f,-.372+dy,.632+(1-f)*.25),
         (.096*f,-.237+dy,1.003),(-.096*f,-.237+dy,1.003)]
    panel(pts,col,FABRIC,edge=border)

# Tassets, poleyns, greaves and overlapping toe plates.
for s,side in [(-1,'R'),(1,'L')]:
    x=.192*s
    c=(x,0,0)
    part.bind('Thigh.'+side)
    loft(c,[(.54,.109,.111,BLACK),(.62,.132,.135,IRON),(.76,.148,.164,STEEL),
            (.895,.151,.143,MAIL),(.98,.135,.115,BLACK)],14)
    band(c,.619,.135,.139,.03,BRASS,GOLD,14)
    part.bind('Shin.'+side)
    loft(c,[(.154,.102,.113,IRON),(.194,.114,.12,PALE),(.326,.114,.132,STEEL),
        (.451,.143,.147,STEEL),(.502,.127,.131,IRON),(.561,.103,.11,BLACK)],14)
    band(c,.193,.116,.126,.023,BRASS,GOLD,14)
    band(c,.422,.141,.15,.026,IRON,PALE,14)
    oval((x,0,.538),(.136,.135,.122),IRON)
    oval((x,-.064,.54),(.139,.115,.131),STEEL,12,6)
    stud((x+s*.134,-.059,.53),.019,GOLD)
    sweep([(x,-.102,.655),(x,-.17,.61),(x,-.185,.54),(x,-.161,.47),(x,-.113,.43)],
          [.005,.012,.017,.011,.004],[GOLD,PALE,PALE,STEEL,IRON],6,axis=(1,0,0))
    sweep([(x,-.124,.203),(x,-.137,.337),(x,-.154,.44)],.01,PALE,6,axis=(1,0,0))
    part.bind('Foot.'+side)
    loft(c,[(.006,.122,.202,BLACK,-.074),(.031,.133,.216,HIDE,-.074),
        (.052,.131,.212,IRON,-.074),(.097,.126,.192,STEEL,-.073),(.136,.105,.12,IRON,-.018),
        (.18,.097,.104,BLACK)],16)
    for i in range(3):
        oval((x,-.077-.062*i,.117-.016*i),(.126-.004*i,.087,.066-.006*i),[STEEL,IRON,PALE][i],12,5)

# Separate accessory meshes and attachment bones. A ridged heater shield.
part=select(shield)
part.bind('Shield')
X=-.397
Z=.79
def shield_pos(x,z,offset=0):
    return (X+x,-.224+.085*(x/.327)**2+offset,Z+z)
profile=[(-.324,.47),(-.316,.238),(-.287,.021),(-.238,-.151),
    (-.148,-.305),(0,-.446),(.148,-.305),(.238,-.151),(.287,.021),
    (.316,.238),(.324,.47),(.178,.456),(0,.448),(-.178,.456)]
def shield_ring(f,dy,color):
    return [part.point(shield_pos(x*f,z*f,dy),color,.92+.13*z) for x,z in profile]
rows=[shield_ring(f,y,tint) for f,y,tint in [
    (.96,.073,BRASS),(1,.061,BRASS),(1,.004,GOLD),(.979,-.012,BRIGHT),
    (.871,-.012,GOLD),(.85,.002,BRASS),(.845,.012,NAVY),
    (.79,.01,BLUE),(.55,.01,ROYAL),(.1,.01,BLUE)]]
join_rings(rows,METAL,False,False)
part.face(rows[-1],False,METAL)
back=[rows[0],shield_ring(.8,.072,HIDE),shield_ring(.12,.072,SEAM)]
join_rings([row[::-1] for row in back],FABRIC,False,False)
part.face(back[-1][::-1],False,FABRIC)
for x,z in profile:
    stud(shield_pos(.927*x,.927*z,-.012),.014,BRIGHT)
star(X,-.238,.844,.187,.287,.062)
stud((X,-.303,.844),.019,BRIGHT)
for i in [-1,1]:
    sweep([(X,-.145,Z+i*.125),(X,0,Z+i*.125)],.028,BRASS,9)
sweep([(X,0,Z-.141),(X,0,Z+.141)],.035,HIDE,10,FABRIC,axis=(0,1,0))

part=select(sword)
part.bind('Sword')
X=.397
sweep([(X,.121,Z),(X,-.157,Z)],.033,HIDE,12,FABRIC)
for i in range(7):
    y=.101-i*.04
    sweep([(X,y,Z),(X,y+.009,Z)],.035,BRASS,10)
oval((X,.128,Z),(.043,.042,.043),GOLD,10,5)
stud((X,.134,Z+.041),.023,GEM)
sweep([(X-.191,-.182,Z),(X-.159,-.166,Z),(X-.077,-.139,Z),(X,-.14,Z),
       (X+.077,-.139,Z),(X+.159,-.166,Z),(X+.191,-.182,Z)],
      [.021,.033,.023,.044,.023,.033,.021],[GOLD,BRIGHT,GOLD,GOLD,GOLD,BRIGHT,GOLD],8)
oval((X,-.14,Z),(.064,.055,.055),BRASS,12,5)
for s in [-1,1]:
    stud((X,-.14,Z+.043*s),.028,GEM)
# A tapered double-edged blade with two bevels and a dark central fuller.
rows=[]
for y,w,t in [(.157,.069,.019),(.224,.073,.024),(.26,.061,.022),(.823,.045,.014),(1.02,.0007,.0006)]:
    section=[(-1,0,EDGE),(-.69,-.83,STEEL),(-.19,-1,PALE),(0,-.68,IRON),(.19,-1,PALE),(.69,-.83,STEEL),
             (1,0,EDGE),(.69,.83,STEEL),(.19,1,PALE),(0,.68,IRON),(-.19,1,PALE),(-.69,.83,STEEL)]
    rows.append([part.point((X+x*w,-y,Z+t*z),tint) for x,z,tint in section])
join_rings(rows,METAL,False)


rig,mesh_objects=bind([body,shield,sword],"SilverGuard")
armor=mesh_objects[0]
plume=armor.vertex_groups.new(name="Streamer")
for idx in body.groups['Crest']:
    w=min(1,max(0,(body.verts[idx][1]-.15)/.21))
    if w>0:
        armor.vertex_groups['Crest'].add([idx],1-w,'REPLACE')
        plume.add([idx],w,'REPLACE')
# Split the skirt across the thighs without stretching the rigid belt.
for idx in range(skirt_start,skirt_end):
    x,y,z=body.verts[idx]
    # Continue the front flap under the tabard instead of letting one
    # thigh push the gold hem through the embroidered front panel.
    flap=min(1,max(0,(.219-abs(x))/.071)) if y<-.1 else 0.
    w=.54*min(1,max(0,(.986-z)/.255))*(1-flap)
    side=min(1,max(0,.5+x/.19))
    if w or flap:
        armor.vertex_groups['Tabard'].add([idx],flap,'REPLACE')
        armor.vertex_groups['Pelvis'].add([idx],1-w-flap,'REPLACE')
        armor.vertex_groups['Thigh.L'].add([idx],w*side,'REPLACE')
        armor.vertex_groups['Thigh.R'].add([idx],w*(1-side),'REPLACE')

def animate(title,t,keys):
    p=keys(t) if callable(keys) else sample(keys,t)
    return stance(p),{'Pelvis':p['hips']},{}

finish(rig,mesh_objects,tracks,animate,HERE/'SilverGuard.blend',OUT/'silver_guard.glb')
