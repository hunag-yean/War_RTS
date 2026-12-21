extends RefCounted
## Mixed cards filter the roster. A single troop type can cast together.
const S=preload("res://settlement.gd")
const PAGE_SIZE:=4
const TRAITS:=[
	["掩護","2 格內後排減傷 3"],
	["對空","可射擊飛行部隊"],
	["反騎","對騎兵和聖騎士傷害 ×2"],
	["突襲","攻擊弓兵、牧師及法師 +18"],
	["攻城","對建築傷害 ×3"],
	["治療","5 格內友軍恢復最多 26 生命"],
	["群傷","目標周圍 2 格傷害 13"],
	["庇護","攻擊時 3 格內友軍減傷 4"],
	["破甲","對重甲部隊攻擊 +14"],
	["嗜血","半血以下攻擊加速"],
	["震地","周圍傷害 14，攻城傷害 ×3"],
	["飛行","飛越地形，可對空攻擊"]
]
var page:=0
var roles:Array=[]
var leader:=0

func available(v)->bool:
	if not v.classic or v.builder_page or not v.selected: return false
	var p:S.Piece=v.g.forces.get(v.selected[0])
	return p!=null and p.kind==S.GUARD and not p.red and not p.banner

func reset():
	page=0
	leader=0
	roles.clear()

func next_page():
	if roles.size()>PAGE_SIZE: page=(page+1)%ceili(roles.size()/float(PAGE_SIZE))

static func role_skill(role:int,clan:bool)->Array:
	if clan:
		if role==0: return ["破門","對建築攻擊 +10"]
		if role==3: return ["夾擊","與友軍夾擊時攻擊 +12"]
	return TRAITS[role]

func draw(v,hud,p:S.Piece,types:Dictionary):
	# Share the roster grouping with the unit list. Workers have no combat skill.
	var order:=types.keys()
	order.erase(-1)
	if leader!=p.id or order!=roles:
		page=0
		roles=order
		leader=p.id
	if types.size()==1: single(v,hud,p)
	else: mixed(v,hud,types)
	var group=v.g.field_orders.skill_group(v.g,v.selected)
	if group:
		var has_second:bool=v.g.field_orders.can_use(v.g,p,1)
		power(v,hud,p,group,0,not has_second)
		if has_second: power(v,hud,p,group,1,false)
	var second:=["hold","defend"]
	if not v.g.conquered:
		second.append("assault")
		if v.marching(): second.append("follow")
	row(v,hud,p,0,group!=null,["move","attack","stop","patrol"])
	row(v,hud,p,1,group!=null,second)

func single(v,hud,p:S.Piece):
	var r:=Rect2(14,481,235,51)
	var clan:bool=v.g.rules.clan
	var spec:=role_skill(p.variant,clan)
	var automatic:=p.variant==5
	var tag:="自動" if automatic else "被動"
	var tint:=Color("83e4b8") if automatic else Color("a2c9ef")
	v.draw_rect(r,Color("172228"))
	hud.rim(v,r,Color("75878b"))
	var center:=r.position+Vector2(25,25)
	v.draw_circle(center,19,Color("0b171d"),true,-1,true)
	v.draw_arc(center,19,0,TAU,36,Color(tint,.48),1.5,true)
	role_icon(v,center,p.variant,clan)
	v.caption(r.position+Vector2(51,21),spec[0],16,hud.IVORY)
	v.draw_rect(Rect2(r.position+Vector2(91,6),Vector2(39,18)),Color(tint,.16))
	v.caption(r.position+Vector2(91,20),tag,12,tint,39)
	v.caption(r.position+Vector2(51,41),spec[1],13,Color("d8e3e4"))
	hud.zone(v,r,"info",spec[0]+"　"+tag+"　"+spec[1])

# A consistent pictogram for the trait in both the detail and roster views.
# The portraits directly above this strip already identify the units.
func role_icon(v,c:Vector2,role:int,clan:bool):
	var tint:=Color("ff9561") if clan else Color("88d8ff")
	var gold:=Color("ffcf78")
	match role:
		0:
			if clan:
				v.draw_rect(Rect2(c-Vector2(11,6),Vector2(22,16)),gold)
				for x in [-11,-2,7]: v.draw_rect(Rect2(c+Vector2(x,-10),Vector2(4,5)),gold)
				v.draw_polyline([c+Vector2(4,-7),c+Vector2(-2,1),c+Vector2(2,1),c+Vector2(-4,11)],Color("402315"),2,true)
			else:
				v.draw_arc(c+Vector2(0,1),12,PI,TAU,16,tint,2.5,true)
				for x in [-5,5]:
					v.draw_circle(c+Vector2(x,0),3,gold,true,-1,true)
					v.draw_arc(c+Vector2(x,10),4,PI,TAU,10,gold,3,true)
		7:
			emblem(v,c,0,gold)
		1,8:
			var d:=Vector2(.6,-.8)
			if role==1: v.draw_arc(c,9,0,TAU,24,tint.darkened(.4),2,true)
			else: v.draw_line(c+Vector2(-10,-2),c+Vector2(10,3),gold,4,true)
			v.draw_line(c-d*14,c+d*10,tint,3,true)
			v.draw_colored_polygon([c+d*15,c+d*5+d.orthogonal()*4,c+d*5-d.orthogonal()*4],tint)
		2,3:
			for side in [-1,1]:
				var d:=Vector2(side*.63,-.78)
				var offset:=Vector2(-side*9,0) if role==3 else Vector2.ZERO
				v.draw_line(c+offset-d*13,c+offset+d*9,gold,2.5,true)
				v.draw_colored_polygon([c+offset+d*15,c+offset+d*5+d.orthogonal()*3,c+offset+d*5-d.orthogonal()*3],tint)
		4:
			v.draw_arc(c+Vector2(-7,8),14,PI*1.48,TAU,16,gold,2.2,true)
			v.draw_circle(c+Vector2(-7,-5),6,tint,true,-1,true)
			v.draw_line(c+Vector2(-3,10),c+Vector2(13,10),gold,3,true)
		5:
			v.draw_rect(Rect2(c-Vector2(4,11),Vector2(8,22)),Color("83e4b8"))
			v.draw_rect(Rect2(c-Vector2(11,4),Vector2(22,8)),Color("83e4b8"))
		6:
			for i in 8:
				var d:=Vector2.from_angle(i*PI*.25)
				v.draw_line(c+d*6.,c+d*(13 if i%2==0 else 10),tint,2.5,true)
			v.draw_circle(c,4,Color.WHITE,true,-1,true)
		9:
			for i in [-1,0,1]:
				var tip:=c+Vector2(i*7,-11)
				v.draw_colored_polygon([tip,tip+Vector2(4,0),tip+Vector2(-6,22)],tint)
		10:
			for radius in [7,12]: v.draw_arc(c,radius,.2,PI-.2,16,gold,2,true)
			v.draw_line(c+Vector2(0,-11),c,tint,5,true)
		11:
			for i in 3:
				var tip:=c+Vector2(13-i*3,-10+i*6)
				v.draw_line(c+Vector2(-10+i*2,1+i*5),tip,gold,3,true)

func mixed(v,hud,types:Dictionary):
	var clan:bool=v.g.rules.clan
	var more:=roles.size()>PAGE_SIZE
	var start:=page*PAGE_SIZE
	var n:=mini(PAGE_SIZE,roles.size()-start)
	var pitch:=float(208 if more else 240)/n
	for i in n:
		var role:int=roles[start+i]
		var spec:=role_skill(role,clan)
		var r:=Rect2(14+roundi(i*pitch),481,roundi((i+1)*pitch)-roundi(i*pitch)-5,51)
		var hot:=r.has_point(v.point)
		v.draw_rect(r,Color("51422c") if hot else Color("192830"))
		hud.rim(v,r,hud.BRASS if hot else Color("778d95"))
		role_icon(v,Vector2(r.get_center().x,497),role,clan)
		v.caption(r.position+Vector2(0,46),spec[0],13,hud.IVORY,r.size.x)
		var name:String=(S.Corps.RED if clan else S.Corps.BLUE)[role]
		var tip:="只選取%s × %d　%s%s　%s"%[name,types[role].size(),"自動" if role==5 else "被動",spec[0],spec[1]]
		hud.zone(v,r,"filter_"+str(role),tip)
	if more:
		hud.keycap(v,Rect2(222,481,27,51),"▶","skill_page","兵種技能　%d / %d"%[page+1,ceili(roles.size()/float(PAGE_SIZE))])

func power(v,hud,p:S.Piece,group,slot:int,wide:bool):
	var g:S=v.g
	var orders=g.field_orders
	var clan:=int(g.rules.clan)
	var r:=Rect2(14+120*slot,538,235 if wide else 115,51)
	var hot:=r.has_point(v.point)
	var count:int=group.ready.size()
	var ready:bool=count>0 and not g.conquered and g.result==""
	var active:bool=group.active[slot]>0 and not ready
	var accent:Color=Color("f68b63") if clan else Color("8bcfff")
	var tint:Color=hud.GREEN if active else (accent if ready else Color("9ca4a5"))
	var fill:=Color("452720") if clan else Color("1c3042")
	if not ready: fill=Color("1c392b") if active else Color("242526")
	v.draw_rect(r,fill.lightened(.13) if ready and hot else fill)
	hud.rim(v,r,hud.BRASS if hot and ready else tint.darkened(.23))
	emblem(v,r.position+Vector2(21,24),clan*2+slot,tint)
	var title:String=orders.POWERS[clan][slot]
	v.caption(r.position+Vector2(41,21),title,16,hud.IVORY if ready or active else tint)
	var key:="QW"[slot]
	v.caption(r.position+Vector2(r.size.x-22,19),key,13,hud.BRASS if ready else tint)
	var state:String=orders.benefit(g,p,slot)
	if g.conquered or g.result!="": state="已結束"
	elif ready and group.total>1:
		state="就緒 %d/%d"%[count,group.total]
	elif active and group.total>1:
		state="生效 %d/%d"%[group.active[slot],group.total]
	elif not ready:
		var ticks:int=orders.POWER_DURATION-(g.tick-p.skill_tick) if active else group.soonest
		state=("生效 " if active else "冷卻 ")+"%d 秒"%ceili(ticks*S.STEP)
		var fraction:float=float(ticks)/orders.POWER_DURATION if active else 1.-float(ticks)/orders.POWER_COOLDOWN
		v.draw_rect(Rect2(r.position+Vector2(4,45),Vector2((r.size.x-8)*fraction,3)),tint)
	v.caption(r.position+Vector2(41,39),state,11 if group.total>=100 else 12,tint)
	var tip:="%s [%s]　%s　持續 8 秒　個人冷卻 45 秒"%[title,key,orders.benefit(g,p,slot)]
	if group.total>1: tip+="　就緒 %d 人　生效 %d 人"%[count,group.active[slot]]
	hud.zone(v,r,"power_"+str(slot) if ready else "info",tip)

# A shield, volley, horn and hammer distinguish the four orders at small sizes.
func emblem(v,at:Vector2,id:int,tint:Color):
	v.draw_circle(at,14,Color("0b1015aa"),true,-1,true)
	match id:
		0:
			var outline:=PackedVector2Array()
			for a in [Vector2(-10,-8),Vector2(0,-12),Vector2(10,-8),Vector2(9,3),Vector2(0,12),Vector2(-9,3),Vector2(-10,-8)]:
				outline.append(at+a)
			v.draw_colored_polygon(outline,tint.darkened(.53))
			v.draw_polyline(outline,tint,2,true)
			v.draw_line(at+Vector2(0,-7),at+Vector2(0,7),tint,2,true)
			v.draw_line(at+Vector2(-5,-3),at+Vector2(5,-3),tint,2,true)
		1:
			for i in [-1,0,1]:
				var d:=Vector2.UP.rotated(.52+i*.37)
				var head:=at+d*(14 if not i else 10)+Vector2(i*4,1)
				v.draw_line(head-d*17,head,tint,1.8,true)
				v.draw_colored_polygon([head,head-d*6+d.orthogonal()*3,head-d*6-d.orthogonal()*3],tint)
		2:
			v.draw_colored_polygon([at+Vector2(-12,4),at+Vector2(4,-10),at+Vector2(7,2),at+Vector2(-11,7)],tint)
			v.draw_line(at+Vector2(4,-10),at+Vector2(8,3),tint.lightened(.35),3,true)
			v.draw_arc(at+Vector2(8,-4),5,-.8,.8,8,tint,2,true)
			v.draw_arc(at+Vector2(-3,4),5,0,PI,10,tint,2,true)
		3:
			v.draw_line(at+Vector2(-9,11),at+Vector2(5,-6),tint,4,true)
			v.draw_line(at+Vector2(-4,-11),at+Vector2(11,1),tint,9,true)
			v.draw_line(at+Vector2(1,9),at+Vector2(12,9),tint,3,true)

func row(v,hud,p:S.Piece,index:int,compact:bool,keys:Array):
	var pitch:=240/keys.size()
	var y:=595+56*index if compact else 538+85*index
	for i in keys.size():
		var key:String=keys[i]
		var spec:Array=hud.ACTIONS[key]
		var shortcut:String=v.controls.label(spec[1])
		var r:=Rect2(14+pitch*i,y,pitch-5,50 if compact else 78)
		var hot:=r.has_point(v.point)
		var active:bool=v.action==key or (key=="follow" and v.following) or (key=="hold" and p.task=="hold")
		v.draw_rect(r,Color("365330") if active else (Color("59422a") if hot else Color("1d292f")))
		hud.rim(v,r,hud.GREEN if active else (hud.BRASS if hot else hud.STEEL))
		v.draw_set_transform(Vector2(r.get_center().x+3,y+(17 if compact else 29)),0,Vector2.ONE*(.62 if compact else .85))
		hud.glyph(v,key,Vector2.ZERO,p)
		v.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		if shortcut: v.caption(r.position+Vector2(5,15),shortcut,11,hud.BRASS)
		v.caption(r.position+Vector2(0,r.size.y-6),spec[0],14,hud.IVORY,r.size.x)
		hud.zone(v,r,key,spec[2]+("　["+shortcut+"]" if shortcut else ""))
