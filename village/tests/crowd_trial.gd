extends SceneTree
const S=preload("res://settlement.gd")
func _initialize(): call_deferred("run")

func run():
	var v=preload("res://main.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	if "--crowd=150" not in OS.get_cmdline_user_args(): v.duel.crowd(v)
	assert(v.g.rules.practice and v.started and v.paused and not v.atlas)
	assert(v.selected.size()==75 and v.lobby.page=="" and v.confirm=="")
	var view:=Rect2(v.world(v.FIELD.position),v.FIELD.size/v.zoom)
	var blue:=0
	var red:=0
	for p:S.Piece in v.actors:
		if p.kind<S.GUARD or not view.encloses(v.avatar_bounds(p)): continue
		assert(v.g.graph.open(p.at) and v.g.occupied.get(p.at)==p.id)
		assert(p.hp==S.Corps.LIFE[p.variant] and p.total==p.hp)
		if p.red: red+=1
		else: blue+=1
	print("Practice ",blue," vs ",red)
	assert(red==75 and blue==75)
	v._process(.2)
	assert(v.g.tick==0)
	v.activate("pause")
	assert(not v.paused)
	var render:=DisplayServer.get_name()!="headless"
	for i in 7:
		v._process(.1)
		if render:
			await process_frame
			await RenderingServer.frame_post_draw
			if i==3 and OS.get_cmdline_user_args():
				root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	assert(v.g.tick==3 and v.saved_tick==-1)
	assert(v.g.forces.values().any(func(p):return p.last_strike>0))
	v.audio.stop_all()
	v.queue_free()
	for i in 4: await process_frame
	print("Practice battle PASS")
	quit()
