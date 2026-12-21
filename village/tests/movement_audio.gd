extends SceneTree
## Test real input and the master mix, with all non-dialogue volumes at zero.
## Pass a directory after -- to save a screenshot and mono float32 audio.
const S=preload("res://settlement.gd")
const Bank=preload("res://voice_bank.gd")
var v
var folder:=""
var recording:=PackedFloat32Array()

func _initialize(): call_deferred("run")

func key(code:int):
	var e:=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	v._input(e)

func click(pos:Vector2,button:=MOUSE_BUTTON_RIGHT,append:=false):
	var e:=InputEventMouseButton.new()
	e.position=pos
	e.button_index=button
	e.shift_pressed=append
	e.pressed=true
	v._input(e)
	e.pressed=false
	v._input(e)

func run():
	if OS.get_cmdline_user_args(): folder=OS.get_cmdline_user_args()[0]
	v=preload("res://main.tscn").instantiate()
	v.saves.enabled=false
	v.lobby.config="user://move_audio_%d.cfg"%Time.get_ticks_usec()
	var cfg:=ConfigFile.new()
	cfg.set_value("game","speech",false)
	cfg.set_value("game","muted",false)
	cfg.set_value("game","volumes",[0,0,80,0])
	assert(cfg.save(v.lobby.config)==OK)
	root.add_child(v)
	v.set_process(false)
	for code in ["title_games","title_duel","challenge"]: v.lobby.act(v,code)
	var g:S=v.g
	var a=v.audio
	assert(a.speech and not v.muted and a.levels==[0,0,80,0])
	var unit:S.Piece=g.forces[v.ids(S.GUARD)[0]]
	var dest:Vector2i=g.land.blue.gate
	for cell in g.land.main_path:
		if g.graph.open(cell) and cell.distance_to(unit.at)>7 and g.sight.visible(cell) and not v.pick(v.loc(cell)):
			dest=cell
			break
	v.focus_at(v.loc(unit.at).lerp(v.loc(dest),.5))
	var point:Vector2=v.loc(dest)*v.zoom+v.offset
	assert(v.FIELD.has_point(point) and not v.pick(v.loc(dest)))
	v._process(.01)
	await process_frame
	var capture:=AudioEffectCapture.new()
	capture.buffer_length=4.
	var index:=AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0,capture)
	for i in 3:
		capture.clear_buffer()
		if i==0:
			click(v.avatar_bounds(unit).get_center()*v.zoom+v.offset,MOUSE_BUTTON_LEFT)
			assert(v.selected==[unit.id])
			click(point)
			assert(unit.task=="move")
		elif i==1:
			v.box_select(Rect2(Vector2.ZERO,v.WORLD),false,false)
			assert(v.selected.size()>1 and v.selected[0]==unit.id)
			key(KEY_M)
			assert(v.action=="move")
			click(point,MOUSE_BUTTON_LEFT)
		else:
			click(v.map_to_overview(v.loc(g.land.red.center)),MOUSE_BUTTON_RIGHT,true)
			assert(not unit.waypoints.is_empty())
		v._process(.12)
		assert(a.reply==Bank.ROLES["盾衛"].order[i] and a.dialogue.playing)
		if i==1 and folder and DisplayServer.get_name()!="headless":
			await process_frame
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(folder.path_join("March.png"))==OK)
		var deadline:=Time.get_ticks_msec()+6000
		while a.dialogue.playing and Time.get_ticks_msec()<deadline:
			await process_frame
		await create_timer(.16).timeout
		assert(not a.dialogue.playing)
		var samples:=capture.get_buffer(capture.get_frames_available())
		var peak:=0.
		for sample in samples:
			peak=maxf(peak,absf(sample.x))
			if folder: recording.append(sample.x)
		print("Move ",i,"  units=",v.selected.size(),"  peak=",peak,"  ",a.reply)
		assert(peak>.02)
	AudioServer.remove_bus_effect(0,index)
	if folder:
		var file:=FileAccess.open(folder.path_join("March.f32"),FileAccess.WRITE)
		file.store_buffer(recording.to_byte_array())
		file.close()
		print("Audio Hz ",AudioServer.get_mix_rate())
	key(KEY_F8)
	a.speech=true
	v.lobby.prefs(v)
	click(point)
	assert(not a.speech and not a.dialogue.playing)
	v.activate("sound")
	key(KEY_F8)
	assert(v.muted and not a.speech)
	v.activate("sound")
	a.levels[2]=0
	key(KEY_F8)
	assert(a.speech and a.levels[2]>0)
	click(point)
	assert(a.dialogue.playing)
	a.stop_all()
	DirAccess.remove_absolute(v.lobby.config)
	await create_timer(.45).timeout
	v.queue_free()
	await process_frame
	print("Legacy settings, right click, group move, minimap queue, mix and F8 PASS")
	quit()
