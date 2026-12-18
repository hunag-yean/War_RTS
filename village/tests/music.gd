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
	a.speaker=3
	a.silence()
	a.respond("attack")
	var first=a.reply
	a.silence()
	a.respond("attack")
	assert(a.reply!=first and first!="")
	a.play("arrow",.85)
	assert(a.combat_time>0 and a.tracks.size()==3)
	a.layers(2.,false)
	assert(a.tracks[0].volume_db<a.tracks[2].volume_db)
	a.layers(9.,false)
	assert(a.tracks[0].volume_db>a.tracks[2].volume_db)
	a.stop_all()
	assert(not a.tracks[0].playing and a.reply=="")
	print("Music, ambience, response and mute PASS")
	a.queue_free()
	await create_timer(.4).timeout
	quit()
