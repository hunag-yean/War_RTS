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
	v.activate("guards")
	v.activate("tactics")
	v.activate("chase_2")
	for id in v.selected: assert(g.forces[id].leash==3)
	for shape in 5:
		v.activate("shape"+str(shape))
		var unique:={}
		for i in 50: unique[g.field_orders.position(i,50,shape)]=true
		assert(unique.size()==50)
	v.refresh_display(0,[])
	await process_frame
	await process_frame
	assert(v.zones.any(func(z):return z[1]=="escort"))
	assert(not v.zones.any(func(z):return z[1].begins_with("doctrine_") or z[1].begins_with("power")))
	var w:S.Piece=g.forces[v.ids(S.WORKER)[0]]
	var p:S.Piece=g.forces[v.selected[0]]
	v.activate("escort")
	v.point=v.avatar_bounds(w).get_center()*v.zoom+v.offset
	v.command()
	assert(p.task=="escort" and p.escort==w.id)
	var saved:=Save.restore(Save.capture(v))
	assert(saved and saved.formations==4 and saved.forces[p.id].escort==w.id and saved.forces[p.id].leash==3)
	g.order([w.id],g.land.blue.gate+Vector2i(10,0))
	for i in 25: g.step()
	assert(w.near(p.at)<=4)
	v.activate("tactics")
	v.activate("retreat")
	v.point=v.loc(g.land.blue.gate)*v.zoom+v.offset
	v.command()
	assert(p.task=="move" and not p.escort)
	g.destroy(w)
	v.activate("regroup")
	assert(p.task=="move")
	print("Five formations, group control, escort, retreat, regroup, pursuit settings and recovery PASS")
	v.audio.stop_all()
	await create_timer(.45).timeout
	v.queue_free()
	await process_frame
	quit()
