extends RefCounted
## Frozen until the panel closes. Confirm rechecks every participant against the live sim.
const S=preload("res://settlement.gd")
const PAGE:=5
var rows:={}
var page:=0
var source:=0
var target:=0
var crew:=[]
var message:=""

func describe(g:S) -> Dictionary:
	var table:={}
	var crew_by_mine:={}
	for id in g.jobs()[S.MINE]:
		var p:S.Piece=g.forces[id]
		if not crew_by_mine.has(p.resource): crew_by_mine[p.resource]=[]
		crew_by_mine[p.resource].append(p)
	for m:S.Piece in g.things.values():
		if m.kind!=S.MINE or not g.seen(m): continue
		var best:=S.Flow.INF_COST
		var entry:=g.spaces(m.area)
		for b:S.Piece in g.forces.values():
			if b.red or b.banner or b.progress<1: continue
			if b.kind!=S.HALL and not (b.kind==S.FARM and b.variant==10): continue
			var path:=g.route(b.area,false,g.avoid_bridge)
			for c in entry: best=mini(best,path.distance_at(c))
		var estimate:=0 if best>=S.Flow.INF_COST else 13+2*best
		var miners:Array=crew_by_mine.get(m.id,[])
		var jam:=0
		var waiting:=false
		for p:S.Piece in miners:
			if p.blocked>=3: jam+=1
			if p.trip_started>=0 and g.tick-p.trip_started>2*estimate: waiting=true
		var paid:=0
		var total:=0
		var trips:=0
		for row:Vector4i in g.receipts:
			if row.y!=m.id: continue
			paid+=row.z
			if row.w>0:
				trips+=1
				total+=row.w
		var cycle:=float(total)/trips if trips else float(estimate)
		var state:="順暢" if trips else "觀察中"
		if not estimate: state="無法入庫"
		elif not miners: state="無人採集"
		elif jam: state="塞車 %d 人"%jam
		elif waiting or (trips and cycle>1.5*estimate): state="往返偏慢"
		elif m.hp<=200: state="即將耗盡"
		table[m.id]={"name":"%d, %d"%[m.at.x,m.at.y],"paid":paid,"count":miners.size(),"time":cycle*S.STEP,
			"estimate":estimate,"trips":trips,"state":state,"stock":m.hp}
	return table

func status(g:S) -> String:
	var stopped:=0
	for b:S.Piece in g.forces.values():
		if b.red or b.banner or b.kind>S.BARRACKS or b.progress>=1: continue
		if not g.jobs().build.any(func(id):return g.forces[id].target==b.id): stopped+=1
	if stopped: return "有 %d 座工地停工，請派農民繼續施工"%stopped
	var note:=g.plan_status()
	if note!="": return "預排工程　"+note
	return "只列目前看得見的金礦。往返以兩次交貨間隔計算，首趟先顯示估時。"

func eligible(g:S,from:int,to:int) -> Array:
	var picks:=[]
	if from==to or not rows.has(to) or not rows[to].estimate: return picks
	if from and not rows.has(from): return picks
	var mine:S.Piece=g.things.get(to)
	if not mine or mine.kind!=S.MINE or not g.seen(mine): return picks
	for p:S.Piece in g.forces.values():
		if p.red or p.banner or p.kind!=S.WORKER or p.cargo or p.waypoints or p.escort: continue
		if g.plans.any(func(job):return p.id in job.crew): continue
		if from:
			if p.task!="gather" or p.resource!=from or p.work: continue
		elif p.task!="idle": continue
		if g.route(mine.area,false,g.detour(p)).distance_at(p.at)>=S.Flow.INF_COST: continue
		picks.append(p.id)
	# Closest free worker first, never substitute a new worker after preview.
	picks.sort_custom(func(a,b):return mine.near(g.forces[a].at)<mine.near(g.forces[b].at))
	return picks

func preview(g:S,to:int,count:=1):
	target=to
	crew=eligible(g,source,to).slice(0,maxi(count,1))
	message=""
	if not rows.has(to) or not rows[to].estimate: message="缺少可達的城鎮中心或收集站"
	elif source==to: message="請選其他目的礦區"
	elif not crew: message="沒有可調派人手。可改選來源，或等待礦工交貨。"

func commit(g:S) -> bool:
	rows=describe(g)
	var possible:=eligible(g,source,target)
	if not crew or crew.any(func(id):return id not in possible):
		crew.clear()
		message="派工條件已變，請重新預覽"
		return false
	g.order(crew,g.things[target].at,target)
	g.alert("已調派 %d 名農民到礦區 (%s)"%[crew.size(),rows[target].name])
	crew.clear()
	return true

func open(v):
	rows=describe(v.g)
	page=0
	source=0
	target=0
	crew=[]
	message=""
	v.confirm="mines"

func act(v,key:String):
	if key=="close": v.confirm=""
	elif key=="back_ledger": v.confirm="ledger"
	elif key=="next_mines": page=(page+1)%maxi(1,ceili(rows.size()/float(PAGE)))
	elif key=="send_mine":
		if commit(v.g): v.confirm=""
	elif key=="mine_more" or key=="mine_less": preview(v.g,target,crew.size()+(1 if key=="mine_more" else -1))
	elif key.begins_with("mine_from_"):
		source=int(key.trim_prefix("mine_from_"))
		target=0
		crew.clear()
		message=""
	elif key.begins_with("mine_to_"): preview(v.g,int(key.trim_prefix("mine_to_")))
	elif key.begins_with("mine_visit_"):
		var b:S.Piece=v.g.things.get(int(key.trim_prefix("mine_visit_")))
		if b and v.g.seen(b):
			v.focus_at(v.loc(b.area.get_center()))
			v.confirm=""

func draw(v):
	var g:S=v.g
	v.panel(Rect2(162,49,956,620))
	v.text(Vector2(194,96),"礦區調度",25,v.GOLD)
	v.text(Vector2(340,92),"近 60 秒入庫　+%d 金"%g.income().x,17,v.MINT)
	v.button(Rect2(829,65,119,40),"返回經濟","back_ledger")
	v.button(Rect2(960,65,127,40),"關閉 Esc","close")
	v.text(Vector2(194,132),status(g),16,v.CREAM)
	for i in 6: v.text(Vector2([198,302,388,477,582,687][i],174),["座標","餘金","人數","往返","入庫","狀態"][i],15,v.GOLD)
	if not rows: v.text(Vector2(195,268),"目前視野內沒有金礦，請派人探路。",17,v.CREAM)
	var index:=0
	for id in rows.keys().slice(page*PAGE,page*PAGE+PAGE):
		var row:Dictionary=rows[id]
		var y:=188+index*50
		v.panel(Rect2(182,y,916,46),Color("132b38") if id!=target else Color("224738"))
		v.button(Rect2(188,y+4,91,38),row.name,"mine_visit_"+str(id),"定位礦區",false,15)
		var time:String=("估 " if not row.trips else "")+"%.1f 秒"%row.time if row.time else "—"
		for i in 5:
			var val:String=[str(row.stock),str(row.count),time,"+"+str(row.paid),row.state][i]
			v.text(Vector2([287,367,439,551,645][i],y+29),val,16,v.CREAM,[73,71,111,95,119][i])
		v.button(Rect2(782,y+5,136,36),"目前來源" if id==source else "從此調出","mine_from_"+str(id),"只選已交貨、尚未開採的礦工",id==source,15)
		v.button(Rect2(926,y+5,157,36),"調入預覽","mine_to_"+str(id),"先檢查路線與人手",id==target,16)
		index+=1
	v.button(Rect2(190,447,220,41),"從閒置調出　%d 人"%g.jobs().idle.size(),"mine_from_0","",not source,16)
	if rows.size()>PAGE: v.button(Rect2(910,447,174,41),"換頁　%d / %d"%[page+1,ceili(rows.size()/float(PAGE))],"next_mines")
	var line:="先選調出來源，再點目的礦區的「調入預覽」。"
	if message: line=message
	elif crew:
		var before:int=rows[source].count if source else g.jobs().idle.size()
		var after:int=rows[target].count
		line="%s　%d → %d 人　　　　礦區 (%s)　%d → %d 人"%["礦區 ("+rows[source].name+")" if source else "閒置",before,before-crew.size(),rows[target].name,after,after+crew.size()]
	v.text(Vector2(191,529),line,19,v.MINT if crew else v.GOLD)
	v.text(Vector2(191,560),"保留施工、預排、搬運與移動中的人手。採礦中途不強制換工。",15,v.CREAM)
	if crew:
		v.button(Rect2(191,587,65,51),"−","mine_less")
		v.text(Vector2(256,621),"%d 人"%crew.size(),19,v.GOLD,105)
		v.button(Rect2(361,587,65,51),"+","mine_more")
		v.button(Rect2(825,587,258,51),"確認轉派　%d 人"%crew.size(),"send_mine","",true)
