extends SceneTree
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")
func _initialize(): call_deferred("run")
func run():
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.activate("play")
	var g:S=v.g
	v.selected=v.ids(S.GUARD)
	var troops:Array[S.Piece]=[]
	for id in v.selected: troops.append(g.forces[id])
	var dest:=g.destination(g.land.blue.center+Vector2i(0,7),{})
	assert(troops.all(func(p):return p.task=="idle"))
	var hidden:=g.land.red.center
	assert(not g.sight.visible(hidden))
	assert(g.layout(troops,hidden,true)==g.field_orders.slots(troops,hidden,g.formations))
	var plan:=g.layout(troops,dest)
	g.order(v.selected,dest)
	for i in troops.size(): assert(troops[i].goal==plan[i])
	var q:=troops[0]
	v.action="attack"
	v.point=v.map_to_overview(v.loc(g.land.main_path[18]))
	v.map_order(true)
	assert(q.task=="move" and q.waypoints.size()==1 and q.waypoints[0][2]=="advance")
	g.march(v.selected,dest,true)
	v.undo_leg()
	var copy=Save.restore(Save.capture(v))
	assert(copy and copy.things[q.id].waypoints==q.waypoints)
	g.next_leg(q)
	assert(q.task=="advance" and q.waypoints.is_empty())
	v.lobby.config="user://guide_test.cfg"
	v.label_scale=100
	v.show_guide=true
	v.lobby.act(v,"fast_label_scale")
	v.lobby.act(v,"toggle_slots")
	v.show_guide=true
	v.label_scale=0
	v.lobby.prefs(v)
	assert(not v.show_guide and v.label_scale==105)
	DirAccess.remove_absolute(v.lobby.config)
	print("Formation, fog, minimap, queue editing, restore and label settings PASS")
	v.audio.stop_all()
	await create_timer(.45).timeout
	v.queue_free()
	await process_frame
	quit()
