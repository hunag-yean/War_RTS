extends RefCounted
## Production, worker safety and linear public works. Soldiers already paid for
## keep their role even when the player picks a different unit for the next order.
var auto_shelter:=false
var line:Array=[]
var mason:=0
var road_mode:=false
var roads:Dictionary={}
var warning:=""
var delay:=0

func schedule(g,ids:Array,command:String,role:=-1):
	if not ids or command not in ["train","refund"]: return
	var first=g.forces.get(ids[0])
	if not g.owns_producer(first): return
	var b=first
	for id in ids:
		var other=g.forces.get(id)
		if not g.owns_producer(other) or g.Industry.facility(g,other)!=g.Industry.facility(g,first): continue
		if command=="refund":
			if other.queue:
				g.recruit(other,true)
				return
		elif not g.research.busy(other) and (g.research.busy(b) or other.queue<b.queue): b=other
	if command=="train": g.recruit(b,false,role)

func state(g,b)->String:
	if g.research.busy(b): return "研發 %d 秒"%g.research.remaining(g,b)
	if b.progress<1: return "建造 %d%%"%int(b.progress*100)
	if b.queue:
		if g.pop()>g.cap(): return "人口超額"
		var length:int=g.TIMES[g.WORKER] if b.kind==g.HALL else g.Corps.TIME[b.first_role()]
		var remaining:int=length-floori(b.trained*.2)
		return "出口受阻" if b.trained>=length*5 else "剩 %d 秒"%maxi(1,remaining)
	return "待命"

func dashboard(v):
	var g=v.g
	var ids:Array=v.ids(g.HALL)+v.ids(g.BARRACKS)+v.ids(g.FARM).filter(func(id):return g.Industry.producer(g,g.forces[id]) or g.research.jobs.has(id))
	var pages:=maxi(1,ceili(ids.size()/6.0))
	v.production_page=posmod(v.production_page,pages)
	v.panel(Rect2(182,43,916,630))
	v.text(Vector2(220,90),"生產與研發",26,v.GOLD)
	v.text(Vector2(418,88),"人口 %d / %d　　 黃金 %d　　 木材 %d"%[g.pop(),g.cap(),g.gold,g.wood],17)
	v.button(Rect2(853,60,205,40),"農民避難　"+("開" if auto_shelter else "關"),"safety","",auto_shelter)
	v.button(Rect2(218,116,221,39),"全選兵營","all_camps")
	v.button(Rect2(448,116,221,39),"全選城鎮中心","all_halls")
	v.button(Rect2(678,116,380,39),"取消剩餘工程　%d 段"%line.size() if line else "目前無排定的道路或城牆","clear_line")
	for i in 6:
		var idx:int=v.production_page*6+i
		if idx>=ids.size(): break
		var b=g.forces[ids[idx]]
		var y:=172+63*i
		v.button(Rect2(218,y,165,53),g.Industry.building_name(g,b)+"  "+str(b.id),"find_"+str(b.id))
		v.text(Vector2(400,y+34),state(g,b),16,v.MINT)
		for j in b.recruits.size():
			var r:=Rect2(520+j*56,y+3,47,46)
			v.draw_rect(r,v.INK)
			if b.kind==g.HALL or b.recruits[j]==0: v.faction_icon(false,b.kind==g.HALL,r)
			else: g.Corps.icon(v,b.recruits[j],g.rules.clan,r)
		if b.queue:
			var length:int=g.TIMES[g.WORKER] if b.kind==g.HALL else g.Corps.TIME[b.first_role()]
			v.draw_rect(Rect2(520,y+50,47*minf(1,b.trained*.2/length),3),v.MINT)
			v.button(Rect2(811,y+4,114,44),"退回末位","undo_"+str(b.id))
		if g.research.busy(b):
			v.text(Vector2(520,y+33),g.research.title(g,g.research.jobs[b.id].x),16,v.GOLD)
			v.draw_rect(Rect2(520,y+43,260,4),v.SLATE)
			v.draw_rect(Rect2(520,y+43,260*g.research.fraction(g,b),4),v.GOLD)
		elif b.progress>=1: v.button(Rect2(934,y+4,124,44),"生產","open_"+str(b.id))
	v.button(Rect2(219,596,239,43),"下一頁　%d / %d"%[v.production_page+1,pages],"page")
	v.button(Rect2(467,596,591,43),"返回戰場　Esc","close")

func control(v,key:String):
	match key:
		"page": v.production_page+=1
		"safety": auto_shelter=not auto_shelter
		"clear_line": line.clear()
		"all_camps","all_halls":
			var kind:int=v.BARRACKS if key=="all_camps" else v.HALL
			v.selected=v.ids(kind).filter(func(id):return v.g.forces[id].progress>=1)
			if not v.selected: v.g.alert("沒有已完工的"+v.g.NAMES[kind])
			v.cancel()
		"close": v.cancel()
		_:
			var id:=int(key.get_slice("_",1))
			var b=v.g.forces.get(id)
			if not b or b.red or b.banner: return
			if key.begins_with("find_"):
				v.cancel()
				v.selected=[id]
				v.focus_at(v.loc(b.area.get_center()))
			elif key.begins_with("undo_"): v.g.recruit(b,true)
			elif key.begins_with("open_") and v.g.owns_producer(b) and not v.g.research.busy(b):
				v.selected=[id]
				v.confirm="corps"

func shelter(g,p):
	if not auto_shelter or p.task not in ["idle","gather","return","build","shelter"]: return
	if p.task!="shelter":
		p.home=p.at
		p.task="shelter"
	p.refuge_until=g.tick+25

func evacuate(g,p):
	if g.tick>=p.refuge_until:
		var unsafe:=false
		for foe in g.forces.values():
			if foe.red and foe.kind==g.RAIDER and g.seen(foe) and (foe.near(p.at)<6 or foe.near(p.home)<6):
				unsafe=true
				break
		if unsafe: p.refuge_until=g.tick+10
		else:
			if p.target and g.forces.has(p.target): p.task="build"
			elif p.cargo: p.task="return"
			elif p.resource: p.task="gather"
			else: p.stop()
			return
	var hall=g.closest(p,g.HALL)
	if hall and hall.near(p.at)>1: g.advance(p,g.route(hall.area,false,g.detour(p)))

func update(g):
	if line: step_line(g)
	var status:=""
	for b in g.forces.values():
		if b.red or b.banner or not b.queue: continue
		var msg:=state(g,b)
		if msg in ["人口超額","出口受阻","人口已滿","資源不足","缺少設施"]:
			status=g.Industry.building_name(g,b)+"　"+msg
			break
	if status!=warning:
		warning=status
		delay=g.tick+10
	elif status and g.tick>=delay and g.note_time<=g.tick:
		g.alert(status,"warning")
		delay=g.tick+150

func segments(a:Vector2i,b:Vector2i,road:bool)->Array:
	var delta:=b-a
	var stride:=Vector2i.ONE if road else Vector2i(5,3)
	var along_x:=absi(delta.x)>=absi(delta.y)
	var step:=Vector2i(stride.x*signi(delta.x),0) if along_x else Vector2i(0,stride.y*signi(delta.y))
	var count:=1+roundi(absf(float(delta.x)/stride.x if along_x else float(delta.y)/stride.y))
	var result:=[]
	for i in mini(32 if road else 10,count): result.append(a+i*step)
	return result

func trace(v)->Array:
	var road:bool=v.special==14
	var a:Vector2i=v.tile(v.world(v.start if v.down or v.down_line else v.point))
	var b:Vector2i=v.tile(v.world(v.point))
	var shift:=Vector2i.ZERO if road else Vector2i(2,1)
	return segments(a-shift,b-shift,road)

func valid(g,at:Vector2i,road:bool)->bool:
	if road: return g.land.bounds.has_point(at) and g.sight.visible(at) and g.graph.open(at) and at not in roads and not g.land.bridge.has_point(at)
	return g.tech[3] and g.valid_site(g.FARM,at,11)

func plan_hint(v)->String:
	var n:=trace(v).size()
	return ("道路 %d 格　%d 木"%[n,2*n] if v.special==14 else "城牆 %d 段　%d 金 %d 木"%[n,45*n,25*n])+"　·　逐段扣款"

func preview(v):
	if not v.FIELD.has_point(v.point): return
	var road:bool=v.special==14
	for at in trace(v):
		var area:=Rect2(Vector2(at)*v.CELL,v.CELL if road else Vector2(v.Sim.SIZE[v.FARM])*v.CELL)
		var c:Color=v.MINT if valid(v.g,at,road) else v.RED
		v.draw_rect(area,Color(c,.32))
		v.draw_rect(area,c,false,2)

func plan(v)->bool:
	var crew:Array=v.filtered(v.WORKER)
	if not crew: return false
	if line:
		v.g.alert("已有工程進行中")
		return false
	var path:=trace(v)
	for at in path:
		if not valid(v.g,at,v.special==14):
			v.g.alert("部分區段無法施工")
			return false
	line=path
	mason=crew[0]
	road_mode=v.special==14
	step_line(v.g)
	return true

func step_line(g):
	var p=g.forces.get(mason)
	if not p or p.red or p.banner or p.kind!=g.WORKER:
		line.clear()
		g.alert("施工農民已陣亡，工程取消")
		return
	if p.task in ["build","shelter","move","attack"]: return
	var cell:Vector2i=line[0]
	if not road_mode:
		# The previous segment may have been built from inside the next one.
		var site:=Rect2i(cell,g.SIZE[g.FARM])
		if site.has_point(p.at):
			var exit:=Vector2i(-1,-1)
			var shortest:=2147483647
			for c in g.spaces(site,true):
				var d:int=p.at.distance_squared_to(c)
				if d<shortest:
					shortest=d
					exit=c
			if shortest<2147483647: g.move(p,exit)
			return
	if not valid(g,cell,road_mode): return
	if road_mode:
		if g.wood<2: return
		if p.near(cell)>1:
			g.move(p,cell)
			return
		g.wood-=2
		roads[cell]=true
		g.cue("mallet",cell)
	elif g.gold<45 or g.wood<25 or not g.build(g.FARM,cell,[p.id],11): return
	line.pop_front()

func draw_roads(v):
	var view:=Rect2(v.world(v.FIELD.position),v.FIELD.size/v.zoom)
	for cell in roads:
		var pos:Vector2=v.loc(cell)
		if not view.grow(32).has_point(pos): continue
		var center:=Rect2(pos-v.CELL*.5,v.CELL)
		v.surface.draw_rect(center,Color("826038"))
		for i in 4:
			var y:float=center.position.y+i*center.size.y/4
			v.surface.draw_rect(Rect2(center.position.x,y,center.size.x,center.size.y/4-1),Color("b89155").darkened(.05*((cell.x+cell.y+i)%3)))
			v.surface.draw_line(Vector2(center.position.x+3,y),Vector2(center.end.x-3,y),Color("cfac6a"),.9)
	for cell in line:
		var size:Vector2=v.CELL if road_mode else Vector2(v.Sim.SIZE[v.FARM])*v.CELL
		v.surface.draw_rect(Rect2(Vector2(cell)*v.CELL,size),Color("7adce97a"),false,2)

func capture(g)->Dictionary:
	var queues:={}
	var refuge:={}
	for p in g.forces.values():
		if p.recruits: queues[p.id]=p.recruits.duplicate()
		if p.task=="shelter": refuge[p.id]=p.refuge_until
	return {"queues":queues,"safety":auto_shelter,"refuge":refuge,"roads":roads.keys(),"line":line.duplicate(),"road":road_mode,"mason":mason}

func restore(g,data,legacy:=false)->bool:
	if not data is Dictionary or not data.get("queues",{}) is Dictionary or not data.get("refuge",{}) is Dictionary: return false
	for p in g.forces.values():
		# V31.2 saved a repeating flag and allowed other schools in barracks.
		p.repeating=false
		if p.banner: continue
		if p.queue and (not g.Industry.producer(g,p) or p.progress<1): return false
		if g.Industry.producer(g,p):
			if p.queue<0 or p.queue>5: return false
			var roles=data.get("queues",{}).get(p.id,[])
			if not roles is Array: return false
			if legacy and roles.size()==0 and p.queue:
				roles.resize(p.queue)
				roles.fill(p.variant)
			if roles.size()!=p.queue: return false
			for role in roles:
				if not role is int or role<0 or role>=g.Corps.BLUE.size(): return false
			p.recruits=roles.duplicate()
			if p.kind==g.BARRACKS: p.variant=0
			for i in range(p.queue-1,-1,-1):
				if roles[i] not in g.Industry.roles(g,p):
					if not legacy or p.kind!=g.BARRACKS: return false
					if not p.red: g.cancel_recruit(p,i)
					else:
						var fee:Array=g.Corps.PRICE[p.recruits.pop_at(i)]
						g.red_gold+=fee[0]
						g.red_wood+=fee[1]
						p.queue=p.recruits.size()
						p.trained=0
		if p.task=="shelter":
			var t=data.get("refuge",{}).get(p.id,0)
			if not t is int or p.kind!=g.WORKER: return false
			p.refuge_until=t
	if not data.get("safety",false) is bool or not data.get("road",false) is bool or not data.get("mason",0) is int: return false
	auto_shelter=data.get("safety",false)
	road_mode=data.get("road",false)
	mason=data.get("mason",0)
	if not data.get("roads",[]) is Array or not data.get("line",[]) is Array or data.get("line",[]).size()>32: return false
	for c in data.get("roads",[]):
		if not c is Vector2i or not g.land.bounds.has_point(c): return false
		roads[c]=true
	for c in data.get("line",[]):
		if not c is Vector2i or not g.land.bounds.has_point(c): return false
		line.append(c)
	return true
