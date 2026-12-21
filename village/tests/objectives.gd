extends SceneTree
## Free ground orders, tower vision, and migration from the retired match mode.
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")
func _initialize(): call_deferred("run")

func vision(g:S):
	var t:=g.add(S.FARM,g.land.blue.farm)
	t.variant=2
	var c:=t.area.get_center()
	var source:=Vector3i(c.x,c.y,S.Vision.TOWER_RADIUS)
	t.progress=.5
	g.update_sight()
	assert(not g.sight.sources.has(source))
	for kind in [2,7,8]:
		t.progress=1
		t.variant=kind
		g.update_sight()
		assert(g.sight.sources.has(source) and not g.sight.sources[source])
	g.destroy(t,true)
	g.update_sight()
	assert(not g.sight.sources.has(source))

func migrate(v):
	v.saves.enabled=true
	var old:=Save.capture(v)
	assert(old.version==Save.FORMAT and not old.has("front") and not old.has("control") and not old.has("posts"))
	var guard:int=v.ids(S.GUARD)[0]
	var enemy:int=v.g.find_red(S.RAIDER).id
	old.serial=1
	old.version=13
	old.rules.append(true)
	old.ui.insert(1,true)
	old.front=[]
	old.control=295
	old.posts=[[],[]]
	old.journal=[Vector2i(0,0),Vector2i(20,5),Vector2i(21,11)]
	old.history[0].append([300,9,S.INVALID,Vector3i.ZERO])
	for row in old.units:
		if row[0] in [guard,enemy]: row[Save.PIECE.find("task")]="secure"
	var payload:=Marshalls.variant_to_base64(old,false)
	assert(v.saves.store_slot(1,payload.sha256_text()+payload))
	v.pending_save=v.saves.latest(v)
	assert(not v.pending_save.is_empty())
	v.resume_game()
	var g:S=v.g
	assert(g.tick==300 and v.paused and v.selected==[guard])
	assert(g.forces[guard].task=="idle" and g.forces[enemy].task=="withdraw")
	assert(g.journal==[Vector2i(0,0),Vector2i(21,11)])
	assert(not g.history.events.any(func(e):return e[1] in range(5,11)))
	for i in 15: g.step()
	assert(g.result=="" and not g.conquered and Save.restore(Save.capture(v))!=null)
	v.saves.enabled=false
	DirAccess.remove_absolute("user://"+v.saves.prefix+"1.sav")

func run():
	var v=preload("res://village.tscn").instantiate()
	v.saves.prefix="migration_test_"+str(Time.get_ticks_usec())+"_"
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.muted=true
	v.activate("play")
	var g:S=v.g
	var id:int=v.ids(S.GUARD)[0]
	v.selected=[id]
	for key in [KEY_Q,KEY_W,KEY_Y,KEY_Z]:
		var press:=InputEventKey.new()
		press.pressed=true
		press.keycode=key
		v._input(press)
	assert(g.forces[id].task=="idle" and v.selected==[id])
	for classic in [false,true]:
		v.layout(classic)
		v.refresh_display(0,[])
		await process_frame
		await process_frame
		for zone in v.zones:
			assert(zone[1] not in ["toggle_front","split","main","flank","supply"])
	for road in [g.land.main_path,g.land.flank_path]:
		var at:Vector2i=road[road.size()/2]
		v.point=v.loc(at)*v.zoom+v.offset
		v.command()
		assert(g.forces[id].task=="move" and g.forces[id].goal==at)
	g.forces[id].stop()
	vision(g)
	for i in 300: g.step()
	migrate(v)
	print("Unclaimed roads, guard orders, constructed vision and V31.5 migration PASS")
	v.queue_free()
	quit()
