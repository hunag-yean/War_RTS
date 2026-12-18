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
