extends RefCounted
# Special structures share the construction footprint with cottages.
const RAMPARTS=preload("res://art/gates29.png")
const ART=preload("res://art/citadel.webp")
const NAMES=["農舍","鐵匠鋪","哨塔","馬廄","攻城工坊","修道院","法師塔","箭塔","砲塔","伐木場","收集站","城牆","城門","開啟的城門","道路","皇家堡壘","飛艇港"]
const PRICE=[[80,65],[140,90],[90,75],[150,80],[180,130],[160,80],[190,120],[95,55],[140,95],[95,50],[120,60],[45,25],[95,55],[95,55],[0,2],[255,165],[210,150]]
const ART_ID=[4,7,5,8,9,10,11,5,5,6,13]
const CUTS=[Rect2(4,35,300,260),Rect2(318,2,298,298),Rect2(631,0,305,309),Rect2(945,31,304,276),Rect2(5,332,296,281),Rect2(351,308,217,305),Rect2(620,329,313,272),Rect2(947,329,301,272),Rect2(3,638,307,288),Rect2(319,635,297,280),Rect2(631,626,300,305),Rect2(946,629,301,303),Rect2(5,951,297,296),Rect2(320,946,300,293)]
const PORT:=16
# One production building per role. A workshop, wizard tower or stronghold
# may be an additional prerequisite, but never holds that unit's queue.
const FACILITY:=[0,0,0,3,0,5,5,3,0,0,3,PORT]
const REQUIRES:=[0,0,0,0,4,0,6,15,15,15,15,0]
const RESEARCH=["主城升級要塞","鍛造武器　攻擊 +4","鍛造護甲　減傷 3","要塞升級城堡","精英近衛　盾衛攻擊 +6","精準射術　遠攻 +5","軍團訓練　結陣 +5","工程技術　維修與投石"]
const FEES=[[240,160],[160,75],[145,90],[350,220],[220,120],[230,130],[240,100],[230,140]]
const BUILD=[3,5,PORT,4,6,15,1,2,9,10,11,12]

const CLAN=[Rect2(17,43,290,243),Rect2(326,10,291,287),Rect2(627,0,312,302),Rect2(946,15,305,290),Rect2(17,354,293,252),Rect2(360,306,222,319),Rect2(626,345,309,259),Rect2(944,320,307,288),Rect2(3,626,307,299),Rect2(318,627,301,296),Rect2(624,623,314,309),Rect2(944,626,308,304),Rect2(3,951,306,287),Rect2(318,938,300,297)]
const CLAN_TECH=["氏族要塞","磨刃　攻擊 +4","硬皮　減傷 3","氏族堡壘","嗜血　半血近戰 +12","戰獵　矛、狼、巫 +5","掠奪技術　擊破獲金","野性衝鋒　首次接戰 +18"]
static func render(v,id:int,r:Rect2,tint:=Color.WHITE,enemy:=false):
	var clan:bool=v.g.rules.clan!=enemy
	if id==PORT:
		render(v,2,Rect2(r.position+r.size*Vector2(.08,.29),r.size*Vector2(.84,.71)),tint,enemy)
		v.Sim.Corps.airship(v.surface,clan,Rect2(r.position,r.size*Vector2(1,.61)),tint)
		return
	if v.refined_art() and id in v.Frontier.SPECIAL:
		v.Frontier.site(v,id,clan,2,r,tint)
		return
	if id==15:
		v.Ranks.site(v,clan,14,r,tint)
		return
	if v.royal_style and id in [11,12,13]:
		var src:=Rect2(591*(id-11)+6,443*int(clan)+13,579,396)
		var width:=r.size.x*(1.09 if r.size.x>100 and id==11 else 1.)
		var height:=minf(width*src.size.y/src.size.x,r.size.y)
		v.surface.draw_texture_rect_region(RAMPARTS,Rect2(r.get_center().x-width*.5,r.end.y-height,width,height),src,tint)
		return
	if v.royal_style and id<11:
		v.Ranks.site(v,clan,3-id if id<0 else v.Ranks.BLD[id],r,tint)
		if id in [7,8]:
			v.surface.draw_circle(r.get_center(),9,v.INK)
			v.surface.draw_circle(r.get_center(),6,v.GOLD if id==7 else v.RED)
		return
	var atlas:Texture2D=v.FORT if clan else ART
	var regions:Array=CLAN if clan else CUTS
	if id>=11:
		var cell:=Vector2(r.size.x/12,r.size.y*.077)
		var base:=r.end.y-cell.y*.4
		for y in 7:
			for x in 12:
				var center:=x in [5,6]
				if id==13 and center and y<5: continue
				if y==6 and x%3==2: continue
				var stone:=Rect2(r.position.x+cell.x*x,base-(y+1)*cell.y,cell.x,cell.y)
				var shade:=Color("77746d").lightened(.06*((x+y*3)%4))
				if id==12 and center and y<5: shade=Color("713b25")
				if y==5: shade=Color("ada287")
				if y==0: shade=shade.darkened(.27)
				v.surface.draw_rect(stone,shade*tint)
				v.surface.draw_rect(stone,Color("3f3732")*tint,false,.8)
				v.surface.draw_line(stone.position,stone.position+Vector2(cell.x,0),Color("ded5ad")*tint,1)
				if y==6 or (y==5 and x%3==2):
					var p:=stone.position
					var rise:=Vector2(0,-cell.y*.75)
					var dx:=Vector2(cell.x,0)
					v.surface.draw_colored_polygon(PackedVector2Array([p,p+dx,p+dx+rise,p+rise]),Color("dcc9a5")*tint)
		if id==12:
			for i in 6:
				var point:=Vector2(r.get_center().x+(i-2.5)*cell.x/3.,base)
				v.surface.draw_line(point,point-Vector2(0,cell.y*5),Color("352722")*tint,1)
			for i in [1,4]:
				var point:=Vector2(r.get_center().x,base-cell.y*i)
				v.surface.draw_line(point-Vector2(cell.x,0),point+Vector2(cell.x,0),Color("c59653")*tint,1.6)
		if id!=11:
			for x in [0,5]:
				v.surface.draw_texture_rect_region(atlas,Rect2(r.position+Vector2(cell.x*x,r.size.y*.09),Vector2(cell.x*3,r.size.y*.88)),regions[5],tint)
		return
	var src:Rect2=regions[2 if id==-2 else (1 if id==-1 else ART_ID[id])]
	var dim:=src.size*minf(r.size.x/src.size.x,r.size.y/src.size.y)
	var rect:=Rect2(Vector2(r.get_center().x-dim.x*.5,r.end.y-dim.y),dim)
	v.surface.draw_texture_rect_region(atlas,rect,src,tint)
	if id in [7,8]:
		v.surface.draw_circle(rect.get_center(),10,v.INK)
		v.surface.draw_circle(rect.get_center(),6,v.GOLD if id==7 else v.RED)

static func has_site(g,id:int)->bool:
	for p in g.forces.values():
		if p.kind==g.FARM and not p.red and not p.banner and p.variant==id and p.progress>=1: return true
	return false

static func title(id:int,clan:bool)->String:
	if clan:
		if id==3: return "狼騎獸欄"
		if id==5: return "祭靈殿"
		if id==15: return "戰爭祭壇"
		if id==PORT: return "戰艇塢"
	return NAMES[id]

static func facility(g,b)->int:
	if b.kind==g.HALL: return -1
	if b.kind==g.BARRACKS: return 0
	return b.variant if b.kind==g.FARM and b.variant in [3,5,PORT] else -2

static func producer(g,b)->bool:
	return b and facility(g,b)!=-2

static func roles(g,b)->Array:
	var clan:bool=g.rules.clan!=b.red
	match facility(g,b):
		-1: return [0]
		0: return [0,1,2,4,9 if clan else 8]
		3: return [3,10 if clan else 7]
		5: return [5,6]
		PORT: return [g.Corps.AIR]
	return []

static func building_name(g,b)->String:
	return title(b.variant,g.rules.clan!=b.red) if b.kind==g.FARM else g.NAMES[b.kind]

static func need(g,role:int)->String:
	if role<0 or role>=FACILITY.size() or (role in [7,8] and g.rules.clan) or (role in [9,10] and not g.rules.clan): return "本族兵種"
	var id:int=REQUIRES[role]
	return title(id,g.rules.clan) if id and not has_site(g,id) else ""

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
	if key.begins_with("place_") and (id in BUILD or id==14):
		if id in [6,11,12,15,PORT] and not g.tech[3]:
			g.alert("需要升級城堡")
			return
		if id in [3,4,5] and not g.tech[0]:
			g.alert("需要先升級要塞")
			return
		if v.filtered(g.WORKER).is_empty():
			g.alert("沒有農民")
			return
		v.place=g.FARM
		v.special=id
		v.plan_mode=false
	elif key.begins_with("research_") and id>=0 and id<RESEARCH.size() and not g.tech[id]:
		if id>=3 and not g.tech[0 if id==3 else 3]:
			g.alert("需要先升級要塞" if id==3 else "需要先升級城堡")
			return
		if not g.count(g.HALL,true) or (id and not has_site(g,1)):
			g.alert("需要城鎮中心與鐵匠鋪" if id else "需要城鎮中心")
		elif buy(g,FEES[id]):
			g.tech[id]=true
			g.alert((CLAN_TECH if g.rules.clan else RESEARCH)[id]+"　完成","done")
	elif key.begins_with("tower_") and id in [7,8] and p and not p.red and p.kind==g.FARM and p.variant==2 and p.progress>=1:
		if buy(g,PRICE[id]):
			p.variant=id
			g.alert("已升級"+NAMES[id],"done")

static func panel(v):
	var g=v.g
	v.panel(Rect2(125,48,1030,625))
	var tier:String="城堡 III" if g.tech[3] else ("要塞 II" if g.tech[0] else "城鎮 I")
	v.text(Vector2(160,101),"建築與科技　·　"+tier,25,v.GOLD)
	v.text(Vector2(779,100),"黃金 %d　　木材 %d"%[g.gold,g.wood],18,v.CREAM,340)
	for i in BUILD.size():
		var id:int=BUILD[i]
		var x:=155+i%2*308
		var y:=125+floori(i/2.)*76
		var req:="需城堡" if id in [6,11,12,15,PORT] and not g.tech[3] else ("需先升要塞" if id in [3,4,5] and not g.tech[0] else "")
		v.button(Rect2(x,y,297,69),"","place_"+str(id))
		render(v,id,Rect2(x+8,y+5,67,60))
		v.text(Vector2(x+91,y+32),title(id,g.rules.clan)+"　"+req,17,v.MUTED if req else v.GOLD)
		var category:String={3:"騎兵",5:"法術",PORT:"空軍",4:"攻城科技",6:"法術科技",15:"精英科技"}.get(id,"")
		v.text(Vector2(x+91,y+57),"%d 金　%d 木"%PRICE[id],14)
		if category: v.text(Vector2(x+218,y+57),category,14,v.MINT)
	for i in RESEARCH.size():
		var y:=123+i*58
		var req:="需鐵匠鋪" if i and not has_site(g,1) else ""
		if i>=3 and not g.tech[0 if i==3 else 3]: req="需先升要塞" if i==3 else "需城堡"
		v.button(Rect2(779,y,340,55),"","research_"+str(i),"",g.tech[i])
		v.text(Vector2(779,y+22),(CLAN_TECH if g.rules.clan else RESEARCH)[i],17,v.CREAM,340)
		v.text(Vector2(779,y+44),"已完成" if g.tech[i] else ("%d 金　%d 木"%FEES[i])+"　"+req,14,v.MINT if g.tech[i] else v.GOLD,340)
	for kind in [g.HALL,g.FARM,g.BARRACKS]:
		v.button(Rect2(155+kind*164,592,156,48),g.NAMES[kind],"site"+str(kind),v.costs(kind))
	v.button(Rect2(647,592,210,48),"道路　每格 2 木","place_14")
	v.button(Rect2(865,592,254,48),"返回戰場　Esc","close")

static func tower(g,p):
	if p.variant==15 and p.progress>=1 and p.wait<=g.tick:
		p.wait=g.tick+5
		var clan:bool=p.red!=g.rules.clan
		var strength:=0
		for ally in g.forces.values():
			if ally.red!=p.red or ally.kind<g.GUARD or p.near(ally.at)>5: continue
			if clan: ally.shield_until=maxi(ally.shield_until,g.tick+6)
			else: strength+=1
		if not clan:
			var target=g.closest(p,g.GUARD if p.red else g.RAIDER,10)
			if target: g.launch(p,target,30+mini(3,strength)*7,1)
		return
	if p.variant not in [7,8] or p.wait>g.tick or p.progress<1: return
	var foe=g.closest(p,g.GUARD if p.red else g.RAIDER,9)
	if not foe: return
	var cannon:bool=p.variant==8
	p.wait=g.tick+(10 if cannon else 5)
	g.launch(p,foe,48 if cannon else 23,4 if cannon else 1)
	g.cue("siege",p.at)
