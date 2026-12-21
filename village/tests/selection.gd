extends SceneTree
const S=preload("res://settlement.gd")
func _initialize(): call_deferred("run")
func run():
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.activate("play")
	var g:S=v.g
	for i in 44:
		var u:=g.add(S.GUARD,Vector2i(45+i%8,50+i/8))
		u.variant=1+i%6
	v.box_select(Rect2(0,0,99999,99999),false,false)
	assert(v.selected.size()==50)
	v.squad(KEY_4,true)
	v.activate("filter_1")
	assert(v.selected.size()==8)
	v.edit_group(KEY_4,true)
	assert(v.members(KEY_4).size()==42)
	v.edit_group(KEY_4,false)
	v.edit_group(KEY_4,false)
	assert(v.members(KEY_4).size()==50)
	v.box_select(Rect2(0,0,99999,99999),false,true)
	assert(v.selected.size()==53)
	var p:S.Piece=g.things[v.selected[0]]
	v.point=v.avatar_bounds(p).get_center()*v.zoom+v.offset
	v.click(false,true)
	assert(v.selected.size()==6)
	v.click(true,false)
	assert(v.selected.size()==5)
	v.click(true,false)
	assert(v.selected.size()==6)
	v.lobby.config="user://test_camera.cfg"
	v.lobby.act(v,"slow_drag_speed")
	v.lobby.act(v,"fast_wheel_speed")
	v.wheel_speed=0
	v.lobby.prefs(v)
	assert(v.drag_speed==75 and v.wheel_speed==125)
	DirAccess.remove_absolute(v.lobby.config)
	print("50 soldiers, role filter, worker exclusion, group edits and camera preferences PASS")
	v.audio.stop_all()
	await create_timer(.45).timeout
	v.queue_free()
	await process_frame
	quit()
