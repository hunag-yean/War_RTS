extends RefCounted
## Opponent planning. Store sighting coordinates, never a live reference to an unseen target.
const Vision=preload("res://vision.gd")
const LEVELS:=["簡單","普通","困難"]
const FIRST:=[225,120,60]
const REST:=[420,235,155]
const DETACHMENT:=[1,2,3]
const FIELD:=["recon","raid","flank","withdraw"]
const LABEL:={"recon":"偵察","raid":"突襲","flank":"包抄","withdraw":"撤回"}
const SAVED:=["level","next_scout","report_at","objective","economic","lane","departed","sightings","attacks"]
var level:=1
var next_scout:=120
var report_at:=-1
var objective:=Vector2i(-1,-1)
var economic:=Vector2i(-1,-1)
var lane:=0
var departed:=0
var sightings:=0
var attacks:=0
var eyes:Vision
var extra_travel:=0

func _init(land,mode:int) -> void:
	eyes=Vision.new(land)
	if land.side==land.SIDE:
		extra_travel=maxi(0,maxi(land.main_path.size(),land.flank_path.size())-50)
	configure(mode)

func configure(mode:int) -> void:
	level=clampi(mode,0,2)
	next_scout=FIRST[level]

func plan(g,camp) -> void:
	if not camp or camp.progress<1 or not g.count(g.WORKER,false,true): return
	var ready:=[]
	for p in g.forces.values():
		if p.kind!=g.RAIDER: continue
		if p.task in ["raid","flank","recon"]: return
		if p.task=="idle" and p.last_strike>=g.tick-15: return
		if p.task=="idle" and p.hp*2>=p.total: ready.append(p)
	if report_at>=0 and g.tick-report_at>120: report_at=-1
	if report_at<0:
		if g.tick<next_scout or ready.size()<3: return
		var scout=ready.back()
		scout.stop()
		scout.task="recon"
		scout.goal=g.land.posts[lane]
		scout.home=g.land.blue.gate
		lane=1-lane
		departed=g.tick
		next_scout=g.tick+110
		return
	# Stockpiles, field control and a home defence are all required to leave.
	var size:int=DETACHMENT[level]
	if g.tick-report_at<15 or ready.size()<size+1 or g.red_gold<180 or g.red_wood<60: return
	if not g.front.posts.any(func(post):return post.side==g.Front.RED): return
	for i in size:
		var soldier=ready.pop_back()
		soldier.stop()
		var side:=i==1
		soldier.task="flank" if side else "raid"
		soldier.goal=g.land.posts[1 if side else 0]
		soldier.home=economic if side else objective
	departed=g.tick
	attacks+=1
	report_at=-1
	next_scout=g.tick+REST[level]

func withdraw(g,p) -> void:
	p.stop()
	p.task="withdraw"
	p.goal=g.land.red.gate

func survey(g,p) -> bool:
	# Inspect the scout's own line of sight, including ridge occlusion.
	eyes.update({Vector3i(p.at.x,p.at.y,9):true})
	var sighting=null
	var vulnerable=null
	for q in g.forces.values():
		if q.red or q.kind in [g.MINE,g.TREE] or not eyes.sees(q.area): continue
		if q.kind==g.HALL or not sighting: sighting=q
		if q.kind==g.WORKER or (not vulnerable and q.kind in [g.FARM,g.BARRACKS]): vulnerable=q
	if not sighting: return false
	if not vulnerable and sighting.kind==g.GUARD and p.at.distance_squared_to(p.home)>100: return false
	objective=sighting.area.get_center()
	economic=vulnerable.area.get_center() if vulnerable else objective
	report_at=g.tick
	sightings+=1
	return true

func local_target(g,p):
	var best=null
	var score:=100
	var radius:=6 if p.goal==p.home else 1
	for q in g.forces.values():
		if q.red or q.kind in [g.MINE,g.TREE]: continue
		var d:int=q.near(p.at)
		if d>radius: continue
		if d>1:
			eyes.update({Vector3i(p.at.x,p.at.y,radius):true})
			if not eyes.sees(q.area) or g.route(q.area).distance_at(p.at)>radius+2: continue
		var cost:=d
		if p.task=="flank":
			cost+=0 if q.kind==g.WORKER else (3 if q.kind in [g.FARM,g.BARRACKS] else 7)
		elif q.kind<g.WORKER: cost+=5
		if cost<score:
			score=cost
			best=q
	return best

func act(g,p):
	if p.task=="recon":
		if survey(g,p) or g.tick-departed>125+extra_travel:
			withdraw(g,p)
			return null
	elif p.task=="withdraw":
		if p.at.distance_squared_to(p.goal)<=9:
			p.stop()
			return null
	else:
		if g.tick-departed>200+extra_travel:
			withdraw(g,p)
			return null
		var target=local_target(g,p)
		if target: return target
	# Each column passes through a different beacon before converging on a sighting.
	if p.at.distance_squared_to(p.goal)<=4:
		if p.goal==p.home:
			withdraw(g,p)
			return null
		p.goal=p.home
	var at:Vector2i=p.goal
	if not g.graph.open(at): at=g.destination(at,{},false)
	if at==g.INVALID:
		p.stop()
		return null
	var f=g.route(Rect2i(at,Vector2i.ONE),true)
	if f.distance_at(p.at)==g.Flow.INF_COST or (p.at==at and p.goal==p.home):
		if p.task=="withdraw": p.stop()
		else: withdraw(g,p)
	else: g.advance(p,f)
	return null
