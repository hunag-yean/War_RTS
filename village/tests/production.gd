extends SceneTree
const S=preload("res://settlement.gd")
const C=preload("res://checkpoint.gd")
func _initialize(): call_deferred("run")
func run():
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.activate("play")
	var g:S=v.g
	g.gold=6000
	g.wood=6000
	for n in 5:
		g.add(S.BARRACKS,Vector2i(35+n*8,60))
		g.add(S.FARM,Vector2i(35+n*8,66))
	v.activate("production")
	v.activate("all_camps")
	assert(v.selected.size()==5)
	v.activate("batch")
	var ids:Array=v.selected.duplicate()
	for id in ids: assert(g.things[id].recruits==[0])
	v.activate("corps")
	v.activate("role_1")
	v.activate("batch")
	v.activate("corps")
	v.activate("role_2")
	v.activate("train")
	var b:S.Piece=g.things[ids[0]]
	assert(b.recruits==[0,1,2])
	v.activate("corps")
	v.activate("role_0")
	var before:=g.gold
	v.activate("refund")
	assert(g.gold==before+70 and b.recruits==[0,1])
	g.order(ids,g.land.blue.gate)
	for id in ids: assert(g.things[id].rally==g.land.blue.gate)
	v.activate("production")
	v.refresh_display(0,[])
	await process_frame
	await process_frame
	assert(v.zones.any(func(z):return z[1]=="all_camps"))
	v.activate("close")
	var w:S.Piece=g.things[v.ids(S.WORKER)[0]]
	var mine:=g.closest(w,S.MINE)
	g.order([w.id],mine.at,mine.id)
	g.hit(w,4)
	assert(not g.works.auto_shelter and w.task=="gather")
	g.works.auto_shelter=true
	g.hit(w,4)
	assert(w.task=="shelter")
	var loaded:=C.restore(C.capture(v))
	assert(loaded and loaded.things[b.id].recruits==[0,1])
	var worker:S.Piece=loaded.things[w.id]
	loaded.tick+=26
	loaded.works.evacuate(loaded,worker)
	assert(worker.task=="gather" and worker.resource==mine.id)
	for expected in [0,1]:
		for frame in 40: loaded.train(loaded.things[b.id])
		assert(loaded.things[loaded.uid].variant==expected)
	assert(loaded.things[b.id].queue==0)
	print("Five queues, mixed roles, cancellation, rally, safety and restore PASS")
	v.queue_free()
	quit()
