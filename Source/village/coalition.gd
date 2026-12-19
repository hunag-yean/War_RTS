extends RefCounted
## Each computer wing owns a mining camp, a wallet, one miner and an army.
## The main faction provides shared vision and the victory objective only.
const NAMES=["","翠羽盟軍","灰狼軍團"]
const COLORS=[Color.WHITE,Color("65ee98"),Color("dd8dff")]

static func site(g,red:bool)->Array:
	var base:Vector2i=g.land.red.gate if red else g.land.blue.gate
	var other:Vector2i=g.land.blue.gate if red else g.land.red.gate
	var mines:=[]
	for m in g.things.values():
		if m.kind==g.MINE and m.near(base)>14 and m.near(other)>14: mines.append(m)
	mines.sort_custom(func(a,b):return a.near(base)<b.near(base))
	var roads:={}
	for path in g.land.trails:
		for c in path: roads[c]=true
	for m in mines:
		for r in range(6,16):
			for offset in [Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE,-Vector2i.ONE]:
				var at:Vector2i=m.at+r*offset
				var rect:=Rect2i(at,g.SIZE[g.FARM])
				if g.site_problem(g.FARM,at,true)!="": continue
				if g.cells(rect).any(func(c):return roads.has(c)): continue
				if g.route(rect).distance_at(base)==g.Flow.INF_COST: continue
				if g.route(rect).distance_at(m.at+g.land.MINE_GATE)>20: continue
				return [at,m.id]
	return []

static func found(g,side:int):
	var red:=side==2
	var pair:=site(g,red)
	if not pair: return
	var b=g.add(g.FARM,pair[0],red)
	b.banner=side
	b.variant=10
	g.update_footprint(b.area,true)
	var wing:={"side":side,"base":b.id,"mine":pair[1],"money":155,"trained":0,"next":70}
	g.wings.append(wing)
	for i in 3: spawn(g,wing,b,i==0)

static func spawn(g,w:Dictionary,b,miner:bool):
	var exits:Array=g.spaces(b.area,true)
	if not exits: return
	var kind:int=g.WORKER if miner else (g.RAIDER if b.red else g.GUARD)
	var p=g.add(kind,exits.back(),b.red,b.banner)
	if miner:
		p.task="gather"
		p.cargo_kind=g.MINE
		p.resource=w.mine
	else:
		g.equip(p,[0,1,2,3,4][w.trained%5])
		p.task="wing"
		p.goal=g.land.posts[b.banner-1]
		w.trained+=1

const CALLS=["自動","支援","進攻","集結","求援","同步","撤回"]

static func wing(g):
	for w in g.wings:
		if w.side==1: return w
	return null

static func menu(v):
	var w=wing(v.g)
	if not w: return
	v.panel(Rect2(321,126,638,459))
	v.text(Vector2(321,182),"翠羽盟軍　·　"+CALLS[w.get("directive",0)],24,v.GOLD,638)
	v.text(Vector2(321,222),"指定已探索的位置。盟軍會優先保衛自己的營地。",16,v.MUTED,638)
	for i in 3:
		v.button(Rect2(351+i*196,248,186,47),["自動應援","保衛主城","進攻敵營"][i],"wing_"+str(i))
		v.button(Rect2(351+i*196,310,186,47),["指定集結點","指定求援點","同步進攻"][i],"wing_"+str(i+3))
	v.text(Vector2(321,402),"同步進攻會在 3 秒後帶領選取的部隊迎敵。",16,v.CREAM,638)
	v.text(Vector2(321,434),"求援持續 25 秒。按右鍵可取消選點。",16,v.MUTED,638)
	v.button(Rect2(351,479,284,51),"撤回援軍","wing_6")
	v.button(Rect2(645,479,284,51),"返回戰場","close")

static func defend(g,b)->bool:
	for enemy in g.forces.values():
		if enemy.red and enemy.kind==g.RAIDER and b.near(enemy.at)<=7 and g.seen(enemy): return true
	return false

static func request(g,mode:int,cell:Vector2i,ids:Array)->bool:
	var w=wing(g)
	var base=g.forces.get(w.base) if w else null
	if not base:
		g.alert("盟軍營地已失守")
		return false
	var ready:=[]
	for p in g.forces.values():
		if p.banner==1 and p.kind==g.GUARD and p.hp*3>=p.total: ready.append(p)
	ready.sort_custom(func(a,b):return base.near(a.at)<base.near(b.at))
	if mode in [3,4,5]:
		if not g.land.bounds.has_point(cell) or not g.sight.explored[cell.x+cell.y*g.land.side]:
			g.alert("請先偵察指定地點")
			return false
		if defend(g,base) or ready.size()<2:
			g.alert("盟軍營地遇襲，暫時無法支援" if defend(g,base) else "盟軍兵力不足，至少留一人駐守")
			return false
		if mode==5 and not ids:
			g.alert("請先選取我方進攻部隊")
			return false
		# Only resolve occupied or blocked tiles when currently visible.
		if g.sight.visible(cell):
			cell=g.destination(cell,{})
			if cell==g.INVALID or g.route(Rect2i(cell,Vector2i.ONE),true).distance_at(ready[-1].at)==g.Flow.INF_COST:
				g.alert("盟軍找不到支援路線")
				return false
	w.directive=mode
	w.point=cell
	w.go=g.tick+15 if mode==5 else g.tick
	w.expire=g.tick+125 if mode==4 else -1
	w.party=[]
	w.sync={}
	if mode in [3,4,5]:
		for p in ready.slice(1,4): w.party.append(p.id)
		if mode==5:
			for id in ids:
				var p=g.forces.get(id)
				if p and not p.red and not p.banner and p.kind==g.GUARD: w.sync[id]=[p.task,p.goal,p.target]
		g.alert("翠羽派出 %d 人　·　%s"%[w.party.size(),"3 秒後同步進攻" if mode==5 else CALLS[mode]],"flag")
	else: g.alert("翠羽盟軍　·　"+CALLS[mode])
	assign(g,w,base,ready)
	return true

static func assign(g,w,b,ranks:Array)->bool:
	if w.get("directive",0)<3: return false
	if w.directive!=6 and ((w.expire>=0 and g.tick>=w.expire) or defend(g,b) or ranks.size()<2):
		w.directive=6
		w.sync.clear()
		g.alert("盟軍已撤回營地")
	var launched:bool=g.tick>=w.go
	if w.directive==5 and launched and w.sync:
		var committed:=[]
		for id in w.sync:
			var p=g.forces.get(id)
			if p and not p.red and not p.banner and p.kind==g.GUARD and w.sync[id]==[p.task,p.goal,p.target]:
				committed.append(id)
		if committed: g.deploy(committed,w.point,"advance")
		w.sync.clear()
		g.alert("盟軍已出擊","flag")
	var at_home:=true
	var spare:int=maxi(0,ranks.size()-1)
	for p in ranks:
		var send:bool=w.directive!=6 and p.id in w.party and p.hp*3>=p.total and spare>0
		if send: spare-=1
		p.goal=w.point if send and launched else (p.at if send else b.area.get_center())
		if b.near(p.at)>3: at_home=false
		if b.near(p.at)<=2: p.hp=mini(p.total,p.hp+4)
	if at_home and w.directive==6: w.directive=0
	return true

static func plan(g):
	for w in g.wings:
		var b=g.forces.get(w.base)
		if not b: continue
		var miner:=false
		var ranks:=[]
		for p in g.forces.values():
			if p.banner!=w.side: continue
			if p.kind==g.WORKER: miner=true
			elif p.kind>=g.GUARD: ranks.append(p)
		if g.tick>=w.next and w.money>=60 and (not miner or ranks.size()<7):
			w.money-=60
			w.next=g.tick+95
			spawn(g,w,b,not miner)
		if not b.red and assign(g,w,b,ranks): continue
		for p in ranks:
			if p.hp*3<p.total: p.goal=b.area.get_center()
			elif b.red and g.ai.level>=3 and g.ai.pressure(g,g.land.red.gate)>0: p.goal=g.land.red.gate
			elif b.red and g.ai.level>=3 and g.ai.report_at>=0 and ranks.size()>=3: p.goal=g.ai.economic
			elif not b.red and w.get("directive",0)==1: p.goal=g.land.blue.gate
			elif not b.red and w.get("directive",0)==2: p.goal=g.land.red.gate
			elif not b.red and g.incidents: p.goal=g.land.blue.gate
			elif ranks.size()>=4 and g.tick>220:
				p.goal=g.land.blue.gate if b.red else g.land.red.gate
			else: p.goal=g.land.posts[b.banner-1]
			if b.near(p.at)<=2: p.hp=mini(p.total,p.hp+4)

static func act(g,p):
	var best=null
	var score:=12
	if not p.red:
		var w=wing(g)
		if w and w.get("directive",0)>=3:
			var b=g.forces.get(w.base)
			if b and p.goal==b.area.get_center() and b.near(p.at)>3: score=2
			elif b and p.goal==b.area.get_center(): score=6
			elif g.tick<w.go: score=2
	for q in g.forces.values():
		if q.red==p.red or (not p.red and not g.seen(q)): continue
		if p.red and g.ai.level>=3:
			g.ai.eyes.update({Vector3i(p.at.x,p.at.y,10):true})
			if not g.ai.eyes.sees(q.area): continue
		var cost:int=q.near(p.at)+(3 if q.kind<g.WORKER else 0)
		if cost<score:
			score=cost
			best=q
	if best: return best
	if p.at.distance_squared_to(p.goal)>8:
		var dest:Vector2i=p.goal if g.graph.open(p.goal) else g.destination(p.goal,{})
		if dest!=g.INVALID: g.advance(p,g.route(Rect2i(dest,Vector2i.ONE),true))
	return null
