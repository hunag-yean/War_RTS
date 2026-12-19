extends SceneTree
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")
func _initialize():call_deferred("run")
func run():
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	for i in range(1,5):
		v.activate("setup")
		v.activate("teams_3")
		v.activate("spawn_"+str(i))
		await process_frame
		v.activate("apply")
		var g:S=v.g
		assert(g.wings.size()==2 and g.rules.spawn==i and g.pop()==9)
		assert((g.land.blue.center.x<64)==(i in [1,3]))
		assert((g.land.blue.center.y<64)==(i<=2))
		assert(preload("res://tests/fixture.gd").workers(g).size()==3)
		assert(v.ids(S.GUARD).size()==6 and v.ids(S.WORKER).size()==3)
		assert(g.wings[0].side==1 and g.wings[1].side==2)
		if i==4:
			v.activate("play")
			for j in 105:g.step()
			for w in g.wings: assert(w.trained==3 and w.money>95)
			var loaded=Save.restore(Save.capture(v))
			assert(loaded and loaded.wings==g.wings and loaded.land.mines==g.land.mines)
	print("Four starts, two autonomous mining armies, save PASS")
	v.queue_free()
	quit()
