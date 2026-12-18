"""Barded warhorses with an articulated gait, reins and separate riders."""
from geometry import *

def steed(elite):
    coat=PEARL if elite else '51372e'
    muzzle=PALE if elite else '836049'
    mane='adaaa4' if elite else INK
    plate=GOLD if elite else STEEL
    beast=part("Courser","Mount")
    oval((0,0,1.215),(.417,.942,.465),coat,20,11,FABRIC)
    for y in [-.593,.608]:
        oval((0,y,1.209),(.389,.431,.47),coat,16,10,FABRIC)
    for s in [-1,1]:
        for front in [False,True]:
            x=s*.227
            y=-.638 if front else .693
            joint='Fore' if front else 'Hind'
            joint+='.L' if s>0 else '.R'
            knee=y+(.018 if front else .118)
            fetlock=y-.035
            bone(joint,(x,y,1.25),(x,knee,.598),'Mount')
            bone('Shin'+joint,(x,knee,.598),(x,fetlock,.188),joint)
            bone('Shoe'+joint,(x,fetlock,.188),(x,fetlock-.107,.069),'Shin'+joint)
            beast.bind(joint)
            oval((x,y,1.108),(.191,.258,.383),coat,14,9,FABRIC)
            sweep([(x,y,1.17),(x,y-(.06 if front else .143),.888),(x,knee,.604)],
                [.165,.134,.084],coat,11,FABRIC)
            beast.bind('Shin'+joint)
            oval((x,knee,.606),(.099,.117,.118),coat,10,6,FABRIC)
            sweep([(x,knee,.587),(x,knee,.515),(x,(knee+fetlock)/2,.41),(x,fetlock,.195)],
                [.103,.108,.083,.068],[GOLD,ROYAL,BLUE,PEARL],12)
            beast.bind('Shoe'+joint)
            loft((x,fetlock,0),[(.004,.117,.153,BLACK,-.048),(.043,.122,.162,IRON,-.045),
                (.124,.106,.121,UMBER,-.025),(.181,.081,.08,coat),(.226,.073,.07,coat)],12)
            ring(x,fetlock,.185,.09,GOLD,.038)
    beast.bind("Mount")
    oval((0,.224,1.532),(.458,.636,.197),BLUE,16,7,FABRIC)
    oval((0,.107,1.614),(.362,.448,.138),HIDE,16,7)
    for s in [-1,1]:
        for i in range(4):
            y=.895-i*.207
            block((s*(.355+i*.023),y,1.303),(.092,.246,.485),
                  [ROYAL,NAVY,ROYAL,BLUE][i],angle=(0,-s*16,0),mat=FABRIC)
            block((s*(.413+i*.023),y,1.079),(.093,.245,.046),GOLD)
            stud((s*(.45+i*.023),y,1.163),.029)
        sweep([(s*.355,-.425,1.531),(s*.391,-.791,1.402),(s*.317,-.908,1.233),(0,-1.025,1.206)],
            [.093,.083,.08,.064],ROYAL,10,flat=.58)
    disk((0,-1.07,1.209),.129,GOLD,thick=.072)
    jewel((0,-1.121,1.206),.075)
    bone('Neck',(0,-.527,1.399),(0,-.895,2.011),'Mount')
    bone('Muzzle',(0,-.895,2.011),(0,-1.48,1.71),'Neck')
    beast.bind('Neck')
    sweep([(0,-.575,1.308),(0,-.657,1.646),(0,-.765,1.855),(0,-.899,2.056)],
          [.323,.295,.243,.18],coat,16,FABRIC,flat=1.23)
    for j in range(7):
        y,z=-.266-.082*j,1.606+.087*j
        sweep([(0,y-.201,z),(0,y,z+.055),(0,y+.132,z-.046)],
              [.121,.078,.008],mane,9,FABRIC,flat=1.28)
    for j in range(4):
        oval((0,-.88-.058*j,1.52+.122*j),(.28-.012*j,.191,.166),plate,13,7)
    beast.bind('Muzzle')
    oval((0,-1.015,2.023),(.216,.298,.247),coat,16,9,FABRIC)
    sweep([(0,-1.042,2.033),(0,-1.231,1.94),(0,-1.415,1.759),(0,-1.521,1.718)],
          [.199,.176,.141,.117],[coat,coat,muzzle,muzzle],15,FABRIC,flat=1.19)
    for s in [-1,1]:
        fang((s*.137,-.943,2.147),(s*.161,-.921,2.297),(s*.219,-.936,2.419),.082,coat)
        oval((s*.182,-1.164,2.063),(.046,.067,.044),INK,10,6)
        stud((s*.221,-1.179,2.077),.013,EDGE)
        oval((s*.081,-1.611,1.762),(.033,.022,.044),BLACK,9,5)
        sweep([(s*.125,-1.528,1.813),(s*.197,-1.215,1.929),(s*.221,-1.048,2.04),
              (s*.15,-.937,2.174)],.033,HIDE,7)
        disk((s*.166,-1.396,1.766),.057,GOLD,(1,0,0))
        sweep([(s*.17,-1.391,1.768),(s*.329,-.932,1.584),(s*.456,-.428,1.701),
              (s*.434,.037,1.789)],.021,HIDE,6)
    sweep([(0,-.943,2.211),(0,-1.169,2.198),(0,-1.359,2.038),(0,-1.53,1.871)],
          [.139,.181,.112,.065],[GOLD,plate,plate,GOLD],12,flat=.462)
    jewel((0,-1.245,2.179),.067)
    if elite:
        fang((0,-1.151,2.203),(0,-1.297,2.416),(0,-1.503,2.727),.086,GOLD)
    bone('Tail',(0,.889,1.462),(0,1.237,.806),'Mount')
    beast.bind('Tail')
    for j in range(-2,3):
        sweep([(0,.894,1.471),(j*.049,1.144,1.34),(j*.064,1.223,.837),
               (j*.067,1.384,.546),(j*.08,1.359,.356+.053*abs(j))],
              [.078,.095,.073,.065,.007],mane,9,FABRIC)
    return beast

def ride(title,t,r,offset):
    p=t*tau/(.5 if title=='Walk' else 2.4)
    stride=float(title=='Walk')
    down=min(1,max(0,(t-.15)/.63)) if title=='Fall' else 0
    down=down*down*(3-2*down)
    rush=sin(pi*t/.75) if title in ('Attack','Thrust') else 0
    offset['Mount']=(.167*down,0,.048*stride*(cos(2*p)-1)-.619*down)
    r['Mount']=rot(2*stride*sin(p)-4*rush,-85*down)
    r['Neck']=rot((3+5*stride)*sin(p)-16*rush,-9*down)
    r['Muzzle']=rot(5*cos(p)+11*rush,0,12*down)
    r['Tail']=rot(11+21*stride+6*sin(p),13*cos(p))
    for s in [-1,1]:
        for front in [True,False]:
            key=('Fore' if front else 'Hind')+('.L' if s>0 else '.R')
            a=p+(pi if (s>0)==front else 0)
            flex=stride*max(0,-sin(a))
            r[key]=rot(stride*28*cos(a)-17*flex+down*(33-72*front),-s*5*down)
            r['Shin'+key]=rot(42*flex+14*down)
            r['Shoe'+key]=rot(18*flex-24*stride*cos(a))
