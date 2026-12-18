"""Blender 4.3 mesh, skin, action and scene utilities shared by the two armies.
One Blender process represents one editable asset. The bind pose faces -Y.
"""
import bpy
import math
from math import sin, cos, pi, tau, radians as rad, acos, atan2, sqrt
from mathutils import Vector as V, Matrix, Quaternion
from pathlib import Path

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


def biped():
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


def select(obj):
    global part
    part=obj
    return obj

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


def bind(parts,name):
    global basis
    arm=bpy.data.armatures.new(name)
    rig=bpy.data.objects.new(name,arm)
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
    rig.animation_data_create()
    basis={b.name:b.matrix_local.to_3x3() for b in arm.bones}
    return rig, [part.make(rig) for part in parts]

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

def stance(p,mounted=False):
    """Solve rotations in bind axes. The caller may layer weapon and mount poses."""
    transforms={}
    def set_rotation(name,r):
        transforms[name]=r
    fold=p['fold']
    pelvis=rot(-90*fold)
    set_rotation('Pelvis',pelvis)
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
        if mounted:
            a=rot(-42,-s*46,0)
            b=a.inverted() @ rot(12,-s*6)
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
    return transforms

def record(rig,frame,previous,transforms,translations,scales):
    for name,offset in translations.items():
        joint=rig.pose.bones[name]
        joint.location=basis[name].inverted() @ V(offset)
        joint.keyframe_insert('location',frame=frame)
    for name,factor in scales.items():
        joint=rig.pose.bones[name]
        joint.scale=(factor,)*3
        joint.keyframe_insert('scale',frame=frame)
    for name,m in transforms.items():
        pb=rig.pose.bones[name]
        base=basis[name]
        q=(base.inverted() @ m @ base).to_quaternion()
        if name in previous and previous[name].dot(q)<0:
            q.negate()
        previous[name]=q.copy()
        pb.rotation_quaternion=q
        pb.keyframe_insert('rotation_quaternion',frame=frame)


def finish(rig,mesh_objects,tracks,animate,blend,glb,contact=15,scale=2.85,aim=1.06):
    actions={}
    for title,(length,keys) in tracks.items():
        action=bpy.data.actions.new(title)
        action.use_fake_user=True
        rig.animation_data.action=action
        actions[title]=action
        previous={}
        for i in range(length+1):
            t=i/scene.render.fps
            record(rig,1+i,previous,*animate(title,t,keys))
        for curve in action.fcurves:
            for k in curve.keyframe_points:
                k.interpolation='LINEAR'
        if title in ('Attack','Thrust'):
            action.pose_markers.new("Contact").frame=contact
        if title in ('Idle','Walk'):
            action.use_cyclic=True
    rig.animation_data.action=actions['Idle']
    scene.frame_start,scene.frame_end=1,tracks['Idle'][0]+1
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
    bpy.ops.export_scene.gltf(filepath=str(glb),export_format='GLB',
        export_yup=True,export_animations=True,export_animation_mode='ACTIONS',
        export_force_sampling=True,export_optimize_animation_size=True,
        export_frame_range=False,export_negative_frame='SLIDE',export_anim_slide_to_zero=True,
        export_cameras=False,export_lights=False,export_skins=True)
    def studio_obj(name,kind,position,aim,energy=0,size=3):
        if kind=='CAMERA':
            data=bpy.data.cameras.new(name)
            data.type='ORTHO'
            data.ortho_scale=scale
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
    scene.camera=studio_obj('Portrait','CAMERA',(-3,-6,aim+2.24),(0,-.10,aim))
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
                sp.region_3d.view_distance=scale*1.35
                sp.region_3d.view_location=(0,0,aim)
                sp.region_3d.view_rotation=scene.camera.rotation_euler.to_quaternion()
    bpy.ops.wm.save_as_mainfile(filepath=str(blend),compress=True)
    print(blend.name,len(rig.data.bones),'bones',sum(len(m.data.loop_triangles) for m in mesh_objects),'triangles',list(actions))
