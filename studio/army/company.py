"""Infantry, champions, mounted knights and their attached weapons."""
from geometry import *

def face(kind,red,mounted):
    dark,tint,high=side(red)
    giant=red and kind in ('cyclops','elite')
    mage=kind in ('cleric','shaman')
    skin=SKIN if not red else ('c88350' if giant else ('557662' if kind=='spear' else OLIVE))
    part=w.part
    part.bind('Helm')
    # Cheekbones taper into a pronounced, squared jaw.
    loft(O,[(1.563,.109,.104,UMBER),(1.616,.176,.156,skin,-.018),(1.693,.198,.19,skin,-.014),
        (1.778,.201,.186,skin),(1.885,.184,.172,skin),(1.938,.126,.119,skin),(1.962,.034,.045,skin)],16,FABRIC)
    if mounted:
        # Sallet, winged ear guards and the flowing tournament crest.
        base=GOLD if kind=='elite' else STEEL
        trim=BRIGHT if kind=='elite' else GOLD
        loft(O,[(1.575,.153,.151,IRON),(1.622,.21,.215,base),(1.71,.22,.245,base),
              (1.76,.207,.249,IRON),(1.773,.214,.255,BLACK),(1.82,.219,.247,GAP),
              (1.827,.235,.256,trim),(1.88,.216,.228,base),(1.965,.163,.163,base),
              (2.007,.064,.072,trim)],22,warp=lambda p,a,i:(p+V((0,-.065*max(0,cos(a))**9,-.045*max(0,cos(a))**4)),1))
        for s in [-1,1]:
            for j in range(3):
                x=s*(.035+j*.04)
                y=-.304+j*.025
                rod((x,y,1.633+j*.009),(x,y-.003,1.698+j*.008),.009,IRON,6)
                if kind=='elite':
                    fang((s*.186,.006,1.714+j*.056),(s*.274,.057,1.755+j*.093),
                         (s*(.31+.022*j),.164,1.865+.11*j),.052,BRIGHT)
            stud((s*.214,-.02,1.802),.041,trim)
        sweep([(0,-.309,1.786),(0,-.251,1.897),(0,-.157,1.977),(0,0,2.01)],.016,trim,7,axis=(1,0,0))
        ring(0,.021,1.983,.067,trim,.077)
        part.bind('Crest')
        for i in range(-3,4):
            a=i/3
            color=[PEARL,EDGE,BONE][i%3] if kind=='elite' else [BLUE,SILK,ROYAL][i%3]
            sweep([(0,.02,2.03),(.03*a,.09,2.168),(.065*a,.21,2.203-.023*a*a),
                   (.073*a,.294,2.198-.04*a*a),(.096*a,.428,2.08-.03*a*a),
                   (.12*a,.59,2.077-.045*a*a),(.133*a,.69,2.119-.12*a*a)],
                  [.017,.045,.052,.051,.055,.036,.001],color,7,FABRIC,flat=.68)
        return
    if red and kind=='hero':
        for j in range(-4,5):
            f=j/4
            sweep([(f*.158,.075,1.859),(f*.237,.145,2.105),(f*.345,.238,2.391-.215*abs(f))],
                  [.046,.071,.001],[BRASS,RED,AMBER if j%2==0 else FIRE],9,FABRIC,flat=.54)
        for s in [-1,1]:
            fang((s*.142,-.026,1.91),(s*.254,-.068,2.095),(s*.221,-.087,2.289),.071,GOLD)
    if red:
        for s in [-1,1]:
            fang((s*.147,.025,1.728),(s*.248,.061,1.777),(s*.337,.09,1.848),.081,skin)
        oval((0,-.112,1.62),(.208,.143,.10),skin,14,6,FABRIC)
        oval((0,-.21,1.661),(.139,.054,.032),UMBER,10,4,FABRIC)
        for s in [-1,1]:
            fang((s*.103,-.215,1.596),(s*.118,-.269,1.675),(s*.097,-.266,1.75),.029)
            stud((s*.096,-.249,1.59),.018,GOLD)
    for i in ([0] if giant else [-1,1]):
        r=.063 if giant else .036
        x=.083*i
        oval((x,-.182,1.794),(r*1.53,r*.58,r*.88),UMBER,12,5,FABRIC)
        oval((x,-.199,1.791),(r*1.11,r*.56,r*.62),BONE,10,5,FABRIC)
        jewel((x,-.213 if not giant else -.228,1.787),r*.53,FIRE if red else '365364')
        stud((x-.007,-.23 if not giant else -.254,1.794),.007,EDGE)
    for s in [-1,1]:
        sweep([(0,-.207,1.823),(s*.102,-.188,1.852),(s*.174,-.125,1.841)],
              [.021,.038,.006],skin if red else UMBER,8,FABRIC)
    oval((0,-.204,1.728),(.078 if red else .045,.054,.048),skin,9,5,FABRIC)
    for s in [-1,1]:
        if red:
            oval((s*.041,-.25,1.718),(.017,.01,.01),UMBER,7,4)
        if red and not giant:
            rod((s*.143,-.159,1.707),(s*.109,-.174,1.765),.014,RED,6)
    if not red:
        hair='ba752e' if kind=='hero' else ('c3b6aa' if mage else '643d28')
        for j in range(-3,4):
            x=j*.041
            sweep([(x,-.152,1.688),(x,-.198,1.599),(x*.8,-.187,(1.321 if mage else 1.479)+.038*abs(j))],
                [.043,.045,.002],[UMBER,hair,SEAM],7,FABRIC)
        for s in [-1,1]:
            sweep([(0,-.231,1.69),(s*.061,-.218,1.669),(s*.124,-.199,1.635)],
                  [.014,.026,.006],hair,7,FABRIC)
            oval((s*.171,0,1.78),(.033,.119,.144),hair,10,5,FABRIC)
        oval((0,.043,1.878),(.201,.159,.112),hair,13,6,FABRIC)
    if kind=='worker' and not red:
        band(O,1.831,.377,.362,.046,'aa692d','fac063',25,FABRIC)
        loft(O,[(1.858,.235,.22,OAK),(1.948,.199,.191,'d9a557'),(2.021,.131,.138,'f3c477')],18,FABRIC)
        band(O,1.891,.224,.21,.038,BLUE,GOLD,18,FABRIC)
    elif kind=='hero' and not red:
        band(O,1.847,.215,.204,.075,GOLD,BRIGHT,16)
        for i in range(9):
            a=tau*i/9
            fang((.202*sin(a),-.191*cos(a),1.904),(.21*sin(a),-.193*cos(a),1.983),
                (.226*sin(a),-.204*cos(a),2.043+.046*(i==0)),.052,BRIGHT)
        jewel((0,-.217,1.924),.047,GEM)
    elif kind in ('ranger','cleric'):
        hood=PEARL if mage else '294551'
        # Open-front hood. Each arch is trimmed and quilted around the face.
        arcs=[]
        for i in range(7):
            row=[]
            for j in range(19):
                a=(j/18-.5)*pi*1.21
                y=-.222+.092*i
                row.append(part.point(((.251-.004*i)*sin(a),y,1.721+(.325-.009*i)*cos(a)-.006*i*i),
                    GOLD if i==0 else hood,1-.084*i))
            arcs.append(row)
        for r,q in zip(arcs,arcs[1:]):
            for j in range(18):
                part.face([r[j],r[j+1],q[j+1],q[j]],True,FABRIC)
        oval((0,.11,1.77),(.234,.225,.252),hood,16,8,FABRIC)
        for s in [-1,1]:
            sweep([(s*.225,-.198,1.753),(s*.215,-.21,1.6),(s*.301,-.114,1.47)],
                  [.024,.055,.092],hood,8,FABRIC)
        if not mage:
            oval((0,-.14,1.634),(.186,.139,.104),NAVY,12,5,FABRIC)
        else:
            jewel((0,-.24,2.012),.034,GEM)
    elif kind=='shaman' or (kind=='elite' and red):
        # Bone mask or the Thunder Eye great helm.
        mask=BONE if mage else WINE
        loft(O,[(1.712,.194,.224,BRASS),(1.782,.213,.218,mask),(1.874,.243,.245,mask),
                (1.984,.189,.189,mask),(2.03,.054,.078,STEEL)],16)
        for s in [-1,1]:
            oval((s*.09,-.213,1.817),(.063,.039,.03),GAP,8,4,rotation=rot(0,-s*23))
            jewel((s*.088,-.249,1.82),.018,FIRE if mage else AQUA)
            fang((s*.162,0,1.876),(s*.335,.035,2.04),(s*.311,-.041,2.223),.096)
            fang((s*.157,-.12,1.79),(s*.187,-.223,1.706),(s*.167,-.268,1.568),.066,mask)
        if not mage:
            jewel((0,-.241,1.862),.053,AQUA)
    elif red and not giant:
        band(O,1.848,.213,.216,.054,WINE,RED,16,FABRIC)
        if kind=='worker':
            loft(O,[(1.862,.208,.215,RED),(1.977,.134,.137,RED),(2,.015,.023,FIRE)],15,FABRIC)
            for i in [-1,1]:
                sweep([(0,.17,1.86),(i*.056,.283,1.816),(i*.11,.392,1.636)], [.056,.057,.009],RED,7,FABRIC,flat=.3)
        else:
            for i in range(9):
                f=i/8
                sweep([(0,-.135+.305*f,1.89-.036*f),(.023*sin(i),-.092+.351*f,2.09-.111*f),
                    (.036*sin(i),.052+.365*f,2.204-.294*f)],[.062,.054,.002],
                    [WINE,RED,FIRE] if kind=='spear' else [GAP,UMBER,RUST],7,FABRIC)
            if kind=='hero':
                for s in [-1,1]:
                    fang((s*.148,.03,1.863),(s*.329,-.031,1.904),(s*.428,-.186,2.032),.084)

def harness(kind,red,mounted):
    giant=red and kind in ('cyclops','elite')
    light=kind in ('ranger','worker','spear')
    hero=kind=='hero'
    mage=kind in ('cleric','shaman')
    rich=not red and kind in ('elite','hero')
    plate=BRASS if rich else (IRON if red else STEEL)
    glint=BRIGHT if rich else (RUST if red else PALE)
    dark,tint,high=side(red)
    skin=('c88350' if giant else ('557662' if kind=='spear' else OLIVE)) if red else SKIN
    simple=kind in ('worker','spear','cyclops')
    robe=PEARL if kind=='cleric' else (WINE if mage else tint)
    chest=skin if simple and red else (robe if mage else (HIDE if light else plate))
    piece=part("Regalia","Spine")
    loft(O,[(.914,.282,.212,BLACK),(1.086,.256,.187,chest),(1.18,.29,.225,chest),
        (1.338,.31,.214,chest)],18,FABRIC if light or mage or simple else METAL)
    piece.bind('Chest')
    loft(O,[(1.21,.286,.209,chest),(1.262,.33,.233,chest),
          (1.421,.379,.248,chest),(1.492,.378,.22,chest),(1.563,.285,.192,chest),
          (1.595,.173,.155,skin)],20,FABRIC if light or mage or simple else METAL)
    if simple and red:
        for s in [-1,1]:
            oval((s*.175,-.14,1.39),(.19,.126,.126),skin,10,6,FABRIC)
        if giant:
            piece.bind('Spine')
            oval((0,-.051,1.179),(.343,.27,.313),skin,15,8,FABRIC)
            piece.bind('Chest')
    if light or red:
        for s in ([1,-1] if hero or mage else [1]):
            pts=[(s*.262,.168,1.44),(s*.255,.116,1.562),(s*.247,-.091,1.567),
               (s*.186,-.228,1.46),(0,-.275,1.337),(-s*.196,-.176,1.185),(-s*.246,-.083,1.051)]
            sweep(pts,.059,[UMBER,HIDE,SEAM,HIDE,HIDE,UMBER,UMBER],8,FABRIC,axis=(0,1,0),flat=.38)
            for pt in pts[2:5]: stud(pt,.027,GOLD)
    if not (simple or light):
        for s in [-1,1]:
            sweep([(0,-.235,1.228),(.146*s,-.214,1.295),(.335*s,-.12,1.423)],.011,GOLD)
        oval((0,-.217,1.449),(.099,.058,.10),GOLD,9,5)
        jewel((0,-.27,1.448),.062,FIRE if red else GEM)
        if not red:
            for s in [-1,1]:
                for i in range(3):
                    fang((s*.055,-.247,1.411+i*.017),(s*.129,-.235,1.422+i*.033),
                      (s*(.18+.046*i),-.206+.026*i,1.453+.048*i),.025,BRIGHT)
    band(O,1.532,.227,.212,.061,dark,tint,18,FABRIC)
    if mage or light or hero or (mounted and rich):
        bone('Mantle',(0,.185,1.533),(0,.323,.938),'Chest')
        piece.bind('Mantle')
        # Velvet gores with brocade trim and a scalloped hem.
        layers=[]
        for j,z in enumerate([1.54,1.43,1.15,.84,.53,.49]):
            if (mounted or light) and j>=4: break
            line=[]
            for i in range(21):
                f=i/10-1
                line.append(piece.point(((.33+j*.033)*f,.212+.079*j+.042*cos(4*pi*f)-.108*f*f,
                   z+.07*f*f),GOLD if i in (0,20) or j==(3 if mounted or light else 5) else robe,.84+.24*cos(4*pi*f)))
            layers.append(line)
        for row,nxt in zip(layers,layers[1:]):
            for i in range(20):piece.face([row[i],row[i+1],nxt[i+1],nxt[i]],True,FABRIC)
    piece.bind('Pelvis')
    if not mounted:
        def fold(p,t,i):
            p.y*=1+.045*cos(12*t)
            p.x*=1+.041*cos(12*t)
            p.z+=.022*cos(8*t)*(1-i/3)
            return p,.86+.17*cos(12*t)
        z=.51 if mage else .756
        loft(O,[(z,.393,.312,GOLD if not simple else SEAM),(z+.028,.386,.306,robe),
             (.92,.322,.265,dark if red else robe),(1.061,.285,.202,dark)],36,FABRIC,fold)
        piece.bind('Tabard')
        end=.433 if mage else .666
        cloth([(-.131,-.354,end),(.131,-.354,end),(.095,-.238,1.036),(-.095,-.238,1.036)],
              tint if not simple else HIDE,GOLD if not red else SEAM)
    piece.bind('Pelvis')
    band((0,-.036 if giant else 0,0),.984,.338 if giant else .31,.282 if giant else .23,.109,UMBER,SEAM,20,FABRIC)
    buckle=-.311 if giant else -.237
    block((0,buckle,1.042),(.177,.054,.114),GOLD,BRIGHT)
    block((0,buckle-.035,1.042),(.126,.025,.068),HIDE)
    stud((0,buckle-.059,1.04),.03)
    for s,side_name in [(-1,'R'),(1,'L')]:
        suffix='.'+side_name
        piece.bind('Pelvis')
        if not mounted:
            x=.31*s
            oval((x,.033,.937),(.076,.12,.125),HIDE,10,5,FABRIC)
            ring(x,.033,.958,.107,SEAM,.033)
        x=s*.397
        c=(x,0,0)
        piece.bind('Upper'+suffix)
        muscle=skin if red else (PEARL if light else (robe if mage else MAIL))
        oval((x,0,1.322),(.141,.143,.231),muscle,12,7,FABRIC)
        band(c,1.173,.129,.13,.056,HIDE,BRASS,12)
        piece.bind('Pauldron'+suffix)
        if not simple or (red and s<0 and kind!='worker'):
            r=.223 if hero or giant else (.154 if light else .193)
            shell=HIDE if light else (WINE if red else plate)
            loft(c,[(1.354,r*.84,r*.92,IRON),(1.375,r,r*1.04,GOLD),(1.403,r,r*1.05,shell),
                    (1.51,r*.96,r,shell),(1.591,r*.7,r*.8,glint if not light else SEAM),
                    (1.631,r*.27,r*.32,shell)],15)
            for t in range(6):
                a=t*.55
                stud((x+s*r*.984*sin(a),-r*1.044*cos(a),1.429),.014)
            if red and not light:
                for j in range(-1,2):
                    fang((x+s*.064,j*.104,1.55),(x+s*.158,j*.143,1.653),(x+s*.222,j*.196,1.773),.057,BONE if mage else STEEL)
            if rich:
                oval((x,-.173,1.496),(.086,.061,.09),GOLD,9,6)
                jewel((x,-.233,1.50),.045,GEM)
        piece.bind('Arm'+suffix)
        oval((x,0,1.127),(.112,.115,.121),muscle if simple else IRON,11,6,FABRIC)
        loft(c,[(.878,.095,.091,UMBER),(.922,.103,.111,HIDE if simple or light else plate),
               (1.062,.129,.122,HIDE if simple or light else plate),(1.107,.114,.107,HIDE)],12)
        for z,r in [(.879,.106),(1.035,.133)]:
            ring(x,0,z,r,BRASS if light else GOLD,.034)
        piece.bind('Hand'+suffix)
        glove=skin if red or kind=='worker' else (plate if not light and not mage else HIDE)
        oval((x,0,.799),(.092,.10,.108),glove,12,5,FABRIC)
        for j in range(4):
            oval((x+s*.032,-.032,.742+j*.037),(.068,.084,.024),glove,8,4)
        oval((x-s*.047,-.061,.811),(.053,.058,.047),glove,9,4)
        x=s*.192
        c=(x,0,0)
        piece.bind('Thigh'+suffix)
        loft(c,[(.531,.114,.111,UMBER),(.681,.141,.146,skin if giant else IRON),
              (.864,.154,.148,skin if giant else HIDE),(.975,.135,.126,BLACK)],12,FABRIC)
        piece.bind('Shin'+suffix)
        boot=skin if giant or kind=='spear' else (plate if hero or mounted else HIDE)
        loft(c,[(.12,.098,.11,boot),(.23,.106,.113,boot),(.413,.133,.131,boot),
                (.55,.107,.113,boot)],12)
        band(c,.414,.144,.142,.053,UMBER,SEAM,12)
        band(c,.194,.112,.118,.03,BRASS,GOLD,12)
        oval((x,-.065,.536),(.127,.104,.122),boot if simple or light else glint,10,6)
        if hero or mounted:
            sweep([(x,-.123,.213),(x,-.144,.403),(x,-.174,.543)],.012,GOLD,6,axis=(1,0,0))
        piece.bind('Foot'+suffix)
        loft(c,[(.008,.119,.197,UMBER,-.075),(.045,.13,.217,boot,-.075),(.102,.125,.19,boot,-.068),
                (.137,.104,.12,boot,-.023),(.177,.101,.107,boot)],14)
        if giant or kind=='spear':
            for j in [-1,0,1]:
                oval((x+j*.071,-.235,.064),(.047,.079,.053),skin,9,5,FABRIC)
                stud((x+j*.071,-.302,.066),.022,BONE)
        else:
            for j in range(2):
                oval((x,-.106-.071*j,.11-.023*j),(.127,.078,.054),boot if not rich else GOLD,11,5)
    face(kind,red,mounted)
    return piece

def longbow():
    x,z=-.397,.79
    bow=part('Yew longbow','Shield')
    bone('Draw',(x,.154,z),(x,.455,z),'Shield')
    bone('Arrow',(x,.154,z),(x,-.23,z),'Draw')
    for s in [-1,1]:
        tip=(x,.154,z+s*.735)
        sweep([(x,0,z),(x,-.012,z+s*.204),(x,.063,z+s*.466),
               (x,.18,z+s*.632),tip],[.035,.044,.036,.022,.011],
               [HIDE,GOLD,OAK,BRASS,BRIGHT],9,axis=(1,0,0),flat=.64)
        for a in range(2):
            ring(x,.002+a*.024,z+s*(.226+a*.075),.044,GOLD,.026)
        for end in [tip,(x,.154,z)]:
            bow.bind('Shield' if end==tip else 'Draw')
            dz=.0032
            row=[bow.point((x+i*dz,end[1]+j*dz,end[2]),PEARL) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
            if end==tip: start=row
            else: join_rings([start,row],FABRIC)
        bow.bind('Shield')
    bow.bind('Arrow')
    rod((x,.164,z),(x,-.932,z),.012,PINE)
    edge((x,-.92,z),(x,-1.062,z),.037)
    for s in (-1,1):
        rod((x,.069,z+s*.013),(x,.152,z+s*.024),.016,SILK,tip=.025)
    bow.bind('Chest')
    sweep([(-.18,.21,1.007),(.202,.26,1.65),(.218,.26,1.681)],[.078,.108,.117],[UMBER,HIDE,GOLD],12)
    for s in [-1,0,1]:
        a=V((.21+.054*s,.26,1.65-.042*s))
        rod(a,a+V((.127,0,.212)),.012,PINE)
        rod(a+V((.064,0,.106)),a+V((.124,0,.207)),.017,PEARL if s else BLUE,tip=.035)
    return bow

def equipment(kind,red,mounted):
    if kind=='ranger': return longbow()
    x,z=.397,.79
    obj=part('Armament','Sword')
    pole=kind in ('spear','cleric','shaman')
    sword=kind=='hero' and not red
    reach=1.11 if pole or mounted else (.76 if not sword else .26)
    butt=.68 if pole else .222
    def shaft(a,b,r,c,n=10,end=None):
        rod((x,-a,z),(x,-b,z),r,c,n,tip=end)
    def collar(d,r=.052,c=GOLD):
        shaft(d-.022,d+.022,r,c)
    shaft(-butt,reach,.032,WOOD if not sword else NAVY)
    for d in (-butt,.136,-.153,reach-.158,reach-.086): collar(d)
    oval((x,butt,z),(.056,.072,.056),BRASS,10,5)
    if kind=='spear':
        sweep([(x,-1.064,z),(x,-1.193,z),(x,-1.468,z)],[.038,.089,.002],[BRASS,PALE,EDGE],6,flat=.36,smooth=False)
        for i in range(2):
            sweep([(x,-1,z),(x+.04,-.93,z+.083),(x+.06+i*.092,-.82,z+.155)],
                  [.021,.044,.004],RED if i else BONE,6,flat=.45)
    elif kind in ('cleric','shaman'):
        bone('Focus',(x,-1.215,z),(x,-1.414,z),'Sword')
        shaft(.94,1.075,.048,GOLD,10,.099)
        for s in (-1,1):
            fang((x,-1.03,z),(x+s*.176,-1.18,z),(x+s*.136,-1.415,z),.063,BONE if red else GOLD)
        if not red:
            for i in range(8):
                a=tau*i/8
                edge((x+.128*cos(a),-1.23+.128*sin(a),z),(x+.245*cos(a),-1.23+.245*sin(a),z),.029,GOLD)
        obj.bind('Focus')
        oval((x,-1.23,z),(.101,.154,.091),AMBER if red else AQUA,8,6)
        if red: fang((x,-1.26,z),(x+.056,-1.396,z),(x,-1.565,z),.072,FIRE)
    elif mounted and kind=='rider':
        shaft(.142,.288,.194,GOLD,14,.065)
        shaft(.24,1.472,.08,ROYAL,12,.022)
        for j in range(5): collar(.319+j*.20,.077-.008*j,BRIGHT)
        edge((x,-1.382,z),(x,-1.813,z),.063)
        cloth([(x,-1.368,z),(x,-1.238,z+.164),(x,-1.205,z+.097),(x,-.977,z+.174),(x,-1.25,z)],ROYAL)
    elif sword:
        for s in (-1,1):
            fang((x,-.2,z),(x+s*.163,-.212,z),(x+s*.27,-.30,z),.064,GOLD)
        sweep([(x,-.182,z),(x,-.332,z),(x,-1.204,z),(x,-1.454,z)],
              [.085,.123,.074,.001],[GOLD,EDGE,PALE,EDGE],4,flat=.425,smooth=False)
        for s in (-1,1):
            jewel((x,-.215,z+s*.06),.048,GEM)
            rod((x,-.273,z+s*.047),(x,-1.035,z+s*.034),.013,GOLD,6,tip=.002)
    elif kind=='worker' and not red:
        sweep([(x, -.81,z-.317),(x,-.718,z-.159),(x,-.697,z),
               (x,-.74,z+.185),(x,-.811,z+.29)],[.002,.054,.076,.044,.011],
              [EDGE,STEEL,IRON,PALE,EDGE],8,axis=(1,0,0))
    elif kind in ('worker','raider'):
        for s in [1,-1] if kind=='raider' else [1]:
            sweep([(x,-.67,z),(x,-.69,z+s*.134),(x,-.628,z+s*.267),(x,-.598,z+s*.324)],
                  [.081,.093,.193,.206],[IRON,STEEL,IRON,EDGE],10,axis=(1,0,0),flat=.33,smooth=False)
        stud((x,-.787,z),.071,GOLD)
    elif kind=='elite':
        for s in (-1,1):
            block((x,-.952,z+s*.142),(.286,.336,.291),IRON if red else GOLD,BRASS)
            block((x,-.952,z+s*.281),(.31,.37,.066),GOLD if red else EDGE)
            disk((x+s*.144,-.952,z),.131,GOLD,(1,0,0))
            jewel((x+s*.163,-.952,z),.076,FIRE if red else GEM)
    else:
        # Iron-banded tree trunk or spiked chieftain's mace.
        shaft(.404,.967,.103,WOOD if kind=='cyclops' else IRON,10,.193)
        for i in range(3):
            d=.55+i*.185
            collar(d,.146+i*.032,BRASS if i%2 else IRON)
            for j in range(7):
                a=tau*j/7+.35*i
                edge((x+.111*cos(a),-d,z+.111*sin(a)),(x+.265*cos(a),-d-.062,z+.265*sin(a)),.056,PALE)
        collar(.969,.199,BRASS)
        shaft(.986,1.04,.171,IRON,10,.125)
        collar(1.033,.112,GOLD)
        if kind=='hero':
            jewel((x,-1.068,z),.106,FIRE)
            for i in range(5):
                a=tau*i/5
                edge((x+.146*cos(a),-.998,z+.146*sin(a)),(x+.161*cos(a),-1.208,z+.161*sin(a)),.046,GOLD)
        else:
            edge((x,-1.028,z),(x,-1.21,z),.088,STEEL)
    if mounted or kind=='hero':
        obj.bind('Shield')
        x=-x
        disk((x,-.114,z),.352,GOLD,thick=.076)
        disk((x,-.155,z),.311,RED if red else ROYAL,thick=.04)
        badge(x,-.191,z,.213,red)
        for i in range(12):
            a=tau*i/12
            stud((x+.322*sin(a),-.165,z+.322*cos(a)),.019)
    return obj


def construct(kind,red):
    giant=red and kind in ('elite','cyclops')
    mounted=not red and kind in ('elite','rider')
    caster=kind in ('cleric','shaman')
    archer=kind=='ranger'
    javelin=kind=='spear'
    if mounted:
        from cavalry import steed, ride
        bone('Mount',(0,0,1.1),(0,-.345,1.1))
    biped()
    parts=[harness(kind,red,mounted),equipment(kind,red,mounted)]
    if mounted or giant:
        def reshape(v):
            if mounted: return V(v)+V((0,.115,.816))
            return V((v[0]*1.235,v[1]*1.15,v[2]))
        for k,(a,b,parent) in skeleton.items():
            if k!='Mount':
                bone(k,reshape(a),reshape(b),'Mount' if k=='Pelvis' and mounted else parent)
        for obj in parts: obj.verts=list(map(reshape,obj.verts))
        if mounted: parts.append(steed(kind=='elite'))

    clips=tracks.copy()
    attack=[coil,cut,follow]
    second=[wind,thrust,thrust]
    stance_angle=-48 if (caster or mounted or javelin) else (-32 if giant or red else -11)
    if archer:
        draw=pose(body=(2,0,51),look=(-4,0,-51),guard=(-84,6,-94,-31),shield=(0,0,-51),
                  blade=(39,47,-117,-65),hips=(0,.03,-.095))
        loose={**draw,'blade':(58,51,-128,-58),'crest':(4,15)}
        attack=[draw,loose,{**loose,'guard':(-72,6,-90,-26)}]
        second=[{**p,'shield':(0,25,-51),'hips':(0,0,-.153)} for p in attack]
    elif caster:
        buildup={**coil,'sword':(-95,0,8),'blade':(-8,31,-119,25)}
        invoke={**cut,'sword':(-37,0,22),'guard':(-60,32,-103,8)}
        attack=[buildup,invoke,{**invoke,'sword':(-31,0,29)}]
        second=[{**wind,'sword':(-76,0,35)},{**invoke,'blade':(-95,7,-146,24),
                 'sword':(-91,0,24)},{**invoke,'sword':(-67,0,35)}]
    elif javelin:
        aim={**coil,'guard':(-73,22,-103,-20),'blade':(12,81,-174,17),'sword':(-14,0,-28)}
        release={**thrust,'sword':(-20,0,29)}
        attack=[aim,release,follow]
        second=[{**aim,'blade':(-21,74,-164,25)},release,follow]
    elif kind=='rider':
        attack=[{**wind,'sword':(-26,0,-6)}, {**thrust,'sword':(-4,0,38)}, {**cut,'sword':(-4,0,33)}]
        second=[{**coil,'sword':(-101,0,-17)},cut,follow]
    elif kind!='hero' or red:
        second=[{**wind,'blade':(-16,76,-84,51),'sword':(-48,79,57)},
                {**cut,'sword':(-27,78,29)}, {**follow,'sword':(-22,47,-16)}]
    rest={**ready,'sword':(stance_angle,0,19)}
    for name,sequence in [('Attack',attack),('Thrust',second)]:
        a,b,c=sequence
        clips[name]=(44 if giant else 30,[(0,rest),(.185,a),(.225,a),(.35,b),(.439,c),(.75,rest)])

    def animate(title,t,keys):
        acting=title in ('Attack','Thrust')
        if giant and acting:
            t=t*.7 if t<=.50 else .35+(t-.50)*2/3
        p=keys(t) if callable(keys) else sample(keys,t)
        if not acting and title!='Fall':
            p['sword']=(stance_angle+(p['sword'][0]-34)*.33,0,21)
        if archer and not acting:
            p['shield']=(0,-14,-32)
        if mounted:
            if title=='Fall': p=sample([(0,rest),(.2,recoil),(.88,{**collapse,'body':(42,12,-20)})],t)
            p['hips']=(0,0,-.025)
            p['left']=p['right']=O
            p['blade']=(p['blade'][0],max(38,p['blade'][1]),*p['blade'][2:])
            p['guard']=(-18,36,-88,-7)
            if acting:
                # Strike down the flank. The infantry crossover would take
                # the haft through the courser's ears and neck.
                lift,lean,turn=p['body']
                p['body']=(lift*.71,lean*.49,max(-3,turn))
                p['look']=(p['look'][0],0,-p['body'][2])
                p['blade']=(*p['blade'][:3],max(21,p['blade'][3]))
                pitch,roll,yaw=p['sword']
                p['sword']=(pitch,roll,max(17,min(24,yaw)))
        r=stance(p,mounted)
        offsets={'Pelvis':p['hips']}
        scales={}
        if 'Mantle' in skeleton:
            r['Mantle']=rot((18 if title=='Walk' else 7)+p['crest'][0]*.63+18*p['fold'],p['body'][1])
        released=acting and .35<=t<.615
        if javelin or archer: scales['Arrow' if archer else 'Sword']=.002 if released else 1
        if archer:
            pull=min(1,t/.185,max(0,(.35-t)/.025)) if acting else 0
            offsets['Draw']=(0,.784*pull,0)
            if pull>0:
                # Solve the drawing wrist to the nock in chest space. The elbow
                # pole keeps the string outside the cuirass and the hand high.
                upper=r['Upper.R']
                fore=upper@r['Arm.R']
                target=V((-.794,0,0))+upper@V((0,0,-.328))+fore@V((0,0,-.352))
                target+=fore@r['Shield']@V((0,.154+.784*pull,0))
                axis=target.normalized()
                d=min(.679,max(.025,target.length))
                u=(d*d+.328**2-.352**2)/(2*d)
                pole=V((.87,1,.37))
                elbow=u*axis+sqrt(max(0,.328**2-u*u))*(pole-axis*pole.dot(axis)).normalized()
                q=V((0,0,-1))
                mix=min(1,pull*2)
                a=r['Upper.L']
                b=a@r['Arm.L']
                a=a.to_quaternion().slerp(q.rotation_difference(elbow),mix).to_matrix()
                b=b.to_quaternion().slerp(q.rotation_difference(target-elbow),mix).to_matrix()
                r['Upper.L']=a
                r['Arm.L']=a.inverted()@b
        if caster:
            scales['Focus']=1+(.68*max(0,1-abs(t-.32)/.22) if acting else .058*sin(t*tau/.6))
        if mounted: ride(title,t,r,offsets)
        return r,offsets,scales
    return parts,clips,animate,4.37 if mounted else 3.31,1.58 if mounted else 1.08
