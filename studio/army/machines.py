"""Field engines, fighting ships and oil transports."""
from geometry import *

def engine(red):
    dark,tint,high=side(red)
    metal=IRON if red else STEEL
    bone('Frame',(0,0,.38),(0,-.65,.38))
    frame=part('Carriage','Frame')
    for s in [-1,1]:
        block((s*.432,0,.469),(.173,2.137,.218),WOOD,OAK)
        for j in [-1,1]:
            block((s*.432,.917*j,.469),(.203,.093,.247),GOLD)
            block((s*.337,j*.105,.827),(.121,.172,1.15),OAK,WOOD,(j*28,0,0))
            rod((s*.337,.02,1.241),(s*.337,j*.613,.518),.063,WOOD,7)
            stud((s*.448,j*.432,.558),.044,GOLD)
        if red:
            fang((s*.432,-1,.439),(s*.531,-1.209,.522),(s*.559,-1.361,.877),.111)
        block((0,.85*s,.459),(.85,.203,.161),OAK)
    for j in range(-3,4): block((0,j*.224,.434),(.834,.202,.114),WOOD if j%2 else OAK)
    for s in [-1,1]:
        y=s*.724
        rod((-.851,y,.379),(.851,y,.379),.083,metal)
        joint='Axle'+('A' if s>0 else 'B')
        bone(joint,(0,y,.379),(.68,y,.379),'Frame')
        frame.bind(joint)
        for sign in [-1,1]:
            x=sign*.646
            def rim(r): return [(x,y+r*cos(a*tau/16),.379+r*sin(a*tau/16)) for a in range(17)]
            sweep(rim(.298),.076,WOOD,9,axis=(1,0,0),flat=1.21)
            sweep(rim(.349),.037,metal,8,axis=(1,0,0),flat=2.57)
            for k in range(8):
                rod((x,y,.379),rim(.287)[k*2],.039,OAK,7)
                stud(V(rim(.311)[k*2])+V((sign*.084,0,0)),.027,GOLD)
            for d,r,c in [(0,.131,metal),(.092,.101,tint),(.141,.075,GOLD)]:
                disk((x+sign*d,y,.379),r,c,(1,0,0),12,.18 if not d else .06)
        frame.bind('Frame')
    for s in [-1,1]:
        rod((s*.437,-.622,.523),(s*.437,-.622,1.319),.067,metal)
        edge((s*.437,-.622,1.319),(s*.437,-.622,1.564),.09,BONE if red else BRIGHT)
        cloth([(s*.433,-.659,1.211),(s*.034,-.659,1.183),(s*.229,-.704,.781),
               (s*.433,-.674,.882)],tint)
        if red: badge(s*.251,-.71,1.052,.093,True)
        else: star(s*.251,-.708,1.052,.093,.116,.017,0)
    rod((-.535,-.622,1.191),(.535,-.622,1.191),.053,GOLD)
    bone('Lever',(0,-.153,1.103),(.35,-.153,1.103),'Frame')
    boom=part('Onager','Lever')
    rod((-.576,-.153,1.103),(.576,-.153,1.103),.103,metal)
    for s in [-1,1]:
        disk((s*.5,-.153,1.103),.146,GOLD,(1,0,0),12,.095)
        for j in range(6): disk((s*(.113+.027*j),-.153,1.103),.122,SEAM,(1,0,0),12,.024)
    block((0,.252,1.103),(.157,1.419,.147),OAK,PINE)
    for y in [-.423,.158,.659]:
        block((0,y,1.103),(.201,.087,.193),GOLD)
    oval((0,.887,1.133),(.296,.31,.134),metal,14,6)
    ring(0,.887,1.187,.288,GOLD,.065)
    bone('Load',(0,.887,1.359),(0,.887,1.64),'Lever')
    boom.bind('Load')
    oval((0,.887,1.359),(.228,.219,.242),RUST if red else IRON,9,5,FABRIC)
    for s in [-1,1]: ring(0,.887,1.359+s*.077,.227,tint,.044)
    return [frame,boom]

def barrel(x,y,z,r):
    loft((x,y,z),[(0,.86*r,.86*r,UMBER),(.17*r,r,r,WOOD),(.96*r,1.11*r,1.11*r,OAK),
          (1.9*r,r,r,WOOD),(2*r,.91*r,.91*r,PINE)],12,FABRIC,smooth=False)
    for h in [.279,1.653]: ring(x,y,z+h*r,1.081*r,IRON,.039)

def vessel(red,work):
    dark,tint,high=side(red)
    metal=IRON if red else GOLD
    bone('Hull',(0,0,.322),(0,-.9,.322))
    hull=part('Keel','Hull')
    loft(O,[(0,.153,1.169,UMBER),(.176,.463,1.471,WOOD),(.328,.561,1.554,dark),
            (.567,.637,1.678,tint),(.62,.656,1.706,metal),(.66,.642,1.692,OAK)],24,smooth=False)
    for i in range(-5,6):
        length=1.566*sqrt(1-(i/6)**2)
        block((i*.107,0,.669),(.1,2*length,.033),OAK if i%2 else WOOD)
    for h in [.279,.573,.714]:
        f=.89 if h<.3 else 1
        sweep([(.632*f*sin(i*tau/24),1.665*f*cos(i*tau/24),h) for i in range(25)],
              .034,GOLD if not red or h==.573 else IRON,8)
    for s in [-1,1]:
        for j in range(-4,5):
            a=j*.284
            stud((s*.607*cos(a),1.614*sin(a),.467),.037,GOLD)
            rod((s*.632*cos(a),1.665*sin(a),.564),(s*.632*cos(a),1.665*sin(a),.73),.031,WOOD)
        if red: fang((s*.202,-1.366,.53),(s*.281,-1.744,.757),(s*.257,-1.83,1.152),.117)
    sweep([(0,-1.336,.267),(0,-1.671,.622),(0,-1.789,.968),(0,-1.747,1.116)],
          [.091,.127,.109,.046],[WOOD,metal,metal,BRIGHT],11)
    for s in [-1,1]:
        for j in range(3):
            fang((0,-1.733,.974),(s*.184,-1.687,.973-.063*j),(s*.432,-1.474,1.189-.12*j),.071,metal)
    block((0,1.006,.876),(.718,.611,.405),WOOD,SEAM)
    block((0,1.006,1.103),(.832,.731,.093),tint,high)
    for j in range(-2,3):
        block((j*.134,.692,.924),(.087,.029,.177),AMBER)
    bone('Yard',(0,.185,.681),(0,.185,2.393),'Hull')
    sail=part('Canvas','Yard')
    top=2.143 if work else 2.63
    span=.681 if work else .99
    rod((0,.185,.657),(0,.185,top+.293),.066,WOOD,tip=.041)
    flag(0,.185,top+.119,.526,red)
    for h in [top,1.198]:
        rod((-span,.185,h),(span,.185,h),.048,OAK)
        for s in [-1,1]:
            stud((span*s,.185,h),.067,GOLD)
    for s in [-1,1]: rod((0,.185,top+.093),(s*span,.185,top),.013,SEAM)
    rows=[]
    for j in range(13):
        f=j/12
        row=[]
        for i in range(-8,9):
            x=i/8
            color=(RED if red else PEARL) if abs(i)<7 else (WINE if red else ROYAL)
            if j in (0,12): color=GOLD
            row.append(sail.point((x*span*(.92-.11*sin(f*pi)),.185-(.278+.03*cos(i*pi))*sin(f*pi),
                   1.198+(top-1.198)*f+.044*x*x),color,.9+.09*cos(i*pi)))
        rows.append(row)
    for a,b in zip(rows,rows[1:]):
        for i in range(len(a)-1): sail.face([a[i],a[i+1],b[i+1],b[i]],True,FABRIC)
    z=(1.198+top)*.5
    disk((0,-.133,z),span*.32,INK if red else ROYAL,thick=.023)
    if red: badge(0,-.157,z,span*.25,True)
    else: star(0,-.155,z,span*.25,span*.295,.037,0)
    if work:
        hull.bind('Hull')
        select(hull)
        for j in range(3):
            for s in [-1,1]: barrel(s*.208,-.915+j*.385,.687,.162)
        bone('Crane',(0,-.359,.682),(0,-.359,1.312),'Hull')
        hull.bind('Crane')
        rod((0,-.359,.682),(0,-.359,1.477),.055,IRON)
        rod((0,-.359,1.429),(.846,-.78,1.429),.043,OAK)
        rod((0,-.359,1.076),(.616,-.664,1.429),.029,WOOD)
        bone('Cable',(.846,-.78,1.429),(.846,-.78,1.09),'Crane')
        hull.bind('Cable')
        rod((.846,-.78,1.429),(.846,-.78,1.066),.018,SEAM)
        bone('Cargo',(.846,-.78,1.29),(.846,-.78,.934),'Crane')
        hull.bind('Cargo')
        barrel(.846,-.78,.771,.159)
    else:
        for s in [-1,1]:
            key='Battery'+('.L' if s>0 else '.R')
            bone(key,(s*.32,0,.836),(s*.859,0,.836),'Hull')
            hull.bind(key)
            select(hull)
            for j in range(-2,2):
                y=.411*j
                end=V((s*(.916-.068*j*j),y,.867))
                rod((s*.239,y,.802),end,.128,IRON,12,tip=.091)
                disk(end,.114,BRASS,(1,0,0),12,.082)
                disk(end+V((s*.043,0,0)),.076,BLACK,(1,0,0))
    return [hull,sail]


def construct(kind,red):
    land=kind=='catapult'
    work=kind=='tanker'
    models=engine(red) if land else vessel(red,work)
    clips={k:(n,None) for k,(n,_) in tracks.items()}
    def animate(title,t,_):
        length=clips[title][0]/40
        p=t*tau/length
        roll=sin(p)
        walk=title=='Walk'
        attack=title in ('Attack','Thrust')
        brace=sin(p*.5)**2 if title=='Brace' else 0
        hit=sin(p)*(1-t/length) if title=='Hit' else 0
        wreck=min(1,t*1.25)**2 if title=='Fall' else 0
        f=max(0,min(t/.35,(.75-t)/.4)) if attack else 0
        if land:
            turn=360*t/length if walk else 0
            launch=0
            if attack:
                launch=min(1,max(0,(t-.175)/.175),(.75-t)/.29)
            transforms={'Frame':rot(12*hit+1.27*roll-8*launch,76*wreck),
                'AxleA':rot(turn-14*hit),'AxleB':rot(turn+13*hit),
                'Lever':rot(19+4*roll-16*brace+launch*(72 if title=='Attack' else 89)-38*wreck-7*f)}
            return transforms,{'Frame':(0,launch*.064,.029*abs(roll)*walk+.22*wreck)},{
                   'Load':.002 if attack and .35<=t<.65 or wreck>.31 else 1}
        transforms={'Hull':rot(roll*(4 if walk else 2)+14*hit+34*wreck,
                 2*cos(p)+9*hit+29*wreck+(-6 if title=='Attack' else 6)*f),
                 'Yard':rot(5*roll-49*wreck,4*cos(p),16*roll+37*brace)}
        offsets={'Hull':(0,0,.093+.056*roll-.42*wreck)}
        if work:
            transforms['Crane']=rot(0,0,(46 if title=='Attack' else -58)*f-26*brace)
            offsets['Cargo']=(0,0,-f*.53+.063*roll)
        else:
            for s in [-1,1]:
                fire=attack and (s==1)==(title=='Attack')
                offsets['Battery'+('.L' if s>0 else '.R')]=(-s*.185*max(0,1-abs(.35-t)*7)*fire,0,0)
        return transforms,offsets,({'Cable':1-offsets['Cargo'][2]/.363} if work else {})
    return models,clips,animate,3.52 if land else 4.83,.909 if land else 1.36
