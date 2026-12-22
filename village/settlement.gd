extends RefCounted
## Grid simulation for a generated woodland. Rendering interpolates between committed steps.
const Coalition=preload("res://coalition.gd")
var wings:Array=[]
const Industry=preload("res://industry.gd")
var maintenance:=false
var exhausted:Array=[]
var auto_transfer:=false
var research:=preload("res://research.gd").new()
var tech:=[false,false,false,false,false,false,false,false]
const Corps=preload("res://companies.gd")
const Flow = preload("res://flow.gd")
const STEP := 0.2
const Map = preload("res://wilderness.gd")
const W := Map.SIDE
const H := Map.SIDE
var land:Map
const Vision=preload("res://vision.gd")
var sight:Vision
var known:Dictionary={}
var keep_found:=false
var avoid_bridge:=false
var dry_graph:Flow
var dry_fields:Dictionary={}
const RED_NAMES := ["赤牙主堡","赤牙獸欄","赤牙兵營","金礦","樹木","赤牙苦工","盾衛","赤牙戰士"]
const INVALID := Vector2i(-99,-99)
enum { HALL, FARM, BARRACKS, MINE, TREE, WORKER, GUARD, RAIDER }
const NAMES := ["城鎮中心","農舍","兵營","金礦","樹木","農民","王國盾衛","赤牙戰士"]
const SIZE := [Vector2i(8,5),Vector2i(5,3),Vector2i(6,4),Map.MINE_SIZE,Vector2i(2,2)]
const COST := [[200,160],[80,65],[140,90],[0,0],[0,0],[55,0],Corps.PRICE[0]]
const TIMES := [54,27,39,0,0,6,Corps.TIME[0]]
const HEALTH := [1150,360,670,2200,100,74,Corps.LIFE[0],Corps.LIFE[0]]
const RED_ARMY_LIMIT := 9
const GAME_LIMIT := 100
var stumps:Dictionary={}
var clearings:Dictionary={}
var works=preload("res://works.gd").new()

class Piece:
	var id: int
	var banner:=0
	var red := false
	var kind: int
	var area: Rect2i
	var at: Vector2i
	var prev: Vector2i
	var hp: int
	var total: int
	var progress := 1.0
	var variant := 0
	var task := "idle"
	var target := 0
	# Saved resource ID for a worker, a depot, or a town hall rally.
	var resource := 0
	var resume_gather:=0
	var single_tree:=false
	var cargo := 0
	var cargo_kind := 0
	# A new order can change resource while this load is still in transit.
	var source_mine:=0
	var trip_started:=-1
	var goal := INVALID
	var facing := Vector2i(-1,1)
	var wait := 0
	var work := 0
	var animation := 0
	var last_strike:=-100
	var shield_until:=0
	var skill_tick:=-1
	var skill_slot:=-1
	var flash := 0
	var queue := 0
	var recruits:Array=[]
	var pace:=0
	var escort:=0
	var leash:=-1
	var refuge_until:=0
	func flying()->bool:
		return kind>=GUARD and variant==Corps.AIR
	func first_role()->int:
		return recruits[0] if recruits else 0
	var trained := 0
	var repeating:=false
	var rally := INVALID
	var home := INVALID
	var intercept := INVALID
	var waypoints:Array=[]
	var column:=INVALID
	var flank:=INVALID
	var stance:=0
	var priority:=0
	var deployed:=0
	var blocked:=0
	var closest_step:=Flow.INF_COST
	var retry:=0

	func _init(uid: int, type: int, pos: Vector2i, size: Vector2i) -> void:
		id = uid
		kind = type
		at = pos
		prev = pos
		area = Rect2i(pos,size)
		total = HEALTH[type]
		hp = total
		home = pos

	func stop() -> void:
		trip_started=-1
		waypoints.clear()
		escort=0
		pace=0
		deployed=0
		blocked=0
		closest_step=Flow.INF_COST
		retry=0
		column=INVALID
		flank=INVALID
		task = "idle"
		target = 0
		resource = 0
		resume_gather=0
		single_tree=false
		work = 0
		goal = INVALID
		intercept = INVALID
		home = at

	func near(c: Vector2i) -> int:
		if area.size==Vector2i.ONE:
			var delta:=(area.position-c).abs()
			return maxi(delta.x,delta.y)
		return maxi(0,maxi(maxi(area.position.x-c.x,c.x-area.end.x+1),
			maxi(area.position.y-c.y,c.y-area.end.y+1)))

const PLAN_LIMIT:=3
var plans:Array=[]
var things: Dictionary = {}
# Turn order and combat scans skip hundreds of stationary resource nodes.
var forces: Dictionary = {}
var terrain: Array = []
var revision:=0
var graph: Flow
var occupied := {}
var airspace:={}
var fields := {}
var effects: Array = []
var shots:Array=[]
var uid := 0
const Rules=preload("res://skirmish.gd")
var rules:Rules
var gold:int
var wood:int
var tick := 0
var slain := 0
var result := ""
var note := ""
var note_time := 0
var incidents:Array=[]
var warning_tick:=-100
var deliveries:Array=[]
# tick, source mine, paid gold, ticks from the previous deposit (-1 for a first trip).
var receipts:Array=[]
var losses:=0
const REPORT_TIME:=50
const INCOME_WINDOW:=300
var formations := 0
var field_orders=preload("res://field_orders.gd").new()
var recruited := 0
var built := 0
var delivered := 0
var delivered_gold:=0
const HISTORY_LIMIT:=256
var income_history:Array=[]
var guard_history:Array=[]
# Keep saved event IDs stable. Slots 5–10 were retired in V31.6.
const EVENTS=["出發建立營地","首次擊退敵軍","我方首次傷亡","新建築完工","發現敵方主堡","","","","","","","發動盾陣","發動齊射","發動戰吼","發動破城","發現古蹟"]
var journal:Array=[Vector2i.ZERO]

var history=preload("res://timeline.gd").new()

func log_event(code:int,at:=INVALID):
	history.mark(self,code,at)
	journal.append(Vector2i(tick,code))
	if journal.size()>5: journal.pop_front()

func restore_journal(entries)->bool:
	if not entries is Array or entries.size()>5: return false
	var last:=-1
	for e in entries:
		if not e is Vector2i or e.x<0 or e.x<last or e.x>tick or e.y<0 or e.y>=EVENTS.size(): return false
		last=e.x
	journal=entries.filter(func(e):return EVENTS[e.y]!="")
	return true

var cues:={}
var red_gold:int
var red_wood:int
var red_delivered := 0
var red_trained := 0
var conquered := false
var rebuild_after := 0
var garrison_index := 0

const Opponent=preload("res://red_command.gd")
var ai:Opponent
var arena=preload("res://arena.gd").new()
var chapter=preload("res://chapter.gd").new()

func _init(number:=Map.DEMO,level:=1,options:Rules=null,dimension:=Map.SIDE,groves:=true,clusters:=true) -> void:
	rules=options.copy() if options else Rules.new()
	# Give both sides the same change from their original starting treasury.
	var stock:Vector2i=Rules.RESOURCES[rules.stock]
	gold=stock.x
	wood=stock.y
	red_gold=gold-30
	red_wood=wood-45
	land=Map.new(number,dimension,rules.spawn,rules.biome,groves and not rules.mission,clusters)
	ai=Opponent.new(land,level)
	ai.profile=rules.style
	ai.configure(level)
	sight=Vision.new(land)
	terrain=land.terrain.duplicate(true)
	var town:=add(HALL,land.blue.hall)
	for m in land.mines: add(MINE,m)
	add(HALL,land.red.hall,true)
	add(BARRACKS,land.red.camp,true)
	for i in land.trees.size(): add(TREE,land.trees[i]).variant=land.varieties[i]
	for i in 3:
		add(WORKER,land.blue.worker(i))
		add(WORKER,land.red.worker(i),true)
	var strength:int=Rules.GUARDS[rules.army]
	for i in strength:
		add(GUARD,land.blue.center+Vector2i(3*(i%3)-3,4+floori(i/3.0)*3))
	for i in range(strength+1):
		var a:=add(RAIDER,land.red.rank(i),true)
		a.facing=land.blue.center-land.red.center
	refresh_woods()
	refresh_graph()
	if rules.teams in [1,3]: Coalition.found(self,1)
	if rules.teams in [2,3]: Coalition.found(self,2)
	chapter.setup(self)
	if tech[0]: town.variant=2 if tech[3] else 1
	red_strategy()
	update_sight()

func seen(p:Piece) -> bool:
	return (not p.red and not p.kind in [TREE,MINE]) or sight.sees(p.area)

func watchtower(p:Piece)->bool:
	return p.kind==FARM and p.variant in [2,7,8] and p.progress>=1

func add_observer(observers:Dictionary,p:Piece):
	var c:=p.area.get_center()
	if watchtower(p):
		observers[Vector3i(c.x,c.y,Vision.TOWER_RADIUS)]=false
		return
	var radius:=Vision.SOLDIER_RADIUS if p.kind==GUARD else 8
	if p.kind==HALL: radius=15
	if land.heights.has(c): radius+=4
	if p.progress<1: radius=3
	observers[Vector3i(c.x,c.y,radius)]=true

func update_sight() -> void:
	var observers:={}
	for p:Piece in forces.values():
		if p.red or p.kind in [TREE,MINE]: continue
		add_observer(observers,p)
	sight.update(observers)
	# Only record a change to the forest when our own observers can see it.
	if clearings.size()<stumps.size():
		for cell:Vector2i in stumps:
			if not clearings.has(cell) and sight.sees(Rect2i(cell,Map.TREE_SIZE)): clearings[cell]=true
	# Remember the appearance of stationary objects, never live data or enemy units.
	for id in known.keys():
		if (conquered and known[id].red) or (not things.has(id) and sight.sees(known[id].area)):
			if known[id].kind in [MINE,TREE]: renew_rallies(known[id])
			known.erase(id)
	for p:Piece in things.values():
		if p.kind>=WORKER or (not p.red and p.kind<=BARRACKS) or not seen(p): continue
		if p.red and p.kind==HALL and not keep_found:
			keep_found=true
			log_event(4,p.area.get_center())
			alert("發現赤牙主堡")
		if not known.has(p.id):
			var copy:=Piece.new(p.id,p.kind,p.at,p.area.size)
			copy.red=p.red
			copy.banner=p.banner
			copy.variant=p.variant
			known[p.id]=copy
		known[p.id].progress=p.progress

func defense_point() -> Vector2i:
	for c in land.main_path.slice(6,14):
		if graph.open(c): return c
	return land.blue.gate

# Record changes instead of polling. Collapse all changes in one simulation step.
func record_strength() -> void:
	var sample:=Vector2i(tick,count(GUARD))
	if not guard_history.is_empty() and guard_history.back().x==tick:
		guard_history[-1]=sample
	else:
		guard_history.append(sample)
		if guard_history.size()>HISTORY_LIMIT: guard_history.pop_front()

func add(kind: int, pos: Vector2i, red:=false, banner:=0) -> Piece:
	uid += 1
	var p := Piece.new(uid,kind,pos,SIZE[kind] if kind < WORKER else Vector2i.ONE)
	p.red=red or kind==RAIDER
	p.banner=banner
	things[uid]=p
	if kind not in [MINE,TREE]: forces[uid]=p
	if kind==GUARD and not p.red and not banner: record_strength()
	if kind >= WORKER: occupied[pos]=uid
	return p

func refresh_graph() -> void:
	revision+=1
	var map := terrain.duplicate(true)
	for p: Piece in things.values():
		if p.kind>=WORKER: continue
		for tile in cells(p.area):
			map[tile.y][tile.x]=1
	graph = Flow.new(map)
	dry_graph=graph
	if land.bridge.has_area():
		var dry:=map.duplicate(true)
		for c in cells(land.bridge): dry[c.y][c.x]=1
		# Both flow fields share immutable neighbour lists except for the deck
		# and its one-cell rim, including diagonals around a blocked corner.
		dry_graph=Flow.new(dry,graph.edges.duplicate())
		for c in cells(land.bridge.grow(1)): dry_graph.rebuild_edges(c)
	fields.clear()
	dry_fields.clear()

# Building and clearing a tree only change their footprint and diagonal neighbours.
func update_footprint(area:Rect2i,blocked:bool) -> void:
	revision+=1
	for cell in cells(area):
		graph.terrain[cell.y][cell.x]=1 if blocked else terrain[cell.y][cell.x]
		if dry_graph!=graph: dry_graph.terrain[cell.y][cell.x]=graph.terrain[cell.y][cell.x]
	for cell in cells(area.grow(1)):
		graph.rebuild_edges(cell)
		if dry_graph!=graph: dry_graph.rebuild_edges(cell)
	fields.clear()
	dry_fields.clear()

func cells(rect: Rect2i) -> Array[Vector2i]:
	var out: Array[Vector2i]=[]
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x): out.append(Vector2i(x,y))
	return out

func spaces(rect: Rect2i, vacant := false) -> Array[Vector2i]:
	var out: Array[Vector2i]=[]
	for c in cells(rect.grow(1)):
		if not rect.has_point(c) and graph.open(c) and (not vacant or not occupied.has(c)):
			out.append(c)
	return out

func detour(p:Piece) -> bool:
	# A unit already on the deck may finish crossing before switching graphs.
	return avoid_bridge and not p.red and not land.bridge.has_point(p.at)

func route(rect: Rect2i, inside := false, dry:=false) -> Flow:
	var cache:=dry_fields if dry else fields
	var board:=dry_graph if dry else graph
	var key := Rect2i(rect.position,-rect.size) if inside else rect
	if not cache.has(key):
		if cache.size()>=128: cache.erase(cache.keys()[0])
		var f := Flow.new(board.terrain,board.edges)
		var sources: Array[Vector2i] = []
		if inside:
			if board.open(rect.position): sources.append(rect.position)
		else:
			for c in spaces(rect):
				if board.open(c): sources.append(c)
		f.integrate(sources)
		cache[key]=f
	return cache[key]

# Transient, grouped by sound so simultaneous impacts cannot suppress a warning.
func cue(key:String,at:=INVALID) -> void:
	if not cues.has(key): cues[key]=[]
	if cues[key].size()<32: cues[key].append(at)

func alert(msg: String, sound := "") -> void:
	note = msg
	note_time = tick+17
	if sound!="": cue(sound)

func count(kind: int, complete := false, red:=false) -> int:
	var n:=0
	for p: Piece in (things if kind in [MINE,TREE] else forces).values():
		if not p.banner and p.kind==kind and (kind!=FARM or not p.variant) and p.red==red and (not complete or p.progress >= 1): n+=1
	return n

func pop(red:=false) -> int:
	var n:=0
	for p: Piece in forces.values():
		if p.red!=red or p.banner: continue
		if p.kind>=WORKER: n+=1
		n+=p.queue
	return n

func cap(red:=false) -> int:
	var houses:=0
	for p:Piece in forces.values():
		if p.kind==FARM and p.red==red and p.progress>=1 and not p.variant: houses+=1
	return mini(GAME_LIMIT,10*count(HALL,true,red)+6*houses)

func afford(k: int) -> bool:
	return gold>=COST[k][0] and wood>=COST[k][1]

func pay(k: int, sign_value:=1) -> void:
	gold-=COST[k][0]*sign_value
	wood-=COST[k][1]*sign_value

func site_problem(k: int, corner: Vector2i, red:=false,skip:=-1,special:=0) -> String:
	if special and (k!=FARM or (special not in Industry.BUILD and special not in [7,8])): return "無法建造"
	var site := Rect2i(corner,SIZE[k])
	if not land.bounds.encloses(site): return "無法在地圖邊緣建造"
	for y in range(site.position.y,site.end.y):
		for x in range(site.position.x,site.end.x):
			if not red and not sight.visible(Vector2i(x,y)): return "工地不在視野內"
			if terrain[y][x]: return "山崖與水域無法建造"
	if not red:
		for i in plans.size():
			var job:Dictionary=plans[i]
			if i!=skip and Rect2i(job.at,SIZE[job.kind]).intersects(site): return "已有預排工地"
	if land.bridge.has_area() and land.bridge.grow(1).intersects(site): return "橋面與橋頭需保持暢通"
	if not red and not conquered and site.intersects(Rect2i(land.red.hall,SIZE[HALL]).grow(4)):
		return "離赤牙主堡太近"
	for p: Piece in things.values():
		if p.kind < WORKER:
			if p.area.intersects(site): return "位置已佔用"
			if p.kind==MINE and p.area.grow(1).intersects(site): return "金礦入口需保持暢通"
		elif not p.flying() and (site.has_point(p.at) or site.has_point(p.prev)):
			return "有單位佔用"
	return ""

# Reservations are only for friendly placement. Never block paths or reveal unseen enemies.
func unlocked(k:int,special:int)->bool:
	if not special: return k in [HALL,FARM,BARRACKS]
	if k!=FARM or special not in Industry.BUILD: return false
	return Industry.requirement(self,special)==""

func plan_name(job:Dictionary)->String:
	return Industry.title(job.special,rules.clan) if job.get("special",0) else NAMES[job.kind]

func enqueue(k:int,corner:Vector2i,ids:Array,special:=0,team:=false) -> bool:
	if not unlocked(k,special): return false
	if k not in [HALL,FARM,BARRACKS]: return false
	if plans.size()>=PLAN_LIMIT:
		alert("最多預排三座建築")
		return false
	var why:=site_problem(k,corner,false,-1,special)
	if why!="":
		alert(why)
		return false
	var crew:=[]
	for id in ids:
		var p:Piece=things.get(id)
		if p and not p.red and not p.banner and p.kind==WORKER and not crew.has(id): crew.append(id)
	if crew.is_empty():
		alert("未選取農民")
		return false
	plans.append({"kind":k,"at":corner,"crew":crew,"special":special,"team":team})
	revision+=1
	alert("已預排"+plan_name(plans.back())+"，動工時才扣資源")
	return true

func cancel_plan(index:int) -> void:
	if index<0 or index>=plans.size(): return
	alert("已取消預排"+plan_name(plans[index]))
	plans.remove_at(index)
	revision+=1

func plan_status() -> String:
	if plans.is_empty(): return ""
	for p:Piece in forces.values():
		if not p.red and p.kind<=BARRACKS and p.progress<1:
			return "等待%s完工  %d%%"%[Industry.title(p.variant,rules.clan) if p.kind==FARM else NAMES[p.kind],floori(p.progress*100)]
	var job:Dictionary=plans.front()
	var k:int=job.kind
	var special:int=job.get("special",0)
	var price:Array=Industry.PRICE[special] if special else COST[k]
	if gold<price[0] or wood<price[1]:
		return "尚缺 %d 金  %d 木"%[maxi(0,price[0]-gold),maxi(0,price[1]-wood)]
	var why:=site_problem(k,job.at,false,0,special)
	if why!="": return why
	if not plan_worker(job): return "等待指定農民"
	return ""

func plan_worker(job:Dictionary) -> int:
	var access:=route(Rect2i(job.at,SIZE[job.kind]),false,avoid_bridge)
	var best:=0
	var cost:=Flow.INF_COST
	# The player selected this crew. Never pull an unrelated idle worker into the job.
	for id in job.crew:
		var p:Piece=forces.get(id)
		if not p or p.red or p.banner or p.kind!=WORKER or p.task not in ["idle","gather","return"]: continue
		var d:=access.distance_at(p.at)
		if d==Flow.INF_COST: continue
		if p.task=="return": d+=W*H
		if d<cost:
			best=p.id
			cost=d
	return best

func step_plans() -> void:
	# Drop unpaid reservations if none of their original workers survived.
	for i in range(plans.size()-1,-1,-1):
		if not plans[i].crew.any(func(id):return forces.has(id)): cancel_plan(i)
	if plans.is_empty() or plan_status()!="": return
	var id:=plan_worker(plans.front())
	var job:Dictionary=plans.pop_front()
	var crew:=[id]
	if job.get("team",false):
		for member in job.crew:
			var p:Piece=forces.get(member)
			if p and member!=id and p.kind==WORKER and p.task in ["idle","gather","return"]:
				crew.append(member)
	if not build(job.kind,job.at,crew,job.get("special",0)): plans.push_front(job)

func valid_site(k: int, corner: Vector2i,special:=0) -> bool:
	return site_problem(k,corner,false,-1,special)==""

func destination_for_building(k:int,plan:Vector2i) -> Vector2i:
	for radius in range(1,13):
		for y in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				if maxi(absi(x),absi(y))!=radius: continue
				var c:=plan+Vector2i(x,y)
				if valid_site(k,c): return c
	return INVALID

# Seconds of work for one builder. Several facilities share the FARM footprint.
static func build_seconds(kind:int,variant:=0) -> int:
	if kind==FARM:
		match variant:
			1,2,7,8: return 30 # Smithy and towers
			3,5: return 33 # Stable and monastery
			4,6: return 36 # Siege workshop and mage tower
			Industry.PORT: return 39
			15: return 45 # Stronghold
	return TIMES[kind]

func build(k: int, corner: Vector2i, ids: Array, special:=0) -> bool:
	if not unlocked(k,special): return false
	var problem:=site_problem(k,corner,false,-1,special)
	if problem!="":
		alert(problem)
		return false
	if not special and not afford(k):
		alert("資源不足")
		return false
	var builders := []
	var access := route(Rect2i(corner,SIZE[k]),false,avoid_bridge)
	for id in ids:
		var p: Piece=things.get(id)
		if p and not p.red and not p.banner and p.kind==WORKER and access.distance_at(p.at)<Flow.INF_COST:
			builders.append(id)
	if builders.is_empty():
		alert("農民無法抵達工地")
		return false
	if special:
		if not Industry.buy(self,Industry.PRICE[special]): return false
	else: pay(k)
	var target:=add(k,corner)
	target.variant=special
	if special==15: target.total=820
	target.progress=0.0
	target.hp=ceili(target.total*.1)
	update_footprint(target.area,true)
	order(builders,corner,target.id)
	alert("開始建造"+(Industry.title(special,rules.clan) if special else NAMES[k]),"build")
	return true

func train_cost(b:Piece,role:int)->Array:
	return COST[WORKER] if b.kind==HALL else Corps.PRICE[role]

func train_payment(b:Piece,m:int,role:int)->void:
	var price:=train_cost(b,role)
	gold-=m*price[0]
	wood-=m*price[1]

func own_unit(id:int)->bool:
	var p:Piece=forces.get(id)
	return p and not p.red and not p.banner

func owns_producer(b:Piece)->bool:
	return b and forces.get(b.id)==b and not b.red and not b.banner and b.progress>=1 and Industry.producer(self,b)

func cancel_recruit(b:Piece,index:int)->void:
	if not owns_producer(b) or index<0 or index>=b.recruits.size(): return
	train_payment(b,-1,b.recruits.pop_at(index))
	if index==0: b.trained=0
	b.queue=b.recruits.size()
	alert("已取消訓練，費用已退回")

func promote_recruit(b:Piece,index:int)->void:
	# Move a waiting order one place forward without displacing active work.
	if not owns_producer(b) or index<2 or index>=b.recruits.size(): return
	var role:int=b.recruits.pop_at(index)
	b.recruits.insert(index-1,role)

func recruit(b:Piece,cancel:=false,role:=-1)->void:
	if not owns_producer(b): return
	if cancel:
		cancel_recruit(b,b.queue-1)
		return
	if research.busy(b):
		alert("研發中，無法訓練")
		return
	var options:=Industry.roles(self,b)
	if role==-1: role=options[0]
	if role not in options:
		alert("此建築無法訓練該兵種")
		return
	var missing:=Industry.need(self,role)
	if missing: alert("需要"+missing)
	elif b.queue>=5: alert("訓練佇列已滿")
	elif pop()>=cap(): alert("人口已滿" if cap()<GAME_LIMIT else "人口已達上限")
	elif Industry.buy(self,train_cost(b,role)):
		b.recruits.append(role)
		b.queue=b.recruits.size()
		alert("已排入"+Corps.label(self,b,role),"build")

func jobs() -> Dictionary:
	var roster:={MINE:[],TREE:[],"idle":[],"build":[],"other":[]}
	for p:Piece in forces.values():
		if p.red or p.banner or p.kind!=WORKER: continue
		if p.task in ["idle","build"]: roster[p.task].append(p.id)
		elif p.task in ["return","gather"]:
			var node:Piece=things.get(p.resource)
			var kind:=node.kind if node else p.cargo_kind
			roster[kind if kind in [MINE,TREE] else "other"].append(p.id)
		else: roster.other.append(p.id)
	return roster

# The +/- controls change one job at a time. Never divert a builder or a moving unit.
func change_job(kind:int,more:bool) -> void:
	if kind not in [MINE,TREE]: return
	var roster:=jobs()
	if not more:
		if roster[kind].is_empty():
			alert("這項工作還沒有人手")
			return
		var p:Piece=things[roster[kind].back()]
		p.stop()
		alert("農民已待命，調派後會先繳回貨物" if p.cargo else "農民已待命")
		return
	var other:=MINE if kind==TREE else TREE
	var choices:Array=roster.idle if not roster.idle.is_empty() else roster[other]
	if choices.is_empty():
		alert("沒有可調派的農民")
		return
	for id in choices:
		var p:Piece=things[id]
		var node:=closest(p,kind)
		if node:
			order([id],node.at,node.id)
			alert("派出一人"+("採金" if kind==MINE else "伐木"))
			return
	alert("未發現可抵達的"+NAMES[kind])

func income() -> Vector2i:
	var total:=Vector2i.ZERO
	for record:Vector3i in deliveries:
		total+=Vector2i(record.y,record.z)
	return total

const SECTORS=["主城","經濟區","野外"]
static func sector(kind:int,special:=0) -> int:
	if kind==WORKER or (kind==FARM and special in [0,9,10]): return 1
	return 0 if kind<=BARRACKS else 2

func report_attack(target:Piece) -> void:
	if target.red or target.kind in [TREE,MINE]: return
	var pos:=target.area.get_center()
	var group:=sector(target.kind,target.variant)
	var hits:=1
	for i in incidents.size():
		var report:Dictionary=incidents[i]
		if report.get("sector",sector(report.kind))==group and report.pos.distance_squared_to(pos)<=25:
			hits=mini(999,report.get("hits",1)+1)
			incidents.remove_at(i)
			break
	incidents.push_front({"pos":pos,"kind":target.kind,"sector":group,"tick":tick,"lost":target.hp<=0,"hits":hits})
	# Keep one slot for each distinct front, then favour newer reports.
	if incidents.size()>3:
		var seen_sectors:={}
		var drop:=3
		for i in incidents.size():
			var key:int=incidents[i].get("sector",sector(incidents[i].kind))
			if seen_sectors.has(key): drop=i
			seen_sectors[key]=true
		incidents.remove_at(drop)
	if hits==1 and tick-warning_tick>=15:
		warning_tick=tick
		cue("warning")

func can_hit(p:Piece,q:Piece)->bool:
	if not q.flying(): return true
	if p.kind==FARM: return p.variant in [7,8,15]
	return p.kind>=GUARD and p.variant in [1,5,6,8,Corps.AIR]

func closest(p: Piece, kind: int, radius:=W+H) -> Piece:
	var best: Piece
	var dist:=radius+1
	for q: Piece in (things if kind in [MINE,TREE] else forces).values():
		if kind<=BARRACKS and q.red!=p.red: continue
		if q.kind!=kind or q.progress<1 or q.hp<=0 or not can_hit(p,q): continue
		if not p.red and not seen(q): continue
		if p.red and kind in [TREE,MINE] and q.near(land.red.center)>q.near(land.blue.center): continue
		var d:=q.near(p.at)
		if not p.red and not p.banner and kind in [MINE,TREE]: d=maxi(0,d-1)
		if d >= dist: continue
		if kind<WORKER:
			var walking:=route(q.area,false,detour(p)).distance_at(p.at)
			if walking==Flow.INF_COST: continue
			if not p.red and not p.banner and kind in [MINE,TREE]:
				d=walking
				if d>=dist: continue
		dist=d
		best=q
	return best

func destination(c: Vector2i, reserved: Dictionary, dry:=false) -> Vector2i:
	var board:=dry_graph if dry else graph
	for r in range(0,13):
		for j in range(-r,r+1):
			for i in range(-r,r+1):
				if maxi(absi(i),absi(j))!=r: continue
				var d:=c+Vector2i(i,j)
				if board.open(d) and not reserved.has(d) and not occupied.has(d): return d
	return INVALID

func move(p: Piece, cell: Vector2i) -> void:
	p.stop()
	p.task="move"
	p.goal=cell

# Each leg stores the final slot and the common route destination.
func march(ids:Array,cell:Vector2i,append:bool) -> bool:
	if not append: return order(ids,cell)
	var troops:Array[Piece]=[]
	for id in ids:
		var p:Piece=things.get(id)
		if p and not p.red and not p.banner and p.kind in [WORKER,GUARD] and p.waypoints.size()<12:
			troops.append(p)
	if troops.is_empty() or arrange(troops,cell,"move",true)==0: return false
	alert("已加入行軍路線","order")
	return true

func assign_gather(worker:Piece,node:Piece,single_tree:=false) -> void:
	exhausted.erase(worker.id)
	worker.stop()
	worker.resource=node.id
	worker.single_tree=single_tree and node.kind==TREE
	if not worker.cargo: worker.cargo_kind=node.kind
	worker.task="gather" if not worker.cargo else "return"

# A hall remembers the resource itself, even if the click hit the canopy.
# A normal rally has only a ground destination and no resource ID.
func resource_rally(hall:Piece,node:Piece) -> void:
	hall.resource=node.id if node else 0
	hall.rally=node.area.get_center() if node else INVALID

func gather_exit(node:Piece,exits:Array[Vector2i]) -> Vector2i:
	var best:=INVALID
	var distance:=Flow.INF_COST
	var path:=route(node.area,false,avoid_bridge)
	for cell in exits:
		var steps:=path.distance_at(cell)
		if steps<distance:
			distance=steps
			best=cell
	return best

# Retarget only after the depletion has been observed. Keep woodcutters
# in the same stand. Transferring to another mine is a player preference.
func renew_rallies(old:Piece) -> void:
	for hall:Piece in forces.values():
		if hall.kind!=HALL or hall.resource!=old.id or hall.red or hall.banner: continue
		var next:Piece
		if old.kind==TREE or auto_transfer:
			var exits:=spaces(hall.area)
			var best:=Flow.INF_COST
			for node:Piece in things.values():
				if node.kind!=old.kind or node.hp<=0 or not seen(node): continue
				var dist:=node.at.distance_squared_to(old.at)
				if dist>=best or (old.kind==TREE and dist>36): continue
				if gather_exit(node,exits)==INVALID: continue
				next=node
				best=dist
		resource_rally(hall,next)

# Return whether at least one mobile unit accepted the order. A building
# changing its rally point does not count as a new unit action.
func order(ids: Array, cell: Vector2i, target_id:=0, single_tree:=false) -> bool:
	var target: Piece=things.get(target_id)
	if target and not seen(target): return false
	var assigned:=false
	# Minimap orders supply only a tile, with no sprite hit test.
	if not target_id and not graph.open(cell) and sight.visible(cell) and not ids.is_empty() and ids.all(func(id):return forces.has(id) and forces[id].kind==HALL):
		for node:Piece in things.values():
			if node.kind in [MINE,TREE] and node.area.has_point(cell):
				target=node
				break
	# Ground orders into fog should not reveal whether the clicked cell is occupied.
	var airborne:=ids.any(func(id):
		var unit:Piece=forces.get(id)
		return unit and (unit.flying() or Industry.facility(self,unit)==Industry.PORT))
	if not airborne and not target and not sight.visible(cell) and not graph.open(cell):
		cell=destination(cell,{},avoid_bridge)
	var troops: Array[Piece]=[]
	var surround:Array=spaces(target.area,true) if target and target.red and ids.size()>1 else []
	for id in ids:
		var p: Piece=things.get(id)
		if not p or p.red or p.banner: continue
		if p.kind==HALL and target and target.kind in [TREE,MINE]:
			if gather_exit(target,spaces(p.area))==INVALID:
				alert("採集路線受阻")
				continue
			resource_rally(p,target)
			alert("集結點　採金" if target.kind==MINE else "集結點　伐木")
			continue
		if Industry.producer(self,p) and (graph.open(cell) or (Industry.facility(self,p)==Industry.PORT and land.bounds.has_point(cell))):
			if p.kind==HALL: p.resource=0
			p.rally=cell
			alert("集結點已設定")
		if not p.kind in [WORKER,GUARD]: continue
		if target and target.red:
			if not can_hit(p,target): continue
			assigned=true
			p.stop()
			p.target=target.id
			p.goal=target.at
			p.task="attack"
			if not surround.is_empty() and p.kind==GUARD and not p.flying():
				var first:=0
				for i in surround.size():
					if surround[i].distance_squared_to(p.at)<surround[first].distance_squared_to(p.at): first=i
				p.flank=surround.pop_at(first)
		elif target and p.kind==WORKER and target.kind in [TREE,MINE]:
			assigned=true
			assign_gather(p,target,single_tree)
		elif target and p.kind==WORKER and target.kind<=BARRACKS and (target.hp<target.total or p.cargo and target.kind==HALL):
			assigned=true
			var previous:=p.resource
			var selective:=p.single_tree
			p.stop()
			p.resume_gather=previous
			p.single_tree=selective
			p.target=target.id
			p.task="return" if p.cargo and target.kind==HALL and target.progress>=1 and target.hp==target.total else "build"
		elif graph.open(cell) or target or p.flying():
			troops.append(p)
	if not airborne and troops.is_empty() and not target and not graph.open(cell):
		alert("目的地無法通行")
	var moved:=arrange(troops,cell,"move")
	cue("order")
	return assigned or moved>0

# A ground attack, a patrol and a relief force all use the current formation.
# Never redirect a worker, even if the selection contains both unit types.
const TACTICS:=["advance","patrol","aid"]
func deploy(ids:Array,cell:Vector2i,mode:String,append:=false) -> int:
	if mode not in TACTICS or not land.bounds.has_point(cell): return 0
	var troops:Array[Piece]=[]
	for id in ids:
		var p:Piece=things.get(id)
		if p and p.kind==GUARD and not p.red and not p.banner and not troops.has(p): troops.append(p)
	if troops.is_empty():
		alert("未選取盾衛")
		return 0
	if mode!="aid" and sight.visible(cell) and not graph.open(cell) and not troops.any(func(t):return t.flying()):
		alert("此處無法通行")
		return 0
	var sent:=arrange(troops,cell,mode,append and mode=="advance")
	if sent:
		var label:String={"advance":"沿路迎敵","patrol":"來回巡邏","aid":"馳援受襲地點"}[mode]
		alert("%d 名盾衛%s"%[sent,label],"order")
	else: alert("目的地無效")
	return sent

# Preview and orders use the same rank sorting and local obstacle search.
# Unseen terrain gets nominal positions only. Never probe hidden occupancy for the UI.
func layout(troops:Array[Piece],cell:Vector2i,preview:=false) -> Array:
	var taken:={}
	var positions:=field_orders.slots(troops,cell,formations)
	for i in positions.size():
		var where:Vector2i=positions[i]
		if preview and not sight.visible(where): continue
		var d:=air_slot(where,taken,troops[i].id) if troops[i].flying() else destination(where,taken,avoid_bridge)
		if preview and (d==INVALID or not sight.visible(d)): continue
		positions[i]=d
		if d!=INVALID: taken[d]=true
	return positions

func arrange(troops:Array[Piece],cell:Vector2i,mode:String,append:=false) -> int:
	var sent:=0
	var center:=destination(cell,{},avoid_bridge) if troops.size()>=4 and mode in ["move","advance"] else INVALID
	var positions:=layout(troops,cell)
	var pace:int=field_orders.pace(troops)
	for i in troops.size():
		var d:Vector2i=positions[i]
		if d==INVALID: continue
		var p:=troops[i]
		if append and p.waypoints.size()>=12: continue
		if mode!="move" and not p.flying():
			if mode=="patrol" and p.at.distance_squared_to(d)<=2: continue
			var path:=route(Rect2i(center if center!=INVALID else d,Vector2i.ONE),true,detour(p))
			if path.distance_at(p.at)==Flow.INF_COST or path.distance_at(d)==Flow.INF_COST: continue
		sent+=1
		if append and p.task in ["move","advance","attack","aid"]:
			p.waypoints.append([d,center,mode])
			continue
		move(p,d)
		p.column=INVALID if p.flying() else center
		p.pace=pace
		p.task=mode
	return sent

func find_red(kind:int) -> Piece:
	for p:Piece in forces.values():
		if not p.banner and p.red and p.kind==kind and not (kind==FARM and p.variant): return p
	return null

func assault(ids:Array) -> void:
	var keep:=find_red(HALL)
	if not keep: return
	for id in ids:
		var p:Piece=things.get(id)
		if p and p.kind==GUARD and not p.red and not p.banner:
			p.stop()
			p.task="assault" if keep_found else "scout"
			if keep_found: p.target=keep.id
	alert("盾衛向赤牙主堡進軍，沿路迎敵" if keep_found else "盾衛沿路偵察，發現主堡後進攻","order")

func scout_waypoint(p:Piece) -> Vector2i:
	# Follow the road in short stages without tracking unseen enemies.
	var path:=land.main_path if detour(p) else land.scout_path
	var i:=0
	for j in path.size():
		if p.at.distance_squared_to(path[j])<=p.at.distance_squared_to(path[i]): i=j
	var c:=path[mini(i+7,path.size()-1)]
	if not graph.open(c): c=destination(c,{},avoid_bridge)
	return c

func scout(p:Piece) -> void:
	var c:=scout_waypoint(p)
	if c!=INVALID: advance(p,route(Rect2i(c,Vector2i.ONE),true,detour(p)))

func red_project(k:int, plan:Vector2i) -> Piece:
	if red_gold<COST[k][0] or red_wood<COST[k][1] or tick<rebuild_after: return null
	if site_problem(k,plan,true)!="": return null
	red_gold-=COST[k][0]
	red_wood-=COST[k][1]
	var b:=add(k,plan,true)
	b.progress=0
	b.hp=ceili(.1*b.total)
	update_footprint(b.area,true)
	return b

func red_strategy() -> void:
	var keep:=find_red(HALL)
	if not keep or conquered or rules.practice or rules.mission in [1,2,3,6]: return
	var camp:=find_red(BARRACKS)
	var farm:=find_red(FARM)
	var laborers:=count(WORKER,false,true)
	# One builder, the others gather. Replacing a destroyed camp also costs resources.
	if laborers>0:
		if not camp: camp=red_project(BARRACKS,land.red.camp)
		if not farm: farm=red_project(FARM,land.red.farm)
	var project:Piece
	var outpost:Piece=ai.expansion(self) if laborers>0 and camp and farm else null
	var fort:Piece=ai.fortify(self) if laborers and farm else null
	var limit:=ai.army_goal(self,outpost!=null and outpost.progress>=1)
	var workshop:Piece=arena.red_invest(self) if laborers and camp and farm else null
	var extra:Piece=ai.expand_housing(self,limit) if laborers and farm and not rules.mission else null
	for b:Piece in [camp,farm,keep,fort,outpost,extra,workshop]:
		if b and (b.progress<1 or b==fort):
			project=b
			break
	if not project and red_wood>0:
		for b:Piece in [keep,camp,farm]:
			if b and b.hp<b.total:
				project=b
				break
	var miners:=0
	var loggers:=0
	var builder:Piece
	var best:=10000
	for p:Piece in forces.values():
		if p.banner or not p.red or p.kind!=WORKER: continue
		if p.task in ["return","gather"]:
			if p.cargo_kind==MINE: miners+=1
			else: loggers+=1
		if project and not p.cargo:
			var d:=project.near(p.at) if p.task!="build" else -1
			if d<best:
				best=d
				builder=p
	if builder:
		builder.task="build"
		builder.target=project.id
	for p:Piece in forces.values():
		if p.banner or not p.red or p.kind!=WORKER or p.task!="idle": continue
		if red_gold>=620 and red_wood>=300: continue
		var wood_first:=red_gold>=620 or (red_wood<300 and loggers==0 and (miners>=2 or red_wood<50))
		var node:=closest(p,TREE if wood_first else MINE)
		if not node: node=closest(p,MINE if wood_first else TREE)
		if node:
			p.resource=node.id
			p.cargo_kind=node.kind
			p.task="gather"
			if node.kind==MINE: miners+=1
			else: loggers+=1
	ai.plan(self,camp)
	ai.protect_mine(self,outpost)
	var army:=count(RAIDER,false,true)
	if pop(true)>=cap(true): return
	if laborers<(5 if rules.style==1 else (4 if outpost else 3)) and red_recruit(keep,0): return
	if army>=limit: return
	var role:int=arena.red_pick(self,ai.recruit_role(self))
	red_recruit(arena.red_ready(self,role),role)

func red_recruit(producer:Piece,role:int)->bool:
	if not producer or not producer.red or producer.banner or producer.queue or producer.progress<1: return false
	if role not in Industry.roles(self,producer) or pop(true)>=cap(true): return false
	var price:=train_cost(producer,role)
	if red_gold<price[0] or red_wood<price[1]: return false
	red_gold-=price[0]
	red_wood-=price[1]
	producer.recruits=[role]
	producer.queue=1
	return true

func training_exits(b:Piece,role:int)->Array[Vector2i]:
	if role!=Corps.AIR: return spaces(b.area,true)
	# Take off from the roof even if the ground around the port is blocked.
	return cells(b.area).filter(func(c):return not airspace.has(c))

func red_train(b:Piece) -> void:
	if not b.queue or b.progress<1 or pop(true)>cap(true): return
	var soldier:=b.kind!=HALL
	var role:=b.first_role()
	b.trained+=1
	if b.trained<Corps.duration(self,b,role)*5: return
	var exits:=training_exits(b,role)
	if exits.is_empty(): return
	var a:=add(RAIDER if soldier else WORKER, exits.back(),true)
	b.trained=0
	b.queue=0
	b.recruits.clear()
	if soldier:
		red_trained+=1
		if role: equip(a,role)
		var goal:=destination(land.red.rank(garrison_index%12),{})
		garrison_index+=1
		if goal!=INVALID: move(a,goal)
		a.facing=land.blue.center-land.red.center

func effect(p: Piece, label: String, tint: Color, style := "value", duration:=6) -> void:
	effects.append({"pos":p.at,"red":p.red,"kind":p.kind,"area":p.area,"label":label,"tint":tint,"style":style,
		"age":tick,"life":duration,"facing":p.facing,"variant":p.variant})

# Only a transient visual snapshot survives removal from the simulation.
func ruin(p:Piece,demolish:=false,previous_hp:=-1) -> void:
	effect(p,"",Color.WHITE,"ruin",14)
	if p.kind>BARRACKS: return
	var e:Dictionary=effects.back()
	e.site_id=p.id
	e.progress=p.progress
	e.hp=p.hp if previous_hp<0 else previous_hp
	e.total=p.total
	e.demolish=demolish

func victory() -> void:
	if rules.mission in [1,2,3,4,6,7,8]:
		alert("主堡已摧毀","done")
		return
	conquered=true
	shots.clear()
	result="won"
	chapter.update(self)
	cue("won")
	for a:Piece in forces.values():
		if not a.red: continue
		if a.kind>=WORKER: (airspace if a.flying() else occupied).erase(a.at)
		else: ruin(a)
		things.erase(a.id)
		forces.erase(a.id)
	note_time=0
	refresh_graph()

func destroy(p: Piece, demolish:=false, previous_hp:=-1) -> void:
	if not things.has(p.id) or (demolish and p.red): return
	if not demolish and not p.red and not p.banner and p.kind==FARM and p.variant==10: history.mark(self,18,p.at)
	research.jobs.erase(p.id)
	things.erase(p.id)
	forces.erase(p.id)
	exhausted.erase(p.id)
	if p.kind==GUARD and not p.red and not p.banner: record_strength()
	if p.kind>=WORKER:
		(airspace if p.flying() else occupied).erase(p.at)
		effect(p,"",Color.WHITE,"fall",9)
		effects.back().unit_id=p.id
		if p.red:
			slain+=1
			if slain==1: log_event(1,p.at if sight.visible(p.at) else INVALID)
		elif not demolish:
			losses+=1
			if losses==1: log_event(2,p.at)
			if not p.banner: history.loss(self,p.at)
		return
	if p.kind==TREE:
		stumps[p.at]=tick
		if rules.biome==1: refresh_woods()
		effect(p,"",Color.WHITE,"timber",5)
		effects.back().variant=p.variant
	else:
		ruin(p,demolish,previous_hp)
		if p.red:
			if p.kind==HALL:
				victory()
				return
			else:
				rebuild_after=tick+100
				alert(RED_NAMES[p.kind]+"被攻破！","crash")
		elif p.kind<=BARRACKS:
			if demolish:
				var fraction:=.75 if p.progress<1 else .35
				var price:Array=Industry.PRICE[p.variant] if p.kind==FARM else COST[p.kind]
				gold+=floori(price[0]*fraction)
				wood+=floori(price[1]*fraction)
				for i in p.queue: train_payment(p,-1,p.recruits[i] if i<p.recruits.size() else p.variant)
			alert((Industry.title(p.variant,rules.clan) if p.kind==FARM else NAMES[p.kind])+("已拆除" if demolish else "遭到摧毀！"),"crash")
	update_footprint(p.area,false)
	if p.kind in [TREE,MINE] and seen(p):
		# Production at a second hall can finish later in this same tick.
		# Unobserved losses are handled when update_sight retires the memory.
		known.erase(p.id)
		renew_rallies(p)

func command_power(ids:Array,slot:int)->bool:
	if conquered or result!="": return false
	var group=field_orders.skill_group(self,ids)
	if not group or group.ready.is_empty(): return false
	var first:Piece=group.ready[0]
	# Slot eligibility is identical for one troop type. Timers remain personal.
	if not field_orders.can_use(self,first,slot): return false
	for caster:Piece in group.ready:
		caster.skill_tick=tick
		caster.skill_slot=slot
	log_event(11+int(rules.clan)*2+slot,first.at)
	var label:String=field_orders.POWERS[int(rules.clan)][slot]
	if group.ready.size()>1: label+=" ×%d"%group.ready.size()
	effect(first,label,Color("ffe598"))
	cue("flag",first.at)
	return true

func hit(p: Piece, amount: int, incoming:=Vector2i.ZERO, weapon:=-1) -> void:
	if p.kind>=GUARD: amount=maxi(1,amount-field_orders.cover_value(self,p))
	if not rules.clan and field_orders.active_slot(self,p)==0:
		amount=maxi(1,amount-8)
	if not p.red and not p.banner and p.kind>=WORKER and tech[2]: amount=maxi(1,amount-3)
	if p.shield_until>tick: amount=maxi(1,amount-4)
	if not p.red and p.kind>=WORKER and p.hp*2>p.total and (p.hp-amount)*2<=p.total: cue("hurt",p.at)
	p.hp-=amount
	p.flash=tick+1
	effect(p,"−"+str(amount),Color("ffce9b"))
	# Transient impact data. Keep the original damage result and shot format.
	if p.kind>=WORKER:
		var cue_data:Dictionary=effects.back()
		cue_data.unit_id=p.id
		cue_data.incoming=incoming if incoming!=Vector2i.ZERO else -p.facing
		cue_data.damage=amount
		cue_data.weapon=weapon
	if p.hp<=0:
		if p.red and tech[6] and rules.clan:
			var loot:=40 if p.kind<=BARRACKS else 12
			gold+=loot
			effect(p,"＋%d 金"%loot,Color("ffd965"))
		destroy(p,false,p.hp+amount)
	elif p.kind==WORKER and not p.red and not p.banner: works.shelter(self,p)

func advance(p: Piece, f: Flow) -> void:
	if p.deployed:
		p.deployed=0
		p.wait=maxi(p.wait,tick+2)
		return
	var in_formation:=p.task in ["move","advance","patrol","aid"] and not p.target
	if in_formation and p.pace:
		if p.pace==2 and tick%2: return
		stride(p,f)
		return
	if p.kind>=GUARD and p.variant==4 and tick%2: return
	if p.kind>=GUARD and p.variant in [3,7] and tick%3==0:
		stride(p,f)
	stride(p,f)

func stride(p: Piece, f: Flow) -> void:
	var before:=p.at
	var dest:=f.downhill(before,occupied,crossings)
	# Let the queue clear a tight exit rather than pathing around moving allies.
	if p.column!=INVALID and f.goal==p.column and p.blocked<3 and dest==before:
		for ahead:Vector2i in f.edges.get(before,[]):
			if not occupied.has(ahead) or f.distance_at(ahead)>=f.distance_at(before): continue
			var leader:Piece=forces[occupied[ahead]]
			if leader.red==p.red and leader.column==p.column:
				p.blocked+=1
				return
	if before==dest and f.distance_at(before)>0 and f.distance_at(before)<Flow.INF_COST:
		# Seek the first lower contour around a blocker. The target itself may
		# be occupied by the garrison, so searching for an empty target can never finish.
		var distance:=f.distance_at(before)
		if distance==1 and occupied.has(f.goal) and p.task!="move": return
		dest=f.detour(before,occupied,crossings,{},distance-1)
	if before==dest:
		p.blocked+=1
		if p.blocked>=3 and f.distance_at(before)<Flow.INF_COST:
			# Give stationary allies a free adjacent tile. Never displace a sentry or enemy.
			for next:Vector2i in f.edges.get(before,[]):
				if not occupied.has(next) or f.distance_at(next)>=f.distance_at(before) or crossings.has(before+next): continue
				var q:Piece=forces[occupied[next]]
				if q.red!=p.red or q.task!="idle" or q.prev!=q.at: continue
				for side:Vector2i in f.edges[next]:
					if occupied.has(side) or crossings.has(next+side) or f.distance_at(side)<f.distance_at(next): continue
					occupied.erase(next)
					occupied[side]=q.id
					crossings[next+side]=true
					q.at=side
					q.home=side
					q.area.position=side
					dest=next
					break
				if dest!=before: break
		if before==dest: return
	p.blocked=0
	stride_to(p,dest)

func stride_to(p:Piece,dest:Vector2i):
	p.facing=dest-p.at
	crossings[p.at+dest]=true
	occupied.erase(p.at)
	occupied[dest]=p.id
	p.at=dest
	if p.kind>=GUARD and p.variant in [3,7] and tick%3==1: cue("hooves",dest)
	elif p.kind==GUARD and not p.red and tick%3==1: cue("march",dest)
	p.area.position=dest

func approach(p: Piece, target: Piece) -> bool:
	if target.near(p.at)<=1:
		p.facing=target.area.get_center()-p.at
		return true
	advance(p,route(target.area,false,detour(p)))
	return false

func depot(p:Piece) -> Piece:
	var best:Piece
	var distance:=Flow.INF_COST
	for q:Piece in forces.values():
		if q.red!=p.red or q.banner!=p.banner or q.progress<1: continue
		if q.kind!=HALL and not (q.kind==FARM and (q.variant==10 or (q.variant==9 and p.cargo_kind==TREE))): continue
		if q.near(p.at)>distance: continue
		var length:=route(q.area,false,detour(p)).distance_at(p.at)
		if length<distance:
			distance=length
			best=q
	return best

func carry(p: Piece) -> void:
	var hub:=depot(p)
	if not hub:
		if not p.red and tick%25==0: alert("需要城鎮中心或收集站才能交貨")
		return
	if not approach(p,hub): return
	if p.banner:
		for wing in wings:
			if wing.side==p.banner: wing.money+=p.cargo
	elif p.red:
		if p.cargo_kind==TREE: red_wood+=p.cargo
		else: red_gold+=p.cargo
		red_delivered+=p.cargo
		if (p.cargo_kind==MINE and red_gold>=620) or (p.cargo_kind==TREE and red_wood>=300):
			p.resource=0
	else:
		if p.cargo_kind==TREE: wood+=p.cargo
		else: gold+=p.cargo
		if p.cargo_kind==MINE and delivered_gold>=0: delivered_gold+=p.cargo
		delivered+=p.cargo
		if p.cargo_kind==MINE and p.source_mine>0:
			receipts.append(Vector4i(tick,p.source_mine,p.cargo,tick-p.trip_started if p.trip_started>=0 else -1))
		p.source_mine=0
		p.trip_started=tick if p.resource and p.cargo_kind==MINE else -1
		deliveries.append(Vector3i(tick,p.cargo if p.cargo_kind==MINE else 0,p.cargo if p.cargo_kind==TREE else 0))
	effect(p,"+%d %s"%[p.cargo,"木" if p.cargo_kind==TREE else "金"],Color("ffe68e"))
	p.cargo=0
	p.task="gather" if p.resource else "idle"
	p.work=0
	if not p.red: cue("logs" if p.cargo_kind==TREE else "coins",p.at)

# A full trip is two walks, twelve work ticks and one deposit tick.
# Only visible mines and the player's own delivered routes contribute.
func mine_forecast()->String:
	var rates:={}
	for id in jobs()[MINE]:
		var p:Piece=forces[id]
		var mine:Piece=things.get(p.resource)
		if not mine or mine.kind!=MINE or not seen(mine): continue
		var entry:=spaces(mine.area)
		var best:=Flow.INF_COST
		for b:Piece in forces.values():
			if b.red or b.banner or b.progress<1 or not (b.kind==HALL or b.kind==FARM and b.variant==10): continue
			var path:=route(b.area,false,detour(p))
			for c in entry: best=mini(best,path.distance_at(c))
		if best<Flow.INF_COST: rates[mine.id]=rates.get(mine.id,0.)+20./((13.+2.*best)*STEP)
	if rates.is_empty(): return "尚無可估算的採金路線"
	var eta:=INF
	var amount:=0
	for id in rates:
		var mine:Piece=things[id]
		if mine.hp/rates[id]<eta:
			eta=mine.hp/rates[id]
			amount=mine.hp
	return "最快耗盡的金礦　剩 %d 金　估計 %d 分 %02d 秒"%[amount,ceili(eta)/60,ceili(eta)%60]

func assign_idle(kind:int):
	if kind not in [MINE,TREE]: return
	var n:=0
	for id in jobs().idle:
		var p:Piece=forces[id]
		var node:=closest(p,kind)
		if node:
			order([id],node.at,node.id)
			n+=1
	alert("已派出 %d 名閒置農民"%n if n else "沒有閒置農民或可到達的資源")

func idle_repairs():
	if not maintenance or wood<=0: return
	var busy:={}
	for p:Piece in forces.values():
		if p.task=="build": busy[p.target]=true
	for id in jobs().idle:
		var worker:Piece=forces[id]
		if worker.cargo: continue
		var damage:=0
		var chosen:Piece
		for site:Piece in forces.values():
			if site.kind>BARRACKS or site.banner or site.red or site.progress<1 or busy.has(site.id): continue
			if site.near(worker.at)>12 or site.hp>=site.total: continue
			var priority:=100-(100*site.hp/site.total)
			if site.hp*3<=site.total: priority+=100
			if site.kind==HALL: priority+=40
			if site.kind==FARM and site.variant in [2,7,8,15]: priority+=20
			if priority<=damage: continue
			if route(site.area,false,detour(worker)).distance_at(worker.at)>15: continue
			damage=priority
			chosen=site
		if chosen:
			busy[chosen.id]=true
			order([id],chosen.at,chosen.id)

func relocate_miners(quiet:=false):
	var sent:=0
	for id in exhausted.duplicate():
		var p:Piece=forces.get(id)
		if not p or p.task not in ["idle","return","gather"] or things.has(p.resource):
			exhausted.erase(id)
			continue
		var mine:=closest(p,MINE)
		if not mine: continue
		order([id],mine.at,mine.id)
		exhausted.erase(id)
		sent+=1
	if sent or not quiet: alert("已轉派 %d 名礦工"%sent if sent else "沒有可達的金礦")

func labor(p: Piece) -> void:
	if p.task=="return":
		carry(p)
		return
	if p.task=="gather":
		var node: Piece=things.get(p.resource)
		if not node:
			if p.single_tree or (p.id in exhausted and p.cargo_kind==MINE):
				p.stop()
				return
			node=closest(p,p.cargo_kind)
			if not node:
				if not p.red: alert("附近已無"+NAMES[p.cargo_kind])
				p.stop()
				return
			p.resource=node.id
			p.work=0
		p.cargo_kind=node.kind
		if not approach(p,node): return
		p.work+=1
		if p.work%5==1:
			p.animation=tick+2
		if not p.red and p.work%4==3: cue("axe" if node.kind==TREE else "pick",p.at)
		if p.work>=12:
			p.cargo=mini(20,node.hp)
			node.hp-=p.cargo
			if node.kind==MINE and not p.red and not p.banner:
				p.source_mine=node.id
				if node.hp==200: alert("金礦僅剩 200 金","warning")
				if node.hp==0:
					history.mark(self,17,node.at)
					for w:Piece in forces.values():
						if w.resource==node.id and w.kind==WORKER and not w.red and not w.banner and w.id not in exhausted: exhausted.append(w.id)
					alert("金礦耗盡，正在尋找可達的金礦" if auto_transfer else "金礦耗盡","warning")
			if node.hp==0: destroy(node)
			p.work=0
			p.task="return"
		return
	var site: Piece=things.get(p.target)
	if not site or site.red!=p.red or (site.hp==site.total and site.progress>=1):
		resume_work(p)
		return
	if not approach(p,site): return
	p.work+=1
	if p.work%4==1:
		p.animation=tick+2
	if not p.red and p.work%4==3: cue("mallet",p.at)
	if site.progress<1:
		var inc:=STEP/build_seconds(site.kind,site.variant)
		var before:=ceili(.9*site.total*site.progress)
		site.progress+=inc
		if site.progress>=1.0-1e-9: site.progress=1.0
		site.hp=mini(site.total,site.hp+ceili(.9*site.total*site.progress)-before)
		if site.progress>=1.0 and not p.red:
			built+=1
			log_event(3,site.area.get_center())
			alert((Industry.title(site.variant,rules.clan) if site.kind==FARM else NAMES[site.kind])+"完工！","done")
	elif p.work%3==1:
		if (red_wood if p.red else wood)==0:
			p.stop()
			if not p.red: alert("木材不足，無法維修")
			return
		if p.red: red_wood-=1
		else: wood-=1
		site.hp=mini(site.total,site.hp+(40 if not p.red and tech[7] and not rules.clan else 24))
	if site.hp>=site.total and site.progress>=1:
		if p.red and site.kind==FARM and site.variant==10 and things.has(site.resource):
			p.stop()
			p.task="gather"
			p.resource=site.resource
			p.cargo_kind=MINE
			return
		resume_work(p)

func resume_work(p:Piece) -> void:
	var resume:Piece=things.get(p.resume_gather)
	var selective:=p.single_tree
	p.stop()
	if p.red: return
	if resume: order([p.id],resume.at,resume.id,selective)
	elif p.cargo: p.task="return"

func train(b: Piece) -> void:
	if not b.queue or not owns_producer(b) or research.busy(b) or pop()>cap(): return
	var kind:=WORKER if b.kind==HALL else GUARD
	b.trained+=1
	var role:=b.first_role()
	if b.trained<Corps.duration(self,b,role)*5: return
	var exits:=training_exits(b,role)
	if exits.is_empty(): return
	var pos: Vector2i=exits.back()
	for c in exits:
		if c.distance_squared_to(b.at+Vector2i(2,7))<pos.distance_squared_to(b.at+Vector2i(2,7)):
			pos=c
	var node:Piece=things.get(b.resource) if kind==WORKER and b.resource else null
	if node and node.kind not in [TREE,MINE]: node=null
	var exit_cell:=gather_exit(node,exits) if node else INVALID
	if exit_cell!=INVALID: pos=exit_cell
	var p:=add(kind,pos)
	if kind==GUARD:
		equip(p,role)
		if chapter.id==1: chapter.stage=mini(2,chapter.stage+1)
	b.recruits.pop_front()
	b.trained=0
	b.queue-=1
	recruited+=1
	if node:
		if exit_cell==INVALID:
			alert("農民已就緒，採集路線受阻","ready")
			return
		assign_gather(p,node)
	elif b.rally!=INVALID and (p.flying() or graph.open(b.rally)):
		move(p,b.rally)
	alert(((Corps.RED if rules.clan else Corps.BLUE)[role] if kind==GUARD else NAMES[kind])+"已就緒","ready")

# Snapshot one side per bucket. Search only during the simulation step, with
# a margin for movement since indexing. The exact attack range is checked later.
var sectors:={}
func index_forces():
	sectors.clear()
	if forces.size()<80: return
	for unit:Piece in forces.values():
		var key:=Vector3i(unit.at.x>>4,unit.at.y>>4,int(unit.red))
		if not sectors.has(key): sectors[key]=[]
		sectors[key].append(unit)

func nearby(p:Piece,radius:int,red:bool)->Array:
	if not sectors: return forces.values()
	var margin:=radius+8
	var list:=[]
	for y in range((p.at.y-margin)>>4,((p.at.y+margin)>>4)+1):
		for x in range((p.at.x-margin)>>4,((p.at.x+margin)>>4)+1):
			var key:=Vector3i(x,y,int(red))
			if sectors.has(key): list.append_array(sectors[key])
	return list

func enemy_target(p: Piece) -> Piece:
	var best: Piece
	var score:=100000
	var fallback: Piece
	var far:=100000
	for q: Piece in (nearby(p,8,false) if p.task!="raid" else forces.values()):
		if q.red or q.hp<=0 or q.kind==MINE or q.kind==TREE: continue
		var d:=q.near(p.at)
		var mobile:=q.kind>=WORKER
		var distant:=mobile and d>6
		var weight:=d+(0 if mobile else 5)
		if distant:
			if best or d>=far: continue
		elif weight>=score: continue
		if p.task!="raid" and d>1 and (d>8 or q.near(land.red.center)>13 or q.near(p.home)>7): continue
		if not can_hit(p,q): continue
		if distant:
			far=d
			fallback=q
		else:
			score=weight
			best=q
	return best if best else fallback

func return_to_post(p:Piece) -> void:
	if p.at!=p.home and p.task=="idle" and graph.open(p.home) and not occupied.has(p.home):
		advance(p,route(Rect2i(p.home,Vector2i.ONE),true,detour(p)))

# Only pursue enemies that can be reached locally. The contact point limits
# the chase, even if a retreating raider stays just ahead of the squad.
func intercept_enemy(p:Piece) -> Piece:
	var best:Piece
	var score:=100
	var dry:=detour(p)
	var reach:int=Corps.REACH[p.variant]
	var leash:int=5 if p.leash<0 else p.leash
	var radius:=maxi(reach,mini(4,leash))
	# Preserve insertion order for tied targets. Only test sight, weapon
	# eligibility and paths for candidates that could improve the score.
	for q:Piece in forces.values():
		if not q.red: continue
		var priority:=0 if q.kind==RAIDER else (10 if q.kind==WORKER else 20)
		if priority>=score: continue
		var distance:=q.near(p.at)
		if distance>radius or priority+distance>=score: continue
		if q.kind<=BARRACKS and (p.task!="advance" or distance>2): continue
		if p.intercept!=INVALID and q.near(p.intercept)>maxi(leash,reach): continue
		if not can_hit(p,q) or not seen(q): continue
		if distance>reach and route(q.area,false,dry).distance_at(p.at)>leash: continue
		best=q
		score=priority+distance
	return best

func tactical_step(p:Piece) -> Piece:
	# Relief forces avoid distractions until they reach the threatened area.
	if p.task!="aid" or p.at.distance_squared_to(p.goal)<=25:
		var enemy:=intercept_enemy(p)
		if enemy:
			if p.intercept==INVALID: p.intercept=p.at
			p.target=enemy.id
			return enemy
	p.target=0
	var dry:=detour(p)
	if p.intercept!=INVALID and p.at.distance_squared_to(p.intercept)<=2: p.intercept=INVALID
	# Return to the encounter after a pursuit before seeking another target.
	if p.intercept!=INVALID:
		var back:=route(Rect2i(p.intercept,Vector2i.ONE),true,dry)
		if back.distance_at(p.at)<Flow.INF_COST and not occupied.has(p.intercept):
			advance(p,back)
			return null
		p.intercept=INVALID
	if p.task=="advance" and follow_column(p): return null
	var arrived:=p.at==p.goal or (occupied.has(p.goal) and p.at.distance_squared_to(p.goal)<=2)
	if arrived:
		if p.task!="patrol":
			next_leg(p)
			return null
		var other:=p.home
		p.home=p.goal
		p.goal=other
	if not graph.open(p.goal) or (avoid_bridge and land.bridge.has_point(p.goal)):
		var alternative:=destination(p.goal,{},avoid_bridge)
		if alternative==INVALID:
			p.stop()
			alert("道路阻斷")
			return null
		p.goal=alternative
	var path:=route(Rect2i(p.goal,Vector2i.ONE),true,dry)
	if path.distance_at(p.at)==Flow.INF_COST:
		p.stop()
		alert("道路阻斷")
	else: advance(p,path)
	return null

func next_leg(p:Piece) -> void:
	if p.waypoints.is_empty():
		p.stop()
		return
	var leg:Array=p.waypoints.pop_front()
	p.task=leg[2] if leg.size()==3 else "move"
	p.target=0
	p.goal=leg[0]
	p.closest_step=Flow.INF_COST
	p.retry=0
	p.column=leg[1]
	p.flank=INVALID
	p.intercept=INVALID

func equip(p:Piece,role:int) -> void:
	if role==Corps.AIR:
		if occupied.get(p.at)==p.id: occupied.erase(p.at)
		airspace[p.at]=p.id
	elif p.flying():
		airspace.erase(p.at)
		occupied[p.at]=p.id
	p.variant=role
	p.total=Corps.LIFE[role]
	p.hp=p.total

func heal(p:Piece) -> bool:
	if p.wait>tick: return false
	var weakest:Piece
	for ally:Piece in nearby(p,5,p.red):
		if ally.hp<=0 or ally.red!=p.red or ally.kind<WORKER or ally.hp>=ally.total or ally.near(p.at)>5: continue
		if not weakest or ally.hp*weakest.total<weakest.hp*ally.total: weakest=ally
	if not weakest: return false
	var amount:=mini(26,weakest.total-weakest.hp)
	weakest.hp+=amount
	p.facing=weakest.at-p.at
	cue("ward",weakest.at)
	effect(weakest,"＋%d"%amount,Color("9dffbc"))
	p.last_strike=tick
	p.wait=tick+8
	return true

func watch_target(p:Piece)->Piece:
	var hold:=p.task=="hold" or p.stance==2 or p.leash==0
	var radius:int=Corps.REACH[p.variant] if hold else (13 if p.stance==1 else 9)
	if not hold and p.leash>0: radius=maxi(p.leash+1,Corps.REACH[p.variant])
	var best:Piece
	var score:=Flow.INF_COST
	for enemy:Piece in nearby(p,radius,true):
		if enemy.hp<=0 or not enemy.red or not can_hit(p,enemy): continue
		if enemy.kind!=RAIDER and (p.priority!=3 or enemy.kind>BARRACKS): continue
		var d:=enemy.near(p.at)
		if d>radius or not seen(enemy) or (not hold and d>1 and enemy.near(p.home)>radius-1): continue
		var weight:=d
		if p.priority==1: weight+=floori(100.*enemy.hp/enemy.total)
		if p.priority==2 and enemy.kind==RAIDER and enemy.variant in [1,4,5,6,8]: weight-=20
		if p.priority==3 and enemy.kind<=BARRACKS: weight-=20
		if weight<score:
			score=weight
			best=enemy
	return best

func ranged_position(p:Piece,foe:Piece)->bool:
	if p.kind<GUARD or Corps.MINIMUM[p.variant]==0: return true
	var distance:=foe.near(p.at)
	if distance<Corps.MINIMUM[p.variant]:
		p.deployed=0
		if p.task=="hold" or p.stance==2: return false
		var free:=p.at
		for c:Vector2i in graph.edges[p.at]:
			if occupied.has(c) or crossings.has(p.at+c) or (detour(p) and not dry_graph.open(c)): continue
			if foe.near(c)>foe.near(free): free=c
		if free!=p.at: stride_to(p,free)
		return false
	if p.variant==4:
		if not p.deployed: p.deployed=tick+4
		if tick<p.deployed: return false
	return true

# Flight uses a separate occupancy layer. Trees and the bridge deck
# stay solid for land units, even while an airship passes directly over them.
func air_slot(cell:Vector2i,taken:Dictionary,id:int)->Vector2i:
	for radius in 13:
		for y in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				if maxi(absi(x),absi(y))!=radius: continue
				var c:=cell+Vector2i(x,y)
				if land.bounds.has_point(c) and not taken.has(c) and airspace.get(c,id)==id: return c
	return INVALID

func fly(p:Piece,goal:Vector2i)->void:
	if goal==INVALID or goal==p.at: return
	var dest:=p.at
	var score:=p.at.distance_squared_to(goal)
	for delta:Vector2i in Flow.STEPS:
		var c:=p.at+delta
		if not land.bounds.has_point(c) or airspace.has(c): continue
		var gap:=c.distance_squared_to(goal)
		if gap<score:
			dest=c
			score=gap
	if dest==p.at:
		p.blocked+=1
		return
	p.blocked=0
	airspace.erase(p.at)
	airspace[dest]=p.id
	p.facing=dest-p.at
	p.at=dest
	p.area.position=dest

func flight_target(p:Piece)->Piece:
	var goal:=p.goal
	var reach:int=Corps.REACH[Corps.AIR]
	if p.task=="move":
		if p.at==goal or p.blocked>4: next_leg(p)
		else: fly(p,goal)
		return null
	if p.task=="attack":
		var mark:Piece=forces.get(p.target)
		if mark and seen(mark):
			p.goal=mark.at
			return mark
		if not mark or p.at==goal: next_leg(p)
		else: fly(p,goal)
		return null
	if p.red:
		if p.task=="recon" and (ai.survey(self,p) or tick-ai.scout_start>310+ai.extra_travel): ai.withdraw(self,p)
		if p.task=="withdraw":
			if p.at.distance_squared_to(goal)<10: p.stop()
			else: fly(p,p.goal)
			return null
		if p.task in ["raid","flank"] and (tick-ai.departed>200+ai.extra_travel or p.hp*4<p.total):
			ai.withdraw(self,p)
			return null
	var best:Piece
	var score:=100
	for q:Piece in nearby(p,reach,not p.red):
		if p.task=="recon" or q.red==p.red or q.near(p.at)>reach: continue
		if not p.red and not seen(q): continue
		var priority:=q.near(p.at)+(10 if q.kind<WORKER else 0)
		if priority<score:
			score=priority
			best=q
	if best: return best
	match p.task:
		"hold","idle": return null
		"escort":
			var lead:Piece=forces.get(p.escort)
			if not lead: p.stop()
			elif lead.near(p.at)>3: fly(p,lead.at)
			return null
		"scout","assault": goal=land.red.gate
		"raid","flank","recon":
			if p.at.distance_squared_to(goal)<=4: p.goal=p.home
			goal=p.goal
	if p.at==goal or p.blocked>4:
		if p.task=="patrol":
			p.goal=p.home
			p.home=p.at
			p.blocked=0
		elif p.task in ["advance","aid"]: next_leg(p)
		elif p.task=="recon": ai.withdraw(self,p)
	else: fly(p,goal)
	return null

func fight(p: Piece) -> void:
	var target: Piece
	if not p.flying() and field_orders.support(self,p): return
	if p.variant==5 and heal(p): return
	if p.task=="scout" and keep_found:
		var keep:=find_red(HALL)
		if keep:
			p.task="assault"
			p.target=keep.id
		else: p.stop()
	if p.flying(): target=flight_target(p)
	elif p.banner and p.kind>=GUARD: target=Coalition.act(self,p)
	elif p.task=="escort": target=field_orders.cover(self,p)
	elif p.task in TACTICS: target=tactical_step(p)
	elif p.kind==RAIDER and p.task in Opponent.FIELD and p.goal!=INVALID:
		target=ai.act(self,p)
	elif p.kind==RAIDER:
		target=enemy_target(p)
		if not target and p.task!="raid": return_to_post(p)
	elif p.task=="scout":
		target=closest(p,RAIDER,4)
		if not target:
			scout(p)
			return
	elif p.task in ["attack","assault"]:
		target=things.get(p.target)
		if not target or not target.red:
			next_leg(p)
			return
		if p.task=="attack":
			if not seen(target):
				var last:=destination(p.goal,{},detour(p))
				if last!=INVALID: move(p,last)
				else: p.stop()
				return
			p.goal=target.at
		if p.task=="assault":
			var enemy:=closest(p,RAIDER,4)
			if enemy: target=enemy
	elif p.kind==GUARD:
		target=watch_target(p)
		if not target: return_to_post(p)
	elif p.kind==WORKER:
		target=closest(p,GUARD if p.red else RAIDER,1)
	engage(p,target)

# Both controllers use the same movement, weapon timing and damage resolution.
func engage(p:Piece,target:Piece) -> void:
	if not target or not can_hit(p,target): return
	if p.flying() and target.near(p.at)>Corps.REACH[Corps.AIR]:
		fly(p,target.area.get_center())
		return
	if not p.flying() and target.kind<=BARRACKS and p.blocked>=3 and target.near(p.at)>1 and p.kind>=GUARD:
		var best_distance:=Flow.INF_COST
		for slot in spaces(target.area,true):
			if slot.distance_squared_to(p.at)>=best_distance: continue
			if route(Rect2i(slot,Vector2i.ONE),true,detour(p)).distance_at(p.at)>=Flow.INF_COST: continue
			best_distance=slot.distance_squared_to(p.at)
			p.flank=slot
		p.blocked=0
	if p.flank!=INVALID and target.near(p.at)>1 and Corps.REACH[p.variant]==1:
		if target.near(p.flank)==1 and not occupied.has(p.flank) and graph.open(p.flank):
			var path:=route(Rect2i(p.flank,Vector2i.ONE),true,detour(p))
			if path.distance_at(p.at)<Flow.INF_COST:
				advance(p,path)
				return
		p.flank=INVALID
	if target.near(p.at)>Corps.REACH[p.variant]:
		approach(p,target)
		return
	# Diagonal contact through a solid corner cannot deliver a melee hit.
	if target.kind>=WORKER and Corps.REACH[p.variant]==1 and not graph.can_step(p.at,target.at):
		if p.task!="hold": advance(p,route(target.area,true,detour(p)))
		return
	if not ranged_position(p,target): return
	p.facing=target.area.get_center()-p.at
	if p.wait>tick: return
	if not history.first and (seen(p) or seen(target)):
		history.first=true
		history.mark(self,16,target.at if seen(target) else p.at)
	var charge:=tick-p.last_strike>12
	p.last_strike=tick
	p.animation=tick+2
	var soldier:=p.kind>=GUARD
	p.wait=tick+(Corps.RATE[p.variant] if soldier else 6)
	var damage:int=Corps.POWER[p.variant] if soldier else 6
	if p.variant==0 and target.kind<=BARRACKS: damage+=10
	if soldier:
		if p.variant==2 and target.kind>=GUARD and target.variant in [3,7]: damage*=2
		if p.variant==3 and target.kind>=GUARD and target.variant in [1,5,6]: damage+=18
		if p.variant==4 and target.kind<=BARRACKS:
			damage*=3
			if not p.red and not rules.clan and tech[7]: damage+=25
		if p.variant==7:
			for ally:Piece in forces.values():
				if ally.red==p.red and ally.kind>=WORKER and ally.near(p.at)<=3:
					ally.shield_until=maxi(ally.shield_until,tick+7)
			cue("ward",p.at)
		if p.variant==9 and p.hp*2<=p.total: p.wait=tick+3
		if p.variant==10:
			if target.kind<=BARRACKS: damage*=3
			for other:Piece in forces.values():
				if other!=target and other.kind>=WORKER and not other.flying() and other.red!=p.red and other.near(target.at)<=2: hit(other,14,other.at-p.at,p.variant)

	if p.kind>=GUARD and target.kind>=GUARD:
		damage=Corps.adjust(damage,p.variant,target.variant)
	damage+=field_orders.formation_bonus(self,p,target)
	if not p.red and not p.banner and tech[1]: damage+=4
	if not p.red and not p.banner and p.kind==GUARD:
		damage+=field_orders.power_bonus(self,p,target)
		if rules.clan and tech[7] and charge and p.variant in [0,3,9,10]: damage+=18
		if not rules.clan and tech[6]:
			for ally:Piece in forces.values():
				if ally!=p and not ally.red and ally.kind==GUARD and ally.near(p.at)<=2:
					damage+=5
					break
		if rules.clan and tech[4] and p.variant in [0,3] and p.hp*2<=p.total: damage+=12
		if not rules.clan and p.variant==0 and tech[4]: damage+=6
		elif tech[5] and p.variant in ([2,3,6] if rules.clan else [1,4,6]): damage+=5
	if Corps.REACH[p.variant]>2:
		launch(p,target,damage,p.variant)
		return
	var contact:=p.at.clamp(target.area.position,target.area.end-Vector2i.ONE)
	effects.append({"style":"impact","pos":contact,"area":Rect2i(contact,Vector2i.ONE),
		"age":tick,"life":2,"red":p.red,"facing":p.facing,"kind":target.kind,"weapon":p.variant})
	hit(target,damage,p.facing,p.variant)
	if result!="": return
	cue("siege" if target.kind<=BARRACKS else ("block" if p.red else "blade"),contact)
	if target.kind<=BARRACKS: cue("timber",contact)
	elif p.variant==2: cue("pierce",contact)
	elif target.kind>=GUARD and target.variant==0: cue("shield",contact)
	if p.red: report_attack(target)

func launch(p:Piece,target:Piece,amount:int,style:int):
	var start:=p.area.get_center()
	var finish:=start.clamp(target.at,target.area.end-Vector2i.ONE)
	var ticks:=clampi(ceili(start.distance_to(finish)/(2. if style==4 else 3.5)),2,6)
	shots.append([start,finish,tick,ticks,p.red,target.id,amount,style])
	if style==4: cue("siege",start)
	if style in [1,8,Corps.AIR]:
		cue("draw",start)
		cue("arrow",start)
	if style in [5,6]: cue("spell",start)

func resolve_shots():
	for i in range(shots.size()-1,-1,-1):
		var shot:Array=shots[i]
		if tick<shot[2]+shot[3]: continue
		shots.remove_at(i)
		var cell:Vector2i=shot[1]
		var victim:Piece=things.get(shot[5])
		var kind:=victim.kind if victim else GUARD
		var connected:bool=victim!=null and victim.near(cell)<=shot[3]
		# Keep the original aim cell for splash damage. Snapshot contact before a
		# lethal hit removes the unit, without adding fields to serialized shots.
		var contact:Vector2i=victim.area.get_center() if connected else cell
		effects.append({"style":"impact","pos":cell,"area":Rect2i(cell,Vector2i.ONE),
			"age":tick,"life":2,"red":shot[4],"facing":contact-shot[0],"kind":kind,"weapon":shot[7],
			"contact":contact,"connected":connected,"airborne":connected and victim.flying()})
		if shot[7]==6:
			for other:Piece in forces.values():
				if other.red!=shot[4] and other!=victim and other.kind>=WORKER and other.near(cell)<=2: hit(other,13,other.at-cell,shot[7])
		if connected:
			hit(victim,shot[6],cell-shot[0],shot[7])
			if shot[4]: report_attack(victim)
			if result!="": return
			var sound:String={1:"bolt",8:"bolt",Corps.AIR:"bolt",4:"stone",5:"arcane",6:"arcane"}.get(shot[7],"block")
			cue(sound,cell)
			if kind<=BARRACKS: cue("debris",cell)

var broken:=false
var bridge_job:=0
var deck_progress:=0
var claimed:=[]
func refresh_woods():
	if rules.biome!=1: return
	var cover:=land.opaque.duplicate()
	for obj:Piece in things.values():
		if obj.kind==TREE:
			for c in cells(obj.area): cover[c]=true
	for eyes in [sight,ai.eyes]:
		eyes.opaque=cover
		eyes.stamps.clear()
		eyes.sources.clear()

func set_deck(damaged:bool):
	broken=damaged
	for c in cells(land.bridge): terrain[c.y][c.x]=int(broken)
	refresh_graph()

func bridge_order(ids:Array):
	if not land.bridge.has_area(): return
	var center:=land.bridge.get_center()
	if broken and wood<60:
		alert("修橋需 60 木")
		return
	for id in ids:
		var p:Piece=forces.get(id)
		if not p or p.red or p.banner or p.kind!=(WORKER if broken else GUARD): continue
		var bank:=center+Vector2i(3 if p.at.x>=center.x else -3,0)
		order([id],bank)
		bridge_job=id
		deck_progress=0
		alert("農民抵達後修橋　60 木" if broken else "軍隊抵達後拆橋","order")
		return
	alert("修橋需要農民" if broken else "拆橋需要軍隊")

func landmarks():
	if tick%5==0:
		for ruin in land.ruins:
			if ruin in claimed: continue
			for p:Piece in forces.values():
				if p.red or p.banner or p.kind<WORKER or p.near(ruin)>1: continue
				claimed.append(ruin)
				log_event(15,ruin)
				gold+=65
				wood+=35
				alert("探索古蹟　＋65 金　＋35 木","supply")
				break
	if not bridge_job: return
	var crew:Piece=forces.get(bridge_job)
	if not crew or crew.task not in ["idle","move"]:
		bridge_job=0
		return
	if not land.bridge.grow(3).has_point(crew.at):
		if crew.task=="idle": bridge_job=0
		return
	if crew.task=="move": return
	if not broken:
		for tile in cells(land.bridge):
			if occupied.has(tile): return
	elif wood<60:
		bridge_job=0
		alert("木材不足，無法修橋")
		return
	deck_progress+=1
	crew.animation=tick+2
	crew.facing=land.bridge.get_center()-crew.at
	if deck_progress%4==1: cue("mallet" if broken else "timber",crew.at)
	if deck_progress>=20:
		if broken: wood-=60
		set_deck(not broken)
		bridge_job=0
		alert("橋已拆除，部隊改走陸路" if broken else "橋梁已修復","done")

# Process the head of each marching column first. Only swap turn slots
# within one order. Other squads, buildings and combat keep their initiative.
func march_sequence() -> Array:
	var turns:=forces.values()
	var groups:={}
	var distances:={}
	for i in turns.size():
		var p:Piece=turns[i]
		if p.flying() or p.column==INVALID or p.task not in ["move","advance"] or p.target or p.intercept!=INVALID: continue
		var key:=p.column
		if not groups.has(key): groups[key]=[]
		groups[key].append(i)
		var path:=route(Rect2i(key,Vector2i.ONE),true,detour(p))
		distances[p.id]=path.distance_at(p.at)
	for indexes:Array in groups.values():
		if indexes.size()<2: continue
		var group:=[]
		for i in indexes: group.append(turns[i])
		group.sort_custom(func(a:Piece,b:Piece):
			if distances[a.id]!=distances[b.id]: return distances[a.id]<distances[b.id]
			var ra:=field_orders.rank_of(a.variant,formations)
			var rb:=field_orders.rank_of(b.variant,formations)
			return a.id<b.id if ra==rb else ra<rb)
		for j in indexes.size(): turns[indexes[j]]=group[j]
	return turns

func follow_column(p:Piece)->bool:
	if p.column==INVALID: return false
	if p.blocked<5 and graph.open(p.column):
		var trunk:=route(Rect2i(p.column,Vector2i.ONE),true,detour(p))
		var distance:=trunk.distance_at(p.at)
		var narrow:bool=land.bridge.has_point(p.at) or graph.edges.get(p.at,[]).size()<=3
		var radius:=2 if narrow else clampi(3+ceili(p.goal.distance_to(p.column)),6,16)
		if distance<Flow.INF_COST and distance>radius:
			advance(p,trunk)
			return true
	p.column=INVALID
	p.closest_step=Flow.INF_COST
	p.retry=0
	return false

var crossings:={}
func step() -> void:
	if result!="": return
	tick+=1
	resolve_shots()
	if result!="": return
	research.update(self)
	while not deliveries.is_empty() and tick-deliveries.front().x>=INCOME_WINDOW: deliveries.pop_front()
	while receipts and tick-receipts.front().x>=INCOME_WINDOW: receipts.pop_front()
	while not incidents.is_empty() and tick-incidents.back().tick>=REPORT_TIME: incidents.pop_back()
	landmarks()
	crossings.clear()
	while not effects.is_empty() and effects[0].age+effects[0].life<tick:
		effects.pop_front()
	if tick%5==0:
		step_plans()
		works.update(self)
		if auto_transfer and exhausted: relocate_miners(true)
		idle_repairs()
		if wings: Coalition.plan(self)
		red_strategy()
	index_forces()
	field_orders.relieved.clear()
	for p: Piece in march_sequence():
		if result!="": break
		if not things.has(p.id) or field_orders.relieved.has(p.id): continue
		p.prev=p.at
		if not p.banner and p.red and p.kind==RAIDER and tick%10==0 and p.task=="idle" and p.at.distance_squared_to(land.red.gate)<64: p.hp=mini(p.total,p.hp+5)
		if p.kind<WORKER:
			if p.kind==FARM: Industry.tower(self,p)
			if p.queue:
				if p.red: red_train(p)
				else: train(p)
			continue
		if p.task=="shelter":
			works.evacuate(self,p)
			continue
		if p.flying():
			fight(p)
			continue
		if p.task=="move":
			if follow_column(p): continue
			if (p.blocked>=5 and p.at.distance_squared_to(p.goal)<25) or not graph.open(p.goal):
				p.column=INVALID
				var next:=destination(p.goal,{p.goal:true},detour(p))
				if next!=INVALID: p.goal=next
				p.blocked=0
			if p.at==p.goal or not graph.open(p.goal) or (occupied.has(p.goal) and p.at.distance_squared_to(p.goal)<=2):
				next_leg(p)
				if p.task=="move": continue
			else:
				var f:=route(Rect2i(p.goal,Vector2i.ONE),true,detour(p))
				var remaining:=f.distance_at(p.at)
				if remaining<p.closest_step:
					p.closest_step=remaining
					p.retry=0
				elif remaining<Flow.INF_COST:
					p.retry+=1
					if p.retry>=6:
						# Keep navigating around a pocket until the unit reaches a
						# strictly lower contour. Normal downhill steps can oscillate.
						var free:=f.detour(p.at,occupied,crossings,{},maxi(0,p.closest_step-1))
						if free!=p.at:
							stride_to(p,free)
							continue
						if p.retry>=12 and remaining<=6:
							next_leg(p)
							continue
				if remaining==Flow.INF_COST:
					p.stop()
					if not p.red: alert("目的地無法通行")
				else:
					advance(p,f)
					continue
		if p.kind==WORKER and p.task in ["return","gather","build"]:
			labor(p)
		else:
			fight(p)
	sectors.clear()
	if tick%5==0: history.sample(self)
	if tick%50==0:
		var rates:=income()
		income_history.append(Vector3i(tick,rates.x,rates.y))
		if income_history.size()>HISTORY_LIMIT: income_history.pop_front()
	if result=="" and count(HALL)==0 and (count(WORKER)==0 or not afford(HALL)):
		result="lost"
	chapter.update(self)
	if result=="lost":
		cue("lost")
	update_sight()
