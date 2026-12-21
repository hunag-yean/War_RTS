extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var v=preload("res://main.tscn").instantiate()
	v.saves.enabled=true
	v.saves.prefix="practice_test_"+str(Time.get_ticks_usec())+"_"
	root.add_child(v)
	v.set_process(false)
	v.lobby.act(v,"title_games")
	v.lobby.act(v,"title_duel")
	v.lobby.act(v,"challenge")
	v.g.step()
	v.save_game()
	v.activate("main_menu")
	v.lobby.act(v,"title_practice")
	var g=v.g
	assert(g.rules.practice and g.ai.level==0 and v.started)
	await process_frame
	for t in 300: g.step()
	assert(v.selected.is_empty() and g.jobs().idle.size()==3 and g.delivered==0 and g.built==0)
	assert(not v.zones.any(func(z):return z[1].begins_with("quick_")))
	v.activate("workers")
	assert(g.build(g.FARM,g.land.blue.farm,v.selected))
	for t in 130: g.step()
	assert(g.count(g.FARM,true)==1 and g.count(g.BARRACKS)==0)
	v.activate("main_menu")
	assert(v.pending_save.simulation.tick==1)
	v.lobby.act(v,"title_continue")
	assert(not v.g.rules.practice and v.g.tick==1)
	for suffix in ["0.sav","1.sav"]:
		var path="user://"+v.saves.prefix+suffix
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	print("Manual practice and protected live save PASS")
	v.queue_free()
	quit()
