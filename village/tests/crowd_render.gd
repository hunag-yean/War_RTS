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
	var g:S=v.g
	var center:=Vector2i(52,62)
	# A cleared benchmark field isolates the same 150 moving combatants.
	for p in g.things.values():
		if p.kind in [S.MINE,S.TREE] and p.near(center)<27: g.things.erase(p.id)
	for dy in range(-25,26):
		for dx in range(-25,26): g.terrain[center.y+dy][center.x+dx]=0
	g.refresh_graph()
	var team:=[]
	var soldiers:=[]
	for enemy in [false,true]:
		for j in 75:
			var at:=center+Vector2i((1 if enemy else -1)*(1+j/15),j%15-7)
			var p:=g.add(S.RAIDER if enemy else S.GUARD,at,enemy)
			g.equip(p,j%7)
			# Test-only headroom so focus fire cannot shrink the timed sample.
			p.total*=5
			p.hp=p.total
			soldiers.append(p)
			if enemy: p.task="raid"
			else: team.append(p.id)
	g.update_sight()
	v.selected=team.duplicate()
	v.zoom=1.1
	v.focus_at(v.loc(center))
	if DisplayServer.get_name()=="headless":
		g.deploy(team,center+Vector2i(5,0),"advance")
		var steps:=[]
		var states:=[]
		for t in 24:
			var start:=Time.get_ticks_usec()
			g.step()
			steps.append((Time.get_ticks_usec()-start)/1000.)
			var state:=[]
			for p in soldiers: state.append([p.id,p.at,p.task,p.target,p.hp,p.last_strike,p.facing])
			states.append(hash(state))
		steps.sort()
		print("Ticks p50 ",steps[11]," p95 ",steps[22]," mean ",steps.reduce(func(a,b): return a+b,0.)/24.," ms. State ",hash(states))
		# Original V31.6.6 trace, including the first deaths and retargets.
		if hash(states)!=2078585234:
			printerr("Battle state changed")
			quit(1)
			return
		print("PASS")
		v.queue_free()
		await process_frame
		quit()
		return
	for i in 5:
		v.refresh_display(0.,[])
		await process_frame
		await RenderingServer.frame_post_draw
	var e:=InputEventMouseButton.new()
	e.position=v.loc(center+Vector2i(0,9))*v.zoom+v.offset
	e.pressed=true
	e.button_index=MOUSE_BUTTON_RIGHT
	if "--orders" in OS.get_cmdline_user_args():
		# Hold the simulation at tick zero. Alternate open ground to the left
		# and right of the formation, so every sample is an actual change of orders.
		var input_times:=[]
		var redraw_times:=[]
		for i in 32:
			var dest:=center+Vector2i(10 if i%2==0 else -10,i%7-3)
			e.position=v.loc(dest)*v.zoom+v.offset
			v.point=e.position
			if v.pick(v.world(e.position)) or v.zones.any(func(zone):return zone[0].has_point(e.position)):
				printerr("Order missed open ground at ",dest)
				quit(1)
				return
			var start:=Time.get_ticks_usec()
			v._input(e)
			input_times.append((Time.get_ticks_usec()-start)/1000.)
			v._process(0.)
			await process_frame
			await RenderingServer.frame_post_draw
			redraw_times.append((Time.get_ticks_usec()-start)/1000.)
			if not team.all(func(id):return g.forces[id].task=="move"):
				printerr("Move order failed at ",dest)
				quit(1)
				return
		print(JSON.stringify({"order":input_times,"redraw":redraw_times}))
		v.audio.stop_all()
		v.queue_free()
		for i in 4: await process_frame
		print("Orders PASS")
		quit()
		return
	v.point=e.position
	var clock:=Time.get_ticks_usec()
	v._input(e)
	var cost:=Time.get_ticks_usec()-clock
	var moving:=team.filter(func(id):return g.forces[id].task=="move").size()
	assert(moving==75)
	v._process(.05)
	await process_frame
	await RenderingServer.frame_post_draw
	var visible:=Time.get_ticks_usec()-clock
	g.deploy(team,center+Vector2i(5,0),"advance")
	var times:={"frame":[],"process":[],"step_frames":[],"draw":[],"render":[],"calls":[]}
	assert(v.enhanced and v.gait.active(v))
	var args:=OS.get_cmdline_user_args()
	const COUNT:=48
	for i in COUNT:
		var tick:=g.tick
		var timer:=Time.get_ticks_usec()
		v._process(1./60.)
		var update:=Time.get_ticks_usec()
		await process_frame
		await RenderingServer.frame_pre_draw
		var paint:=Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		var done:=Time.get_ticks_usec()
		times.frame.append((done-timer)/1000.)
		times.process.append((update-timer)/1000.)
		if tick!=g.tick: times.step_frames.append((update-timer)/1000.)
		times.draw.append((paint-update)/1000.)
		times.render.append((done-paint)/1000.)
		times.calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var view:=Rect2(v.world(v.FIELD.position),v.FIELD.size/v.zoom)
		var count:=0
		for p in soldiers:
			if g.forces.has(p.id) and p in v.actors and g.seen(p) and view.encloses(v.avatar_bounds(p)): count+=1
		if count!=150:
			printerr("Visible soldiers ",count,"/150 on frame ",i," forces ",g.forces.size())
			quit(1)
			return
		if i in [0,19,41] and args: root.get_texture().get_image().save_png(args[0]+str(i)+".png")
	if args:
		var log_file:=FileAccess.open(args[0]+"frames.json",FileAccess.WRITE)
		if log_file:
			log_file.store_string(JSON.stringify(times))
			log_file.close()
	print("150 visible, ",moving," ordered, ",COUNT," frames. Input CPU ",cost/1000.," ms, first redraw ",visible/1000.," ms")
	for label in times:
		var data:Array=times[label]
		data.sort()
		print("%s p50 %.3f p95 %.3f mean %.3f n %d"%[label,data[ceili(data.size()*.5)-1],data[ceili(data.size()*.95)-1],data.reduce(func(a,b):return a+b,0.)/data.size(),data.size()])
	print("PASS")
	v.audio.stop_all()
	# Give the audio mixer time to release active playback before shutdown.
	await create_timer(.35).timeout
	v.queue_free()
	for i in 4: await process_frame
	quit()
