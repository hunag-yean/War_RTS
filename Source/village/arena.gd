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
			if not red and node:
				for p in g.forces.values():
					if not p.red and p.kind==g.WORKER and p.task=="idle":
						g.order([p.id],node.at,node.id)
						break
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

func pick(g,target:int,n:int)->int:
	var elite:=10 if g.rules.clan else 8
	for role in [target if target and n%2==0 else -1,elite if n%4==1 else -1,[5,3,4,6][n%4],[0,1,2,0,1][n%5]]:
		if role<0 or g.Industry.need(g,role)!="": continue
		var price:Array=g.Corps.PRICE[role]
		if g.gold>=price[0] and g.wood>=price[1]: return role
	return 0

func invest(g,crew:Array,counter:int):
	if g.tick<75 or g.gold<210 or g.wood<95: return
	var worker=null
	for p in crew:
		if not p.cargo and p.task in ["idle","gather"]:
			worker=p
			break
	if not worker: return
	var origin:Vector2i=g.land.blue.gate
	var want:=0
	if not g.Industry.has_site(g,10):
		for m in g.things.values():
			if m.kind==g.MINE and m.hp>0 and g.seen(m) and m.near(origin)>12 and m.near(origin)<39:
				origin=m.at+Vector2i(0,6)
				want=10
				break
	if not want and not g.tech[0]:
		if g.gold>=320 and g.wood>=175 and g.Industry.buy(g,g.Industry.FEES[0]): g.tech[0]=true
		return
	if not want:
		var first:=4 if counter==4 else (3 if counter==3 else 5)
		for id in [first,1,5,4,3,15,6]:
			if id==15 and not g.tech[3]:
				if g.gold>=425 and g.wood>=245 and g.Industry.buy(g,g.Industry.FEES[3]): g.tech[3]=true
				return
			if not g.Industry.has_site(g,id):
				want=id
				break
	if not want or not g.unlocked(g.FARM,want): return
	var fee:Array=g.Industry.PRICE[want]
	if g.gold<fee[0]+65 or g.wood<fee[1]: return
	var cell:=placement(g,origin,false,want)
	if cell!=g.INVALID:
		var resume:int=worker.resource
		if g.build(g.FARM,cell,[worker.id],want): worker.resume_gather=resume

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

func red_invest(g):
	if scene<0 or g.tick<90: return null
	for id in [3,4,5,6,15]:
		var pending=red_site(g,id)
		if pending and pending.progress<1: return pending
	if g.tick%50 or g.red_gold<290 or g.red_wood<135: return null
	var first:=4 if g.ai.counter==4 or scene==5 else (3 if g.ai.counter==3 else 5)
	for id in [first,5,4,3,6,15]:
		if red_site(g,id): continue
		var fee:Array=g.Industry.PRICE[id]
		if g.red_gold<fee[0]+85 or g.red_wood<fee[1]+15: return null
		var at:=placement(g,g.land.red.gate,true,id)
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
	for id in [preferred if g.ai.counter else -1,elite,preferred,5,4,3,6]:
		if id<3: continue
		var site=red_site(g,g.Industry.REQUIRES[id])
		if not site or site.progress<1 or g.ai.has_role(g,id): continue
		var cost:Array=g.Corps.PRICE[id]
		if g.red_gold>=cost[0] and g.red_wood>=cost[1]: return id
	return preferred if preferred<3 else g.red_trained%3
