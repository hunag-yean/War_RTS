extends SceneTree
const S=preload("res://settlement.gd")
const Store=preload("res://checkpoint.gd")
func _initialize(): call_deferred("run")
func run():
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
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
	assert(g.build(S.FARM,g.destination_for_building(S.FARM,g.land.blue.farm),v.selected,12))
	var gate:S.Piece=g.things[g.uid]
	for i in 60: g.step()
	var at:=gate.at+Vector2i(2,1)
	assert(gate.progress>=1 and not g.graph.open(at))
	assert(g.toggle_gate(gate) and g.graph.open(at))
	var restored:=Store.restore(Store.capture(v))
	assert(restored and restored.graph.open(at) and restored.tech[5])
	var worker:=g.add(S.WORKER,at)
	assert(not g.toggle_gate(gate))
	g.destroy(worker)
	assert(g.toggle_gate(gate) and not g.graph.open(at))
	print("Castle, gate passage, occupant safety and restore PASS")
	v.queue_free()
	quit()
