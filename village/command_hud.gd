extends RefCounted
## The right rail manages labour and the save slot. Reports always use friendly positions.
const S=preload("res://settlement.gd")
const CARD:=Color("0b1c2df5")
const GOLD:=Color("f4cd82")
const SOFT:=Color("b8cad9")
const MINT:=Color("8fe8bf")
const HOT:=Color("ff9b7b")

static func resources(v) -> void:
	var g:S=v.g
	var paid:=g.income()
	for i in 3:
		var x:=193+i*112
		v.icon(["gold","wood","pop"][i],Vector2(x,24))
		var value:String=[str(g.gold),str(g.wood),"%d/%d"%[g.pop(),g.cap()]][i]
		v.text(Vector2(x+19,22),value,18,v.CREAM)
		var sub:="人口" if i==2 else "+%d / 分"%paid[i]
		v.text(Vector2(x+19,40),sub,12,SOFT if i==2 else MINT)
		var r:=Rect2(x-15,0,106,48)
		v.zones.append([r,"ledger" if i<2 else "info"])
		if r.has_point(v.point):
			v.hover=["黃金　·　近 60 秒入庫　·　點擊查看經濟","木材　·　近 60 秒入庫　·　點擊查看經濟","人口包含排隊中的新兵"][i]

static func projects(v) -> void:
	var g:S=v.g
	if g.plans.is_empty() and v.filtered(S.WORKER).is_empty(): return
	var box:=Rect2(390,63,586,67)
	v.panel(box,CARD)
	v.button(Rect2(400,75,112,42),"預排模式" if v.plan_mode else "立即建造","plan_mode","點此切換立即建造或預排工地",v.plan_mode,16)
	if g.plans.is_empty():
		var quick:=g.count(S.FARM)+g.count(S.BARRACKS)==0
		var hint:="選下方建築，再點綠點預排" if v.plan_mode else "點左側切換預排，或按住 Shift 放置"
		v.text(Vector2(528,91),hint,14,v.CREAM)
		v.text(Vector2(528,114),"最多預排 3 座，動工時才扣資源",14,SOFT)
		if quick: v.button(Rect2(808,75,157,42),"預排農舍＋兵營","pair","自動尋找兩塊空地，依序建造",false,16)
	else:
		var hint:=g.plan_status()
		if hint=="": hint="依序動工，點名稱定位"
		v.text(Vector2(526,85),"建造佇列  %d / 3    ·    %s"%[g.plans.size(),hint],14,GOLD)
		for i in g.plans.size():
			var job:Dictionary=g.plans[i]
			var x:=525+148*i
			v.button(Rect2(x,91,107,32),str(i+1)+"  "+g.plan_name(job),"locate_"+str(i),"查看預排工地",false,14)
			v.button(Rect2(x+109,91,33,32),"×","drop_"+str(i),"取消此項預排",false,18)
	v.zones.append([box,"info"])

static func workers(v) -> void:
	var g:S=v.g
	var jobs:=g.jobs()
	var y:=260 if v.guide_open else 239
	if g.conquered: y=65
	var card:=Rect2(995,y,270,185 if v.workers_open else 52)
	v.panel(card,CARD)
	v.sprite(8,Rect2(1004,y+6,37,39))
	v.text(Vector2(1047,y+32),"農民 %d"%g.count(S.WORKER),16,GOLD)
	v.button(Rect2(1112,y+9,101,33),"閒置 %d  I"%jobs.idle.size(),"idle","輪流選取並定位閒置農民",not jobs.idle.is_empty(),14)
	v.button(Rect2(1219,y+9,36,33),"−" if v.workers_open else "+","fold","收合或展開農民調度",false,20)
	if v.workers_open:
		for i in 2:
			var row:=y+51+44*i
			var name:="採金" if i==0 else "伐木"
			var key:="gold" if i==0 else "wood"
			var count:int=jobs[S.MINE if i==0 else S.TREE].size()
			var r:=Rect2(1006,row,139,38)
			v.draw_rect(r,Color("2b4d62") if r.has_point(v.point) else Color("172f42"))
			v.icon(key,r.position+Vector2(21,19))
			v.text(Vector2(1047,row+25),name,15,v.CREAM)
			v.text(Vector2(1091,row+25),"%d 人"%count,15,MINT if count else SOFT,51)
			v.zones.append([r,"select_"+key])
			if r.has_point(v.point): v.hover="選取所有"+name+"農民"
			v.button(Rect2(1153,row,46,38),"−","less_"+key,"讓一名"+name+"農民待命，保留貨物",false,20)
			v.button(Rect2(1207,row,46,38),"+","more_"+key,"優先派閒置農民，否則從另一項採集調一人",false,20)
		v.draw_line(Vector2(1010,y+143),Vector2(1250,y+143),Color("3c5261"),1)
		v.text(Vector2(1012,y+170),"施工維修 %d    ·    其他 %d"%[jobs.build.size(),jobs.other.size()],14,SOFT)
		v.button(Rect2(1192,y+150,61,28),"全選 F","workers","選取所有農民",false,13)
	v.zones.append([card,"info"])
	var save_rect:=Rect2(995,card.end.y+10,270,40)
	v.panel(save_rect,Color("091b2cdd"),Color("475d6b"))
	v.button(Rect2(save_rect.position+Vector2(6,5),Vector2(96,30)),"戰報 "+v.clock_text(g.tick),"report","Tab  查看戰報，暫停戰局",false,14)
	var label:String="已存 "+v.clock_text(v.saved_tick) if v.saved_tick>=0 else "自動存檔"
	if v.saves.problem: label="未能儲存"
	v.text(save_rect.position+Vector2(103,26),label,13,HOT if v.saves.problem else MINT,86)
	v.button(Rect2(save_rect.position+Vector2(191,5),Vector2(71,30)),"存檔","save","立即存到此裝置，重新開啟時可繼續",false,14)
	v.zones.append([save_rect,"info"])

# Refer to friendly territory or an already discovered landmark, never a hidden base.
static func location(v,cell:Vector2i) -> String:
	var g:S=v.g
	if cell.distance_squared_to(g.land.blue.center)<=121: return "我方"
	if g.keep_found and cell.distance_squared_to(g.land.red.center)<=121: return "敵營"
	for i in 2:
		if cell.distance_squared_to(g.land.posts[i])<=36: return S.Front.ROUTES[i]
	return v.compass(cell).left(2)

static func groups(v) -> void:
	var rail:=Rect2(995,503,270,49)
	v.panel(rail,CARD,Color("475d6b"))
	v.text(Vector2(999,533),"編隊",14,GOLD,39)
	for i in 6:
		var r:=Rect2(1039+37*i,507,34,41)
		var team:Array=v.members(KEY_4+i)
		var active:bool=not team.is_empty() and team==v.selected
		var hot:=r.has_point(v.point)
		v.panel(r,Color("734820") if active else Color("172f42"),GOLD if hot or active else Color("496174"),4)
		v.text(r.position+Vector2(0,15),str(i+4),12,GOLD,34)
		v.text(r.position+Vector2(0,33),"+" if team.is_empty() else str(team.size()),15,SOFT if team.is_empty() else MINT,34)
		if not team.is_empty():
			var hp:=0
			var max_hp:=0
			for id in team:
				hp+=v.g.things[id].hp
				max_hp+=v.g.things[id].total
			v.draw_rect(Rect2(r.position+Vector2(3,36),Vector2(28.*hp/max_hp,2)),MINT if hp*2>max_hp else HOT)
		v.zones.append([r,"squad_"+str(i+4)])
		if hot:
			v.hover="點擊建立編隊 %d  ·  Shift + %d"%[i+4,i+4] if team.is_empty() else "編隊 %d  ·  點選、再點定位，右鍵改編"%[i+4]
	v.zones.append([rail,"info"])

const SIGNAL=[Color("ff7866"),Color("ffcf58"),Color("9edcff")]

static func badge(v,at:Vector2,group:int,k:float) -> void:
	var color:Color=SIGNAL[group]
	v.draw_circle(at,7.5*k,Color("1e1720"))
	if group==0:
		v.draw_rect(Rect2(at+Vector2(-4,-2)*k,Vector2(8,6)*k),color)
		for x in [-4,-1,2]: v.draw_rect(Rect2(at+Vector2(x,-4)*k,Vector2(2,3)*k),color)
		v.draw_rect(Rect2(at+Vector2(-1,1)*k,Vector2(2,3)*k),v.INK)
	elif group==1:
		v.draw_colored_polygon([at+Vector2.UP*5*k,at+Vector2.RIGHT*5*k,at+Vector2.DOWN*5*k,at+Vector2.LEFT*5*k],color)
	else:
		for d in [-1,1]: v.draw_line(at+Vector2(-4*d,-4)*k,at+Vector2(4*d,4)*k,color,2*k,true)

static func alarms(v) -> void:
	var g:S=v.g
	for i in g.incidents.size():
		var report:Dictionary=g.incidents[i]
		var r:=Rect2(278 if v.classic else 81,61+47*i,236,41)
		var hot:=r.has_point(v.point)
		var group:int=report.get("sector",S.sector(report.kind))
		var col:Color=SIGNAL[group]
		v.panel(r,Color("713628f8") if hot else Color("251c20f4"),col)
		badge(v,r.position+Vector2(20,20),group,1.6)
		var state:String="受襲" if not report.lost else ("被毀" if report.kind<S.WORKER else "陣亡")
		v.text(r.position+Vector2(35,26),S.SECTORS[group],15,col,52)
		v.text(r.position+Vector2(91,26),state if report.lost else state+" ×"+str(report.get("hits",1)),14,Color("fff3e1"),77)
		v.text(r.position+Vector2(173,26),"定位 L" if not i else "定位",14,col,56)
		v.draw_rect(Rect2(r.position+Vector2(2,37),Vector2(232.*(1.-float(g.tick-report.tick)/S.REPORT_TIME),2)),col)
		v.zones.append([r,"alert_"+str(i)])
		if hot: v.hover="最近遇襲地點 (%d, %d)　點擊定位，保留指令"%[report.pos.x,report.pos.y]
		v.button(Rect2(r.end.x+4,r.position.y,61,41),"支援","aid_"+str(i),"只派目前選取的盾衛趕赴現場",false,15)

# Separate nearby symbols without moving the actual incident.
static func pin(area:Rect2,at:Vector2,used:Array) -> Vector2:
	var q:=at
	for shift in [Vector2.ZERO,Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2.ONE,-Vector2.ONE]:
		q=(at+shift*19).clamp(area.position+Vector2.ONE*9,area.end-Vector2.ONE*9)
		if not used.any(func(prev):return prev.distance_squared_to(q)<324): break
	used.append(q)
	return q

static func pulses(v,overview:bool) -> void:
	var g:S=v.g
	var t:=fposmod((g.tick+v.elapsed/S.STEP)*.19,1.)
	var used:=[]
	for i in g.incidents.size():
		var report:Dictionary=g.incidents[i]
		var at:Vector2=v.loc(report.pos)
		var group:int=report.get("sector",S.sector(report.kind))
		var col:Color=SIGNAL[group]
		if overview:
			at=v.map_to_overview(at)
			var mark:=pin(v.MAP,at,used)
			v.draw_line(at,mark,col,1.5,true)
			v.draw_arc(mark,7+4*t,0,TAU,32,Color(col,1.-.7*t),2,true)
			badge(v,mark,group,1.)
			var r:=Rect2(mark-Vector2(9,9),Vector2(18,18))
			v.zones.append([r,"alert_"+str(i)])
			if r.has_point(v.point): v.hover=S.SECTORS[group]+"受襲　點擊定位"
		elif g.tick-report.tick<15:
			v.ellipse(at,Vector2(30,18)*(1.+t),Color(col,.66-.57*t),1.7)

static func production(v,b:S.Piece) -> void:
	var kind:=S.WORKER if b.kind==S.HALL else S.GUARD
	var duration:int=S.TIMES[kind] if b.kind==S.HALL else S.Corps.TIME[b.first_role()]
	v.button(Rect2(697,622,186,80),"","train","訓練 1 名，按 T 也可下令")
	v.sprite(8 if kind==S.WORKER else 1,Rect2(704,636,50,52))
	v.text(Vector2(758,654),"訓練"+("農民" if kind==S.WORKER else (S.Corps.RED if v.g.rules.clan else S.Corps.BLUE)[b.variant])+"  "+v.controls.label("T"),15,v.CREAM)
	v.text(Vector2(758,680),"%d 金 %d 木"%v.g.train_cost(b),13,GOLD)
	v.button(Rect2(892,622,109,38),"批量 ×5","batch","依資源和人口，最多補到 5 名",false,15)
	v.button(Rect2(892,665,109,37),"連訓開啟" if b.repeating else "連訓關閉","repeat","佇列空時自動支付一名，點擊切換",b.repeating,14)
	v.panel(Rect2(1010,622,151,80),CARD)
	var line:="每名 %d 秒"%duration
	if b.queue:
		line="剩 %d 秒"%maxi(0,ceili(duration-b.trained*S.STEP))
		if v.g.pop()>v.g.cap(): line="等待人口"
		elif b.trained>=duration*5: line="出口受阻"
	elif b.repeating: line="等待人口" if v.g.pop()>=v.g.cap() else "等待資源或排程"
	v.text(Vector2(1011,646),"佇列  %d / 5"%b.queue,15,v.CREAM,149)
	v.draw_rect(Rect2(1025,657,120,6),Color("304556"))
	v.draw_rect(Rect2(1025,657,120*minf(1.,b.trained*S.STEP/duration),6),MINT)
	v.text(Vector2(1011,688),line,14,SOFT,149)
	v.button(Rect2(1170,622,98,80),"拆除","demolish","確認後拆除此建築",false,15)

# Draw only the lead unit's route through explored cells. Occupants may force detours.
static func route(v) -> void:
	var g:S=v.g
	var p:S.Piece
	for id in v.selected:
		var unit:S.Piece=g.things.get(id)
		if unit and not unit.red and unit.task in ["move","secure","scout","assault","attack","advance","patrol","aid"]:
			p=unit
			break
	if not p: return
	var target:S.Piece=g.things.get(p.target)
	var dry:=g.detour(p)
	var dest:=p.home if p.task=="secure" else p.goal
	var f:S.Flow
	if target and g.seen(target):
		f=g.route(target.area,false,dry)
	elif p.task=="scout":
		var next:=g.scout_waypoint(p)
		if next!=S.INVALID: f=g.route(Rect2i(next,Vector2i.ONE),true,dry)
	elif p.task=="assault":
		if not g.keep_found: return
		f=g.route(Rect2i(g.land.red.hall,S.SIZE[S.HALL]),false,dry)
	elif p.intercept!=S.INVALID and g.graph.open(p.intercept): f=g.route(Rect2i(p.intercept,Vector2i.ONE),true,dry)
	elif g.graph.open(dest): f=g.route(Rect2i(dest,Vector2i.ONE),true,dry)
	if not f: return
	var cell:=p.at
	var path:=PackedVector2Array([v.foot(p)])
	for j in g.land.side*2:
		var next:=f.downhill(cell,{},{})
		if next==cell or not g.sight.explored[next.y*g.land.side+next.x]: break
		cell=next
		path.append(v.loc(cell))
	if path.size()<2: return
	var tint:=MINT if p.task in ["move","secure"] else GOLD
	if p.task=="patrol": tint=Color("77dcff")
	if p.task=="aid": tint=HOT
	v.surface.draw_polyline(path,Color("0b1e25a0"),4,true)
	v.surface.draw_polyline(path,tint,1.6,true)
	for i in range(1,path.size(),2): v.surface.draw_circle(path[i],3,tint)
	if f.distance_at(cell)==0: v.ellipse(path[-1],Vector2(12,8),tint,2)
	if p.task=="patrol":
		for end:Vector2i in [p.goal,p.home]:
			if not g.sight.visible(end): continue
			var at:Vector2=v.loc(end)
			v.surface.draw_line(at,at-Vector2(0,32),Color("102537"),4,true)
			v.surface.draw_line(at,at-Vector2(0,32),tint,1.5,true)
			v.surface.draw_colored_polygon(PackedVector2Array([at-Vector2(0,32),at+Vector2(18,-26),at-Vector2(0,20)]),tint)
