extends RefCounted
## Only present in save-isolated battles. Fortifications belong to the starting map.
var scene:=-1
var scan_at:=-1

func placement(g,origin:Vector2i,red:bool,id:int)->Vector2i:
	for r in 14:
		for y in range(-r,r+1):
			for x in range(-r,r+1):
				if maxi(absi(x),absi(y))!=r: continue
				var c:=origin+Vector2i(x,y)
				if g.site_problem(g.FARM,c,red,-1,id)!="": continue
				var base=g.land.red if red else g.land.blue
				if g.route(Rect2i(c,g.SIZE[g.FARM])).distance_at(base.worker(0))<g.Flow.INF_COST: return c
	return g.INVALID

func structure(g,red:bool,id:int,origin:Vector2i):
	var at:=placement(g,origin,red,id)
	if at==g.INVALID: return null
	var b=g.add(g.FARM,at,red)
	b.variant=id
	g.update_footprint(b.area,true)
	return b

func configure(g,n:int):
	scene=n
	if n<3: return
	for red in [false,true]:
		var base=g.land.red if red else g.land.blue
		var group:=[]
		var node=null
		for p in g.things.values():
			if p.kind==g.MINE and p.at==base.mine: node=p
			if p.red==red and p.kind>=g.GUARD: group.append(p)
		if n==3:
			var depot=structure(g,red,10,base.mine+Vector2i(0,5))
			if depot and node: depot.resource=node.id
			for i in 2: g.equip(group[i],3)
		elif n==4:
			for i in 4:
				g.equip(group[i],[3,1,2,3][i])
				if red:
					group[i].task="secure"
					group[i].goal=g.land.posts[i%2]
					group[i].home=group[i].goal
		else:
			var gate=structure(g,red,12,base.gate+Vector2i(-2,5))
			if gate:
				for dx in [-5,5]:
					var pos:Vector2i=gate.at+Vector2i(dx,0)
					if g.site_problem(g.FARM,pos,red,-1,11)=="": structure(g,red,11,pos)
			structure(g,red,4,base.center+Vector2i(6*base.side,4))
			g.equip(group[0],4)
			g.equip(group[1],2)
	g.update_sight()

func observed(g,m)->bool:
	if scene<0: return true
	if scan_at!=g.tick:
		scan_at=g.tick
		var viewers:={}
		for p in g.forces.values():
			if p.red: viewers[Vector3i(p.at.x,p.at.y,10)]=true
		g.ai.eyes.update(viewers)
	return g.ai.eyes.sees(m.area)

func red_site(g,id:int):
	for p in g.forces.values():
		if p.red and not p.banner and p.kind==g.FARM and p.variant==id: return p
	return null

func red_ready(g,role:int):
	var site:int=g.Industry.FACILITY[role]
	var b=red_site(g,site) if site else g.find_red(g.BARRACKS)
	if not b or b.progress<1 or b.queue or role not in g.Industry.roles(g,b): return null
	var unlock:int=g.Industry.REQUIRES[role]
	if unlock:
		var extra=red_site(g,unlock)
		if not extra or extra.progress<1: return null
	return b

func red_invest(g):
	if g.tick<(90 if scene>=0 else 325): return null
	var wanted:Array=[3,4,5,6,15,g.Industry.PORT]
	for id in wanted:
		var pending=red_site(g,id)
		if pending and pending.progress<1: return pending
	if g.tick%50 or g.red_gold<290 or g.red_wood<135 or g.tick<g.rebuild_after: return null
	var first:=4 if g.ai.counter==4 or scene==5 else (3 if g.ai.counter==3 else 5)
	if scene<0:
		var desired:int=g.ai.recruit_role(g)
		first=g.Industry.FACILITY[desired]
		if not first: first=g.Industry.REQUIRES[desired]
		if g.tick>=950 and g.ai.level>=2 and not red_site(g,g.Industry.PORT): first=g.Industry.PORT
	for id in [first,5,4,3,6,15,g.Industry.PORT]:
		if not id or red_site(g,id): continue
		if id==g.Industry.PORT and g.tick<950: continue
		var fee:Array=g.Industry.PRICE[id]
		if g.red_gold<fee[0]+85 or g.red_wood<fee[1]+15: return null
		var base=g.land.red
		var at:=placement(g,base.local_site(-5,-7,5),true,id)
		if at==g.INVALID: return null
		var b=g.red_project(g.FARM,at)
		if b:
			b.variant=id
			g.red_gold-=fee[0]-g.COST[g.FARM][0]
			g.red_wood-=fee[1]-g.COST[g.FARM][1]
		return b
	return null

func red_pick(g,preferred:int)->int:
	var elite:=8 if g.rules.clan else 10
	var options:=[preferred,5,3,4,6]
	if scene>=0: options=[preferred if g.ai.counter else -1,elite,preferred,5,4,3,6]
	if g.tick>=950 and not g.ai.has_role(g,g.Corps.AIR): options.push_front(g.Corps.AIR)
	for id in options:
		if id<0 or not red_ready(g,id): continue
		if id>=3 and id!=preferred and g.ai.has_role(g,id): continue
		var cost:Array=g.Corps.PRICE[id] if id else g.RED_COST
		if g.red_gold>=cost[0] and g.red_wood>=cost[1]: return id
	return g.red_trained%3
