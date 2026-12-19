extends SceneTree
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")
func _initialize(): call_deferred("run")
func run():
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.activate("play")
	var g:S=v.g
	var survivors:Array=g.jobs().idle
	var worker:S.Piece=g.forces[survivors[0]]
	for p in g.forces.values():
		if not p.red and p!=worker: g.destroy(p)
	g.occupied.erase(worker.at)
	worker.at=Vector2i(4,26)
	worker.area.position=worker.at
	worker.prev=worker.at
	worker.stop()
	g.occupied[worker.at]=worker.id
	g.update_sight()
	var checked:=false
	for j in 800:
		g.step()
		if not g.ai.search_step:
			assert(g.ai.sightings==0)
		elif not checked:
			checked=true
			var copy=Save.restore(Save.capture(v))
			assert(copy and copy.ai.search_step==g.ai.search_step and copy.ai.scout_start==g.ai.scout_start)
		if g.result!="": break
	assert(checked and g.ai.sightings>0 and g.ai.attacks>=1 and g.result=="lost")
	print("Surviving worker outside start, visible reacquisition and paid assault PASS")
	v.queue_free()
	quit()
