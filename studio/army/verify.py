"""Check the saved Blender assets, including contact poses on horseback."""
from pathlib import Path
import bpy
from mathutils.bvhtree import BVHTree

HERE = Path(__file__).resolve().parent
CLIPS = {'Idle', 'Walk', 'Attack', 'Thrust', 'Brace', 'Hit', 'Fall'}

def check_cavalry(rig):
    """Check all evaluated weapon triangles against the horse at each baked frame."""
    weapon = bpy.data.objects['Armament']
    mount = bpy.data.objects['Courser']
    group = weapon.vertex_groups['Sword'].index
    ids = {v.index for v in weapon.data.vertices if any(g.group == group for g in v.groups)}
    faces = [f.vertices[:] for f in weapon.data.polygons if f.vertices[0] in ids]
    assert faces
    for title in ['Attack', 'Thrust']:
        action = bpy.data.actions[title]
        rig.animation_data.action = action
        for frame in range(1, int(action.frame_range[1]) + 1):
            bpy.context.scene.frame_set(frame)
            deps = bpy.context.evaluated_depsgraph_get()
            horse = BVHTree.FromObject(mount, deps)
            obj = weapon.evaluated_get(deps)
            space = mount.matrix_world.inverted() @ obj.matrix_world
            head = BVHTree.FromPolygons([space @ v.co for v in obj.data.vertices], faces)
            assert not head.overlap(horse), (title, frame, 'weapon intersects mount')

units = {p.stem for p in (HERE.parents[1]/'godot'/'units').glob('*.tres')} - {'blue_guard'}
assert len(units) == 21
for unit in sorted(units):
    bpy.ops.wm.open_mainfile(filepath=str(HERE/'sources'/(unit + '.blend')), load_ui=False)
    scene = bpy.context.scene
    rig = scene.objects['Rig']
    assert scene.render.fps == 40 and rig.type == 'ARMATURE'
    assert set(bpy.data.actions.keys()) == CLIPS, unit
    for key in ('Attack', 'Thrust'):
        marker = bpy.data.actions[key].pose_markers['Contact']
        assert marker.frame == (21 if unit in ('red_elite', 'red_cyclops') else 15), unit
    for obj in scene.objects:
        if obj.type == 'MESH':
            assert obj.find_armature() == rig
            assert all(v.groups and abs(sum(g.weight for g in v.groups) - 1) < .001
                       for v in obj.data.vertices), (unit, obj.name)
    if unit in ('blue_elite', 'blue_rider'):
        check_cavalry(rig)
    print(unit, len(rig.data.bones), 'bones')
print('Verified', len(units), 'Blender sources and mounted weapon clearance.')
