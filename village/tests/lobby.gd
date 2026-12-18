extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var v=preload("res://main.tscn").instantiate()
	v.saves.enabled=true
	v.saves.prefix="menu_test_"+str(Time.get_ticks_usec())+"_"
	v.lobby.config="user://"+v.saves.prefix+"config.cfg"
	root.add_child(v)
	v.set_process(false)
	var l=v.lobby
	assert(l.page=="title")
	l.act(v,"title_preferences")
	l.act(v,"open_mix")
	l.act(v,"quieter_2")
	l.act(v,"title_back")
	assert(v.audio.levels[2]==75 and l.page=="prefs")
	l.act(v,"pref_music")
	assert(not v.audio.music)
	l.act(v,"title_back")
	l.act(v,"title_start")
	assert(v.started and l.page=="")
	v.g.step()
	v.activate("menu")
	v.activate("records")
	await process_frame
	l.act(v,"store_0")
	assert(l.slots[0].simulation.tick==1)
	v.g.step()
	l.act(v,"store_0")
	assert(l.chosen==0 and l.slots[0].simulation.tick==1)
	l.act(v,"load_0")
	assert(v.g.tick==1 and v.paused and l.page=="")
	v.activate("main_menu")
	l.act(v,"title_atlas")
	assert(v.atlas and not v.started)
	v.activate("main_menu")
	assert(not v.pending_save.is_empty())
	l.act(v,"title_preferences")
	l.act(v,"pref_muted")
	l.act(v,"pref_classic")
	l.act(v,"title_back")
	l.act(v,"title_continue")
	assert(v.muted and not v.classic and not v.audio.music)
	assert(v.started and v.paused)
	for key in ["0.sav","1.sav","manual0_0.sav","manual0_1.sav","config.cfg"]:
		var path="user://"+v.saves.prefix+key
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	v.queue_free()
	await process_frame
	print("Main menu, preferences, slots, overwrite protection, resume PASS")
	quit()
