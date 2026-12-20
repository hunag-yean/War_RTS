extends RefCounted
# Special structures share the construction footprint with cottages.
const ART=preload("res://art/citadel.webp")
# Keep retired save IDs 11–13 vacant. The road tool, stronghold and airfield retain their IDs.
const NAMES=["農舍","鐵匠鋪","哨塔","馬廄","攻城工坊","修道院","法師塔","箭塔","砲塔","伐木場","收集站","","","","道路","皇家堡壘","飛艇港"]
const PRICE=[[80,65],[140,90],[90,75],[150,80],[180,130],[160,80],[190,120],[95,55],[140,95],[95,50],[120,60],[],[],[],[0,2],[255,165],[210,150]]
const ART_ID=[4,7,5,8,9,10,11,5,5,6,13]
const CUTS=[Rect2(4,35,300,260),Rect2(318,2,298,298),Rect2(631,0,305,309),Rect2(945,31,304,276),Rect2(5,332,296,281),Rect2(351,308,217,305),Rect2(620,329,313,272),Rect2(947,329,301,272),Rect2(3,638,307,288),Rect2(319,635,297,280),Rect2(631,626,300,305),Rect2(946,629,301,303),Rect2(5,951,297,296),Rect2(320,946,300,293)]
const PORT:=16
# One production building per role. A workshop, wizard tower or stronghold
# may be an additional prerequisite, but never holds that unit's queue.
const FACILITY:=[0,0,0,3,0,5,5,3,0,0,3,PORT]
const REQUIRES:=[0,0,0,0,4,0,6,15,15,15,15,0]
const BUILD=[3,5,PORT,4,6,15,1,2,9,10]

const CLAN=[Rect2(17,43,290,243),Rect2(326,10,291,287),Rect2(627,0,312,302),Rect2(946,15,305,290),Rect2(17,354,293,252),Rect2(360,306,222,319),Rect2(626,345,309,259),Rect2(944,320,307,288),Rect2(3,626,307,299),Rect2(318,627,301,296),Rect2(624,623,314,309),Rect2(944,626,308,304),Rect2(3,951,306,287),Rect2(318,938,300,297)]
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
	if id>=ART_ID.size(): return
	if v.royal_style:
		v.Ranks.site(v,clan,3-id if id<0 else v.Ranks.BLD[id],r,tint)
		if id in [7,8]:
			v.surface.draw_circle(r.get_center(),9,v.INK)
			v.surface.draw_circle(r.get_center(),6,v.GOLD if id==7 else v.RED)
		return
	var atlas:Texture2D=v.FORT if clan else ART
	var regions:Array=CLAN if clan else CUTS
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
	if b.kind==g.HALL and b.variant in [1,2]:
		return (["氏族要塞 II","氏族堡壘 III"] if g.rules.clan!=b.red else ["要塞 II","城堡 III"])[b.variant-1]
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

static func requirement(g,id:int)->String:
	if id in [6,15,PORT] and not g.tech[3]:
		return "需要氏族堡壘 III" if g.rules.clan else "需要城堡 III"
	if id in [3,4,5] and not g.tech[0]:
		return "需要氏族要塞 II" if g.rules.clan else "需要要塞 II"
	return ""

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
