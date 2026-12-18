"""Rebuild one Blender source and its Godot GLB. See README.md for batch use."""
import sys
from pathlib import Path
HERE=Path(__file__).resolve().parent
sys.dont_write_bytecode=True
sys.path[:0]=[str(HERE),str(HERE.parent/'guard')]
from workshop import bind, finish

def build(identity):
    team,kind=identity.split('_')
    red=team=='red'
    if kind in ('catapult','warship','tanker'):
        from machines import construct
    elif kind=='flier':
        from wings import construct
    else:
        from company import construct
    parts,clips,animate,scale,center=construct(kind,red)
    rig,objects=bind(parts,'Rig')
    blend=HERE/'sources'/(identity+'.blend')
    glb=HERE.parents[1]/'godot'/'army'/(identity+'.glb')
    for folder in [blend.parent,glb.parent]:
        folder.mkdir(exist_ok=True)
    contact=21 if red and kind in ('elite','cyclops') else 15
    finish(rig,objects,clips,animate,blend,glb,contact,scale,center)

build(sys.argv[sys.argv.index('--')+1])
