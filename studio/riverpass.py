"""Build the original twin-crossing map and the navigation mask together.
Run from repo root with blender --background --factory-startup --python studio/riverpass.py
"""
import bpy, math, random, json, pathlib
from math import sin, cos, pi
from mathutils import Vector
dest = pathlib.Path(__file__).resolve().parents[1] / "godot" / "world"
rng = random.Random(244)
bpy.ops.wm.read_factory_settings(use_empty=True)
mats = {}
vertices, faces, slots = [], [], []

def mat(hexcode):
    if hexcode not in mats:
        m = bpy.data.materials.new("Paint_" + hexcode)
        m.diffuse_color = (*(pow(int(hexcode[i:i+2],16)/255,2.2) for i in (0,2,4)),1)
        m.roughness = .95
        mats[hexcode] = m
    return list(mats).index(hexcode)

def mesh(points, indices, color):
    off = len(vertices)
    vertices.extend((x,-z,y) for x,z,y in points)
    for poly in indices:
        faces.append(tuple(off+j for j in reversed(poly)))
        slots.append(mat(color))

def block(x,z,y,w,d,h,color):
    pts=[(x+i*w/2,z+j*d/2,y+k*h) for k in (0,1) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    mesh(pts,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],color)

def taper(x,z,y,r,R,h,color,n=9,turn=0,ratio=1):
    pts=[(x+rad*cos(i*2*pi/n+turn),z+ratio*rad*sin(i*2*pi/n+turn),y+u) for rad,u in [(r,0),(max(.002,R),h)] for i in range(n)]
    mesh(pts,[tuple(reversed(range(n))),tuple(range(n,2*n))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)],color)

def pine(x,z,y,s):
    taper(x,z,y,.11*s,.06*s,s*1.1,'573627',7)
    for i,c in enumerate(rng.choice([['18473b','21624e','338267','619653'],['164541','205b54','337166','579474'],['284627','375e33','55763c','829447']])):
        taper(x,z,y+s*(.3+i*.38),s*(.67-i*.105),.01,s*(1.14-i*.055),c,9,i*.63)

def rock(x,z,y,s):
    a=rng.random()*pi
    taper(x,z,y,.55*s,.42*s,.45*s,'616361',6,a,.85)
    taper(x,z,y+.45*s,.42*s,.20*s,.18*s,'87806c',6,a,.85)

def tower(x,z,red):
    roof=['681c1a','993629','bf4a31'] if red else ['1b365c','305990','4472a1']
    for a,r,R,h,c in [(0,1.15,.93,.38,'665642'),(.38,.94,.80,1.88,'b6a483'),(2.26,.86,1.02,.24,'71604c'),(2.50,1.05,1.05,.2,'d2bd97')]:
        taper(x,z,a,r,R,h,c,10)
    for i in range(10):
        a=i*pi/5
        block(x+.85*cos(a),z+.85*sin(a),2.69,.29,.29,.34,'bdb498')
        if i%2==0:
            block(x+.84*cos(a),z+.84*sin(a),1.52,.15,.15,.49,'382f28')
    for i,c in enumerate(roof):
        taper(x,z,2.78+.49*i,1.02-i*.305,.59-i*.295,.63,c,10)
    taper(x,z,4.31,.08,.035,.85,'d6ad52',6)
    block(x+.45,z,4.65,.9,.045,.4,roof[2])
    block(x+.19,z,4.65,.085,.06,.41,'deb761')
    block(x,z+.86,.45,.52,.04,.97,roof[1])
    block(x,z+.89,.78,.13,.035,.38,'f2c75f')

# Surface is at y=0. Water is below the bridge deck.
for x in [6,33]:
    block(x,11.5,-1,23,34,1,'748654')
    for _ in range(1300):
        px=x+rng.uniform(-11.3,11.3)
        pz=rng.uniform(-4,28)
        r=rng.uniform(.08,.48)
        taper(px,pz,.002+rng.uniform(0,.006),r,r,.001,rng.choice(['70834e','7b9056','7d8b57','6a804a']),6,px,.58)
block(19.5,11.5,-.22,4,34,.07,'257483')
for i in range(190):
    block(rng.uniform(17.85,21.15),rng.uniform(-4,28),-.143,rng.uniform(.05,.39),.035,.003,rng.choice(['3a93a0','488d91','6eaaa7']))
for bank in (17.5,21.5):
    for i in range(-8,58):
        if min(abs(i/2-z) for z in (6,17))<1.75: continue
        rock(bank+rng.uniform(-.12,.12),i/2,-.32,rng.uniform(.46,.87))
for z in [6,17]:
    # Worn earth between the towers. Use a continuous strip instead of
    # overlapping road polygons, which flicker in orthographic views.
    for side in (0,22):
        points=[]
        for j in range(73):
            x=side+.25*j
            m=z+sin(x*.53)*.41+sin(x*1.6)*.13
            d=rng.uniform(.83,1.07)
            points.extend([(x,m-d,.015),(x,m+d,.015)])
            if j:
                mesh(points[-4:],[(0,2,3,1)],'998560')
            for sign in (-1,1):
                r=rng.uniform(.065,.32)
                taper(x,m+sign*d,.016+rng.random()*.008,r,r,.001,rng.choice(['867958','897c5b','9a8760']),7,0,.6)
            for _ in range(3):
                r=rng.uniform(.028,.14)
                taper(x+rng.random()*.21,m+rng.uniform(-.76,.76),.016+rng.random()*.008,r,r,.001,rng.choice(['a69372','b09b74','897956']),6,0,.65)
    for i in range(15):
        xx=17.05+.35*i
        block(xx,z,.028,.335,3.03,.12,rng.choice(['885d40','a97b51','986444']))
        for sign in (-1,1):
            block(xx,z+sign*1.33,.15,.06,.06,.015,'473c3c')
    for sign in [-1,1]:
        block(19.5,z+sign*1.59,.18,5.2,.11,.1,'644531')
        for x in (16.85,22.15):
            zz=z+sign*1.73
            taper(x,zz,0,.36,.28,.68,'7b7467',8)
            taper(x,zz,.68,.31,.37,.19,'544038',8)
            taper(x,zz,.88,.25,.03,.58,'f18e36',7)
            taper(x-.05,zz+.05,.90,.185,.01,.39,'ffd36b',7)
        for i in (17,18.65,20.35,22):
            block(i,z+sign*1.59,-.17,.21,.21,.71,'62422e')
            block(i,z+sign*1.59,.50,.22,.22,.075,'c0955e')

# A few crenellated stone wall sections frame each keep.
for x,step in ((2,1),(37,-1)):
    for i in range(6):
        xx=x+step*(.9+i*.52)
        block(xx,1.6,0,.51,.5,1.18,'9b8e79')
        block(xx,1.6,1.18,.53,.59,.14,'bdae93')
        block(xx,1.6,1.32,.29,.56,.32,'baac93')

grid = [[int(18<=x<=21 and z not in (5,6,7,16,17,18)) for x in range(40)] for z in range(24)]
for z in range(24):
    for x in range(40):
        if z==2 and (3<=x<=6 or 33<=x<=36): grid[z][x]=1
        if (x,z) in [(2,3),(37,3)]:
            tower(x,z,x>20)
            for zz in range(z-1,z+2):
                for xx in range(x-1,x+2):
                    grid[zz][xx]=1
        # Keep combatants off the eight stone braziers at the bridge entrances.
        if x in (17,22) and z in (0,4,8,15,19,23): grid[z][x]=1
        if 17<=x<=22 or grid[z][x]: continue
        if z in [0,23] or x in [0,39] or any(((x-a)/w)**2+((z-b)/d)**2<=1 for a,b,w,d in [(11,3,2,1.5),(13,11,2.9,3.1),(28,12,2,2.4),(26,3,2.1,1.1),(5,20,2,1),(33,20,2,1.1),(21,22,5,1.1)]):
            grid[z][x]=1
            if rng.random()<.23: rock(x,z,0,rng.uniform(.71,1.58))
            else: pine(x+rng.uniform(-.15,.15),z,0,rng.uniform(.57,1.22))
        elif rng.random()<.18:
            for _ in range(4):
                taper(x+rng.uniform(-.24,.24),z+rng.uniform(-.25,.25),0,.041,0,rng.uniform(.11,.26),rng.choice(['a2b157','576f35','c9c86a']),4)
for z in (-4,-3,-2,-1,24,25,26,27):
    for x in range(-3,44):
        if abs(x-19.5)>2 and rng.random()<.76: pine(x+rng.random(),z,0,rng.uniform(.71,1.5))

geo=bpy.data.meshes.new("Riverpass")
geo.from_pydata(vertices,[],faces)
for m in mats.values(): geo.materials.append(m)
for p,j in zip(geo.polygons,slots): p.material_index=j
obj=bpy.data.objects.new("TwinCrossings",geo)
bpy.context.collection.objects.link(obj)
geo.update()
bpy.ops.export_scene.gltf(filepath=str(dest/"crossing.glb"),export_format="GLB",export_yup=True,export_cameras=False,export_lights=False)
(dest/"terrain.json").write_text(json.dumps(grid,separators=(',',':'))+'\n')
