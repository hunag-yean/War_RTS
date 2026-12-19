extends SceneTree
## With a real display. A frame time is the wall interval between presented
## test frames. Command latency excludes OS input travel and network latency.
const S=preload("res://settlement.gd")
func _initialize():call_deferred("run")

func run():
	var v=preload("res://main.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.lobby.page=""
	var opts:=S.Rules.new()
	opts.practice=true
	v.restart(60811,null,opts,1)
	v.activate("play")
	v.guide_open=false
	var g:S=v.g
	var center:=Vector2i(65,62)
	# A cleared benchmark field isolates the same 200 moving combatants.
	for p in g.things.values():
		if p.kind in [S.MINE,S.TREE] and p.near(center)<27: g.things.erase(p.id)
	for dy in range(-25,26):
		for dx in range(-25,26): g.terrain[center.y+dy][center.x+dx]=0
	g.refresh_graph()
	var team:=[]
	for enemy in [false,true]:
		for j in 100:
			var at:=center+Vector2i((1 if enemy else -1)*(1+j/10),j%10-5)
			var p:=g.add(S.RAIDER if enemy else S.GUARD,at,enemy)
			g.equip(p,j%7)
			if enemy: p.task="raid"
			else: team.append(p.id)
	g.update_sight()
	v.selected=team.duplicate()
	v.zoom=1.1
	v.focus_at(v.loc(center))
	for i in 5:
		v.refresh_display(0.,[])
		await process_frame
		await RenderingServer.frame_post_draw
	var e:=InputEventMouseButton.new()
	e.position=v.loc(center+Vector2i(0,9))*v.zoom+v.offset
	e.pressed=true
	e.button_index=MOUSE_BUTTON_RIGHT
	v.point=e.position
	var clock:=Time.get_ticks_usec()
	v._input(e)
	var cost:=Time.get_ticks_usec()-clock
	var moving:=team.filter(func(id):return g.forces[id].task=="move").size()
	assert(moving>90)
	v._process(.05)
	await process_frame
	await RenderingServer.frame_post_draw
	var visible:=Time.get_ticks_usec()-clock
	g.deploy(team,center+Vector2i(5,0),"advance")
	var frames:=[]
	for i in 42:
		var timer:=Time.get_ticks_usec()
		v._process(.05)
		await process_frame
		await RenderingServer.frame_post_draw
		frames.append((Time.get_ticks_usec()-timer)/1000.)
		if i==17 and OS.get_cmdline_user_args(): root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	frames.sort()
	print("Rendered 200 combatants, ",moving," ordered. Input CPU ",cost/1000.," ms, input to first redraw ",visible/1000.," ms. 42 frames p50 ",frames[21]," ms, p95 ",frames[39]," ms PASS")
	v.audio.stop_all()
	# Give the audio mixer time to release active playback before shutdown.
	await create_timer(.35).timeout
	v.queue_free()
	for i in 4: await process_frame
	quit()
