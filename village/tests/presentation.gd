extends SceneTree
## Check actual hit regions, backwards compatibility and the audio resource bank.
const Scene=preload("res://village.tscn")
const Sim=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")
var failed:=false
var v

func check(ok:bool,label:String) -> void:
	if not ok:
		push_error(label)
		failed=true

func _initialize() -> void:
	call_deferred("verify")

func draw_frame() -> void:
	v.refresh_display(0.,[])
	await process_frame
	await process_frame

func press(key:String) -> void:
	await draw_frame()
	for zone in v.zones:
		if zone[1]!=key: continue
		var click:=InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		click.position=zone[0].get_center()
		for state in [true,false]:
			click.pressed=state
			v._input(click)
		return
	check(false,"missing button "+key)

func verify() -> void:
	v=Scene.instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.activate("play")
	var g:Sim=v.g
	check(v.classic and not v.FIELD.intersects(v.MAP) and v.FIELD.size.y==720,"full height field")
	var sizes:=[]
	for k in [Sim.WORKER,Sim.GUARD,Sim.FARM,Sim.BARRACKS,Sim.HALL]:
		var p:=Sim.Piece.new(777,k,Vector2i(8,8),Sim.SIZE[k] if k<Sim.WORKER else Vector2i.ONE)
		sizes.append(roundi(v.avatar_bounds(p).size.y*v.zoom))
	check(sizes==[43,56,98,139,188],"unit and building heights")
	await press("guards")
	await press("squad_4")
	check(v.members(KEY_4)==v.selected,"mouse squad slot")
	await press("workers")
	check(v.filtered(Sim.WORKER).size()==3,"worker selection")
	await press("more_gold")
	check(g.jobs()[Sim.MINE].size()==1,"assign gold")
	await press("more_gold")
	await press("more_wood")
	check(g.jobs()[Sim.TREE].size()==1 and g.jobs()[Sim.MINE].size()==2,"manual worker distribution")
	await press("plan_mode")
	check(v.plan_mode,"manual planning")
	check(g.enqueue(Sim.FARM,g.land.blue.farm,v.selected),"chosen farm")
	check(g.enqueue(Sim.BARRACKS,g.land.blue.camp,v.selected),"chosen barracks")
	await press("drop_1")
	check(g.plans.size()==1,"cancel second plan")
	await press("menu")
	check(v.confirm=="options","options")
	await press("layout")
	check(not v.classic and v.g==g and v.confirm=="","switch without restarting")
	await press("layout")
	check(v.classic and g.plans.size()==1,"return to left panel")
	v.selected=[1]
	await press("role_0")
	check(g.things[1].queue==1,"training")
	await press("refund")
	check(g.things[1].queue==0,"refund")
	var data:=Save.capture(v)
	check(not data.has("shake") and data.classic,"no stored shake")
	data.version=6
	data.rules.append(false)
	data.erase("classic")
	data.shake=true
	data.simulation=Save.restore(data)
	check(data.simulation!=null,"legacy restore")
	v.pending_save=data
	v.resume_game()
	check(v.classic and v.paused and v.g.plans.size()==1,"resume legacy")
	g=v.g
	var count:=0
	for key in v.audio.CLIPS:
		for stream in v.audio.samples[key]:
			check(stream is AudioStreamOggVorbis and stream.get_length()>.1,"load "+key)
			count+=1
	check(count==79,"all samples including the 12 projectile and debris variants")
	var view:=Rect2(Vector2(g.land.blue.center)*v.CELL-Vector2(260,250),Vector2(520,500))
	v.audio.stop_all()
	g.cue("block",g.land.red.center)
	v.audio.mix(g,view,.2,false)
	check(not v.audio.cursor.has("block"),"do not hear distant enemies")
	g.cue("blade",g.land.blue.center)
	g.cue("axe",g.land.blue.center)
	g.cue("warning")
	v.audio.mix(g,view,.2,false)
	check(v.audio.channels[0].playing and v.audio.channels[4].playing and v.audio.channels[10].playing,"three independent voices")
	v.activate("sound")
	g.cue("order")
	v.audio.mix(g,view,.2,v.muted)
	check(g.cues.is_empty() and v.audio.channels.all(func(ch):return not ch.playing),"mute and drain queue")
	# Allow the audio mixer to release the last stopped Vorbis voices.
	await create_timer(.45).timeout
	v.queue_free()
	await process_frame
	print("Left HUD, default sprite heights ",sizes,", legacy saves and ",count," clips ", "FAIL" if failed else "PASS")
	quit(int(failed))
