"""Author the Silver Star foot guard, bind the plates and bake its actions.
Run from the repository root with Blender 4.3 in background mode.
Coordinates are in metres, Z up. The knight faces -Y in Blender and +Z in Godot.
"""
import bpy
import math
from math import sin, cos, pi, tau, radians as rad, acos, atan2, sqrt
from mathutils import Vector as V, Matrix, Quaternion
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT = HERE.parents[1] / 'godot' / 'guard'
OUT.mkdir(exist_ok=True, parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
scene = bpy.context.scene
scene.render.fps = 40
scene.unit_settings.system = 'METRIC'
scene.render.engine = 'CYCLES'
scene.cycles.samples = 32
scene.cycles.use_denoising = False
scene.view_settings.view_transform = 'AgX'

# Values in sRGB. Lit edges, shadowed seams and cloth folds are vertex painted.
STEEL = '85858c'
PALE = 'b7b5af'
EDGE = 'f2eee0'
IRON = '4b4b53'
BLACK = '242636'
GAP = '111221'
MAIL = '393844'
GOLD = 'bc8d52'
BRIGHT = 'ffe092'
BRASS = '936038'
NAVY = '192950'
BLUE = '21386e'
ROYAL = '304c89'
SILK = '7091d7'
HIDE = '613e32'
SEAM = 'aa7650'
GEM = '529dd4'
FABRIC = 1
METAL = 0

def linear(value):
    return ((value / 255 + .055) / 1.055) ** 2.4 if value > 10 else value / 3294.6

def pigment(name, k=1.):
    return [min(1,linear(int(name[i:i+2],16))*k) for i in (0,2,4)] + [1.]

def rot(x=0, y=0, z=0):
    return (Matrix.Rotation(rad(z),3,'Z') @ Matrix.Rotation(rad(y),3,'Y') @
            Matrix.Rotation(rad(x),3,'X'))

def paint(name, metallic, rough):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    col = mat.node_tree.nodes.new("ShaderNodeVertexColor")
    col.layer_name = 'Enamel'
    col.location = (-470,300)
    mat.node_tree.links.new(col.outputs['Color'],shader.inputs['Base Color'])
    shader.inputs['Metallic'].default_value = metallic
    shader.inputs['Roughness'].default_value = rough
    return mat

materials = [paint('Satin alloy',.66,.31), paint('Dyed wool and hide',.03,.71)]
skeleton = {}
def bone(name,head,tail,parent=None):
    skeleton[name] = (V(head),V(tail),parent)

bone('Pelvis',(0,0,.96),(0,0,1.12))
bone('Spine',(0,0,1.12),(0,0,1.34),'Pelvis')
bone('Chest',(0,0,1.34),(0,0,1.575),'Spine')
bone('Helm',(0,0,1.575),(0,0,2.005),'Chest')
bone('Crest',(0,0,2.035),(0,.24,2.1),'Helm')
bone('Streamer',(0,.24,2.1),(0,.51,2.055),'Crest')
bone('Tabard',(0,-.228,1.026),(0,-.28,.644),'Pelvis')
for s,side in [(-1,'R'),(1,'L')]:
    x = .192*s
    bone('Thigh.'+side,(x,0,.96),(x,0,.545),'Pelvis')
    bone('Shin.'+side,(x,0,.545),(x,0,.145),'Thigh.'+side)
    bone('Foot.'+side,(x,0,.145),(x,-.206,.08),'Shin.'+side)
    x = .397*s
    bone('Upper.'+side,(x,0,1.47),(x,0,1.142),'Chest')
    bone('Pauldron.'+side,(x,0,1.47),(x+s*.15,0,1.47),'Chest')
    bone('Arm.'+side,(x,0,1.142),(x,0,.873),'Upper.'+side)
    bone('Hand.'+side,(x,0,.873),(x,0,.744),'Arm.'+side)
bone('Sword',(.397,0,.79),(.397,-.98,.79),'Hand.L')
bone('Shield',(-.397,0,.79),(-.397,-.16,.79),'Hand.R')

# A small set of swept cross sections keeps all the steel trim editable.
class Part:
    def __init__(self, name):
        self.name = name
        self.verts, self.colors, self.faces, self.smooth, self.mats = [], [], [], [], []
        self.groups = {}
    def bind(self, name):
        self.group = self.groups.setdefault(name,[])
    def point(self, p, color, light=1):
        self.group.append(len(self.verts))
        self.verts.append(tuple(p))
        self.colors.append(pigment(color,light))
        return len(self.verts)-1
    def face(self, ids, smooth, mat):
        self.faces.append(ids)
        self.smooth.append(smooth)
        self.mats.append(mat)
    def make(self, rig):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.verts,[],self.faces)
        mesh.validate()
        mesh.update()
        tint = mesh.color_attributes.new(name='Enamel', type='BYTE_COLOR',domain='POINT')
        for entry,color in zip(tint.data,self.colors):
            entry.color = color
        for m in materials:
            mesh.materials.append(m)
        for poly,smooth,mat in zip(mesh.polygons,self.smooth,self.mats):
            poly.use_smooth = smooth
            poly.material_index = mat
        obj = bpy.data.objects.new(self.name,mesh)
        scene.collection.objects.link(obj)
        obj.parent = rig
        for name,verts in self.groups.items():
            obj.vertex_groups.new(name=name).add(verts,1,'REPLACE')
        obj.modifiers.new('Plate binding','ARMATURE').object = rig
        return obj

body, sword, shield = Part("Harness"),Part("Dawnblade"),Part("Starshield")
part = body

def join_rings(rows,mat=METAL,smooth=True,caps=True):
    for r,t in zip(rows,rows[1:]):
        for i in range(len(r)):
            j=(i+1)%len(r)
            part.face([r[i],r[j],t[j],t[i]],smooth,mat)
    if caps:
        part.face(rows[0][::-1],False,mat)
        part.face(rows[-1],False,mat)

def loft(center, levels, n=16, mat=METAL, warp=None, smooth=True, rotation=None):
    """Rows are (height, half width, half depth, tint[, forward offset])."""
    rows = []
    for j, (h,a,b,color,*offset) in enumerate(levels):
        row = []
        for i in range(n):
            ang = tau*i/n
            point = V((a*sin(ang), -b*cos(ang)+(offset[0] if offset else 0),h))
            shade = .88+.12*cos(ang)
            if warp:
                point,light = warp(point,ang,j)
                shade *= light
            if rotation is not None:
                point = rotation @ point
            row.append(part.point(V(center)+point,color,shade))
        rows.append(row)
    join_rings(rows,mat,smooth)

def oval(c,r,color,n=12,m=6,mat=METAL,rotation=None):
    levels=[]
    for i in range(m+1):
        a = pi*(i/m-.5)
        levels.append((r[2]*sin(a),max(.0003,r[0]*cos(a)),max(.0003,r[1]*cos(a)),color))
    loft(c,levels,n,mat,rotation=rotation)

def band(c,z,a,b,h,color,edge=None,n=16,mat=METAL,warp=None):
    edge = edge or color
    loft(c,[(z,a*.94,b*.94,color),(z+h*.17,a,b,color),(z+h*.82,a,b,color),
            (z+h,a*.94,b*.94,edge)],n,mat,warp)

def sweep(points,radii,colors,n=7,mat=METAL,axis=(0,0,1),flat=1,smooth=True):
    rows=[]
    for j,p in enumerate(points):
        direction=(V(points[min(j+1,len(points)-1)])-V(points[max(0,j-1)])).normalized()
        u=direction.cross(V(axis))
        if u.length<.01:
            u=direction.cross(V((1,0,0)))
        u.normalize()
        v=direction.cross(u).normalized()
        r = radii[j] if isinstance(radii,list) else radii
        color = colors[j] if isinstance(colors,list) else colors
        rows.append([part.point(V(p)+r*(u*cos(tau*i/n)+v*flat*sin(tau*i/n)),color) for i in range(n)])
    join_rings(rows,mat,smooth)

def panel(outline, color, mat=METAL, back=.018, bevel=.05, edge=None):
    # Outline winds counterclockwise in X/Z, viewed from the front.
    pts = [V(p) for p in outline]
    c = sum(pts,V())/len(pts)
    rows=[]
    for y,f,tint in [(back,1,edge or color),(0,1,edge or color),(-.006,1-bevel,color)]:
        rows.append([part.point(c+(p-c)*f+V((0,y,0)),tint) for p in pts])
    join_rings(rows,mat,False)

def stud(c,r=.012,color=BRIGHT):
    oval(c,(r,r,r),color,7,3)

def star(cx,y,z,w,h,depth,curve=.03):
    center = part.point((cx,y-depth,z),EDGE)
    pts=[]
    for i in range(8):
        a=tau*i/8
        k=.29 if i%2 else 1
        pts.append((cx+sin(a)*w*k,y+curve*abs(sin(a)*k),z+cos(a)*h*k))
    for i in range(8):
        a,b=pts[i],pts[(i+1)%8]
        j=part.point(a,PALE if i%2 else EDGE)
        k=part.point(b,STEEL if i%2 else EDGE)
        part.face([center,k,j],False,METAL)
        l=part.point(V(a)+V((0,.035,0)),IRON)
        m=part.point(V(b)+V((0,.035,0)),IRON)
        part.face([j,k,m,l],False,METAL)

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
part=shield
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

part=sword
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

arm=bpy.data.armatures.new("SilverGuard")
rig=bpy.data.objects.new("SilverGuard",arm)
scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active=rig
rig.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
for name,(head,tail,parent) in skeleton.items():
    b=arm.edit_bones.new(name)
    b.head, b.tail=head,tail
    if parent:
        b.parent=arm.edit_bones[parent]
bpy.ops.object.mode_set(mode='OBJECT')
arm.display_type='OCTAHEDRAL'
mesh_objects=[part.make(rig) for part in [body,shield,sword]]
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
rig.animation_data_create()
basis={b.name:b.matrix_local.to_3x3() for b in arm.bones}

# Angles are anatomical offsets in the bind axes, not UI bone roll.
# R/L arm tuples give upper-arm pitch, outward spread, forearm pitch and yaw.
BASE=dict(hips=(0,0,-.046), body=(6,0,-3), look=(-6,0,3), crest=(0,0),
          left=(.092,0,0),right=(-.109,0,0), tabard=-5,
          blade=(12,15,-45,7), guard=(-8,14,-67,7),
          sword=(34,0,14),shield=(9,0,-17),fold=0)
def blend(a,b,t):
    if isinstance(a,tuple):
        return tuple(blend(x,y,t) for x,y in zip(a,b))
    return a+(b-a)*t

def pose(**kw):
    return {**BASE,**kw}

def sample(keys,t):
    for (a,p),(b,q) in zip(keys,keys[1:]):
        if t<=b:
            k=max(0,min(1,(t-a)/(b-a)))
            k=k*k*(3-2*k)
            return {key:blend(p[key],q[key],k) for key in p}
    return keys[-1][1]

def breathe(t):
    f=sin(t*tau/2.4)
    return pose(hips=(.008*f,.006*f,-.046-.009*f),body=(6+1.8*f,-.65*f,-3+1.9*f),
        look=(-6-.9*f,0,3-5*f),crest=(3*f,6*sin(t*tau/2.4-.7)),
        sword=(34+4*f,0,14-2*f),guard=(-8+2*f,14,-67+1*f,7),tabard=-5-1*f)

def walk(t):
    a=t*tau/.5
    f=cos(a)
    def foot(phase):
        # The contacting foot moves toward the rear while the other clears the ground.
        off=(phase/tau)%1
        if off<.4:
            return (-.354+off*1.77,0,0)
        u=(off-.4)/.6
        return (.354*cos(u*pi),.202*sin(pi*u),32*sin(pi*u*1.3)*sin(pi*u))
    return pose(hips=(.036*sin(a),0,-.077+.033*cos(a*2)),body=(13-2*cos(2*a),-3*sin(a),6*f),
        look=(-10,2*sin(a),-6*f),crest=(8*sin(2*a),-11*cos(2*a)),
        left=foot(a),right=foot(a+pi), tabard=-16-9*cos(2*a),
        blade=(11+29*f,20,-52+20*f,14),guard=(-17-12*f,21,-69-9*f,-5),
        sword=(24+13*f,-6,21+4*f),shield=(7-6*f,0,-21+7*f))

ready=pose()
coil=pose(hips=(-.027,.083,-.107),body=(-7,-8,28),look=(8,5,-26),crest=(-14,10),
    blade=(-66,46,-168,3),guard=(-14,18,-85,22),sword=(-126,10,-29),
    shield=(11,-6,-21),tabard=-18)
cut=pose(hips=(-.009,-.152,-.118),body=(25,-6,-31),look=(-18,5,22),
    blade=(-79,11,-108,-2),guard=(21,39,-45,-25),sword=(-17,19,18),
    shield=(8,8,-56),crest=(18,12),tabard=-16)
follow=pose(hips=(.018,-.16,-.134),body=(23,-4,-40),look=(-17,0,32),
    blade=(-65,10,-77,-10),guard=(21,41,-42,-27),sword=(14,25,-8),
    shield=(8,9,-56),crest=(-5,-19),tabard=-19)
wind=pose(hips=(.044,.097,-.113),body=(1,6,20),look=(-5,-2,-24),blade=(31,30,-76,20),
    guard=(-21,25,-92,19),sword=(-14,2,-21),shield=(9,0,-24),crest=(-7,-12),tabard=-18)
thrust=pose(hips=(0,-.193,-.115),body=(19,-9,-29),look=(-14,7,24),blade=(-98,6,-118,-1),
    guard=(22,40,-42,-22),sword=(-19,15,23),shield=(8,8,-55),crest=(13,10),tabard=-20)
brace=pose(hips=(-.044,-.073,-.151),body=(18,6,12),look=(-11,-5,-10),
    guard=(-46,15,-123,51),shield=(-6,0,-17),blade=(19,28,-66,11),sword=(1,18,19),
    crest=(8,-13),tabard=-25)
recoil=pose(hips=(.018,.114,-.088),body=(-17,7,11),look=(-17,2,-3),
    blade=(36,31,-24,14),guard=(7,29,-70,-3),shield=(18,-8,-29),
    sword=(46,0,26),crest=(-18,-19),tabard=-13)
collapse=pose(hips=(0,.21,-.31),body=(-22,-11,5),look=(5,0,-6),
    blade=(4,47,-47,13),guard=(-28,39,-82,20),shield=(12,6,-24),
    sword=(5,33,34),crest=(-22,-13),tabard=-40)
land=pose(hips=(0,.63,-.614),body=(-96,3,-2),look=(8,1,22),
    blade=(-74,74,-98,51),guard=(-71,64,-113,-43),
    sword=(84,-22,75),shield=(84,-5,-10),crest=(8,11),tabard=-80,fold=1,
    left=(.091,.041,-22),right=(-.112,.031,-32))
settled={**land,'body':(-94,3,0),'look':(4,1,34),'crest':(-11,-3),
         'left':(.01,.03,-25),'right':(-.119,.029,-37)}
tracks={
 'Idle':(96,breathe),
 'Walk':(20,walk),
 'Attack':(30,[(0,ready),(.2,coil),(.225,coil),(.35,cut),(.45,follow),(.75,ready)]),
 'Thrust':(30,[(0,ready),(.19,wind),(.35,thrust),(.419,thrust),(.75,ready)]),
 'Brace':(48,[(0,ready),(.2,brace),(.4,{**brace,'crest':(-7,11)}),(.85,brace),(1.2,ready)]),
 'Hit':(12,[(0,ready),(.1,recoil),(.3,ready)]),
 'Fall':(40,[(0,ready),(.119,recoil),(.34,collapse),(.59,land),(.7,{**land,'body':(-82,4,-2)}),(.9,settled),(1,settled)])
}

def record(p,frame,previous):
    transforms={}
    def set_rotation(name,r):
        base=basis[name]
        transforms[name]=base.inverted() @ r @ base
    fold=p['fold']
    pelvis=rot(-90*fold)
    set_rotation('Pelvis',pelvis)
    hips=rig.pose.bones['Pelvis']
    hips.location=basis['Pelvis'].inverted() @ V(p['hips'])
    hips.keyframe_insert('location',frame=frame)
    # Distribute the chest turn between abdominal plates and upper body.
    spine=rot(*(v*(.43+.52*fold) for v in p['body']))
    chest=rot(*p['body'])
    set_rotation('Spine',pelvis.inverted() @ spine)
    set_rotation('Chest',spine.inverted() @ chest)
    set_rotation('Helm',rot(*p['look']))
    set_rotation('Crest',rot(p['crest'][0],0,p['crest'][1]*.32+fold*73))
    set_rotation('Streamer',rot(p['crest'][1],0,-p['crest'][0]*.42))
    set_rotation('Tabard',pelvis.inverted() @ rot(p['tabard']))
    for s,side in [(-1,'R'),(1,'L')]:
        y,lift,tilt=p['right' if s<0 else 'left']
        dy=y-p['hips'][1]
        dz=.815+p["hips"][2]-lift-.021*fold
        dist=min(.815,max(.03,sqrt(dy*dy+dz*dz)))
        # Analytic two-link leg. Keep the sole planted through the sword wind-up.
        upper=atan2(dy,dz)-acos(min(1,(.415**2+dist**2-.4**2)/(.83*dist)))
        lower=pi-acos(max(-1,min(1,(.415**2+.4**2-dist**2)/(.83*.4))))
        a=rot(upper*180/pi,-s*5, s*fold*14)
        b=rot(lower*180/pi)
        set_rotation('Thigh.'+side,pelvis.inverted() @ a)
        set_rotation('Shin.'+side,b)
        set_rotation('Foot.'+side,(a@b).inverted() @ rot(tilt,0,s*(8+24*p['fold'])))
        pitch,spread,elbow,yaw=p['blade' if s>0 else 'guard']
        a=rot(pitch,-s*spread,0)
        b=rot(elbow,-s*6,yaw)
        if fold:
            def grounded(m,outward,yaw):
                final=chest.inverted() @ rot(0,-s*outward,s*yaw)
                return m.to_quaternion().slerp(final.to_quaternion(),fold).to_matrix()
            a=grounded(a,77,-22)
            b=grounded(b,78,-54)
        set_rotation('Upper.'+side,a)
        set_rotation('Arm.'+side,a.inverted() @ b)
        set_rotation('Hand.'+side,Matrix.Identity(3))
        set_rotation('Pauldron.'+side,rot(pitch*.38,-s*spread*.64,0))
        weapon='Sword' if s>0 else 'Shield'
        ori=rot(*p[weapon.lower()])
        # During a fall the two weapons settle on either side of the shoulders.
        ori=ori.to_quaternion().slerp((chest.inverted() @ (rot(0,0,78) if s>0 else rot(-64,0,-51))).to_quaternion(),p['fold']).to_matrix()
        set_rotation(weapon,b.inverted() @ ori)
    for name,m in transforms.items():
        pb=rig.pose.bones[name]
        q=m.to_quaternion()
        if name in previous and previous[name].dot(q)<0:
            q.negate()
        previous[name]=q.copy()
        pb.rotation_quaternion=q
        pb.keyframe_insert('rotation_quaternion',frame=frame)

actions={}
for title,(length,keys) in tracks.items():
    action=bpy.data.actions.new(title)
    action.use_fake_user=True
    rig.animation_data.action=action
    actions[title]=action
    previous={}
    for i in range(length+1):
        t=i/scene.render.fps
        record(keys(t) if callable(keys) else sample(keys,t),1+i,previous)
    for curve in action.fcurves:
        for k in curve.keyframe_points:
            k.interpolation='LINEAR'
    if title in ('Attack','Thrust'):
        action.pose_markers.new("Contact").frame=15
    if title in ('Idle','Walk'):
        action.use_cyclic=True
rig.animation_data.action=actions['Idle']
scene.frame_start,scene.frame_end=1,97
scene.frame_set(1)
bpy.context.view_layer.update()

# Short-range ambient occlusion in the rest pose adds contact under the rims.
# Bake the result to vertices so the GLB needs no external texture files.
from mathutils.bvhtree import BVHTree
for obj in mesh_objects:
    mesh=obj.data
    tree=BVHTree.FromPolygons([v.co for v in mesh.vertices],[f.vertices[:] for f in mesh.polygons])
    colors=mesh.color_attributes['Enamel'].data
    for v in mesh.vertices:
        normal=v.normal.normalized()
        if normal.length<.1:
            continue
        tangent=normal.orthogonal().normalized()
        across=normal.cross(tangent)
        start=v.co+normal*.004
        ao=0
        for i in range(14):
            d=normal*.6+(tangent*cos(i*2.4)+across*sin(i*2.4))*sqrt((i+1)/14)
            hit=tree.ray_cast(start,d.normalized(),.094)[3]
            if hit is not None:
                ao+=.061*(1-hit/.105)
        c=colors[v.index]
        c.color=[x*max(.29,1-ao) for x in c.color[:3]]+[1.]

# GLB is self-contained. Keep the studio camera and soft boxes in the blend only.
bpy.ops.export_scene.gltf(filepath=str(OUT/'silver_guard.glb'),export_format='GLB',
    export_yup=True,export_animations=True,export_animation_mode='ACTIONS',
    export_force_sampling=True,export_optimize_animation_size=True,
    export_frame_range=False,export_negative_frame='SLIDE',export_anim_slide_to_zero=True,
    export_cameras=False,export_lights=False,export_skins=True)
def studio_obj(name,kind,position,aim,energy=0,size=3):
    if kind=='CAMERA':
        data=bpy.data.cameras.new(name)
        data.type='ORTHO'
        data.ortho_scale=2.85
    else:
        data=bpy.data.lights.new(name,'AREA')
        data.energy=energy
        data.shape='DISK'
        data.size=size
    ob=bpy.data.objects.new(name,data)
    scene.collection.objects.link(ob)
    ob.location=position
    ob.rotation_euler=(V(aim)-V(position)).to_track_quat('-Z','Y').to_euler()
    return ob
scene.camera=studio_obj('Portrait','CAMERA',(-3,-6,3.3),(0,-.16,1.06))
scene.render.resolution_x=scene.render.resolution_y=1024
scene.world=bpy.data.worlds.new("Slate")
scene.world.color=(.13,.16,.23)
studio_obj('Key','LIGHT',(-3,-4,6),(0,0,1.0),610,4)
studio_obj('Fill','LIGHT',(4,-3,2),(0,0,1.2),370,3)
studio_obj('Rim','LIGHT',(1,2,4),(0,0,1.5),850,2)
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D':
            sp=area.spaces.active
            sp.shading.color_type='VERTEX'
            sp.overlay.show_overlays=False
            sp.region_3d.view_distance=3.75
            sp.region_3d.view_location=(0,0,1.06)
            sp.region_3d.view_rotation=scene.camera.rotation_euler.to_quaternion()
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'SilverGuard.blend'),compress=True)
print('Guard:',len(arm.bones),'bones',sum(len(m.data.loop_triangles) for m in mesh_objects),'triangles',list(actions))
