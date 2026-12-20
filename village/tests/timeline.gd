extends SceneTree
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")
func _initialize():call_deferred("run")
func run():
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.activate("play")
	var g:S=v.g
	var ids:Array=v.ids(S.GUARD)
	var p:S.Piece=g.forces[ids[0]]
	var foe:=g.add(S.RAIDER,g.destination(p.at,{}),true)
	g.update_sight()
	g.tick=25
	g.fight(p)
	assert(g.history.first and g.history.events[0][1]==16)
	for i in [1,2,3]: g.destroy(g.forces[ids[i]])
	assert(g.history.events.back()[1]==20)
	var depot:=g.add(S.FARM,g.land.blue.farm)
	depot.variant=10
	g.destroy(depot)
	assert(g.history.events.back()[1]==18)
	for i in 8: g.log_event(3,g.land.blue.farm)
	assert(g.journal.size()==5)
	v.activate("report")
	v.activate("history")
	await process_frame
	await process_frame
	assert(v.confirm=="history")
	v.activate("history_at_0")
	assert(v.confirm=="history_focus")
	await process_frame
	v.activate("history_back")
	v.activate("history_return")
	assert(v.confirm=="report")
	var state:=Save.capture(v)
	var restored:=Save.restore(state)
	assert(restored and restored.history.capture()==g.history.capture())
	state.history[0][0][2]=Vector2i(-30,77)
	assert(not Save.restore(state))
	state.erase("history")
	restored=Save.restore(state)
	assert(restored and restored.history.earlier_missing)
	print("First strike, casualty cluster, lost depot, journal, focus and legacy history PASS")
	v.queue_free()
	quit()
