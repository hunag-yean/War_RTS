extends RefCounted
# Special structures share the construction footprint with cottages.
const ART=preload("res://art/citadel.webp")
const NAMES=["農舍","鐵匠鋪","哨塔","馬廄","攻城工坊","修道院","法師塔","箭塔","砲塔","伐木場","收集站"]
const PRICE=[[80,65],[140,90],[90,75],[150,80],[180,130],[160,80],[190,120],[95,55],[140,95],[95,50],[120,60]]
const ART_ID=[4,7,5,8,9,10,11,5,5,6,13]
const CUTS=[Rect2(4,35,300,260),Rect2(318,2,298,298),Rect2(631,0,305,309),Rect2(945,31,304,276),Rect2(5,332,296,281),Rect2(351,308,217,305),Rect2(620,329,313,272),Rect2(947,329,301,272),Rect2(3,638,307,288),Rect2(319,635,297,280),Rect2(631,626,300,305),Rect2(946,629,301,303),Rect2(5,951,297,296),Rect2(320,946,300,293)]
const REQUIRES=[0,0,0,3,4,5,6]
const RESEARCH=["主城升級要塞","鍛造武器　攻擊 +4","鍛造護甲　減傷 3"]
const FEES=[[240,160],[160,75],[145,90]]
const BUILD=[9,10,1,2,3,4,5,6]

static func render(v,id:int,r:Rect2,tint:=Color.WHITE):
	var src:Rect2=CUTS[1 if id==-1 else ART_ID[id]]
	var dim:=src.size*minf(r.size.x/src.size.x,r.size.y/src.size.y)
	var rect:=Rect2(Vector2(r.get_center().x-dim.x*.5,r.end.y-dim.y),dim)
	v.surface.draw_texture_rect_region(ART,rect,src,tint)
	if id in [7,8]:
		v.surface.draw_circle(rect.get_center(),10,v.INK)
		v.surface.draw_circle(rect.get_center(),6,v.GOLD if id==7 else v.RED)

static func has_site(g,id:int)->bool:
	for p in g.forces.values():
		if p.kind==g.FARM and not p.red and p.variant==id and p.progress>=1: return true
	return false

static func need(g,role:int)->String:
	var id:int=REQUIRES[role]
	return NAMES[id] if id and not has_site(g,id) else ""

static func buy(g,price:Array)->bool:
	if g.gold<price[0] or g.wood<price[1]:
		g.alert("資源不足")
		return false
	g.gold-=price[0]
	g.wood-=price[1]
	return true

static func act(v,key:String):
	var g=v.g
	var p=g.things.get(v.selected[0]) if v.selected else null
	v.cancel()
	var id:=int(key.get_slice("_",1))
	if key.begins_with("place_") and id in BUILD:
		if id in [3,4,5,6] and not g.tech[0]:
			g.alert("需要先升級要塞")
			return
		if v.filtered(g.WORKER).is_empty(): v.selected=v.ids(g.WORKER).slice(0,1)
		if v.selected.is_empty():
			g.alert("沒有農民")
			return
		v.place=g.FARM
		v.special=id
		v.plan_mode=false
	elif key.begins_with("research_") and id in [0,1,2] and not g.tech[id]:
		if not g.count(g.HALL,true) or (id and not has_site(g,1)):
			g.alert("需要城鎮中心與鐵匠鋪" if id else "需要城鎮中心")
		elif buy(g,FEES[id]):
			g.tech[id]=true
			g.alert(RESEARCH[id]+"　完成","done")
	elif key.begins_with("tower_") and id in [7,8] and p and not p.red and p.kind==g.FARM and p.variant==2 and p.progress>=1:
		if buy(g,PRICE[id]):
			p.variant=id
			g.alert("已升級"+NAMES[id],"done")

static func panel(v):
	var g=v.g
	v.panel(Rect2(251,53,778,614))
	v.text(Vector2(251,99),"王國工坊　·　建築與科技",23,v.GOLD,778)
	for i in BUILD.size():
		var id:int=BUILD[i]
		var x:=275+i%2*369
		var y:=123+floori(i/2.)*75
		var need_keep:bool=id in [3,4,5,6] and not g.tech[0]
		v.button(Rect2(x,y,357,68),"","place_"+str(id))
		render(v,id,Rect2(x+9,y+3,68,59))
		v.text(Vector2(x+91,y+27),NAMES[id]+("　需先升級要塞" if need_keep else ""),17,v.MUTED if need_keep else v.GOLD)
		v.text(Vector2(x+91,y+52),"%d 金　%d 木"%PRICE[id],15)
	var row:=123+ceili(BUILD.size()*.5)*75
	for i in 3:
		var label:String=RESEARCH[i]+"　"+("已完成" if g.tech[i] else "%d 金　%d 木"%FEES[i])
		if i and not has_site(g,1) and not g.tech[i]: label+="　需鐵匠鋪"
		v.button(Rect2(275,row+51*i,727,45),label,"research_"+str(i),"",g.tech[i])
	v.button(Rect2(275,606,727,42),"返回　Esc","close")

static func tower(g,p):
	if p.variant not in [7,8] or p.wait>g.tick or p.progress<1: return
	var foe=g.closest(p,g.RAIDER,9)
	if not foe: return
	var cannon:bool=p.variant==8
	p.wait=g.tick+(10 if cannon else 5)
	g.launch(p,foe,48 if cannon else 23,4 if cannon else 1)
	g.cue("siege",p.at)
