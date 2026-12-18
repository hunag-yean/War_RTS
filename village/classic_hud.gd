extends RefCounted
## The command rail is drawn in logical screen pixels, independently of the map.
const S=preload("res://settlement.gd")
const Opening=preload("res://opening.gd")
const Command=preload("res://command_hud.gd")
const Front=preload("res://front_view.gd")
const BRASS:=Color("d8ac68")
const IVORY:=Color("fff5db")
const STEEL:=Color("99968a")
const DARK:=Color("100e0d")
const GREEN:=Color("a5ec72")
var grain:ImageTexture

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
		["玩法　H","help"],["戰報　Tab","report"],["開啟音效" if v.muted else "關閉音效","sound"],
		["速度　×2" if v.speed==1 else "速度　×1","speed"],["關閉特效　P" if v.enhanced else "開啟特效　P","effects"],["切回舊介面　F2","layout"],
		["教學不存檔" if v.g.rules.practice else "立即存檔","save"],["返回主城　Home","home"],["重新開局　R","restart"],["戰役地圖" if v.g.rules.mission else "更換地圖　N","new_map"]]
	for i in actions.size():
		keycap(v,Rect2(438+i%2*208,208+floori(i/2.)*56,196,44),actions[i][0],actions[i][1],"",false,16)
	for i in 3:
		var option:String=["music","ambience","speech"][i]
		var title:String=["配樂 F6","環境 F7","回應 F8"][i]
		keycap(v,Rect2(438+137*i,501,130,44),title,option,"",v.audio.get(option),15)
	keycap(v,Rect2(438,554,196,42),"戰役存檔與地圖" if v.g.rules.mission else "存檔與讀檔","records")
	keycap(v,Rect2(646,554,196,42),"主選單　F10","main_menu")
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

func info(v,p:S.Piece) -> void:
	var g:S=v.g
	if not p:
		v.caption(Vector2(0,296),"星鐵王國",23,BRASS,264)
		v.caption(Vector2(0,345),"左鍵框選　右鍵下令",16,IVORY,264)
		v.caption(Vector2(0,376),"滾輪縮放　中鍵拖曳",15,IVORY,264)
		v.caption(Vector2(0,419),"按 H 查看玩法",15,BRASS,264)
		return
	var k:=p.kind
	var title:String=S.RED_NAMES[k] if p.red else S.NAMES[k]
	if k>=S.GUARD: title=S.Corps.RED[p.variant] if p.red!=g.rules.clan else S.Corps.BLUE[p.variant]
	if k==S.FARM: title=S.Industry.title(p.variant,p.red!=g.rules.clan)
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
	var status:String={"escort":"護衛中","shelter":"避難中","idle":"待命","move":"移動中","gather":"採集中","return":"搬運中","build":"施工中","attack":"攻擊中","hold":"原地防禦","secure":"駐守據點","scout":"偵察中","assault":"進攻主堡","advance":"沿路迎敵","aid":"前往支援","patrol":"來回巡邏"}.get(p.task,"駐防中")
	if k<=S.BARRACKS:
		status=["訓練農民","人口 +6","訓練盾衛"][k]
		if k==S.FARM and p.variant: status="氏族設施" if p.red!=g.rules.clan else "王國設施"
		if k==S.BARRACKS: status="訓練"+(S.Corps.RED if g.rules.clan else S.Corps.BLUE)[p.variant]
		if p.queue:
			status=((S.Corps.RED if g.rules.clan else S.Corps.BLUE)[p.first_role()] if k==S.BARRACKS else "農民")+"　× %d"%p.queue
		if p.progress<1: status="施工 %d%%"%int(p.progress*100.)
	if k in [S.MINE,S.TREE]: status="剩餘資源"
	if p.red: status=S.Opponent.LABEL.get(p.task,"赤牙氏族")
	elif p.kind==S.GUARD and p.task=="idle" and p.wait>v.g.tick and v.g.tick-p.last_strike<6: status="交戰中"
	v.caption(Vector2(103,331),status,15,v.RED if p.red else BRASS,146)
	if p.red:
		v.caption(Vector2(0,415),"視野內戰士　%d 名"%v.visible_count(S.RAIDER),15,IVORY,264)
	elif k==S.GUARD:
		keycap(v,Rect2(680,674,100,33),"姿態 "+S.Corps.MIND[p.stance],"mind","對選取的部隊切換防禦、主動追擊或固守")
		keycap(v,Rect2(789,674,100,33),"優先 "+S.Corps.AIM[p.priority],"aim","自動迎敵時優先攻擊最近、殘血、遠程或建築")
		zone(v,Rect2(105,335,144,29),"info","%s　%s　有效射程 %d～%d"%[S.Corps.PROTECTION[p.variant],S.Corps.ATTACK[p.variant],maxi(1,S.Corps.MINIMUM[p.variant]),S.Corps.REACH[p.variant]])
		v.caption(Vector2(103,362),"攻擊 %d　射程 %d"%[S.Corps.POWER[p.variant],S.Corps.REACH[p.variant]],14,IVORY,146)
		var roles:={}
		for id in v.selected:
			var unit:S.Piece=g.things[id]
			var type:=unit.variant if unit.kind==S.GUARD else -1
			if not roles.has(type): roles[type]=[]
			roles[type].append(id)
		if roles.size()>1:
			keycap(v,Rect2(105,365,65,21),"兵種" if not v.by_role else "成員","by_role","切換兵種與個別名冊")
		if roles.size()>1 and v.by_role:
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
				zone(v,r,"unit%d"%a.id,"點擊定位　Shift 移除　Ctrl 選同類　%d / %d"%[a.hp,a.total])
		keycap(v,Rect2(17,434,130,28),g.field_orders.NAMES[g.formations]+" · 戰術 F4","tactics","切換五種陣型、追擊距離、同步行軍及護衛")
		keycap(v,Rect2(151,434,94,28),"整隊","regroup","在隊伍中心重組陣型")
	elif k==S.WORKER:
		keycap(v,Rect2(107,337,128,22),"工坊　O","industry","建築與科技",false,14)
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
		elif k!=S.FARM:
			var recruit:=S.WORKER if k==S.HALL else S.GUARD
			v.caption(Vector2(103,363),"%d 金　%d 木"%g.train_cost(p),14,IVORY,146)
			v.caption(Vector2(0,408),"訓練佇列　%d / 5"%p.queue if g.pop()<=g.cap() else "人口不足，訓練暫停",15,IVORY,264)
			bar(v,Rect2(21,419,219,7),p.trained*S.STEP/(S.TIMES[recruit] if k==S.HALL else S.Corps.TIME[p.first_role()]),GREEN)
			var duration:float=S.TIMES[recruit] if k==S.HALL else S.Corps.TIME[p.first_role()]
			var label:="右鍵指定集結點" if p.rally==S.INVALID else "已設集結旗"
			if p.queue: label+="　%d 秒"%ceili(maxf(0,duration-p.trained*S.STEP))
			v.caption(Vector2(0,453),label,14,BRASS,264)
	elif k in [S.MINE,S.TREE]:
		v.caption(Vector2(0,418),"派農民前來採集",15,IVORY,264)

# Draw compact, distinct silhouettes. A keycap and a verb stay readable at 720p.
func glyph(v,key:String,at:Vector2,p:S.Piece) -> void:
	var dest:=Rect2(at-Vector2(20,19),Vector2(40,38))
	match key:
		"site0","site1","site2","home","defend": v.show_house(int(key.right(1)) if key.begins_with("site") else S.HALL,dest,false)
		"guards","workers","idle","train","batch":
			var soldier:bool=key=="guards" or (key in ["train","batch"] and p and p.kind==S.BARRACKS)
			v.faction_icon(false,not soldier,dest)
			if key=="batch": v.caption(at+Vector2(7,16),"×5",13,IVORY)
		"gather_all":
			v.icon("wood",at+Vector2(6,-6))
			v.icon("gold",at+Vector2(-3,8))
		"assault","enemy_base","focus": v.show_house(0,dest,true)
		"assign": v.icon("work" if p.kind in [S.TREE,S.MINE] else "build",at)
		"split","supply":
			if key=="supply": v.draw_texture_rect_region(v.DETAILS,dest,Front.WAGON)
			else: v.draw_texture_rect_region(v.GROVE,dest,Front.STONE)
		"pair":
			v.show_house(1,Rect2(dest.position+Vector2(4,4)+Vector2(-7,-4),dest.size-Vector2(8,8)),false)
			v.show_house(2,Rect2(dest.position+Vector2(4,4)+Vector2(6,6),dest.size-Vector2(8,8)),false)
		"stop":
			var corners:=PackedVector2Array()
			for i in 8: corners.append(at+Vector2.from_angle(PI*(i+.5)/4.)*16)
			v.draw_colored_polygon(corners,Color("ac3929"))
			corners.append(corners[0])
			v.draw_polyline(corners,Color("ebb788"),2,true)
			v.draw_line(at-Vector2(8,0),at+Vector2(8,0),IVORY,4)
		"move","refund":
			var d:=1 if key=="move" else -1
			var shape:=PackedVector2Array()
			for pt in [[-17,-5],[0,-5],[0,-14],[19,0],[0,14],[0,5],[-17,5]]:
				shape.append(at+Vector2(pt[0]*d,pt[1]))
			v.draw_colored_polygon(shape,Color("71b441") if d==1 else Color("d17645"))
			shape.append(shape[0])
			v.draw_polyline(shape,IVORY,1.7,true)
		"patrol","repeat","follow":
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
		"plan_mode": v.icon("build",at)
		"overview","help": v.icon("star",at)
		_: v.icon(key,at)

const ACTIONS:={
	"gate":["開關門","","切換城門，開啟後雙方都可通行"],
	"move":["移動","M","再點地面，部隊只移動"],
	"stop":["停止","S","停止目前行動"],"attack":["攻擊","A","點空地沿路迎敵，點敵人集火"],
	"patrol":["巡邏","U","指定終點，來回巡邏"],"hold":["駐守","D","留在原地防禦"],
	"defend":["回防","C","回到主城前方集結"],"split":["分兵","Z","兩隊搶烽火臺，一隊守家"],
	"supply":["補給","Y","派盾衛前往補給車"],"assault":["進軍","X","尋找並進攻赤牙主堡"],
	"follow":["跟隨","","跟隨進攻中的盾衛"],"workers":["農民","F","選取所有農民"],"guards":["盾衛","G","選取所有盾衛"],
	"work":["工作","E","點金礦、樹木或待修建築"],"gather_all":["分工","","自動分配採金與伐木"],
	"site1":["農舍","1","增加人口上限"],"site2":["兵營","2","訓練盾衛"],"site0":["主城","3","城鎮中心"],
	"plan_mode":["預排","","切換預排模式，最多預排三座建築"],"pair":["村莊","","預排農舍與兵營，自動選址"],
	"idle":["閒置","I","找下一名閒置農民"],"home":["主城","","定位我方主城"],
	"industry":["工坊","O","建築與科技"],"tower_7":["箭塔","","95 金 55 木"],"tower_8":["砲塔","","140 金 95 木"],"corps":["兵種","K","選擇兵種"],"train":["訓練","T","訓練一名"],"batch":["批量","","一次最多訓練五名"],"repeat":["連訓","","切換連續訓練"],
	"refund":["取消","","退回一名訓練費用，停止連訓"],"assign":["派工","","派一名農民施工或採集"],
	"demolish":["拆除","Del","拆除建築，退回部分資源"],"focus":["集火","","所有盾衛集火這個目標"]
}

func commands(v,p:S.Piece) -> void:
	var keys:=["workers","guards","home","idle"]
	if p:
		if p.red: keys=["focus","assault","guards"]
		elif p.kind in [S.MINE,S.TREE]: keys=["assign","workers","idle"]
		elif p.kind==S.GUARD:
			keys=["move","attack","stop","patrol","hold","defend","split","supply","assault"]
			if v.g.conquered: keys=keys.slice(0,6)
			elif not v.marching().is_empty(): keys[7]="follow"
		elif p.kind==S.WORKER:
			keys=["move","stop","work","site1","site2","site0","gather_all","plan_mode","pair"]
		else:
			keys=["","","","","","","","","demolish"]
			if p.progress>=1 and p.kind!=S.FARM:
				keys[0]="train"
				keys[1]="batch"
				keys[2]="repeat"
				if v.filtered(p.kind).any(func(id):return v.g.forces[id].queue>0): keys[3]="refund"
				if p.kind==S.BARRACKS: keys[5]="corps"
			keys[6]="industry"
			if p.kind==S.FARM and p.variant in [12,13] and p.progress>=1: keys[0]="gate"
			if p.kind==S.FARM and p.variant==2 and p.progress>=1:
				keys[0]="tower_7"
				keys[1]="tower_8"
			if p.progress<1 or p.hp<p.total: keys[4]="assign"
	for i in 9:
		var r:=Rect2(14+80*(i%3),481+75*floori(i/3.),75,69)
		if i>=keys.size() or keys[i]=="":
			v.draw_rect(r,Color("10090859"))
			rim(v,r,Color("57402e"))
			continue
		var key:String=keys[i]
		var spec:Array=ACTIONS[key]
		var short:String=v.controls.label(spec[1])
		var hint:String=spec[2]
		if key in ["train","batch","repeat"]:
			var price:Array=v.g.train_cost(p)
			hint+="　每名 %d 金 %d 木"%price
			if p.queue>=5: hint+="　佇列已滿"
			elif v.g.pop()>=v.g.cap(): hint+="　需增加人口上限"
			elif v.g.gold<price[0] or v.g.wood<price[1]: hint+="　資源不足"
		if key=="supply" and not v.g.front.expected(): hint+="　等待補給車抵達"
		if key=="corps": hint+="　查看所需建築與資源"
		if short: hint+="　["+short+"]"
		var active:bool=v.action==key or (key=="plan_mode" and v.plan_mode) or (key=="repeat" and p.repeating)
		if key.begins_with("site"):
			var k:=int(key.right(1))
			active=v.place==k
			hint+="　"+v.costs(k)
		var hot:=r.has_point(v.point)
		v.draw_rect(r,Color("322419") if hot else Color("141618"))
		v.draw_rect(Rect2(r.position+Vector2(3,3),Vector2(69,43)),Color("282729") if not active else Color("294621"))
		if v.royal_style:
			v.draw_rect(r.grow(-2),Color("172129") if not hot else Color("59422a"))
			v.draw_rect(Rect2(r.position+Vector2(3,3),Vector2(69,42)),Color("263339") if not active else Color("365330"))
			v.draw_line(r.position+Vector2(4,45),r.position+Vector2(71,45),Color("756344"),1)
		rim(v,r,GREEN if active else (BRASS if hot else STEEL))
		if key=="gate": S.Industry.render(v,p.variant,Rect2(r.position+Vector2(15,4),Vector2(46,40)))
		elif key in ["industry","tower_7","tower_8"]: S.Industry.render(v,1 if key=="industry" else int(key.right(1)),Rect2(r.position+Vector2(15,4),Vector2(46,40)))
		elif key=="corps": S.Corps.icon(v,1,v.g.rules.clan,Rect2(r.position+Vector2(22,4),Vector2(35,40)))
		else: glyph(v,key,r.position+Vector2(38,24),p)
		if short: v.caption(r.position+Vector2(5,17),short,12,BRASS)
		v.caption(r.position+Vector2(0,62),spec[0],15,IVORY,75)
		zone(v,r,key,hint)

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
	v.text(Vector2(310,544),"只轉派至可見且能抵達的金礦。估時未計塞車及交戰。",15,IVORY,660)
	v.button(Rect2(357,572,552,44),"返回戰場　Esc","close")

func resources(v) -> void:
	for wing in v.g.wings:
		if wing.side==1:
			keycap(v,Rect2(277,6,126,29),"盟軍 "+["自動","支援","進攻"][wing.get("directive",0)],"allies","切換盟軍命令，自動回應警報、保衛主城或進攻敵營")
	keycap(v,Rect2(411,6,51,29),"經濟","ledger","查看收支、分派人手、維修與切換分城")
	var g:S=v.g
	keycap(v,Rect2(466,6,54,29),"生產","production","F3　查看佇列、切換避難、定位建築")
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
	var remaining:=maxi(0,225-(g.tick-g.command_tick))
	var effect:=maxi(0,40-(g.tick-g.command_tick))
	var title:String=g.field_orders.name_for(g)
	if remaining: title+=" %d"%ceili((effect if effect else remaining)*.2)
	keycap(v,Rect2(895,6,72,29),title,"power",g.field_orders.BENEFITS[int(g.rules.clan)][int(g.field_orders.alternate)]+"　8 秒／冷卻 45 秒　F4 切換",effect>0)
	v.caption(Vector2(976,26),v.clock_text(g.tick),16,IVORY)
	keycap(v,Rect2(1051,6,66,29),"戰報","report","Tab　查看這一局的戰報")
	keycap(v,Rect2(1126,6,66,29),"× 2" if v.speed>1 else "× 1","speed","切換速度",v.speed>1)
	keycap(v,Rect2(1201,6,67,29),"靜音" if v.muted else "音效","sound","切換遊戲音效",v.muted)
	if v.saves.problem: v.caption(Vector2(280,26),"無法自動存檔",15,v.RED)

func guide(v) -> void:
	var g:S=v.g
	if g.conquered: return
	if g.rules.mission:
		keycap(v,Rect2(278,665,392,43),g.chapter.goal(g)+"　◎ 定位","mission_focus",g.chapter.MAIN[g.rules.mission],true,15)
		return
	if g.rules.practice:
		keycap(v,Rect2(278,667,305,39),"新手教學　·　離開練習 F10","main_menu","回到主選單，保留原有進度")
		return
	if not v.guide_open:
		Front.hud(v)
		return
	var step:=Opening.next(g)
	if not v.marching().is_empty():
		step=Opening.option(5,"進攻主堡","沿路自動迎戰","返回主城" if v.following else "跟隨部隊","home" if v.following else "follow")
	var r:=Rect2(278,665,392,43)
	v.draw_rect(r,Color("141512dd"))
	rim(v,r,Color("8d7446"))
	v.caption(r.position+Vector2(11,27),"%d/5　%s"%[step.step,step.title],15,IVORY)
	var cta:=Rect2(466,670,199,33)
	keycap(v,cta,step.label,step.key if step.key!="" else "info",step.explain,step.key!="",14)
	zone(v,r,"info",step.explain)

func draw(v) -> void:
	boards(v)
	keycap(v,Rect2(12,5,74,27),"選單","menu","存檔、音效、玩法與介面")
	keycap(v,Rect2(94,5,74,27),"繼續" if v.paused else "暫停","pause","空白鍵暫停或繼續",v.paused)
	keycap(v,Rect2(176,5,76,27),"全圖 V","overview","查看整張地圖")
	v.hud_map()
	rim(v,v.MAP.grow(2),BRASS)
	keycap(v,Rect2(15,237,73,27),"農民 "+v.controls.label("F"),"workers","全選農民")
	keycap(v,Rect2(95,237,73,27),"軍隊 "+v.controls.label("G"),"guards","全選部隊")
	keycap(v,Rect2(175,237,74,27),"閒置 %d"%v.g.jobs().idle.size(),"idle","I　定位閒置農民")
	guide(v)
	var p:S.Piece=v.g.things.get(v.selected[0]) if not v.selected.is_empty() else null
	info(v,p)
	commands(v,p)
	resources(v)
	for i in 6:
		var team:Array=v.members(KEY_4+i)
		var slot:=Rect2(900+i*42,674,36,33)
		var hint:="點擊建立編隊 %d"%(i+4) if team.is_empty() else "編隊 %d　·　再點定位，右鍵改編，Shift 追加，Alt 移除"%(i+4)
		keycap(v,slot,str(i+4) if team.is_empty() else "","squad_"+str(i+4),hint,not team.is_empty() and team==v.selected)
		if not team.is_empty():
			v.caption(slot.position+Vector2(2,11),str(i+4),10,BRASS)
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
	Command.alarms(v)
	if v.g.rules.mission: keycap(v,Rect2(1164,674,102,33),"戰役地圖","story_map","自動儲存並返回戰役地圖")
	elif not v.g.conquered and not v.g.rules.practice: keycap(v,Rect2(1164,674,102,33),"野外爭奪" if v.guide_open else "開局指引","toggle_guide","切換烽火臺情報與開局指引")
	if v.g.rules.beacons and not v.g.conquered:
		var held:int=v.g.front.control
		var label:="控制雙臺 60 秒"
		if held:
			label=("我方" if held>0 else "赤牙")+("暫停 " if v.g.front.suspended() else "剩 ")+str(S.Rules.HOLD_SECONDS-floori(absi(held)*S.STEP))+" 秒"
		v.caption(Vector2(280,52),label,15,v.RED if held<0 else GREEN)
	for enemy:S.Piece in v.actors:
		if enemy.kind==S.RAIDER and enemy.task in ["recon","raid","flank"] and v.g.seen(enemy):
			var y:int=61+47*v.g.incidents.size()
			keycap(v,Rect2(278,y,194,35),"發現赤牙"+S.Opponent.LABEL[enemy.task]+"隊　查看","contact_"+str(enemy.id),"定位視野內的赤牙戰士",true)
			break
	var tip:String=v.g.note if v.g.tick<v.g.note_time else ""
	if v.paused: tip="已暫停　·　按空白鍵繼續"
	if v.action!="": tip={"escort":"點選友軍或建築護衛","retreat":"點選撤退位置","move":"點地面移動","attack":"點空地迎敵，點敵人集火","work":"點金礦、樹或待修建築","patrol":"點地面或小地圖設定巡邏終點"}[v.action]+"　·　右鍵取消"
	if v.place>=0 and v.special not in [11,14]:
		var why:String=v.g.site_problem(v.place,v.site(),false,-1,v.special) if v.FIELD.has_point(v.point) else ""
		tip=why if why!="" else v.build_hint()
	if v.place>=0 and v.special in [11,14]: tip=v.g.works.plan_hint(v)
	if v.hover!="": tip=v.hover
	if tip!="": v.caption(Vector2(280,649),tip,16,Color("ffe293"))
	if v.help or v.confirm!="" or v.g.result!="": v.modal()
