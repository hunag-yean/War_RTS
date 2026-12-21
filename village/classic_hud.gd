extends RefCounted
## The command rail is drawn in logical screen pixels, independently of the map.
const S=preload("res://settlement.gd")
const BRASS:=Color("d8ac68")
const IVORY:=Color("fff5db")
const STEEL:=Color("99968a")
const DARK:=Color("100e0d")
const GREEN:=Color("a5ec72")
var grain:ImageTexture
var skills:=preload("res://unit_skills.gd").new()

# Generate a small seamless strip once. The rails reuse it across the panel.
func timber() -> ImageTexture:
	var image:=Image.create(264,240,false,Image.FORMAT_RGB8)
	var noise:=FastNoiseLite.new()
	noise.seed=2527
	noise.frequency=.065
	noise.fractal_octaves=3
	for x in 264:
		for y in 240:
			var wave:=TAU*y/240.
			var u:=x+noise.get_noise_2d(x,cos(wave)*12.)*3.+sin(wave+x*.27)*.8
			var a:=noise.get_noise_3d(u*4.,cos(wave)*5.,sin(wave)*5.)
			var b:=noise.get_noise_3d(u,cos(wave)*9.,sin(wave)*9.)
			var t:=clampf(.36+.21*sin(u*.1)+.52*a+.32*b+.08*cos(u*3.7),0,1)
			image.set_pixel(x,y,Color("1d1512").lerp(Color("664434"),t))
	return ImageTexture.create_from_image(image)

func rim(v,r:Rect2,metal:=STEEL) -> void:
	v.draw_rect(r.grow(2),DARK,false,2.)
	v.draw_rect(r,metal.darkened(.42),false,2.)
	v.draw_line(r.position,Vector2(r.end.x,r.position.y),metal.lightened(.28),2.)
	v.draw_line(r.position,Vector2(r.position.x,r.end.y),metal,2.)
	v.draw_rect(r.grow(-2),Color("0e0b0ad7"),false,1.)

func boards(v) -> void:
	if not grain: grain=timber()
	v.draw_rect(Rect2(255,0,15,720),Color("0c080874"))
	v.draw_texture_rect(grain,Rect2(0,0,264,720),true,Color(1.3,1.23,1.19) if v.royal_style else Color.WHITE)
	if v.royal_style:
		for y in [268,469]:
			v.draw_rect(Rect2(13,y,238,6),Color("20130c"))
			v.draw_line(Vector2(15,y),Vector2(248,y),Color("ab8247"),1.5)
		for x in [3,255]:
			v.draw_rect(Rect2(x,0,6,720),Color("996638"))
			for y in range(16,720,65):
				v.draw_line(Vector2(x,y),Vector2(x+5,y+18),Color("59341f"),1.4)
	for x in [9,58,105,160,211,255]:
		v.draw_line(Vector2(x,0),Vector2(x,720),Color("0f0908be"),3)
		v.draw_line(Vector2(x+2,0),Vector2(x+2,720),Color("ad795548"))
	for x in [0,254]:
		v.draw_rect(Rect2(x,0,10,720),Color("c68a5356"))
		rim(v,Rect2(x+1,0,8,720),Color("966849"))
	for y in [38,224,469,710]:
		v.draw_rect(Rect2(0,y-4,264,12),Color("100b09"))
		v.draw_rect(Rect2(4,y-2,256,8),Color("73482d"))
		v.draw_line(Vector2(4,y-2),Vector2(260,y-2),Color("ba8050"),2.)
		v.draw_line(Vector2(4,y+2),Vector2(260,y+2),Color("412417"))
		for x in [2,233]:
			var band:=Rect2(x,y-5,29,14)
			v.draw_rect(band,Color("53504a"))
			rim(v,band)
			for dx in [7,22]:
				var at:=Vector2(x+dx,y+2)
				v.draw_circle(at,4,DARK)
				v.draw_circle(at,3,BRASS.darkened(.25))
				v.draw_circle(at-Vector2.ONE,1.45,IVORY)

func zone(v,r:Rect2,key:String,hint:="") -> void:
	v.zones.append([r,key])
	if r.has_point(v.point): v.hover=hint

func keycap(v,r:Rect2,label:String,key:String,hint:="",active:=false,size:=14) -> void:
	var hot:=r.has_point(v.point)
	v.draw_rect(r,Color("815031e9") if active or hot else Color("231714b5"))
	if v.royal_style:
		var fill:=Color("7e532c") if active or hot else Color("312620")
		if r.position.y<35 and r.position.x>264: fill=Color("1e2628") if not (hot or active) else fill
		v.draw_rect(r.grow(-2),fill.darkened(.18))
		v.draw_rect(Rect2(r.position+Vector2(2,2),Vector2(r.size.x-4,r.size.y*.43)),fill.lightened(.075))
		v.draw_line(r.position+Vector2(2,2),r.position+Vector2(r.size.x-2,2),Color("edce8a77"),1)
	rim(v,r,BRASS if hot or active else Color("8b7c69"))
	v.caption(r.position+Vector2(0,r.size.y*.5+size*.36),label,size,IVORY if not active else Color("ffe69b"),r.size.x)
	zone(v,r,key,hint)

func menu(v) -> void:
	var bg:=Rect2(412,82,456,599)
	v.panel(bg,Color("221b18fc"),BRASS)
	v.text(Vector2(412,145),"遊戲選單",24,BRASS,456)
	keycap(v,Rect2(438,159,404,35),"自訂快捷鍵","bindings")
	var actions:=[
		["玩法　F1","help"],["戰報　F5","report"],["開啟音效" if v.muted else "關閉音效","sound"],
		["速度　×2" if v.speed==1 else "速度　×1","speed"],["關閉特效" if v.enhanced else "開啟特效","effects"],["切回舊介面　F2","layout"],
		["練習不存檔" if v.g.rules.practice else "立即存檔","save"],["返回主城　Home","home"],["重新開局","restart"],["戰役地圖" if v.g.rules.mission else "更換地圖　N","new_map"]]
	for i in actions.size():
		keycap(v,Rect2(438+i%2*208,208+floori(i/2.)*56,196,44),actions[i][0],actions[i][1],"",false,16)
	for i in 3:
		var option:String=["music","ambience","speech"][i]
		var title:String=["配樂 F6","環境 F7","回應 F8"][i]
		var enabled:bool=not v.muted and v.audio.get(option) and v.audio.levels[i]>0
		if option=="speech" and v.muted: title="全部靜音中"
		keycap(v,Rect2(438+137*i,501,130,44),title,option,"",enabled,15)
	keycap(v,Rect2(438,554,196,42),"戰役存檔與地圖" if v.g.rules.mission else "存檔與讀檔","records")
	keycap(v,Rect2(646,554,196,42),"主選單","main_menu")
	keycap(v,Rect2(438,610,404,48),"回到戰場　Esc","close","",true,17)

func portrait(v,p:S.Piece,r:Rect2) -> void:
	v.draw_rect(r,Color("231612") if p.red else Color("1d282e"))
	if v.royal_style:
		var shade:=Color("7e3125") if p.red else Color("31568c")
		for band in 9:
			v.draw_rect(Rect2(r.position+Vector2(0,band*r.size.y/9.),Vector2(r.size.x,r.size.y/9.+1)),shade.darkened(.64-.07*band))
	rim(v,r)
	r=r.grow(-4)
	if p.kind>=S.GUARD and p.variant: S.Corps.icon(v,p.variant,p.red!=v.g.rules.clan,r)
	elif p.kind==S.HALL and p.variant: S.Industry.render(v,-p.variant,r,Color.WHITE,p.red)
	elif p.kind==S.FARM and p.variant: S.Industry.render(v,p.variant,r,Color.WHITE,p.red)
	elif p.kind<=S.MINE: v.show_house(p.kind,r,p.red)
	elif p.kind==S.TREE: v.show_tree(p.variant,r)
	elif not v.royal_style and p.red!=v.g.rules.clan:
		var frames:SpriteFrames=v.PEON if p.kind==S.WORKER else v.ENEMY
		var a:=frames.get_frame_texture("idle_se",0) as AtlasTexture
		v.draw_texture_rect_region(a.atlas,r,a.region)
	else: v.faction_icon(p.red,p.kind==S.WORKER,r)

func bar(v,r:Rect2,f:float,color:Color) -> void:
	v.draw_rect(r.grow(2),DARK)
	v.draw_rect(r,Color("312923"))
	r.size.x*=clampf(f,0.,1.)
	v.draw_rect(r,color)
	v.draw_line(r.position,Vector2(r.end.x,r.position.y),color.lightened(.33))

func info(v,p:S.Piece) -> Dictionary:
	var g:S=v.g
	if not p:
		v.caption(Vector2(0,309),"赤牙氏族" if g.rules.clan else "星鐵王國",22,BRASS,264)
		v.caption(Vector2(0,353),"農民  %d　　 軍隊  %d"%[g.count(S.WORKER),g.count(S.GUARD)],16,IVORY,264)
		v.caption(Vector2(0,391),"探索  %d%%"%g.sight.percent(),15,IVORY,264)
		return {}
	var roles:={}
	var k:=p.kind
	var title:String=S.RED_NAMES[k] if p.red else S.NAMES[k]
	if k>=S.GUARD: title=S.Corps.RED[p.variant] if p.red!=g.rules.clan else S.Corps.BLUE[p.variant]
	if k==S.FARM or (k==S.HALL and p.variant): title=S.Industry.building_name(g,p)
	var hp:=0
	var total:=0
	for id in v.selected:
		hp+=g.things[id].hp
		total+=g.things[id].total
	if v.selected.size()>1:
		if v.selected.any(func(id):return g.things[id].kind!=k or g.things[id].variant!=p.variant): title="混合部隊"
		title+=" × %d"%v.selected.size()
	portrait(v,p,Rect2(18,276,80,76))
	zone(v,Rect2(18,276,80,76),"portrait","定位選取的單位")
	bar(v,Rect2(19,358,78,6),float(hp)/total,Color("ce5131") if p.red else Color("69ae28"))
	v.caption(Vector2(10,382),"%d / %d"%[hp,total],12,IVORY,96)
	v.caption(Vector2(103,301),title,18,IVORY,146)
	var status:String={"escort":"護衛中","shelter":"避難中","idle":"待命","move":"移動中","gather":"採集中","return":"搬運中","build":"施工中","attack":"攻擊中","hold":"原地防禦","scout":"偵察中","assault":"進攻主堡","advance":"沿路迎敵","aid":"前往支援","patrol":"來回巡邏"}.get(p.task,"駐防中")
	if k<=S.BARRACKS:
		status=["訓練農民","人口 +6","訓練盾衛"][k]
		if k==S.FARM and p.variant: status="氏族設施" if p.red!=g.rules.clan else "王國設施"
		if g.Industry.producer(g,p):
			status={-1:"農民",0:"步兵",3:"騎兵",5:"法術",16:"空軍"}[g.Industry.facility(g,p)]+"　·　待命"
			if p.queue: status="訓練"+S.Corps.label(g,p,p.first_role())
			var job:String=v.rally_job(p)
			if job: status=("訓練中" if p.queue else "集結")+"　·　"+job
		if g.research.busy(p): status=g.research.title(g,g.research.jobs[p.id].x)+"中"
		if p.progress<1: status="施工 %d%%"%int(p.progress*100.)
	if k in [S.MINE,S.TREE]: status="剩餘資源"
	if p.red: status=S.Opponent.LABEL.get(p.task,"赤牙氏族")
	elif p.kind==S.GUARD and p.task=="idle" and p.wait>v.g.tick and v.g.tick-p.last_strike<6: status="交戰中"
	v.caption(Vector2(103,331),status,15,v.RED if p.red else BRASS,146)
	if p.red:
		v.caption(Vector2(0,415),"視野內戰士　%d 名"%v.visible_count(S.RAIDER),15,IVORY,264)
	elif k==S.GUARD:
		keycap(v,Rect2(564,674,100,33),"姿態 "+S.Corps.MIND[p.stance],"mind","對選取的部隊切換防禦、主動追擊或固守")
		keycap(v,Rect2(672,674,100,33),"優先 "+S.Corps.AIM[p.priority],"aim","自動迎敵時優先攻擊最近、殘血、遠程或建築")
		zone(v,Rect2(105,335,144,29),"info","%s　%s　有效射程 %d～%d"%[S.Corps.PROTECTION[p.variant],S.Corps.ATTACK[p.variant],maxi(1,S.Corps.MINIMUM[p.variant]),S.Corps.REACH[p.variant]])
		v.caption(Vector2(103,362),"攻擊 %d　射程 %d"%[S.Corps.POWER[p.variant],S.Corps.REACH[p.variant]],14,IVORY,146)
		for id in v.selected:
			var unit:S.Piece=g.things[id]
			var type:=unit.variant if unit.kind==S.GUARD else -1
			if not roles.has(type): roles[type]=[]
			roles[type].append(id)
		if roles.size()>1:
			keycap(v,Rect2(105,365,65,21),"兵種" if not v.by_role else "成員","by_role","切換兵種與個別名冊")
		if v.selected.size()==1:
			# Use the empty roster row for the selected unit's armor and damage type.
			v.draw_rect(Rect2(18,390,226,36),Color("150f0ab0"))
			for i in 2:
				var x:=18+113*i
				v.icon("hold" if i==0 else "attack",Vector2(x+25,408))
				var label:String=(S.Corps.PROTECTION if i==0 else S.Corps.ATTACK)[p.variant]
				v.caption(Vector2(x+45,414),label,15,IVORY)
		elif roles.size()>1 and v.by_role:
			var width:=mini(39,230/roles.size())
			var x:=132.-width*roles.size()*.5
			for role in roles:
				var a:S.Piece=g.things[roles[role][0]]
				var r:=Rect2(x,390,width-2,38)
				portrait(v,a,r)
				v.caption(Vector2(x,426),str(roles[role].size()),13,IVORY,width)
				var label:String=(S.Corps.RED if g.rules.clan else S.Corps.BLUE)[role] if role>=0 else "農民"
				zone(v,r,"filter_"+str(role),"只選取"+label+"　× "+str(roles[role].size()))
				x+=width
		else:
			var pages:=ceili(v.selected.size()/6.)
			if v.roster>=pages: v.roster=0
			if pages>1: keycap(v,Rect2(174,365,71,21),"%d/%d ▶"%[v.roster+1,pages],"roster","翻頁查看其他成員")
			for i in mini(6,v.selected.size()-v.roster*6):
				var a:S.Piece=g.things[v.selected[i+v.roster*6]]
				var r:=Rect2(17+39*i,390,34,32)
				portrait(v,a,r)
				bar(v,Rect2(r.position.x,424,34,3),float(a.hp)/a.total,GREEN if a.hp*3>a.total else v.RED)
				zone(v,r,"unit%d"%a.id,"生命　%d / %d"%[a.hp,a.total])
		keycap(v,Rect2(17,434,130,28),g.field_orders.NAMES[g.formations]+" · 戰術 F4","tactics","切換五種陣型、追擊距離、同步行軍及護衛")
		keycap(v,Rect2(151,434,94,28),"整隊","regroup","在隊伍中心重組陣型")
	elif k==S.WORKER:
		keycap(v,Rect2(106,337,134,23),"預排建造","plan_mode","預排建造，動工時扣款",v.plan_mode,13)
		v.caption(Vector2(103,377),"攜帶　%d"%p.cargo if v.selected.size()==1 else "閒置　%d 名"%g.jobs().idle.size(),14,IVORY,146)
		var jobs:=g.jobs()
		for i in 2:
			var job:String=["gold","wood"][i]
			var y:=390+i*37
			var count:int=jobs[[S.MINE,S.TREE][i]].size()
			keycap(v,Rect2(18,y,127,31),["採金","伐木"][i]+"　%d 名"%count,"select_"+job,"定位這組農民")
			keycap(v,Rect2(153,y,41,31),"−","less_"+job,"調回一人",false,19)
			keycap(v,Rect2(201,y,43,31),"+","more_"+job,"增派一人",false,19)
	elif k<=S.BARRACKS:
		if p.progress<1: bar(v,Rect2(21,409,219,10),p.progress,BRASS)
		elif v.selected.size()==1 and g.research.busy(p): research_progress(v,p,false)
		elif p.queue and g.Industry.producer(g,p):
			v.caption(Vector2(103,365),"佇列　%d / 5"%p.queue,15,IVORY,146)
			S.Corps.queue_strip(v,p,Vector2(19,393),42)
			v.caption(Vector2(15,456),g.works.state(g,p),14,BRASS,232)
	elif k in [S.MINE,S.TREE]:
		v.caption(Vector2(0,418),"剩餘　%d"%p.hp,15,IVORY,264)

	return roles

# Draw compact, distinct silhouettes. A keycap and a verb stay readable at 720p.
func glyph(v,key:String,at:Vector2,p:S.Piece) -> void:
	var dest:=Rect2(at-Vector2(20,19),Vector2(40,38))
	match key:
		"home","defend": v.show_house(S.HALL,dest,false)
		"guards","workers","idle":
			v.faction_icon(false,key!="guards",dest)
		"assault","enemy_base","focus": v.show_house(0,dest,true)
		"deliver":
			v.show_house(S.HALL,dest,false)
			v.icon("gold",at+Vector2(10,8))
		"build":
			v.show_house(S.FARM,dest,false)
			v.draw_circle(at+Vector2(10,9),10,DARK)
			v.draw_line(at+Vector2(4,9),at+Vector2(16,9),GREEN,3)
			v.draw_line(at+Vector2(10,3),at+Vector2(10,15),GREEN,3)
		"stop":
			var corners:=PackedVector2Array()
			for i in 8: corners.append(at+Vector2.from_angle(PI*(i+.5)/4.)*16)
			v.draw_colored_polygon(corners,Color("ac3929"))
			corners.append(corners[0])
			v.draw_polyline(corners,Color("ebb788"),2,true)
			v.draw_line(at-Vector2(8,0),at+Vector2(8,0),IVORY,4)
		"move","refund","cancel_research":
			var d:=1 if key=="move" else -1
			var shape:=PackedVector2Array()
			for pt in [[-17,-5],[0,-5],[0,-14],[19,0],[0,14],[0,5],[-17,5]]:
				shape.append(at+Vector2(pt[0]*d,pt[1]))
			v.draw_colored_polygon(shape,Color("71b441") if d==1 else Color("d17645"))
			shape.append(shape[0])
			v.draw_polyline(shape,IVORY,1.7,true)
		"patrol","follow":
			for i in 2:
				var angle:=PI*i
				v.draw_arc(at,14,angle+.21,angle+2.52,18,BRASS,3.4,true)
				var d:=Vector2.from_angle(angle+2.52)
				v.draw_colored_polygon(PackedVector2Array([at+d*7,at+d*20,at+d*11+d.orthogonal()*9]),IVORY)
		"hold":
			var edge:=PackedVector2Array()
			for pt in [[-14,-11],[0,-16],[14,-11],[12,6],[0,17],[-12,6],[-14,-11]]:
				edge.append(at+Vector2(pt[0],pt[1]))
			v.draw_colored_polygon(edge,Color("204c93"))
			v.draw_polyline(edge,BRASS,2.6,true)
			v.icon("star",at)
		"attack":
			for d in [-1,1]:
				var b:=Vector2(d,-1)
				v.draw_line(at-b*14,at+b*15,Color("6b442c"),5,true)
				v.draw_line(at-b*6,at+b*15,Color("d5e5ea"),5,true)
				v.draw_line(at-b*6,at+b*15,Color.WHITE,1.5,true)
				v.draw_line(at-b*7-b.orthogonal()*6,at-b*7+b.orthogonal()*6,BRASS,4,true)
		"demolish":
			v.show_house(1,dest,false)
			for d in [-1,1]:
				v.draw_line(at-Vector2(d,1)*14,at+Vector2(d,1)*14,v.RED,4,true)
		"fell":
			v.show_tree(1,dest)
			v.icon("work",at+Vector2(8,5))
		"repair": v.icon("build",at)
		"overview","help": v.icon("star",at)
		_: v.icon(key,at)

const ACTIONS:={
	"move":["移動","M","移動"],
	"stop":["停止","S","停止目前行動"],"attack":["攻擊","A","沿路迎敵或集火"],
	"patrol":["巡邏","P","指定終點，來回巡邏"],"hold":["駐守","H","留在原地防禦"],
	"defend":["回防","C","回到主城前方集結"],
	"assault":["進軍","X","尋找並進攻赤牙主堡"],
	"follow":["跟隨","","跟隨進攻中的盾衛"],"workers":["農民","F","選取所有農民"],"guards":["軍隊","U","選取所有部隊"],
	"fell":["單棵","","只砍指定樹木，送回後待命"],
	"work":["採集","G","採集金礦或木材"],"repair":["維修","R","維修或接手工地"],"build":["建造","B","建造房屋與工事"],
	"idle":["閒置","I","找下一名閒置農民"],"home":["主城","","定位我方主城"],
	"cancel_research":["取消研發","","取消並退回全部費用"],
	"refund":["取消末位","","取消末位並退款"],"deliver":["交貨","","將攜帶的資源送回後待命"],
	"demolish":["拆除","Del","拆除建築，退回部分資源"],"focus":["集火","","所有盾衛集火這個目標"]
}

func building_details(v,b:S.Piece,compact:bool,role:=-1) -> void:
	var g:S=v.g
	var ids:=g.research.available_for_selection(v)
	var x:=477 if compact else 18
	var y:=638 if compact else 408
	var price_x:=x+(80 if compact else 90)
	var font_size:=12 if compact else 13
	if role>=0:
		var price:=g.train_cost(b,role)
		var fee:="%d金  %d木  %d秒"%[price[0],price[1],S.Corps.duration(g,b,role)]
		var prefix:String=v.controls.label(S.Corps.TRAIN_KEYS[S.Industry.roles(g,b).find(role)])+"  "
		v.caption(Vector2(x,y),prefix+S.Corps.label(g,b,role),13,IVORY)
		v.caption(Vector2(price_x,y),fee,font_size,BRASS)
		y+=34
	elif not compact and ids.size()==1: y+=13
	for i in ids.size():
		var id:int=ids[i]
		var why:=g.research.reason(g,b,id)
		var cost:=g.research.fee(g,id)
		var detail:="%d金  %d木  %d秒"%[cost[0],cost[1],g.research.SECONDS[id]]
		if why and why!="資源不足": detail=why
		var name:=g.research.KEYS[i]+"  "+g.research.title(g,id)
		v.caption(Vector2(x,y),name,13,IVORY)
		v.caption(Vector2(price_x,y),detail,font_size,BRASS if not why else (GREEN if why=="已完成" else v.MUTED))
		y+=34

func research_progress(v,b:S.Piece,compact:bool) -> void:
	var g:S=v.g
	var ratio:=g.research.fraction(g,b)
	var job:Vector2i=g.research.jobs[b.id]
	var percent:=floori(100.0*(g.tick-job.y)/g.research.duration(g,job.x))
	var label:="%d%%　剩餘 %d 秒"%[percent,g.research.remaining(g,b)]
	if compact:
		v.caption(Vector2(306,696),"研發中",13,BRASS)
		v.caption(Vector2(477,643),g.research.title(g,g.research.jobs[b.id].x),16,IVORY)
		bar(v,Rect2(477,656,188,10),ratio,BRASS)
		v.caption(Vector2(477,692),label,14,BRASS)
	else:
		bar(v,Rect2(20,405,222,11),ratio,BRASS)
		v.caption(Vector2(15,447),label,15,IVORY,232)

func lock_badge(v,r:Rect2) -> void:
	v.draw_rect(r.grow(-3),Color("0a10146b"))
	var c:=r.position+Vector2(r.size.x-14,12)
	v.draw_arc(c,4,PI,TAU,10,v.GOLD,2,true)
	v.draw_rect(Rect2(c-Vector2(6,0),Vector2(12,9)),v.GOLD)
	v.draw_circle(c+Vector2(0,4),1.7,DARK)

func research_cell(v,b:S.Piece,r:Rect2,id:int,slot:int) -> void:
	var g:S=v.g
	var why:=g.research.reason(g,b,id)
	var hot:=r.has_point(v.point)
	var center:=Vector2(r.get_center().x,r.position.y+24)
	var icon_rect:=Rect2(center-Vector2(22,20),Vector2(44,40))
	v.draw_rect(r,Color("59422a") if hot else Color("172129"))
	v.draw_rect(Rect2(r.position+Vector2(3,3),r.size-Vector2(6,26)),Color("263339"))
	match id:
		0,3: S.Industry.render(v,-1 if id==0 else -2,icon_rect)
		1,2: v.icon("attack" if id==1 else "hold",center)
		4,5: S.Corps.icon(v,id-4,g.rules.clan,icon_rect)
		6: v.icon("pop",center)
		7: S.Corps.icon(v,3 if g.rules.clan else 4,g.rules.clan,icon_rect)
		8,9: S.Industry.render(v,id-1,icon_rect)
	if why: v.draw_rect(r.grow(-2),Color("100f1090"))
	rim(v,r,BRASS if hot else STEEL)
	v.caption(r.position+Vector2(5,17),g.research.KEYS[slot],12,BRASS)
	v.caption(Vector2(r.position.x,r.end.y-7),g.research.title(g,id),14,IVORY if not why else v.MUTED,r.size.x)
	zone(v,r,"research_"+str(id),g.research.hint(g,b,id))

func commands(v,p:S.Piece) -> void:
	skills.reset()
	var projects:Array=v.g.research.available_for_selection(v)
	var first_project:=-1
	var preview_role:=-1
	var keys:=["workers","guards","home","idle"]
	if p:
		if p.red: keys=["focus","assault","guards"]
		elif p.kind in [S.MINE,S.TREE]: keys=["workers","idle","home"]
		elif p.kind==S.GUARD:
			keys=["guards","home"]
		elif p.kind==S.WORKER:
			keys=["move","attack","stop","work","repair","deliver","build","fell","hold"]
		else:
			keys=["","","","","","","","","demolish"]
			if v.selected.size()==1 and v.g.research.busy(p):
				keys[0]="cancel_research"
			elif v.g.owns_producer(p):
				var available:=S.Industry.roles(v.g,p)
				for i in available.size(): keys[i]="role_"+str(available[i])
				if p.queue: keys[5]="refund"
				# The wolf stable has two recruits plus a research project.
				if projects: first_project=6 if p.kind==S.BARRACKS else available.size()
			elif projects: first_project=0
	for i in 9:
		var r:=Rect2(14+80*(i%3),481+75*floori(i/3.),75,69)
		if first_project>=0 and i>=first_project and i<first_project+projects.size():
			research_cell(v,p,r,projects[i-first_project],i-first_project)
			continue
		if i>=keys.size() or keys[i]=="":
			v.draw_rect(r,Color("10090859"))
			rim(v,r,Color("57402e"))
			continue
		var key:String=keys[i]
		var role:=int(key.get_slice("_",1)) if key.begins_with("role_") else -1
		var spec:Array=ACTIONS[key] if role<0 else [S.Corps.label(v.g,p,role),S.Corps.TRAIN_KEYS[i],S.Corps.hint(v.g,p,role)]
		var short:String=v.controls.label(spec[1])
		var hint:String=spec[2]
		if short: hint+="　["+short+"]"
		var active:bool=v.action==key
		var hot:=r.has_point(v.point)
		v.draw_rect(r,Color("322419") if hot else Color("141618"))
		v.draw_rect(Rect2(r.position+Vector2(3,3),Vector2(69,43)),Color("282729") if not active else Color("294621"))
		if v.royal_style:
			v.draw_rect(r.grow(-2),Color("172129") if not hot else Color("59422a"))
			v.draw_rect(Rect2(r.position+Vector2(3,3),Vector2(69,42)),Color("263339") if not active else Color("365330"))
			v.draw_line(r.position+Vector2(4,45),r.position+Vector2(71,45),Color("756344"),1)
		rim(v,r,GREEN if active else (BRASS if hot else STEEL))
		if role>=0:
			if i==0 or hot: preview_role=role
			S.Corps.portrait(v,p,role,Rect2(r.position+Vector2(17,3),Vector2(42,41)))
			if S.Industry.need(v.g,role): lock_badge(v,r)
		else: glyph(v,key,r.position+Vector2(38,24),p)
		if short: v.caption(r.position+Vector2(5,17),short,12,BRASS)
		v.caption(r.position+Vector2(0,62),spec[0],13 if spec[0].length()>4 else 15,IVORY,75)
		zone(v,r,key,hint)
	if (preview_role>=0 or first_project>=0) and not p.queue:
		building_details(v,p,false,preview_role)

func ledger(v):
	var g:S=v.g
	var jobs:=g.jobs()
	var rate:=g.income()
	v.panel(Rect2(310,59,660,598))
	v.text(Vector2(310,107),"村莊經濟",25,BRASS,660)
	v.text(Vector2(310,145),"近一分鐘入庫　黃金 +%d　木材 +%d"%[rate.x,rate.y],17,IVORY,660)
	v.text(Vector2(310,177),g.mine_forecast(),16,v.MINT,660)
	for i in 2:
		var name:String=["gold","wood"][i]
		var y:=194+i*54
		var count:int=jobs[[S.MINE,S.TREE][i]].size()
		v.button(Rect2(357,y,226,43),["採金","伐木"][i]+"　%d 人　·　查看"%count,"select_"+name)
		v.button(Rect2(591,y,58,43),"−","less_"+name)
		v.button(Rect2(657,y,58,43),"+","more_"+name)
		v.button(Rect2(723,y,186,43),"派出閒置農民","idle_"+name)
	v.text(Vector2(310,328),"閒置 %d　　施工或維修 %d　　其他 %d"%[jobs.idle.size(),jobs.build.size(),jobs.other.size()],17,IVORY,660)
	v.button(Rect2(357,350,552,45),"閒置農民就近維修　"+("已開啟" if g.maintenance else "已關閉"),"repair_auto","",g.maintenance)
	v.button(Rect2(357,405,272,45),"耗盡自動轉派　"+("開啟" if g.auto_transfer else "關閉"),"auto_transfer","",g.auto_transfer)
	v.button(Rect2(637,405,272,45),"立即轉派礦工　%d 人"%g.exhausted.size(),"transfer")
	v.button(Rect2(357,460,552,45),"切換城鎮中心　·　共 %d 座"%g.count(S.HALL,true),"next_hall")
	v.button(Rect2(357,515,552,45),"礦區調度　·　入庫、往返與轉派預覽","mines")
	v.button(Rect2(357,572,552,44),"返回戰場　Esc","close")

func resources(v) -> void:
	for wing in v.g.wings:
		if wing.side==1:
			keycap(v,Rect2(277,6,126,29),"盟軍 "+S.Coalition.CALLS[wing.get("directive",0)],"allies","指定集結、求援、同步進攻與撤回")
	keycap(v,Rect2(411,6,51,29),"經濟","ledger","查看收支、分派人手、維修與切換分城")
	var g:S=v.g
	keycap(v,Rect2(466,6,54,29),"總覽","production","F3　查看佇列與研發、切換避難、定位建築")
	var paid:=g.income()
	for i in 3:
		var pos:=Vector2(551+123*i,19)
		var value:String=[str(g.gold),str(g.wood),"%d / %d"%[g.pop(),g.cap()]][i]
		v.draw_rect(Rect2(pos-Vector2(14,14),Vector2(28,28)),Color("181713de"))
		rim(v,Rect2(pos-Vector2(14,14),Vector2(28,28)),BRASS)
		v.icon(["gold","wood","pop"][i],pos)
		v.caption(pos+Vector2(21,7),value,16 if i==2 else 19,IVORY)
		var tip:String=["黃金　+%d / 分"%paid.x,"木材　+%d / 分"%paid.y,"人口含訓練中的單位"][i]
		zone(v,Rect2(pos-Vector2(15,17),Vector2(116,34)),"info",tip)
	if not skills.available(v):
		var remaining:=maxi(0,g.field_orders.POWER_COOLDOWN-(g.tick-g.command_tick))
		var effect:=maxi(0,g.field_orders.POWER_DURATION-(g.tick-g.command_tick))
		var title:String=g.field_orders.name_for(g)
		if remaining: title+=" %d"%ceili((effect if effect else remaining)*.2)
		keycap(v,Rect2(895,6,72,29),title,"power",g.field_orders.BENEFITS[int(g.rules.clan)][int(g.field_orders.alternate)]+"　8 秒／冷卻 45 秒　F4 切換",effect>0)
	v.caption(Vector2(976,26),v.clock_text(g.tick),16,IVORY)
	keycap(v,Rect2(1051,6,66,29),"戰報","report","F5　查看這一局的戰報")
	keycap(v,Rect2(1126,6,66,29),"× 2" if v.speed>1 else "× 1","speed","切換速度",v.speed>1)
	keycap(v,Rect2(1201,6,67,29),"靜音" if v.muted else "音效","sound","切換遊戲音效",v.muted)
	if v.saves.problem: v.caption(Vector2(280,26),"無法自動存檔",15,v.RED)

func objectives(v) -> void:
	var g:S=v.g
	if g.conquered: return
	if g.rules.mission:
		keycap(v,Rect2(278,665,392,43),g.chapter.goal(g),"mission_focus",g.chapter.MAIN[g.rules.mission],false,15)
	elif g.rules.practice:
		v.caption(Vector2(280,696),"自由練習　·　不存檔",15,IVORY)

func draw(v) -> void:
	boards(v)
	keycap(v,Rect2(12,5,74,27),"選單","menu","存檔、音效、玩法與介面")
	keycap(v,Rect2(94,5,74,27),"繼續" if v.paused else "暫停","pause","Pause 暫停或繼續",v.paused)
	keycap(v,Rect2(176,5,76,27),"全圖 V","overview","查看整張地圖")
	v.hud_map()
	rim(v,v.MAP.grow(2),BRASS)
	keycap(v,Rect2(15,237,73,27),"農民 "+v.controls.label("F"),"workers","全選農民")
	keycap(v,Rect2(95,237,73,27),"軍隊 "+v.controls.label("U"),"guards","全選部隊")
	keycap(v,Rect2(175,237,74,27),"閒置 %d"%v.g.jobs().idle.size(),"idle","I　定位閒置農民")
	objectives(v)
	var p:S.Piece=v.g.things.get(v.selected[0]) if not v.selected.is_empty() else null
	if v.builder_page: v.Builder.draw(v)
	else:
		var roster:=info(v,p)
		if skills.available(v): skills.draw(v,self,p,roster)
		else: commands(v,p)
	resources(v)
	for i in v.GROUP_DIGITS.size():
		var digit:int=v.GROUP_DIGITS[i]
		var team:Array=v.members(KEY_0+digit)
		var slot:=Rect2(783+i*37,674,36,33)
		var hint:="編隊 %d　Ctrl + %d"%[digit,digit] if team.is_empty() else "編隊 %d　連按兩次定位"%digit
		keycap(v,slot,str(digit) if team.is_empty() else "","squad_"+str(digit),hint,not team.is_empty() and team==v.selected)
		if not team.is_empty():
			v.caption(slot.position+Vector2(2,11),str(digit),10,BRASS)
			v.caption(slot.position+Vector2(0,23),str(team.size()),14,IVORY,36)
			var current:=0
			var total:=0
			for id in team:
				current+=v.g.things[id].hp
				total+=v.g.things[id].total
			bar(v,Rect2(slot.position.x+3,701,30,3),float(current)/total,GREEN)
	for i in v.g.plans.size():
		var job:Dictionary=v.g.plans[i]
		var x:int=588+143*i
		keycap(v,Rect2(x,49,99,33),str(i+1)+"  "+v.g.plan_name(job),"locate_"+str(i),v.g.plan_status())
		keycap(v,Rect2(x+103,49,33,33),"×","drop_"+str(i),"取消預排",false,17)
	if v.g.rules.mission: keycap(v,Rect2(1164,674,102,33),"戰役地圖","story_map","自動儲存並返回戰役地圖")
	var tip:String=v.battle_status()
	if tip!="": v.caption(Vector2(280,649),tip,16,Color("ffe293"))
	if v.help or v.confirm!="" or v.g.result!="": v.modal()
