extends RefCounted
## Scripted orders for economy and combat regression tests only.
const S=preload("res://settlement.gd")

static func friendly(g:S,k:int) -> S.Piece:
	var found:S.Piece
	for p:S.Piece in g.things.values():
		if p.red or p.banner or p.kind!=k or (k==S.FARM and p.variant): continue
		found=p
		if p.progress>=1: break
	return found

static func workers(g:S) -> Array:
	return g.things.values().filter(func(p):return not p.red and not p.banner and p.kind==S.WORKER)

static func gather(g:S) -> void:
	var crew:=workers(g)
	var sent:=0
	for i in crew.size():
		var p:S.Piece=crew[i]
		if p.task=="build": continue
		var kind:=S.TREE if i%3==2 or (crew.size()==1 and g.wood<90) else S.MINE
		var node:=g.closest(p,kind)
		if not node: node=g.closest(p,S.TREE if kind==S.MINE else S.MINE)
		if node:
			g.order([p.id],node.at,node.id)
			sent+=1
	g.alert("已派 %d 名農民採集，資源會自動送回主城"%sent if sent else "附近沒有可採集的資源，請先探路")

# Use deterministic sites so the logistics tests can compare seeds.
static func schedule_village(g:S,ids:Array) -> void:
	for k:int in [S.FARM,S.BARRACKS]:
		if g.count(k)>0 or g.plans.any(func(job):return job.kind==k): continue
		var at:Vector2i=g.land.blue.farm if k==S.FARM else g.land.blue.camp
		if not g.valid_site(k,at): at=g.destination_for_building(k,at)
		if at==S.INVALID:
			g.alert("沒有合適的"+S.NAMES[k]+"空地，請移開部隊或伐木")
			break
		if not g.enqueue(k,at,ids): break

static func construct(g:S,k:int) -> void:
	var crew:=workers(g).filter(func(p):return p.task!="build")
	if crew.is_empty():
		g.alert("農民正在施工，請等完工後再派工")
		return
	var site:=friendly(g,k)
	var plan:=g.land.blue.farm if k==S.FARM else g.land.blue.camp
	if k==S.HALL: plan=g.land.blue.hall
	if site and site.progress<1: plan=site.at
	else:
		site=null
		if not g.valid_site(k,plan):
			plan=g.destination_for_building(k,plan)
			if plan==S.INVALID:
				g.alert("附近空地不足，請先移開部隊或伐木")
				return
	crew.sort_custom(func(a,b):return a.at.distance_squared_to(plan)<b.at.distance_squared_to(plan))
	var p:S.Piece=crew[0]
	var resume:=p.resource
	if site: g.order([p.id],site.at,site.id)
	elif not g.build(k,plan,[p.id]): return
	if p.task=="build": p.resume_gather=resume
