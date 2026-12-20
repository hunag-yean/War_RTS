extends SceneTree
const S=preload("res://settlement.gd")
const C=preload("res://checkpoint.gd")
func _initialize(): call_deferred("run")
func click(v,action:String):
	var button:=InputEventMouseButton.new()
	button.button_index=MOUSE_BUTTON_LEFT
	var found:=false
	for zone in v.zones:
		if zone[1]==action:
			button.position=zone[0].get_center()
			found=true
			break
	assert(found)
	for down in [true,false]:
		button.pressed=down
		v._input(button)

func frame(v):
	v.refresh_display(0,[])
	await process_frame
	await process_frame
	assert(not v.zones.any(func(z):return z[1]=="corps" or z[1].begins_with("open_")))

func check_hall(v):
	var g:S=v.g
	var hall:S.Piece=g.forces[v.ids(S.HALL)[0]]
	v.selected=[hall.id]
	var start:=Vector2i(g.gold,g.wood)
	for classic in [true,false]:
		v.layout(classic)
		await frame(v)
		assert(v.zones.filter(func(z):return z[1].begins_with("role_")).size()==1)
		assert(v.zones.any(func(z):return z[1]=="research_0"))
		var key:=InputEventKey.new()
		key.keycode=KEY_K
		key.pressed=true
		v._input(key)
		assert(v.confirm=="" and not hall.queue and v.selected==[hall.id])
		click(v,"role_0")
		assert(hall.recruits==[0] and v.confirm=="")
		for j in 5: v._process(S.STEP)
		assert(hall.trained==5)
		await frame(v)
		click(v,"cancel_job_0")
		assert(hall.queue==0 and start==Vector2i(g.gold,g.wood))
		v.activate("production")
		await frame(v)
		click(v,"find_"+str(hall.id))
		assert(v.confirm=="" and v.selected==[hall.id])
		await frame(v)
		assert(v.zones.any(func(z):return z[1]=="role_0"))
	v.layout(true)

func run():
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.muted=true
	v.activate("play")
	var g:S=v.g
	g.gold=6000
	g.wood=6000
	await check_hall(v)
	for n in 5:
		g.add(S.BARRACKS,Vector2i(35+n*8,60))
		g.add(S.FARM,Vector2i(35+n*8,66))
	v.activate("production")
	v.activate("all_camps")
	assert(v.selected.size()==5)
	for id in v.selected: v.activate("role_0")
	var ids:Array=v.selected.duplicate()
	for id in ids: assert(g.things[id].recruits==[0])
	for id in ids: v.activate("role_1")
	v.activate("role_2")
	var b:S.Piece=g.things[ids[0]]
	assert(b.recruits==[0,1,2])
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
