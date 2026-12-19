extends SceneTree
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")
func _initialize(): call_deferred("run")
func run():
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	var g:S=v.g
	var team=v.ids(S.GUARD)
	var a=g.land.blue.center+Vector2i(0,9)
	g.march(team,a,false)
	g.march(team,g.land.main_path[18],true)
	var p:S.Piece=g.things[team[0]]
	assert(p.column!=S.INVALID and p.waypoints.size()==1)
	var copy=Save.restore(Save.capture(v))
	assert(copy.things[p.id].waypoints==p.waypoints)
	for i in 55: g.step()
	assert(p.waypoints.is_empty())
	for q in g.forces.values():
		if q.kind>=S.WORKER: assert(g.occupied[q.at]==q.id)
	var e=g.add(S.RAIDER,g.destination(p.at,{}),true)
	g.update_sight()
	g.order(team,e.at,e.id)
	var assigned={}
	for id in team:
		if g.things.has(id) and g.things[id].flank!=S.INVALID: assigned[g.things[id].flank]=true
	assert(assigned.size()>1)
	print("Queued orders, save, movement and encirclement PASS")
	v.queue_free()
	quit()
