extends RefCounted
## Live construction palette shared by the side and bottom layouts.
const S=preload("res://settlement.gd")
const BASIC=["site0","site1","site2","place_9","place_1","place_2","place_11","build_next","build_back"]
const ADVANCED=["place_3","place_5","place_4","place_6","place_16","place_15","place_12","place_10","build_back"]
const ROAD="place_14"
# Both pages share the same positions. Leave M and S available while browsing.
const SLOTS="QWEADFZXC"
const ROAD_KEY="R"
const PLAN_KEY="P"
const PURPOSE={
	"site0":"訓練農民、繳交資源","site1":"人口上限 +6","site2":"訓練步兵與遠程部隊",
	"place_9":"就近繳交木材","place_1":"解鎖鍛造與高階科技","place_2":"守衛周圍，可升級防禦塔",
	"place_11":"阻擋地面部隊，可連續施工","place_3":"訓練騎兵","place_5":"訓練治療與法術部隊",
	"place_4":"解鎖兵營的攻城器","place_6":"解鎖高階法術兵","place_16":"訓練空軍",
	"place_15":"解鎖精銳步兵與騎兵","place_12":"開啟時雙方皆可通行","place_10":"就近繳交黃金與木材",
	"place_14":"每格 2 木，可沿線鋪設"
}
const GOLD:=Color("f4cb84")
const LIGHT:=Color("fff3d8")
const DIM:=Color("aca79c")
const DARK:=Color("11191d")
const GREEN:=Color("a3ee87")
const BAD:=Color("ff9a7b")

static func kind(key:String)->int:
	return int(key.right(1)) if key.begins_with("site") else S.FARM

static func variant(key:String)->int:
	return int(key.get_slice("_",1)) if key.begins_with("place_") else 0

static func current(v)->String:
	if v.place<0: return ""
	return "place_"+str(v.special) if v.special else "site"+str(v.place)

static func price(key:String)->Array:
	return S.Industry.PRICE[variant(key)] if variant(key) else S.COST[kind(key)]

static func title(v,key:String)->String:
	if key=="build_next": return "進階"
	if key=="build_back": return "返回"
	return S.Industry.title(variant(key),v.g.rules.clan) if variant(key) else S.NAMES[kind(key)]

static func available(v)->bool:
	return v.started and not v.atlas and v.g.result=="" and not v.filtered(S.WORKER).is_empty()

static func page_keys(page:int)->Array:
	return ADVANCED if page==2 else BASIC

# The caller has already applied the player's letter swaps.
static func shortcut(page:int,mapped:int)->String:
	if page not in [1,2] or mapped<KEY_A or mapped>KEY_Z: return ""
	var letter:=String.chr(mapped)
	if letter==ROAD_KEY: return ROAD
	if letter==PLAN_KEY: return "plan_mode"
	var slot:=SLOTS.find(letter)
	return page_keys(page)[slot] if slot>=0 else ""

static func act(v,key:String):
	if not available(v): return
	if key=="build":
		var open:bool=v.builder_page==0
		var planned:bool=v.plan_mode
		v.cancel()
		if open:
			v.builder_page=1
			v.plan_mode=planned
		return
	if key=="build_back":
		if v.builder_page==2:
			v.clear_target()
			v.builder_page=1
		else: v.cancel()
		return
	if key=="build_next" and v.builder_page==1:
		v.clear_target()
		v.builder_page=2
		return
	if key=="plan_mode":
		if v.special in [11,14]: return
		v.plan_mode=not v.plan_mode
		return
	if not PURPOSE.has(key): return
	var id:=variant(key)
	var reason:=S.Industry.requirement(v.g,id)
	# A locked item must never leave a different blueprint attached to the cursor.
	v.clear_target()
	v.builder_page=2 if key in ADVANCED else 1
	if reason:
		v.g.alert(reason)
		return
	if id in [11,14]: v.plan_mode=false
	v.place=kind(key)
	v.special=id

static func icon(v,key:String,r:Rect2):
	if key in ["build_back","build_next"]:
		var d:=1 if key=="build_next" else -1
		var c:=r.get_center()
		var a:=Vector2(1,0)*d
		v.draw_line(c-a*15,c+a*12,GOLD,3,true)
		v.draw_polyline(PackedVector2Array([c-a+Vector2(0,-12),c+a*13,c-a+Vector2(0,12)]),GOLD,3,true)
	elif key==ROAD:
		for i in 4:
			var y:=r.position.y+6+i*r.size.y*.22
			var x:=r.get_center().x+(2-i)*4
			v.draw_line(Vector2(x-12-i*3,y),Vector2(x+12+i*3,y),Color("cc965a"),r.size.y*.16)
	elif variant(key): S.Industry.render(v,variant(key),r)
	else: v.show_house(kind(key),r,false)

static func cell(v,r:Rect2,key:String,letter:String):
	var hot:=r.has_point(v.point)
	var active:=key==current(v)
	var locked:=S.Industry.requirement(v.g,variant(key))!=""
	var border:=GREEN if active else (GOLD if hot else Color("837966"))
	v.draw_rect(r,Color("100f0c"))
	v.draw_rect(r.grow(-3),Color("4d3926") if hot else (Color("28412d") if active else Color("253035")))
	v.draw_rect(Rect2(r.position+Vector2(3,46),Vector2(69,20)),Color("10191b"))
	icon(v,key,Rect2(r.position+Vector2(12,3),Vector2(51,42)))
	if locked:
		v.draw_rect(r.grow(-3),Color("0a10146b"))
		var c:=r.position+Vector2(61,12)
		v.draw_arc(c,4,PI,TAU,10,GOLD,2,true)
		v.draw_rect(Rect2(c-Vector2(6,0),Vector2(12,9)),GOLD)
		v.draw_circle(c+Vector2(0,4),1.7,DARK)
	v.deck.rim(v,r,border)
	var badge:=Rect2(r.position+Vector2(4,4),Vector2(17,18))
	v.draw_rect(badge,Color("101618ed"))
	v.caption(badge.position+Vector2(0,14),letter,14,GREEN if active else GOLD,badge.size.x)
	v.caption(r.position+Vector2(0,62),title(v,key),14,DIM if locked else (GOLD if hot else LIGHT),75)
	v.deck.zone(v,r,key)

static func detail(v,key:String)->Array:
	if key=="":
		return ["進階建築" if v.builder_page==2 else "基礎建築","農民　%d 名"%v.filtered(S.WORKER).size(),"預排工地　%d / 3"%v.g.plans.size(),GOLD]
	var reason:=S.Industry.requirement(v.g,variant(key))
	var fee:=price(key)
	var spend:="%d 金　%d 木"%fee
	var size:Vector2i=S.SIZE[kind(key)]
	var count:int=1 if (v.plan_mode and not Input.is_key_pressed(KEY_SHIFT)) or variant(key)==11 else v.filtered(S.WORKER).size()
	var time:=ceili(float(S.TIMES[kind(key)])/maxi(count,1))
	var status:="%d × %d 格　約 %d 秒"%[size.x,size.y,time] if key!=ROAD else "逐格施工"
	var color:=LIGHT
	if reason:
		status=reason
		color=BAD
	elif v.g.gold<fee[0] or v.g.wood<fee[1]:
		status="資源不足" if not v.plan_mode else "預排後等待資源"
		color=BAD
	return [title(v,key),spend,status,color]

# Match the same footprint, budget and route rules as an immediate order.
# Reservations may wait for both resources and workers.
static func problem(v,corner:Vector2i,queued:bool)->String:
	var g:S=v.g
	var why:=g.site_problem(v.place,corner,false,-1,v.special)
	if why: return why
	if queued: return "預排工地已滿" if g.plans.size()>=S.PLAN_LIMIT else ""
	var fee:=price(current(v))
	if g.gold<fee[0] or g.wood<fee[1]: return "資源不足"
	var access:=g.route(Rect2i(corner,S.SIZE[v.place]),false,g.avoid_bridge)
	for id in v.filtered(S.WORKER):
		if access.distance_at(g.forces[id].at)<S.Flow.INF_COST: return ""
	return "農民無法抵達工地"

static func marker(v,area:Rect2,reason:String,queued:bool):
	var good:=reason.is_empty()
	var color:=GREEN if good else BAD
	var label:=("預排工地" if queued else "可建造") if good else reason
	var width:=maxf(94.,v.FACE.get_string_size(v.clan_text(label),HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+28)
	var center:Vector2=area.get_center()*v.zoom+v.display_origin
	var y:float=area.end.y*v.zoom+v.display_origin.y+7.
	if y>v.FIELD.end.y-72: y=center.y-65
	var x:=clampf(center.x-width*.5,v.FIELD.position.x+5,v.FIELD.end.x-width-5)
	var box:=Rect2(x,clampf(y,v.FIELD.position.y+45,v.FIELD.end.y-42),width,31)
	v.panel(box,Color("081413ed") if good else Color("2c120eed"),color,4)
	v.caption(box.position+Vector2(0,22),label,16,color,width)

static func draw(v,compact:=false):
	var keys:=page_keys(v.builder_page)
	var road_label:String="道路  "+v.controls.label(ROAD_KEY)
	var plan_label:String="預排  "+v.controls.label(PLAN_KEY)
	var focus:=current(v)
	for i in keys.size():
		var pos:=Vector2(559+i*79,628) if compact else Vector2(14+80*(i%3),481+75*floori(i/3.))
		var r:=Rect2(pos,Vector2(75,69))
		cell(v,r,keys[i],v.controls.label(SLOTS[i]))
		if r.has_point(v.point) and PURPOSE.has(keys[i]): focus=keys[i]
	var info:=detail(v,focus)
	var desc:String=PURPOSE.get(focus,"")
	if compact:
		v.panel(Rect2(204,614,346,96),DARK)
		v.caption(Vector2(218,641),info[0],17,GOLD)
		v.caption(Vector2(326,641),info[1],14,LIGHT)
		v.caption(Vector2(218,667),info[2],14,info[3])
		v.caption(Vector2(218,694),desc,14,LIGHT)
		v.deck.keycap(v,Rect2(461,619,78,27),road_label,ROAD,PURPOSE[ROAD],v.special==14)
		if v.special not in [11,14]:
			v.deck.keycap(v,Rect2(461,648,78,27),plan_label,"plan_mode","預排工地，動工時扣款",v.plan_mode)
		v.deck.keycap(v,Rect2(461,677,78,27),"取消  B","build","取消建造")
		return
	v.caption(Vector2(18,294),"基礎建築" if v.builder_page==1 else "進階建築",17,GOLD)
	v.caption(Vector2(125,293),"農民  × %d"%v.filtered(S.WORKER).size(),15,LIGHT,120)
	v.draw_line(Vector2(17,303),Vector2(246,303),Color("937654"),1)
	var frame:=Rect2(18,312,83,76)
	v.draw_rect(frame,DARK)
	v.deck.rim(v,frame,Color("8b7356"))
	if focus: icon(v,focus,frame.grow(-5))
	else: v.faction_icon(false,true,frame.grow(-5))
	v.caption(Vector2(104,332),info[0] if focus else "建造",18,LIGHT,145)
	v.caption(Vector2(104,357),info[1] if focus else "工地預排",15,GOLD,145)
	v.caption(Vector2(104,380),info[2] if focus else "%d / 3"%v.g.plans.size(),14,info[3],145)
	if focus and S.Industry.requirement(v.g,variant(focus)):
		desc+="　·　%d 秒"%S.TIMES[kind(focus)]
	if desc: v.caption(Vector2(10,416),desc,14 if desc.length()>14 else 15,LIGHT,244)
	else:
		v.caption(Vector2(10,416),"黃金 %d　 木材 %d"%[v.g.gold,v.g.wood],15,GOLD,244)
	v.deck.keycap(v,Rect2(17,430,109,32),road_label,ROAD,PURPOSE[ROAD],v.special==14)
	if v.special in [11,14]:
		v.deck.keycap(v,Rect2(135,430,111,32),"取消放置  C","build_back")
	else:
		v.deck.keycap(v,Rect2(135,430,111,32),plan_label+"  %d / 3"%v.g.plans.size(),"plan_mode","預排工地，動工時扣款",v.plan_mode)
