extends SceneTree
const S=preload("res://settlement.gd")
func _initialize(): call_deferred("run")
func run():
	var v=preload("res://main.tscn").instantiate()
	v.saves.prefix="ai_test_"+str(Time.get_ticks_usec())+"_"
	v.saves.enabled=true
	root.add_child(v)
	v.set_process(false)
	v.lobby.act(v,"title_start")
	v.g.step()
	v.save_game()
	v.activate("main_menu")
	for i in 3:
		v.lobby.act(v,"title_duel")
		assert(v.lobby.page=="duel")
		v.lobby.act(v,"arena_"+str(i))
		v.lobby.act(v,"level_"+str(i+1))
		if i==1: v.lobby.act(v,"red")
		v.lobby.act(v,"observe")
		var g:S=v.g
		assert(v.started and v.duel.active and v.duel.autoplay and g.ai.level==i+1 and g.rules.beacons==(i==1))
		for t in 515:
			g.step()
			v.duel.think(g)
		print("arena ",i," farm / camp / guard / trained / red scouts ",[g.count(S.FARM,true),g.count(S.BARRACKS,true),g.count(S.GUARD),v.duel.recruited,g.ai.sightings]," ",g.jobs())
		assert(g.count(S.FARM,true) and g.count(S.BARRACKS,true) and v.duel.recruited>0 and g.gold>=0 and g.wood>=0)
		v.activate("autoplay")
		assert(not v.duel.autoplay and v.speed==1)
		v.activate("pause")
		v.save_game()
		v.activate("main_menu")
		assert(v.saves.latest(v).simulation.tick==1)
	v.lobby.act(v,"title_duel")
	v.lobby.act(v,"challenge")
	assert(v.duel.active and not v.duel.autoplay)
	v.activate("main_menu")
	v.lobby.act(v,"title_start")
	assert(not v.duel.active)
	print("Player / AI takeover, economic openings and autosave isolation PASS")
	v.queue_free()
	await create_timer(.4).timeout
	quit()
