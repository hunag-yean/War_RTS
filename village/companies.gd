extends RefCounted
## Measured pivots and directional crops from dist/companyFrames.js
const WOLF=preload("res://art/wolfrider.png")
const WOLF_COL=[12,211,462,776,1053,1250]
const WOLF_ROW=[0,248,495,717,1006,1254]
static func wolf_region(row:int,col:int)->Rect2:
	return Rect2(WOLF_COL[col],WOLF_ROW[row],WOLF_COL[col+1]-WOLF_COL[col],WOLF_ROW[row+1]-WOLF_ROW[row])
const SHEETS=[null,
	preload("res://art/unit_ranger.webp"),
	preload("res://art/unit_spear.webp"),
	preload("res://art/unit_rider.webp"),
	preload("res://art/unit_engines.webp"),
	preload("res://art/unit_cleric.webp"),
	preload("res://art/unit_shaman.webp"),
	preload("res://art/unit_cyclops.webp"),
	preload("res://art/unit_chief.webp"),
]
const REGIONS=[[],
	[[[46, 20, 141, 206, 66], [269, 23, 144, 206, 65], [502, 20, 130, 209, 61], [739, 19, 112, 210, 52], [965, 18, 127, 210, 58]], [[43, 249, 150, 209, 70], [272, 250, 146, 208, 68], [490, 251, 142, 207, 73], [733, 247, 128, 210, 52], [965, 247, 127, 211, 58]], [[41, 476, 148, 204, 71], [274, 481, 144, 200, 65], [503, 480, 132, 199, 62], [731, 478, 127, 191, 55], [964, 478, 130, 204, 61]], [[43, 687, 148, 232, 65], [260, 688, 170, 232, 66], [495, 691, 158, 229, 55], [733, 687, 140, 233, 60], [966, 687, 134, 232, 65]], [[33, 921, 152, 222, 76], [239, 928, 188, 218, 77], [465, 927, 193, 213, 77], [701, 925, 183, 221, 76], [926, 927, 192, 219, 90]], [[35, 1200, 195, 138, 82], [234, 1205, 215, 135, 113], [458, 1212, 222, 124, 112], [691, 1210, 200, 127, 96], [924, 1211, 202, 136, 93]]],
	[[[25, 10, 171, 219, 81], [266, 9, 161, 220, 69], [499, 5, 138, 224, 51], [731, 6, 135, 223, 56], [947, 7, 162, 222, 76]], [[28, 237, 171, 225, 78], [269, 237, 165, 225, 72], [495, 236, 145, 219, 61], [728, 239, 135, 220, 58], [961, 235, 144, 227, 67]], [[23, 467, 175, 222, 78], [263, 468, 171, 221, 76], [493, 467, 145, 219, 63], [730, 468, 138, 219, 58], [956, 467, 160, 222, 75]], [[17, 695, 199, 235, 95], [252, 692, 204, 239, 86], [484, 690, 174, 243, 67], [714, 692, 155, 241, 64], [934, 691, 173, 242, 90]], [[19, 947, 193, 200, 82], [239, 950, 219, 198, 80], [460, 952, 223, 197, 75], [699, 950, 203, 199, 64], [931, 950, 198, 199, 72]], [[21, 1208, 192, 131, 88], [239, 1219, 194, 120, 111], [463, 1224, 214, 101, 119], [700, 1213, 206, 127, 84], [924, 1208, 204, 132, 99]]],
	[[[61, 14, 106, 217, 53], [263, 14, 152, 215, 77], [478, 16, 192, 211, 87], [720, 15, 145, 216, 69], [966, 14, 121, 217, 54]], [[62, 244, 103, 220, 51], [255, 245, 163, 217, 89], [458, 246, 214, 204, 111], [714, 245, 154, 211, 72], [971, 243, 125, 210, 51]], [[60, 472, 109, 209, 54], [250, 475, 168, 196, 90], [464, 472, 199, 200, 101], [714, 473, 157, 198, 76], [969, 472, 119, 205, 52]], [[56, 681, 115, 255, 58], [254, 681, 157, 254, 76], [460, 681, 184, 255, 88], [712, 681, 163, 255, 77], [972, 681, 109, 255, 51]], [[41, 944, 152, 211, 70], [239, 947, 207, 202, 84], [461, 948, 223, 197, 89], [702, 948, 214, 201, 79], [958, 948, 158, 207, 60]], [[26, 1199, 169, 141, 88], [235, 1210, 201, 126, 106], [457, 1216, 216, 122, 114], [681, 1214, 216, 127, 103], [925, 1210, 200, 126, 91]]],
	[[[40, 19, 152, 189, 74], [247, 21, 187, 188, 94], [475, 27, 205, 175, 108], [722, 24, 185, 186, 91], [955, 26, 145, 183, 72]], [[41, 228, 149, 229, 73], [244, 231, 186, 225, 96], [475, 230, 196, 223, 104], [717, 233, 186, 225, 94], [957, 236, 146, 222, 72]], [[32, 505, 177, 160, 89], [233, 508, 209, 157, 110], [460, 522, 240, 139, 112], [719, 501, 195, 168, 93], [935, 513, 176, 155, 85]], [[30, 703, 168, 188, 83], [240, 707, 197, 185, 100], [466, 710, 226, 178, 115], [718, 710, 198, 183, 100], [944, 712, 168, 184, 84]], [[30, 911, 168, 233, 85], [240, 913, 199, 232, 103], [462, 912, 226, 232, 120], [712, 916, 203, 230, 104], [946, 915, 166, 231, 85]], [[28, 1200, 183, 151, 93], [236, 1199, 208, 149, 108], [454, 1214, 246, 131, 118], [712, 1199, 202, 154, 97], [938, 1199, 179, 149, 86]]],
	[[[38, 24, 164, 204, 79], [254, 24, 169, 205, 77], [492, 24, 140, 204, 60], [721, 24, 141, 201, 61], [956, 23, 140, 203, 64]], [[42, 250, 164, 205, 75], [250, 251, 178, 202, 86], [480, 249, 157, 204, 75], [714, 249, 145, 205, 62], [952, 248, 148, 207, 67]], [[39, 481, 163, 197, 81], [259, 481, 163, 197, 76], [497, 481, 133, 195, 63], [716, 481, 158, 199, 70], [950, 481, 147, 201, 69]], [[35, 686, 161, 241, 80], [252, 686, 163, 241, 80], [495, 686, 134, 241, 65], [717, 688, 139, 238, 67], [937, 688, 158, 236, 82]], [[25, 952, 186, 186, 80], [244, 955, 207, 183, 71], [465, 955, 219, 182, 67], [688, 955, 214, 180, 67], [926, 954, 203, 183, 76]], [[23, 1204, 206, 125, 98], [243, 1215, 215, 114, 97], [463, 1224, 201, 104, 104], [690, 1215, 201, 114, 94], [919, 1205, 214, 133, 101]]],
	[[[40, 14, 157, 205, 74], [262, 8, 158, 214, 71], [496, 7, 154, 215, 59], [729, 7, 142, 215, 55], [950, 9, 162, 210, 72]], [[36, 236, 163, 219, 76], [248, 235, 174, 222, 85], [484, 232, 172, 220, 73], [717, 235, 166, 220, 62], [950, 236, 159, 218, 69]], [[34, 469, 164, 215, 80], [254, 469, 177, 213, 73], [481, 463, 174, 213, 78], [715, 463, 167, 221, 68], [956, 470, 151, 215, 68]], [[22, 688, 175, 230, 94], [251, 688, 179, 230, 83], [502, 688, 120, 230, 56], [714, 691, 164, 218, 66], [944, 691, 161, 226, 83]], [[18, 947, 187, 186, 89], [234, 952, 213, 182, 81], [463, 945, 218, 190, 71], [696, 946, 207, 189, 69], [930, 954, 202, 181, 77]], [[14, 1200, 199, 142, 98], [232, 1206, 210, 143, 109], [462, 1213, 209, 128, 106], [694, 1205, 214, 132, 98], [927, 1205, 206, 140, 102]]],
	[[[24, 17, 198, 206, 92], [248, 18, 201, 205, 92], [486, 17, 178, 207, 70], [717, 17, 181, 206, 76], [930, 16, 199, 207, 93]], [[19, 242, 203, 214, 94], [243, 243, 207, 212, 99], [477, 243, 184, 212, 85], [717, 243, 182, 212, 76], [934, 239, 193, 217, 90]], [[20, 472, 202, 211, 95], [249, 472, 202, 210, 97], [477, 473, 184, 208, 85], [722, 471, 180, 208, 72], [938, 468, 188, 214, 92]], [[20, 686, 175, 243, 83], [255, 686, 157, 243, 69], [496, 686, 118, 243, 58], [720, 689, 153, 240, 69], [937, 687, 181, 242, 90]], [[15, 941, 198, 191, 94], [231, 952, 227, 166, 94], [461, 956, 233, 168, 84], [696, 954, 220, 177, 73], [925, 959, 215, 172, 79]], [[5, 1194, 220, 165, 111], [226, 1197, 228, 163, 130], [454, 1209, 225, 146, 123], [683, 1210, 222, 142, 125], [919, 1197, 218, 161, 117]]],
	[[[9, 11, 216, 209, 104], [235, 11, 215, 212, 102], [480, 12, 185, 213, 83], [711, 12, 184, 211, 83], [945, 11, 192, 210, 89]], [[11, 236, 210, 222, 102], [237, 235, 212, 223, 110], [479, 236, 184, 221, 87], [706, 236, 190, 222, 88], [940, 236, 191, 222, 93]], [[11, 468, 211, 212, 105], [237, 467, 214, 213, 103], [479, 471, 182, 199, 83], [708, 470, 188, 212, 87], [954, 467, 180, 214, 86]], [[24, 683, 177, 240, 87], [249, 682, 172, 242, 85], [481, 682, 148, 242, 73], [694, 682, 177, 242, 90], [937, 682, 168, 242, 83]], [[9, 931, 185, 214, 96], [214, 936, 233, 197, 107], [455, 941, 227, 182, 94], [685, 943, 228, 192, 96], [925, 944, 212, 192, 97]], [[10, 1189, 205, 158, 108], [231, 1196, 210, 151, 118], [445, 1200, 233, 147, 137], [681, 1200, 233, 149, 120], [917, 1197, 221, 153, 116]]],
]
const AIR:=11
const AIRSHIPS:=[preload("res://art/CrownAirship.svg"),preload("res://art/EmberAirship.svg")]

static func airship(surface,clan:bool,r:Rect2,tint:Color=Color.WHITE):
	surface.draw_texture_rect(AIRSHIPS[int(clan)],r,false,tint)

const BLUE=["盾衛","弓箭手","長槍兵","騎士","投石車","牧師","法師","聖騎士","皇家弩手","嗜血狂戰士","巨獸戰士","王冠飛艇"]
const RED=["狂戰士","獵手","獠牙矛兵","狼騎兵","破城戰車","薩滿","巫術師","聖騎士","皇家弩手","嗜血狂戰士","巨獸戰士","赤焰戰艇"]
const TIP=["前排重甲","遠距離掩護","對騎兵雙倍傷害","快速突擊後排","遠攻建築三倍傷害","自動治療友軍","範圍傷害","保護三格內友軍","破甲遠射","半血加速攻擊","震地攻城","飛越地形，空中射擊"]
const PRICE=[[80,10],[85,25],[70,25],[130,40],[160,95],[105,55],[145,70],[210,75],[135,65],[165,45],[245,110],[190, 105]]
const LIFE=[160,85,135,220,185,90,95,280,110,195,355,150]
const POWER=[24,18,22,30,35,9,28,34,34,36,52,21]
const REACH=[1,6,2,1,8,4,5,1,7,1,1,5]
const MINIMUM=[0,2,0,0,3,0,2,0,2,0,0,0]
const PROTECTION=["重甲","輕甲","鎖甲","重甲","機械","布甲","布甲","重甲","鎖甲","鎖甲","重甲","輕甲"]
const ATTACK=["斬擊","穿刺","穿刺","斬擊","攻城","魔法","魔法","斬擊","穿刺","斬擊","攻城","穿刺"]
const MIND=["防禦","進攻","固守"]
const AIM=["最近","殘血","遠程","建築"]
static func adjust(amount:int,role:int,foe:int)->int:
	var armor:String=PROTECTION[foe]
	var strike:String=ATTACK[role]
	if role==8 and armor=="重甲": return amount+14
	if strike=="穿刺" and role==1 and armor=="重甲": return roundi(amount*.72)
	if strike=="魔法" and armor=="重甲": return roundi(amount*1.3)
	if strike=="攻城" and armor!="機械": return roundi(amount*.75)
	if strike=="斬擊" and armor=="布甲": return roundi(amount*1.2)
	return amount
const RATE=[5,6,5,5,12,7,8,6,8,5,9,7]
const TIME=[8,8,7,11,15,10,12,15,11,12,18,14]
# Slots follow Industry.roles for the selected facility. Remap only at the UI boundary.
const TRAIN_KEYS:="TASDE"
const HEIGHT=[56,69,71,88,78,71,73,88,73]
static func sheet(role:int,red:bool)->int:
	if not red: return role
	return [0,2,8,7,4,5,6][role]
static func icon(v,role:int,red:bool,r:Rect2):
	if role==AIR:
		airship(v,red,Rect2(r.position+Vector2(0,r.size.y*.14),r.size*Vector2(1,.72)))
		return
	if role==0:
		v.faction_icon(red!=v.g.rules.clan,false,r)
		return
	if v.royal_style or role>=7:
		v.Ranks.portrait(v,red,role,r)
		return
	if red and role==3:
		v.draw_texture_rect_region(WOLF,r,wolf_region(0,1))
		return
	var k:=sheet(role,red)
	var c:Array=REGIONS[k][3 if red and k==4 else 0][1]
	v.draw_texture_rect_region(SHEETS[k],r,Rect2(c[0],c[1],c[2],c[3]),Color(1.1,.67,.49) if red and k==5 else Color.WHITE)
static func draw(v,p,pt:Vector2,tint:Color,fallen:=false):
	if p.variant==AIR:
		var t:float=v.g.tick*.2+v.elapsed
		var center:=pt-Vector2(0,34 if fallen else 78+3*sin(2.6*t+p.id))
		var airborne:bool=not fallen and v.gait.active(v)
		if airborne:
			var age:float=v.g.tick+v.elapsed/v.Sim.STEP-p.last_strike
			var push:=preload("res://joint_motion.gd").pulse(age-.13,.32,1.75)
			var brace:=preload("res://joint_motion.gd").pulse(age-4.9,1.7,2.1)
			var d:=Vector2(p.facing).normalized()
			var bank:=.031*sin(t*1.91+p.id)+d.x*(push*.083-brace*.038)
			var hit:Vector4=v.gait.reactions.response(v,p)
			bank+=hit.x*1.35+hit.z
			center+=Vector2(hit.w*1.9,hit.y*1.3)-d*(push*5.-brace*1.6)
			if age>=.15 and age<.86:
				v.gait.soft_glow(v.surface,pt-Vector2(0,70)+d*31.,1.-smoothstep(.15,.86,age),Color("ffc562"))
			v.gait.reactions.remember(p.id,v.g.tick,pt,[center-pt,bank])
			v.surface.draw_set_transform(v.display_origin+center*v.zoom,bank,Vector2.ONE*v.zoom)
			center=Vector2.ZERO
		var body:=Rect2(center-Vector2(50,32),Vector2(100,65))
		if p.facing.x<0: body.size.x*=-1
		airship(v.surface,p.red!=v.g.rules.clan,body,tint)
		if not fallen:
			var hub:=center+Vector2(34 if p.facing.x<0 else -34,17)
			var rotor:float=26*t+p.id
			var blade:=Vector2(4*cos(rotor),13*sin(rotor))
			v.surface.draw_line(hub-blade,hub+blade,Color("281d16"),5,true)
			v.surface.draw_line(hub-blade,hub+blade,Color("ffdf8d"),2.7,true)
			v.surface.draw_circle(hub,3,Color("9b552e"))
			v.surface.draw_line(center+Vector2(-11,31),center+Vector2(11,31),v.RED if p.red else v.MINT,2)
		if airborne: v.surface.draw_set_transform(v.display_origin,0,Vector2.ONE*v.zoom)
		return
	if p.variant>=7:
		if fallen: v.Ranks.fallen(v,p,pt,tint)
		else: v.Ranks.unit(v,p,pt,tint)
		return
	var clan:bool=p.red!=v.g.rules.clan
	var k:=sheet(p.variant,clan)
	var h:=posmod(roundi(Vector2(p.facing).angle()*4/PI),8)
	var phase:float=0.0 if fallen else v.g.tick+v.elapsed/.2-p.last_strike
	var moving:bool=not fallen and p.at!=p.prev
	var pose:=0
	if fallen: pose=5
	elif phase<2: pose=3 if phase<.7 else 4
	elif moving: pose=[1,0,2,0][v.g.tick%4]
	if clan and p.variant==3:
		var part:=wolf_region(2 if fallen else pose,[2,1,0,1,2,3,4,3][h])
		var dim:=part.size*.32
		var dst:=Rect2(pt-Vector2(dim.x*.5,dim.y),dim)
		if h in [3,4,5]: dst.size.x*=-1
		if fallen:
			dst.position.y+=dim.y*.54
			dst.size.y*=.46
		v.surface.draw_texture_rect_region(WOLF,dst,part,tint)
		return
	var base:=3 if k==4 and clan else 0
	if k==4: pose=base+(2 if fallen else int(pose==4))
	var c:Array=REGIONS[k][pose][[2,1,0,1,2,3,4,3][h]]
	var scale:=float(HEIGHT[k])/float(REGIONS[k][base][1][3])
	var size:=Vector2(c[2],c[3])*scale
	var pivot:float=c[4]*scale
	var flip:=h in [3,4,5]
	if not fallen and k==4 and p.deployed:
		v.surface.draw_arc(pt,20,0,TAU*clampf(1-(p.deployed-v.g.tick)/4.,0.,1.),22,v.GOLD,2)
	if moving and not fallen: pt.y-=2*absf(sin(v.elapsed*PI/.2))
	var r:=Rect2(pt-Vector2(size.x-pivot if flip else pivot,size.y),size)
	if flip: r.size.x*=-1
	if clan: tint*=Color(1.1,.67,.49) if k==5 else Color(1,.8,.75)
	elif k in [2,6]: tint*=Color(.77,.93,1.25)
	v.surface.draw_texture_rect_region(SHEETS[k],r,Rect2(c[0],c[1],c[2],c[3]),tint)
	if not fallen: v.surface.draw_line(pt+Vector2(-9,0),pt+Vector2(9,0),v.RED if p.red else Color("6abeff"),2)

static func label(g,b,role:int)->String:
	if b.kind==g.HALL: return "苦工" if g.rules.clan else "農民"
	return (RED if g.rules.clan else BLUE)[role]

static func duration(g,b,role:int)->int:
	return g.TIMES[g.WORKER] if b.kind==g.HALL else TIME[role]

static func hint(g,b,role:int)->String:
	var cost:Array=g.train_cost(b,role)
	var effect:String="採集與建造" if b.kind==g.HALL else TIP[role]
	var text:="%s　%s　%d 金 %d 木　%d 秒"%[label(g,b,role),effect,cost[0],cost[1],duration(g,b,role)]
	if b.kind!=g.HALL:
		text+="　生命 %d　基礎攻擊 %d　射程 %d"%[LIFE[role],POWER[role],REACH[role]]
	var missing:String=g.Industry.need(g,role)
	if missing: return text+"　需要"+missing
	if b.queue>=5: return text+"　佇列已滿"
	if g.pop()>=g.cap(): return text+"　人口已滿"
	if g.gold<cost[0] or g.wood<cost[1]: return text+"　資源不足"
	return text

static func portrait(v,b,role:int,r:Rect2):
	if b.kind==v.HALL: v.faction_icon(false,true,r)
	else: icon(v,role,v.g.rules.clan,r)

static func queue_strip(v,b,start:Vector2,size:int):
	for i in 5:
		var r:=Rect2(start+Vector2(i*(size+4),0),Vector2(size,size))
		v.draw_rect(r,Color("120f0c"))
		var used:bool=i<b.recruits.size()
		v.draw_rect(r,v.GOLD if i==0 and used else Color("796246"),false,1.5)
		if not used: continue
		var role:int=b.recruits[i]
		portrait(v,b,role,r.grow(-3))
		var tip:=label(v.g,b,role)+"　取消並退款"
		if i>1: tip+="　Shift 點擊提前一位"
		v.zones.append([r,"cancel_job_"+str(i)])
		if r.has_point(v.point):
			v.hover=tip
			v.draw_rect(r,v.CREAM,false,2)
		if i==0:
			var length:=duration(v.g,b,role)
			v.draw_rect(Rect2(r.position+Vector2(0,size-4),Vector2(size*minf(1,b.trained*.2/length),4)),v.MINT)
