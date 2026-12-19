extends SceneTree
const Scene=preload("res://village.tscn")
const Save=preload("res://checkpoint.gd")
const Sim=preload("res://settlement.gd")
var bad:=false

func check(ok:bool,label:String) -> void:
	if not ok:
		bad=true
		push_error(label)

func _initialize():
	call_deferred("exercise")

func exercise():
	var v=Scene.instantiate()
	v.set_process(false)
	v.saves.enabled=true
	v.saves.prefix="test_"+str(Time.get_ticks_usec())+"_"
	root.add_child(v)
	v.set_process(false)
	v.muted=true
	v.enhanced=false
	await process_frame
	v.activate("play")
	preload("res://tests/fixture.gd").gather(v.g)
	for i in 17: v._process(Sim.STEP)
	preload("res://tests/fixture.gd").construct(v.g,v.Sim.FARM)
	v.groups[KEY_4]=v.ids(Sim.GUARD)
	v.g.avoid_bridge=true
	for i in 25: v._process(Sim.STEP)
	v.activate("pause")
	check(v.saved_tick==v.g.tick,"saved on pause")
	var expected:=Save.capture(v).duplicate(true)
	var a:Sim=v.g
	v.pending_save=v.saves.latest(v)
	check(not v.pending_save.is_empty(),"read save")
	v.resume_game()
	check(v.paused and v.started and not v.atlas and v.g!=a,"paused resume")
	var actual:=Save.capture(v)
	for k in expected:
		if actual[k]!=expected[k]: print("Mismatch ",k," ",str(actual[k]).left(95)," ",str(expected[k]).left(95))
	check(actual==expected,"complete roundtrip")
	for i in 100:
		a.step()
		v.g.step()
	check(Save.fields(a,Save.GAME)==Save.fields(v.g,Save.GAME),"economy and alerts")
	check(a.sight.explored==v.g.sight.explored and a.sight.current==v.g.sight.current,"fog and enemy memory")
	for id in a.things:
		check(v.g.things.has(id) and Save.fields(a.things[id],Save.PIECE)==Save.fields(v.g.things[id],Save.PIECE),"unit divergence "+str(id))
	v.activate("overview")
	v.save_game()
	check(v.saves.store_slot(v.saves.sequence%2,"truncated"),"corrupt test fixture")
	v.pending_save=v.saves.latest(v)
	check(v.saves.recovered and not v.pending_save.is_empty(),"recover previous slot")
	v.resume_game()
	check(v.g.tick==42,"recovered pause point")
	# Preserve the alternate map, training queue, ongoing fight and UI choices.
	v.restart(60812)
	v.activate("play")
	v.activate("fold")
	v.selected=[1]
	v.activate("train")
	var hall:Sim.Piece=v.g.things[1]
	var foe:Sim.Piece=v.g.add(Sim.RAIDER,hall.area.position+Vector2i(4,-1))
	foe.task="raid"
	v._process(Sim.STEP)
	check(not hall.repeating and hall.queue==1 and hall.trained==1 and not v.g.incidents.is_empty(),"queue and alarm fixture")
	v.activate("save")
	expected=Save.capture(v).duplicate(true)
	v.pending_save=v.saves.latest(v)
	v.resume_game()
	check(v.paused and v.g.land.number==60812 and not v.workers_open and Save.capture(v)==expected,"restore fight and training")
	v.activate("pause")
	var serial:int=v.saves.sequence
	for i in 55: v._process(Sim.STEP)
	check(v.saves.sequence>=serial+2 and v.g.recruited==1,"commands and time both autosave")
	for slot in 2:
		DirAccess.remove_absolute("user://"+v.saves.prefix+str(slot)+".sav")
	v.queue_free()
	await process_frame
	print("Checkpoint roundtrip, deterministic replay and fallback ", "FAIL" if bad else "PASS")
	quit(int(bad))
