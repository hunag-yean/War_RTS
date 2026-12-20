extends SceneTree
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")
var v
var g:S
var crew:Array
func _initialize(): call_deferred("run")

func at(kind:int,cell:Vector2i) -> S.Piece:
	for p:S.Piece in g.things.values():
		if p.kind==kind and p.at==cell: return p
	return null

func reachable(expect:bool) -> void:
	for dry in [false,true]:
		var path:=g.route(Rect2i(g.land.blue.gate,Vector2i.ONE),true,dry)
		assert((path.distance_at(g.land.red.gate)<S.Flow.INF_COST)==expect)
		assert((path.distance_at(g.land.blue.local_site(4,-12,1))<S.Flow.INF_COST)==expect)

func build(cell:Vector2i) -> S.Piece:
	var reason:=g.site_problem(S.FARM,cell)
	if reason: print("Plot ",cell-g.land.blue.center," ",reason)
	assert(g.build(S.FARM,cell,crew))
	var farm:=at(S.FARM,cell)
	for i in 85: g.step()
	assert(farm.progress==1.)
	return farm

func chop(cell:Vector2i,shift:bool) -> void:
	var tree:=at(S.TREE,cell)
	assert(tree and g.seen(tree))
	var before:=g.wood
	v.selected=crew.duplicate()
	v.point=v.loc(cell+Vector2i.DOWN)*v.zoom+v.offset
	if shift: v.command(true)
	else:
		v.activate("fell")
		v.click(false,false)
	assert(g.forces[crew[0]].resource==tree.id and g.forces[crew[0]].single_tree)
	for i in 7: g.step()
	# The order must not turn into continuous logging on load.
	if not shift:
		g=Save.restore(Save.capture(v))
		assert(g and g.land.sheltered)
		g.rules.practice=true
		v.g=g
	for i in 145: g.step()
	assert(not g.things.has(tree.id) and g.wood==before+S.HEALTH[S.TREE])
	for id in crew: assert(g.forces[id].task=="idle" and not g.forces[id].cargo)
	v.tiles.reveal_clearings(g.clearings)
	assert(v.tiles.clearings.has(cell))

func check_infiltration() -> void:
	# A real raider follows the newly open route from outside to the hall.
	var b:=g.land.blue
	var snapshot:=Save.capture(v)
	var intruder:=g.add(S.RAIDER,b.local_site(4,-12,1),true)
	intruder.task="flank"
	intruder.home=b.gate
	intruder.goal=b.gate
	g.ai.departed=g.tick
	for tick in 12:
		g.step()
		if intruder.at.y>=b.center.y-7: break
	print("Enemy entered at ",intruder.at-b.center," from rear at ",b.local_site(4,-12,1)-b.center)
	assert(intruder.at.y>=b.center.y-7)
	g=Save.restore(snapshot)
	g.rules.practice=true
	v.g=g

func check_corner() -> void:
	var b:=g.land.blue
	var inside:=b.local_site(-14,1,1)
	var outside:=b.local_site(-15,0,1)
	assert(g.graph.open(inside) and g.graph.open(outside))
	assert(not g.graph.can_step(inside,outside))
	var victim:=g.add(S.WORKER,inside)
	var enemy:=g.add(S.RAIDER,outside,true)
	enemy.task="raid"
	enemy.goal=b.gate
	enemy.home=b.gate
	g.ai.departed=g.tick
	g.fight(enemy)
	assert(victim.hp==victim.total)
	assert(at(S.FARM,b.alley).hp<at(S.FARM,b.alley).total)
	g.destroy(enemy)
	g.destroy(victim,true)

func check_breach(cell:Vector2i) -> void:
	var farm:=at(S.FARM,cell)
	for id in v.ids(S.GUARD): g.destroy(g.forces[id],true)
	var scout:=g.find_red(S.RAIDER)
	scout.task="raid"
	scout.goal=g.land.blue.gate
	scout.home=scout.goal
	g.ai.departed=g.tick
	g.ai.act(g,scout)
	assert(scout.task=="raid")
	scout.stop()
	var start:=cell+Vector2i(2,5)
	assert(g.graph.open(start))
	var attacker:=g.add(S.RAIDER,start,true)
	attacker.task="raid"
	attacker.goal=g.land.blue.gate
	attacker.home=attacker.goal
	g.ai.departed=g.tick
	for i in 30:
		g.step()
		assert(attacker.at.y>=cell.y+3)
		if farm.hp<farm.total: break
	assert(farm.hp<farm.total)
	g.destroy(farm,true)
	reachable(true)

func run():
	v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	for biome in [0,1]:
		var options:=S.Rules.new()
		options.practice=true
		options.stock=2
		options.biome=biome
		v.restart(60811+4*biome,null,options,1)
		v.activate("play")
		g=v.g
		crew=v.ids(S.WORKER)
		var b:=g.land.blue
		# A construction interruption must not turn a one-tree order into
		# clearance of the next row after the worker returns.
		var log:=at(S.TREE,b.timber)
		g.order(crew,log.at,log.id,true)
		print("Base ",b.center," orientation ",b.side)
		reachable(true)
		build(b.entrance)
		for i in 100: g.step()
		assert(g.stumps.size()==1 and g.stumps.has(log.at))
		for id in crew: assert(g.forces[id].task=="idle")
		reachable(true)
		build(b.alley)
		reachable(false)
		var mine:=at(S.MINE,b.mine)
		var gold:=g.gold
		g.order(crew,mine.at,mine.id)
		for i in 44: g.step()
		assert(g.gold>gold)
		for i in 2:
			chop(b.back_trees[i],i==1)
			assert(g.stumps.size()==i+2)
			reachable(i==1)
			g=Save.restore(Save.capture(v))
			assert(g and g.stumps.size()==i+2 and g.clearings.size()==i+2)
			g.rules.practice=true
			v.g=g
			reachable(i==1)
		g.order(crew,b.gate)
		for i in 36: g.step()
		check_infiltration()
		var rear:=b.local_site(1,-7,5)
		build(rear)
		reachable(false)
		assert(g.site_problem(S.FARM,b.local_site(-4,-7,5))=="")
		check_corner()
		check_breach(b.entrance)
		var hidden:=at(S.TREE,g.land.red.back_trees[0])
		assert(not g.seen(hidden))
		g.destroy(hidden)
		g.update_sight()
		assert(not g.clearings.has(hidden.at))
		g.add(S.GUARD,g.land.red.local_site(4,-7,1))
		g.update_sight()
		assert(g.clearings.has(hidden.at))
		print("Biome ",biome," two gates, mining, two cuts, reload, reseal and breach PASS")
	v.g=S.new(60811,1,null,128,false)
	var legacy:=Save.capture(v)
	legacy.version=11
	legacy.rules.append(false)
	for field in ["groves","clearings","selective"]: legacy.erase(field)
	var old:=Save.restore(legacy)
	assert(old and not old.land.sheltered and old.land.trees==v.g.land.trees)
	print("Legacy terrain preserved PASS")
	v.queue_free()
	quit()
