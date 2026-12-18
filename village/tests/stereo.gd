extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var base:=AudioServer.bus_count
	var a=preload("res://soundscape.gd").new()
	root.add_child(a)
	for key in ["arcane","bolt","debris","stone"]:
		assert(a.samples[key].size()==3 and a.samples[key][1].get_length()>.75)
	a.play("stone",.6,-1.)
	a.play("bolt",.2,.5)
	assert(a.pans[0].pan<-.7 and a.pans[1].pan>.4 and a.channels[0].bus!=a.channels[1].bus)
	await create_timer(.25).timeout
	a.stop_all()
	await create_timer(.55).timeout
	a.queue_free()
	await process_frame
	assert(base==AudioServer.bus_count)
	await create_timer(.35).timeout
	print("Stereo field channels, impact samples and cleanup PASS")
	quit()
