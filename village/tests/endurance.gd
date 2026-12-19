extends SceneTree
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")
func _initialize(): call_deferred("run")
func run():
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	# Use easy for the uninterrupted two-hour soak. The former normal fixture
	# now ends in defeat, and is covered by patrol.gd with the same opening.
	v.activate("difficulty_0")
	v.activate("play")
	preload("res://tests/fixture.gd").gather(v.g)
	var g:S=v.g
	var start:=Time.get_ticks_msec()
	# Continuous long game. Keep a defence in the village while miners work.
	for n in 36000:
		if n%600==0:
			if not g.count(S.FARM) and g.afford(S.FARM): g.build(S.FARM,g.land.blue.farm,v.ids(S.WORKER))
			elif not g.count(S.BARRACKS) and g.afford(S.BARRACKS): g.build(S.BARRACKS,g.land.blue.camp,v.ids(S.WORKER))
			elif g.count(S.BARRACKS,true):
				for j in 4: g.recruit(g.things[v.ids(S.BARRACKS)[0]])
			preload("res://tests/fixture.gd").gather(v.g)
		g.step()
		g.cues.clear()
		if g.result!="":
			print("Ended ",g.tick," ",g.result)
			quit(1)
			return
		if g.tick%3000==0:
			var copy=Save.restore(Save.capture(v))
			assert(copy and copy.tick==g.tick and copy.income_history==g.income_history)
			print(g.tick," ticks, forces ",g.forces.size()," attacks ",g.ai.attacks," ms ",Time.get_ticks_msec()-start)
	assert(g.income_history.size()<=256 and g.fields.size()<=128)
	print("Two hours simulation with save checks PASS")
	v.queue_free()
	quit()
