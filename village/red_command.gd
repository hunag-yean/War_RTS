extends RefCounted
## Opponent planning. Store sighting coordinates, never a live reference to an unseen target.
const Vision=preload("res://vision.gd")
const LEVELS:=["簡單","普通","困難","專家","大師"]
const FIRST:=[225,120,60,53,43]
const REST:=[420,235,155,144,132]
const DETACHMENT:=[1,2,3,4,5]
const FIELD:=["recon","raid","flank","withdraw","protect"]
const LABEL:={"recon":"偵察","raid":"突襲","flank":"包抄","withdraw":"撤回","protect":"護礦"}
const SAVED:=["level","next_scout","report_at","objective","economic","lane","departed","sightings","attacks"]
var counter:=0
var profile:=0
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
# Unlike departed (the assault), each patrol owns its own timer.
var scout_start:=0
var search_step:=0
var decision:="opening"
var last_attack:=-1

func army_goal(g,has_depot:bool)->int:
	var base:int=g.RED_ARMY_LIMIT+(3 if has_depot else 0)
	if g.rules.mission or level==0: return base
	var growth:=mini(level*2+3,mini(g.tick/250,g.red_delivered/260))
	return base+growth

func expand_housing(g,goal:int):
	# Finish a partially built farm even if the original worker has died.
	for farm in g.forces.values():
		if farm.red and not farm.banner and farm.kind==g.FARM and farm.variant==0 and farm.progress<1: return farm
	if g.tick%75 or g.pop(true)<g.cap(true)-1 or g.cap(true)>=goal+g.count(g.WORKER,false,true): return null
	if g.red_gold<300 or g.red_wood<145 or g.tick<g.rebuild_after: return null
	var origin:Vector2i=g.land.red.center
	var plots:=[]
	if g.land.sheltered:
		for x in [-10,0,-5]: plots.append(g.land.red.local_site(x,-7,5))
	else:
		for delta in [Vector2i(-3,10),Vector2i(-3,-8),Vector2i(-11,-10),Vector2i(6,-10),Vector2i(8,12),Vector2i(-10,13)]:
			plots.append(origin+delta)
	for c:Vector2i in plots:
		if g.site_problem(g.FARM,c,true)!="": continue
		if g.route(Rect2i(c,g.SIZE[g.FARM])).distance_at(g.land.red.gate)==g.Flow.INF_COST: continue
		return g.red_project(g.FARM,c)
	return null

# Terrain landmarks only. Never consult hidden forces to choose a search area.
func search_site(g)->Vector2i:
	var base:Vector2i=g.land.blue.gate
	var route:=[base+Vector2i(-16,0),base+Vector2i(16,0),g.land.blue.mine,
		base+Vector2i(0,-16),base+Vector2i(0,16)]
	route.append_array(g.land.mines)
	var width:=ceili(g.land.side/12.0)
	var index:=search_step%(route.size()+width*width)
	search_step+=1
	var i:=index-route.size()
	var pos:Vector2i=route[index] if i<0 else Vector2i(i%width*12+5,i/width*12+5)
	return pos.clamp(Vector2i.ZERO,Vector2i.ONE*(g.land.side-1))


func _init(land,mode:int) -> void:
	eyes=Vision.new(land)
	if land.side==land.SIDE:
		extra_travel=maxi(0,maxi(land.main_path.size(),land.flank_path.size())-50)
	configure(mode)

func configure(mode:int) -> void:
	level=clampi(mode,0,LEVELS.size()-1)
	next_scout=maxi(20,FIRST[level]+[0,75,-50,95,40,-35][profile])

# Each outpost is paid for and built by a real worker. Store the assigned
# mine in the site resource field so replacements can finish an abandoned job.
func expansion(g):
	if (level==0 and profile!=1) or g.tick<(300 if profile==1 else (720 if level==1 else 525)): return null
	for d in g.forces.values():
		if not d.banner and d.red and d.kind==g.FARM and d.variant==10: return d
	if g.tick%75 or g.red_gold<300 or g.red_wood<100 or g.tick<g.rebuild_after: return null
	var mines:=[]
	for m in g.things.values():
		if m.kind==g.MINE and g.arena.observed(g,m) and m.near(g.land.red.center)>12 and m.near(g.land.red.center)<m.near(g.land.blue.center):
			mines.append(m)
	mines.sort_custom(func(a,b):return a.near(g.land.red.gate)<b.near(g.land.red.gate))
	for m in mines:
		for delta in [Vector2i(-7,0),Vector2i(8,0),Vector2i(0,-6),Vector2i(0,7),Vector2i(-6,6),Vector2i(6,-6)]:
			var at:Vector2i=m.at+delta
			if g.site_problem(g.FARM,at,true)!="": continue
			var f=g.route(Rect2i(at,g.SIZE[g.FARM]))
			if f.distance_at(g.land.red.gate)==g.Flow.INF_COST: continue
			var site=g.red_project(g.FARM,at)
			if not site: return null
			site.variant=10
			site.resource=m.id
			g.red_gold-=g.Industry.PRICE[10][0]-g.COST[g.FARM][0]
			g.red_wood-=g.Industry.PRICE[10][1]-g.COST[g.FARM][1]
			return site
	return null

func recruit_role(g)->int:
	if level>=3 and g.tick>=300:
		# Pay from the same treasury. Keep enough wood to rebuild the barracks.
		if counter==4 and not has_role(g,4) and g.red_wood>=95: return 4
		if not has_role(g,5) and g.red_trained>=3 and g.red_wood>=80: return 5
		if g.tick>=650 and g.red_gold>=300 and g.red_wood>=180:
			var role:=7 if g.rules.clan else 9
			if counter==4 or counter==2: role+=1
			if not has_role(g,role): return role
		if counter and g.red_trained%3!=1: return counter
	if counter and g.tick>=245 and g.red_trained%2==0: return counter
	if profile==4: return [1,5,6,4,3][g.red_trained%5]
	if profile==5: return 3 if g.red_trained%2==0 else 1
	if profile==3: return 1 if g.red_trained%2==0 else 2
	if profile==2 and g.tick<650: return 0
	return [0,1,2,3,1,4,5,6][(g.red_trained+1)%8] if g.tick>=450 else 0

func fortify(g):
	if (profile!=3 and not (level>=3 and g.tick>250 and sightings)) or g.tick<70: return null
	var tower:=false
	var wall:=false
	for p in g.forces.values():
		if not p.red or p.banner or p.kind!=g.FARM or p.variant not in [7,11]: continue
		if p.progress<1 or p.hp<p.total: return p
		if p.variant==7: tower=true
		else: wall=true
	if tower and wall: return null
	var variant:=11 if tower else 7
	var fee:Array=g.Industry.PRICE[variant]
	if g.red_gold<maxi(fee[0],80) or g.red_wood<maxi(fee[1],65) or g.tick%25: return null
	var offsets:=[Vector2i(-2,7),Vector2i(-8,8),Vector2i(6,8),Vector2i(4,-4),Vector2i(-7,-6)]
	if g.land.sheltered:
		var base=g.land.red
		# Cover the main approach with a tower. Wall off only the side lane.
		offsets=[base.local_site(1,8,5)-base.gate] if not tower else [base.alley-base.gate]
	for delta in offsets:
		var site=g.red_project(g.FARM,g.land.red.gate+delta)
		if not site: continue
		site.variant=variant
		g.red_gold-=fee[0]-80
		g.red_wood-=fee[1]-65
		return site
	return null

func has_role(g,role:int)->bool:
	for unit in g.forces.values():
		if unit.kind==g.RAIDER and not unit.banner and unit.variant==role: return true
	return false

func pressure(g,at:Vector2i)->int:
	eyes.update({Vector3i(at.x,at.y,9):true})
	var danger:=0
	for unit in g.forces.values():
		if unit.kind<g.GUARD or unit.at.distance_squared_to(at)>64: continue
		if unit.red: danger-=1
		elif eyes.sees(unit.area): danger+=1
	return danger

func defend(g)->bool:
	# Recall the closest column only when a home observer sees attackers.
	var keep=g.find_red(g.HALL)
	if not keep: return false
	var home:Vector2i=keep.area.get_center()
	eyes.update({Vector3i(home.x,home.y,15):true})
	var threats:=0
	var reserve:=[]
	for unit in g.forces.values():
		if unit.kind==g.GUARD and eyes.sees(unit.area): threats+=1
		elif unit.kind==g.RAIDER and not unit.banner and unit.task in ["raid","flank","protect"]: reserve.append(unit)
	if threats==0: return false
	reserve.sort_custom(func(a,b):return a.at.distance_squared_to(home)<b.at.distance_squared_to(home))
	for i in mini(threats,reserve.size()): withdraw(g,reserve[i])
	return true

# Reserve at most two spare ground troops for a working expansion. The
# building and mine must both exist. Replacements still cost production time.
func protect_mine(g,site):
	if not site or site.progress<1 or g.tick%25 or not g.things.has(site.resource): return
	if decision=="home_defence": return
	var sent:=0
	var available:=[]
	for unit in g.forces.values():
		if unit.kind!=g.RAIDER or unit.banner or unit.flying(): continue
		if unit.task=="protect": sent+=1
		elif unit.task=="idle" and unit.hp*2>=unit.total and unit.last_strike<g.tick-15: available.append(unit)
	if sent>=2 or available.size()<=DETACHMENT[level]+2: return
	var approach=g.route(site.area)
	available.sort_custom(func(a,b):return site.near(a.at)<site.near(b.at))
	for guard in available:
		if guard.variant not in [0,1,2,3,7,9] or approach.distance_at(guard.at)>=g.Flow.INF_COST: continue
		guard.stop()
		guard.task="protect"
		guard.target=site.id
		guard.goal=site.area.get_center()
		guard.home=guard.goal
		return

func plan(g,camp) -> void:
	decision="home_defence"
	if level>=3 and defend(g): return
	decision="rebuild"
	if not camp or camp.progress<1 or not g.count(g.WORKER,false,true): return
	var ready:=[]
	var scouting:=false
	var active:=0
	for p in g.forces.values():
		if p.banner or p.kind!=g.RAIDER: continue
		if p.task=="recon": scouting=true
		if p.task in ["raid","flank"]: active+=1
		if p.task=="idle" and p.hp*2>=p.total and p.last_strike<g.tick-15: ready.append(p)
	if report_at>=0 and g.tick-report_at>120: report_at=-1
	if report_at<0:
		decision="scouting" if scouting else ("reserve" if ready.size()<3 else "regroup")
		if scouting or g.tick<next_scout or ready.size()<3: return
		var scout=ready.back()
		for runner in ready:
			if runner.variant in [3,7]:
				scout=runner
				break
			if scout.variant in [4,5,10] and runner.variant not in [4,5,10]: scout=runner
		scout.stop()
		scout.task="recon"
		scout.home=g.land.blue.gate if lane==0 else g.land.blue.mine+g.Map.MINE_GATE
		scout.goal=scout.home
		lane=1-lane
		scout_start=g.tick
		next_scout=g.tick+110
		decision="depart_scout"
		return
	decision="deployed"
	if active>DETACHMENT[level] or (last_attack>=0 and g.tick-last_attack<65): return
	# Stockpiles, a recent sighting and a home defence are all required to leave.
	var size:int=DETACHMENT[level]
	if profile==3: size=1
	if profile==2: size=mini(5,size+1) if level>=3 else mini(3,size+1)
	if level>0 and g.tick>=1300 and ready.size()>=size+3:
		size+=2
		# Send one mobile and one ranged detachment alongside the front line.
		ready.sort_custom(func(a,b):return a.variant<b.variant)
	decision="await_report"
	if g.tick-report_at<15: return
	decision="reserve"
	if ready.size()<size+1:
		if not attacks or ready.size()<3 or g.tick-report_at<60: return
		size=ready.size()-1
	decision="supplies"
	if g.red_gold<(85 if profile==2 else 180) or g.red_wood<40: return
	if level>=3:
		# Wait briefly for a siege crew when the scout found masonry.
		if counter==4 and g.tick-report_at<60 and not ready.any(func(u):return u.variant in [4,10]): return
		size=mini(size,ready.size()-2)
	if profile==5 or counter==4:
		var role:=4 if counter==4 else 3
		ready.sort_custom(func(a,b):return a.variant!=role and b.variant==role)
	for i in size:
		var soldier=ready.pop_back()
		soldier.stop()
		var side:bool=profile==5 or i==1 or (i>2 and soldier.variant==3)
		if level>=3:
			if soldier.variant in [4,5,10]: side=false
			elif soldier.variant in [3,9] and economic!=objective: side=true
			elif level==4 and economic!=objective and i==2: side=true
		soldier.task="flank" if side else "raid"
		soldier.home=economic if side else objective
		soldier.goal=flank_approach(g,soldier) if side else objective
	decision="attack"
	departed=g.tick
	last_attack=g.tick
	attacks+=1
	report_at=-1
	next_scout=g.tick+maxi(90,REST[level]+[0,50,-60,80,0,-65][profile])

# Flankers use the alternate road only if it leads towards the sighting.
# The flow field recalculates the route as buildings and trees change.
func flank_approach(g,p)->Vector2i:
	var road:Array=g.land.flank_path
	var end:Vector2i=p.home
	var direct:float=p.at.distance_to(end)
	if direct<16: return end
	for i in range(road.size()/3,road.size()*2/3,4):
		var via:Vector2i=road[i]
		if via.distance_to(end)>=direct or not g.graph.open(via): continue
		if p.at.distance_to(via)+via.distance_to(end)>direct*1.55: continue
		if g.route(Rect2i(via,Vector2i.ONE),true).distance_at(p.at)<g.Flow.INF_COST: return via
	return end

func withdraw(g,p) -> void:
	p.stop()
	p.task="withdraw"
	p.goal=g.land.red.gate

func survey(g,p) -> bool:
	# Inspect the scout's own line of sight, including ridge occlusion.
	eyes.update({Vector3i(p.at.x,p.at.y,9):true})
	var response:=0
	var sighting=null
	var vulnerable=null
	var defended=null
	for q in g.forces.values():
		if q.red or q.kind in [g.MINE,g.TREE] or not eyes.sees(q.area): continue
		if q.kind==g.FARM and q.variant in [7,8,11,12,15]:
			response=4
			defended=q
		if q.kind==g.GUARD and response!=4:
			if q.variant in [3,7,10]: response=2
			elif q.variant in [1,5,6,8] and not response: response=3
		if q.kind==g.HALL or not sighting: sighting=q
		if q.kind==g.WORKER:
			if not vulnerable or vulnerable.kind!=g.WORKER or q.near(p.at)<vulnerable.near(p.at): vulnerable=q
		elif not vulnerable and q.kind==g.FARM and q.variant in [9,10]: vulnerable=q
	if not sighting: return false
	if not vulnerable and sighting.kind==g.GUARD and not search_step and p.at.distance_squared_to(p.home)>100: return false
	counter=response
	if level>=3 and defended: sighting=defended
	objective=sighting.area.get_center()
	economic=vulnerable.area.get_center() if vulnerable else objective
	report_at=g.tick
	sightings+=1
	return true

func local_target(g,p):
	var best=null
	var score:=100
	var radius:=6 if p.goal==p.home else 1
	if level>=3 and p.task!="withdraw":
		radius=8 if p.variant in [4,8] else (5 if p.task=="raid" else 2)
	for q in g.forces.values():
		if q.red or q.kind in [g.MINE,g.TREE] or not g.can_hit(p,q): continue
		var d:int=q.near(p.at)
		if d>radius: continue
		if d==1 and q.kind>=g.WORKER and g.Corps.REACH[p.variant]==1 and not g.graph.can_step(p.at,q.at): continue
		if d>1:
			eyes.update({Vector3i(p.at.x,p.at.y,radius):true})
			if not eyes.sees(q.area) or (not q.flying() and g.route(q.area).distance_at(p.at)>radius+2): continue
		var cost:=d
		if p.variant in [4,10] and q.kind<g.WORKER: cost-=8
		if level>=3:
			if q.kind==g.GUARD and q.variant in [4,5,6,8]: cost-=3
			if q.hp*3<=q.total: cost-=2
			if p.variant in [4,10] and q.kind==g.FARM and q.variant in [7,8,11,12,15]: cost-=12
			if p.variant==2 and q.kind==g.GUARD and q.variant in [3,7,10]: cost-=5
		if p.task=="flank":
			cost+=0 if q.kind==g.WORKER else (2 if q.kind==g.FARM and q.variant in [9,10] else 7)
		elif q.kind<g.WORKER: cost+=5
		if cost<score:
			score=cost
			best=q
	return best

# A sealed town has no route to its interior. Approach a reachable mouth
# using map geometry only. Ordinary sight and combat choose any target there.
func approach_entrance(g,p) -> bool:
	var base=g.land.blue
	if not g.land.sheltered or p.task=="withdraw" or not base.yard.has_point(p.goal): return false
	var distance:int=g.Flow.INF_COST
	var path=null
	for corner in [base.entrance,base.alley]:
		var field=g.route(Rect2i(corner,g.SIZE[g.FARM]))
		var length:int=field.distance_at(p.at)
		if length<distance:
			distance=length
			path=field
	if not path or distance==0: return false
	g.advance(p,path)
	return true

func act(g,p):
	if p.task=="protect":
		var depot=g.forces.get(p.target)
		if not depot or not g.things.has(depot.resource) or p.hp*4<p.total or g.route(depot.area).distance_at(p.at)>=g.Flow.INF_COST:
			withdraw(g,p)
			return null
		var threat=local_target(g,p)
		if threat and (threat.near(p.at)==1 or threat.near(p.home)<=7): return threat
		if depot.near(p.at)>2: g.approach(p,depot)
		return null
	# The three chapter guards defend a fixed ambush, without a rear camp
	# to rotate into. A surviving guard must stay near the patrol objective.
	if g.rules.mission==2 and p.id in g.chapter.marked:
		var nearby=g.closest(p,g.GUARD,6)
		if nearby and nearby.near(g.chapter.point(g))<=8: return nearby
		var anchor:Vector2i=g.chapter.point(g)
		if p.near(anchor)>3: g.advance(p,g.route(Rect2i(anchor,Vector2i.ONE),true))
		return null
	if level>=3 and p.task in ["flank","raid"] and (g.tick+p.id)%6==0:
		if pressure(g,p.at)>=3 or p.hp*3<p.total:
			withdraw(g,p)
			return null
	if p.task in ["flank","raid"] and p.hp*4<p.total:
		withdraw(g,p)
		return null
	if p.task=="recon":
		if survey(g,p) or g.tick-scout_start>310+extra_travel or p.hp*3<p.total:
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
	if p.task=="recon" and (p.blocked>=6 or (p.goal==p.home and p.at.distance_squared_to(p.goal)<=4)):
		p.goal=search_site(g)
		p.home=p.goal
		p.blocked=0
	# Skip the optional approach if a road has closed since the last scout report.
	if p.at.distance_squared_to(p.goal)<=4 and not (p.task=="recon" and p.goal==p.home):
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
	var blocked:bool=f.distance_at(p.at)==g.Flow.INF_COST
	if blocked and p.task=="flank" and p.goal!=p.home:
		p.goal=p.home
		return null
	if blocked and approach_entrance(g,p): return null
	if blocked or (p.at==at and p.goal==p.home):
		if p.task=="withdraw": p.stop()
		else: withdraw(g,p)
	else: g.advance(p,f)
	return null
