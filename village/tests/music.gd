extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var a=preload("res://soundscape.gd").new()
	root.add_child(a)
	a.layers(.5,false)
	assert(a.tracks[0].playing and a.tracks[0].stream.get_length()>47.9)
	assert(a.tracks[1].stream.loop and a.tracks[1].stream.get_length()>25)
	a.ambience=false
	a.layers(.1,false)
	assert(a.tracks[1].stream_paused and not a.tracks[0].stream_paused)
	a.speech=true
	a.respond("order")
	assert(a.reply=="立即出發")
	a.stop_all()
	assert(not a.tracks[0].playing and a.reply=="")
	print("Music, ambience, response and mute PASS")
	a.queue_free()
	await create_timer(.4).timeout
	quit()
