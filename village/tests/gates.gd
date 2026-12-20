extends SceneTree
const S=preload("res://settlement.gd")
const Store=preload("res://checkpoint.gd")
func _initialize(): call_deferred("run")
func run():
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.muted=true
	v.activate("play")
	var g:S=v.g
	g.gold=4000
	g.wood=4000
	v.activate("workers")
	assert(not g.build(S.FARM,g.land.blue.farm,v.selected,12))
	g.rules.practice=true
	var workers:Array=v.selected
	var town:int=v.ids(S.HALL)[0]
	g.add(S.FARM,g.land.blue.camp).variant=1
	g.refresh_graph()
	var camp:=g.add(S.BARRACKS,g.destination_for_building(S.BARRACKS,g.land.blue.gate))
	g.refresh_graph()
	var mill:=g.add(S.FARM,g.destination_for_building(S.FARM,g.land.blue.gate))
	mill.variant=9
	g.refresh_graph()
	for i in [0,3,4,5]:
		v.selected=[{0:town,3:town,4:camp.id,5:mill.id}[i]]
		v.activate("research_"+str(i))
		assert(not g.tech[i] and g.research.jobs)
		for j in g.research.duration(g,i): g.step()
		assert(g.tech[i])
	v.selected=workers
	# No tech level, direct command, reservation or construction line can build a retired site.
	var at:=g.destination_for_building(S.FARM,g.land.blue.farm)
	assert(at!=S.INVALID and g.valid_site(S.FARM,at))
	for id in [11,12,13]:
		assert(not g.valid_site(S.FARM,at,id))
		assert(not g.build(S.FARM,at,workers,id))
		assert(not g.enqueue(S.FARM,at,workers,id))
		v.activate("place_"+str(id))
		assert(v.place==-1)
	var normal:=g.add(S.GUARD,g.land.blue.center)
	g.equip(normal,S.Corps.AIR)
	var removed:=[]
	for variant in [11,12,13,11]:
		var where:=g.destination_for_building(S.FARM,g.land.blue.farm)
		assert(where!=S.INVALID)
		var site:=g.add(S.FARM,where,removed.size()==3)
		site.variant=variant
		removed.append(site.id)
		if site.red: g.known[site.id]=site
	var worker:S.Piece=g.forces[workers[0]]
	var unfinished:S.Piece=g.forces[removed[1]]
	unfinished.progress=.3
	worker.task="build"
	worker.target=unfinished.id
	var enemy:=g.find_red(S.RAIDER)
	enemy.task="attack"
	enemy.target=removed[0]
	g.launch(enemy,unfinished,20,1)
	g.works.line=[at+Vector2i(5,0)]
	g.works.mason=worker.id
	g.plans=[{"kind":S.FARM,"special":12,"at":at,"crew":[worker.id]},
		{"kind":S.FARM,"special":9,"at":at,"crew":[worker.id]}]
	var old:=Store.capture(v)
	old.version=16
	old.works.road=false
	var restored:=Store.restore(old)
	assert(restored and restored.tech[5] and restored.forces[normal.id].flying())
	assert(restored.plans.size()==1 and restored.plans[0].special==9)
	assert(restored.works.line.is_empty() and restored.shots.is_empty())
	assert(restored.forces[worker.id].task=="idle" and restored.forces[enemy.id].target==0)
	for id in removed:
		assert(not restored.things.has(id) and not restored.forces.has(id) and not restored.known.has(id))
		for cell in g.cells(g.forces[id].area): assert(restored.graph.open(cell))
	assert(restored.gold==g.gold+235 and restored.wood==g.wood+135)
	assert(restored.red_gold==g.red_gold+45 and restored.red_wood==g.red_wood+25)
	v.g=restored
	var next:=Store.restore(Store.capture(v))
	assert(next and next.gold==restored.gold and next.wood==restored.wood)
	print("Castle tech, retired IDs, both refunds, open paths, stale targets, pending works and resave PASS")
	v.queue_free()
	quit()
