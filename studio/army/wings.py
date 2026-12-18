"""Independent wing, flight feather, talon, jaw and tail articulation."""
from geometry import *

def feather(a,b,r,col):
    a,b=V(a),V(b)
    sweep([a,a.lerp(b,.39)+V((0,0,.049)),a.lerp(b,.83),b],
          [r*.38,r,r*.71,.008],[WOOD,col,col,GOLD],8,FABRIC,flat=.219)
    rod(a+V((0,0,.034)),b,.012,SEAM,5,tip=.002)

def construct(_,red):
    hide=RUST if red else WOOD
    trim=INK if red else GOLD
    face=RED if red else PEARL
    bone('Heart',(0,0,1.42),(0,-.44,1.42))
    body=part('Breast','Heart')
    oval((0,0,1.425),(.359,.705,.337),hide,16,9,FABRIC)
    for i in range(6):
        oval((0,-.401+i*.153,1.291),(.304,.18,.234),BRASS if red else OAK,12,7,FABRIC)
    for s in [-1,1]:
        sweep([(0,-.628,1.304),(s*.294,-.349,1.43),(s*.318,-.039,1.561),(s*.172,.41,1.581)],
              [.064,.084,.067,.05],trim,8)
    disk((0,-.624,1.332),.146,GOLD,thick=.063)
    jewel((0,-.676,1.338),.086,FIRE if red else GEM)
    bone('Neck',(0,-.368,1.472),(0,-.747,1.721),'Heart')
    bone('Beak',(0,-.747,1.721),(0,-1.211,1.706),'Neck')
    bone('Jaw',(0,-.894,1.586),(0,-1.201,1.566),'Beak')
    body.bind('Neck')
    sweep([(0,-.331,1.445),(0,-.537,1.559),(0,-.783,1.718)],
          [.273,.31,.188],[hide,face,face],16,FABRIC)
    for j in range(12):
        a=j*tau/12
        x=.238*cos(a)
        fang((x,-.636,1.617+.201*sin(a)),(x*1.27,-.498,1.592+.26*sin(a)),
             (x*1.36,-.235,1.523+.34*sin(a)),.089,face)
    body.bind('Beak')
    oval((0,-.851,1.744),(.26,.31,.235),face,18,10,FABRIC)
    sweep([(0,-.914,1.698),(0,-1.17,1.692),(0,-1.381,1.646),(0,-1.402,1.543)],
        [.193,.155,.088,.016],WINE if red else AMBER,11)
    for s in [-1,1]:
        oval((s*.186,-1.033,1.772),(.076,.073,.067),INK,12,7)
        stud((s*.211,-1.089,1.774),.033,AMBER if red else GEM)
        fang((s*.076,-1.144,1.821),(s*.216,-.998,1.861),(s*.343,-.728,1.948),
              .071,IRON if red else PEARL)
        if red:
            fang((s*.152,-.827,1.873),(s*.263,-.689,2.047),(s*.361,-.483,2.24),.091,BONE)
            for i in range(4):
                edge((s*.117,-1.248+i*.081,1.621),(s*.119,-1.275+i*.081,1.515),.029,BONE)
    body.bind('Jaw')
    oval((0,-1.102,1.566),(.139,.283,.069),RUST if red else GOLD,12,7)
    if red:
        bone('Ember',(0,-1.279,1.548),(0,-1.995,1.548),'Beak')
        body.bind('Ember')
        for i in range(-2,3):
            sweep([(0,-1.268,1.559),(i*.062,-1.855,1.482),(i*.12,-2.589+.128*abs(i),1.485)],
                   [.044,.137,.003],[BRIGHT,AMBER,FIRE],8)
    bone('Tail',(0,.41,1.43),(0,.989,1.355),'Heart')
    bone('Tip',(0,.989,1.355),(0,1.492,1.315),'Tail')
    body.bind('Tail')
    if red:
        sweep([(0,.385,1.42),(0,.67,1.374),(0,1.054,1.355)],[.234,.169,.113],RUST,11,FABRIC)
        body.bind('Tip')
        sweep([(0,.936,1.355),(0,1.55,1.261),(0,1.863,1.327),(0,2.113,1.504)],
              [.118,.075,.153,.004],[RUST,RED,IRON,PALE],10,flat=.75)
        for i in range(5):
            y=1.04+i*.173
            edge((0,y,1.353),(0,y+.125,1.563),.07,IRON)
    else:
        for i in range(-4,5):
            body.bind('Tail' if abs(i)>2 else 'Tip')
            feather((i*.033,.421,1.451),(i*.143,1.532-.052*abs(i),1.331),.146,PEARL if i%2 else OAK)
    for s in [-1,1]:
        suffix='.L' if s==1 else '.R'
        bone('Leg'+suffix,(s*.189,.135,1.337),(s*.247,.21,.917),'Heart')
        bone('Claw'+suffix,(s*.247,.21,.917),(s*.249,-.041,.841),'Leg'+suffix)
        body.bind('Leg'+suffix)
        oval((s*.209,.178,1.18),(.152,.162,.18),hide,11,7,FABRIC)
        rod((s*.195,.174,1.163),(s*.247,.21,.927),.07,BRASS if red else AMBER)
        ring(s*.241,.204,.987,.092,RED if red else BLUE,.111)
        body.bind('Claw'+suffix)
        for j in range(-1,2):
            x=s*.246+j*.079
            fang((s*.246,.21,.937),(x,-.018,.914),(x,.023,.762),.049,BONE if red else BLACK)
        a,b,c='Wing'+suffix,'Wrist'+suffix,'Fan'+suffix
        bone(a,(s*.198,-.12,1.523),(s*.814,-.175,1.697),'Heart')
        bone(b,(s*.814,-.175,1.697),(s*1.374,-.568,1.815),a)
        bone(c,(s*1.374,-.568,1.815),(s*2.291,.196,1.705),b)
        wing=part('Pinion'+suffix,a)
        for j,(start,end) in enumerate([((.197,-.131,1.51),(.839,-.18,1.697)),
                                         ((.765,-.175,1.69),(1.407,-.573,1.815))]):
            wing.bind([a,b][j])
            rod((start[0]*s,*start[1:]),(end[0]*s,*end[1:]),.131-.042*j,hide,11,tip=.104-.027*j)
            oval((s*end[0],*end[1:]),(.124,.126,.13),trim,11,6)
        if red:
            # Each rib anchors a row of the continuous wing membrane.
            last=None
            for i,(x,y,z) in enumerate([(.154,.621,1.395),(.73,.97,1.292),(1.32,.878,1.448),
                                        (1.919,.625,1.561),(2.506,.105,1.658)]):
                wing.bind([a,a,b,c,c][i])
                start=(s*1.378,-.562,1.815)
                path=[start,(s*x*.56+s*.59,y*.5-.278,z*.5+.932),(x*s,y,z)]
                if i==0: path=[(s*.245,-.111,1.501),(s*.243,.216,1.538),path[-1]]
                if i==1: path[0]=(s*.813,-.175,1.697)
                if i>0:
                    sweep(path,[.086,.053,.011],IRON,9)
                    fang(path[1],path[2],(s*(x+.093),y+.097,z-.071),.036,BRASS)
                row=[wing.point(v,col) for v,col in zip(path,[WINE,RED,RUST])]
                if last:
                    for j in range(2):
                        wing.face([last[j],row[j],row[j+1],last[j+1]],False,FABRIC)
                last=row
            fang((s*1.38,-.565,1.816),(s*1.469,-.724,1.907),(s*1.52,-.766,2.098),.079)
        else:
            for layer in range(3):
                for j in range(15):
                    wing.bind(a if j<5 else (b if j<9 else c))
                    f=j/14
                    x=.253+1.22*min(f*1.52,1)
                    z=1.529+.283*min(f*1.52,1)+.06*layer
                    y=-.136-max(0,f-.32)*.607
                    start=V((s*x,y,z))
                    tip=V((s*(.404+2.16*f),.978-.995*f**3,1.336+.347*f+.05*layer))
                    feather(start,start.lerp(tip,1-layer*.31),.157-.012*layer,
                            [PEARL if j%4==0 else WOOD,OAK,GOLD if j%2 else ROYAL][layer])
        select(body)
        if s==-1: right=wing
    clips={k:(n,None) for k,(n,_) in tracks.items()}
    def animate(title,t,_):
        p=t*tau/(clips[title][0]/40)
        flight=title=='Walk'
        phase=p*(3 if title=='Idle' else 1)
        beat=sin(phase)
        strike=max(0,min(t/.35,(.75-t)/.4)) if title in ('Attack','Thrust') else 0
        brace=sin(p*.5) if title=='Brace' else 0
        hit=sin(p) if title=='Hit' else 0
        fall=min(1,(t/.78)**2) if title=='Fall' else 0
        r={'Heart':rot(9*flight+24*strike-21*hit,19*strike*(title=='Thrust')+45*fall),
           'Neck':rot(7*beat-11*strike),'Beak':rot(-7*beat+13*strike),'Jaw':rot(34*strike),
           'Tail':rot(11*beat,0,12*cos(phase)),'Tip':rot(-12*cos(phase),0,13*beat)}
        for s in [-1,1]:
            suf='.L' if s==1 else '.R'
            r['Wing'+suf]=rot(0,-s*((33 if flight else 19)*beat+21*strike+27*brace+24*fall))
            r['Wrist'+suf]=rot(0,-s*16*sin(phase-.47),s*(12*strike+31*fall))
            r['Fan'+suf]=rot(0,-s*18*sin(phase-.94),s*(6*beat+61*fall))
            r['Leg'+suf]=rot(25+19*beat-89*strike+41*flight)
            r['Claw'+suf]=rot(20*beat-21*strike)
        return r,{'Heart':(0,-.305*strike,.112*cos(phase)-.899*fall)},(
            {'Ember':max(.004,1-abs(t-.35)*6) if strike else .004} if red else {})
    return [body,right,wing],clips,animate,5.76,1.45
