"""Author the Moon Gate upgrade in Blender, reusing the base rigs.
Run at the repository root, with output directory supplied after --.
Both versions remain reproducible and independently editable."""
from pathlib import Path
recipe=Path('studio/foundry/forge.py').read_text().split("for i,name in enumerate(['guard'")[0]
recipe=recipe.replace("torso();arms();face()","torso();arms();face();regalia()")
recipe=recipe.replace("if giant:maul(*p)","if giant:breaker(*p)")
recipe=recipe.replace("elif giant:maul(*p)","elif giant:breaker(*p)")
recipe=recipe.replace("(.155 if giant else .07)", "(.31 if giant else .17)")
recipe=recipe.replace("angle=.142-.116*stride-.123*load-1.231*hit","angle=.525-.116*stride-.126*load-1.6*hit")
recipe=recipe.replace('(-.32 if giant else .07)','(-.52 if giant else .07)')
recipe=recipe.replace("x*=.89 if giant else .86 if red else .786","x*=.93 if giant else .8 if red else .75")
recipe=recipe.replace("head_scale=.91 if giant else .82 if red else .77","head_scale=.96 if giant else .79 if red else .715")
recipe=recipe.replace('z+=.076*min(.9,z)','z+=.192*min(.9,z)')
recipe=recipe.replace("orb('clay',(0,.424,1.654),(.1,.082,.059))","orb('clay',(0,.424,1.654),(.096,.081,.056))")
recipe=recipe.replace("(.145,.074,.086)","(.106,.071,.096)").replace("(.041,.032,.059)","(.021,.026,.048)").replace("(.31 if giant else .17)","(.414 if giant else .29)")


# March with the planted foot; the mantle trails the torso by part of a step.
recipe=recipe.replace('bob=(.052*abs(cos(phase))','bob=(.045*cos(phase)**2')
recipe=recipe.replace('back=tr((0,0,bob))','back=tr((.042*stride,0,bob))')
recipe=recipe.replace("rot(-.37*abs(stride)-.19*load-1.3*breath,'X')","rot(-(.25+.12*cos(phase-.5) if walk else 0)-.19*load-.34*hit-1.3*breath,'X')@rot(.13*stride+.18*hit,'Z')")
recipe=recipe.replace('turn=-.403*a*stride','turn=-.48*a*stride')
recipe=recipe.replace("  setj('arm'+str(a),arm,f)","""  if recoil and heavy and a==1:arm=tr((-.19,.19,.21))@arm
  if worker and a==-1:arm=tr((.15*hit,.22*hit,.12*load))@arm
  setj('arm'+str(a),arm,f)""")
recipe=recipe.replace('   if caster:angle=', '   if worker:angle=.09-.15*stride+.64*load-1.45*hit\n   if caster:angle=')
recipe=recipe.replace("   curve('steel',[(xx,yy-.38","""   panel('silver',[(xx-.027,yy+.036,zz+.62),(xx-.027,yy+.281,zz+.75),(xx-.027,yy+.39,zz+.51),(xx-.027,yy+.06,zz+.49)],(.056,0,0))
   curve('steel',[(xx,yy-.38""")
exec(recipe)
palette.update(steel='556c80',iron='302c29',gun='474341',gold='efb559',blue='1645ac',navy='12264c',azure='33b8fe',magic='78eeff',moss='779444',pine='3f5528',red='ef351c',crim='841a12',copper='b7652d',clay='98644a',ink='0c171c',bone='edd4aa',wood='764025',glow='ffb023',flame='ff610a',silver='cedcee')
# Match the weathered timber, slate steel and old gold of the keeps.
palette.update(steel='708294',gun='525961',blue='245899',navy='172f52',gold='dca55b',
 red='c73824',crim='77211c',hide='825035',moss='809c52',bone='ead9b3',skin='d69c72')
def breaker(x,y,z):
 # Tall ironbound, two-faced war hammer with glowing fault lines and cheek spikes.
 rod('wood',(x,y,z-.56),(x,y,z+1.14),.069,.09)
 for j in range(9):
  h=z-.49+j*.15
  rod('iron' if j%3 else 'gold',(x,y,h),(x,y,h+.047),.092,.093)
 for a in [-1,1]:
  for j,(k,d,w,r1,r2) in enumerate([('iron',0,.23,.18,.22),('copper',.22,.07,.241,.259),('iron',.29,.135,.265,.279),('flame',.425,.028,.263,.273),('gun',.451,.047,.28,.282)]):
   rod(k,(x,y+d*a,z+.981),(x,y+(d+w)*a,z+.981),r1,r2,8)
  rod('gold',(x+.165*a,y,z+.981),(x+.225*a,y,z+.981),.162,.149,6)
  rod('flame',(x+.23*a,y,z+.981),(x+.252*a,y,z+.981),.092,.075,4)
  for side in [-1,1]:
   rod('ivory',(x+.12*side,y+.334*a,z+1.12),(x+.17*side,y+.376*a,z+1.383),.081,.001)
 rod('copper',(x,y,z+1.134),(x,y,z+1.246),.137,.099)
 rod('iron',(x,y,z+1.241),(x,y,z+1.407),.098,.001)
def regalia():
 group('head')
 if not red and (scout or caster or worker):
  orb('skin',(0,.334,1.623),(.037,.055,.044),8,5)
  for a in [-1,1]:
   orb('ivory',(a*.082,.321,1.67),(.042,.014,.02),8,5)
   orb('ink',(a*.079,.336,1.67),.014,7,4)
   rod('hide',(a*.135,.292,1.584),(a*.079,.34,1.474),.036,.014)
 if lord:
  band('gold',1.887,.314,.313,.06)
  for i in range(7):
   t=i*2*pi/7
   rod('gold',(.293*sin(t),.304*cos(t),1.893),(.364*sin(t),.37*cos(t),2.19 if i==0 else 2.067),.071,.006,6)
  jewel(0,.332,1.94,.066,'glow' if red else 'magic')
 if not red and heavy:
  for a in [-1,1]:
   for j in range(3):
    rod('silver',(a*.201,.219,1.48+j*.063),(a*.289,.091,1.54+j*.063),.015,.01)
 if red and not giant:
  for a in [-1,1]:orb('copper',(a*.355,.004,1.697),.041,7,4)
 # Directional cloth panels, extra mass at the crown and a readable silhouette at play zoom.
 group('armor')
 if worker:
  # Leather apron, brass fasteners, belt pouch and a strapped canvas roll.
  panel('hide',[(-.21,.305,1.32),(.21,.305,1.32),(.28,.31,.57),(0,.35,.49),(-.28,.31,.57)],(0,-.027,0))
  for a in [-1,1]:
   rod('wood',(a*.21,.32,1.25),(a*.25,.15,1.46),.039)
   orb('gold',(a*.17,.344,1.27),.032,7,4)
   rod('belt',(a*.35,-.32,1.29),(a*.35,-.32,1.06),.042)
  rod('cream',(-.39,-.345,1.22),(.39,-.345,1.22),.142,.142,10)
  for a in [-1,1]:
   rod('belt',(a*.19,-.345,1.22),(a*.245,-.345,1.22),.152,.152,10)
  orb('wood',(.31,.217,.757),(.129,.096,.148))
  orb('copper',(.32,.305,.78),.036)
  return
 # Clasps, tapered collar panels and inlaid guards move with the existing rig.
 for a in [-1,1]:
  trim='gold' if lord or not red else 'copper'
  rod(trim,(a*.29,.279,1.4),(0,.365,1.175),.024,.018,7)
  orb(trim,(a*.29,.291,1.393),.047,8,5)
  if not red and not caster and not scout:
   group('arm'+str(a))
   for j in range(3):
    orb('gold',(a*(.418+j*.083),.238-j*.025,1.416-j*.026),.031,7,4)
   group('armor')
 if lord or caster:
  jewel(0,.371,1.204,.083,'glow' if red else 'magic')
 if scout and not red:
  for j in range(3):
   rod('wood',(.24+j*.07,-.39,1.42),(.31+j*.078,-.419,1.91+.044*j),.018)
   rod('cream',(.289+j*.078,-.413,1.77+.044*j),(.31+j*.078,-.419,1.91+.044*j),.024,.047,4)
 if not red:
  if not scout and not caster:
   for a in [-1,1]:
    group('arm'+str(a))
    for i in range(3):
     u=(i-1)*.061
     curve('gold',[(a*.465,u,1.518,.016),(a*.585,u,1.5,.017),(a*.636,u,1.436,.012),(a*.688,u,1.398,.007)])
    if lord:
     for j in range(3):rod('gold',(a*.496,.113-.114*j,1.416),(a*(.75+j*.086),.108-.13*j,1.689+.132*j),.074,.003)
    group('head')
    for j in range(4):rod('gun',(a*(.058+.037*j),.352-.017*j,1.525),(a*(.064+.044*j),.381-.021*j,1.644),.01)
  group('mantle')
  for a in (-1,1):
   for j in range(3):
    d=j*.113+.05
    x1=(d+.043)*a;x2=(d+.168)*a
    tail=.12+.073*j
    panel(team if j!=1 else dark,[(x1,-.25,1.481),(x2,-.24,1.4),(x2*1.6,-.705,tail+.09),(x1*1.57,-.69,tail-.04)],(0,-.045,0))
    rod('gold',(x1*1.57,-.742,tail+.059),(x2*1.6,-.75,tail+.19),.014)
  if not scout and not caster:
   group('head')
   for i in [-1,1]:
    for j in range(3 if lord or rider else 2):
     rod('silver' if j%2 else 'gold',(.241*i,-.123,1.69+.073*j),((.506-.06*j)*i,-.335,1.969+j*.142),.061,.003,6)
   for i in range(6):
    d=.05*i
    panel('blue' if i%2 else 'navy',[(-.04,.099,2.06),(-.04,.022,2.237+d),(-.04,-.412,2.32+d*.877),(-.04,-.831,1.852+d),(-.04,-.315,2.027)],(.09,0,0))
  if rider:
   group('horse')
   for i in [-1,1]:
    for j in range(6):
     s=.61-.231*j
     panel(team if j%2 else 'navy',[(i*.37,s,.943),(i*.37,s-.253,.931),(i*.435,s-.16,.35+.041*j),(i*.423,s,.472+.047*j)],(.031*i,0,0))
     rod('gold',(i*.448,s,.867),(i*.446,s-.16,.388+.041*j),.016)
    rod('magic',(.185*i,1.213,1.519),(.242*i,1.199,1.526),.035)
    for j in range(3):rod('gold',(i*.111,1.05-.064*j,1.681),(i*.27,.881-.078*j,1.935-.027*j),.056,.002)
  group('armor')
  for i in [-1,1]:
   # Raised gold clasp and chain below the gorget.
   rod('gold',(0,.339,1.323),(i*.31,.245,1.398),.02)
   orb('azure',(i*.31,.246,1.398),.049,6,5)
 else:
  group('head')
  if giant:
   for a in [-1,1]:
    curve('ivory',[(.22*a,-.075,1.784,.102),(.419*a,-.142,1.829,.096),(.655*a,-.184,1.965,.058),(.696*a,-.188,2.194,.001)])
    rod('copper',(.371*a,-.133,1.822),(.459*a,-.159,1.867),.106,.107)
    rod('soil',(.09*a,.377,1.626),(.197*a,.34,1.577),.026)
   # Beard, with a jaw chain.
   for i in range(-4,5):
    x=.044*i
    rod('hide' if i%2 else 'belt',(x,.361,1.487),(x*1.27,.39,1.153+.049*abs(i)),.061,.013)
   orb('glow',(-.032,.562,1.837),.023)
   for side in [-1,1]:
    for j in range(4):rod('soil',(side*.104,.353,2.004-j*.021),(side*.21,.242,2.038-j*.021),.009)
    for j in range(3):rod('hide',(side*(.086+j*.044),.402,1.45),(side*(.063+j*.071),.423,.986+.046*j),.051,.004)
    rod('gold',(side*.18,.359,1.374),(side*.167,.385,1.423),.052,.058)
    rod('clay',(side*.12,.474,1.676),(side*.214,.404,1.748),.054,.06)
  else:
   for a in [-1,1]:
    rod('ivory',(a*.149,.381,1.46),(a*.264,.52,1.739),.06,.002,7)
    rod('pine',(a*.049,.346,1.733),(a*.217,.219,1.8),.042,.068)
   for i in range(5):
    rod('red' if i%2 else 'crim',(0,-i*.055,1.892),(.032,-.182-i*.114,2.281-i*.052),.11,.019)
  # Deep crimson layered kilt and shoulder leather.
  group('armor')
  for i in range(9):
   a=(i-4)*.412
   def pt(t,r,h):return (r*sin(t),-r*.81*cos(t),h)
   panel('crim' if i%2 else 'red',[pt(a-.203,.371,.909),pt(a+.203,.371,.909),pt(a+.18,.54,.416),pt(a,.556,.217+(i%3)*.055),pt(a-.168,.559,.437)],(0,-.019,0))
   rod('gold',pt(a,.371,.862),pt(a,.402,.827),.047,.044,6)
  for a in [-1,1]:
   group('arm'+str(a))
   x=a*(.513 if giant else .437)
   s=1.24 if giant else 1
   for i in range(7):
    t=(i-3)*.48
    e,f=cos(t),sin(t)
    rod('red' if i%2 else 'crim',(x+a*.235*s*e,.237*s*f,1.328),(x+a*.332*s*e,.331*s*f,1.141+.024*(i%2)),.079,.033,6)
   if giant or lord:
    for j in range(4):
     t=(j-1.5)*.79
     rod('bone',(x+a*.121*cos(t),.19*sin(t),1.413),(x+a*.406*cos(t),.331*sin(t),1.799+.054*j),.087,.001)
   if giant:
    # Hammered cheek plates over the wrists and closely wrapped fingers.
    for j in range(4):
     orb('soil',(x*1.26,.535,.918+j*.063),(.123,.062,.05),8,5)
     orb('clay',(x*1.271,.573,.941+j*.063),(.104,.061,.044),8,5)
    band('copper',.99,.191,.193,.061,.121,x*1.27)
    for j in range(4):
     rod('gun',(x*1.265,.219,.936+.05*j),(x*1.269,.449,1.041+.044*j),.065,.052)
  if lord:
   group('head')
   for a in [-1,1]:
    curve('bone',[(a*.172,.1,1.805,.108),(a*.423,-.009,2.059,.082),(a*.49,-.153,2.384,.005)])
   group('mantle')
   for j in range(9):
    x=(j-4)*.107
    panel('crim' if j%2 else 'red',[(x,-.253,1.417),(x+.139,-.255,1.419),((x+.124)*1.74,-.88,.247+.05*(j%3)),(x*1.92,-.88,.134+.06*(j%3))],(0,-.024,0))
  if lord or giant:
   group('armor')
   for i in range(17):
    t=(i-8)*.292
    rod(['hide','soil','ivory','wood'][i%4],(.393*sin(t),-.244*cos(t),1.422),(.511*sin(t),-.367*cos(t),1.254-.17*abs(cos(t))),.064,.006)
exec("for i,name in enumerate(['guard'"+Path('studio/foundry/forge.py').read_text().split("for i,name in enumerate(['guard'")[1].replace('IronPass.blend','Sentinels.blend'))

