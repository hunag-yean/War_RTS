extends SceneTree
const Opening=preload("res://opening.gd")
func _initialize(): call_deferred("run")
func run():
	var v=preload("res://main.tscn").instantiate()
	v.saves.enabled=true
	v.saves.prefix="practice_test_"+str(Time.get_ticks_usec())+"_"
	root.add_child(v)
	v.set_process(false)
	v.lobby.act(v,"title_start")
	v.g.step()
	v.save_game()
	v.activate("main_menu")
	v.lobby.act(v,"title_learn")
	var g=v.g
	assert(g.rules.practice and g.ai.level==0 and v.started)
	await process_frame
	var moves:={}
	for t in 900:
		if t%10==0 and not moves.has("quick_attack"):
			var step:=Opening.next(g)
			if step.key:
				moves[step.key]=true
				v.activate(step.key)
		g.step()
		if g.result: break
	assert(moves.has_all(["quick_gather","quick_1","quick_2","quick_train","quick_attack"]))
	assert(g.result=="won")
	v.activate("main_menu")
	assert(v.pending_save.simulation.tick==1)
	v.lobby.act(v,"title_continue")
	assert(not v.g.rules.practice and v.g.tick==1)
	for suffix in ["0.sav","1.sav"]:
		var path="user://"+v.saves.prefix+suffix
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	print("Practice victory and protected live save PASS")
	v.queue_free()
	quit()
