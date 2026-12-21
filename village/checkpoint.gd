extends RefCounted
## Two alternating local records. Verify the payload before decoding any values.
## The map is deterministic. Only data is stored, never scripts, resources or nodes.
const S=preload("res://settlement.gd")
const FORMAT:=19
# Historical prices for a paid wall, closed gate and open gate. Leave later IDs intact.
const RETIRED:={11:Vector2i(45,25),12:Vector2i(95,55),13:Vector2i(95,55)}
const CURRENT:="riverwatch_286_"
const GAME:=["uid","gold","wood","tick","slain","losses","result","formations","recruited",
	"built","delivered","red_gold","red_wood","red_delivered","red_trained","conquered",
	"rebuild_after","garrison_index","keep_found","avoid_bridge","deliveries","incidents","warning_tick"]
const PIECE:=["id","kind","at","red","prev","hp","progress","variant","task","target","resource",
	"resume_gather","cargo","cargo_kind","goal","facing","wait","work","animation","last_strike",
	"shield_until","flash","queue","trained","repeating","rally","home","intercept"]
const UI:=["speed","selected","groups","muted","enhanced","following","elapsed","workers_open"]
const LIMIT:=2097152
var sequence:=0
var problem:=false
var recovered:=false
var prefix:=CURRENT
var enabled:=DisplayServer.get_name()!="headless"

static func fields(obj:Object,names:Array) -> Array:
	var out:=[]
	for name in names: out.append(obj.get(name))
	return out

static func apply_fields(obj:Object,names:Array,values:Variant) -> bool:
	if not values is Array or values.size()!=names.size(): return false
	for i in names.size():
		if typeof(obj.get(names[i]))!=typeof(values[i]): return false
	for i in names.size(): obj.set(names[i],values[i])
	return true

static func capture(v) -> Dictionary:
	var g:S=v.g
	var units:=[]
	var memory:=[]
	for p in g.things.values(): units.append(fields(p,PIECE))
	for p in g.known.values(): memory.append(fields(p,PIECE))
	var extra:={}
	for p:S.Piece in g.forces.values():
		if p.column!=S.INVALID or p.flank!=S.INVALID or not p.waypoints.is_empty():
			extra[p.id]=[p.column,p.flank,p.waypoints.duplicate(true)]
	var flags:={}
	for p:S.Piece in g.forces.values():
		if p.banner: flags[p.id]=p.banner
	var blocked:={}
	for p:S.Piece in g.forces.values():
		if p.blocked or p.retry or p.closest_step<S.Flow.INF_COST: blocked[p.id]=Vector3i(p.blocked,p.retry,p.closest_step)
	var tactics:={}
	for p:S.Piece in g.forces.values():
		if p.stance or p.priority or p.deployed: tactics[p.id]=Vector3i(p.stance,p.priority,p.deployed)
	var loads:={}
	var selective:=[]
	for p:S.Piece in g.forces.values():
		if p.single_tree: selective.append(p.id)
		if p.source_mine or p.trip_started>=0: loads[p.id]=Vector2i(p.source_mine,p.trip_started)
	return {"clustered":g.land.clustered,"groves":g.land.sheltered,"clearings":g.clearings.keys(),"selective":selective,
		"manual":true,"history":g.history.capture(),"receipts":g.receipts.duplicate(),"loads":loads,"patrol":Vector3i(g.ai.scout_start,g.ai.search_step,g.ai.last_attack),"journal":g.journal.duplicate(),"auto_transfer":g.auto_transfer,"income_history":g.income_history.duplicate(),"mission":g.rules.mission,"chapter":[g.chapter.stage,g.chapter.marked.duplicate(),g.chapter.rescued.duplicate(),g.chapter.stars],"biome":g.rules.biome,"deck":[g.broken,g.bridge_job,g.deck_progress],"ruins":g.claimed.duplicate(),"field_orders":g.field_orders.capture(g),"works":g.works.capture(g),"clan":g.rules.clan,"profile":g.rules.style,"counter":g.ai.counter,"tactics":tactics,"maintenance":g.maintenance,"exhausted":g.exhausted.duplicate(),"blocked":blocked,"flags":flags,"wings":g.wings.duplicate(true),"teams":g.rules.teams,"spawn":g.rules.spawn,"shots":g.shots.duplicate(true),"stumps":g.stumps.duplicate(),"tech":g.tech.duplicate(),"orders":extra,"version":FORMAT,"side":g.land.side,"seed":g.land.number,"game":fields(g,GAME),"ai":fields(g.ai,S.Opponent.SAVED),"units":units,
		"rules":fields(g.rules,S.Rules.SAVED),"research":g.research.jobs.duplicate(),
		"delivered_gold":g.delivered_gold,"guards":g.guard_history.duplicate(),
		"plans":g.plans.duplicate(true),"memory":memory,"explored":g.sight.explored,
		"ui":fields(v,UI),"classic":v.classic,"camera":v.previous_offset if v.atlas else v.offset,
		"zoom":v.previous_zoom if v.atlas else v.zoom}

static func unpack_piece(row:Variant,version:int,side:int) -> S.Piece:
	# The pursuit anchor is the only new field. V25.1 never had active patrols.
	if version==1 and row is Array and row.size()==PIECE.size()-1: row=row+[S.INVALID]
	if not row is Array or row.size()!=PIECE.size(): return null
	if not row[0] is int or not row[1] is int or not row[2] is Vector2i: return null
	var kind:int=row[1]
	if kind<0 or kind>S.RAIDER: return null
	var unit:=S.Piece.new(row[0],kind,row[2],S.SIZE[kind] if kind<S.WORKER else Vector2i.ONE)
	if not Rect2i(0,0,side,side).encloses(unit.area): return null
	if not apply_fields(unit,PIECE,row): return null
	if kind in [S.BARRACKS,S.GUARD,S.RAIDER] and (unit.variant<0 or unit.variant>=S.Corps.BLUE.size()): return null
	if kind==S.FARM and (unit.variant<0 or unit.variant>=S.Industry.NAMES.size()): return null
	if kind==S.FARM and version>=17 and unit.variant in RETIRED: return null
	if kind==S.FARM and unit.variant==15: unit.total=820
	if kind>=S.GUARD and unit.variant: unit.total=S.Corps.LIFE[unit.variant]
	# Legacy AI infantry had 116 maximum HP. Preserve the fraction still alive.
	if version<16 and kind==S.RAIDER and unit.variant==0 and unit.hp in range(1,117):
		unit.hp=roundi(unit.total*unit.hp/116.0)
	if unit.hp<=0 or unit.hp>unit.total: return null
	return unit

# Run after loading all order data, before rebuilding navigation and visibility.
# Removing a retired site is not combat destruction and must not trigger losses.
static func retire_barriers(g:S) -> Array[S.Piece]:
	var removed:={}
	var builders:Array[S.Piece]=[]
	for p:S.Piece in g.forces.values():
		if p.kind!=S.FARM or p.variant not in RETIRED: continue
		removed[p.id]=true
		var fee:Vector2i=RETIRED[p.variant]
		if p.red:
			g.red_gold+=fee.x
			g.red_wood+=fee.y
		else:
			g.gold+=fee.x
			g.wood+=fee.y
		g.things.erase(p.id)
		g.forces.erase(p.id)
	if not removed: return builders
	for p:S.Piece in g.forces.values():
		if p.target in removed or p.escort in removed:
			if p.kind==S.WORKER and p.task=="build": builders.append(p)
			else: p.stop()
	g.shots=g.shots.filter(func(shot):return shot[5] not in removed)
	return builders

static func restore(data:Dictionary) -> S:
	if not data.has_all(["version","seed","game","units","memory","explored","ui","camera","zoom"]): return null
	if not data.version is int or data.version<1 or data.version>FORMAT or not data.seed is int or data.seed<S.Map.MIN_SEED or data.seed>S.Map.MAX_SEED: return null
	var side=data.get("side",S.Map.LEGACY_SIDE if data.version<8 else 0)
	if not side is int or side not in [S.Map.SIDE,S.Map.LEGACY_SIDE]: return null
	if not data.explored is PackedByteArray or data.explored.size()!=side*side: return null
	if not data.units is Array or data.units.is_empty() or data.units.size()>4096: return null
	if not data.memory is Array: return null
	if not data.camera is Vector2 or not data.zoom is float: return null
	if data.version>=7 and not data.get("classic") is bool: return null
	var rules:=S.Rules.new()
	if not data.get("spawn",0) is int or not data.get("teams",0) is int: return null
	if not data.get("profile",0) is int or data.get("counter",0) not in [0,2,3,4]: return null
	if not data.get("clan",false) is bool or not data.get("command_tick",-300) is int: return null
	rules.clan=data.get("clan",false)
	rules.style=data.get("profile",0)
	if not data.get("biome",0) is int: return null
	if not data.get("mission",0) is int or data.get("mission",0) not in range(11): return null
	rules.mission=data.get("mission",0)
	rules.biome=data.get("biome",0)
	rules.spawn=data.get("spawn",0)
	rules.teams=data.get("teams",0)
	if not rules.valid(): return null
	if data.version>=6:
		var settings=data.get("rules")
		if data.version<14:
			if not settings is Array or settings.size()!=3 or not settings[2] is bool: return null
			settings=settings.slice(0,2)
		if not apply_fields(rules,S.Rules.SAVED,settings) or not rules.valid(): return null
	# Old maps must use their original terrain even after subsequent saves.
	if data.version>=12 and not data.has_all(["groves","clearings","selective"]): return null
	if not data.get("groves",false) is bool: return null
	# Seeds from saves through V31.6.24 must rebuild the original collision grid.
	if not data.get("clustered",false) is bool or (data.version>=19 and not data.has("clustered")): return null
	var g:=S.new(data.seed,1,rules,side,data.get("groves",false),data.get("clustered",false))
	g.ai.counter=data.get("counter",0)
	if data.has("shots"):
		if not data.shots is Array or data.shots.size()>1024: return null
		for shot in data.shots:
			if not shot is Array or shot.size()!=8 or not shot[0] is Vector2i or not shot[1] is Vector2i or not shot[4] is bool: return null
			for i in [2,3,5,6,7]:
				if not shot[i] is int: return null
			if shot[3]<1 or shot[3]>6 or shot[6]<0 or shot[6]>200: return null
		g.shots=data.shots.duplicate(true)
	if data.has("stumps"):
		if not data.stumps is Dictionary or data.stumps.size()>g.land.trees.size(): return null
		for cell in data.stumps:
			if not cell is Vector2i or cell not in g.land.trees: return null
		g.stumps=data.stumps.duplicate()
	var observed=data.get("clearings",[])
	if not observed is Array or observed.size()>g.stumps.size(): return null
	for cell in observed:
		if not cell is Vector2i or not g.stumps.has(cell): return null
		g.clearings[cell]=true
	if data.has("tech"):
		if not data.tech is Array or data.tech.size() not in [3,6,8]: return null
		for t in data.tech:
			if not t is bool: return null
		for i in data.tech.size(): g.tech[i]=data.tech[i]
	if not apply_fields(g,GAME,data.game): return null
	if g.incidents.size()>3: return null
	for a in g.incidents:
		if not a is Dictionary or not a.get("pos") is Vector2i or not g.land.bounds.has_point(a.pos): return null
		if not a.get("kind") is int or a.kind<0 or a.kind>S.RAIDER or not a.get("lost") is bool: return null
		if not a.get("tick") is int or a.tick<0 or a.tick>g.tick: return null
		if not a.get("sector",0) is int or a.get("sector",0) not in [0,1,2]: return null
		if not a.get("hits",1) is int or a.get("hits",1)<1 or a.get("hits",1)>999: return null
	if data.version>=4:
		if not data.get("plans") is Array or data.plans.size()>S.PLAN_LIMIT: return null
		for job in data.plans:
			if not job is Dictionary or job.get("kind") not in [S.HALL,S.FARM,S.BARRACKS]: return null
			if not job.kind is int or not job.get("at") is Vector2i or not job.get("crew") is Array: return null
			if not g.land.bounds.encloses(Rect2i(job.at,S.SIZE[job.kind])): return null
			var special=job.get("special",0)
			if not special is int: return null
			if data.version<17 and job.kind==S.FARM and special in RETIRED: continue
			if not g.unlocked(job.kind,special): return null
			if not job.get("team",false) is bool: return null
			if job.crew.is_empty() or job.crew.size()>S.GAME_LIMIT: return null
			for id in job.crew:
				if not id is int or id<1 or id>g.uid: return null
			g.plans.append(job.duplicate(true))
	if data.version>=3:
		if not apply_fields(g.ai,S.Opponent.SAVED,data.get("ai")): return null
		if g.ai.level not in range(S.Opponent.LEVELS.size()) or g.ai.lane not in [0,1]: return null
	else: g.ai.next_scout=g.tick+S.Opponent.FIRST[1]
	var patrol=data.get("patrol",Vector3i(g.ai.departed,0,-1))
	if not patrol is Vector3i or patrol.x<0 or patrol.x>g.tick or patrol.y<0 or patrol.y>g.tick or patrol.z< -1 or patrol.z>g.tick: return null
	g.ai.scout_start=patrol.x
	g.ai.search_step=patrol.y
	g.ai.last_attack=patrol.z
	if data.get("command_tick",-300)>g.tick or g.tick<0: return null
	g.things.clear()
	g.forces.clear()
	g.occupied.clear()
	g.airspace.clear()
	g.known.clear()
	for row in data.units:
		var p:=unpack_piece(row,data.version,side)
		if not p or g.things.has(p.id) or p.id>g.uid: return null
		if data.version<14:
			# Retire old objective orders, including obsolete intermediate waypoints.
			if p.task=="secure":
				p.stop()
				if p.red: g.ai.withdraw(g,p)
			elif p.task in ["raid","flank","recon"]: p.goal=p.home
		if p.kind==S.HALL:
			if data.version<15 and not p.red: p.variant=2 if g.tech[3] else int(g.tech[0])
			if p.variant not in [0,1,2]: return null
		g.things[p.id]=p
		if p.kind not in [S.MINE,S.TREE]: g.forces[p.id]=p
		if p.kind>=S.WORKER:
			var layer:=g.airspace if p.flying() else g.occupied
			if layer.has(p.at): return null
			layer[p.at]=p.id
	var selective=data.get("selective",[])
	if not selective is Array or selective.size()>g.forces.size(): return null
	for id in selective:
		var worker:S.Piece=g.forces.get(id)
		if not id is int or not worker or worker.kind!=S.WORKER or worker.red: return null
		worker.single_tree=true
	if not data.get("wings",[]) is Array or not data.get("flags",{}) is Dictionary: return null
	g.wings=data.get("wings",[]).duplicate(true)
	if g.wings.size()>2: return null
	for w in g.wings:
		if not w is Dictionary: return null
		for key in ["side","base","mine","money","trained","next"]:
			if not w.get(key) is int: return null
		if w.side not in [1,2] or w.get("directive",0) not in [0,1,2,3,4,5,6]: return null
		if w.get("directive",0)>=3:
			if w.side!=1 or not w.get("point") is Vector2i or not g.land.bounds.has_point(w.point): return null
			if not w.get("go") is int or not w.get("expire") is int or not w.get("party") is Array or not w.get("sync") is Dictionary: return null
			for id in w.sync:
				if not id is int or not w.sync[id] is Array or w.sync[id].size()!=3: return null
	for id in data.get("flags",{}):
		if not g.forces.has(id) or data.flags[id] not in [1,2]: return null
		g.forces[id].banner=data.flags[id]
	var records=data.get("receipts",[])
	if not records is Array or records.size()>S.GAME_LIMIT*S.INCOME_WINDOW: return null
	var prev_tick:=-1
	for row in records:
		if not row is Vector4i or row.x<0 or row.x<prev_tick or row.x>g.tick or row.x<=g.tick-S.INCOME_WINDOW: return null
		if row.y<=0 or row.y>g.uid or row.z<1 or row.z>20 or row.w< -1 or row.w>row.x: return null
		g.receipts.append(row)
		prev_tick=row.x
	if not data.get("loads",{}) is Dictionary: return null
	for id in data.get("loads",{}):
		var p:S.Piece=g.forces.get(id)
		var pair=data.loads[id]
		if not p or p.kind!=S.WORKER or p.red or p.banner or not pair is Vector2i: return null
		if pair.x<0 or pair.x>g.uid or pair.y< -1 or pair.y>g.tick: return null
		if pair.x and (not p.cargo or p.cargo_kind!=S.MINE): return null
		p.source_mine=pair.x
		p.trip_started=pair.y
	if data.version>=9:
		if not data.get("orders") is Dictionary: return null
		for id in data.orders:
			var p:S.Piece=g.forces.get(id)
			var extra=data.orders[id]
			if not p or not extra is Array or extra.size()!=3 or not extra[0] is Vector2i or not extra[1] is Vector2i or not extra[2] is Array or extra[2].size()>12: return null
			for leg in extra[2]:
				if not leg is Array or leg.size() not in [2,3] or not leg[0] is Vector2i or not leg[1] is Vector2i: return null
				if leg.size()==3 and (leg[2] not in ["advance","move"] or (leg[2]=="advance" and p.kind!=S.GUARD)): return null
			p.column=extra[0]
			p.flank=extra[1]
			p.waypoints=extra[2].duplicate(true)
	if data.version>=5:
		if not data.get("delivered_gold") is int or data.delivered_gold < -1 or data.delivered_gold>g.delivered: return null
		if not data.get("guards") is Array or data.guards.is_empty() or data.guards.size()>S.HISTORY_LIMIT: return null
		var previous:=-1
		for point in data.guards:
			if not point is Vector2i or point.x<=previous or point.x>g.tick or point.y<0 or point.y>S.GAME_LIMIT: return null
			previous=point.x
		g.delivered_gold=data.delivered_gold
		g.guard_history=data.guards.duplicate()
	else:
		# The previous formats only stored the total haul. Begin the chart here.
		g.delivered_gold=-1 if g.delivered else 0
		g.guard_history.clear()
		g.record_strength()
	if not g.field_orders.restore(g,data.get("field_orders",{})): return null
	if not g.works.restore(g,data.get("works",{}),data.version<13): return null
	if data.version<16:
		# AI soldiers used a fixed 8s timer. Migrate work already paid for.
		for b:S.Piece in g.forces.values():
			if b.red and b.queue and b.kind!=S.HALL and g.Industry.producer(g,b):
				b.trained=floori(mini(b.trained,40)*S.Corps.duration(g,b,b.first_role())/8.0)
	if data.version>=15 and not g.research.restore(g,data.get("research")): return null
	# Pre-31.1 saves enabled both helpers by default. Do not cancel issued orders.
	if not data.get("manual",false):
		g.field_orders.cooperate=false
		g.works.auto_shelter=false
	if not data.get("tactics",{}) is Dictionary: return null
	for id in data.get("tactics",{}):
		var t=data.tactics[id]
		if not g.forces.has(id) or not t is Vector3i or t.x not in [0,1,2] or t.y not in [0,1,2,3]: return null
		g.forces[id].stance=t.x
		g.forces[id].priority=t.y
		g.forces[id].deployed=t.z
	if not data.get("maintenance",false) is bool or not data.get("exhausted",[]) is Array: return null
	g.maintenance=data.get("maintenance",false)
	if not data.get("auto_transfer",false) is bool: return null
	g.auto_transfer=data.get("auto_transfer",false)
	for id in data.get("exhausted",[]):
		if not g.forces.has(id) or g.forces[id].kind!=S.WORKER or g.forces[id].red or g.forces[id].banner: return null
		g.exhausted.append(id)
	if not data.get("blocked",{}) is Dictionary: return null
	for id in data.get("blocked",{}):
		if not g.forces.has(id) or not data.blocked[id] is Vector3i: return null
		g.forces[id].blocked=data.blocked[id].x
		g.forces[id].retry=data.blocked[id].y
		g.forces[id].closest_step=data.blocked[id].z
	for row in data.memory:
		var p:=unpack_piece(row,data.version,side)
		if not p or p.kind>=S.WORKER: return null
		if p.kind==S.FARM and p.variant in RETIRED: continue
		g.known[p.id]=p
	var state=data.get("deck",[false,0,0])
	if not state is Array or state.size()!=3 or not state[0] is bool or not state[1] is int or not state[2] is int: return null
	if (state[0] or state[1]) and not g.land.bridge.has_area(): return null
	if state[0]:
		for c in g.cells(g.land.bridge):
			if g.occupied.has(c): return null
			g.terrain[c.y][c.x]=1
		g.broken=true
	g.bridge_job=state[1]
	g.deck_progress=clampi(state[2],0,20)
	if not data.get("ruins",[]) is Array: return null
	for c in data.get("ruins",[]):
		if not c in g.land.ruins or c in g.claimed: return null
		g.claimed.append(c)
	var previous_tick:=-1
	if not data.get("income_history",[]) is Array or data.get("income_history",[]).size()>S.HISTORY_LIMIT: return null
	for entry in data.get("income_history",[]):
		if not entry is Vector3i or entry.x<=previous_tick or entry.x>g.tick or entry.y<0 or entry.z<0: return null
		g.income_history.append(entry)
		previous_tick=entry.x
	if not g.history.restore(g,data.get("history")): return null
	if not g.restore_journal(data.get("journal",[])): return null
	if not g.chapter.restore(g,data.get("chapter",[0,[],[],0])): return null
	var released:Array[S.Piece]=[]
	if data.version<17: released=retire_barriers(g)
	g.sight=S.Vision.new(g.land)
	g.refresh_woods()
	g.sight.explored=data.explored.duplicate()
	g.sight.discovered=g.sight.explored.count(1)
	g.refresh_graph()
	g.update_sight()
	for worker in released: g.resume_work(worker)
	return g

func read_slot(slot:int) -> String:
	var key:=prefix+str(slot)
	if OS.has_feature("web"):
		var value=JavaScriptBridge.eval("(function(){try{return localStorage.getItem("+JSON.stringify(key)+") || ''}catch(e){return null}})()")
		if not value is String:
			problem=true
			return ""
		return value
	var path:="user://"+key+".sav"
	if not FileAccess.file_exists(path): return ""
	var f:=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>LIMIT: return "!"
	return f.get_as_text()

func store_slot(slot:int,record:String) -> bool:
	var key:=prefix+str(slot)
	if OS.has_feature("web"):
		var result=JavaScriptBridge.eval("(function(){try{const k="+JSON.stringify(key)+", v="+JSON.stringify(record)+";localStorage.setItem(k,v);return localStorage.getItem(k)===v?'saved':''}catch(e){return ''}})()")
		return result=="saved"
	var path:="user://"+key+".sav"
	var stage:=path+".new"
	var f:=FileAccess.open(stage,FileAccess.WRITE)
	if not f: return false
	f.store_string(record)
	f.flush()
	var ok:=f.get_error()==OK
	f.close()
	if not ok or FileAccess.get_file_as_string(stage)!=record: return false
	return DirAccess.rename_absolute(stage,path)==OK

func write(v) -> bool:
	if not enabled or not v.started: return false
	var data:=capture(v)
	data.serial=sequence+1
	var payload:=Marshalls.variant_to_base64(data,false)
	var record:=payload.sha256_text()+payload
	problem=record.length()>LIMIT or not store_slot(data.serial%2,record)
	if problem: return false
	sequence=data.serial
	recovered=false
	return true

func latest(v) -> Dictionary:
	if not enabled: return {}
	var current:=load_pair(v)
	# Import the newest compatible older game without ever writing into its slots.
	if current.is_empty() and prefix.begins_with(CURRENT):
		var active:=prefix
		for legacy in ["282","280","270"]:
			prefix=active.replace(CURRENT,"riverwatch_"+legacy+"_")
			current=load_pair(v)
			prefix=active
			if current:
				current["legacy"]="V"+legacy.left(2)
				break
	if current.is_empty() and prefix==CURRENT:
		for version in range(9,0,-1):
			prefix="riverwatch_25%d_"%version
			current=load_pair(v)
			prefix=CURRENT
			if not current.is_empty():
				current["legacy"]="V25.%d"%version
				break
	return current

func load_pair(v) -> Dictionary:
	var candidates:=[]
	for i in 2:
		var raw:=read_slot(i)
		if raw=="": continue
		if raw.length()<=64 or raw.length()>LIMIT or raw.substr(64).sha256_text()!=raw.left(64):
			recovered=true
			continue
		var data=Marshalls.base64_to_variant(raw.substr(64),false)
		if data is Dictionary and data.get("version") is int and data.version<14 and data.get("ui") is Array and data.ui.size()==UI.size()+1:
			data.ui.remove_at(1)
		if not data is Dictionary or not data.get("serial") is int or not data.get("ui") is Array or data.ui.size()!=UI.size():
			recovered=true
			continue
		candidates.append(data)
	candidates.sort_custom(func(a,b):return a.serial>b.serial)
	for data in candidates:
		var compatible:=true
		for i in UI.size():
			if typeof(v.get(UI[i]))!=typeof(data.ui[i]): compatible=false
		if compatible:
			var sim:=restore(data)
			if sim:
				sequence=data.serial
				data.simulation=sim
				return data
		recovered=true
	return {}
