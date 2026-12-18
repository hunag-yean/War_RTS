"""Shared carved wood, cloth, horns, forged edges and brass fittings."""
from workshop import *
import workshop as w
O=(0,0,0)
BONE='ecd3a4'
RUST='81412c'
WINE='641f28'
RED='a22d29'
FIRE='e15c33'
WOOD='744028'
OAK='ac7040'
PINE='dca465'
AQUA='49c7cd'
AMBER='ffab32'
UMBER='39241e'
PEARL='eee5cc'
SKIN='cf8655'
OLIVE='71844a'
INK='191822'

def side(red):
    return (WINE,RED,FIRE) if red else (NAVY,BLUE,ROYAL)

def part(name,joint):
    p=select(Part(name))
    p.bind(joint)
    return p

def block(center,size,color,edge=None,angle=(0,0,0),mat=METAL):
    x,y,z=(n*.5 for n in size)
    m=rot(*angle)
    C=V(center)
    rows=[]
    for h,f,k in [(-z,.89,color),(-.85*z,1,color),(.85*z,1,color),(z,.89,edge or color)]:
        rows.append([w.part.point(C+m@V((i*x*f,j*y*f,h)),k) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]])
    join_rings(rows,mat,False)

def rod(a,b,r,tint,n=9,mat=METAL,tip=None):
    sweep([a,b],r if tip is None else [r,tip],tint,n,mat,smooth=mat==METAL)

def fang(a,b,c,r,color=BONE):
    sweep([a,b,c],[r,r*.64,.002],[BRASS,color,EDGE if color==BONE else color],8,axis=(0,1,0))

def cloth(pts,color,hem=GOLD):
    panel(pts,color,FABRIC,.009,.067,hem)

def jewel(c,r,color=GEM):
    oval(c,(r,r*.7,r),color,8,4)

def ring(x,y,z,r,color,h=.035,n=12):
    band((x,y,0),z,r,r,h,color,BRIGHT if color==GOLD else color,n)

def disk(c,r,color,axis=(0,1,0),n=18,thick=.02):
    rod(V(c)-V(axis)*thick*.5,V(c)+V(axis)*thick*.5,r,color,n)

def edge(a,b,r,col=PALE):
    rod(a,b,r,col,7,tip=.001)

def flag(x,y,z,length,red):
    tint=RED if red else ROYAL
    cloth([(x,y,z),(x+length*.93,y+.035,z+.025),
           (x+length*.68,y,z+.112),(x+length,y,z+.232),(x,y,z+.213)],tint)
    star(x+length*.23,y-.016,z+.11,.052,.078,.015,0)
    rod((x,y,z-.34),(x,y,z+.26),.023,GOLD)
    stud((x,y,z+.26),.046)

def badge(x,y,z,r,red):
    if not red:
        star(x,y,z,r,r*1.25,.21*r,0)
        return
    # A split ivory jaw around a bloodstone on the clan's shields and sails.
    for s in (-1,1):
        fang((x+s*r*.34,y,z-r*.67),(x+s*r*.79,y-r*.085,z-r*.22),
             (x+s*r*.89,y,z+r*.891),r*.266)
    panel([(x,y,z-r*.38),(x+r*.339,y,z+r*.125),(x,y,z+r*.76),
        (x-r*.339,y,z+r*.125)],FIRE,METAL,.013,.24,BRIGHT)
