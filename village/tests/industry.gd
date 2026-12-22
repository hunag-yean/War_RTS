extends SceneTree
const S=preload("res://settlement.gd")
func _initialize(): call_deferred("run")
func run():
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.activate("play")
	var g:S=v.g
	g.gold=2000
	g.wood=2000
	v.activate("workers")
	v.activate("build")
	await process_frame
	v.activate("place_1")
	assert(v.special==1)
	assert(g.build(S.FARM,g.land.blue.farm,[v.selected[0]],1))
	for i in ceili(S.build_seconds(S.FARM,1)/S.STEP)+35:
		g.step()
		if S.Industry.has_site(g,1): break
	assert(g.cap()==10 and S.Industry.has_site(g,1))
	v.activate("research_1")
	assert(not g.research.jobs)
	var smith:S.Piece=g.forces.values().filter(func(b):return b.kind==S.FARM and b.variant==1 and not b.red)[0]
	v.selected=[smith.id]
	v.activate("research_1")
	for i in g.research.duration(g,1)-1: g.step()
	assert(not g.tech[1] and g.research.busy(smith))
	g.step()
	assert(g.tech[1] and not g.research.busy(smith))
	var tower=g.add(S.FARM,g.land.blue.camp)
	tower.variant=7
	var foe=g.add(S.RAIDER,tower.at+Vector2i(6,0),true)
	g.update_sight()
	S.Industry.tower(g,tower)
	g.tick+=6
	g.resolve_shots()
	assert(foe.hp<foe.total)
	print("Worker sites, upgrades, tower PASS")
	v.queue_free()
	quit()
